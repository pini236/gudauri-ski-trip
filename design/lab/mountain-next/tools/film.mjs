// node tools/film.mjs <out dir> <w> <h> <samples> <fps> [from] [to] [step] : frames f00000.jpg...; w/h in real pixels
import {serve,launch} from './shot.mjs';import fs from 'fs';const [,,out,w,h,n,fps,from=0,to=1e9,step=1]=process.argv;const {s,url}=await serve(),b=await launch(),p=await b.newPage({viewport:{width:390,height:Math.round(390*h/w)},deviceScaleFactor:w/390});p.on('pageerror',e=>console.log(e.stack));
await p.goto(url+'index.html?film');await p.waitForFunction(()=>window.ready,null,{timeout:60000});const N=Math.floor(await p.evaluate(()=>window.filmLen)*fps);let t0=Date.now(),c=0;
for(let i=+from;i<Math.min(N,to);i+=+step){const f=`${out}/f${String(i).padStart(5,'0')}.jpg`;if(fs.existsSync(f))continue;await p.evaluate(([t,w,h,n])=>filmAt(t,w,h,n),[i/fps,+w,+h,+n]);await p.screenshot({path:f,type:'jpeg',quality:95});c++}
console.log('frames',N,'per frame',((Date.now()-t0)/c/1000).toFixed(2),'s');await b.close();s.close()
