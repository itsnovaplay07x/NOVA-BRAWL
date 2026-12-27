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
const mf=new Miniflare({modules:true,modulesRules:[{type:'ESModule',include:['**/*.mjs']}],scriptPath:'worker.mjs',compatibilityDate:'2025-09-01',d1Databases:['DB'],bindings:{PEPPER:secret,PROFILE_SYNC:'enabled'},outboundService:()=>{throw Error("External fetch refused")}})
const server=createServer(async(req,res)=>{
 let body=''
 for await(const chunk of req)body+=chunk
 const headers={'content-type':'application/json'}
 if(req.headers.authorization)headers.authorization=req.headers.authorization
 const r=await mf.dispatchFetch('https://local.invalid'+req.url,{method:'POST',body,headers})
 const result=await r.text()
 res.writeHead(r.status,{'content-type':'application/json','content-length':Buffer.byteLength(result)})
 res.end(result)
})
try {
 const db=await mf.getD1Database('DB')
 for(const file of ['schema','economy','qa','qa_provision','payments','profile'])await db.exec(readFileSync(file+'.sql','utf8').trim())
 await db.exec("INSERT INTO accounts VALUES ('private-fixture','local-test',123)")
 await new Promise(done=>server.listen(0,'127.0.0.1',done))
 const url='http://127.0.0.1:'+server.address().port+'/v1/nova-brawl/'
 const token=await mac("fixture","one"), other=await mac("fixture","two")
 await db.exec("INSERT INTO accounts VALUES ('private-other','other',124)")
 for(const [uid,key] of [['local-test',token],['other',other]])
  await db.prepare("INSERT INTO sessions(sid,uid,game,access,expires,access_exp) VALUES(?,?,'nova-brawl',?,unixepoch()+3600,unixepoch()+3600)").bind(uid,uid,await mac('access',key)).run()
 const call=async(key,data)=>fetch(url+'profile',{method:'POST',headers:{'content-type':'application/json',authorization:'Bearer '+key},body:JSON.stringify(data)})
 assert.equal((await call('invalid',{revision:0})).status,401)
 assert.equal((await call(token,{revision:0,uid:'other'})).status,400)
 const child=spawn('timeout',['200','godot','--headless','-s','native/tools/profile_sync.gd'],{cwd:'..',env:{...process.env,XDG_DATA_HOME:tmp,QA_BASE:url,QA_SESSION:token},stdio:'inherit'})
 assert.equal(await new Promise(resolve=>child.on('exit',resolve)),0)
 const out=await (await call(token,{revision:0})).json()
 assert.equal(out.revision,1)
 assert.equal((await (await call(other,{revision:0})).json()).snapshot,null)
 const snapshot=out.snapshot
 assert.equal((await call(token,{revision:1,snapshot:{...snapshot,gems:99}})).status,400)
 const pair=await Promise.all(['Orbit','Stella'].map(player=>call(token,{revision:1,snapshot:{...snapshot,player}})))
 assert.deepEqual(pair.map(r=>r.status).sort(),[200,409])
 console.log("PASS private sync, two identities, invalid auth, injected wallet, concurrent conflict")
}finally{server.close();await mf.dispose();rmSync(tmp,{recursive:true,force:true})}
