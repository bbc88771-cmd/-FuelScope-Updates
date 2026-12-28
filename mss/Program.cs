var db=new Memory();
var sync=new MssSync(db);
if(!sync.Run(5000,false,new[]{1,1},(id,b)=>{
 if(sync.Run(5000,true,new[]{1},(_,_)=>"[]")||!b.Contains("eventFuelInOut"))throw new Exception();
 return "[]";
})||db.Due!=8600||db.last!=5000||sync.Run(8599,false,new[]{1},(_,_)=>"[]"))throw new Exception();
try{sync.Run(8600,false,new[]{2},(_,_)=>throw new IOException());throw new Exception();}catch(IOException){}
if(db.Due!=8900||!MssRequest.calculator(1,new string('a',32),"a+b").StartsWith("apikey=a%2Bb&"))throw new Exception();
try{MssRequest.events(1,0,432001);throw new Exception();}catch(ArgumentException){}
Console.WriteLine("C# OK");
class Memory:MssSync.Store {
 public long Due{get;set;}
 public long last;
 public long Cursor(int id)=>0;
 public void Commit(int id,long end,string reply){last=end;}
}
