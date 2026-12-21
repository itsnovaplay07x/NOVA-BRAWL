// Future test-only adapter. Intentionally outside the deployed Worker dependency graph.
// Merchant approval required before connecting a sandbox to any client.
export const proposal={gems30:2900,gems80:7900,gems170:14900,gems360:29900,gems950:74900,gems2000:149900};
export class RazorpayTest {
 constructor(id,secret){
  if(!/^rzp_test_[a-zA-Z0-9]+$/.test(id)||!secret)throw Error("test account required");
  this.auth="Basic "+btoa(id+":"+secret);
 }
 async api(path,body){
  const r=await fetch("https://api.razorpay.com/v1/"+path,{method:body?"POST":"GET",redirect:"error",headers:{Authorization:this.auth,"Content-Type":"application/json"},body:body?JSON.stringify(body):undefined});
  if(!r.ok)throw Error("provider unavailable");
  return r.json();
 }
 async create(id,sku){
  if(!Object.hasOwn(proposal,sku))throw Error("sku");
  return this.api("orders",{receipt:id,currency:"INR",amount:proposal[sku],partial_payment:false});
 }
 async verify(order){
  if(!/^order_[a-zA-Z0-9]+$/.test(order.provider_id))throw Error("order");
  const p=await this.api("orders/"+order.provider_id);
  if(p.receipt!==order.id||p.currency!=="INR"||p.amount!==proposal[order.sku])throw Error("order mismatch");
  const {items}=await this.api("orders/"+order.provider_id+"/payments");
  return items.find(x=>x.captured)||items[0]||{status:"pending"};
 }
}
// Server polling only. The stored merchant order is bound to the authenticated UID.
// A verified refund or chargeback reverses a prior credit, recording any shortfall.
export async function reconcile(db,uid,id,provider){
 const q=(sql,...v)=>db.prepare(sql).bind(...v);
 const o=await q("SELECT * FROM brawl_orders WHERE uid=? AND id=?",uid,id).first();
 if(!o||!Object.hasOwn(proposal,o.sku))throw Error("unknown order");
 const p=await provider.verify(o);
 if(p.order_id && p.order_id!==o.provider_id)throw Error("invalid order");
 const terminal=["refunded","chargeback"];
 if(terminal.includes(o.status))return o.status;
 if(["pending","created","authorized","cancelled","failed"].includes(p.status)){
  await q("UPDATE brawl_orders SET status=? WHERE id=? AND status NOT IN ('captured','refunded','chargeback')",p.status,id).run();
  return p.status;
 }
 if(!["captured",...terminal].includes(p.status)||p.currency!=="INR"||p.amount!==proposal[o.sku]||p.order_id!==o.provider_id||!/^pay_[a-zA-Z0-9]+$/.test(p.id)||!p.captured)throw Error("invalid receipt");
 const reverse=terminal.includes(p.status)||p.amount_refunded>0;
 const status=reverse?(p.status==="chargeback"?"chargeback":"refunded"):"captured";
 if(o.status===status)return status;
 const prev=await q("SELECT nonce FROM brawl_log WHERE receipt=?",p.id).first();
 if(prev&&prev.nonce!=="credit:"+id)throw Error("duplicate");
 if(reverse&&!prev){
  await q("UPDATE brawl_orders SET status=? WHERE id=? AND status=?",status,id,o.status).run();
  return status;
 }
 const row=await q("SELECT rev,state FROM brawl_wallet WHERE uid=?",uid).first(), w=JSON.parse(row.state);
 const n=Number(o.sku.slice(4))*(reverse?-1:1), balance=w.gems-w.debt+n;
 w.gems=Math.max(0,balance);w.debt=Math.max(0,-balance);
 const tx=crypto.randomUUID();
 const [u]=await db.batch([
  q("UPDATE brawl_wallet SET rev=rev+1,state=?,marker=? WHERE uid=? AND rev=? AND EXISTS(SELECT 1 FROM brawl_orders WHERE id=? AND status=?)",JSON.stringify(w),tx,uid,row.rev,id,o.status),
  q("INSERT INTO brawl_log SELECT ?,uid,?,?,unixepoch(),0,?,? FROM brawl_wallet WHERE uid=? AND marker=?",tx,(reverse?"reverse:":"credit:")+id,o.sku,n,(reverse?"reverse:":"")+p.id,uid,tx),
  q("UPDATE brawl_orders SET status=? WHERE id=? AND EXISTS(SELECT 1 FROM brawl_wallet WHERE uid=? AND marker=?)",status,id,uid,tx)
 ]);
 if(!u.meta.changes)throw Error("retry");
 return status;
}
