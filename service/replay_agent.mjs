import {readFileSync} from 'node:fs'
import {setTimeout as sleep} from 'node:timers/promises'
import {verifier} from './replay_local.mjs'
const key=readFileSync(process.argv[2],'utf8').trim()
if(!/^[a-f0-9]{64}$/.test(key))throw Error('Verifier key invalid')
async function post(path,body){
 const r=await fetch('https://nova-pass-061-stage.parshuram843121.workers.dev/private/'+path,{method:'POST',headers:{authorization:'Bearer '+key,'content-type':'application/json'},body:JSON.stringify(body),redirect:'error',signal:AbortSignal.timeout(15000)})
 if(!r.ok)throw Error('Worker status '+r.status)
 return r.json()
}
do{
 try{
  const job=await post('job',{})
  if(job.id){
   const v=await verifier(new Request('https://internal/replay',{method:'POST',body:JSON.stringify(job.payload)}))
   if(v.status===422)throw Error('Verifier failed')
   const reply=await post('report',{id:job.id,report:v.ok?await v.json():null})
   console.log('Accepted',reply.accepted,'XP',reply.xp,reply.error||'')
  }else if(process.argv.includes('--once'))console.log('Empty queue')
 }catch(e){console.warn('Verification deferred',e.message);if(process.argv.includes('--once'))process.exit(1)}
 if(process.argv.includes('--once'))break
 await sleep(20000)
}while(true)
