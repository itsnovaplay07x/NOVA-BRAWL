export const packs=new Map([[30,2900],[80,7900],[170,14900],[360,29900],[950,74900],[2000,149900]])
export const now=()=>Math.floor(Date.now()/1000)
export async function mac(secret){
 if(!secret)throw Error()
 return crypto.subtle.importKey('raw',new TextEncoder().encode(secret),{name:'HMAC',hash:'SHA-256'},false,['sign','verify'])
}
