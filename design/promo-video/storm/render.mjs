// node render.mjs --frames 0,2.5,9 [--scale .5] [--out dir]   stills
// node render.mjs --video [--from 0 --to 585] [--out dir]     JPEG frames; encode.sh joins them with the sound
import {chromium} from 'playwright';import http from 'node:http';import fs from 'node:fs';import path from 'node:path';import {fileURLToPath} from 'node:url';
const D=path.dirname(fileURLToPath(import.meta.url)),R=path.resolve(D,'../../..');const a=(n,d)=>{const i=process.argv.indexOf('--'+n);return i<0?d:process.argv[i+1]};
const srv=http.createServer((q,s)=>{const f=path.join(R,decodeURIComponent(q.url.split('?')[0]));if(!f.startsWith(R)||!fs.existsSync(f)){s.writeHead(404);return s.end()}s.writeHead(200,{'content-type':f.endsWith('html')?'text/html':f.endsWith('js')?'text/javascript':'application/octet-stream'});fs.createReadStream(f).pipe(s)}).listen(0);
const out=a('out',path.join(D,'out'));fs.mkdirSync(out,{recursive:true});
const b=await chromium.launch({executablePath:process.env.PW_CHROME||'/opt/pw-browsers/chromium',args:['--no-sandbox','--use-angle=swiftshader','--enable-unsafe-swiftshader','--ignore-gpu-blocklist']});
const p=await b.newPage();p.on('console',m=>console.log(m.text()));p.on('pageerror',e=>console.log('ERR',e.message));p.setDefaultTimeout(0);
await p.goto(`http://localhost:${srv.address().port}/design/promo-video/storm/film.html`);
await p.evaluate(s=>init(document.getElementById('c'),s),+a('scale',1));
const V=process.argv.includes('--video');const fr=V?Array.from({length:+a('to',585)-+a('from',0)},(_,i)=>+a('from',0)+i):a('frames','0').split(',').map(Number);
for(const f of fr){const n=path.join(out,V?`f${String(f).padStart(4,'0')}.jpg`:`t${f.toFixed(2)}.jpg`);if(V&&fs.existsSync(n))continue;const t0=Date.now();
 const u=await p.evaluate(([t,q])=>{draw(t);return document.getElementById('c').toDataURL('image/jpeg',q)},[V?f/30:f,V?.97:.9]);fs.writeFileSync(n+'.tmp',Buffer.from(u.split(',')[1],'base64'));fs.renameSync(n+'.tmp',n);if(!V||f%20===0)console.log(path.basename(n),Date.now()-t0,'ms')}
await b.close();srv.close();
