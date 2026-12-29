param([Parameter(Mandatory=$true)][string]$Exe)
# Run with Windows PowerShell 5.1 after building the unmodified project settings.
# Loads the compiled assembly for tests; does not launch Main or call external APIs.
$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName PresentationFramework
$a=[Reflection.Assembly]::LoadFrom((Resolve-Path $Exe).Path)
$txType=$a.GetType('Tx',$true)
$feedType=$a.GetType('Feed',$true)
$eventType=$a.GetType('Event',$true)
$pairType=$a.GetType('Pair',$true)
$billingType=$a.GetType('Billing',$true)
$listType=[Collections.Generic.List[object]].GetGenericTypeDefinition().MakeGenericType($txType)
$epoch=[DateTime]::new(2026,1,1)
function New-Tx([string]$prefix,[int]$time,[decimal]$litres,[string]$owner='Рабочая'){
 $t=[Activator]::CreateInstance($txType,$true)
 $t.Card='1234';$t.KeyPrefix=$prefix;$t.At=$epoch.AddSeconds($time)
 $t.L=$litres;$t.Total=[decimal]($litres*60);$t.Owner=$owner;$t.Fuel='ДТ';$t.Address='АЗС 1'
 return $t
}
function New-List($items){
 $l=[Activator]::CreateInstance($listType)
 foreach($t in $items){$l.Add($t)}
 return ,$l
}
function Assert-Test([bool]$ok,[string]$label){if(!$ok){throw "FAIL $label"};Write-Host "PASS $label"}
function Run($items,$feed=$null,$links=$null){
 if($null -eq $feed){$feed=[Activator]::CreateInstance($feedType,$true)}
 if($null -eq $links){$links=[System.Collections.Generic.Dictionary[string,string]]::new()}
 $list=New-List $items
 $args=[object[]]::new(6);$args[0]=$list;$args[1]=$feed;$args[2]=$links;$args[3]=[int]10;$args[4]=[decimal]3;$args[5]=[decimal]5
 $pairs=$pairType.GetMethod('Compare').Invoke($null,$args)
 [decimal]$in=0;[decimal]$out=0
 foreach($t in $items){$in+=$t.L};foreach($p in $pairs){$out+=$p.L}
 if($in -ne $out){throw 'FAIL litre conservation'}
 return ,$pairs
}
function Expect($items,[int]$size,[string]$state,[int]$n,[string]$label){
 $p=Run $items
 Assert-Test ($p.Count -eq $size -and @($p|Where-Object Status -eq $state).Count -eq $n) $label
}
Expect @((New-Tx '0:' 1000 40),(New-Tx '1:' 1060 -40)) 2 'Возврат отдельно' 1 'cross-company refund'
Expect @((New-Tx '0:' 1000 -40),(New-Tx '0:' 1300 40)) 2 'Возврат отдельно' 1 'future purchase'
Expect @((New-Tx '0:' 1000 40),(New-Tx '0:' 1060 -40)) 1 'Отменено' 1 'full refund'
$p=Run @((New-Tx '0:' 1000 40),(New-Tx '0:' 1060 -10),(New-Tx '0:' 1120 -20))
Assert-Test ($p.Count -eq 1 -and $p[0].L -eq 10 -and $p[0].Count -eq 3) 'partial refunds'
Expect @((New-Tx '0:' 1000 20),(New-Tx '0:' 1060 -30)) 2 'Возврат отдельно' 1 'too large'
Expect @((New-Tx '0:' 1000 40),(New-Tx '0:' 1010 40),(New-Tx '0:' 1060 -20)) 3 'Возврат отдельно' 1 'ambiguous'
$p=Run @((New-Tx '0:' 1000 15),(New-Tx '0:' 1010 40),(New-Tx '0:' 1060 -20))
Assert-Test ($p.Count -eq 2 -and $p[0].Count -eq 2 -and $p[0].L -eq 20) 'unique sufficient purchase'
Expect @((New-Tx '0:' 1000 40),(New-Tx '0:' 1600 -40)) 1 'Отменено' 1 'time boundary'
Expect @((New-Tx '0:' 1000 40),(New-Tx '0:' 1601 -40)) 2 'Возврат отдельно' 1 'outside boundary'
Expect @((New-Tx '0:' 1000 0)) 1 'Нулевой объём' 1 'zero'
$a0=New-Tx '0:' 1000 40 'Ирина личное авто'
$a1=New-Tx '1:' 1000 40 'Трал РЕНО'
$a2=New-Tx '0:' 1060 -20 ''
$a3=New-Tx '2:' 1000 10 'не личное авто'
$l=New-List @($a0,$a1,$a2,$a3)
$args=[object[]]::new(2);$args[0]=$l;$args[1]=$true
$personal=$billingType.GetMethod('Select').Invoke($null,$args)
$args[1]=$false;$fleet=$billingType.GetMethod('Select').Invoke($null,$args)
Assert-Test ($personal.Count -eq 2 -and $personal.Contains($a0) -and $personal.Contains($a2) -and $fleet.Count -eq 2 -and $fleet.Contains($a1) -and $fleet.Contains($a3)) 'personal card isolation'
$old=[Reflection.Assembly]::LoadFile((Resolve-Path 'release/FuelScope.exe').Path).GetType('Accounts',$true)
$new=$a.GetType('Accounts',$true)
function StaticCall([Type]$t,[string]$method,[object[]]$par){
 $m=$t.GetMethod($method,[Reflection.BindingFlags]'Static,NonPublic,Public')
 return $m.Invoke($null,$par)
}
$raw=[IO.File]::ReadAllBytes((Resolve-Path 'qa/FuelScope.exe.txt').Path)
$par=[object[]]::new(1);$par[0]=$raw
foreach($t in @($old,$new)){
 $signed=StaticCall $t 'VerifyUpdate' $par
 Assert-Test ($signed[1] -eq '48' -and $signed[2] -eq '4.2.6' -and $signed[3] -eq (Get-FileHash $Exe).Hash) 'update signature and file'
}
StaticCall $old 'Store' @([int]73,'test','fixture',$true)
$repoPath=StaticCall $old 'RepoFile' @()
[IO.File]::WriteAllText($repoPath,'example/test')
StaticCall $old 'PutM' @('last','456')
Assert-Test ((StaticCall $new 'LoadM' @()) -eq "test`nfixture") 'DPAPI settings'
Assert-Test ((StaticCall $new 'Repo' @()) -eq 'example/test') 'repo settings'
Assert-Test ((StaticCall $new 'ReadNum' @('last')) -eq 456) 'MSS cache'

foreach($i in 0,1){
 StaticCall $old 'Store' @([int]$i,"test$i@example.invalid","fixture$i",$true)
 StaticCall $new 'Restore' @([int]$i)
 $users=$new.GetField('mails',[Reflection.BindingFlags]'Static,NonPublic').GetValue($null)
 $secrets=$new.GetField('passwords',[Reflection.BindingFlags]'Static,NonPublic').GetValue($null)
 Assert-Test ($users[$i] -eq "test$i@example.invalid" -and $secrets[$i] -eq "fixture$i") "Oil profile $i"
}
StaticCall $old 'Store' @([int]73,'test',"fixture`nkey`nfilter`nhttp",$true)
Assert-Test ((StaticCall $new 'LoadM' @()) -eq "test`nfixture`nkey`nfilter`nhttp") 'legacy MSS profile'
