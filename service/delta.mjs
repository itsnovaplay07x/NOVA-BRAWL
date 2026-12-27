import {profile} from './profile.mjs'
import {economy,initial} from './economy.mjs'
import {season} from './season.mjs'
const answer=(obj,code=200)=>Response.json(obj,{status:code,headers:{'Cache-Control':'no-store'}})
export async function delta(e,uid,path,b,now,cfg,end){
 const db=e.DB
 const fail=(error,status=400)=>answer({error},status)
 if(path==='/profile')return profile(db,uid,b,answer,fail)
 if(path==='/purchase'){
  if(!/^(?:gift\.|deal\.|pair\.|stash\.|duo\.|coins|skin|box|equip|default|level|avatar)/.test(b.sku))return fail('blocked')
  const d=await economy(db,uid,b,now,'purchase')
  return d.error?fail(d.error,409):answer({...d,pass_config:cfg,profile_sync:true})
 }
 if(Object.keys(b).join()!=='cursor'||typeof b.cursor!=='string'||b.cursor.length>128)return fail('invalid')
 const version=()=>db.prepare(`SELECT w.rev,coalesce(p.revision,0) AS profile,
 EXISTS(SELECT 1 FROM replays WHERE uid=w.uid) AS pending
 FROM brawl_qa_wallet w LEFT JOIN brawl_profiles p USING(uid) WHERE w.uid=?`).bind(uid).first()
 let v=await version()
 if(!v){
  await db.prepare('INSERT OR IGNORE INTO brawl_qa_wallet(uid,state) VALUES(?,?)').bind(uid,JSON.stringify({...initial(),power:[1,1,1,1,1]})).run()
  v=await version()
 }
 const cursor=[cfg.id,cfg.start,Math.floor(now/86400),now>=end,v.rev,v.profile,v.pending].join('.')
 const meta={cursor,verifying:!!v.pending}
 if(b.cursor===cursor)return answer(meta)
 const s=await season(e,uid,{action:'read',id:cfg.id},now)
 if(s.error)return fail(s.error,409)
 const w=await economy(db,uid,{},now,'wallet')
 const p=await profile(db,uid,{revision:0},x=>x,fail)
 return answer({...w,...meta,profile:p,season:s,pass_config:cfg,profile_sync:true})
}
