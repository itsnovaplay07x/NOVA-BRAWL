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
 for (const file of ["economy.sql","qa.sql"])await db.exec(readFileSync(file,"utf8").trim())
 const a=await req("verify",await seed())
 assert.ok(a.access)
 const first=await req('wallet',{},a.access)
 assert.equal(first.wallet.gems,0)
 const {spawn}=await import('node:child_process')
 const url=await mf.ready
 const child=spawn("godot",["--headless","-s","native/tools/production064.gd"],{cwd:'..',env:{...process.env,XDG_DATA_HOME:'/tmp/testprod064',TEST_ACCESS:a.access,TEST_URL:'http://127.0.0.1:'+url.port+'/v1/nova-brawl/'},stdio:'inherit',timeout:90000})
 await new Promise((ok,fail)=>child.on('exit',code=>code===0?ok():fail(Error('test failed'))))
 const w=await req('wallet',{},a.access)
 assert.equal(w.wallet.coins,25)
 assert.equal(w.history.length,1)
 console.log('PASS one authoritative wallet credit')
}finally{await mf.dispose()}
