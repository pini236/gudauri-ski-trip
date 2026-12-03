// One still per frozen state of the prototype (?shot=<name>), 390 x 844 at double resolution (forehead: 844 x 390).
// Usage: node design/games-explain/tools/shots.js <out dir> [name ...]
const {chromium}=require('playwright'),path=require('path'),fs=require('fs');
const R=path.resolve(__dirname,'..'),URL='file://'+path.join(R,'prototype','index.html');
const font='file://'+path.resolve(R,'..','..','app/android/app/src/main/res/font/heebo.ttf');
const ALL=['hub','setup','setup-4','setup-fh','packs','settings','hand-red','hand-black','hand-open','hand-mime','hand-tie','count','round-start','round-mid','round-stamp','round-streak','round-long','round-one','round-last5','round-black','round-three','round-lefty','round-big','round-mime','round-open','who','who-4','who-1','review','cable','cable-4','cable-final','win','forf','forf-edit','board','pause','pause-away','fh-place','fh-word','fh-ok','fh-skip','fh-recap'];
const WAIT={cable:3400,'cable-4':3200,'cable-final':3200,win:3600,forf:6500,'forf-edit':6800,count:1300,'round-stamp':1100};
(async()=>{
 const out=process.argv[2];if(!out){console.error('usage: shots.js <out dir> [name ...]');process.exit(1)}fs.mkdirSync(out,{recursive:true});
 const names=process.argv.length>3?process.argv.slice(3):ALL;const b=await chromium.launch({executablePath:process.env.CHROME||'/opt/pw-browsers/chromium'});
 for(const n of names){const fh=n.startsWith('fh-');const c=await b.newContext({viewport:fh?{width:844,height:390}:{width:390,height:844},deviceScaleFactor:2});const p=await c.newPage();
  p.on('pageerror',e=>console.log('PAGEERROR',n,e.message));
  await p.route('**fonts.googleapis.com/**',r=>r.fulfill({contentType:'text/css',body:`@font-face{font-family:Heebo;src:url(${font});font-weight:100 900}`}));
  await p.goto(URL+'?seed=7&top=54&shot='+n);await p.waitForTimeout(WAIT[n]||1000);
  await p.screenshot({path:path.join(out,'s-'+n+'.jpg'),quality:80,type:'jpeg'});await c.close();console.log(n)}
 await b.close()})().catch(e=>{console.error(e);process.exit(1)});
