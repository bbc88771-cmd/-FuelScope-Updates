param([Parameter(Mandatory=$true)][string]$Exe)
$ErrorActionPreference='Stop'
Add-Type -AssemblyName PresentationFramework
$a=[Reflection.Assembly]::LoadFrom((Resolve-Path $Exe).Path)
$t=$a.GetType('Accounts',$true)
$flags=[Reflection.BindingFlags]'Static,NonPublic'
$url=$t.GetMethod('MssCalculatorUrl',$flags)
$select=$t.GetMethod('MssHttpSelected',$flags)
$loginSelect=$t.GetMethod('MssLoginHttpSelected',$flags)
$loginUrl=$t.GetMethod('MssLoginUrl',$flags)
function Check($ok,$label){if(!$ok){throw "FAIL $label"};Write-Host "PASS $label"}
function Mode([string[]]$values){$args2=[object[]]::new(1);$args2[0]=$values;$select.Invoke($null,$args2)}
function LoginMode([string[]]$values){$args2=[object[]]::new(1);$args2[0]=$values;$loginSelect.Invoke($null,$args2)}
Check (!(LoginMode @('name','pass','key',''))) 'default login HTTPS'
Check (!(LoginMode @('name','pass','key','','http'))) 'old calculator-only setting does not downgrade login'
Check (LoginMode @('name','pass','key','','http_full')) 'new explicit full HTTP login'
Check (Mode @('name','pass','key','','http_full')) 'full mode calculator HTTP'
Check ($loginUrl.Invoke($null,@($false)) -eq 'https://api.mssglonass.ru/api/vm/login.php') 'HTTPS login URL'
Check ($loginUrl.Invoke($null,@($true)) -eq 'http://api.mssglonass.ru/api/vm/login.php') 'HTTP login URL'
Check (!(Mode @('name','pass','key',''))) 'legacy settings HTTPS'
Check (Mode @('name','pass','key','','http')) 'explicit HTTP setting'
Check (!(Mode @('name','pass','key','','https'))) 'manual HTTPS setting'
Check ($url.Invoke($null,@('109.95.210.200',$false)) -eq 'https://109.95.210.200:2231/api/vm/calculator') 'default HTTPS'
Check ($url.Invoke($null,@('109.95.210.200',$true)) -eq 'http://109.95.210.200:2231/api/vm/calculator') 'explicit HTTP'
Check ($url.Invoke($null,@('109.95.210.203',$true)) -eq 'http://109.95.210.203:2231/api/vm/calculator') 'second HTTP endpoint'
Check ($url.Invoke($null,@('calc.mssglonass.ru',$false)) -eq 'https://calc.mssglonass.ru:2231/api/vm/calculator') 'known HTTPS domain'
foreach($host2 in @('calc.mssglonass.ru','109.95.210.200.example.org','109.95.210.200:80')){
 $rejected=$false
 try{$null=$url.Invoke($null,@($host2,$true))}catch{$rejected=$true}
 Check $rejected "reject $host2 over HTTP"
}
