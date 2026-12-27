import {initial} from './economy.mjs'
import {run,validate,position} from './season.mjs'
import {readFileSync} from 'node:fs'
import assert from 'node:assert/strict'
const start=1700000000
const config={...JSON.parse(readFileSync('../season.json')),start}
const end=validate(config)
const w=initial()
let now=start
const op=(action,body={})=>run(w,config,now,{action,...body},true)
assert.equal(run(w,config,start-1,{action:'read'}).error,'not_started')
assert.equal(op('read').xp,0)
function match(){
 const ticket=op('begin',{mode:0,hero:0,skill:1}).ticket
 return op('verified',{ticket,report:{seconds:0,damage:80000,heal:3000,win:true}})
}
assert.equal(match().xp,1300)
assert.equal(match().xp,1400)
assert.equal(match().xp,1650)
assert.equal(match().xp,1750)
now+=86400
assert.equal(match().xp,2000)
now=start+7*86400
assert.equal(match().xp,3300)
op('activate',{plan:1})
for(let i=0;i<14;i++)match()
assert.equal(op('read').progress.at(-1),14)
const prior=op('read').xp
assert.equal(match().xp,prior+1100)
assert.equal(match().xp,prior+1200)
console.log('PASS UTC season-anchored daily / weekly boundaries, premium starts after entitlement, one award per objective')
const next={...config,id:'sky02',start:end}
assert.equal(run(w,next,end,{action:'read'}).error,'previous_not_closed')
const second=initial()
second.coins=983;second.gems=43
const call=(action,data={})=>run(second,config,start,{action,...data},true)
call('read')
const p=second.seasons.sky01
p.xp=27000+2799
assert.equal(call('claim',{key:-1}).error,'locked_or_taken')
p.xp++
assert.equal(call('claim',{key:-1}).awards[0],'100 Coins')
assert.equal(call('claim',{key:-1}).error,'locked_or_taken')
p.xp+=2*2800
assert.equal(call('all').awards.length,62)
assert.equal(second.coins,983+4155+500)
assert.equal(second.gems,43)
assert.equal(position(config,p.xp).tier,60)
console.log('PASS exact 2800 XP boundary, duplicate bonus, fixed box, existing balances, zero free Gem delta')
assert.equal(run(second,config,end,{action:'read'}).active,false)
assert.equal(run(second,config,end+1,{action:'claim',key:2}).error,'expired')
assert.equal(run(second,next,end+1,{action:'read'}).xp,0)
assert.equal(second.seasons.sky02.xp,0)
assert.ok(second.unlocks.includes('Sky Scout'))
assert.equal(second.seasons.sky01.taken.length,60)
for(const kind of ['purchases','bonus','tiers','quests']){
 const c=structuredClone(config)
 if(kind==='purchases')c.purchases=true
 if(kind==='bonus')c.bonus=['10 Gems']
 if(kind==='tiers')c.tiers[0][1]='1 Gems'
 if(kind==='quests')c.quests[0][4]=-1
 assert.throws(()=>validate(c))
}
console.log('PASS inactive seasons, rollover lock, archive preserves cosmetics, forbidden config rejection')
