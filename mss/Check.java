package ru.fuelscope.mobile;
class Check {public static void main(String[] args)throws Exception{
 long start=System.nanoTime();
 try{MssRequest.load(1,60,0,600,false,json->{throw new java.io.IOException();});}catch(java.io.IOException ok){}
 long error=System.nanoTime();
 if(!MssRequest.load(2,60,0,600,true,json->json).contains("chartFuelLevelData"))throw new Error();
 if(System.nanoTime()-error<1000000000L)throw new Error();
 MssRequest.load(1,60,0,600,false,json->"ok");
 if(System.nanoTime()-error<60000000000L)throw new Error();
 System.out.println("java retry ms "+(System.nanoTime()-start)/1000000);
}}
