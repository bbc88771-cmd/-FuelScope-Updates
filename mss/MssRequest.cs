using System.Collections.Generic; using System.Threading;
using System; using System.Globalization; internal static class MssRequest {
 static string key(string value){if(String.IsNullOrWhiteSpace(value))throw new ArgumentException();return "apikey="+Uri.EscapeDataString(value)+"&";}
 internal static String login(String name,String hash,String apiKey) {
  if(String.IsNullOrWhiteSpace(name))throw new ArgumentException();
  return key(apiKey)+"name="+Uri.EscapeDataString(name)+"&pwd_md5="+digest(hash);
 }
 internal static String calculator(int user,String hash,String apiKey){
  if(user<=0)throw new ArgumentException();
  return key(apiKey)+"user_id="+user+"&pwd_md5="+digest(hash);
 }
 private static String digest(String hash){
  if(hash.Length!=32||!Array.TrueForAll(hash.ToCharArray(),Uri.IsHexDigit))throw new ArgumentException();
  return hash.ToLowerInvariant();
 }
 private static String utc(long seconds){
  return DateTimeOffset.FromUnixTimeSeconds(seconds).UtcDateTime.ToString("dd.MM.yyyy HH:mm:ss",CultureInfo.InvariantCulture);
 }
 internal static String events(int unit,long start,long end){
  if(unit<=0||start<0||end<=start||end-start>432000)throw new ArgumentException();
  return "{\"unitID\":"+unit+",\"dtBeg\":{\"type\":\"datetime\",\"v\":\""+utc(start)+"\"},\"dtEnd\":{\"type\":\"datetime\",\"v\":\""+utc(end)+"\"},\"keys\":[\"eventFuelInOut\"]}";
 }
 static readonly Dictionary<int,long> mssNext=new Dictionary<int,long>();
 static readonly System.Diagnostics.Stopwatch mssClock=System.Diagnostics.Stopwatch.StartNew();
 static long mssGlobal;
 static bool mssActive;
 internal static long MssDelay(long now,long machine,long all){return Math.Max(0,Math.Max(machine,all)-now);}
 internal static long MssSpacing(int fleet){return Math.Max(200,(60000L+fleet-1)/fleet);}
 // Blocking worker only. One synchronous request per callback, including retries.
 internal static string MssRun(int unit,int fleet,Func<string> call){
  lock(mssNext){
   if(unit<=0||fleet<=0||call==null||mssActive)throw new ArgumentException();
   long due,wait;mssNext.TryGetValue(unit,out due);
   while((wait=MssDelay(mssClock.ElapsedMilliseconds,due,mssGlobal))>0)Thread.Sleep((int)wait);
   mssActive=true;
   try{return call();}
   finally{long end=mssClock.ElapsedMilliseconds;mssNext[unit]=end+60001;mssGlobal=end+MssSpacing(fleet)+1;mssActive=false;}
  }
 }
 internal static string Load(int unit,int fleet,long start,long end,bool chart,Func<string,string> post){
  string body=events(unit,start,end);
  if(chart)body=body.Replace("eventFuelInOut","chartFuelLevelData");
  return MssRun(unit,fleet,()=>post(body));
 }
}
