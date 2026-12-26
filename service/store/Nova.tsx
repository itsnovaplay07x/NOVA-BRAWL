import React,{useState,useEffect} from 'react'
import {inr} from './api'
export async function nova(op:string,data={}){
 const res=await fetch('/nova/'+op,{method:'POST',headers:{'content-type':'application/json'},body:JSON.stringify(data),signal:AbortSignal.timeout(18000)})
 if(res.status===401&&op==='state')return null
 if(!res.ok)throw Error(({401:'Invalid or expired verification code.',403:'This action is restricted.',429:'Please wait before retrying.',503:'Service busy. Refresh your history before retrying.'} as any)[res.status]||'Request failed.')
 return res.json()
}
export function Nova({admin=false,sku=0,done}:{admin?:boolean,sku?:number,done?:()=>void}){
 const [s,set]=useState<any>(),[email,address]=useState(''),[challenge,sent]=useState(''),[code,otp]=useState(''),[msg,status]=useState(''),[busy,lock]=useState(false),[id,who]=useState('')
 async function refresh(){set(await nova('state'))}
 async function run(fn:()=>Promise<void>){if(busy)return;lock(true);status('');try{await fn()}catch(e:any){status(e.message)}finally{lock(false)}}
 useEffect(()=>{run(refresh)},[])
 function btn(label:string,fn:()=>Promise<void>,disabled=false){return <button key={label} className="btn ghost sm" disabled={busy||disabled} onClick={()=>run(fn)}>{label}</button>}
 const act=(action:string,id='')=>btn(action,async()=>{if(confirm('TEST MODE · '+action+' '+id+'?')){await nova('admin',{action,id});await refresh()}})
 const pack=s?.packs.find(([n]:number[])=>n===sku)
 const signout=async()=>{await nova('logout');location.reload()}
 return <section className="page nova"><div className="testbar">TEST MODE · No money or payment details required</div>
 <h1>{admin?'Store admin':'NOVA ID'}</h1><p role="status">{busy?'Connecting…':msg}</p>
 {s===undefined?btn('Retry',refresh):!s?<form onSubmit={ev=>{ev.preventDefault();run(async()=>{
 if(!challenge)sent((await nova('send',{email})).challenge)
 else{await nova('verify',{email,challenge,code});otp('');sent('');if(done)done();else location.reload()}
 })}}>
 <label>Registered NOVA ID email<input type="email" required readOnly={!!challenge} autoComplete="email" value={email} onChange={e=>address(e.target.value)}/></label>
 {challenge&&<label>Six-digit email code<input autoFocus inputMode="numeric" autoComplete="one-time-code" required pattern="[0-9]{6}" maxLength={6} value={code} onChange={e=>otp(e.target.value)}/></label>}
 <button className="btn" disabled={busy}>{challenge?'Verify':'Send code'}</button>
 {challenge&&<button type="button" className="btn ghost" onClick={()=>{sent('');otp('')}}>Change email</button>}</form>:<>
 <h2>{s.name||'Verified NOVA ID'}</h2><p>{s.uid}</p>
 <strong>{s.test?'Test wallet':'NOVA BRAWL'} · {s.gems.toLocaleString()} Gems</strong>
 <div>{btn('Refresh',refresh)}{btn('Sign out',signout)}{s.admin&&!admin&&<a href="/admin">Admin dashboard</a>}</div>
 {admin&&!s.admin?<p>Administrator access required.</p>:admin?<><h2>Simulation console</h2>
 {act(s.enabled?'disable':'enable')}<input placeholder="Test NOVA ID" value={id} onChange={e=>who(e.target.value)}/>{act('authorize',id)}{act('block',id)}</>:<>
 <p>{!s.enabled?'Checkout paused':s.authorized?'An administrator will simulate the outcome.':'Test buyer access required.'}</p>
 {pack?<article className="card violet"><h2>{sku.toLocaleString()} Gems</h2><strong>{inr(pack[1])} indicative · No charge</strong>
 {btn('Confirm test order',async()=>{
 const k=s.uid+':'+sku,nonce=sessionStorage.getItem(k)||crypto.randomUUID()
 sessionStorage.setItem(k,nonce)
 await nova('order',{nonce,sku});sessionStorage.removeItem(k);location.replace('/account')
 },!s.enabled||!s.authorized)}</article>:<a href="/app/nova-brawl">Browse Gem packs →</a>}</>}
 <h2>{admin?'Test orders':'Purchase history'}</h2>
 {!s.orders.length&&<p>No test orders yet.</p>}
 {s.orders.map((o:any)=>{
 const text=['ONTRIVIA · TEST MODE · No monetary value',o.id,new Date(o.created*1000).toISOString(),o.sku+' Gems · '+inr(o.price),'Payment '+o.status+' · Delivery '+o.delivery].join('\n')
 return <article className="card violet" key={o.id}><p>{text}</p>
 {btn('Download test receipt',async()=>{const href=URL.createObjectURL(new Blob([text],{type:'text/plain'}));Object.assign(document.createElement('a'),{href,download:o.id+'.txt'}).click();setTimeout(()=>URL.revokeObjectURL(href),5000)})}
 {admin&&s.admin&&(o.delivery==='due'?['retry']:o.delivery==='delivered'?['duplicate','refund']:o.status==='pending'?['success','pending','cancelled','failed','timeout']:[]).map(a=>act(a,o.id))}</article>})}
 {admin&&s.admin&&<><h2>Delivery audit</h2>{s.audit.map((a:any,i:number)=><p key={i}>{[new Date(a.at*1000).toISOString(),a.actor,a.action,a.ref].join(' · ')}</p>)}</>}
 </>}</section>
}
