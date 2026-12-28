var start=System.Diagnostics.Stopwatch.StartNew();
try{MssRequest.Load(1,60,0,600,false,json=>throw new IOException());}catch(IOException){}
long error=start.ElapsedMilliseconds;
if(!MssRequest.Load(2,60,0,600,true,json=>json).Contains("chartFuelLevelData"))throw new Exception();
if(start.ElapsedMilliseconds-error<1000)throw new Exception();
MssRequest.Load(1,60,0,600,false,json=>"ok");
if(start.ElapsedMilliseconds-error<60000)throw new Exception();
Console.WriteLine("C# retry ms "+start.ElapsedMilliseconds);
