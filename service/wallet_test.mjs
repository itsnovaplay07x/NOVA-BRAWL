import {Miniflare} from 'miniflare';
import {readFileSync,writeFileSync} from 'node:fs';
import assert from 'node:assert/strict';
import {otp,signer,reserve} from './worker.mjs';
const secret=crypto.randomUUID(), h=await signer(secret);
const mf=new Miniflare({modules:true,modulesRules:[{type:'ESModule',include:['**/*.mjs']}],scriptPath:'worker.mjs',compatibilityDate:'2025-09-01',d1Databases:['DB'],bindings:{PEPPER:secret}});
const email="test@example.invalid", id=await h("email",email);
const now=Math.floor(Date.now()/1000);
let db;
async function req(op,data={},access=""){
 const body=JSON.stringify(data);
 const r=await mf.dispatchFetch("https://test/v1/nova-brawl/"+op,{method:'POST',headers:{'content-type':'application/json',authorization:'Bearer '+access},body});
 const obj=await r.json();
 if(r.status>=500 && obj.error!=="sender_unavailable")throw Error(obj.error);
 return obj;
}
import {reconcile,RazorpayTest} from './sandbox.mjs';
import {economy,initial} from './economy.mjs';
try{
 db=await mf.getD1Database("DB");
 for(const file of ["schema","economy","economy","qa","qa_provision"])await db.exec(readFileSync(file+".sql","utf8").trim());
 const key=await h("fixture");
 await db.exec("INSERT INTO accounts VALUES ('a','a',0),('b','b',0)");
 await db.prepare("INSERT INTO sessions(sid,uid,game,access,expires,access_exp) VALUES('s','a','nova-brawl',?,?,?)").bind(await h("access",key),now+900,now+900).run();
 assert.equal((await req("wallet")).error,"unauthorized");
 assert.equal((await req("wallet",{gems:300},key)).error,"invalid");
 assert.equal((await req("payment",{success:true},key)).error,"payments_disabled");
 const wallet=async(uid="a")=>economy(db,uid,{},now,"wallet");
 const first=await req("wallet",{},key);
 assert.deepEqual([first.wallet.coins,first.wallet.gems],[0,0]);
 if(process.env.GALLERY)writeFileSync(process.env.GALLERY,JSON.stringify(first));
 const n=()=>crypto.randomUUID().replaceAll("-","");
 const day=Math.floor(now/86400), gift={sku:"gift."+day,nonce:n(),revision:0};
 assert.equal((await req("purchase",{...gift,now:1},key)).error,"invalid");
 const drop=await req("purchase",gift,key);
 assert.deepEqual([drop.wallet.coins,drop.wallet.gems,drop.history[0].coins,drop.history[0].gems],[25,0,25,0]);
 assert.ok(drop.items.every(x=>!x.gems));
 assert.equal((await req("purchase",gift,key)).replayed,true);
 const buy=async(sku,revision,at=now)=>economy(db,"a",{sku,nonce:n(),revision:revision??(await wallet()).revision},at,"purchase");
 assert.equal((await buy(gift.sku)).error,"claimed");
 assert.equal((await buy("gift."+(day+1))).error,"expired");
 assert.equal((await buy("coins0")).error,"insufficient");
 console.log("PASS auth, zero start, tampering, disabled payments, UTC gift, replay, insufficient");
 await db.exec("INSERT INTO qa_reservation VALUES (1,'trial')");
 await db.exec("INSERT INTO accounts VALUES ('test-id','trial',123)");
 const qa=await wallet("trial");
 assert.equal(qa.test_wallet,true);
 assert.deepEqual([qa.wallet.coins,qa.wallet.gems,qa.history.length,qa.history[0].gems],[0,10000,1,10000]);
 await assert.rejects(db.exec("INSERT INTO brawl_qa_slot VALUES(1,'trial',124)"));
 await assert.rejects(db.exec("INSERT INTO brawl_wallet(uid,state) VALUES('trial','{}')"));
 await db.exec(readFileSync("qa_cleanup.sql","utf8").trim());
 const qaKey=await h("qa-fixture");
 await db.prepare("INSERT INTO sessions(sid,uid,game,access,expires,access_exp) VALUES('trial','trial','nova-brawl',?,?,?)").bind(await h("access",qaKey),now+900,now+900).run();
 assert.equal((await req("wallet",{test_wallet:true},key)).error,"invalid");
 let current=await req("wallet",{},qaKey);
 for(const sku of ["skin0","level1.0","box0","coins0","level1.1"]){
  current=await req("purchase",{sku,nonce:n(),revision:current.revision},qaKey);
  assert.ok(current.tx);
 }
 const again=await req("wallet",{},qaKey);
 assert.deepEqual([again.wallet.coins,again.wallet.gems,again.wallet.power[1],again.wallet.skins],[430,9913,2,[0]]);
 assert.equal(again.history.filter(x=>x.sku==="test.opening").length,1);
 assert.deepEqual((await wallet()).wallet,drop.wallet);
 assert.equal((await wallet("b")).wallet.gems,0);
 console.log("PASS QA opening 10000 Gems, 0 Coins, one grant, production exclusion, purchase persistence and session isolation");
 const seed=async gems=>db.prepare("UPDATE brawl_wallet SET state=? WHERE uid='a'").bind(JSON.stringify({...initial(),gems})).run();
 await seed(10);
 const race=await Promise.all([buy("coins0",1),buy("coins0",1)]);
 assert.equal(race.filter(r=>r.tx).length,1);
 assert.equal((await wallet()).wallet.coins,150);
 assert.equal((await wallet("b")).wallet.coins,0);
 await seed(5000);
 for(let k=0;k<6;k++)await buy("coins"+k);
 for(let k=0;k<5;k++){
  if(k)assert.equal((await buy("level"+k+".0")).wallet.power[k],1);
  assert.equal((await buy("level"+k+".1")).wallet.power[k],2);
  await buy("skin"+k);assert.equal((await buy("skin"+k)).error,"owned");
  assert.ok((await buy("equip"+k)).wallet.equipped.includes(k));
 }
 for(let k=0;k<3;k++){
  const before=await wallet(), body={sku:"box"+k,nonce:n(),revision:before.revision};
  const proof=await economy(db,"a",body,now,"purchase");
  if(process.env.GALLERY)writeFileSync(process.env.GALLERY+k,JSON.stringify(proof));
  assert.ok((await economy(db,"a",body,now,"purchase")).replayed);
  assert.equal((await wallet()).wallet.coins-before.wallet.coins,[300,950,2100][k]);
 }
 assert.equal((await req("wallet",{},key)).wallet.skins.length,5);
 console.log("PASS concurrent CAS, isolation, six exchanges, unlocks, upgrades, five skins/equip/recovery, three fixed boxes");
 assert.throws(()=>new RazorpayTest("live","x"));
 await db.exec("INSERT INTO brawl_orders VALUES ('1','a','gems30','pending','order_1',0),('2','a','gems30','pending','order_2',0)");
 const before=(await wallet()).wallet.gems;
 const rec=(status,amount=2900,id="1")=>reconcile(db,"a",id,{verify:async()=>({id:"pay_test",currency:"INR",amount,status,captured:true,order_id:"order_"+id})});
 for(const st of ["pending","cancelled","failed"])await rec(st);
 await assert.rejects(rec("captured",1));assert.equal((await wallet()).wallet.gems,before);
 await rec("captured");await rec("captured");await assert.rejects(rec("captured",2900,"2"));
 assert.equal((await wallet()).wallet.gems,before+30);
 await rec("refunded");await rec("refunded");assert.equal((await wallet()).wallet.gems,before);
 console.log("PASS isolated provider fixtures only: pending/cancel/failure, invalid, capture, duplicate, refund");
}finally{await mf.dispose()}
