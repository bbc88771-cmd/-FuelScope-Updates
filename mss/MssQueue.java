package ru.fuelscope.mobile;
import java.util.concurrent.Callable;
import java.util.HashMap;
import java.util.concurrent.TimeUnit;
final class MssQueue {
 private static final HashMap<Integer,Long> next=new HashMap<>();
 private static long global;
 private static boolean active;
 static long delay(long now,long machine,long all){return Math.max(0,Math.max(machine,all)-now);}
 static long spacing(int fleet){return Math.max(200,(60000L+fleet-1)/fleet);}
 // Blocking worker only. Each callback must perform exactly one synchronous request.
 static synchronized <T> T run(int unit,int fleet,Callable<T> call)throws Exception{
  if(unit<=0||fleet<=0||call==null||active)throw new IllegalArgumentException();
  long now=TimeUnit.NANOSECONDS.toMillis(System.nanoTime());
  long due=next.getOrDefault(unit,now);
  if(next.isEmpty())global=now;
  for(long wait;(wait=delay(now,due,global))>0;){
   Thread.sleep(wait);now=TimeUnit.NANOSECONDS.toMillis(System.nanoTime());
  }
  active=true;
  try{return call.call();}
  finally{
   long end=TimeUnit.NANOSECONDS.toMillis(System.nanoTime());
   next.put(unit,end+60001);global=end+spacing(fleet)+1;active=false;
  }
 }
}
