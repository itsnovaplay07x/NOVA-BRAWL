import api from './api.mjs'
import assets from './assets.mjs'
export default {fetch(req,e){
 const path=new URL(req.url).pathname
 if(path.startsWith('/nova/'))return api.fetch(req,e)
 const item=Object.hasOwn(assets,path)&&assets[path]
 return item?new Response(item[1],{headers:{'content-type':item[0]+'; charset=utf-8','Cache-Control':'no-store','Content-Security-Policy':"default-src 'self'; frame-ancestors 'none'; base-uri 'none'; object-src 'none'; form-action 'none'",'X-Content-Type-Options':'nosniff','Referrer-Policy':'no-referrer'}}):new Response(null,{status:404})
}}
