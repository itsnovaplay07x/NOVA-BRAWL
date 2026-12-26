import {packs,mac,now} from './shared.mjs'
const cookie='__Host-otnova'
const reply=(body,status=200,value)=>Response.json(body,{status,headers:{'Cache-Control':'no-store','X-Content-Type-Options':'nosniff',...(value!==undefined?{'Set-Cookie':cookie+'='+value+'; Path=/; Secure; HttpOnly; SameSite=Strict; Max-Age='+(value?890:0)}:{})}})
const deny=(status=403)=>reply({error:'Rejected'},status)
export default {async fetch(req,e){
 try{
 const url=new URL(req.url)
 if(req.method!=='POST'||req.headers.get('origin')!==url.origin||req.headers.get('content-type')!=='application/json'||Number(req.headers.get('content-length'))>1024)return deny()
 const op=url.pathname.slice(6),b=await req.json()
 if(!b||b.constructor!==Object)return deny()
 const exact=keys=>Object.keys(b).sort().join(',')===keys
 const token=req.headers.get('cookie')?.match(/(?:^|; )__Host-otnova=([a-f0-9]{64})(?:;|$)/)?.[1]
 async function auth(path,body={}){
 const res=await e.ID.fetch('https://nova-id.parshuram843121.workers.dev/v1/nova-brawl/'+path,{method:'POST',headers:{'content-type':'application/json',authorization:'Bearer '+(token||'')},body:JSON.stringify(body),redirect:'manual'})
 if(res.status===429||res.status>=500)throw Error()
 return res.ok?res.json():null
 }
 const q=(s,...v)=>e.DB.prepare(s).bind(...v)
 const log=(uid,a,id)=>q('INSERT INTO audit VALUES(?,?,?,?)',now(),uid,a,id)
 if(['verify','send'].includes(op)&&e.QA_EMAIL&&![e.ADMIN_EMAIL,e.QA_EMAIL].includes(String(b.email).trim().toLowerCase()))return deny()
 if(op==='send'&&exact('email')&&!token){
 const r=await auth('send',b)
 return r?reply({challenge:r.challenge}):deny(429)
 }
 if(op==='verify'&&exact('challenge,code,email')&&!token){
 const r=await auth('verify',b)
 if(!r)return deny(401)
 if(b.email.trim().toLowerCase()===e.ADMIN_EMAIL)
 await q('INSERT OR IGNORE INTO roles(uid,admin) SELECT ?,1 WHERE NOT EXISTS(SELECT 1 FROM roles WHERE admin=1)',r.uid).run()
 return reply({uid:r.uid},200,r.access)
 }
 if(op==='logout'){if(token)await auth('logout').catch(()=>null);return reply({},200,'')}
 if(!token)return deny(401)
 const me=await auth('me')
 if(!me)return reply({error:'Expired'},401,'')
 const uid=me.uid,role=await q('SELECT * FROM roles WHERE uid=?',uid).first()
 const admin=!!role?.admin
 const enabled=!!(await q('SELECT enabled FROM config').first()).enabled
 if(op==='state'){
 const w=await auth('wallet')
 if(!w?.wallet)return deny(503)
 const name=e.UI?(await e.UI.prepare("SELECT display_name FROM links JOIN users ON users.id=links.user_id WHERE users.nova_id=? AND links.app_id='nova-brawl' AND links.verified=1 AND links.player_id=?").bind(uid,uid).first())?.display_name:null
 return reply({name,uid,admin,enabled,authorized:!!role?.buyer&&w.test_wallet,test:w.test_wallet,gems:w.wallet.gems,packs:[...packs],
 orders:(await q('SELECT * FROM orders WHERE uid=? OR ?=1 ORDER BY created DESC LIMIT 100',uid,+admin).all()).results,
 audit:admin?(await q('SELECT * FROM audit ORDER BY rowid DESC LIMIT 100').all()).results:[]})
 }
 if(op==='order'&&enabled&&role?.buyer&&exact('nonce,sku')&&packs.has(b.sku)&&/^[a-f0-9-]{36}$/.test(b.nonce)){
 if(!(await auth('wallet'))?.test_wallet)return deny()
 const id=crypto.randomUUID()
 await e.DB.batch([q('INSERT OR IGNORE INTO orders(id,uid,nonce,sku,price,created) VALUES(?,?,?,?,?,?)',id,uid,b.nonce,b.sku,packs.get(b.sku),now()),q("INSERT INTO audit SELECT ?,?,'create',id FROM orders WHERE id=?",now(),uid,id)])
 const row=await q('SELECT * FROM orders WHERE uid=? AND nonce=?',uid,b.nonce).first()
 return row?.sku===b.sku?reply(row):deny(409)
 }
 if(!admin||op!=='admin'||!exact('action,id')||typeof b.id!=='string'||b.id.length>64)return deny()
 const {action:a,id}=b
 if(['enable','disable','authorize','block'].includes(a)){
 await e.DB.batch([['enable','disable'].includes(a)?q('UPDATE config SET enabled=?',+(a==='enable')):
 q('INSERT INTO roles(uid,buyer) VALUES(?,?) ON CONFLICT(uid) DO UPDATE SET buyer=excluded.buyer',id,+(a==='authorize')),log(uid,a,id)])
 return reply({})
 }
 const read=()=>q('SELECT * FROM orders WHERE id=?',id).first()
 let o=await read()
 if(!o)return deny(404)
 const allowed="EXISTS(SELECT 1 FROM roles WHERE uid=orders.uid AND buyer=1) AND (SELECT enabled FROM config)=1"
 if(['failed','cancelled','timeout','success','pending'].includes(a)){
 await e.DB.batch([q("UPDATE orders SET status=?,delivery=? WHERE id=? AND status='pending' AND "+allowed,a,a==='success'?'due':a==='pending'?'waiting':'none',id),log(uid,a,id)])
 }else if(a==='refund'){
 await e.DB.batch([q("UPDATE orders SET status='refunding',delivery='due' WHERE id=? AND status='success' AND delivery='delivered'",id),log(uid,a,id)])
 }else if(!['retry','duplicate'].includes(a))return deny()
 o=await read()
 const reverse=o.status==='refunding'
 if((o.delivery==='due'||a==='duplicate'&&o.delivery==='delivered')&&(reverse||await q('SELECT 1 FROM orders WHERE id=? AND '+allowed,id).first())){
 const body=JSON.stringify({id,uid:o.uid,sku:o.sku,price:o.price,at:now(),action:reverse?'reverse':'credit'})
 const signature=btoa(String.fromCharCode(...new Uint8Array(await crypto.subtle.sign('HMAC',await mac(e.KEY),new TextEncoder().encode(body)))))
 await log(uid,'attempt:'+a,id).run()
 const r=await e.BRIDGE.fetch('https://private/delivery',{method:'POST',body,headers:{signature}})
 await e.DB.batch([r.ok?q('UPDATE orders SET status=?,delivery=? WHERE id=? AND status=?',reverse?'refunded':'success',reverse?'reversed':'delivered',id,o.status):log(uid,'retry-required',id),log(uid,'bridge:'+r.status,id)])
 }
 return reply(await read())
 }catch{return deny(503)}
}}
