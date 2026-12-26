const root=document.querySelector('#nova')
let busy=false
const add=(p,t,s,props={})=>p.appendChild(Object.assign(document.createElement(t),{textContent:s},props))
const price=p=>'₹'+(p/100).toLocaleString('en-IN')
const msg=document.querySelector('[role=status]')
async function run(fn){
 if(busy)return
 busy=true;root.inert=true;msg.textContent='Connecting…'
 try{await fn();msg.textContent=''}catch(e){msg.textContent=e.message+' • Refresh to check the last order before trying again.'}
 finally{busy=false;root.inert=false}
}
function button(p,label,fn){return add(p,'button',label,{onclick:()=>run(fn)})}
async function api(op,data={}){
 const r=await fetch('/nova/'+op,{method:'POST',headers:{'content-type':'application/json'},body:JSON.stringify(data),signal:AbortSignal.timeout(15000)})
 if(r.status===401&&op==='state')return null
 if(!r.ok)throw Error(({401:'Code invalid or expired',403:'Access denied',429:'Please wait before retrying',503:'Temporarily unavailable'})[r.status]||'Request failed')
 return r.json()
}
function login(){
 root.replaceChildren()
 add(root,'h2','Sign in with NOVA ID')
 const email=add(root,'input','',{type:'email',autocomplete:'email',placeholder:'Registered email',required:true})
 button(root,'Send code',async()=>{
 if(!email.reportValidity())return
 const address=email.value.trim(),{challenge}=await api('send',{email:address})
 root.replaceChildren()
 add(root,'p','Check your inbox for the six-digit code.')
 const code=add(root,'input','',{inputMode:'numeric',autocomplete:'one-time-code',maxLength:6,placeholder:'Verification code'})
 button(root,'Verify',async()=>{await api('verify',{email:address,challenge,code:code.value});await refresh()})
 button(root,'Change email',login)
 })
}
async function refresh(){
 const s=await api('state')
 if(!s)return login()
 root.replaceChildren()
 add(root,'h2',(s.test?'Test wallet':'NOVA BRAWL')+' · '+s.gems.toLocaleString()+' Gems')
 add(root,'p','Verified NOVA ID · '+s.uid)
 button(root,'Refresh',refresh)
 button(root,'Sign out',async()=>{await api('logout');login()})
 add(root,'h2','Gem packs')
 add(root,'p',!s.enabled?'Checkout paused':s.authorized?'Your order awaits a staging administrator simulation.':'Checkout restricted to authorized testers.')
 const grid=add(root,'section','')
 for(const [sku,p] of s.packs){
 const card=add(grid,'article','')
 add(card,'strong',sku.toLocaleString()+' Gems')
 button(card,price(p)+' · Test order',async()=>{
 if(!confirm('TEST MODE · '+sku+' Gems · '+price(p)+' indicative only. No charge.'))return
 const key=s.uid+':order:'+sku
 const nonce=sessionStorage.getItem(key)||crypto.randomUUID()
 sessionStorage.setItem(key,nonce)
 await api('order',{sku,nonce})
 sessionStorage.removeItem(key)
 await refresh()
 }).disabled=!s.enabled||!s.authorized
 }
 const action=(action,id)=>async()=>{if(confirm('TEST MODE · '+action+' '+id+'?')){await api('admin',{action,id});await refresh()}}
 if(s.admin){
 add(root,'h2','Simulation console')
 button(root,s.enabled?'Emergency stop':'Enable authorized tests',action(s.enabled?'disable':'enable',''))
 const uid=add(root,'input','',{placeholder:'Test NOVA ID'})
 for(const a of ['authorize','block'])button(root,a,()=>action(a,uid.value)())
 }
 add(root,'h2',s.admin?'Test orders':'Purchase history')
 if(!s.orders.length)add(root,'p','No test purchases yet.')
 for(const o of s.orders){
 const card=add(root,'article','')
 const text=['ONTRIVIA · TEST MODE · No monetary value',o.id,new Date(o.created*1000).toISOString(),o.sku+' Gems · '+price(o.price),'Payment '+o.status+' · Delivery '+o.delivery].join('\n')
 add(card,'p',text)
 button(card,'Download test receipt',()=>{
 const href=URL.createObjectURL(new Blob([text],{type:'text/plain'}))
 const a=Object.assign(document.createElement('a'),{href,download:o.id+'.txt'})
 a.click();setTimeout(()=>URL.revokeObjectURL(href),5000)
 })
 if(s.admin)for(const a of o.delivery==='due'?['retry']:o.delivery==='delivered'?['duplicate','refund']:o.status==='pending'?['success','pending','cancelled','failed','timeout']:[])button(card,a,action(a,o.id))
 }
 if(s.admin){add(root,'h2','Recent audit');for(const a of s.audit)add(root,'p',[new Date(a.at*1000).toISOString(),a.actor,a.action,a.ref].join(' · '))}
}
run(refresh)
