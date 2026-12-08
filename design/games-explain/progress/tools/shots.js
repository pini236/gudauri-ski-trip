// Stills of the progress displays. node shots.js <out dir> [scene ...] [--c stamps,ledger,...]
// scenes: pt-before pt-mid pt-after pt-after2 pt-four pt-long pt-two pt-big pt-start pt-last (and any scene of ../../prototype-progress)
const {chromium}=require('playwright'),path=require('path'),fs=require('fs');
const URL='file://'+path.resolve(__dirname,'..','..','prototype-progress','index.html');
const a=process.argv.slice(2),out=a[0],ci=a.indexOf('--c'),ids=ci>0?a[ci+1].split(','):['wheels','stamps','ledger','pile','lanes','rings','route'];
const scenes=a.slice(1,ci>0?ci:undefined);if(!out||!scenes.length){console.error('usage: shots.js <out> <scene...> [--c ids]');process.exit(1)}
fs.mkdirSync(out,{recursive:true});
(async()=>{const b=await chromium.launch({executablePath:process.env.CHROME||'/opt/pw-browsers/chromium'});
 for(const s of scenes)for(const c of ids){const ctx=await b.newContext({viewport:{width:390,height:844},deviceScaleFactor:2});const p=await ctx.newPage();p.on('pageerror',e=>console.log('PAGEERROR',s,c,e.message));
  p.on('console',m=>{if(m.type()==='error'&&!/fonts\.g|ERR_|net::/.test(m.text()))console.log('CONSOLE',s,c,m.text())});
  await p.goto(URL+'?seed=7&top=54&shot='+s+'&prog='+c+(process.env.QS||''));await p.evaluate(()=>document.fonts.ready);await p.waitForTimeout(900);
  await p.screenshot({path:path.join(out,s+'-'+c+'.png')});await ctx.close();console.log(s,c)}
 await b.close()})().catch(e=>{console.error(e);process.exit(1)});
