/* The descent, redesigned: a DESIGN PROTOTYPE engine (not the build).
   One file draws every still on the canvas boards and runs the playable prototype.
   Real: the run profiles (the game's own PROFILES), the skylines and the six lights (tools/data.py).
   Game objects (jumps, powder, ice, the storm, khachapuri, the dog) are placed by rule here; the
   build gets hand-tuned layouts in a shared fixture (see the handoff). World units are metres, y up. */
(function(){
'use strict';
const GD=window.GD, G=9.81, EXAG=1.5, VMAX=30, SPACING=3.0;
const COATS=['#E0473C','#2F6FE0','#F2B633','#22A268','#8A5BE0','#F07F2E'];
const RUNCOL={green:'#198549',blue:'#1F5FC4',red:'#D1342B',black:'#13233A'};
// six chapters of one ski day: run index, light, and what the chapter adds
const LEVELS=[
 {run:0,light:'morning',id:'pirveli',  kick:150,big:0,   zones:[],                 par:75},
 {run:1,light:'noon',   id:'kikilo',   kick:120,big:.5,  zones:['powder'],         par:62},
 {run:2,light:'after',  id:'tatra',    kick:150,big:.5,  zones:['powder','ice'],dog:1, par:118},
 {run:3,light:'sunset', id:'sadzele3', kick:125,big:1,   zones:['ice','wind','fog'], par:78},
 {run:4,light:'blue',   id:'sadzele1', kick:130,big:1,   zones:['powder','ice','wind'],storm:1, par:112},
 {run:0,light:'night',  id:'pirveli-night',kick:95,big:1,zones:[],lamps:1,         par:75}];
const mix=(a,b,t)=>a.map((v,i)=>v+(b[i]-v)*t), rgb=(c,a)=>a==null?`rgb(${c.map(v=>Math.round(v)).join(',')})`:`rgba(${c.map(v=>Math.round(v)).join(',')},${a})`;
const hex=h=>[1,3,5].map(i=>parseInt(h.slice(i,i+2),16)), clamp=(v,a,b)=>Math.max(a,Math.min(b,v));
function rng(seed){ return ()=>{ seed|=0; seed=seed+0x6D2B79F5|0; let t=Math.imul(seed^seed>>>15,1|seed); t=t+Math.imul(t^t>>>7,61|t)^t; return ((t^t>>>14)>>>0)/4294967296; }; }
const hash=i=>{ const v=Math.sin(i*127.1)*43758.5; return v-Math.floor(v); };

function build(li, me){
  const LV=LEVELS[li], R=GD.runs[LV.run], n=R.h.length, RL=R.len, rnd=rng(li*7919+31), h0=R.h[0];
  const w={li,LV,R,RL,me:me==null?5:me,light:GD.lights[LV.light]};
  const base=R.h.map(v=>(v-h0)*EXAG);
  const steep=i=>(base[Math.max(0,i-4)]-base[Math.min(n-1,i+4)])/40;
  w.kickers=[]; let lastK=-999;
  for(let i=22;i<n-26;i++){ const s1=(base[i-6]-base[i])/30, s2=(base[i]-base[i+6])/30;
    if((s2-s1>0.07 && i*5-lastK>LV.kick*.6) || i*5-lastK>LV.kick){ w.kickers.push({x:i*5, h:1.5+LV.big*(0.5+rnd()*1.1)+rnd()*.4}); lastK=i*5; } }
  const T=new Float32Array(n);
  for(let i=0;i<n;i++){ const x=i*5; let y=base[i]+Math.sin(x*0.031+1.3)*0.5;
    for(const k of w.kickers){ const d=x-k.x; if(d>-18&&d<=0) y+=k.h*((d+18)/18)**2; } T[i]=y; }
  w.T=T; w.realH=x=>{ const i=clamp(x/5,0,n-1.001), i0=Math.floor(i); return R.h[i0]+(R.h[i0+1]-R.h[i0])*(i-i0); };
  w.ground=x=>{ const i=clamp(x/5,0,n-1.001), i0=Math.floor(i), f=i-i0; return T[i0]*(1-f)+T[i0+1]*f; };
  w.slope=x=>Math.atan2(w.ground(x+1)-w.ground(x-1),2);
  const busy=(x,r)=>x<70||x>RL-70||w.kickers.some(k=>x>k.x-r-20&&x<k.x+r+26);
  const over=(a,b)=>a<70||b>RL-70||w.kickers.some(k=>k.x+24>a&&k.x-20<b);
  w.zones=[]; let zx=170+rnd()*90; const kinds=LV.zones.filter(k=>k==='powder'||k==='ice');
  while(kinds.length&&zx<RL-130){ const kind=kinds[Math.floor(rnd()*kinds.length)], wd=kind==='powder'?24+rnd()*10:30+rnd()*14;
    if(!over(zx,zx+wd)){ w.zones.push({kind,x0:zx,x1:zx+wd}); zx+=190+rnd()*170; } else zx+=9; }
  if(LV.zones.includes('wind')){ let c=0; for(let x=80;x<RL-80&&c<3;x+=5) if(w.realH(x)>2900&&!over(x,x+44)&&!w.zones.some(z=>x<z.x1+10&&x+44>z.x0-10)){ w.zones.push({kind:'wind',x0:x,x1:x+44}); c++; x+=230; } }
  if(LV.zones.includes('fog')) w.zones.push({kind:'fog',x0:RL*.42,x1:RL*.42+170});
  w.zoneAt=x=>{ for(const z of w.zones) if(z.kind!=='fog'&&x>=z.x0&&x<=z.x1) return z; return null; };
  w.coins=[];
  for(const k of w.kickers){ const span=12+k.h*4; for(let j=0;j<5;j++){ const f=(j+.5)/5; w.coins.push({x:k.x+3+span*f,dy:1.2+(1.6+k.h*1.4)*Math.sin(Math.PI*f)}); } }
  for(let x=95;x<RL-70;x+=120+rnd()*70){ if(busy(x,14)) continue; for(let j=0;j<4;j++) w.coins.push({x:x+j*2.6,dy:.95}); }
  const others=[0,1,2,3,4,5].filter(i=>i!==w.me);
  w.spots=others.map((fi,k)=>{ let x=RL*(0.08+0.15*k)+14; for(let j=0;j<30&&(busy(x,6)||w.zoneAt(x));j++) x+=7; return {fi,x,got:false,joinT:0}; });
  w.dog=LV.dog?{x:RL*.55,awake:false,t:0}:null; if(w.dog){ for(let j=0;j<30&&busy(w.dog.x,10);j++) w.dog.x+=8; }
  w.storm=LV.storm?{x:-140,v:9}:null;
  // state
  w.P={x:3,y:w.ground(3),s:0,vx:0,vy:0,air:false,ang:w.slope(3),airRot:0,crash:0,crouch:0,inv:0,airT:0,squash:0,loadT:0,loading:false,flipArm:false};
  w.t=0; w.state='ready'; w.hold=false; w.crew=[]; w.hist=[]; w.tracks=[[3,3]]; w.rec=[]; w.parts=[]; w.events=[]; w.pops=[];
  w.score=0; w.stats={flips:0,coins:0,falls:0,maxFlip:0,perfect:0,caught:false}; w.shake=0; w.slow=1; w.zoom=0; w.finT=0; w.strag=null; w.out=[]; w.flow=0; w.inStorm=0; w.ghost=null;
  return w;
}
function spray(w,x,y,n,spd,up){ for(let i=0;i<n;i++) w.parts.push({x,y,vx:-spd*(0.3+Math.random()*0.7),vy:.6+Math.random()*(up||3),life:.5+Math.random()*.6,r:.1+Math.random()*.22}); }
function note(w,type,k){ if(w.onNote) w.onNote(type,k); }
function addPts(w,pts,x,y,fi){ w.score+=pts; w.pops.push({pts,x,y,t:0,fi}); }
function press(w){ if(w.state==='ready'){ w.state='run'; w.P.s=10; note(w,'go'); } /* a push out of the gate: the tops of the real runs are nearly flat */ if(w.state!=='run') return; w.hold=true; const P=w.P; if(P.air){ P.flipArm=true; return; } P.loading=P.crash<=0; P.loadT=0; }
function release(w){ const was=w.hold, P=w.P; w.hold=false; P.flipArm=false; if(!was||!P.loading) return; P.loading=false; if(w.state!=='run'||P.air||P.crash>0) return;
  const lip=w.kickers.find(k=>k.x-P.x>-0.8&&k.x-P.x<3.4), k=Math.min(1,P.loadT/0.32); let pop=(5.2+3.6*k)*(lip?1.35:.62);
  const a=w.slope(P.x); P.air=true; P.vx=P.s*Math.cos(a)-pop*Math.sin(a)*.55; P.vy=P.s*Math.sin(a)+pop*Math.cos(a); P.airRot=0; P.airT=0; P.squash=1; P.perfect=!!lip;
  const tr=w.tracks[w.tracks.length-1]; if(tr) tr[1]=P.x;
  if(lip){ lip.flash=1; w.stats.perfect++; w.events.push({x:P.x,type:'pop',pts:40}); addPts(w,40,P.x,P.y+3,w.me); note(w,'perfect'); } else note(w,'hop');
  for(let i=0;i<(lip?26:8);i++){ const d=Math.random()<.5?-1:1; w.parts.push({x:P.x+d*.4,y:P.y+.1,vx:d*(2+Math.random()*4)+P.vx*.3,vy:1.5+Math.random()*3.5,life:.45+Math.random()*.4,r:.12+Math.random()*.2}); } }
function crash(w){ const P=w.P; P.crash=1; P.inv=2; P.air=false; P.y=w.ground(P.x); P.s*=.4; w.shake=12; w.stats.falls++; w.flow=0; spray(w,P.x,P.y+.5,36,6,4); note(w,'fall');
  if(w.strag){ w.out.push(w.strag.fi); w.strag=null; } const last=w.crew.pop(); if(last) w.strag={fi:last.fi,t:6,x:P.x-2}; w.tracks.push([P.x,P.x]); }
function land(w){ const P=w.P, a=w.slope(P.x), rel=Math.atan2(Math.sin(P.ang-a),Math.cos(P.ang-a)), n=Math.floor((Math.abs(P.airRot)+0.9)/(2*Math.PI));
  P.air=false; P.y=w.ground(P.x); w.tracks.push([P.x,P.x]); if(Math.abs(rel)>0.75){ crash(w); return; }
  const along=P.vx*Math.cos(a)+P.vy*Math.sin(a); P.s=clamp(along,4,VMAX); P.ang=a; P.squash=-Math.min(1,P.airT*.9); if(P.airT>.8) w.shake=Math.max(w.shake,2+P.airT*2);
  spray(w,P.x,P.y,10+n*12,P.s*.5,3);
  if(n>0){ w.stats.flips+=n; w.stats.maxFlip=Math.max(w.stats.maxFlip,n); P.s=Math.min(VMAX+3,P.s+3*n); w.slow=.4; w.events.push({x:P.x,type:'flip',pts:100*n,n}); addPts(w,100*n,P.x,P.y+3,w.me); w.flow++; note(w,'flip',0); }
  else if(P.airT>.45){ const clean=Math.abs(rel)<.16; if(clean){ P.s+=1.2; w.events.push({x:P.x,type:'clean',pts:20}); addPts(w,20,P.x,P.y+3,w.me); w.flow++; note(w,'land',0); } else note(w,'thud'); }
  if(w.hold){ P.loading=true; P.loadT=0; P.flipArm=false; } }
function histAt(w,x){ const h=w.hist; let lo=0,hi=h.length-1; if(hi<0||x<=h[0].x) return {x,y:w.ground(x),ang:w.slope(x),air:false,c:0};
  while(hi-lo>1){ const m=(lo+hi)>>1; if(h[m].x<x) lo=m; else hi=m; } return h[lo]; }
function step(w,dt){
  if(w.state==='ready'||w.state==='end') { w.t+=dt*.0; anim(w,dt); return; }
  dt*=w.slow; w.slow=Math.min(1,w.slow+dt*1.8); w.t+=dt; const P=w.P, a=w.slope(P.x), z=w.zoneAt(P.x);
  const tuck=w.state==='run'&&w.hold&&(P.air?!!P.flipArm:P.crash<=0); if(P.loading) P.loadT+=dt; P.inv=Math.max(0,P.inv-dt);
  if(w.state==='fin'){ w.finT+=dt; P.s=Math.max(0,P.s-9*dt); P.x+=P.s*Math.cos(a)*dt; if(P.air){ P.vy-=G*dt; P.y+=P.vy*dt; if(P.y<=w.ground(P.x)) P.air=false; } if(!P.air) P.y=w.ground(P.x); P.ang+=(a-P.ang)*Math.min(1,dt*10); P.crouch*=.9; if(w.finT>2.2){ w.state='end'; finish(w); } }
  else if(P.crash>0){ P.crash-=dt; P.s=Math.max(0,P.s-6*dt); P.x+=P.s*Math.cos(a)*dt; P.y=w.ground(P.x); P.ang+=dt*9; if(P.crash<=0){ P.ang=a; P.s=Math.max(P.s,4); } }
  else if(!P.air){ P.crouch+=((tuck?1:0)-P.crouch)*Math.min(1,dt*8);
    let drag=tuck?0.0022:0.0034, mu=0.035, push=0;
    if(z&&z.kind==='powder'){ drag*=4.5; mu=.09; } if(z&&z.kind==='ice'){ drag*=.8; mu=.008; } if(z&&z.kind==='wind') push=tuck?.8:4.2; if(w.inStorm>.5) push+=tuck?.4:1.6;
    P.s+=(-G*Math.sin(a)-drag*P.s*P.s-mu*G*Math.cos(a)-push)*dt; P.s=clamp(P.s,3.2,VMAX);
    const nx=P.x+P.s*Math.cos(a)*dt, bend=(a-w.slope(P.x+2.5))/2.5;
    if(P.s>7&&bend*P.s*P.s>G*Math.cos(a)*1.05){ P.air=true; P.vx=P.s*Math.cos(a); P.vy=P.s*Math.sin(a); P.airRot=0; P.airT=0; P.perfect=false; P.x=nx; P.y+=P.vy*dt; const tr=w.tracks[w.tracks.length-1]; if(tr) tr[1]=P.x; }
    else { P.x=nx; P.y=w.ground(nx); const tr=w.tracks[w.tracks.length-1]; if(tr) tr[1]=P.x; }
    P.ang+=(a-P.ang)*Math.min(1,dt*14); const sp=z&&z.kind==='powder'?4:1; if(Math.random()<P.s*dt*2.6*sp) spray(w,P.x-.6,P.y+.1,sp+(P.s>14?1:0),P.s*.5,sp>1?5:3); }
  else { P.airT+=dt; const v=Math.hypot(P.vx,P.vy), d=1-0.0034*v*dt; P.vx*=d; P.vy*=d; const gk=Math.abs(P.vy)<2.2?.7:(P.vy<0?1.12:1); P.vy-=G*gk*dt; P.x+=P.vx*dt; P.y+=P.vy*dt;
    const spin=tuck?7.6:0; P.ang+=spin*dt; P.airRot+=spin*dt;
    if(!tuck){ const tg=w.slope(P.x), rel=Math.atan2(Math.sin(P.ang-tg),Math.cos(P.ang-tg)), fwd=P.airRot>.5&&rel>0?Math.min(2*Math.PI-((P.airRot%(2*Math.PI))||2*Math.PI),9):0;
      const st=fwd>0&&fwd<1.6?Math.min(fwd,4*dt):-Math.sign(rel)*Math.min(Math.abs(rel),2.6*dt); P.ang+=st; if(st>0) P.airRot+=st; }
    P.crouch+=((tuck?1:0)-P.crouch)*Math.min(1,dt*10); if(P.y<=w.ground(P.x)) land(w); }
  if(P.squash){ P.squash*=Math.pow(.0008,dt); if(Math.abs(P.squash)<.02) P.squash=0; }
  const hgt=P.y-w.ground(P.x);
  if(w.state==='run'){
    for(const c of w.coins){ if(c.got) continue; const cy=w.ground(c.x)+c.dy; if(Math.abs(P.x-c.x)<1.3&&Math.abs(P.y+.9-cy)<1.6){ c.got=true; w.stats.coins++; w.score+=10; note(w,'coin',w.stats.coins); w.parts.push({x:c.x,y:cy,vx:0,vy:3,life:.5,r:.25,gold:1}); } }
    for(const c of w.spots){ if(c.got) continue; if(Math.abs(P.x-c.x)<4&&P.crash<=0){ c.got=true; c.joinT=.7; w.crew.push({fi:c.fi,ev:w.events.length}); w.score+=150; note(w,'join',w.crew.length); } }
    if(w.dog&&!w.dog.awake&&P.x>w.dog.x-1.5){ w.dog.awake=true; w.dog.jumped=hgt>.5; note(w,'dog'); }
    if(P.x>=w.RL-8){ w.state='fin'; w.finT=0; w.hold=false; note(w,'finish'); }
  }
  if(w.dog&&w.dog.awake) w.dog.t+=dt;
  // the wave: every friend repeats each move a beat later, and scores it again
  w.crew.forEach((c,k)=>{ const cx=P.x-SPACING*(k+1); while(c.ev<w.events.length&&w.events[c.ev].x<=cx){ const e=w.events[c.ev++]; addPts(w,e.pts,e.x,w.ground(e.x)+3+k*.5,c.fi); note(w,e.type==='flip'?'flip':'land',k+1); } });
  if(w.strag){ w.strag.t-=dt; w.strag.x=Math.min(P.x-2,w.strag.x+(P.s+ (P.x-w.strag.x>14?7:2))*dt); if(w.strag.t<=0&&P.crash<=0){ w.crew.push({fi:w.strag.fi,ev:w.events.length}); w.strag=null; note(w,'back'); } }
  const lh=w.hist[w.hist.length-1]; if(!lh||P.x-lh.x>.15||P.air!==lh.air) w.hist.push({x:P.x,y:P.y,ang:P.ang,air:P.air,c:P.crouch}); if(w.hist.length>5000) w.hist.splice(0,1000);
  for(const c of w.spots) c.joinT=Math.max(0,c.joinT-dt);
  if(!w.rec.length||w.t-w.rec[w.rec.length-1][0]>=.1) w.rec.push([+w.t.toFixed(2),+P.x.toFixed(1),+P.y.toFixed(1),+P.ang.toFixed(2)]);
  if(w.storm&&w.state==='run'){ const S=w.storm, as=Math.max(0,-Math.sin(w.slope(Math.max(0,S.x)))); let tv=Math.min(23,6+w.t*.05+as*52); if(P.x-S.x>150) tv=Math.max(tv,P.s+3); if(S.x>P.x+30) tv=Math.min(tv,P.s-2);
    S.v+=(tv-S.v)*Math.min(1,dt*.8); if(w.t>2) S.x+=S.v*dt; const inn=S.x>P.x?1:0; w.inStorm+=(inn-w.inStorm)*Math.min(1,dt*2.5); if(inn) w.stats.caught=true; }
  anim(w,dt);
}
function anim(w,dt){ for(const p of w.parts){ p.vy-=G*.35*dt; p.x+=p.vx*dt; p.y+=p.vy*dt; p.life-=dt; } w.parts=w.parts.filter(p=>p.life>0); if(w.parts.length>600) w.parts.splice(0,w.parts.length-600);
  for(const p of w.pops) p.t+=dt; w.pops=w.pops.filter(p=>p.t<1.1); for(const k of w.kickers) if(k.flash) k.flash=Math.max(0,k.flash-dt*2.5); w.shake=Math.max(0,w.shake-dt*40); w.clock=(w.clock||0)+dt; }
function mission(w){ const s=w.stats; return [s.perfect>=5, s.flips>=3, w.t<=w.LV.par, s.falls===0, !s.caught, w.score>=6000][w.li]; }
function finish(w){ const got=w.crew.length; w.score+=got*200+Math.max(0,Math.round(600-w.t*3)); w.goals=[true,got===5,mission(w)]; w.stars=w.goals.filter(Boolean).length; if(w.onEnd) w.onEnd(w); }

/* ---------------- drawing ---------------- */
function draw(c,W,H,w,o){
  o=o||{}; const P=w.P, L=w.light, LV=w.LV, rtl=o.dir==='rtl', lit=L.lit, shade=L.shade, night=LV.light==='night', dusk=LV.light==='blue';
  const hNow=Math.max(0,P.y-w.ground(P.x));
  const nC=w.crew.length+(w.strag?1:0); const want=(o.ppm||W/(13.5+nC*1.1+P.s*.16+Math.min(hNow,12)*.55)); w.zoom=w.zoom?w.zoom+(want-w.zoom)*.06:want; const sc=o.ppm||w.zoom;
  const sNear=w.storm?clamp(1-(P.x-w.storm.x)/55,0,1):0; const ax=o.ax==null?Math.min(.74,.3+Math.min(nC,5)*.058+sNear*.3):o.ax, look=o.look==null?clamp(P.s/VMAX,0,1)*6:o.look;
  const camX=P.x-W*ax/sc, gA=w.ground(P.x+look+4), camY=(o.camY!=null?o.camY:(P.y*.55+gA*.45)+Math.min(hNow,12)*.3)+H*(o.ay==null?.12:o.ay)/sc;
  const sx=x=>(x-camX)*sc, sy=y=>H*.5-(y-camY)*sc, prog=clamp(P.x/w.RL,0,1);
  // sky: the painted mountain's own zenith and horizon for this hour
  let g=c.createLinearGradient(0,0,0,H*.72); g.addColorStop(0,rgb(L.zen)); if(L.band){ g.addColorStop(.62,rgb(mix(L.zen,L.hor,.75))); g.addColorStop(.86,rgb(L.band)); g.addColorStop(1,rgb(mix(L.band,[255,236,214],.45))); } else g.addColorStop(1,rgb(L.hor)); c.fillStyle=g; c.fillRect(0,0,W,H);
  const WIN=54, ppd=W/WIN, head=w.R.heading, lookAz=(head+(rtl?90:-90)+360)%360, pan=(prog-.5)*54*(rtl?-1:1), hy=H*(o.hy==null?.52:o.hy)+(camY-w.ground(P.x))*sc*.06;
  const stormK=w.storm?clamp(w.inStorm,0,1):0;
  if(night||dusk){ const ns=night?150:60; for(let i=0;i<ns;i++){ const x=hash(i*3.1)*W, y=hash(i*7.7)*hy*.95, r=hash(i*1.3)<.12?1.5:.8; c.fillStyle=`rgba(255,255,255,${(night?.85:.5)*(0.35+0.65*hash(i*9.1))*(0.75+0.25*Math.sin((w.clock||0)*2+i))})`; c.fillRect(x,y,r,r); } }
  // the sun (or the moon), where it really stands for a camera looking across the run
  let rel=((L.az-lookAz+540)%360)-180-pan; const sunX=W/2+rel*ppd, sunY=hy-L.alt*ppd*(night?.55:1); const sunIn=Math.abs(rel)<WIN*.75&&!dusk;
  if(sunIn){ const warm=L.band?[255,214,170]:[255,250,235], R0=night?13:(L.band?24:17);
    for(const [rr,al] of night?[[70,.10],[34,.16]]:[[W*.9,.16],[W*.42,.22],[90,.34],[44,.5]]){ const gg=c.createRadialGradient(sunX,sunY,0,sunX,sunY,rr); gg.addColorStop(0,rgb(warm,al)); gg.addColorStop(1,rgb(warm,0)); c.fillStyle=gg; c.fillRect(0,0,W,H); }
    c.fillStyle=night?'#F3F1E6':rgb(L.band?[255,236,206]:[255,255,246]); c.beginPath(); c.arc(sunX,sunY,R0,0,7); c.fill();
    if(night){ c.fillStyle=rgb(L.zen,.9); c.beginPath(); c.arc(sunX+6,sunY-4,R0*.92,0,7); c.fill(); } }
  // three real ridgelines, far to near
  const sky=w.R.sky[rtl?'rtl':'ltr'], NS=sky[0].length, FOV=110;
  for(let b=2;b>=0;b--){ const col=b===2?mix(L.hor,shade,.42):b===1?mix(L.hor,shade,.72):mix(shade,mix(L.zen,shade,.5),.35), par=[.0,.004,.012][2-b]*0;
    const pts=[]; for(let px=-8;px<=W+8;px+=4){ const deg=(px-W/2)/ppd+pan, fi=clamp((deg/FOV+.5)*(NS-1),0,NS-1.001), i0=Math.floor(fi), v=sky[b][i0]+(sky[b][i0+1]-sky[b][i0])*(fi-i0); pts.push([px,hy-Math.max(v,-12)*ppd]); }
    const path=()=>{ c.beginPath(); c.moveTo(-8,H); for(const p of pts) c.lineTo(p[0],p[1]); c.lineTo(W+8,H); c.closePath(); };
    path(); const top=Math.min(...pts.map(p=>p[1])); g=c.createLinearGradient(0,top,0,top+H*.5); g.addColorStop(0,rgb(mix(col,lit,b===2?.55:.8))); g.addColorStop(.12,rgb(mix(col,lit,b===2?.3:.45))); g.addColorStop(.5,rgb(mix(col,lit,.12))); g.addColorStop(1,rgb(mix(col,L.hor,.3))); c.fillStyle=g; c.fill();
    if(sunIn&&!night){ c.save(); path(); c.clip(); const gg=c.createRadialGradient(sunX,sunY,0,sunX,sunY,W*.5); gg.addColorStop(0,rgb(L.band||[255,246,224],.5)); gg.addColorStop(1,rgb(lit,0)); c.fillStyle=gg; c.fillRect(0,0,W,H); c.restore(); }
    c.lineWidth=1.2; c.strokeStyle=rgb(mix(lit,[255,255,255],.3),b===0?.55:.4); c.beginPath(); pts.forEach((p,i)=>i?c.lineTo(p[0],p[1]):c.moveTo(p[0],p[1])); c.stroke(); }
  g=c.createLinearGradient(0,hy-20,0,H); g.addColorStop(0,rgb(L.hor,0)); g.addColorStop(.5,rgb(mix(L.hor,shade,.25),.5)); g.addColorStop(1,rgb(mix(L.hor,shade,.4),.75)); c.fillStyle=g; c.fillRect(0,hy-20,W,H);
  // world layer (mirrored for right-to-left reading)
  c.save(); if(rtl){ c.translate(W,0); c.scale(-1,1); } if(w.shake) c.translate((Math.random()-.5)*w.shake,(Math.random()-.5)*w.shake);
  const x0=camX-4, x1=camX+W/sc+4, snowTop=mix(lit,[255,255,255],night?.0:.35), snowDeep=mix(shade,lit,night?.12:.5);
  // the lift beside the run (symbolic pylons and cabins)
  if(!o.noLift){ const lo=1.5, cab=mix(mix(shade,[20,30,50],.55),L.hor,.45); c.strokeStyle=rgb(cab,.5); c.lineWidth=1; c.beginPath(); for(let x=x0-20;x<=x1+20;x+=10){ const X=sx(x*.985+ (x-P.x)*-.0), Y=sy(w.ground(x)+lo+7); x===x0-20?c.moveTo(X,Y):c.lineTo(X,Y);} c.stroke();
    for(let m=Math.floor(x0/110)*110;m<x1+20;m+=110){ if(m<20||m>w.RL-10) continue; const X=sx(m), Yb=sy(w.ground(m)+lo-6), Yt=sy(w.ground(m)+lo+7.6); c.fillStyle=rgb(cab,.7); c.fillRect(X-1.6,Yt,3.2,Yb-Yt); c.fillRect(X-7,Yt-1,14,2.6); }
    for(let i=Math.floor((x0-40)/46);i<(x1+40)/46;i++){ const x=((i*46+((w.clock||0)*3.2*(i%2?1:-1)))), X=sx(x), Y=sy(w.ground(x)+lo+7); if(x<10||x>w.RL) continue; c.strokeStyle=rgb(cab,.8); c.lineWidth=1.2; c.beginPath(); c.moveTo(X,Y); c.lineTo(X,Y+sc*.9); c.stroke(); c.fillStyle=rgb(mix(cab,lit,.12)); rr(c,X-sc*.75,Y+sc*.9,sc*1.5,sc*1.5,sc*.35); c.fill(); c.fillStyle=night||dusk?'rgba(255,214,140,.9)':rgb(mix(L.hor,[255,255,255],.3),.75); rr(c,X-sc*.5,Y+sc*1.12,sc,sc*.6,sc*.15); c.fill(); } }
  // the snow: the run's real profile
  const xs=[]; for(let x=x0;x<=x1;x+=.5) xs.push(x);
  c.beginPath(); c.moveTo(sx(x0),H+20); for(const x of xs) c.lineTo(sx(x),sy(w.ground(x))); c.lineTo(sx(x1),H+20); c.closePath();
  const yMid=sy(w.ground(P.x)); g=c.createLinearGradient(0,yMid-H*.2,0,yMid+H*.55); g.addColorStop(0,rgb(snowTop)); g.addColorStop(.28,rgb(mix(snowTop,snowDeep,.5))); g.addColorStop(.7,rgb(snowDeep)); g.addColorStop(1,rgb(mix(snowDeep,shade,.45))); c.fillStyle=g; c.fill();
  const surf=(off,lw,col)=>{ c.strokeStyle=col; c.lineWidth=lw; c.lineJoin='round'; c.beginPath(); xs.forEach((x,i)=>{ const X=sx(x),Y=sy(w.ground(x))+off; i?c.lineTo(X,Y):c.moveTo(X,Y); }); c.stroke(); };
  surf(26,56,rgb(snowTop,night?.06:.13)); surf(11,24,rgb(snowTop,night?.1:.2)); surf(4,9,rgb(snowTop,.4)); surf(1,2.4,rgb(mix(snowTop,[255,255,255],.6),.95));
  for(let k=1;k<5;k++) surf(8+k*k*7,1,rgb(shade,.16-k*.025));
  // lamps of the lit run at night: pools of warm light
  if(LV.lamps){ for(let m=Math.floor(x0/55)*55;m<x1+30;m+=55){ if(m<10) continue; const X=sx(m), Y=sy(w.ground(m)); c.save(); c.globalCompositeOperation='lighter'; const gg=c.createRadialGradient(X,Y-sc*7.5,0,X,Y,sc*17); gg.addColorStop(0,'rgba(255,214,150,.50)'); gg.addColorStop(.35,'rgba(255,196,120,.22)'); gg.addColorStop(1,'rgba(255,190,110,0)'); c.fillStyle=gg; c.beginPath(); c.moveTo(X,Y-sc*7.6); c.lineTo(X-sc*17,Y+sc*5); c.lineTo(X+sc*17,Y+sc*5); c.closePath(); c.fill(); c.restore();
      c.fillStyle='#1B2740'; c.fillRect(X-1.5,Y-sc*7.8,3,sc*7.8); c.fillStyle='#FFE9B8'; rr(c,X-sc*.7,Y-sc*8,sc*1.4,sc*.35,sc*.15); c.fill(); } }
  // surfaces: powder pillows, ice
  for(const z of w.zones){ if(z.x1<x0||z.x0>x1) continue;
    if(z.kind==='ice'){ c.strokeStyle=rgb(mix([120,214,246],lit,.25),.85); c.lineWidth=Math.max(3,sc*.3); c.lineCap='round'; c.beginPath(); for(let x=z.x0;x<=z.x1;x+=1){ const X=sx(x),Y=sy(w.ground(x))+c.lineWidth*.5; x===z.x0?c.moveTo(X,Y):c.lineTo(X,Y);} c.stroke(); c.strokeStyle='rgba(255,255,255,.9)'; c.lineWidth=1.4; for(let x=z.x0+2;x<z.x1;x+=4.5){ const X=sx(x),Y=sy(w.ground(x))+sc*.16; c.beginPath(); c.moveTo(X,Y); c.lineTo(X+sc*1.1,Y-sc*.02); c.stroke(); } }
    if(z.kind==='powder'){ for(let x=z.x0;x<=z.x1;x+=1.5){ const r=sc*(.6+.3*hash(Math.round(x*3))), X=sx(x), Y=sy(w.ground(x)); c.fillStyle=rgb(mix(snowTop,[255,255,255],.5)); c.beginPath(); c.arc(X,Y,r,0,7); c.fill(); c.strokeStyle=rgb(shade,.22); c.lineWidth=1; c.beginPath(); c.arc(X,Y,r,Math.PI*1.1,Math.PI*1.9); c.stroke(); } } }
  // ski tracks
  c.strokeStyle=rgb(mix(shade,[40,60,110],.2),.5); c.lineWidth=Math.max(1,sc*.07);
  for(const tr of w.tracks){ const a=Math.max(tr[0],x0), b=Math.min(tr[1],x1); if(b<=a) continue; for(const off of [.14,.36]){ c.beginPath(); for(let x=a;x<=b;x+=.8){ const X=sx(x),Y=sy(w.ground(x))+off*sc; x===a?c.moveTo(X,Y):c.lineTo(X,Y);} c.stroke(); } }
  // piste poles in the run's colour
  for(let m=Math.ceil(x0/25)*25;m<x1;m+=25){ const X=sx(m),Y=sy(w.ground(m)); c.fillStyle=RUNCOL[w.R.color]; rr(c,X-1.6,Y-sc*1.7,3.2,sc*1.7,1.5); c.fill(); c.fillStyle=night||stormK>.3?'#FFB347':'#fff'; rr(c,X-1.6,Y-sc*1.7,3.2,sc*.4,1.5); c.fill(); }
  // jumps: the take-off line, drawn like dye on a park lip; it fills while the finger is down
  for(const k of w.kickers){ if(k.x<x0-6||k.x>x1+6) continue; const near=!P.air&&P.crash<=0&&k.x-P.x>-1&&k.x-P.x<16, ch=near&&P.loading?Math.min(1,P.loadT/.32):0, dye=night||dusk?[110,226,255]:[30,110,255];
    c.lineCap='round'; c.lineWidth=Math.max(4,sc*.34); c.strokeStyle=rgb(dye,.9); c.beginPath(); for(let x=k.x-3.4;x<=k.x+.01;x+=.4){ const X=sx(x),Y=sy(w.ground(x))+1; x===k.x-3.4?c.moveTo(X,Y):c.lineTo(X,Y);} c.stroke();
    if(ch>0||k.flash){ c.strokeStyle=k.flash?`rgba(255,255,255,${k.flash})`:'rgba(255,255,255,.95)'; c.lineWidth=Math.max(2,sc*.16); c.beginPath(); const xe=k.flash?k.x:k.x-3.4+3.4*ch; for(let x=k.x-3.4;x<=xe;x+=.3){ const X=sx(x),Y=sy(w.ground(x))+1; x===k.x-3.4?c.moveTo(X,Y):c.lineTo(X,Y);} c.stroke(); }
    const X=sx(k.x),Y=sy(w.ground(k.x)); c.strokeStyle=rgb(mix(shade,[20,30,50],.6)); c.lineWidth=1.6; c.beginPath(); c.moveTo(X,Y); c.lineTo(X,Y-sc*2.3); c.stroke(); c.fillStyle=rgb(dye); const fw=Math.sin((w.clock||0)*7+k.x)*sc*.08; c.beginPath(); c.moveTo(X,Y-sc*2.3); c.quadraticCurveTo(X-sc*.5,Y-sc*2.2+fw,X-sc*1,Y-sc*2.0+fw); c.lineTo(X,Y-sc*1.65); c.fill(); }
  // start gate and the lift station at the bottom
  { const X=sx(4),Y=sy(w.ground(4)); if(X>-80){ c.fillStyle=RUNCOL[w.R.color]; rr(c,X-sc*.25,Y-sc*3.6,sc*.5,sc*3.6,2); c.fill(); rr(c,X-sc*.25,Y-sc*3.6,sc*3.4,sc*.9,3); c.fill(); label(c,w.R.key,X+sc*1.45,Y-sc*3.15,sc*.56,'#fff',rtl); } }
  { const lx=w.RL-2, X=sx(lx), Y=sy(w.ground(lx)); if(X<W+200){ const dk=rgb(mix(shade,[18,28,48],.7)); c.fillStyle=dk; rr(c,X,Y-sc*6,sc*9,sc*6,sc*.5); c.fill(); c.fillStyle=rgb(mix(shade,[18,28,48],.5)); rr(c,X-sc*1.2,Y-sc*7.2,sc*11,sc*1.5,sc*.5); c.fill(); c.fillStyle=night||dusk?'#FFD98A':rgb(mix(L.hor,[255,255,255],.4)); for(let i=0;i<3;i++){ rr(c,X+sc*(1+i*2.6),Y-sc*4.6,sc*1.9,sc*1.7,sc*.25); c.fill(); }
      label(c,(w.R.lift||w.R.key),X+sc*4.3,Y-sc*6.45,sc*.62,'#fff',rtl); c.strokeStyle=dk; c.lineWidth=1.5; c.beginPath(); c.moveTo(X+sc*4,Y-sc*7.2); c.lineTo(X+sc*4+W,Y-sc*7.2-W*.32); c.stroke(); } }
  const toW=fn=>{ c.save(); c.translate(sx(camX),sy(camY)); c.scale(sc,-sc); c.translate(-camX,-camY); fn(); c.restore(); };
  const tint=night?.38:dusk?.16:0, shd=rgb(mix(shade,[20,30,70],.4),night?.5:.3), low=L.alt<8&&!dusk&&!night;
  const shadow=(x,hg)=>{ const s=Math.max(.25,1-hg/9); c.save(); c.translate(x,w.ground(x)+.03); c.rotate(w.slope(x)); c.fillStyle=shd; c.beginPath(); c.ellipse(low?-1.6*s:0,0,(low?3.2:1.25)*s,.2,0,0,7); c.fill(); c.restore(); };
  toW(()=>{
    for(const k of w.coins){ if(k.got||k.x<x0-2||k.x>x1+2) continue; khach(c,k.x,w.ground(k.x)+k.dy+Math.sin((w.clock||0)*4+k.x)*.12,night||dusk); }
    if(w.dog){ const d=w.dog; let dx=d.x, dy=w.ground(d.x); if(d.awake){ dx=Math.min(P.x-SPACING*(w.crew.length+1.2)+Math.sin(d.t*1.3)*1.2, d.x+d.t*26); dx=Math.max(dx,d.x); dy=w.ground(dx)+Math.abs(Math.sin(d.t*12))*.35; } if(dx>x0-4&&dx<x1+4){ shadow(dx,0); dog(c,dx,dy,w.slope(dx),d.awake?d.t:null,tint); } }
    for(const s of w.spots){ if(s.got||s.x<x0-5||s.x>x1+5) continue; const a=w.slope(s.x); shadow(s.x,0); skier(c,s.x,w.ground(s.x),a,a*.3,s.fi,{wave:(w.clock||0)+s.fi,tint,back:1}); }
    if(w.ghost){ const r=w.ghost.r; let i=0; while(i<r.length-1&&r[i+1][0]<w.t) i++; const gp=r[i]; if(gp&&gp[1]>x0-5&&gp[1]<x1+5) skier(c,gp[1],gp[2],gp[3],gp[3]*.5,w.ghost.who,{ghost:1}); }
    if(w.strag){ const x=w.strag.x; if(x>x0-3){ shadow(x,0); skier(c,x,w.ground(x),w.slope(x),w.slope(x)*.4,w.strag.fi,{crouch:.9,tint,puff:(w.clock||0)}); } }
    w.crew.forEach((cm,k)=>{ const tx=P.x-SPACING*(k+1), p=histAt(w,tx); let x=p.x, y=p.air?p.y:w.ground(p.x), ang=p.air?p.ang:w.slope(p.x); const sp=w.spots.find(s=>s.fi===cm.fi);
      if(sp&&sp.joinT>0){ const f=sp.joinT/.7; x=x*(1-f)+sp.x*f; y=w.ground(x); ang=w.slope(x); p.air=false; } if(w.state==='end'||w.state==='fin'&&w.finT>1.2){ x=P.x-1.6*(k+1); y=w.ground(x); ang=w.slope(x); }
      shadow(x,y-w.ground(x)); skier(c,x,y,ang,p.air?ang:ang*.4,cm.fi,{crouch:(w.state==='end'?0:p.c*.85),tint,cheer:w.state==='end'?(w.clock||0)+k:null}); });
    const a=w.slope(P.x), on=!P.air&&P.crash<=0; shadow(P.x,hNow);
    skier(c,P.x,P.y,on?a:P.ang,on?a*.4:P.ang,w.me,{crouch:P.crouch,scarf:(w.clock||0),squash:P.squash,tint,you:1,cheer:w.state==='end'?(w.clock||0):null,speed:P.s});
    for(const p of w.parts){ c.globalAlpha=clamp(p.life*1.6,0,1)*(p.gold?1:.9); c.fillStyle=p.gold?'#F6C245':rgb(mix(snowTop,[255,255,255],.6)); c.beginPath(); c.arc(p.x,p.y,p.r,0,7); c.fill(); } c.globalAlpha=1;
  });
  // wind on the ridge: spindrift streaming up the run
  const zN=w.zones.find(z=>z.kind==='wind'&&P.x>z.x0-30&&P.x<z.x1+10); if(zN||stormK>.2){ c.strokeStyle=rgb(mix(snowTop,[255,255,255],.5),.6); c.lineWidth=1.6; for(let i=0;i<26;i++){ const y=(i*47)%H, x=W-(((i*211+(w.clock||0)*900)%(W+260))-130), len=50+hash(i)*70; c.beginPath(); c.moveTo(x,y); c.quadraticCurveTo(x-len*.5,y-6,x-len,y+2+hash(i*3)*8); c.stroke(); } }
  // a fog bank on the ridge: only the poles and the coats read through it
  const fz=w.zones.find(z=>z.kind==='fog'); if(fz){ const k=clamp(1-Math.abs((P.x-(fz.x0+fz.x1)/2))/((fz.x1-fz.x0)/2+40),0,1); if(k>0){ c.fillStyle=rgb(mix(L.hor,[255,255,255],.3),k*.72); c.fillRect(-10,-10,W+20,H+20); } }
  // the storm front: a wall of cloud rolling down behind
  if(w.storm){ const X=sx(w.storm.x), dark=mix(shade,[30,40,80],.55), pale=mix(L.hor,[230,236,250],.5);
    if(X>-260){ c.globalAlpha=1-stormK*.8; g=c.createLinearGradient(X-300,0,X+70,0); g.addColorStop(0,rgb(mix(dark,pale,.2),1)); g.addColorStop(.7,rgb(mix(dark,pale,.45),.96)); g.addColorStop(1,rgb(pale,0)); c.fillStyle=g; c.beginPath(); c.moveTo(-20,H+20); for(let yy=H+20;yy>-20;yy-=14){ c.lineTo(X+Math.sin(yy*.045+(w.clock||0)*3)*18+Math.sin(yy*.012+(w.clock||0)*1.2)*34+(H-yy)*.08,yy); } c.lineTo(-20,-20); c.closePath(); c.fill();
      for(let i=0;i<9;i++){ const yy=hash(i*5.3)*H, r=40+hash(i*2.1)*60, xx=X-30+Math.sin(yy*.012+(w.clock||0)*1.2)*34+(H-yy)*.08; const gg=c.createRadialGradient(xx,yy,0,xx,yy,r); gg.addColorStop(0,rgb(mix(pale,[255,255,255],.5),.5)); gg.addColorStop(1,rgb(pale,0)); c.fillStyle=gg; c.fillRect(xx-r,yy-r,r*2,r*2); } c.globalAlpha=1; }
    if(stormK>0){ c.fillStyle=rgb(mix(pale,dark,.3),stormK*.6); c.fillRect(-10,-10,W+20,H+20); } }
  // foreground drifts: soft mounds close to the lens
  for(let b=0;b<2;b++){ const par=b?1.9:1.45, baseY=H*(b?1.0:.965), amp=H*(b?.05:.035), off=P.x*sc*par; c.beginPath(); c.moveTo(-10,H+10); for(let X=-10;X<=W+10;X+=10){ const u=(X+off)/W; c.lineTo(X,baseY-amp*(Math.sin(u*2.1+b*2)+.6*Math.sin(u*4.7+1+b))-amp); } c.lineTo(W+10,H+10); c.closePath(); const gg=c.createLinearGradient(0,baseY-amp*2.6,0,H); gg.addColorStop(0,rgb(mix(snowTop,[255,255,255],b?.5:.3))); gg.addColorStop(1,rgb(mix(snowTop,snowDeep,b?.35:.6))); c.fillStyle=gg; c.fill(); }
  c.restore();
  // floating points: one for every skier who repeats the move
  for(const p of w.pops){ const X=rtl?W-sx(p.x):sx(p.x), Y=sy(p.y)-p.t*46, al=clamp(1.2-p.t*1.1,0,1); c.globalAlpha=al; c.font=`800 ${Math.round(15+Math.min(p.pts,300)/40)}px Heebo, system-ui, sans-serif`; c.textAlign='center'; c.lineWidth=3.5; c.strokeStyle='rgba(14,34,51,.55)'; c.strokeText('+'+p.pts,X,Y); c.fillStyle=p.fi===w.me?'#fff':rgb(mix(hex(COATS[p.fi]),[255,255,255],.45)); c.fillText('+'+p.pts,X,Y); c.globalAlpha=1; }
  // sparkle in the air, and a soft vignette
  if(!o.noFlakes){ for(let i=0;i<16;i++){ const sp=20+hash(i)*50, x=((hash(i*3.3)*W-(w.clock||0)*sp*(rtl?-1:1)-P.x*sc*.5*(rtl?-1:1))%W+W)%W, y=((hash(i*5.1)*H+(w.clock||0)*(14+hash(i*2)*20))%H); c.fillStyle=rgb(mix(lit,[255,255,255],.7),.2+.35*hash(i*7)); const r=hash(i*1.7)<.2?1.8:1; c.beginPath(); c.arc(x,y,r,0,7); c.fill(); } }
  g=c.createRadialGradient(W/2,H*.5,H*.35,W/2,H*.5,H*.8); g.addColorStop(0,'rgba(8,14,30,0)'); g.addColorStop(1,`rgba(8,14,30,${night?.42:.16})`); c.fillStyle=g; c.fillRect(0,0,W,H);
  w.view={sx:x=>rtl?W-sx(x):sx(x),sy,sc};
}
function rr(c,x,y,w,h,r){ c.beginPath(); if(c.roundRect) c.roundRect(x,y,w,h,Math.max(0,r)); else c.rect(x,y,w,h); }
function label(c,t,X,Y,size,col,rtl){ c.save(); c.translate(X,Y); if(rtl) c.scale(-1,1); c.font=`700 ${Math.max(9,Math.round(size))}px Heebo, system-ui, sans-serif`; c.textAlign='center'; c.textBaseline='middle'; c.fillStyle=col; c.fillText(t,0,0); c.restore(); }
function khach(c,x,y,glow){ c.save(); c.translate(x,y); if(glow){ c.fillStyle='rgba(255,196,90,.22)'; c.beginPath(); c.arc(0,0,.95,0,7); c.fill(); }
  c.fillStyle='#B8702A'; c.beginPath(); c.moveTo(-.78,0); c.quadraticCurveTo(-.45,.42,0,.36); c.quadraticCurveTo(.45,.42,.78,0); c.quadraticCurveTo(.45,-.42,0,-.36); c.quadraticCurveTo(-.45,-.42,-.78,0); c.fill();
  c.fillStyle='#F8E4A6'; c.beginPath(); c.ellipse(0,0,.46,.22,0,0,7); c.fill(); c.fillStyle='#F2A51E'; c.beginPath(); c.arc(.02,.02,.13,0,7); c.fill(); c.fillStyle='rgba(255,255,255,.7)'; c.beginPath(); c.arc(-.03,.07,.04,0,7); c.fill(); c.restore(); }
function dog(c,x,y,a,t,tint){ c.save(); c.translate(x,y); c.rotate(a); const fur='#D9B98A', dk='#A9834F'; if(t==null){ c.fillStyle=fur; c.beginPath(); c.ellipse(0,.32,.95,.34,0,0,7); c.fill(); c.beginPath(); c.ellipse(.8,.3,.34,.26,0,0,7); c.fill(); c.fillStyle=dk; c.beginPath(); c.ellipse(.72,.5,.13,.2,-.5,0,7); c.fill(); c.fillStyle='#fff'; c.beginPath(); c.ellipse(-.1,.6,.6,.1,0,0,7); c.fill(); }
  else { const ph=t*14; c.strokeStyle=fur; c.lineWidth=.17; c.lineCap='round'; c.beginPath(); c.moveTo(-.5,.5); c.lineTo(-.5+Math.sin(ph)*.3,0); c.moveTo(.45,.5); c.lineTo(.45-Math.sin(ph)*.3,0); c.moveTo(-.8,.75); c.quadraticCurveTo(-1.2,1.1,-1.05,1.3+Math.sin(ph)*.1); c.stroke(); c.fillStyle=fur; c.beginPath(); c.ellipse(0,.7,.85,.36,0,0,7); c.fill(); c.beginPath(); c.ellipse(.85,1,.34,.28,0,0,7); c.fill(); c.fillStyle=dk; c.beginPath(); c.ellipse(.74,1.2,.12,.2,-.5,0,7); c.fill(); c.fillStyle='#22304A'; c.beginPath(); c.arc(1.02,1.04,.05,0,7); c.fill(); c.beginPath(); c.arc(1.18,.92,.06,0,7); c.fill(); }
  if(tint){ } c.restore(); }
/* a skier: puffy coat in the friend's colour, goggles and a neck warmer (no faces, no names), and a hat that is theirs alone */
function skier(c,x,y,skiAng,bodyAng,fi,o){ o=o||{}; const cr=o.crouch||0, sq=o.squash||0, k=1.7, col=hex(COATS[fi]), tint=o.tint||0, ink=[24,36,60];
  const T=(v,t)=>rgb(mix(v,[20,32,74],t==null?tint:t), o.ghost?.0:1), coat=T(col), coatD=T(mix(col,[20,30,70],.28)), coatL=T(mix(col,[255,255,255],.28)), pants=T([40,54,84]), dark=T(ink);
  c.save(); c.translate(x,y); if(o.ghost){ c.globalAlpha=.55; }
  if(sq){ c.rotate(skiAng); c.scale(1-sq*.16,1+sq*.28); c.rotate(-skiAng); }
  c.save(); c.rotate(skiAng); c.scale(k,k); c.strokeStyle=o.ghost?'rgba(255,255,255,.9)':dark; c.lineCap='round'; c.lineWidth=.11; c.beginPath(); c.moveTo(-1.0,.05); c.lineTo(1.0,.05); c.quadraticCurveTo(1.22,.05,1.3,.24); c.stroke(); c.restore();
  c.rotate(bodyAng); c.scale(k,k);
  if(o.ghost){ c.strokeStyle='rgba(255,255,255,.9)'; c.lineWidth=.07; c.setLineDash([.16,.14]); const hipY=.78*(1-.3*cr); c.beginPath(); c.moveTo(0,.12); c.lineTo(.2+.25*cr,.46); c.lineTo(-.04,hipY); c.stroke(); c.fillStyle='rgba(255,255,255,.3)'; c.beginPath(); c.ellipse(.04,hipY+.42,.34,.44,-.25*cr,0,7); c.fill(); c.stroke(); c.beginPath(); c.arc(.14,hipY+1.06,.27,0,7); c.fill(); c.stroke(); c.setLineDash([]); c.restore(); return; }
  const h=1-.3*cr, kneeX=.2+.26*cr, hipY=.78*h;
  c.strokeStyle=pants; c.lineWidth=.27; c.lineJoin='round'; c.lineCap='round'; c.beginPath(); c.moveTo(.02,.2); c.lineTo(kneeX,.48*h); c.lineTo(-.04,hipY); c.stroke();
  c.fillStyle=dark; rr(c,-.17,.05,.42,.2,.07); c.fill();
  c.save(); c.translate(-.04,hipY); c.rotate(-.42*cr-(o.back?.0:.06));
  if(o.scarf!=null){ const sc2=T([255,255,255],tint*.6); c.strokeStyle=sc2; c.lineWidth=.13; c.lineCap='round'; c.beginPath(); c.moveTo(0,.8); const sp=clamp((o.speed||8)/22,.25,1); for(let s=1;s<=6;s++) c.lineTo(-s*.27*sp-.05, .8+Math.sin(o.scarf*13+s*1.2)*.06*s+(1-sp)*-.09*s); c.stroke(); }
  // back arm and pole
  if(o.wave==null&&o.cheer==null){ c.strokeStyle='rgba(60,72,96,.9)'; c.lineWidth=.045; c.beginPath(); c.moveTo(.5,.26-.1*cr); c.lineTo(-.35-.3*cr,-hipY+.1); c.stroke(); }
  // coat: a puffy body with a shaded belly and a lit shoulder
  c.fillStyle=coat; c.beginPath(); c.moveTo(-.3,-.04); c.bezierCurveTo(-.46,.34,-.34,.82,.04,.9); c.bezierCurveTo(.4,.86,.5,.38,.34,-.04); c.closePath(); c.fill();
  c.fillStyle=coatD; c.beginPath(); c.moveTo(-.3,-.04); c.bezierCurveTo(-.36,.16,-.2,.24,.02,.22); c.bezierCurveTo(.22,.2,.36,.1,.34,-.04); c.closePath(); c.fill();
  c.strokeStyle=coatD; c.lineWidth=.035; c.beginPath(); c.moveTo(-.36,.5); c.quadraticCurveTo(0,.42,.42,.5); c.stroke();
  c.fillStyle=coatL; c.beginPath(); c.ellipse(-.1,.7,.16,.09,-.5,0,7); c.fill();
  // arm and mitten
  c.strokeStyle=coat; c.lineWidth=.2; c.lineCap='round';
  if(o.wave!=null){ const wv=Math.sin(o.wave*9)*.45; c.beginPath(); c.moveTo(.1,.66); c.lineTo(.36,1.0+wv*.15); c.lineTo(.46+wv*.2,1.34); c.stroke(); c.fillStyle=dark; c.beginPath(); c.arc(.46+wv*.2,1.36,.11,0,7); c.fill(); }
  else if(o.cheer!=null){ const wv=Math.sin(o.cheer*11)*.2; for(const s of [-1,1]){ c.beginPath(); c.moveTo(.06*s,.68); c.lineTo(.36*s,1.02+wv*s); c.lineTo(.44*s,1.36+wv); c.stroke(); c.fillStyle=dark; c.beginPath(); c.arc(.44*s,1.38+wv,.11,0,7); c.fill(); } }
  else { c.beginPath(); c.moveTo(.1,.64); c.lineTo(.5,.28-.1*cr); c.stroke(); c.fillStyle=dark; c.beginPath(); c.arc(.52,.26-.1*cr,.11,0,7); c.fill(); }
  // head: neck warmer, goggles, hat
  const hx=.13, hy=1.12; c.fillStyle=coatL; c.beginPath(); c.ellipse(hx-.02,hy-.2,.2,.12,0,0,7); c.fill();
  c.fillStyle=T([238,226,214]); c.beginPath(); c.arc(hx,hy,.26,0,7); c.fill();
  c.fillStyle=dark; rr(c,hx-.02,hy-.07,.31,.17,.07); c.fill(); c.fillStyle=T(mix(col,[255,220,160],.55),tint*.4); rr(c,hx+.03,hy-.035,.23,.1,.045); c.fill(); c.fillStyle='rgba(255,255,255,.75)'; rr(c,hx+.17,hy+.02,.07,.03,.015); c.fill();
  hat(c,fi,hx,hy,T,o.scarf!=null?o.scarf:(o.wave||o.cheer||0),col);
  c.restore();
  if(o.puff!=null){ c.fillStyle='rgba(255,255,255,.8)'; for(let i=0;i<3;i++){ const ph=(o.puff*2+i*.33)%1; c.beginPath(); c.arc(-.5-ph*.7,hipY+1.1+ph*.3,.07+ph*.08,0,7); c.fill(); } }
  c.restore(); }
function hat(c,fi,hx,hy,T,t,col){ const top=hy+.05; c.lineCap='round';
  if(fi===0){ c.fillStyle=T(col); c.beginPath(); c.arc(hx,top,.275,Math.PI*.02,Math.PI*.98); c.closePath(); c.fill(); c.fillStyle=T([255,255,255]); rr(c,hx-.29,top-.03,.58,.1,.05); c.fill(); c.beginPath(); c.arc(hx-.02,top+.33,.11,0,7); c.fill(); }
  else if(fi===1){ c.fillStyle=T([244,247,251]); c.beginPath(); c.arc(hx,top-.02,.3,Math.PI*-.08,Math.PI*1.08); c.closePath(); c.fill(); c.fillStyle=T(col); rr(c,hx-.3,top+.02,.6,.06,.03); c.fill(); c.fillStyle=T([24,36,60]); c.beginPath(); c.ellipse(hx-.2,top-.1,.07,.13,0,0,7); c.fill(); }
  else if(fi===2){ const fur=T([120,84,52]), furL=T([164,122,80]); c.fillStyle=fur; c.beginPath(); c.arc(hx,top,.29,0,Math.PI); c.closePath(); c.fill(); c.fillStyle=furL; rr(c,hx-.31,top-.04,.62,.14,.07); c.fill(); const fl=Math.sin(t*11)*.06; c.fillStyle=fur; c.beginPath(); c.ellipse(hx-.27-fl,top-.2,.1,.2,.3+fl*2,0,7); c.fill(); c.fillStyle=T(col); c.beginPath(); c.arc(hx+.02,top+.3,.05,0,7); c.fill(); }
  else if(fi===3){ const felt=T([150,152,160]), feltD=T([98,100,112]); c.fillStyle=felt; c.beginPath(); c.moveTo(hx-.27,top); c.quadraticCurveTo(hx-.24,top+.26,hx,top+.27); c.quadraticCurveTo(hx+.24,top+.26,hx+.27,top); c.closePath(); c.fill(); c.strokeStyle=feltD; c.lineWidth=.035; c.beginPath(); c.moveTo(hx-.27,top+.02); c.lineTo(hx+.27,top+.02); c.moveTo(hx,top+.02); c.lineTo(hx,top+.27); c.moveTo(hx-.15,top+.22); c.lineTo(hx+.15,top+.22); c.stroke(); c.fillStyle=feltD; c.beginPath(); c.arc(hx,top+.29,.035,0,7); c.fill(); }
  else if(fi===4){ c.fillStyle=T(col); c.beginPath(); c.arc(hx,top,.275,0,Math.PI); c.closePath(); c.fill(); c.strokeStyle=T(col); c.lineWidth=.16; c.beginPath(); c.moveTo(hx-.05,top+.2); c.quadraticCurveTo(hx-.4,top+.42,hx-.72,top+.2+Math.sin(t*12)*.1); c.stroke(); c.strokeStyle=T([255,255,255]); c.lineWidth=.05; for(const q of [.3,.55]){ c.beginPath(); c.moveTo(hx-.05-q*.6,top+.2+q*.22); c.lineTo(hx-.12-q*.6,top+.36+q*.1); c.stroke(); } c.fillStyle=T([255,255,255]); c.beginPath(); c.arc(hx-.76,top+.2+Math.sin(t*12)*.1,.1,0,7); c.fill(); rr(c,hx-.29,top-.03,.58,.09,.045); c.fill(); }
  else { c.fillStyle=T(col); c.beginPath(); c.arc(hx,top,.275,0,Math.PI); c.closePath(); c.fill(); c.fillStyle=T([255,244,220]); c.beginPath(); c.arc(hx-.2,top+.27,.1,0,7); c.fill(); c.beginPath(); c.arc(hx+.2,top+.27,.1,0,7); c.fill(); c.fillStyle=T([36,48,76]); rr(c,hx-.29,top-.03,.58,.09,.045); c.fill(); }
}
/* a bot that plays the run the way a good player would; used for the stills and the attract loop */
function bot(w,dt,skill){ const P=w.P; if(w.state==='ready'){ press(w); release(w); return; } if(w.state!=='run') return; const k=w.kickers.find(k=>k.x>P.x-0.5), dk=k?k.x-P.x:1e9, z=w.zones.find(z=>z.kind==='wind'&&P.x>z.x0&&P.x<z.x1);
  if(!P.air&&P.crash<=0){ const lead=P.s*.30; if(!w.hold&&((dk<lead+2.6&&dk>2.2)||(z&&dk>40))) press(w); else if(w.hold&&dk<=(skill===0?6:1.9)&&dk>-1) release(w); if(w.dog&&!w.dog.awake&&w.dog.x-P.x<P.s*.45&&w.dog.x>P.x&&!w.hold){ press(w); w._hop=1; } else if(w._hop&&w.hold&&w.dog.x-P.x<P.s*.22){ release(w); w._hop=0; } }
  else if(P.air){ const vy=P.vy, hg=P.y-w.ground(P.x+P.vx*.5), tLeft=(vy+Math.sqrt(Math.max(0,vy*vy+2*G*Math.max(0,hg))))/G; const need=(2*Math.PI-(P.airRot%(2*Math.PI)))/7.6;
    if(!w.hold&&P.airRot<.1&&tLeft>(2*Math.PI/7.6)+.22&&skill!==0) press(w); else if(w.hold&&P.flipArm&&need<.14) release(w); else if(w.hold&&P.flipArm&&tLeft<need-.05&&P.airRot%(2*Math.PI)>5.2) release(w); } }
window.GEngine={build,step,draw,press,release,bot,LEVELS,COATS,RUNCOL,skier,khach,dog,finish,mission,crash};
})();
