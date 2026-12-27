import {season} from "./season.mjs"
import {verifier} from "./replay_local.mjs"
const now=Math.floor(Date.now()/1000),c={...JSON.parse(readFileSync("../season.json")),start:now-86400}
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
const mf=new Miniflare({modules:true,modulesRules:[{type:'ESModule',include:['**/*.mjs']}],scriptPath:'worker.mjs',compatibilityDate:'2025-09-01',d1Databases:['DB'],bindings:{PEPPER:secret,PASS_STAGE:'isolated',PASS_CONFIG:JSON.stringify(c)},serviceBindings:{REPLAY:verifier},outboundService:()=>{throw Error("External fetch refused")}})
let drop=process.argv.includes('--interrupt')
const server=createServer(async(req,res)=>{
 let body=''
 for await(const chunk of req)body+=chunk
 const headers={'content-type':'application/json'}
 if(req.headers.authorization)headers.authorization=req.headers.authorization
 const r=await mf.dispatchFetch('https://local.invalid'+req.url,{method:'POST',body,headers})
 const result=await r.text()
 if(drop&&r.ok&&req.url.endsWith('/season')&&JSON.parse(body).action==='claim'){
  drop=false
  console.log('Dropped the first claim response after the D1 commit')
  req.socket.destroy()
  return
 }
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
 await db.exec("INSERT INTO brawl_qa_slot VALUES(1,'local-test',0)")
 const state=await season({DB:db,PASS_STAGE:"isolated",PASS_CONFIG:JSON.stringify(c)},'local-test',{action:"activate",plan:2,id:c.id,nonce:crypto.randomUUID().replaceAll('-','')},now,true)
 assert.equal(state.xp,5400)
 const movie=process.argv.includes('--capture')
 const args=movie?['bash','../v060/film']:['godot','--headless','-s','native/tools/pass_client.gd']
 const child=spawn('timeout',['550',...args],{cwd:'..',env:{...process.env,XDG_DATA_HOME:tmp,QA_BASE:url,QA_SESSION:token,QA_DROP:drop?'yes':'no'},stdio:'inherit'})
 assert.equal(await new Promise(resolve=>child.on('exit',resolve)),0)
 const w=JSON.parse((await db.prepare("SELECT state FROM brawl_qa_wallet WHERE uid='local-test'").first()).state)
 console.log("D1 after UI claim",w.coins,w.gems,w.seasons.sky01.taken.length)
 assert.ok(w.coins>0)
}finally{server.close();await mf.dispose();rmSync(tmp,{recursive:true,force:true})}
