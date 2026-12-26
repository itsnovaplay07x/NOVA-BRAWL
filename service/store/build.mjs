import {readFileSync,writeFileSync} from 'node:fs'
const asset=(ext,type)=>[type,readFileSync('panel.'+ext,'utf8')]
writeFileSync('assets.mjs','export default '+JSON.stringify({'/':asset('html','text/html'),'/panel.css':asset('css','text/css'),'/panel.js':asset('js','text/javascript')}))
