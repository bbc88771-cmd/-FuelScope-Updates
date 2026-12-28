package ru.fuelscope.mobile;
import java.util.*;
import java.util.concurrent.atomic.AtomicBoolean;
// Call on a worker. Commit validates and upserts the response and cursor atomically.
final class MssSync {
    interface Store {
        long cursor(int unit);
        void commit(int unit,long through,String response)throws Exception;
        long due();
        void due(long utc);
    }
    interface Transport { String post(int unit,String body)throws Exception; }
    private final Store db;
    private final AtomicBoolean busy=new AtomicBoolean();
    MssSync(Store store){db=store;}
    boolean run(long now,boolean manual,Collection<Integer> fleet,Transport transport)throws Exception{
        if(!busy.compareAndSet(false,true))return false;
        try {
            if(!manual && now<db.due())return false;
            db.due(now+300);
            Set<Integer> ids=new LinkedHashSet<>(fleet);
            if(ids.isEmpty())return false;
            for(int id:ids){
                long cursor=db.cursor(id);
                long from=cursor>0?Math.max(0,cursor-300):Math.max(0,now-3600);
                while(from<now && cursor<=now){
                    long end=Math.min(now,from+432000);
                    String reply=MssRequest.load(id,ids.size(),from,end,false,b->transport.post(id,b));
                    if(reply==null||reply.trim().isEmpty())throw new java.io.IOException();
                    db.commit(id,end,reply);
                    from=end;
                }
            }
            db.due(now+3600);
            return true;
        } finally {busy.set(false);}
    }
}
