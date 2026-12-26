// Run after building the original site. Only local fixtures, no network.
import assert from 'node:assert/strict'
import {readFileSync} from 'node:fs'
import {d1} from './ontrivia-store/scripts/d1.mjs'
import stage from './stage.mjs'
const sql=readFileSync('migration.sql','utf8')
process.chdir('ontrivia-store')
const UI=d1(),DB=d1()
DB.raw.exec('DROP TABLE orders;'+sql)
DB.raw.exec("INSERT INTO roles VALUES('owner',1,0)");UI.raw.exec("INSERT INTO users VALUES('user','a@example.invalid','qa',0); INSERT INTO links VALUES('user','nova-brawl','qa','Verified test name',0)")
const origin='https://local.invalid'
const call=(path,uid='qa',method='GET')=>stage.fetch(new Request(origin+path,{method,headers:{origin,'content-type':'application/json',cookie:'__Host-otnova='+'0'.repeat(64)},body:method==='GET'?undefined:'{}'}),{UI,DB,ADMIN_EMAIL:'admin@example.invalid',ID:{fetch:async url=>Response.json(url.endsWith('/me')?{uid}:{wallet:{gems:100},test_wallet:true})}})
assert.equal((await call('/api/admin/overview')).status,401)
assert.equal((await call('/api/admin/overview','owner')).status,200)
assert.equal((await call('/api/admin/gateway','owner','POST')).status,403)
assert.equal((await call('/api/orders','qa','POST')).status,403)
assert.equal((await (await call('/nova/state','qa','POST')).json()).name,undefined)
UI.raw.exec('UPDATE links SET verified=1')
assert.equal((await (await call('/nova/state','qa','POST')).json()).name,'Verified test name')
assert.equal((await (await call('/nova/state','owner','POST')).json()).name,undefined)
console.log('PASS staging admin, gateway lock, legacy checkout lock, verified name, cross-account isolation (local fixtures)')
