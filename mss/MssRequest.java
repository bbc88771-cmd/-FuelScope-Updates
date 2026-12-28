package ru.fuelscope.mobile;
import java.time.*;
import java.time.format.DateTimeFormatter;
import java.util.Locale;
final class MssRequest {
 static String key(String value){if(value==null||value.trim().isEmpty())throw new IllegalArgumentException();try{return "apikey="+java.net.URLEncoder.encode(value,"UTF-8")+"&";}catch(java.io.UnsupportedEncodingException e){throw new AssertionError(e);}}
 static String login(String name,String hash,String apiKey) throws Exception {
  if(name.trim().isEmpty())throw new IllegalArgumentException();
  return key(apiKey)+"name="+java.net.URLEncoder.encode(name,"UTF-8")+"&pwd_md5="+digest(hash);
 }
 static String calculator(int user,String hash,String apiKey){
  if(user<=0)throw new IllegalArgumentException();
  return key(apiKey)+"user_id="+user+"&pwd_md5="+digest(hash);
 }
 private static String digest(String hash){
  if(!hash.matches("[0-9a-fA-F]{32}"))throw new IllegalArgumentException();
  return hash.toLowerCase(Locale.ROOT);
 }
 private static String utc(long seconds){
  return DateTimeFormatter.ofPattern("dd.MM.uuuu HH:mm:ss",Locale.ROOT).withZone(ZoneOffset.UTC).format(Instant.ofEpochSecond(seconds));
 }
 static String events(int unit,long start,long end){
  if(unit<=0||start<0||end<=start||end-start>432000)throw new IllegalArgumentException();
  return "{\"unitID\":"+unit+",\"dtBeg\":{\"type\":\"datetime\",\"v\":\""+utc(start)+"\"},\"dtEnd\":{\"type\":\"datetime\",\"v\":\""+utc(end)+"\"},\"keys\":[\"eventFuelInOut\"]}";
 }
 interface Post {String send(String body)throws Exception;}
 static String load(int unit,int fleet,long start,long end,boolean chart,Post post)throws Exception{
  String body=events(unit,start,end);
  if(chart)body=body.replace("eventFuelInOut","chartFuelLevelData");
  final String json=body;
  return MssQueue.run(unit,fleet,()->post.send(json));
 }
}
