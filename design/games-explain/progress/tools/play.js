// (progress copy) Plays the prototype by script in a phone-sized browser: full games to a winner (2 and 4 teams), the forfeit, the board,
// a pause, and a forehead turn in landscape. Fails on any console error. Usage: node design/games-explain/tools/play.js
const {chromium}=require('playwright'),path=require('path');
const URL='file://'+path.resolve(__dirname,'..','..','prototype-progress','index.html');
(async()=>{
 const b=await chromium.launch({executablePath:process.env.CHROME||'/opt/pw-browsers/chromium'});const errs=[];let games=0;
 async function page(w,h,q){const c=await b.newContext({viewport:{width:w,height:h},hasTouch:true});const p=await c.newPage();p.on('console',m=>{if(m.type()==='error'&&!/fonts\.g|ERR_|net::/.test(m.text()))errs.push(m.text())});p.on('pageerror',e=>errs.push('PAGEERROR '+e.message));await p.goto(URL+q);await p.waitForTimeout(300);return p}
 const tap=(p,sel)=>p.dispatchEvent(sel,'pointerdown',{clientX:100,clientY:700});
 async function game(p,teams){
  await p.click('#t-explain');await p.waitForSelector('#s-setup.on');
  const on=await p.$$eval('#teams .tm.on',e=>e.length);for(let i=on;i<teams;i++)await p.click('#teams .tm:not(.on)');
  await p.click('#ch-target .chip:first-child');await p.click('#b-start');
  for(let n=0;n<400;n++){
   const s=await p.evaluate(()=>T.S.scr);
   if(s==='hand'){await p.waitForTimeout(80);await p.click('#b-ready');await p.waitForSelector('#s-round.on',{timeout:5000})}
   else if(s==='round'){
    const st=await p.evaluate(()=>({run:T.R.run,who:T.R.who,kind:T.R.kind}));
    if(st.run){if(st.kind==='open'||st.kind==='tie'){if(n%2)await tap(p,'#b-ok');else await p.waitForTimeout(400)}else{for(let i=0;i<5;i++){await tap(p,i===2?'#b-skip':'#b-ok');await p.waitForTimeout(280)}await p.waitForTimeout(600)}}
    else if(st.who){await p.waitForTimeout(700);const bs=await p.$$('#who-g .wb');if(n%3===0)await p.click('#who-none');else await bs[n%bs.length].click()}
    else await p.waitForTimeout(150)}
   else if(s==='review'){await p.waitForTimeout(200);if(n%2)await p.click('#rv-l .rv:nth-child(2)');await p.click('#b-toroute')}
   else if(s==='route'){await p.waitForFunction(()=>document.querySelector('#b-next').style.visibility!=='hidden',{timeout:8000});await p.waitForTimeout(280);await p.click('#b-next')}
   else if(s==='win'){games++;return}
   else await p.waitForTimeout(100)}
  throw new Error('game did not end, '+await p.evaluate(()=>JSON.stringify({s:T.S.scr,R:T.R&&{run:T.R.run,who:T.R.who,kind:T.R.kind,left:T.R.left},G:T.G.teams.map(t=>t.score),turn:T.G.turn})))}
 let p=await page(390,844,'?fast=3&seed=11&clock='+(process.env.CLOCK||'run')+'&prog='+(process.env.PROG||'stamps'));
 await game(p,2);const sc=await p.evaluate(()=>T.G.teams.map(t=>[t.id,t.score]));console.log('2 teams',JSON.stringify(sc));
 await p.waitForTimeout(400);await p.click('#b-forf');await p.waitForFunction(()=>document.querySelector('#b-ffdone').style.visibility!=='hidden');await p.click('#b-ffre');await p.waitForFunction(()=>document.querySelector('#b-ffdone').style.visibility!=='hidden');
 await p.click('#b-ffdone');await p.waitForSelector('#s-hub.on');await p.click('#t-board');await p.waitForSelector('#s-board.on');console.log('board titles',await p.$$eval('#bd-page .tt',e=>e.length));
 await p.click('#s-board [data-go]');await game(p,4);console.log('4 teams',JSON.stringify(await p.evaluate(()=>T.G.teams.map(t=>[t.id,t.score]))));
 await p.click('#b-again');await p.waitForSelector('#s-hand.on');await p.click('#b-menu');await p.waitForSelector('#ov-pause.on');await p.click('#pz-go');await p.click('#b-ready');await p.waitForSelector('#s-round.on');
 await p.click('#b-pause');await p.waitForSelector('#ov-pause.on');await p.click('#pz-go');await p.waitForTimeout(200);await p.click('#b-pause');await p.click('#pz-end');await p.waitForSelector('#s-hub.on');
 // one team
 await p.click('#t-explain');await p.click('#teams .tm.on');await p.click('#teams .tm.on');await p.click('#teams .tm.on');if(await p.$$eval('#teams .tm.on',e=>e.length)!==1)throw new Error('one team');
 await p.click('#b-start');await p.click('#b-ready');await p.waitForSelector('#s-round.on');await p.waitForFunction(()=>T.R.who,{timeout:8000});await p.waitForTimeout(700);await p.click('#who-g .wb');await p.waitForSelector('#s-review.on');
 console.log('sounds',[...new Set(await p.evaluate(()=>T.Snd.log))].join(' '));console.log('haptics',[...new Set(await p.evaluate(()=>T.Hap.log))].join(' '));
 await p.context().close();
 // forehead, landscape
 p=await page(844,390,'?fast=3&seed=5');await p.click('#t-explain');await p.click('#seg-mode [data-mode=fh]');await p.click('#b-start');await p.waitForSelector('#fh.on');await p.click('#fh-ready');
 await p.waitForFunction(()=>T.F&&T.F.run,{timeout:5000});for(let i=0;i<4;i++){await p.dispatchEvent(i===1?'#fh-zsk':'#fh-zok','pointerdown');await p.waitForTimeout(450)}
 await p.waitForFunction(()=>document.querySelector('#fh-recap').style.display==='block',{timeout:8000});console.log('forehead total',await p.textContent('#fh-total'));await p.click('#fh-list .rv');await p.click('#fh-next');await p.waitForSelector('#fh-ready');await p.click('#fh-x');await p.waitForSelector('#s-setup.on');
 await b.close();
 console.log('games finished',games,'errors',errs.length);if(errs.length){console.log(errs.slice(0,10).join('\n'));process.exit(1)}
})().catch(e=>{console.error(e);process.exit(1)});
