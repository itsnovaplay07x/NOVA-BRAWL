// Private Miniflare binding only. No HTTP listener, secrets or client-controlled file names.
import {execFile} from 'node:child_process'
import {promisify} from 'node:util'
import {mkdtemp,rm,writeFile} from 'node:fs/promises'
import {tmpdir} from 'node:os'
export async function verifier(req){
 const data=await req.json(), rows=data.inputs
 if(!Array.isArray(rows)||rows.length<3||rows.length>6400||
 !rows.every((r,i)=>Array.isArray(r)&&r.length===4&&r.every(Number.isFinite)&&Number.isInteger(r[0])&&r[0]>=0&&r[0]<12600&&(!i||r[0]>=rows[i-1][0])&&[0,1,2].includes(r[1])&&Math.hypot(r[2],r[3])<=1.00001))return new Response(null,{status:400})
 const dir=await mkdtemp(tmpdir()+'/verify-')
 try{
  await writeFile(dir+'/input',JSON.stringify(data))
  const {stdout}=await promisify(execFile)('godot',['--headless','-s','native/tools/replay_pass.gd'],{cwd:'..',timeout:60000,env:{PATH:process.env.PATH,HOME:dir,PASS_INPUT:dir+'/input'}})
  return Response.json(JSON.parse(stdout.split('RESULT ')[1].split('\n')[0]))
 }catch{return new Response(null,{status:422})}
 finally{await rm(dir,{recursive:true,force:true})}
}
