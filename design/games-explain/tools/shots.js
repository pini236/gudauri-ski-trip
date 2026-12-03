// One still per frozen state of the prototype (?shot=<name>), 390 x 844 at double resolution (forehead: 844 x 390).
// Usage: node design/games-explain/tools/shots.js <out dir> [name ...]
const {chromium}=require('playwright'),path=require('path'),fs=require('fs');
const R=path.resolve(__dirname,'..'),URL='file://'+path.join(R,'prototype','index.html');
const font='file://'+path.resolve(R,'..','..','app/android/app/src/main/res/font/heebo.ttf');
const ALL=['hub','setup','setup-4','setup-fh','packs','settings','hand','hand-violet','hand-open','hand-mime','hand-tie','count','run-start','run-mid','run-last5','pass-mid','pass-last5','ball-mid','ball-last5','ball-end','stamp','streak','long','short','three','lefty','big','mime','open','who','who-4','who-1','review','route','route-4','route-final','win','forf','forf-edit','board','pause','pause-away','fh-place','fh-word','fh-ok','fh-skip','fh-recap'];
const WAIT={route:3400,'route-4':3200,'route-final':3200,win:2600,forf:6800,'forf-edit':7000,count:1300,stamp:1100,who:1500,'ball-end':700,hand:1300,'hand-violet':1300,'hand-open':1300,'hand-mime':1300,'hand-tie':1300};
(async()=>{
 const out=process.argv[2];if(!out){console.error('usage: shots.js <out dir> [name ...]');process.exit(1)}fs.mkdirSync(out,{recursive:true});
 const names=process.argv.length>3?process.argv.slice(3):ALL;const b=await chromium.launch({executablePath:process.env.CHROME||'/opt/pw-browsers/chromium'});
 for(const n of names){const fh=n.startsWith('fh-');const c=await b.newContext({viewport:fh?{width:844,height:390}:{width:390,height:844},deviceScaleFactor:2});const p=await c.newPage();
  p.on('pageerror',e=>console.log('PAGEERROR',n,e.message));
  await p.goto(URL+'?seed=7&top=54&shot='+n);await p.evaluate(()=>document.fonts.ready);await p.waitForTimeout(WAIT[n]||1000);
  await p.screenshot({path:path.join(out,'s-'+n+'.jpg'),quality:80,type:'jpeg'});await c.close();console.log(n)}
 await b.close()})().catch(e=>{console.error(e);process.exit(1)});
