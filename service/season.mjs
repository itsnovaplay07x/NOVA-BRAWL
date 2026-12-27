// Server-only, opt-in isolated QA. No calls to a live wallet table.
const boxes={'Nova Box':300,'Ultra Box':950}
const cosmetics=['Comet Icon','Sky Scout','Solar Icon','Sun Chaser','Solar PIP','Aurora Glow','Aurora Icon','Polar PIP','Light Rider','Aurora PIP']
export function reward(name,track){
 if(Object.hasOwn(boxes,name))return {coins:boxes[name],box:name}
 if(cosmetics.includes(name))return {item:name}
 const m=/^([1-9]\d{0,3}) (Coins|Gems)$/.exec(name)
 if(!m||m[2]==='Gems'&&(track<1||track>2))throw Error('invalid grant')
 return {[m[2].toLowerCase()]:Number(m[1])}
}
export function validate(c){
 if(!/^[a-z0-9-]{1,24}$/.test(c.id)||!Number.isSafeInteger(c.start)||!(c.start>0)||!Number.isInteger(c.days)||c.days<1||c.days>90||c.purchases!==false||!c.tiers.length||c.tiers.length>100||!c.bonus.length||!(c.bonusXP>=500))throw Error('invalid season')
 if(!Array.isArray(c.prices)||c.prices.length!==2||!c.prices.every(v=>Number.isSafeInteger(v)&&v>0)||!Number.isSafeInteger(c.bonusXP)||!c.quests.length||c.quests.length>7||!c.quests.every(([kind,label,stat,target,amount])=>['daily','weekly','season','premium'].includes(kind)&&typeof label==='string'&&['play','win','damage','heal','pip','mine'].includes(stat)&&[target,amount].every(v=>Number.isSafeInteger(v)&&v>0)))throw Error('invalid schedule')
 if(!/^[a-z0-9_]+$/.test(c.art)||!c.name||c.name.length>20)throw Error('invalid artwork')
 let gems=0,base=0
 for(const [xp,...row] of c.tiers){
  if(!Number.isInteger(xp)||xp<1||row.length!==3)throw Error('bad tier')
  row.forEach((r,i)=>{const g=reward(r,i).gems||0;gems+=g;if(i===1)base+=g})
 }
 if(gems>35||base>25)throw Error('draft ceiling')
 for(const r of c.bonus)reward(r,0)
 return c.start+c.days*86400
}
const cap=c=>c.tiers.reduce((n,t)=>n+t[0],0)
export function position(c,xp){
 let tier=0
 for(const row of c.tiers){if(xp<row[0])break;xp-=row[0];tier++}
 return {tier,bonus:tier===c.tiers.length?Math.floor(xp/c.bonusXP):0}
}
const fresh=()=>({xp:0,plan:0,taken:[],bonus:0,progress:{},closed:false})
function period(c,now,q){return q==='daily'?Math.floor((now-c.start)/86400):q==='weekly'?Math.floor((now-c.start)/604800):0}
function earn(c,p,now,r){
 const gain={play:1,win:+r.win,damage:r.damage,heal:r.heal,pip:+(r.hero===0),mine:+(r.mode===0)}
 p.xp+=r.win?100:70
 c.quests.forEach(([kind,,stat,target,xp],i)=>{
  if(kind==='premium'&&!p.plan)return
  const key=i+'-'+period(c,now,kind)
  const before=p.progress[key]||0
  p.progress[key]=Math.min(target,before+gain[stat])
  if(before<target&&p.progress[key]===target)p.xp+=xp
 })
}
export function run(w,c,now,b,internal=false){
 const end=validate(c)
 if(now<c.start)return {error:'not_started'}
 if(!Object.hasOwn(w.seasons||{},c.id)&&Object.values(w.seasons||{}).some(old=>!old.closed))return {error:'previous_not_closed'}
 w.seasons??={}
 w.unlocks??=[]
 const p=w.seasons[c.id]??=fresh()
 const active=now>=c.start&&now<end&&!p.closed
 const awards=[]
 const status=()=>({id:c.id,now,end,active,plan:p.plan,xp:p.xp,taken:p.taken,bonus:p.bonus,progress:c.quests.map(([kind],i)=>p.progress[i+'-'+period(c,Math.min(end-1,now),kind)]||0),awards,unlocks:w.unlocks})
 if(b.action==='read'&&(active||p.closed))return status()
 if(p.closed)return {error:'expired'}
 if(!active)b={action:'close'}
 if(b.action==='activate'&&internal){
  if(![1,2].includes(b.plan)||b.plan<=p.plan)return {error:'duplicate'}
  p.plan=b.plan
  if(p.plan===2)p.xp=Math.min(p.xp+Math.ceil(cap(c)*.2),Math.max(p.xp,cap(c)))
 }else if(b.action==='begin'){
  if(!Number.isInteger(b.hero)||!Number.isInteger(b.mode)||!Number.isInteger(b.skill)||!w.power[b.hero]||b.mode<0||b.mode>7||b.skill<0||b.skill>2)return {error:'invalid'}
  p.ticket={id:crypto.randomUUID(),start:now,mode:b.mode,hero:b.hero,skill:b.skill,power:w.power[b.hero]}
  return {...status(),ticket:p.ticket.id}
 }else if(b.action==='verified'&&internal){
  if(!p.ticket||p.ticket.id!==b.ticket||now-p.ticket.start>900||now-p.ticket.start+2<b.report.seconds)return {error:'bad_ticket'}
  earn(c,p,now,{...b.report,...p.ticket})
  delete p.ticket
 }else if(['claim','all','close'].includes(b.action)){
  if(b.action==='close'&&active)return {error:'invalid'}
  const {tier,bonus}=position(c,p.xp)
  const give=(label,t)=>{
   const x=reward(label,t)
   if(x.gems&&(!t||t>p.plan))throw Error('unauthorized gems')
   w.coins+=x.coins||0; w.gems+=x.gems||0
   if(x.item&&!w.unlocks.includes(x.item))w.unlocks.push(x.item)
   awards.push(label)
  }
  for(let i=0;i<tier;i++)for(let t=0;t<=p.plan;t++){
   const key=i*3+t
   if((b.action!=='claim'||key===b.key)&&!p.taken.includes(key)){
    give(c.tiers[i][1+t],t)
    p.taken.push(key)
   }
  }
  while(p.bonus<bonus){
   if(b.action==='claim'&&b.key!==-1-p.bonus)break
   give(c.bonus[p.bonus++%c.bonus.length],0)
  }
  if(b.action==='close'){p.closed=true;delete p.ticket}
  else if(!awards.length)return {error:'locked_or_taken'}
 }else return {error:'invalid'}
 return status()
}
export async function season(e,uid,b,now,internal=false){
 if(e.PASS_STAGE!=='isolated'||!e.PASS_CONFIG)return {error:'disabled'}
 const c=JSON.parse(e.PASS_CONFIG)
 const q=(sql,...v)=>e.DB.prepare(sql).bind(...v)
 const row=await q('SELECT rev,state FROM brawl_qa_wallet JOIN brawl_qa_slot USING(uid) WHERE uid=?',uid).first()
 if(!row||b.id!==c.id)return {error:'unavailable'}
 const w=JSON.parse(row.state)
 const oldC=w.coins,oldG=w.gems
 if(!internal){
  const schema={read:'action,id',claim:'action,id,key,nonce',all:'action,id,nonce',begin:'action,hero,id,mode,nonce,skill',finish:'action,id,inputs,nonce,ticket'}
  if(!Object.hasOwn(schema,b.action)||Object.keys(b).sort().join(',')!==schema[b.action])return {error:'invalid'}
 }
 const end=validate(c)
 const closing=now>=end&&!w.seasons?.[c.id]?.closed
 if(b.action==='read'&&!closing)return run(w,c,now,b)
 const nonce=closing?'close-'+c.id:b.nonce
 if(!closing&&(typeof nonce!=='string'||!/^[0-9a-f]{32}$/.test(nonce)))return {error:'invalid'}
 const sku='pass.'+c.id+'.'+(closing?'close':b.action)+(b.action==='claim'?'.'+b.key:'')
 const prev=await q('SELECT sku FROM brawl_qa_log WHERE uid=? AND nonce=?',uid,nonce).first()
 if(prev)return prev.sku===sku?{...run(w,c,now,{action:'read'}),replay:true}:{error:'duplicate'}
 if(b.action==='finish'&&!closing){
  const ticket=w.seasons?.[c.id]?.ticket
  if(!ticket||ticket.id!==b.ticket||!e.REPLAY||now-ticket.start>900)return {error:'invalid'}
  const response=await e.REPLAY.fetch('https://internal/replay',{method:'POST',body:JSON.stringify({ticket,inputs:b.inputs})})
  if(!response.ok)return {error:'unverified'}
  const r=await response.json()
  if(typeof r.win!=='boolean'||![r.damage,r.heal,r.seconds].every(x=>Number.isSafeInteger(x)&&x>=0))return {error:'invalid'}
  b={action:'verified',ticket:b.ticket,report:r};internal=true
 }
 const answer=run(w,c,now,b,internal)
 if(answer.error)return answer
 const tx=crypto.randomUUID()
 const [write]=await e.DB.batch([
  q('UPDATE brawl_qa_wallet SET state=?,rev=rev+1,marker=? WHERE uid=? AND rev=?',JSON.stringify(w),tx,uid,row.rev),
  q('INSERT INTO brawl_qa_log(tx,uid,nonce,sku,at,coins,gems) SELECT ?,uid,?,?,?,?,? FROM brawl_qa_wallet WHERE uid=? AND marker=?',tx,nonce,sku,now,w.coins-oldC,w.gems-oldG,uid,tx)
 ])
 return write.meta.changes===1?answer:{error:'stale'}
}
