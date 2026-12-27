import {run,position,validate,season,reward} from './season.mjs'
import {initial,catalog} from './economy.mjs'
import {Miniflare} from 'miniflare'
import {readFileSync} from 'node:fs'
import {verifier} from './replay_local.mjs'
import {signer} from './worker.mjs'
import assert from 'node:assert/strict'
const now=Math.floor(Date.now()/1000),c={...JSON.parse(readFileSync('../season.json')),start:now-86400}
const end=validate(c),nonce=()=>crypto.randomUUID().replaceAll('-','')
assert.equal(end-c.start,30*86400)
assert.equal(c.tiers.length,60)
assert.throws(()=>reward('1 Gems',0))
assert.throws(()=>validate({...c,bonus:['1 Gems']}))
assert.ok(catalog(1).every(i=>!i.gems))
for(let plan=0;plan<3;plan++){
 const w=initial(),op=b=>run(w,c,now,b,true)
 op({action:'read'})
 const p=w.seasons[c.id]
 if(plan)op({action:'activate',plan})
 if(plan===2){
  assert.equal(p.xp,5400)
  assert.ok(op({action:'activate',plan}).error)
  assert.equal(p.xp,5400)
 }
 p.xp=0
 let count=0
 for(const [xp] of c.tiers){
  const key=count*3
  p.xp+=xp-1
  assert.equal(position(c,p.xp).tier,count)
  assert.ok(op({action:'claim',key}).error)
  p.xp++;count++
  for(let i=0;i<3;i++){
   const claim={action:'claim',key:key+i}
   assert.equal(!op(claim).error,i<=plan)
   assert.ok(op(claim).error)
  }
 }
 assert.deepEqual([w.coins,w.gems],[[4155,0],[11750,25],[13510,35]][plan])
 console.log('PASS 60 tiers plan',plan,'coins',w.coins,'gems',w.gems,'claimed',p.taken.length)
 p.xp+=8400
 const old=w.gems
 assert.equal(op({action:'all'}).awards.length,3)
 assert.equal(w.gems,old)
}
const w=initial(),ev=(action,more={})=>run(w,c,now,{action,...more},true)
ev('read')
for(let j=0;j<20;j++){
 const ticket=ev('begin',{hero:0,mode:0,skill:1}).ticket
 const data={ticket,report:{win:true,damage:4100,heal:160,seconds:0}}
 ev('verified',data)
 assert.ok(ev('verified',data).error)
}
assert.equal(w.seasons.sky01.xp,5150)
assert.equal(ev('all').awards.length,position(c,5150).tier)
ev('activate',{plan:1})
assert.equal(ev('all').awards.length,position(c,5150).tier)
const before=w.coins
ev('activate',{plan:2})
assert.equal(w.seasons.sky01.xp,10550)
run(w,c,end,{action:'read'})
assert.ok(w.coins>before)
const saved=JSON.stringify(w)
run(w,c,end+1,{action:'read'})
assert.equal(saved,JSON.stringify(w))
assert.equal(run(w,{...c,id:'next',start:end},end-1,{action:'read'}).error,'not_started')
assert.equal(run(w,{...c,id:'next',start:end},end,{action:'read'}).xp,0)
assert.equal(w.seasons.sky01.closed,true)
console.log('PASS quest XP, retroactive claims, Plus once, expiry settlement, archive, new season')
const secret=crypto.randomUUID(),h=await signer(secret),token=await h('local','qa'),other=await h('local','ordinary')
const mf=new Miniflare({modules:true,modulesRules:[{type:'ESModule',include:['**/*.mjs']}],scriptPath:'worker.mjs',compatibilityDate:'2025-09-01',d1Databases:['DB'],bindings:{PEPPER:secret,PASS_STAGE:'isolated',PASS_CONFIG:JSON.stringify(c)},serviceBindings:{REPLAY:verifier},outboundService:()=>{throw Error('external disabled')}})
try{
 const db=await mf.getD1Database('DB')
 for(const name of ['schema','economy','qa','qa_provision','payments'])await db.exec(readFileSync(name+'.sql','utf8').trim())
 for(const [id,key] of [['qa',token],['ordinary',other]]){
  await db.prepare("INSERT INTO accounts VALUES(?,?,0)").bind(id,id).run()
  await db.prepare("INSERT INTO sessions(sid,uid,game,access,expires,access_exp) VALUES(?,?,'nova-brawl',?,unixepoch()+3600,unixepoch()+3600)").bind(id,id,await h('access',key)).run()
 }
 await db.exec("INSERT INTO brawl_qa_slot VALUES(1,'qa',0)")
 const call=async(b,key=token,op='season')=>(await mf.dispatchFetch('https://local.invalid/v1/nova-brawl/'+op,{method:'POST',body:JSON.stringify(b),headers:{'content-type':'application/json',authorization:'Bearer '+key}})).json()
 const read={id:c.id,action:'read'}
 assert.equal((await call(read,other)).error,'unavailable')
 assert.equal((await call(read,'invalid')).error,'unauthorized')
 assert.equal((await call({...read,action:'activate',plan:2})).error,'invalid')
 assert.equal((await call({...read,xp:27000})).error,'invalid')
 const env={PASS_STAGE:'isolated',PASS_CONFIG:JSON.stringify(c),DB:db}
 const activate=plan=>season(env,'qa',{...read,action:'activate',plan,nonce:nonce()},now,true)
 assert.equal((await activate(2)).xp,5400)
 assert.ok((await activate(2)).error)
 const claim={...read,action:'claim',key:3,nonce:nonce()}
 const race=await Promise.all([call(claim),call({...claim,nonce:nonce()})])
 assert.equal(race.filter(x=>!x.error).length,1)
 assert.ok((await call({...claim,nonce:nonce()})).error)
 assert.equal((await call({},token,'wallet')).wallet.coins,20)
 const all={...read,action:'all',nonce:nonce()}
 await call(all)
 const wallet=(await call({},token,'wallet')).wallet
 assert.ok((await call(all)).replay)
 assert.deepEqual((await call({},token,'wallet')).wallet,wallet)
 assert.equal((await call({},other,'wallet')).wallet.gems,0)
 const begin=await call({...read,action:'begin',nonce:nonce(),hero:0,mode:1,skill:1})
 const proof={...read,action:'finish',nonce:nonce(),ticket:begin.ticket,inputs:[[0,0,0,1],[2,1,0,1],[3,0,0,0]]}
 assert.ok((await call({...proof,damage:999})).error)
 assert.ok((await call({...proof,inputs:[[0,0,9,9]]})).error)
 await db.prepare("UPDATE brawl_qa_wallet SET state=json_set(state,'$.seasons.sky01.ticket.start',?) WHERE uid='qa'").bind(now-300).run()
 const result=await call(proof)
 assert.ok(result.xp>=5470,JSON.stringify(result))
 assert.ok((await call({...proof,nonce:nonce()})).error)
 console.log('PASS isolated D1, authenticated QA, concurrent claims, lost response retry, account isolation, Godot replay XP',result.xp)
}finally{await mf.dispose()}
