// Disposable D1, real Worker refresh/rotation and wallet endpoints. No mail or external services.
import {Miniflare} from 'miniflare'
import {readFileSync,mkdtempSync,rmSync} from 'node:fs'
import {createServer} from 'node:http'
import {tmpdir} from 'node:os'
import {spawn} from 'node:child_process'
import {signer} from './worker.mjs'
import assert from 'node:assert/strict'
const secret=crypto.randomUUID(),mac=await signer(secret)
const tmp=mkdtempSync(tmpdir()+'/cold-')
const mf=new Miniflare({modules:true,modulesRules:[{type:'ESModule',include:['**/*.mjs']}],scriptPath:'worker.mjs',compatibilityDate:'2025-09-01',d1Databases:['DB'],bindings:{PEPPER:secret},outboundService:()=>{throw Error("External fetch refused")}})
let mode,attempt,nonce
const server=createServer(async(req,res)=>{
 let body=''
 for await(const chunk of req)body+=chunk
 const refresh=req.url.endsWith('/refresh')
 if(refresh){
  attempt++
  const input=JSON.parse(body)
  if(attempt===1)nonce=input.nonce
  else assert.equal(input.nonce,nonce)
  if(mode==='offline'&&attempt<=3){req.socket.destroy();return}
  if(mode==='slow')await new Promise(r=>setTimeout(r,1300))
 }
 const headers={'content-type':'application/json'}
 if(req.headers.authorization)headers.authorization=req.headers.authorization
 const r=await mf.dispatchFetch('https://local.invalid'+req.url,{method:'POST',body,headers})
 const result=await r.text()
 if(mode==='lost'&&refresh&&attempt===1){assert.equal(r.status,200);req.socket.destroy();return}
 res.writeHead(r.status,{'content-type':'application/json','content-length':Buffer.byteLength(result)})
 res.end(result)
})
try {
 const db=await mf.getD1Database('DB')
 for(const file of ['schema','economy','qa','qa_provision','payments'])await db.exec(readFileSync(file+'.sql','utf8').trim())
 await db.exec("INSERT INTO accounts VALUES ('private-fixture','local-test',123)")
 await new Promise(done=>server.listen(0,'127.0.0.1',done))
 const url='http://127.0.0.1:'+server.address().port+'/v1/nova-brawl/'
 for(mode of ['first','existing','restart','expired','lost','offline','slow']){
  attempt=0
  const seed=await mac('seed',mode)
  if(!['first','restart'].includes(mode))await db.prepare("INSERT INTO sessions(sid,uid,game,refresh,expires,access_exp) VALUES(?,'local-test','nova-brawl',?,unixepoch()+?,0)").bind(mode,await mac('refresh',seed),mode==='expired'?-50:3600).run()
  const child=spawn('timeout',['90','godot','--headless','-s','native/tools/startup_test.gd'],{cwd:'..',env:{...process.env,XDG_DATA_HOME:tmp,COLD_TEST:mode,QA_BASE:url,QA_SEED:seed},stdio:'inherit'})
  assert.equal(await new Promise(resolve=>child.on('exit',resolve)),0)
  assert.equal(attempt,({first:0,lost:2,offline:4})[mode]??1)
 }
}finally{server.close();await mf.dispose();rmSync(tmp,{recursive:true,force:true})}
