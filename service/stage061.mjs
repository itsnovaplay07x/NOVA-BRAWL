import {delta} from './delta.mjs'
import {season,validate} from './season.mjs'
import {initial,economy} from './economy.mjs'
const reply=(x,status=200)=>Response.json(x,{status,headers:{'Cache-Control':'no-store'}})
const bad=(error,status=400)=>reply({error},status)
const hash=async text=>Array.from(new Uint8Array(await crypto.subtle.digest("SHA-256",new TextEncoder().encode(text))),n=>n.toString(16).padStart(2,'0')).join('')
const clock=()=>Math.floor(Date.now()/1000)
const stmt=(db,sql,...args)=>db.prepare(sql).bind(...args)
const validToken=t=>/^Bearer [0-9a-f]{64}$/.test(t)
async function report(e,b,now){
 const job=await stmt(e.DB,'SELECT * FROM replays WHERE id=?',b.id).first()
 if(!job)return bad('unknown',404)
 const report=b.report
 if(report!==null&&(!report||typeof report.win!=='boolean'||![report.damage,report.heal,report.seconds].every(x=>Number.isSafeInteger(x)&&x>=0)))return bad('invalid_report')
 const result=report?await season(e,job.uid,{action:'verified',id:JSON.parse(e.PASS_CONFIG).id,ticket:job.id,nonce:job.id.replaceAll('-',''),report},job.submitted,true):{error:'rejected'}
 if(result.error!=='stale')await stmt(e.DB,'DELETE FROM replays WHERE id=?',job.id).run()
 return reply({accepted:!result.error,error:result.error,xp:result.xp})
}
async function user(e,token){
 if(!validToken(token))return null
 const res=await e.IDENTITY.fetch('https://nova-id.parshuram843121.workers.dev/v1/nova-brawl/me',{method:'POST',headers:{authorization:token,'content-type':'application/json'},body:'{}',redirect:'manual'})
 if(res.status===401)return null
 if(!res.ok)throw Error('auth offline')
 const {uid}=await res.json()
 if(!uid||typeof uid!=='string')return null
 return hash('pass061:'+uid)
}
async function main(req,e){
 const now=clock(), path=new URL(req.url).pathname
 const cfg=JSON.parse(e.PASS_CONFIG),end=validate(cfg)
 if(path==='/health')return reply({stage:'pass061',now,start:cfg.start,end,active:now>=cfg.start&&now<end,payments:false})
 if(req.method!=='POST'||!req.headers.get('content-type')?.startsWith('application/json'))return bad('invalid')
 const auth=req.headers.get('authorization')||''
 if(!validToken(auth))return bad('unauthorized',401)
 const length=Number(req.headers.get('content-length'))
 if(!length||length>196608)return bad('size')
 const b=await req.json()
 if(!b||typeof b!=='object'||Array.isArray(b))return bad('invalid')
 if(path==='/private/job'||path==='/private/report'){
  if(await hash(auth.slice(7))!==e.VERIFIER)return bad('unauthorized',401)
  if(path.endsWith('/report'))return report(e,b,now)
  const job=await e.DB.prepare('SELECT id,payload FROM replays ORDER BY submitted LIMIT 1').first()
  return reply(job?{id:job.id,payload:JSON.parse(job.payload)}:{})
 }
 if(!['/wallet','/season','/layout','/profile','/purchase','/sync'].includes(path))return bad('disabled',403)
 const ip=await hash((req.headers.get('CF-Connecting-IP')||'local')+Math.floor(now/60))
 const limit=await stmt(e.DB,'INSERT INTO throttle(k,n) VALUES(?,1) ON CONFLICT(k) DO UPDATE SET n=n+1 RETURNING n',ip).first()
 if(limit.n>45)return bad('rate',429)
 const uid=await user(e,auth)
 if(!uid)return bad('unauthorized',401)
 const q=(s,...v)=>stmt(e.DB,s,...v)
 if(!await q('SELECT 1 FROM brawl_qa_slot WHERE uid=? AND enabled=1',uid).first())return bad('qa_only',403)
 if(['/sync','/layout','/profile','/purchase'].includes(path))return delta(e,uid,path,b,now,cfg,end)
 await q('INSERT OR IGNORE INTO brawl_qa_wallet(uid,state) VALUES(?,?)',uid,JSON.stringify({...initial(),power:[1,1,1,1,1]})).run()
 const job=await q('SELECT id FROM replays WHERE uid=?',uid).first()
 if(path==='/wallet'){
  if(Object.keys(b).length)return bad('invalid')
  const row=await q('SELECT state,rev FROM brawl_qa_wallet WHERE uid=?',uid).first()
  return reply({wallet:JSON.parse(row.state),revision:row.rev,test_wallet:true,pass_config:cfg,items:[],history:[],now,expires:end})
 }
 if(b.id!==cfg.id)return bad('wrong_season',409)
 if(job&&['finish','begin'].includes(b.action))return bad('verifying',409)
 if(b.action==='finish'){
  if(Object.keys(b).sort().join(',')!=='action,id,inputs,nonce,ticket'||!Array.isArray(b.inputs)||b.inputs.length<3||b.inputs.length>6400||now>=end)return bad('invalid')
  const w=JSON.parse((await q('SELECT state FROM brawl_qa_wallet WHERE uid=?',uid).first()).state)
  const ticket=w.seasons?.[cfg.id]?.ticket
  if(!ticket||ticket.id!==b.ticket||now-ticket.start>900)return bad('invalid_ticket',409)
  const inserted=await q("INSERT OR IGNORE INTO replays(id,uid,submitted,payload) SELECT ?,uid,?,? FROM brawl_qa_wallet WHERE uid=? AND json_extract(state,?)=?",ticket.id,now,JSON.stringify({ticket,inputs:b.inputs}),uid,'$.seasons.'+cfg.id+'.ticket.id',ticket.id).run()
  if(!inserted.meta.changes)return bad('verifying',409)
  return reply({queued:true,id:cfg.id},202)
 }
 const activate=b.action==='activate'
 if(activate&&(Object.keys(b).sort().join(',')!=='action,id,nonce,plan'||![1,2].includes(b.plan)||now>=end))return bad('invalid')
 const result=await season(e,uid,b,now,activate)
 if(result.error)return bad(result.error,409)
 if(['claim','all'].includes(b.action)){
  const wallet=await economy(e.DB,uid,{},now,'wallet')
  result.balance={...wallet,pass_config:cfg,profile_sync:true}
 }
 return reply({...result,verifying:!!job})
}
export default {
 async fetch(req,e){try{return await main(req,e)}catch{return bad('unavailable',503)}},
 async scheduled(event,e){
  await e.DB.prepare('DELETE FROM throttle').run()
  const c=JSON.parse(e.PASS_CONFIG)
  if(clock()>=validate(c))for(const {uid} of (await e.DB.prepare('SELECT uid FROM brawl_qa_wallet').all()).results)await season(e,uid,{action:'read',id:c.id},clock())
 }
}
