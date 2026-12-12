// The real round-end animation of the fixed test, as frames. node film.js <out dir> <id> [every ms] [frames]
const {chromium}=require('playwright'),path=require('path'),fs=require('fs');
const URL='file://'+path.resolve(__dirname,'..','..','prototype-progress','index.html');
const [out,id,ev,nf]=[process.argv[2],process.argv[3]||'pile',+process.argv[4]||300,+process.argv[5]||12];
fs.mkdirSync(out,{recursive:true});
(async()=>{const b=await chromium.launch({executablePath:process.env.CHROME||'/opt/pw-browsers/chromium'});const c=await b.newContext({viewport:{width:390,height:844},deviceScaleFactor:1});const p=await c.newPage();
 p.on('pageerror',e=>console.log('PAGEERROR',e.message));
 await p.goto(URL+'?seed=7&top=54&prog='+id+'&test=1');await p.evaluate(()=>document.fonts.ready);
 const t0=Date.now();
 for(let i=0;i<nf;i++){await p.screenshot({path:path.join(out,`f${String(i).padStart(2,'0')}-${id}.png`),clip:{x:0,y:40,width:390,height:640}});const w=ev*(i+1)-(Date.now()-t0);if(w>0)await p.waitForTimeout(w)}
 await b.close()})().catch(e=>{console.error(e);process.exit(1)});
