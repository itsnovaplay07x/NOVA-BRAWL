// Private cosmetic snapshots and untrusted offline records only. Never used for rewards.
const int=(n,max=2147483647)=>Number.isSafeInteger(n)&&n>=0&&n<=max
const vector=(v,n,max)=>Array.isArray(v)&&v.length===n&&v.every(x=>int(x,max))
const sum=v=>v.reduce((x,y)=>x+y,0)
const exact=(o,keys)=>o&&Object.keys(o).sort().join(',')===keys
function valid(s){
 if(!exact(s,'avatar,card,player,stats')||typeof s.player!=='string'||!/^[\p{L}\p{N}][\p{L}\p{M}\p{N} _-]{1,9}$/u.test(s.player)||!int(s.avatar,3))return false
 const c=s.card,t=s.stats
 if(!exact(c,'badges,color,favorite,scene,suit,title')||!['PIP','TITAN','VOLT','SHADOW','MEDIX'].includes(c.favorite)||typeof c.suit!=='boolean'||!int(c.color,5)||!int(c.scene,3)||!int(c.title,3)||!vector(c.badges,2,5)||(c.badges[0]&&c.badges[0]===c.badges[1]))return false
 return exact(t,'best,kills,lost,peak,plays,run,total,wins')&&vector(t.plays,5)&&vector(t.wins,8)&&[t.best,t.kills,t.lost,t.peak,t.run,t.total].every(x=>int(x))&&sum(t.plays)===t.total&&sum(t.wins)+t.lost<=t.total&&t.run<=t.best&&t.best<=sum(t.wins)
}
export async function profile(db,uid,b,json,fail){
 if(!int(b.revision)||Object.keys(b).some(k=>!['revision','snapshot'].includes(k)))return fail('invalid')
 const read=async()=>{const row=await db.prepare('SELECT revision,snapshot FROM brawl_profiles WHERE uid=?').bind(uid).first()
 return row?{revision:row.revision,snapshot:JSON.parse(row.snapshot)}:{revision:0,snapshot:null}}
 if(!('snapshot' in b))return json(await read())
 if(!valid(b.snapshot))return fail('invalid')
 const raw=JSON.stringify(b.snapshot)
 const row=await (b.revision===0?
 db.prepare('INSERT OR IGNORE INTO brawl_profiles(uid,revision,snapshot) VALUES(?,1,?) RETURNING revision').bind(uid,raw):
 db.prepare('UPDATE brawl_profiles SET snapshot=?,revision=revision+1 WHERE uid=? AND revision=? RETURNING revision').bind(raw,uid,b.revision)).first()
 if(row)return json(row)
 const current=await read()
 if(JSON.stringify(current.snapshot)===raw)return json({revision:current.revision})
 return json(current,409)
}
