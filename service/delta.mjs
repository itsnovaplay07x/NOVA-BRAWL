import {profile} from './profile.mjs'
import {economy,initial} from './economy.mjs'
import {season} from './season.mjs'
const answer=(obj,code=200)=>Response.json(obj,{status:code,headers:{'Cache-Control':'no-store'}})
export async function delta(e,uid,path,b,now,cfg,end){
 const db=e.DB
 if(path==='/layout')return layout(db,uid,b)
 const fail=(error,status=400)=>answer({error},status)
 if(path==='/profile')return profile(db,uid,b,answer,fail)
 if(path==='/purchase'){
  if(!/^(?:gift\.|deal\.|pair\.|stash\.|duo\.|coins|skin|box|equip|default|level|avatar)/.test(b.sku))return fail('blocked')
  const d=await economy(db,uid,b,now,'purchase')
  return d.error?fail(d.error,409):answer({...d,pass_config:cfg,profile_sync:true})
 }
 if(Object.keys(b).join()!=='cursor'||typeof b.cursor!=='string'||b.cursor.length>128)return fail('invalid')
 const version=()=>db.prepare(`SELECT w.rev,coalesce(l.rev,0) AS lr,l.body,coalesce(p.revision,0) AS profile,
 EXISTS(SELECT 1 FROM replays WHERE uid=w.uid) AS pending
 FROM brawl_qa_wallet w LEFT JOIN qa_controls l USING(uid) LEFT JOIN brawl_profiles p USING(uid) WHERE w.uid=?`).bind(uid).first()
 let v=await version()
 if(!v){
  await db.prepare('INSERT OR IGNORE INTO brawl_qa_wallet(uid,state) VALUES(?,?)').bind(uid,JSON.stringify({...initial(),power:[1,1,1,1,1]})).run()
  v=await version()
 }
 const cursor=[cfg.id,cfg.start,Math.floor(now/86400),now>=end,v.rev,v.profile,v.pending,v.lr].join('.')
 const meta={cursor,verifying:!!v.pending}
 if(b.cursor===cursor)return answer(meta)
 const s=await season(e,uid,{action:'read',id:cfg.id},now)
 if(s.error)return fail(s.error,409)
 const w=await economy(db,uid,{},now,'wallet')
 const p=await profile(db,uid,{revision:0},x=>x,fail)
 return answer({...w,...meta,layout:v.body?JSON.parse(v.body):null,lr:v.lr,profile:p,season:s,pass_config:cfg,profile_sync:true})
}

async function layout(db,uid,b){
 const within=(x,l,h)=>Number.isFinite(x)&&x>=l&&x<=h
 const c=b.layout
 const list=(v,f)=>Array.isArray(v)&&v.length===4&&v.every(f)
 if(Object.keys(b).sort().join()!=='layout,rev'||!Number.isSafeInteger(b.rev)||b.rev<0||!c||
 Object.keys(c).sort().join()!=='aim,alpha,attack_float,dead,floating,move,pos,rad'||
 ![c.attack_float,c.floating].every(x=>typeof x==='boolean')||
 !within(c.move,.5,2)||!within(c.aim,.5,2)||!within(c.dead,0,.45)||
 !list(c.rad,x=>within(x,32,110))||!list(c.alpha,x=>within(x,.25,1))||
 !list(c.pos,(p,i)=>Array.isArray(p)&&p.length===2&&within(p[0],c.rad[i],1280-c.rad[i])&&within(p[1],64+c.rad[i],720-c.rad[i])))return answer({error:'invalid'},400)
 const body=JSON.stringify(c)
 const result=await (b.rev===0?db.prepare('INSERT OR IGNORE INTO qa_controls VALUES(?,1,?) RETURNING rev').bind(uid,body):
 db.prepare('UPDATE qa_controls SET rev=rev+1,body=? WHERE uid=? AND rev=? RETURNING rev').bind(body,uid,b.rev)).first()
 if(result)return answer(result)
 const row=await db.prepare('SELECT rev,body FROM qa_controls WHERE uid=?').bind(uid).first()
 return answer({rev:row?.rev||0},row?.body===body?200:409)
}
