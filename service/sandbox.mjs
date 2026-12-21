// Test-only Razorpay Standard Checkout. No production wallet or live key path.
const products=new Map([[30,2900],[80,7900],[170,14900],[360,29900],[950,74900],[2000,149900]].map(([gems,paise])=>["gems"+gems,{gems,paise}]));
export function enabled(e){
 return e.RAZORPAY_TEST_APPROVED==="yes" && /^rzp_test_[A-Za-z0-9]+$/.test(e.RAZORPAY_KEY_ID) && !!e.RAZORPAY_KEY_SECRET && !!e.RAZORPAY_WEBHOOK_SECRET;
}
export function catalog(enabled){
 return [...products].map(([sku,p])=>({sku,tab:4,title:p.gems+" Gems",art:"gem",cost:0,disabled:!enabled,checkout:true,...(enabled?{paise:p.paise}:{})}));
}
const enc=new TextEncoder();
async function hmac(secret){
 return crypto.subtle.importKey("raw",enc.encode(secret),{name:"HMAC",hash:"SHA-256"},false,["sign","verify"]);
}
async function valid(secret,bytes,sig){
 if(typeof sig!=="string"||!/^[a-f0-9]{64}$/.test(sig))return false;
 return crypto.subtle.verify("HMAC",await hmac(secret),Uint8Array.from(sig.match(/../g),x=>parseInt(x,16)),bytes);
}
const hex=bytes=>Array.from(new Uint8Array(bytes),x=>x.toString(16).padStart(2,"0")).join("");
const sha=async bytes=>hex(await crypto.subtle.digest("SHA-256",bytes));
const now=()=>Math.floor(Date.now()/1000);
const bad=(error="invalid",status=400)=>Response.json({error},{status});
const ok=data=>Response.json(data,{headers:{"Cache-Control":"no-store"}});
const paymentId=x=>typeof x==="string"&&/^pay_[a-zA-Z0-9]+$/.test(x);
const orderId=x=>typeof x==="string"&&/^order_[a-zA-Z0-9]+$/.test(x);
const localId=x=>typeof x==="string"&&/^[a-f0-9]{32}$/.test(x);
const query=db=>(sql,...args)=>db.prepare(sql).bind(...args);
export class RazorpayTest {
 constructor(e){
  if(!enabled(e))throw Error("disabled");
  this.auth="Basic "+btoa(e.RAZORPAY_KEY_ID+":"+e.RAZORPAY_KEY_SECRET);
 }
 async api(path,data){
  const response=await fetch("https://api.razorpay.com/v1/"+path,{method:data?"POST":"GET",redirect:"manual",headers:{Authorization:this.auth,"Content-Type":"application/json"},body:data?JSON.stringify(data):undefined,signal:AbortSignal.timeout(7500)});
  if(!response.ok)throw Error("provider unavailable");
  return response.json();
 }
 async create(o){
  return this.api("orders",{receipt:o.id,currency:"INR",amount:o.paise,partial_payment:false});
 }
 async lookup(o,pid,dispute){
  if(!orderId(o.provider))throw Error("invalid order");
  const order=await this.api("orders/"+o.provider);
  if(order.id!==o.provider||order.receipt!==o.id||order.amount!==o.paise||order.currency!=="INR")throw Error("order mismatch");
  if(dispute){
   if(!/^disp_[a-zA-Z0-9]+$/.test(dispute))throw Error("dispute");
   const d=await this.api("disputes/"+dispute);
   if(d.id!==dispute||d.payment_id!==pid||d.status!=="lost"||d.currency!=="INR"||d.amount!==o.paise)throw Error("dispute mismatch");
  }
  if(!pid){
   const list=await this.api("orders/"+o.provider+"/payments");
   pid=list.items.find(x=>x.captured)?.id || list.items[0]?.id;
   if(!pid)return null;
  }
  if(!paymentId(pid))throw Error("payment id");
  const p=await this.api("payments/"+pid);
  if(p.id!==pid)throw Error("payment mismatch");
  return p;
 }
}
async function session(e,o,exp=now()+900){
 const payload=o.id+"."+exp;
 return payload+"."+hex(await crypto.subtle.sign("HMAC",await hmac(e.RAZORPAY_WEBHOOK_SECRET),enc.encode("checkout:"+payload)));
}
async function openSession(e,token){
 if(typeof token!=="string"||token.length>120)return;
 const [id,exp,mac,extra]=token.split(".");
 if(!localId(id)||!/^\d{10}$/.test(exp)||Number(exp)<=now()||extra!==undefined||!await valid(e.RAZORPAY_WEBHOOK_SECRET,enc.encode("checkout:"+id+"."+exp),mac))return;
 return query(e.DB)("SELECT * FROM qa_orders WHERE id=?",id).first();
}
export async function orders(db,uid){
 return (await query(db)("SELECT id,sku,status,created FROM qa_orders WHERE uid=? ORDER BY created DESC LIMIT 20",uid).all()).results;
}
export async function payment(e,uid,b,provider){
 if(!enabled(e))return bad("payments_disabled",403);
 const q=query(e.DB);
 if(!await q("SELECT 1 FROM brawl_qa_wallet WHERE uid=?",uid).first())return bad("payments_disabled",403);
 if(!localId(b.id)||!["create","check","resume"].includes(b.action)||Object.keys(b).sort().join()!==(b.action==="create"?"action,id,sku":"action,id"))return bad();
 const client=provider||new RazorpayTest(e);
 let o=await q("SELECT * FROM qa_orders WHERE id=? AND uid=?",b.id,uid).first();
 if(b.action==="create"){
  const pack=products.get(b.sku);
  if(!pack||o&&o.sku!==b.sku)return bad();
  if(!o){
   const insert=await q("INSERT OR IGNORE INTO qa_orders(id,uid,sku,paise,gems,status,created,updated) VALUES(?,?,?,?,?,'creating',?,?)",b.id,uid,b.sku,pack.paise,pack.gems,now(),now()).run();
   if(!insert.meta.changes)return bad("retry",409);
   o=await q("SELECT * FROM qa_orders WHERE id=? AND uid=?",b.id,uid).first();
   try{
    const order=await client.create(o);
    if(!orderId(order.id)||order.receipt!==o.id||order.currency!=="INR"||order.amount!==o.paise)throw Error("mismatch");
    o=await q("UPDATE qa_orders SET provider=?,status='pending',updated=? WHERE id=? AND status='creating' RETURNING *",order.id,now(),o.id).first();
   }catch{
    await q("UPDATE qa_orders SET status='failed',updated=? WHERE id=? AND status='creating'",now(),b.id).run();
    return bad("provider_unavailable",503);
   }
  }
 }
 if(!o)return bad("unknown_order",404);
 if(o.status==="creating"&&o.created<now()-90){
  await q("UPDATE qa_orders SET status='failed' WHERE id=? AND status='creating'",o.id).run();
  return ok({id:o.id,status:"failed"});
 }
 if(!o.provider)return ok({id:o.id,status:o.status});
 if(b.action!=="create"){
  const status=await settle(e.DB,o,client,{});
  if(b.action==="check"||status!=="pending")return ok({id:o.id,status});
 }
 return ok({id:o.id,status:o.status,...(o.status==="pending"?{ticket:await session(e,o)}:{})});
}
// Capture and any subsequent reversal share a monotone ledger. A stale event cannot
// restore refunded Gems. A single D1 batch rolls back every write on conflicts.
export async function settle(db,o,client,{pid,event,dispute,dismiss,kind}){
 const q=query(db);
 if(event&&await q("SELECT 1 FROM qa_events WHERE event=?",event).first())return o.status;
 const p=await client.lookup(o,pid||o.payment,dispute);
 if(kind==="refund.processed"&&!(p?.amount_refunded>0)||kind==="payment.captured"&&!p?.captured)throw Error("retry");
 let status=o.status, net=o.net;
 if(p){
  if(!paymentId(p.id)||p.order_id!==o.provider||p.amount!==o.paise||p.currency!=="INR"||pid&&pid!==p.id)throw Error("invalid receipt");
  if(["captured","refunded"].includes(p.status)){
   if(p.captured!==true||o.payment&&o.payment!==p.id)throw Error("capture mismatch");
   const refund=p.amount_refunded;
   if(!Number.isSafeInteger(refund)||refund<0||refund>o.paise||p.status==="refunded"&&refund!==o.paise)throw Error("refund mismatch");
   const entitlement=dispute?0:Math.floor(o.gems*(o.paise-refund)/o.paise);
   net=o.payment?Math.min(o.net,entitlement):entitlement;
   status=dispute||o.status==="chargeback"?"chargeback":net===0?"refunded":net<o.gems?"partial_refund":"captured";
  }else if(!o.payment)status=p.status==="failed"?"failed":"pending";
 }else if(!o.payment&&dismiss)status=dismiss;
 const delta=net-o.net, tx=crypto.randomUUID(), at=now();
 if(status===o.status&&!delta&&!event)return status;
 const batch=[];
 let condition="",args=[];
 if(delta){
  const row=await q("SELECT rev,state FROM brawl_qa_wallet WHERE uid=?",o.uid).first();
  const wallet=JSON.parse(row.state),total=wallet.gems-wallet.debt+delta;
  wallet.gems=Math.max(0,total);wallet.debt=Math.max(0,-total);
  batch.push(q("UPDATE brawl_qa_wallet SET state=?,rev=rev+1,marker=? WHERE uid=? AND rev=? AND EXISTS(SELECT 1 FROM qa_orders WHERE id=? AND version=?)",JSON.stringify(wallet),tx,o.uid,row.rev,o.id,o.version));
  condition=" AND EXISTS(SELECT 1 FROM brawl_qa_wallet WHERE uid=? AND marker=?)";args=[o.uid,tx];
 }
 const bound=net>0||["chargeback","refunded","partial_refund"].includes(status)?p?.id||o.payment:o.payment;
 batch.push(q("UPDATE qa_orders SET net=?,status=?,payment=?,version=version+1,marker=?,updated=? WHERE id=? AND version=?"+condition,net,status,bound,tx,at,o.id,o.version,...args));
 if(delta)batch.push(q("INSERT INTO brawl_qa_log SELECT ?,uid,?,?,?,0,?,? FROM qa_orders WHERE id=? AND marker=?",tx,tx,o.sku,at,delta,delta>0?p.id:"reverse:"+p.id+":"+net,o.id,tx));
 if(event)batch.push(q("INSERT INTO qa_events SELECT ?,id,status,? FROM qa_orders WHERE id=? AND marker=?",event,at,o.id,tx));
 const result=await db.batch(batch);
 if(!result[0].meta.changes)throw Error("retry");
 return status;
}
const page=`<!doctype html><html lang="en"><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1">
<title>NOVA BRAWL • TEST MODE</title>
<style>body{background:#181539;color:white;font:20px system-ui;text-align:center;margin:10vh auto;max-width:480px}h1{color:#ffcf45}button{border:0;border-radius:15px;background:#15d6a4;padding:18px 30px;color:#181539;font:bold 20px system-ui}</style>
<h1>NOVA • TEST MODE</h1><p>No real funds. Test wallet only.</p><p id="status">Checking test order…</p><button hidden>Open Razorpay Test Mode</button>
<script>
const ticket=location.hash.slice(1);history.replaceState(null,"",location.pathname);
const button=document.querySelector("button"),message=document.querySelector("p#status");
async function send(fields){
 const r=await fetch(location.pathname,{method:"POST",headers:{"Content-Type":"application/json"},body:JSON.stringify({ticket,...fields})});
 if(!r.ok)throw Error();return r.json();
}
function retry(){message.textContent="Verification pending. Return to NOVA BRAWL and tap Sync."}
async function done(fields){
 try{const r=await send(fields);message.textContent="TEST MODE • "+r.status+". Return to NOVA BRAWL and tap Sync."}catch{retry()}
}
send({action:"open"}).then(o=>{
 if(!o.key){retry();return}
 message.textContent=o.description+" • INR "+(o.amount/100).toFixed(2);
 const script=document.createElement("script");script.src="https://checkout.razorpay.com/v1/checkout.js";
 script.onerror=retry;script.onload=()=>{button.hidden=false};document.head.appendChild(script);
 button.onclick=()=>{
  button.hidden=true;let submitted=false;
  const checkout=new Razorpay({...o,handler:r=>{submitted=true;done({action:"callback",pid:r.razorpay_payment_id,order:r.razorpay_order_id,sig:r.razorpay_signature})},
   modal:{ondismiss:()=>{if(!submitted)done({action:"cancelled"})}}});
  checkout.on("payment.failed",()=>{submitted=true;done({action:"failed"})});checkout.open();
 };
}).catch(retry);
</script></html>`;
export async function external(req,e,op,quota,provider){
 if(!enabled(e))return bad("payments_disabled",403);
 if(op==="checkout"&&req.method==="GET")return new Response(page,{headers:{"Content-Type":"text/html; charset=utf-8","Cache-Control":"no-store","Referrer-Policy":"no-referrer","X-Frame-Options":"DENY","X-Content-Type-Options":"nosniff"}});
 if(req.method!=="POST"||!req.body||!req.headers.get("content-type")?.startsWith("application/json"))return bad();
 const raw=new Uint8Array(65536);let size=0;
 for await(const chunk of req.body){if(chunk.length+size>raw.length)return bad();raw.set(chunk,size);size+=chunk.length}
 const bytes=raw.subarray(0,size);
 if(op==="webhook"&&!await valid(e.RAZORPAY_WEBHOOK_SECRET,bytes,req.headers.get("x-razorpay-signature")))return bad("signature",401);
 let b;try{b=JSON.parse(new TextDecoder().decode(bytes))}catch{return bad()}
 if(!b||typeof b!=="object")return bad();
 const q=query(e.DB),client=provider||new RazorpayTest(e);
 if(op==="webhook"){
  if(!["payment.captured","payment.failed","refund.processed","payment.dispute.lost"].includes(b.event))return ok({ignored:true});
  const event=await sha(bytes);
  if(await q("SELECT 1 FROM qa_events WHERE event=?",event).first())return ok({duplicate:true});
  const dispute=b.event==="payment.dispute.lost"?b.payload?.dispute?.entity:null;
  const pid=dispute?.payment_id||b.payload?.refund?.entity?.payment_id||b.payload?.payment?.entity?.id;
  if(!paymentId(pid)||b.event==="payment.dispute.lost"&&!dispute?.id)return bad();
  if(!await quota([["qa:webhooks",60,30]]))return bad("limited",429);
  const p=await client.api("payments/"+pid);
  if(p.id!==pid||!orderId(p.order_id))return bad();
  const o=await q("SELECT * FROM qa_orders WHERE provider=?",p.order_id).first();
  if(!o)return ok({ignored:true});
  return ok({status:await settle(e.DB,o,client,{pid,event,dispute:dispute?.id,kind:b.event})});
 }
 const o=await openSession(e,b.ticket);
 if(!o||!orderId(o.provider))return bad("expired",401);
 if(!await quota([["qa:checkout:"+o.id,60,12]]))return bad("limited",429);
 if(b.action==="open"&&o.status==="pending")return ok({name:"NOVA BRAWL • TEST MODE",key:e.RAZORPAY_KEY_ID,order_id:o.provider,amount:o.paise,currency:"INR",description:o.gems+" test Gems"});
 if(["cancelled","failed"].includes(b.action))return ok({status:await settle(e.DB,o,client,{dismiss:b.action})});
 if(b.action!=="callback"||!paymentId(b.pid)||b.order!==o.provider||!await valid(e.RAZORPAY_KEY_SECRET,enc.encode(o.provider+"|"+b.pid),b.sig))return bad("signature",401);
 return ok({status:await settle(e.DB,o,client,{pid:b.pid})});
}
export async function sweep(e){
 if(!enabled(e))return;
 const client=new RazorpayTest(e);
 const rows=await query(e.DB)("SELECT * FROM qa_orders WHERE provider IS NOT NULL AND updated<unixepoch()-300 AND created>unixepoch()-86400 AND status IN ('pending','failed','cancelled') ORDER BY updated LIMIT 4").all();
 for(const o of rows.results){
  try{await settle(e.DB,o,client,{});await query(e.DB)("UPDATE qa_orders SET updated=unixepoch() WHERE id=?",o.id).run()}catch{/* retry next tick */}
 }
}
