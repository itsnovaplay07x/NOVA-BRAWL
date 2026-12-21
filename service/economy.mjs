// Only server definitions enter the ledger. UTC day is part of every expiring SKU.
const prices=[29,79,79,199,149], unlock=[0,29,79,149,199], levels=[20,50,100,200,350,500,800,1250,1875,2800];
const names=["Golden PIP","Inferno TITAN","Cyber VOLT","Galaxy SHADOW","Angel MEDIX"];
const packs=[30,80,170,360,950,2000];
export function catalog(day){
  const items=[];
  const put=(sku,tab,title,art,cost,extra={})=>items.push({sku,tab,title,art,cost,...extra});
  const i=1+day%4, j=day%5;
  put("duo."+day,0,names[i],"skin"+i,Math.floor((prices[i]+unlock[i])*.8),{hero:i,skin:i,original:prices[i]+unlock[i],daily:true});
  put("pair."+day,0,"Nova Twin Pack","box0",34,{coins:600,box:0,original:38,daily:true});
  put("gift."+day,1,"Daily Drop","gift",0,{coins:25,box:3,daily:true});
  put("deal."+day,1,names[j],"skin"+j,Math.floor(prices[j]*.8),{skin:j,original:prices[j],daily:true});
  put("stash."+day,1,"Coin Stash","coin",24,{coins:500,original:30,daily:true});
  prices.forEach((cost,k)=>put("skin"+k,2,names[k],"skin"+k,cost,{skin:k}));
  [19,49,99].forEach((cost,k)=>put("box"+k,3,["Nova Box","Ultra Box","Legend Box"][k],"box"+k,cost,{coins:[300,950,2100][k],box:k}));
  [150,500,1200,2600,6000,13000].forEach((coins,k)=>put("coins"+k,4,coins+" Coins","coin",[10,30,60,120,250,500][k],{coins}));
  packs.forEach(gems=>put("gems"+gems,4,gems+" Gems","gem",0,{disabled:true}));
  put("avatar",2,"Dusk Avatar","ghost",250,{currency:"coins"});
  return items;
}
export const initial=()=>({coins:0,gems:0,power:[1,0,0,0,0],skins:[],equipped:[],used:[],claims:[],daily:[],debt:0});
export async function economy(db,uid,b,now,op){
 // UID comes exclusively from the authenticated session. Clients cannot select a realm.
 const test_wallet=!!await db.prepare("SELECT 1 FROM brawl_qa_slot WHERE uid=?").bind(uid).first();
 const wallets=test_wallet?"brawl_qa_wallet":"brawl_wallet";
 const ledger=test_wallet?"brawl_qa_log":"brawl_log";
 const q=(sql,...v)=>db.prepare(sql).bind(...v);
 const day=Math.floor(now/86400), items=catalog(day);
 if(!test_wallet)await q(`INSERT OR IGNORE INTO ${wallets}(uid,state) VALUES(?,?)`,uid,JSON.stringify(initial())).run();
 const row=await q(`SELECT rev,state FROM ${wallets} WHERE uid=?`,uid).first();
 if(!row)return {error:"wallet_unavailable"};
 const w=JSON.parse(row.state);
 if(w.day!==day){w.day=day;w.daily=[]}
 const snapshot=async()=>({test_wallet,now,expires:(day+1)*86400,items,wallet:w,revision:row.rev,history:(await q(`SELECT tx,sku,at,coins,gems FROM ${ledger} WHERE uid=? ORDER BY at DESC,rowid DESC LIMIT 50`,uid).all()).results});
 if(op==="wallet")return Object.keys(b).length?{error:"invalid"}:snapshot();
 if(op==="payment")return {error:"payments_disabled"};
 const {sku,nonce,revision}=b;
 if(Object.keys(b).length!==3||typeof sku!=="string"||typeof nonce!=="string"||!/^[a-f0-9]{32}$/.test(nonce)||!Number.isSafeInteger(revision))return {error:"invalid"};
 const previous=await q(`SELECT sku FROM ${ledger} WHERE uid=? AND nonce=?`,uid,nonce).first();
 if(previous)return previous.sku===sku?{...await snapshot(),replayed:true}:{error:"duplicate"};
 if(revision!==row.rev)return {error:"stale"};
 const oldC=w.coins, oldG=w.gems;
 const item=items.find(p=>p.sku===sku);
 if(item){
  if(item.disabled)return {error:"payments_disabled"};
  if(item.daily && w.daily.includes(sku))return {error:"claimed"};
  if(item.hero && w.power[item.hero])return {error:"owned"};
  if(item.skin!==undefined && w.skins.includes(item.skin))return {error:"owned"};
  if(sku==="avatar" && w.claims.includes(sku))return {error:"owned"};
  if(w[item.currency||"gems"]<item.cost||w.debt && item.cost)return {error:"insufficient"};
  w[item.currency||"gems"]-=item.cost;
  w.coins+=item.coins||0;
  if(item.hero)w.power[item.hero]=1;
  if(item.skin!==undefined)w.skins.push(item.skin);
  if(item.daily)w.daily.push(sku);
  if(sku==="avatar")w.claims.push(sku);
 }else if(/^(equip|default)[0-4]$/.test(sku)){
  const k=Number(sku.at(-1));
  if(!w.power[k] || sku.startsWith("equip")&&!w.skins.includes(k))return {error:"locked"};
  w.equipped=w.equipped.filter(n=>n!==k);
  if(sku.startsWith("equip"))w.equipped.push(k);
 }else if(/^level[0-4]\.([0-9]|10)$/.test(sku)){
  const k=Number(sku[5]), p=Number(sku.slice(7));
  if(w.power[k]!==p||p>=11)return {error:"stale"};
  w[p?"coins":"gems"]-=p?levels[p-1]:unlock[k];
  if(w.coins<0||w.gems<0||w.debt)return {error:"insufficient"};
  w.power[k]++;
 }else if(/^mode[0-7]$/.test(sku)){
  if(w.used.includes(sku))return {error:"claimed"};
  w.used.push(sku);
 }else if(["season","claimed"].includes(sku)){
  if(w.claims.includes(sku)||w.used.length<(sku==="season"?1:3))return {error:"locked"};
  w.claims.push(sku); w.coins+=sku==="season"?150:100;
 }else return {error:"expired"};
 if(w.gems>oldG)throw Error("unexpected credit");
 const tx=crypto.randomUUID();
 // CAS and guarded insert are in one transactional D1 batch. A losing writer cannot append.
 const [change]=await db.batch([
  q(`UPDATE ${wallets} SET state=?,rev=rev+1,marker=? WHERE uid=? AND rev=?`,JSON.stringify(w),tx,uid,revision),
  q(`INSERT INTO ${ledger}(tx,uid,nonce,sku,at,coins,gems) SELECT ?,uid,?,?,?,?,? FROM ${wallets} WHERE uid=? AND marker=?`,tx,nonce,sku,now,w.coins-oldC,w.gems-oldG,uid,tx)
 ]);
 if(change.meta.changes!==1)return {error:"stale"};
 row.rev++;
 return {...await snapshot(),tx};
}
