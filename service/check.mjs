import {Miniflare} from 'miniflare';
import {readFileSync} from 'node:fs';
import assert from 'node:assert/strict';
import {otp,signer,reserve} from './worker.mjs';
const secret=crypto.randomUUID(), h=await signer(secret);
const mf=new Miniflare({modules:true,modulesRules:[{type:'ESModule',include:['**/*.mjs']}],scriptPath:'worker.mjs',compatibilityDate:'2025-09-01',d1Databases:['DB'],bindings:{PEPPER:secret}});
const email="test@example.invalid", id=await h("email",email);
const now=Math.floor(Date.now()/1000);
let db;
async function req(op,data={},access=""){
 const body=JSON.stringify(data);
 const r=await mf.dispatchFetch("https://test/v1/nova-brawl/"+op,{method:'POST',headers:{'content-type':'application/json',authorization:'Bearer '+access},body});
 const obj=await r.json();
 if(r.status>=500 && obj.error!=="sender_unavailable")throw Error(obj.error);
 return obj;
}
// Seed only the disposable local D1. Never intercept the email provider or bypass verification.
async function seed(ttl=300,purpose="login",address=email){
 const challenge=await h(crypto.randomUUID()),code=otp(),key=await h("email",address);
 assert.match(code,/^\d{6}$/);
 const proof=await h("otp","nova-brawl",key,challenge,purpose,code);
 await db.prepare("INSERT OR REPLACE INTO challenges VALUES (?,?,?,?,0,?,NULL,'accepted')").bind(key,challenge,proof,now+ttl,purpose).run();
 return {email:address,code,challenge,purpose};
}
try{
 db=await mf.getD1Database('DB');
 await db.exec(readFileSync("schema.sql","utf8").trim());
 const cool=[["cool:"+id,0,1]];
 assert.equal(await reserve(db,now,cool),true);
 assert.equal(await reserve(db,now+59,cool),false);
 assert.equal(await reserve(db,now+60,cool),true);
 const day=now-now%86400+86400;
 await db.prepare("INSERT INTO limits VALUES(?,269,?)").bind("dispatch:"+day,day).run();
 assert.equal(await reserve(db,now,[["dispatch",86400,270]]),true);
 assert.equal(await reserve(db,now,[["dispatch",86400,270]]),false);
 console.log("PASS cooldown 59/60 seconds and daily cap 270/271");
 assert.equal((await req("me")).error,"unauthorized");
 assert.equal((await req("send",{email})).error,"sender_unavailable");
 assert.equal((await req("verify",await seed(-1))).error,"invalid_code");
 let p=await seed();
 for(let i=0;i<5;i++)assert.equal((await req("verify",{...p,code:String((Number(p.code)+1)%1000000).padStart(6,"0")})).error,"invalid_code");
 assert.equal((await req("verify",p)).error,"invalid_code");
 const old=await seed();p=await seed();
 assert.equal((await req("verify",old)).error,"invalid_code");
 const both=await Promise.all([req("verify",p),req("verify",p)]);
 assert.equal(both.filter(x=>!!x.uid).length,1);
 const a=both.find(x=>x.uid);
 assert.equal((await req("verify",p)).error,"invalid_code");
 const b=await req("verify",await seed());
 assert.ok(a.uid===b.uid);
 const other=await req("verify",await seed(300,"login","other@example.invalid"));
 assert.ok(other.uid && other.uid!==a.uid);
 const rotate={refresh:a.refresh,nonce:await h(crypto.randomUUID())};
 const c=await req("refresh",rotate);
 assert.ok(c.uid===a.uid&&c.refresh!==a.refresh);
 const retry=await req("refresh",rotate);
 assert.ok(retry.refresh===c.refresh);
 assert.equal((await req("refresh",{...rotate,nonce:await h("different")})).error,"unauthorized");
 assert.equal((await req("me",{},a.access)).error,"unauthorized");
 assert.equal((await req("me",{},c.access)).uid,c.uid);
 await req("logout",{},c.access);
 assert.equal((await req("me",{},c.access)).error,"unauthorized");
 const del=await seed(300,"delete");
 assert.equal((await req("verify",del,other.access)).error,"account_mismatch");
 assert.equal((await req("verify",del,b.access)).deleted,true);
 assert.equal((await req("me",{},b.access)).error,"unauthorized");
 assert.equal((await req("me",{},other.access)).uid,other.uid);
 for(let i=0;i<46;i++)await req("me");
 assert.equal((await req("me")).error,"limited");
 console.log("PASS D1 registration, returning account, isolated accounts, expiry, 5 tries, replacement, atomic replay, rotation/retry, logout, deletion and throttling");
}finally{await mf.dispose()}
