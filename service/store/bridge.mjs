// Private binding only. A committed ledger entry is also the replay marker.
import {mac,now,packs} from './shared.mjs'
export default {async fetch(req,e){
 try{
 const bytes=await req.arrayBuffer()
 const sig=Uint8Array.from(atob(req.headers.get('signature')),x=>x.charCodeAt(0))
 if(!await crypto.subtle.verify('HMAC',await mac(e.KEY),sig,bytes))throw Error()
 const {id,uid,sku,price,at,action}=JSON.parse(new TextDecoder().decode(bytes))
 if(!Number.isInteger(at)||Math.abs(now()-at)>60||!packs.has(sku)||packs.get(sku)!==price||!['credit','reverse'].includes(action)||!/^[a-f0-9-]{36}$/.test(id))throw Error()
 const q=(sql,...a)=>e.DB.prepare(sql).bind(...a)
 const marker=crypto.randomUUID(),tx='ot12:'+id+':'+action,delta=action==='credit'?sku:-sku
 const [,r]=await e.DB.batch([
 q(`UPDATE brawl_qa_wallet SET state=json_set(state,'$.gems',json_extract(state,'$.gems')+?),rev=rev+1,marker=?
 WHERE uid=? AND uid IN(SELECT uid FROM brawl_qa_slot) AND json_extract(state,'$.gems')+?>=0
 AND NOT EXISTS(SELECT 1 FROM brawl_qa_log WHERE tx=?)
 AND (?>0 OR EXISTS(SELECT 1 FROM brawl_qa_log WHERE tx=? AND uid=? AND gems=?))`,delta,marker,uid,delta,tx,delta,'ot12:'+id+':credit',uid,sku),
 q(`INSERT INTO brawl_qa_log(tx,uid,nonce,sku,at,coins,gems)
 SELECT ?,uid,?,?,?,0,? FROM brawl_qa_wallet WHERE uid=? AND marker=?`,tx,tx,'store:'+action,now(),delta,uid,marker),
 q('SELECT tx FROM brawl_qa_log WHERE tx=? AND uid=? AND gems=?',tx,uid,delta)
 ]).then(a=>[a[0],a[2]])
 return new Response(null,{status:r.results.length?200:409})
 }catch{return new Response(null,{status:403})}
}}
