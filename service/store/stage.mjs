import api from './api.mjs'
import assets from './assets.mjs'
import original from './original.mjs'
import {packs} from './shared.mjs'
export default {async fetch(req,e){
 const url=new URL(req.url),path=url.pathname
 if(path.startsWith('/nova/'))return api.fetch(req,e)
 if(path.startsWith('/api/')){
 const env={DB:e.UI,APP_ENV:'staging'}
 if(path==='/api/catalog'&&req.method==='GET'){
 const res=await original.fetch(req,env)
 if(!res.ok)return res
 const cat=await res.json()
 for(const p of cat.products)if(p.appId==='nova-brawl'&&p.id.startsWith('nb-gems-')){
 const n=Number(p.id.slice(8))
 if(!packs.has(n))return new Response(null,{status:409})
 Object.assign(p,{name:n.toLocaleString('en-IN')+' Gems',quantity:n,price:packs.get(n),original:null,saleEnds:null})
 }
 return Response.json(cat)
 }
 if(path==='/api/me')return Response.json({user:null})
 if(path==='/api/support')return original.fetch(req,env)
 if(path.startsWith('/api/admin/')&&!['gateway','reconcile','role','refund','upload'].includes(path.split('/')[3])){
 const token=req.headers.get('cookie')?.match(/(?:^|; )__Host-otnova=([a-f0-9]{64})(?:;|$)/)?.[1]
 if(token){
 const r=await e.ID.fetch('https://nova-id.parshuram843121.workers.dev/v1/nova-brawl/me',{method:'POST',headers:{'content-type':'application/json',authorization:'Bearer '+token},body:'{}'})
 if(r.ok&&(await e.DB.prepare('SELECT 1 FROM roles WHERE admin=1 AND uid=?').bind((await r.json()).uid).first())){
 env.stageAdmin=e.ADMIN_EMAIL
 return original.fetch(req,env)
 }
 }
 return Response.json({error:'Sign in with NOVA ID'},{status:401})
 }
 return Response.json({error:'Disabled in staging'},{status:403})
 }
 const key=path==='/admin'?'/admin.html':path==='/'||/^\/(app\/|test\/|legal\/|account$|support$)/.test(path)?'/index.html':path
 if(!Object.hasOwn(assets,key))return new Response(null,{status:404})
 const [type,data]=assets[key]
 const stream=new Response(Uint8Array.from(atob(data),c=>c.charCodeAt(0))).body.pipeThrough(new DecompressionStream('gzip'))
 return new Response(stream,{headers:{'content-type':type,'Cache-Control':'no-store','Content-Security-Policy':"default-src 'self'; style-src 'self' 'unsafe-inline'; img-src 'self' data:; frame-ancestors 'none'; base-uri 'none'; object-src 'none'; form-action 'none'",'X-Content-Type-Options':'nosniff','Referrer-Policy':'no-referrer'}})
}}
