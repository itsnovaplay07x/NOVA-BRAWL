import fs from 'node:fs'
import {gzipSync} from 'node:zlib'
const assets={},dir='ontrivia-store/dist'
for(const name of fs.readdirSync(dir,{recursive:true})){
 if(name==='_worker.js'||!fs.statSync(dir+'/'+name).isFile())continue
 const type=({js:'text/javascript',webp:'image/webp',png:'image/png',css:'text/css',webmanifest:'application/manifest+json',html:'text/html',txt:'text/plain'})[name.split('.').pop()]
 if(type)assets['/'+name]=[type,gzipSync(fs.readFileSync(dir+'/'+name)).toString('base64')]
}
fs.writeFileSync('assets.mjs','export default '+JSON.stringify(assets))
fs.copyFileSync(dir+'/_worker.js','original.mjs')
