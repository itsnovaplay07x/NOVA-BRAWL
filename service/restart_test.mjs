// Two desktop Godot processes, one disposable D1. All external requests intercepted.
import {Miniflare} from "miniflare";
import {spawn} from "node:child_process";
import {readFileSync,mkdtempSync,rmSync} from "node:fs";
import {tmpdir} from "node:os";
import assert from "node:assert/strict";
import {signer} from "./worker.mjs";
const rand=()=>crypto.randomUUID().replaceAll("-","");
const secret=rand(),h=await signer(secret),key=await h("qa"),id=rand(),dir=mkdtempSync(tmpdir()+"/nova-");
let checks=0;
const mf=new Miniflare({modules:true,modulesRules:[{type:'ESModule',include:['**/*.mjs']}],scriptPath:'worker.mjs',compatibilityDate:'2025-09-01',d1Databases:['DB'],bindings:{PEPPER:secret,RAZORPAY_TEST_APPROVED:"yes",RAZORPAY_KEY_ID:"rzp_test_"+rand(),RAZORPAY_KEY_SECRET:rand(),RAZORPAY_WEBHOOK_SECRET:rand()},outboundService:async req=>{
 console.log("intercepted provider request");
 const url=new URL(req.url);assert.equal(url.hostname,"api.razorpay.com");
 if(url.pathname.endsWith("/payments")){checks++;return Response.json({items:[]})}
 return Response.json({id:"order_demo",receipt:id,currency:"INR",amount:2900});
}});
try{
 const db=await mf.getD1Database("DB");
 for(const file of ["schema","economy","qa","qa_provision","payments"])await db.exec(readFileSync(file+".sql","utf8").trim());
 await db.exec("INSERT INTO qa_reservation VALUES (1,'trial')");
 await db.exec("INSERT INTO accounts VALUES ('test-id','trial',123)");
 await db.prepare("INSERT INTO sessions(sid,uid,game,access,expires,access_exp) VALUES('trial','trial','nova-brawl',?,unixepoch()+900,unixepoch()+900)").bind(await h("access",key)).run();
 const url=await mf.ready;
 for(const stage of ["save","recover"]){
  if(stage==="recover")await db.prepare("INSERT INTO qa_orders(id,uid,sku,paise,gems,status,provider,created,updated) VALUES(?,'trial','gems30',2900,30,'pending','order_demo',unixepoch(),unixepoch())").bind(id).run();
  const child=spawn("timeout",["45","godot","--headless","-s","native/tools/checkout_test.gd","--",stage],{cwd:"..",env:{...process.env,XDG_DATA_HOME:dir,QA_BASE:new URL("/v1/nova-brawl/",url).href,QA_SESSION:key,QA_ORDER:id},stdio:"inherit"});
  assert.equal(await new Promise(done=>child.on('exit',done)),0);
 }
 assert.ok(checks>=1);
}finally{await mf.dispose();rmSync(dir,{recursive:true,force:true})}
