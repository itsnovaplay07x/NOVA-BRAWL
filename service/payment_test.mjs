// Local only. The fake transport never contacts a payment provider.
import {Miniflare} from "miniflare";
import {readFileSync} from "node:fs";
import assert from "node:assert/strict";
import {createHmac} from "node:crypto";
import {external,payment,enabled,orders,catalog,RazorpayTest,sweep} from "./sandbox.mjs";
import {initial,economy} from "./economy.mjs";
const rand=()=>crypto.randomUUID().replaceAll("-","");
const mf=new Miniflare({modules:true,script:"export default {fetch(){return new Response()}}",d1Databases:["DB"],compatibilityDate:"2025-09-01"});
try{
const db=await mf.getD1Database("DB");
for(const file of ["schema","economy","qa","payments","payments"])await db.exec(readFileSync(file+".sql","utf8").trim());
await db.exec("INSERT INTO accounts VALUES ('t','qa',1),('p','real',1)");
await db.exec("INSERT INTO brawl_qa_slot VALUES (1,'qa',1)");
await db.prepare("INSERT INTO brawl_qa_wallet VALUES('qa',1,?,NULL)").bind(JSON.stringify({...initial(),gems:10000})).run();
const env={DB:db,RAZORPAY_TEST_APPROVED:"yes",RAZORPAY_KEY_ID:"rzp_test_"+rand(),RAZORPAY_KEY_SECRET:rand(),RAZORPAY_WEBHOOK_SECRET:rand()};
assert.equal(enabled({...env,RAZORPAY_KEY_ID:"rzp_live_"+rand()}),false);
assert.throws(()=>new RazorpayTest({...env,RAZORPAY_TEST_APPROVED:"no"}));
assert.deepEqual(catalog(true).map(x=>x.paise),[2900,7900,14900,29900,74900,149900]);
const wallet=async(uid="qa")=>(await economy(db,uid,{},1,"wallet")).wallet;
const original=await wallet("real");
const payments=new Map(),all=new Map();
let offline=false;
const client=new RazorpayTest(env);
client.api=async(path,data)=>{
 if(offline)throw Error("interruption");
 if(path==="orders"){
  const id="order_"+rand();all.set(id,{...data,id});return all.get(id);
 }
 const [kind,id]=path.split("/");
 if(kind==="payments")return payments.get(id);
 if(kind==="disputes")return all.get(id);
 if(path.endsWith("/payments"))return {items:[...payments.values()].filter(p=>p.order_id===id)};
 return all.get(id);
};
const pay=(body,uid="qa")=>payment(env,uid,body,client);
const test=async body=>(await pay(body)).json();
const make=()=>({action:"create",id:rand(),sku:"gems30"});
const order=make();
assert.equal((await pay(order,"real")).status,403);
for(const field of ["uid","amount","paise","gems","quantity","price"])assert.equal((await pay({...order,[field]:1})).status,400);
assert.equal((await pay({...order,sku:"gems999"})).status,400);
const first=await test(order);
assert.equal((await test(order)).status,"pending");assert.equal(all.size,1);
assert.equal((await pay({action:"check",id:order.id},"real")).status,403);
const mac=(secret,s)=>createHmac("sha256",secret).update(s).digest("hex");
const post=async(op,b,sig)=>external(new Request("https://test.invalid/"+op,{method:"POST",headers:{"content-type":"application/json","x-razorpay-signature":sig||""},body:typeof b==="string"?b:JSON.stringify(b)}),env,op,async()=>true,client);
const ticket=first.ticket;
const info=await (await post("checkout",{action:"open",ticket})).json();
assert.equal(info.amount,2900);assert.equal(info.currency,"INR");
assert.equal((await post("checkout",{action:"open",ticket:ticket+"x"})).status,401);
const pending=await orders(db,"qa");assert.equal(pending[0].status,"pending");
assert.equal((await test({action:"resume",id:pending[0].id})).status,"pending");
offline=true;await assert.rejects(test({action:"check",id:order.id}));offline=false;
assert.equal((await wallet()).gems,10000);
console.log("PASS test-key gate, backend catalog, cross-account and tamper rejection, order replay, ticket, pending recovery, interruption");
const p={id:"pay_"+rand(),order_id:info.order_id,currency:"INR",amount:2900,amount_refunded:0,status:"authorized",captured:false};
payments.set(p.id,p);
const cb={action:"callback",ticket,pid:p.id,order:info.order_id,sig:mac(env.RAZORPAY_KEY_SECRET,p.order_id+"|"+p.id)};
assert.equal((await post("checkout",{...cb,sig:"f".repeat(64)})).status,401);
assert.equal((await post("checkout",cb)).status,200);
assert.equal((await wallet()).gems,10000);
const body=JSON.stringify({event:"payment.captured",payload:{payment:{entity:p}}});
const hook=x=>post("webhook",x,mac(env.RAZORPAY_WEBHOOK_SECRET,x));
assert.equal((await post("webhook",body+" ",mac(env.RAZORPAY_WEBHOOK_SECRET,body))).status,401);
Object.assign(p,{captured:true,status:"captured"});
for(const field of ["amount","currency","order_id"]){
 const saved=p[field];p[field]=0;await assert.rejects(post("checkout",cb));p[field]=saved;
}
const race=await Promise.allSettled([hook(body),post("checkout",cb),post("checkout",cb)]);
assert.ok(race.some(r=>r.status==="fulfilled"&&r.value.ok));
await hook(body);await post("checkout",cb);
assert.ok((await (await hook(body)).json()).duplicate);
assert.equal((await wallet()).gems,10030);
assert.equal((await db.prepare("SELECT count(*) n FROM brawl_qa_log").first()).n,1);
console.log("PASS HMAC callback, raw webhook integrity, captured-only verification, amount/currency/order checks, concurrent callbacks, duplicate events, single credit");
p.amount_refunded=1450;
await test({action:"check",id:order.id});
assert.equal((await wallet()).gems,10015);
p.amount_refunded=2900;p.status="refunded";
const refund=JSON.stringify({event:"refund.processed",payload:{refund:{entity:{payment_id:p.id}}}});
await hook(refund);await hook(refund);assert.equal((await wallet()).gems,10000);
for(const action of ["cancelled","failed"]){
 const id=await test(make());
 assert.equal((await (await post("checkout",{ticket:id.ticket,action})).json()).status,action);
}
const last=await test(make());
const checkout=await (await post("checkout",{ticket:last.ticket,action:"open"})).json();
const pay2={...p,id:"pay_"+rand(),order_id:checkout.order_id,status:"captured",amount_refunded:0};payments.set(pay2.id,pay2);
await test({action:"check",id:last.id});assert.equal((await wallet()).gems,10030);
const d={id:"disp_"+rand(),payment_id:pay2.id,status:"lost",currency:"INR",amount:2900};all.set(d.id,d);
await hook(JSON.stringify({event:"payment.dispute.lost",payload:{dispute:{entity:d}}}));
assert.equal((await wallet()).gems,10000);assert.deepEqual(await wallet("real"),original);
console.log("PASS refunds, cancellation, failure, status recovery, full lost dispute and production isolation. Local fixtures only.");
}finally{await mf.dispose()}
