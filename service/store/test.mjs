import {Miniflare} from 'miniflare'
import {readFileSync} from 'node:fs'
import assert from 'node:assert/strict'
import {signer,otp} from '../worker.mjs'
import {packs,now} from './shared.mjs'
const KEY=crypto.randomUUID(),PEPPER=crypto.randomUUID(),h=await signer(PEPPER),ADMIN_EMAIL='admin@example.invalid'
const common={modules:true,modulesRules:[{type:'ESModule',include:['**/*.mjs']}],compatibilityDate:'2025-09-01'}
let offline=false
const events=new Map()
async function forward(req){
 if(offline)return new Response(null,{status:503})
 const body=await req.clone().text()
 const {id,action}=JSON.parse(body)
 events.set(id+action,{method:'POST',body,headers:{signature:req.headers.get('signature')}})
 return (await mf.getWorker('bridge')).fetch(req)
}
const mf=new Miniflare({workers:[
 {...common,name:'store',scriptPath:'store/api.mjs',bindings:{KEY,ADMIN_EMAIL},d1Databases:{DB:'store'},serviceBindings:{ID:'nova',BRIDGE:forward}},
 {...common,name:'nova',scriptPath:'worker.mjs',bindings:{PEPPER},d1Databases:{DB:'nova'}},
 {...common,name:'bridge',scriptPath:'store/bridge.mjs',bindings:{KEY},d1Databases:{DB:'nova'}}]})
try{
const db=await mf.getD1Database('DB','nova'),store=await mf.getD1Database('DB','store')
for(const f of ['schema','economy','qa'])await db.exec(readFileSync(f+'.sql','utf8').trim())
await store.exec(readFileSync('store/migration.sql','utf8').trim())
const bridge=await mf.getWorker('bridge')
assert.equal((await bridge.fetch("https://private/delivery",{method:'POST',body:'{}',headers:{signature:'abcd'}})).status,403)
assert.equal((await mf.dispatchFetch("https://store.invalid/nova/state",{method:"POST",headers:{origin:'https://wrong.invalid','content-type':'application/json'},body:'{}'})).status,403)
const origin='https://store.invalid'
async function call(cookie,op,b={},status=200){
 const r=await mf.dispatchFetch(origin+'/nova/'+op,{method:'POST',headers:{origin,cookie,'content-type':'application/json'},body:JSON.stringify(b)})
 const data=await r.json()
 assert.equal(r.status,status,op+' '+r.status)
 return {...data,cookie:r.headers.get('set-cookie')?.split(';')[0]}
}
async function login(email,ttl=300){
 const challenge=await h(crypto.randomUUID()),code=otp(),key=await h('email',email)
 await db.prepare("INSERT OR REPLACE INTO challenges VALUES (?,?,?,?,0,?,NULL,'accepted')").bind(key,challenge,await h('otp','nova-brawl',key,challenge,'login',code),now()+ttl,'login').run()
 return call('','verify',{email,challenge,code},ttl<0?401:200)
}
await login(ADMIN_EMAIL,-1)
const admin=await login(ADMIN_EMAIL),qa=await login('qa@example.invalid')
await db.prepare('INSERT INTO brawl_qa_slot VALUES(1,?,0)').bind(qa.uid).run()
await db.prepare('INSERT INTO brawl_qa_wallet VALUES(?,88,?,NULL)').bind(qa.uid,JSON.stringify({coins:4075,gems:7305})).run()
const act=(action,id='')=>call(admin.cookie,'admin',{action,id})
const state=()=>call(qa.cookie,'state')
const buy=(sku,nonce=crypto.randomUUID(),status)=>call(qa.cookie,'order',{sku,nonce},status)
assert.equal((await state()).gems,7305)
await buy(30,undefined,403)
await call(qa.cookie,'admin',{action:'enable',id:''},403)
await act('authorize',qa.uid);await act('enable')
await call(admin.cookie,'order',{sku:30,nonce:crypto.randomUUID()},403)
await call(qa.cookie,'order',{sku:30,nonce:crypto.randomUUID(),price:1},403)
const nonce=crypto.randomUUID()
for(const [sku,price] of packs){
 const o=await buy(sku,sku===30?nonce:undefined)
 assert.equal(o.price,price)
 if(sku===30){
 assert.equal((await buy(30,nonce)).id,o.id)
 offline=true;assert.equal((await act('success',o.id)).delivery,'due');offline=false
 await Promise.all([act('retry',o.id),act('retry',o.id)])
 }else assert.equal((await act('success',o.id)).delivery,'delivered')
 await act('duplicate',o.id)
}
assert.equal((await state()).gems,10895)
const game=await mf.getWorker('nova')
const snapshot=await (await game.fetch("https://test/v1/nova-brawl/wallet",{method:"POST",headers:{"content-type":"application/json",authorization:"Bearer "+qa.cookie.split("=")[1]},body:"{}"})).json()
assert.equal(snapshot.wallet.gems,10895)
assert.equal(snapshot.wallet.coins,4075)
console.log('PASS six packs 7305 -> 10895, concurrent retries, duplicate events, outage')
await new Promise(r=>setTimeout(r,61000)) // respect NOVA ID IP limits
const delivered=(await state()).orders
const ledger=()=>db.prepare("SELECT count(*) n,sum(gems) net,sum(coins) coins FROM brawl_qa_log").first()
assert.deepEqual(await ledger(),{n:6,net:3590,coins:0})
for(const o of delivered){
 assert.equal((await act('refund',o.id)).delivery,'reversed')
 const reversal=events.get(o.id+'reverse')
 const send=event=>bridge.fetch('https://private/delivery',event)
 // Concurrent byte-for-byte retries after the original reversal committed.
 const replay=await Promise.all([send(reversal),send(reversal)])
 assert.deepEqual(replay.map(r=>r.status),[200,200])
 assert.equal((await send({...reversal,body:reversal.body+' '})).status,403)
 // A delayed credit with a fresh valid signature must not undo a refund.
 const credit=events.get(o.id+'credit')
 const signed=async changes=>{
  const body=JSON.stringify({...JSON.parse(credit.body),at:now(),...changes})
  const signature=(await import('node:crypto')).createHmac('sha256',KEY).update(body).digest('base64')
  return (await send({method:'POST',body,headers:{signature}})).status
 }
 assert.equal(await signed({}),200)
 assert.equal(await signed({at:now()-120}),403)
 assert.equal(await signed({price:1}),403)
 assert.equal(await signed({uid:admin.uid}),409)
}
assert.deepEqual(await ledger(),{n:12,net:0,coins:0})
assert.equal((await db.prepare('SELECT rev FROM brawl_qa_wallet').first()).rev,100)
console.log('PASS six double-refund replays and delayed credits, stale events, price and owner mismatches. 12 ledger entries, net zero.')
for(const a of ['failed','cancelled','timeout','pending']){
 const o=await buy(30)
 assert.equal((await act(a,o.id)).status,a)
}
assert.equal((await state()).gems,7305)
assert.equal((await call(admin.cookie,'state')).gems,0)
const pair=await Promise.all([buy(30),buy(80)])
await Promise.all(pair.map(o=>act('success',o.id)))
assert.equal((await state()).gems,7415)
await Promise.all(pair.map(o=>act('refund',o.id)))
assert.equal((await state()).gems,7305)
await act('disable')
await buy(30,undefined,403)
await call(qa.cookie,'logout')
await call(qa.cookie,'state',{},401)
const other=await login('other@example.invalid')
assert.equal((await call(other.cookie,'state')).orders.length,0)
console.log('PASS independent game wallet API, CSRF, invalid signature, concurrent purchases, disable, account switch')
console.log('PASS reversals -> 7305, failed/cancelled/timeout/pending, OTP expiry, logout, RBAC, isolation')
}finally{await mf.dispose()}
