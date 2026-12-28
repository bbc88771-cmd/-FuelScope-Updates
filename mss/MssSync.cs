using System;
using System.Threading;
using System.Collections.Generic;
// Invoke on a worker at startup, on scheduled wake and on manual refresh.
// Store must atomically upsert events and advance the per-unit UTC cursor.
internal sealed class MssSync {
    internal interface Store {
        long Cursor(int unit);
        void Commit(int unit,long through,string response);
        long Due {get;set;}
    }
    readonly Store db;
    int busy;
    internal MssSync(Store store){ db=store; }
    internal bool Run(long now,bool manual,IEnumerable<int> fleet,Func<int,string,string> post){
        if(Interlocked.Exchange(ref busy,1)!=0)return false;
        try {
            if(!manual && now<db.Due)return false;
            db.Due=now+300;
            var ids=new HashSet<int>(fleet);
            if(ids.Count==0)return false;
            foreach(int id in ids){
                long cursor=db.Cursor(id);
                long from=cursor>0?Math.Max(0,cursor-300):Math.Max(0,now-3600);
                while(from<now && cursor<=now){
                    long end=Math.Min(now,from+432000);
                    string reply=MssRequest.Load(id,ids.Count,from,end,false,b=>post(id,b));
                    if(String.IsNullOrWhiteSpace(reply))throw new System.IO.IOException();
                    db.Commit(id,end,reply);
                    from=end;
                }
            }
            db.Due=now+3600;
            return true;
        } finally {Interlocked.Exchange(ref busy,0);}
    }
}
