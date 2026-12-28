package ru.fuelscope.mobile;
import java.util.*;
import java.io.*;
class Check implements MssSync.Store {
 long due,last;
 public long due(){return due;}
 public void due(long n){due=n;}
 public long cursor(int id){return 0;}
 public void commit(int id,long end,String s){last=end;}
 public static void main(String[] args)throws Exception{
  Check db=new Check();
  MssSync sync=new MssSync(db);
  if(!sync.run(5000,false,Arrays.asList(1,1),(id,b)->{
   if(sync.run(5000,true,Arrays.asList(1),null)||!b.contains("eventFuelInOut"))throw new Error();
   return "[]";
  })||db.last!=5000||db.due!=8600||sync.run(8599,false,Arrays.asList(1),null))throw new Error();
  try{sync.run(8600,false,Arrays.asList(2),(id,b)->{throw new IOException();});throw new Error();}catch(IOException ok){}
  if(db.due!=8900||!MssRequest.calculator(1,"aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa","a+b").startsWith("apikey=a%2Bb&"))throw new Error();
  try{MssRequest.events(1,0,432001);throw new Error();}catch(IllegalArgumentException ok){}
  System.out.println("Java OK");
 }
}
