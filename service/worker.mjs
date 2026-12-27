import {season} from "./season.mjs";
import {profile} from "./profile.mjs";
import * as pay from "./sandbox.mjs";
import {economy} from "./economy.mjs";
const game="nova-brawl", prefix="/v1/"+game+"/";
const json=(body,status=200)=>Response.json(body,{status,headers:{"Cache-Control":"no-store","X-Content-Type-Options":"nosniff"}});
const fail=(error,status=400,wait=0)=>json({error,wait},status);
const hex=a=>Array.from(a,x=>x.toString(16).padStart(2,"0")).join("");
const random=()=>hex(crypto.getRandomValues(new Uint8Array(32)));
const valid=s=>typeof s==="string" && /^[0-9a-f]{64}$/.test(s);
const enc=new TextEncoder();
export function otp(){
  const v=new Uint32Array(1);
  do crypto.getRandomValues(v); while(v[0]>=4294000000);
  return String(v[0]%1000000).padStart(6,"0");
}
export async function signer(secret){
  const key=await crypto.subtle.importKey("raw",enc.encode(secret),{name:"HMAC",hash:"SHA-256"},false,["sign"]);
  return async (...parts)=>hex(new Uint8Array(await crypto.subtle.sign("HMAC",key,enc.encode(JSON.stringify(parts)))));
}
const ready=e=>!!(e.BREVO_FROM && e.BREVO_KEY);
async function deliver(env,email,code,purpose){
  const action=purpose==="delete"?"confirm permanent deletion of your NOVA ID":"sign in to NOVA BRAWL";
  const textContent="Use this code to "+action+": "+code+". Expires in 5 minutes. Never share it. If you did not request this, ignore this email.";
  const htmlContent=`<div style="background:#191639;padding:32px;font:17px Arial;color:white"><h1 style="color:#ffcf27">NOVA <span style="color:#57faff">ID</span></h1><p>Use this code to ${action}.</p><div style="background:#5630cd;text-align:center;padding:20px;font:bold 32px monospace;letter-spacing:5px">${code}</div><p>Expires in 5 minutes. Never share your code.</p><small>If you did not request this, ignore this email.</small></div>`;
  const res=await fetch("https://api.brevo.com/v3/smtp/email",{method:"POST",redirect:"manual",signal:AbortSignal.timeout(10000),
    headers:{"api-key":env.BREVO_KEY,"content-type":"application/json"},
    body:JSON.stringify({sender:{name:"NOVA ID",email:env.BREVO_FROM},to:[{email}],subject:"NOVA ID • "+(purpose==="delete"?"Deletion confirmation":"Your sign-in code"),textContent,htmlContent,headers:{"X-Mailin-custom":"nova-id"}})});
  return res.status===201 && !!(await res.json()).messageId;
}
export async function reserve(db,now,rules){
    const items=rules.map(([k,s,m])=>{
      const until=s===0?now+60:now-now%s+s;
      const id=s===0?k:k+":"+until;
      return db.prepare("INSERT INTO limits VALUES(?,1,?) ON CONFLICT(k) DO UPDATE SET n=CASE WHEN until<=? THEN 1 ELSE n+1 END,until=excluded.until WHERE n<? OR until<=? RETURNING n").bind(id,until,now,m,now);
    });
    const results=await db.batch(items);
    return results.every(r=>r.results.length===1);
  }
export async function handle(req,e){
  const path=new URL(req.url).pathname;
  if(path==="/health")return json({service:"NOVA ID",sender_configured:ready(e)});
  if(!path.startsWith(prefix))return fail("not_found",404);
  const op=path.slice(prefix.length);
  if(["checkout","webhook"].includes(op))return pay.external(req,e,op,rules=>reserve(e.DB,Math.floor(Date.now()/1000),rules));
  if(req.method!=="POST"||!["season","profile","wallet","purchase","payment","send","verify","refresh","logout","me","revoke-all"].includes(op))return fail("not_found",404);
  const limit=op==="season"&&e.PASS_STAGE==="isolated"?196608:2048;
  if(!req.headers.get("content-type")?.startsWith("application/json")||Number(req.headers.get("content-length"))>limit||!req.body)return fail("invalid");
  const reader=req.body.getReader(), bytes=new Uint8Array(limit);
  let count=0,b;
  while(true){
    const {done,value}=await reader.read();if(done)break;
    if(count+value.length>limit)return fail("invalid");
    bytes.set(value,count);count+=value.length;
  }
  try{b=JSON.parse(new TextDecoder().decode(bytes.subarray(0,count)))}catch{return fail("invalid")}
  if(!b || typeof b!=="object")return fail("invalid");
  const now=Math.floor(Date.now()/1000), db=e.DB, mac=await signer(e.PEPPER);
  const q=(sql,...v)=>db.prepare(sql).bind(...v);
  const ip=await mac("ip",req.headers.get("CF-Connecting-IP")||"unknown");
  const quota=rules=>reserve(db,now,rules);
  if(!await quota([["all",60,500]])||!await quota([["ip:"+ip,60,45]]))return fail("limited",429,60);
  async function identity(){
    const header=req.headers.get("Authorization")||"";
    if(!/^Bearer [a-f0-9]{64}$/.test(header))return null;
    return q("SELECT s.sid,s.uid,a.email FROM sessions s JOIN accounts a ON a.uid=s.uid WHERE access=? AND game=? AND access_exp>? AND expires>?",await mac("access",header.slice(7)),game,now,now).first();
  }
  if(["season","profile","wallet","purchase","payment"].includes(op)){
    const s=await identity(); if(!s)return fail("unauthorized",401);
    if(!await quota([["wallet:"+s.uid,60,30]]))return fail("limited",429,60);
    if(op==="season"){const a=await season(e,s.uid,b,now);return json(a,a.error?409:200)}
    if(op==="profile")return e.PROFILE_SYNC==="enabled"?profile(db,s.uid,b,json,fail):fail("not_found",404);
    if(op==="payment"){
      if(!await quota([["qa:payment:"+s.uid,60,12]]))return fail("limited",429);
      return pay.payment(e,s.uid,b);
    }
    const result=await economy(db,s.uid,b,now,op);
    if(result.test_wallet&&e.PASS_STAGE==="isolated"&&e.PASS_CONFIG)result.pass_config=JSON.parse(e.PASS_CONFIG);
    if(e.PROFILE_SYNC==="enabled")result.profile_sync=true;
    if(result.items){
      const active=result.test_wallet&&pay.enabled(e);
      result.items.push(...pay.catalog(active));
      if(active)result.orders=await pay.orders(db,s.uid);
    }
    return json(result,result.error?409:200);
  }
  if(["me","revoke-all","logout"].includes(op)){
    const s=await identity();
    if(!s)return fail("unauthorized",401);
    if(op==="logout")await q("DELETE FROM sessions WHERE sid=?",s.sid).run();
    if(op==="revoke-all")await q("DELETE FROM sessions WHERE uid=?",s.uid).run();
    return json({uid:s.uid});
  }
  if(op==="refresh"){
    if(!valid(b.refresh)||!valid(b.nonce))return fail("unauthorized",401);
    const old=await mac("refresh",b.refresh), refresh=await mac("rotate",b.refresh,b.nonce), access=await mac("renew",b.refresh,b.nonce);
    const hash=await mac("refresh",refresh), retry=await mac("nonce",b.nonce);
    const session=await q("UPDATE sessions SET previous=refresh,retry=?,retry_until=?,access=?,refresh=?,access_exp=?,expires=? WHERE refresh=? AND expires>? AND game=? RETURNING uid",retry,now+600,await mac("access",access),hash,now+900,now+2592000,old,now,game).first()
      ||await q("SELECT uid FROM sessions WHERE previous=? AND retry=? AND refresh=? AND retry_until>? AND game=?",old,retry,hash,now,game).first();
    if(!session)return fail("unauthorized",401);
    return json({uid:session.uid,access,refresh});
  }
  const email=typeof b.email==="string"?b.email.trim().toLowerCase():"";
  if(email.length>254||!/^[-a-z0-9.!#$%&'*+/=?^_{}|~]{1,64}@[a-z0-9-]+(?:\.[a-z0-9-]+)+$/.test(email)||email.includes(".."))return fail("email");
  const id=await mac("email",email), purpose=b.purpose==="delete"?"delete":"login";
  let owner;
  if(purpose==="delete"){
    owner=await identity();
    if(!owner)return fail("unauthorized",401);
    if(owner.email!==id)return fail("account_mismatch",403);
  }
  if(op==="send"){
    if(!ready(e))return fail("sender_unavailable",503);
    if(!await quota([["mail-ip:"+ip,3600,15],["mail-minute",60,12]]))return fail("limited",429,60);
    if(!await quota([["cool:"+id,0,1]]))return fail("cooldown",429,60);
    if(!await quota([["mail:"+id,3600,6],["day:"+id,86400,15]]))return fail("limited",429,60);
    if(!await quota([["dispatch",86400,270]]))return fail("daily_limit",429,86400-now%86400);
    const code=otp(),challenge=random(),proof=await mac("otp",game,id,challenge,purpose,code);
    await q("INSERT OR REPLACE INTO challenges VALUES(?,?,?,?,0,?,NULL,'pending')",id,challenge,proof,now+300,purpose).run();
    let accepted=false;
    try{accepted=await deliver(e,email,code,purpose)}catch{}
    await q("UPDATE challenges SET delivery=? WHERE id=?",accepted?"accepted":"failed",challenge).run();
    return accepted?json({challenge,wait:60}):fail("delivery_failed",503,60);
  }
  if(!valid(b.challenge)||typeof b.code!=="string"||!/^\d{6}$/.test(b.code))return fail("invalid_code");
  if(!await quota([["check:"+id,3600,35],["verify-ip:"+ip,3600,120]]))return fail("limited",429,60);
  const mark=random(), proof=await mac("otp",game,id,b.challenge,purpose,b.code);
  const claim=q("UPDATE challenges SET tries=tries+1, used=CASE WHEN proof=? THEN ? END WHERE email=? AND id=? AND purpose=? AND expires>? AND tries<5 AND used IS NULL AND delivery='accepted'",proof,mark,id,b.challenge,purpose,now);
  if(owner){
    const [,deleted]=await db.batch([claim,q("DELETE FROM accounts WHERE uid=? AND email=? AND EXISTS(SELECT 1 FROM challenges WHERE email=? AND used=?) RETURNING uid",owner.uid,id,id,mark),q("DELETE FROM challenges WHERE used=? AND email=?",mark,id)]);
    return deleted.results.length?json({deleted:true}):fail("invalid_code");
  }
  const access=random(),refresh=random();
  const [, ,issued]=await db.batch([claim,
    q("INSERT OR IGNORE INTO accounts SELECT email,?,? FROM challenges WHERE email=? AND used=?",crypto.randomUUID(),now,id,mark),
    q("INSERT INTO sessions SELECT ?,a.uid,?,?,?,NULL,NULL,NULL,?,? FROM accounts a JOIN challenges c ON a.email=c.email WHERE a.email=? AND c.used=? RETURNING uid",random(),game,await mac("access",access),await mac("refresh",refresh),now+900,now+2592000,id,mark)]);
  const account=issued.results[0];
  return account?json({uid:account.uid,access,refresh}):fail("invalid_code");
}
export default {
  async fetch(req,e){try{return await handle(req,e)}catch{return fail("unavailable",503)}},
  async scheduled(_,e){
    if(e.PASS_STAGE==="isolated"&&e.PASS_CONFIG){const c=JSON.parse(e.PASS_CONFIG);const slot=await e.DB.prepare("SELECT uid FROM brawl_qa_slot").first();if(slot)await season(e,slot.uid,{id:c.id,action:"read"},Math.floor(Date.now()/1000))}
    await pay.sweep(e);
    const now=Math.floor(Date.now()/1000);
    await e.DB.batch(["limits WHERE until","sessions WHERE expires","challenges WHERE expires"].map(t=>e.DB.prepare("DELETE FROM "+t+"<=?").bind(now)));
  }
};
