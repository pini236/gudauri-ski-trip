/* The explaining game: a design prototype of the real interaction (not the build). One phone, Hebrew, offline.
   PACKS, NIGHT, SCENE, TOPC and BOTC are inlined above by tools/build_proto.py. */
const $=(q,e=document)=>e.querySelector(q),$$=(q,e=document)=>[...e.querySelectorAll(q)];
const Q=new URLSearchParams(location.search),SHOT=Q.get('shot'),FAST=+Q.get('fast')||0;
let rnd=Math.random;
if(Q.get('seed')||SHOT){let a=+(Q.get('seed')||7);rnd=()=>{a|=0;a=a+0x6D2B79F5|0;let t=Math.imul(a^a>>>15,1|a);t=t+Math.imul(t^t>>>7,61|t)^t;return((t^t>>>14)>>>0)/4294967296}}
const clamp=(v,a,b)=>Math.max(a,Math.min(b,v)),lerp=(a,b,t)=>a+(b-a)*t;
const TEAMS={red:{name:'אדומים',the:'האדומים',c:'#D8362C',ink:'#fff',shape:'tri'},blue:{name:'כחולים',the:'הכחולים',c:'#1B6FDB',ink:'#fff',shape:'sq'},green:{name:'ירוקים',the:'הירוקים',c:'#178A4A',ink:'#fff',shape:'circ'},black:{name:'שחורים',the:'השחורים',c:'#14171B',ink:'#fff',shape:'dia'},all:{name:'מילה לכולם',the:'כולם',c:'#FFD27A',ink:'#3A2500',shape:'all'}};
const ORDER=['red','blue','green','black'];
const SH={circ:'<circle cx="12" cy="12" r="9.5"/>',sq:'<rect x="3" y="3" width="18" height="18" rx="2.5"/>',tri:'<path d="M12 3l10 18H2z"/>',dia:'<path d="M12 1.8L22.2 12 12 22.2 1.8 12z"/>',all:'<circle cx="7" cy="7.5" r="4"/><rect x="13" y="3.5" width="8" height="8" rx="1"/><path d="M7 13.5l4.5 8h-9zM17 13.2l4.3 4.3-4.3 4.3-4.3-4.3z"/>'};
function shape(id,o){const t=TEAMS[id];return `<svg viewBox="0 0 24 24" width="100%" height="100%" aria-hidden="true" fill="${o&&o.fill||t.c}" stroke="${o&&o.stroke||'rgba(255,255,255,.9)'}" stroke-width="${o&&o.sw!=null?o.sw:1.6}" stroke-linejoin="round">${SH[t.shape]}</svg>`}
const ic=n=>`<svg aria-hidden="true"><use href="#i-${n}"/></svg>`;
const store={get(k,d){if(SHOT)return d;try{const v=localStorage.getItem('gx.'+k);return v?JSON.parse(v):d}catch(e){return d}},set(k,v){if(SHOT)return;try{localStorage.setItem('gx.'+k,JSON.stringify(v))}catch(e){}}};
const cfg=Object.assign({teams:['red','blue'],packs:['general','ski','georgia','trip'],clock:60,skip:'minus',target:30,mode:'pass',left:false,big:false,calm:false,sound:true,hap:true},store.get('cfg',{}));
if(matchMedia('(prefers-reduced-motion: reduce)').matches&&store.get('cfg',null)==null)cfg.calm=true;
const save=()=>store.set('cfg',cfg);
const board=Object.assign({games:0,words:0,best:0,fh:0,last:0,skips:0,ff:0,nights:[]},store.get('board',{}));
let forfeits=store.get('forfeits',null)||NIGHT.forfeits.slice();
const decks=store.get('decks',{});
const S={scr:'',H:844,scale:1,land:false,top:+(Q.get('top')||16),bgY:0,light:2};
let G=null,R=null,L={};
const stage=$('#stage');

/* ---------- words: no repeat until a pack is used up ---------- */
const packOf=id=>PACKS.packs.find(p=>p.id===id),wordsOf=p=>p.words.concat(p.maybe);
function shuffle(n){const a=[...Array(n).keys()];for(let i=n-1;i>0;i--){const j=Math.floor(rnd()*(i+1));[a[i],a[j]]=[a[j],a[i]]}return a}
function draw(ids){const tot=ids.reduce((s,id)=>s+wordsOf(packOf(id)).length,0);let r=rnd()*tot,id=ids[0];for(const k of ids){r-=wordsOf(packOf(k)).length;if(r<0){id=k;break}}
 const ws=wordsOf(packOf(id));let d=decks[id];if(!d||d.i>=d.o.length||d.o.length!==ws.length)d=decks[id]={o:shuffle(ws.length),i:0};const w=ws[d.o[d.i++]];store.set('decks',decks);return w}
const leftIn=id=>{const d=decks[id],n=wordsOf(packOf(id)).length;return d&&d.o.length===n?n-d.i:n};

/* ---------- layout: a 390 wide stage; height follows the phone ---------- */
function layout(){
 const vw=document.body.clientWidth||innerWidth,vh=document.body.clientHeight||innerHeight;S.land=S.scr==='fh'&&vw>vh;
 if(S.land){S.scale=Math.min(vw/844,vh/390);stage.classList.add('land');stage.style.height='390px';stage.style.top=((vh-390*S.scale)/2)+'px';$('#fh').style.cssText='width:844px;height:390px;transform:none'}
 else{stage.classList.remove('land');stage.style.top='0';if(vw/vh<390/640){S.scale=vw/390;S.H=clamp(Math.round(vh/S.scale),600,980)}else{S.scale=vh/844;S.H=844}
  stage.style.height=S.H+'px';$('#fh').style.cssText=`width:${S.H}px;height:390px;transform:translate(390px,0) rotate(90deg)`}
 stage.style.transform=`translateX(-50%) scale(${S.scale})`;stage.style.setProperty('--top',S.top+'px');stage.style.setProperty('--fs',cfg.big?1.22:1);
 stage.classList.toggle('lefty',cfg.left);stage.classList.toggle('calm',cfg.calm);
 const H=S.H,fx=$('#fx'),dpr=Math.min(devicePixelRatio||1,2);fx.width=390*dpr;fx.height=H*dpr;fx.style.width='390px';fx.style.height=H+'px';FX.dpr=dpr;
 const surfH=clamp(Math.round(H*.27),170,236),surfTop=H-14-surfH,skipTop=surfTop-14-52,signH=clamp(Math.round(H*.215),140,190),plateTop=skipTop-18-signH,cableY=plateTop-22;
 L={surfH,surfTop,skipTop,signH,plateTop,cableY,roundBg:clamp(cableY-206,0,150),cableBg:Math.min(60,H-120-728),restBg:Math.max(0,H-844)};
 $('#b-ok').style.height=surfH+'px';$('#b-skip').style.top=$('#streak').style.top=skipTop+'px';
 const sg=$('#signs');sg.style.top=plateTop+'px';sg.style.height=signH+'px';$('#cable').style.top=(cableY-13)+'px';
 $$('.lan').forEach((l,i)=>{const x=350-i*34.4,t=(x+10)/410;l.style.left=x+'px';l.style.top=(cableY-13+4+36*t*(1-t)+7)+'px'});
 $('#big5').style.top=(S.top+62)+'px';
 const rg=SCENE.ridge;$('#sunclip').style.clipPath='polygon(0 -300px,390px -300px,'+rg.slice().reverse().map(p=>p[0]+'px '+(p[1]+.5)+'px').join(',')+')';
 if(S.scr)applyBg(true);
}
let lightAnim=0;
function ridgeY(x){const r=SCENE.ridge,i=clamp(Math.floor(x/3),0,r.length-2),t=(x-r[i][0])/3;return lerp(r[i][1],r[i+1][1],t)}
function setLight(v){cancelAnimationFrame(lightAnim);paintLight(v)}
function paintLight(v){v=clamp(v,0,3);S.light=v;const i=Math.min(2,Math.floor(v)),f=v-i;for(let k=0;k<4;k++)$('#bg'+k).style.opacity=k===i?1:k===i+1?f:0;
 const mix=(A)=>'rgb('+A[i].map((c,k)=>Math.round(lerp(c,A[i+1][k],f))).join(',')+')';$('#skytop').style.background=mix(TOPC);$('#fog').style.background=mix(BOTC)}
function lightTo(v,ms){cancelAnimationFrame(lightAnim);if(cfg.calm||!ms)return paintLight(v);const a=S.light,t0=performance.now();(function f(n){const t=clamp((n-t0)/ms,0,1);paintLight(lerp(a,v,t*t*(3-2*t)));if(t<1)lightAnim=requestAnimationFrame(f)})(t0)}
function applyBg(now){const y=S.scr==='round'?L.roundBg:(S.scr==='cable'||S.scr==='win')?L.cableBg:L.restBg;S.bgY=y;const b=$('#bg');if(now){b.style.transition='none';b.style.transform=`translateY(${y}px)`;b.offsetHeight;b.style.transition=''}else b.style.transform=`translateY(${y}px)`;
 ['#cb-svg','#cb-stn','#cabs'].forEach(q=>{const e=$(q);if(e)e.style.transform=`translateY(${L.cableBg}px)`})}

/* ---------- particles: one canvas, only alive while something moves ---------- */
const FX={ps:[],snow:0,raf:0,dpr:1,last:0};
function fxStart(){if(!FX.raf){FX.last=performance.now();FX.raf=requestAnimationFrame(fxLoop)}}
function fxLoop(n){const c=$('#fx'),x=c.getContext('2d'),dt=Math.min(.05,(n-FX.last)/1000);FX.last=n;x.setTransform(FX.dpr,0,0,FX.dpr,0,0);x.clearRect(0,0,390,S.H);
 if(FX.snow>0&&!cfg.calm&&rnd()<FX.snow*1.4)FX.ps.push({k:'s',x:rnd()*420-15,y:-6,vx:-12+rnd()*8,vy:50+rnd()*60,r:1.2+rnd()*2.2,a:.9,life:14});
 FX.ps=FX.ps.filter(p=>{p.life-=dt;p.x+=p.vx*dt;p.y+=p.vy*dt;if(p.k==='p'){p.r+=26*dt;p.a-=2.6*dt;p.vy+=40*dt}else if(p.k==='c'){p.vy+=520*dt;p.vx*=.992;p.rot+=p.vr*dt;p.a=Math.min(1,p.life)}
  if(p.a<=0||p.life<=0||p.y>S.H+20)return false;x.globalAlpha=clamp(p.a,0,1);x.fillStyle=p.c||'#fff';
  if(p.k==='c'){x.save();x.translate(p.x,p.y);x.rotate(p.rot);x.fillRect(-p.r,-p.r*.45,p.r*2,p.r*.9);x.restore()}else{x.beginPath();x.arc(p.x,p.y,p.r,0,6.3);x.fill()}return true});
 x.globalAlpha=1;if(FX.ps.length||FX.snow>0)FX.raf=requestAnimationFrame(fxLoop);else FX.raf=0}
function puff(x,y,n,c){if(cfg.calm)return;for(let i=0;i<n;i++){const a=rnd()*6.3,v=40+rnd()*120;FX.ps.push({k:'p',x,y,vx:Math.cos(a)*v,vy:Math.sin(a)*v-30,r:2+rnd()*3,a:.85,life:1,c})}fxStart()}
function confetti(x,y,cols,n){if(cfg.calm)return;for(let i=0;i<n;i++){const a=-Math.PI/2+(rnd()-.5)*2.2,v=260+rnd()*420;FX.ps.push({k:'c',x,y,vx:Math.cos(a)*v,vy:Math.sin(a)*v,r:3+rnd()*4,a:1,life:2.2+rnd()*1.4,rot:rnd()*6,vr:(rnd()-.5)*14,c:cols[i%cols.length]})}fxStart()}
function snow(v){FX.snow=v;if(v>0)fxStart()}
const anim=(el,kf,o)=>{if(cfg.calm){const last=kf[kf.length-1];o=Object.assign({},o,{duration:Math.min(120,o.duration||120),easing:'linear'});kf=[{opacity:kf[0].opacity!=null?kf[0].opacity:1},{opacity:last.opacity!=null?last.opacity:1,transform:o.fill==='forwards'?(last.transform||'none'):'none'}]}return el.animate(kf,o)};
function shake(px,ms){if(cfg.calm)return;stage.animate([0,1,-1,.7,-.6,.4,-.2,0].map(k=>({transform:`translateX(-50%) scale(${S.scale}) translate(${k*px}px,${-k*px*.4}px)`})),{duration:ms})}
function toast(t){const e=$('#toast');e.textContent=t;e.classList.add('on');clearTimeout(toast.t);toast.t=setTimeout(()=>e.classList.remove('on'),1900)}
function teamVars(id){const t=TEAMS[id];stage.style.setProperty('--tc',t.c);stage.style.setProperty('--ti',t.ink)}
function fit(el,box,max,min){let lo=min,hi=max;while(hi-lo>1){const m=(lo+hi)>>1;el.style.fontSize=m+'px';if(el.scrollWidth<=box.w&&el.offsetHeight<=box.h)lo=m;else hi=m}el.style.fontSize=lo+'px'}

/* ---------- screens ---------- */
function go(name){const prev=S.scr;S.scr=name;$$('.scr').forEach(s=>s.classList.toggle('on',s.id==='s-'+name));$('#fh').classList.toggle('on',name==='fh');
 if((prev==='fh')!==(name==='fh'))layout();applyBg(!prev);
 const sun=name==='round';$('#sun').style.display=sun?'flex':'none';$('#glow').style.display=sun?'block':'none';
 $('#veil').style.opacity={setup:.34,review:.5,board:.62,forf:.4,hub:.12}[name]||0;
 if(name!=='round'&&name!=='hand'){snow(name==='win'?.5:name==='hub'?.12:0)}
 if(name==='hub'){lightTo(2,500);releaseWake()}
 if(name==='setup'){lightTo(2,400);renderSetup()}
 if(name==='board')renderBoard();
}
$$('[data-go]').forEach(b=>b.onclick=()=>{Snd.play('tap');go(b.dataset.go)});
$$('[data-sheet]').forEach(b=>b.onclick=()=>{Snd.play('tap');sheet(b.dataset.sheet)});
$$('[data-close]').forEach(b=>b.onclick=()=>{Snd.play('tap');b.closest('.ov').classList.remove('on');if(S.scr==='setup')renderSetup()});
function sheet(n){$$('.ov').forEach(o=>{if(o.id!=='ov-pause')o.classList.remove('on')});const o=$('#ov-'+n);o.classList.add('on');if(n==='packs')renderPacks();if(n==='set')renderSet();if(n==='ffed')renderFF();
 anim(o.firstElementChild,[{transform:'translateY(60%)',opacity:.4},{transform:'none',opacity:1}],{duration:260,easing:'cubic-bezier(.2,.9,.3,1)'})}

/* hub art: the sign on the cable, and a plain fan of cards as a placeholder for Yaniv's own motif */
$('#art-explain').innerHTML=`<svg viewBox="0 0 362 176" width="100%" height="100%" aria-hidden="true"><path d="M-10 26Q181 52 372 26" fill="none" stroke="#DDE5EE" stroke-width="2"/>${[0,1,2,3,4,5,6].map(i=>{const x=330-i*34,t=(x+10)/382,y=26+52*t*(1-t)-0;return `<rect x="${x-5}" y="${y+6}" width="10" height="13" rx="4" fill="${i<4?'#FFD27A':'rgba(255,255,255,.22)'}"/>`}).join('')}<g transform="rotate(-5 96 40)"><path d="M70 40v20M122 40v20" stroke="#DDE5EE" stroke-width="2.5"/><rect x="36" y="58" width="120" height="62" rx="12" fill="#F7FAFD"/><rect x="36" y="58" width="120" height="7" rx="3" fill="#D8362C"/><text x="96" y="104" text-anchor="middle" font-family="Heebo,sans-serif" font-weight="800" font-size="30" fill="#0E2233">נו?!</text></g></svg>`;
$('#art-yaniv').innerHTML=`<svg viewBox="0 0 362 132" width="100%" height="100%" aria-hidden="true">${[0,1,2,3,4].map(i=>`<g transform="rotate(${-24+i*12} 84 150)"><rect x="60" y="24" width="48" height="68" rx="7" fill="#F7FAFD" stroke="rgba(14,34,51,.25)"/><g transform="translate(66 30) scale(.62)" fill="${['#178A4A','#1B6FDB','#D8362C','#14171B','#1B6FDB'][i]}">${[SH.circ,SH.sq,SH.tri,SH.dia,SH.circ][i]}</g></g>`).join('')}</svg>`;
$('#t-explain').onclick=()=>{Snd.unlock();Snd.play('paper');go('setup')};
$('#t-yaniv').onclick=()=>{Snd.play('tap');toast('יניב נמצא בקנבס של יניב')};
$('#t-board').onclick=()=>{Snd.play('tap');go('board')};
$('#t-forf').onclick=()=>{Snd.play('tap');goForf(null)};
$('#b-set').onclick=()=>{Snd.play('tap');sheet('set')};

/* setup */
function chipRow(el,opts,cur,cb){el.innerHTML='';opts.forEach(([v,t])=>{const b=document.createElement('button');b.className='chip'+(v===cur?' on':'');b.innerHTML=t;b.setAttribute('aria-pressed',v===cur);b.onclick=()=>{Snd.play('toggle');Hap.play('tick');cb(v);save();renderSetup()};el.appendChild(b)})}
function renderSetup(){
 const fh=cfg.mode==='fh';$('#seg-mode').classList.toggle('b',fh);$$('#seg-mode button').forEach(b=>b.classList.toggle('on',b.dataset.mode===cfg.mode));
 $('#rows-pass').style.display=$('#rows-pass2').style.display=fh?'none':'';
 const tm=$('#teams');tm.innerHTML='';ORDER.forEach(id=>{const b=document.createElement('button'),on=cfg.teams.includes(id);b.className='tm'+(on?' on':'');b.setAttribute('aria-label',TEAMS[id].name);b.setAttribute('aria-pressed',on);b.innerHTML=`<span class="shp">${shape(id,{stroke:id==='black'&&!on?'#fff':'none'})}</span>`;
  b.onclick=()=>{if(on&&cfg.teams.length===1)return toast('צריך לפחות קבוצה אחת');cfg.teams=on?cfg.teams.filter(t=>t!==id):ORDER.filter(t=>t===id||cfg.teams.includes(t));Snd.play(on?'toggle':'pick');Hap.play('thump');save();renderSetup()};tm.appendChild(b)});
 const pr=$('#pk-row');pr.innerHTML='';cfg.packs.forEach(id=>{const b=document.createElement('button');b.className='chip on';b.textContent=packOf(id).name;b.onclick=()=>sheet('packs');pr.appendChild(b)});
 const more=document.createElement('button');more.className='chip';more.textContent='עוד חבילות';more.onclick=()=>{Snd.play('paper');sheet('packs')};pr.appendChild(more);
 chipRow($('#ch-clock'),[[30,'30'],[45,'45'],[60,'60'],[90,'90']].map(([v,t])=>[v,`<span class="num">${t}</span> שניות`]),cfg.clock,v=>cfg.clock=v);
 chipRow($('#ch-skip'),[['minus','<span class="num">−1</span>'],['three','3 חופשיים'],['free','חופשי']],cfg.skip,v=>cfg.skip=v);
 chipRow($('#ch-target'),[[15,'קצר'],[30,'רגיל'],[45,'ארוך']].map(([v,t])=>[v,`${t} · <span class="num">${v}</span>`]),cfg.target,v=>cfg.target=v);
}
$$('#seg-mode button').forEach(b=>b.onclick=()=>{cfg.mode=b.dataset.mode;Snd.play('toggle');Hap.play('tick');save();renderSetup()});
function renderPacks(){const l=$('#pk-list');l.innerHTML='';PACKS.packs.forEach(p=>{const on=cfg.packs.includes(p.id),b=document.createElement('button');b.className='pk';b.setAttribute('aria-pressed',on);const n=wordsOf(p).length;
  b.innerHTML=`<div class="tx"><b>${p.name}</b><div class="ts">${p.taste.map(t=>`<i>${t}</i>`).join('')}</div><small><span class="num">${n}</span> מילים · נשארו <span class="num">${leftIn(p.id)}</span></small></div><span class="sw${on?' on':''}"></span>`;
  b.onclick=()=>{if(on&&cfg.packs.length===1)return toast('צריך לפחות חבילה אחת');cfg.packs=on?cfg.packs.filter(x=>x!==p.id):cfg.packs.concat(p.id);Snd.play('toggle');Hap.play('tick');save();renderPacks()};l.appendChild(b)});
 const f=PACKS.later,d=document.createElement('div');d.className='pk';d.style.opacity=.6;d.innerHTML=`<div class="tx"><b>${f.name}</b><div class="ts"><i>${f.example.word}</i>${f.example.forbidden.map(t=>`<i style="background:rgba(255,255,255,.14);color:#fff;text-decoration:line-through">${t}</i>`).join('')}</div><small>בהמשך</small></div>`;l.appendChild(d)}
function renderSet(){const l=$('#set-list');l.innerHTML='';[['sound','צליל'],['hap','רטט'],['left','יד שמאל'],['big','טקסט גדול'],['calm','פחות תנועה']].forEach(([k,t])=>{const b=document.createElement('button');b.className='ln';b.setAttribute('role','switch');b.setAttribute('aria-checked',!!cfg[k]);b.innerHTML=`<span>${t}</span><i class="sw${cfg[k]?' on':''}"></i>`;
  b.onclick=()=>{cfg[k]=!cfg[k];Snd.set(cfg.sound);Hap.set(cfg.hap);Snd.play('toggle');Hap.play('tick');save();layout();renderSet()};l.appendChild(b)});
 const r=document.createElement('button');r.className='ln';r.innerHTML='<span>להתחיל את המילים מחדש</span>';r.onclick=()=>{for(const k in decks)delete decks[k];store.set('decks',decks);toast('כל המילים חזרו לחבילות')};l.appendChild(r)}

/* ---------- the game ---------- */
$('#b-start').onclick=()=>{Snd.unlock();Hap.play('thump');if(cfg.mode==='fh')return fhOpen();newGame()};
function newGame(){G={teams:cfg.teams.map(id=>({id,score:0,best:0,words:0,rounds:0,st:0,mime:false,last:0,skips:0})),turn:0,target:cfg.target,next:null,final:false,over:false};G.next={team:0,kind:'normal'};handover()}
const nameOf=d=>d.kind==='open'?'מילה לכולם':d.kind==='tie'?'מילה מכריעה':TEAMS[G.teams[d.team].id].name;
function handover(){
 const d=G.next,tid=(d.kind==='open'||d.kind==='tie')?'all':G.teams[d.team].id;teamVars(tid);
 $('#hd-shp').innerHTML=shape(tid,{fill:TEAMS[tid].ink==='#fff'?'#fff':'#3A2500',stroke:'none'});$('#hd-name').textContent=nameOf(d);
 $('#hd-k').textContent=d.kind==='open'?`מסבירים ${TEAMS[G.teams[d.team].id].the} · מי שמנחש +2`:d.kind==='tie'?'מסביר: הכי צעיר בשולחן':d.kind==='mime'?'בלי מילים · כל מילה 2':'הטלפון למסביר';
 $('#hd-rd').textContent=G.final?'סיבוב אחרון':'סיבוב '+(Math.floor(G.turn/G.teams.length)+1);
 go('hand');snow(0);Snd.play('whoosh');Hap.play('thump');
 const f=$('#flood');floodOff();f._c=f.animate([{clipPath:'circle(0 at 50% 100%)'},{clipPath:'circle(150% at 50% 100%)'}],{duration:cfg.calm?1:460,easing:'cubic-bezier(.3,0,.2,1)',fill:'forwards'});
 anim($('#hd-shp'),[{transform:'translateY(-70px) scale(.4) rotate(-40deg)',opacity:0},{transform:'translateY(8px) scale(1.08)',opacity:1,offset:.7},{transform:'none',opacity:1}],{duration:520,delay:140,easing:'cubic-bezier(.2,.8,.3,1)',fill:'backwards'});
 anim($('#hd-name'),[{transform:'translateY(30px)',opacity:0},{transform:'none',opacity:1}],{duration:320,delay:300,easing:'ease-out',fill:'backwards'});
 anim($('#hd-k'),[{opacity:0},{opacity:.92}],{duration:300,delay:460,fill:'backwards'});
 anim($('#b-ready'),[{transform:'translateY(40px)',opacity:0},{transform:'none',opacity:1}],{duration:320,delay:520,easing:'cubic-bezier(.2,.9,.3,1.2)',fill:'backwards'});
}
function floodOff(){const f=$('#flood');if(f._c)f._c.cancel();if(f._o)f._o.cancel();f._c=f._o=null}
$('#b-menu').onclick=()=>{Snd.play('tap');pause(false)};
$('#b-ready').onclick=()=>{Snd.unlock();countIn(startRound)};
function countIn(done,el){const c=el||$('#count');c.style.display='flex';$('#b-ready').style.visibility='hidden';let n=3;const step=()=>{if(n===0){c.style.display='none';$('#b-ready').style.visibility='';return done()}
  c.textContent=n;Snd.play('count',n);Hap.play('tick');anim(c,[{transform:'scale(1.7)',opacity:0},{transform:'scale(1)',opacity:1,offset:.25},{transform:'scale(.94)',opacity:1,offset:.85},{transform:'scale(.8)',opacity:0}],{duration:FAST?140:640});n--;setTimeout(step,FAST?150:650)};step()}

function startRound(){
 const d=G.next,t=G.teams[d.team],T=FAST||(d.kind==='open'||d.kind==='tie'?30:d.kind==='mime'?45:cfg.clock);
 R={d,team:d.team,kind:d.kind,T,left:T,words:[],cur:null,streak:0,best:0,ok:0,sk:0,free:3,run:false,lastTap:0,sec:Math.ceil(T),who:false};
 const s=$('#s-round');s.classList.remove('open');$('#signs').innerHTML='';
 const tid=(d.kind==='open'||d.kind==='tie')?'all':t.id;teamVars(tid);
 $('#r-team').innerHTML=`<span class="shp">${shape(tid)}</span><span>${nameOf(d)}</span>`;
 const k=$('#kind');k.style.display=d.kind==='mime'?'':'none';k.innerHTML=ic('mute')+'בלי מילים · כל מילה 2';k.firstChild.style.cssText='width:18px;height:18px';
 const open=d.kind==='open'||d.kind==='tie';$('#ok-t').textContent=open?'ניחשו':'נכון';$('#b-skip').querySelector('span').textContent=open?'מילה אחרת':'דלג';
 $('#c-ok').textContent=$('#c-sk').textContent='0';$('.cnt').style.visibility=open?'hidden':'';skipCost();lanterns(0);$('#streak').style.opacity=0;$('#big5').style.opacity=0;$('#vig').style.opacity=0;
 go('round');setLight(0);sunDraw(0);
 const f=$('#flood');f._o=f.animate([{opacity:1},{opacity:0}],{duration:cfg.calm?120:360,fill:'forwards'});
 nextWord(true);R.run=true;R.t0=performance.now();wake();requestAnimationFrame(tick);
}
function skipCost(){const c=(R.kind==='open'||R.kind==='tie')?0:cfg.skip==='minus'?1:cfg.skip==='free'?0:(R.free>0?0:1);$('#sk-cost').textContent=c?'−1':(cfg.skip==='three'&&R.kind!=='open'&&R.kind!=='tie'?R.free+' חופשיים':'');return c}
function lanterns(n){$$('.lan').forEach((l,i)=>{l.classList.toggle('on',i<n);l.classList.toggle('hot',n>=8&&i<n)})}
function nextWord(first){
 const ids=R.kind==='mime'?['verbs']:(R.kind==='open'&&G.teams[R.team].st>=2?['hard']:cfg.packs),w=SHOT&&shotWord?shotWord():draw(ids);
 R.cur={w,res:null,cost:0,by:null};
 const e=document.createElement('div');e.className='sign';e.innerHTML=`<i class="rod a"></i><i class="rod b"></i><div class="plate"><span class="word">${w}</span><i class="stamp${TEAMS[(R.kind==='open'||R.kind==='tie')?'all':G.teams[R.team].id].c==='#14171B'?' blk':''}">${ic('ok')}</i></div>`;
 $('#signs').appendChild(e);fit(e.querySelector('.word'),{w:306,h:L.signH-34},76,22);R.el=e;
 anim(e,first?[{transform:'translateY(-340px)',opacity:1},{transform:'translateY(10px) rotate(1.5deg)',offset:.7},{transform:'none'}]:[{transform:'translateX(-430px) rotate(-9deg)'},{transform:'translateX(10px) rotate(5deg)',offset:.58},{transform:'translateX(-4px) rotate(-2.2deg)',offset:.8},{transform:'none'}],{duration:first?420:340,easing:'cubic-bezier(.2,.8,.25,1)'});
 if(!first)Snd.play('paper');
}
function tick(now){
 if(!R||!R.run)return;const dt=Math.max(0,(now-R.t0)/1000);R.t0=now;R.left=Math.max(0,R.left-Math.min(dt,.25));const p=clamp(1-R.left/R.T,0,1);
 sunDraw(p);setLight(Math.min(1,p*1.02));
 const sec=Math.ceil(R.left);if(sec!==R.sec){R.sec=sec;if(sec<=5&&sec>0){Snd.play('tick',sec);Hap.play('tick');const b=$('#big5');b.textContent=sec;b.style.opacity=1;anim(b,[{transform:'scale(1.5)',opacity:.2},{transform:'scale(1)',opacity:1}],{duration:260,easing:'cubic-bezier(.2,.9,.3,1.3)'});
   if(!cfg.calm)$('#vig').animate([{opacity:.0},{opacity:sec<=3?.9:.55},{opacity:0}],{duration:900})}}
 if(R.left<=0)return timeUp();requestAnimationFrame(tick)}
function sunDraw(p){const T=R?R.T:60,p5=1-5/T,x=318-252*p,y0=Math.min(S.top+44+18+27-S.bgY,ridgeY(318)-60),xt=318-252*p5,yt=ridgeY(xt)-27,ye=ridgeY(66)+36,y=p<p5?lerp(y0,yt,p/p5):lerp(yt,ye,(p-p5)/(1-p5));
 const s=$('#sun');s.style.transform=`translate(${x}px,${y}px)`;s.textContent=R&&R.left>5?Math.ceil(R.left):'';const g=$('#glow');g.style.transform=`translate(${x}px,${y}px) scale(${1+p*.9})`;g.style.opacity=p<1?.55+p*.45:0}
$('#b-ok').addEventListener('pointerdown',ev=>{ev.preventDefault();hitOk(ev)});
$('#b-skip').addEventListener('pointerdown',ev=>{ev.preventDefault();hitSkip()});
function hitOk(ev){
 if(!R||!R.run)return;const now=performance.now();if(now-R.lastTap<260)return;R.lastTap=now;
 const b=$('#b-ok'),r=b.getBoundingClientRect(),i=b.querySelector('i');if(ev&&ev.clientX!=null){i.style.left=((ev.clientX-r.left)/S.scale)+'px';i.style.top=((ev.clientY-r.top)/S.scale)+'px'}else{i.style.left='50%';i.style.top='50%'}
 anim(i,[{transform:'scale(.4)',opacity:.7},{transform:'scale(11)',opacity:0}],{duration:420,easing:'ease-out'});
 if(R.kind==='open'||R.kind==='tie'){R.run=false;R.cur.res='last';R.words.push(R.cur);stampOn(R.el);Snd.play('ok',3);Hap.play('thump');return openWho()}
 R.cur.res='ok';R.words.push(R.cur);R.ok++;R.streak++;R.best=Math.max(R.best,R.streak);$('#c-ok').textContent=R.ok;
 Snd.play('ok',R.streak);Hap.play('thump');const e=R.el,n=R.streak;stampOn(e);
 const li=(n-1)%10,lan=$$('.lan')[li],dx=parseFloat(lan.style.left)-195,dy=parseFloat(lan.style.top)+8-(L.plateTop-22)-.06*(L.signH/2+22);
 anim(e,[{transform:'none',opacity:1},{transform:'translateY(5px)',opacity:1,offset:.3},{transform:`translate(${dx}px,${dy}px) scale(.06)`,opacity:.7}],{duration:330,easing:'cubic-bezier(.5,0,.7,.4)',fill:'forwards'}).onfinish=()=>{e.remove();if(R&&R.streak>=n)lanterns(Math.min(R.streak,10))};
 puff(64,L.plateTop+L.signH-40,10,'#fff');
 const st=$('#streak');if(n>=3){$('#st-n').textContent=n;st.style.opacity=1;anim(st,[{transform:'scale(1.35)'},{transform:'scale(1)'}],{duration:220,easing:'cubic-bezier(.2,.9,.3,1.4)'})}
 if(n===3||n===5||n===8){Snd.play('streak');snow(n===3?.25:n===5?.6:1)}
 nextWord();
}
function stampOn(e){const s=e.querySelector('.stamp');anim(s,[{transform:'scale(2.8) rotate(-24deg)',opacity:0},{transform:'scale(.92) rotate(-12deg)',opacity:1,offset:.8},{transform:'scale(1) rotate(-12deg)',opacity:1}],{duration:120,easing:'cubic-bezier(.4,0,.2,1)',fill:'forwards'})}
function hitSkip(){
 if(!R||!R.run)return;const now=performance.now();if(now-R.lastTap<260)return;R.lastTap=now;const e=R.el,open=R.kind==='open'||R.kind==='tie',cost=skipCost();
 if(!open){R.cur.res='skip';R.cur.cost=cost;R.words.push(R.cur);R.sk++;if(cfg.skip==='three'&&R.free>0)R.free--;R.streak=0;$('#c-sk').textContent=R.sk;$('#streak').style.opacity=0;lanterns(0);snow(0);skipCost()}
 Snd.play('skip',cost);Hap.play(cost?'double':'tick');
 e.style.transformOrigin='82% -22px';anim(e,[{transform:'none',opacity:1},{transform:'rotate(-13deg)',opacity:1,offset:.32},{transform:'translateY(560px) rotate(-36deg)',opacity:.2}],{duration:380,easing:'cubic-bezier(.5,0,.9,.5)',fill:'forwards'}).onfinish=()=>e.remove();
 if(cost){const c=$('#c-sk');anim(c,[{transform:'scale(1.6)',color:'#FF9C8F'},{transform:'scale(1)',color:'#fff'}],{duration:320})}
 nextWord();
}
function timeUp(){
 R.run=false;R.left=0;sunDraw(1);$('#big5').style.opacity=0;Snd.play('buzzer');Hap.play('slam');shake(7,460);lightTo(2,900);snow(0);releaseWake();
 R.cur.res='last';R.words.push(R.cur);if(R.el&&!cfg.calm)R.el.animate([{transform:'rotate(0)'},{transform:'rotate(7deg)'},{transform:'rotate(-5deg)'},{transform:'rotate(3deg)'},{transform:'rotate(-1.5deg)'},{transform:'none'}],{duration:900,easing:'ease-out'});
 openWho();
}
function openWho(){
 R.who=true;const s=$('#s-round'),g=$('#who-g');g.innerHTML='';const tie=R.kind==='tie',ids=G.teams.filter(t=>!tie||R.d.tied.includes(t.id)).map(t=>t.id);
 $('#who-h').textContent=ids.length===1?'ניחשתם?':'מי ניחש?';$('#who-none').textContent=ids.length===1?'לא':'אף אחד';g.style.gridTemplateColumns=ids.length===1||ids.length===3?'1fr':'';
 ids.forEach(id=>{const b=document.createElement('button');b.className='wb';b.style.background=TEAMS[id].c;b.style.color=TEAMS[id].ink;if(id==='black')b.style.boxShadow='inset 0 0 0 2px rgba(255,255,255,.5)';b.innerHTML=`<span class="shp">${shape(id,{fill:'#fff',stroke:'none'})}</span>${ids.length===1?'כן':TEAMS[id].name}`;b.onclick=()=>pickWho(id);g.appendChild(b)});
 s.classList.add('open');anim($('#who'),[{transform:'translateY(120px)',opacity:0},{transform:'none',opacity:1}],{duration:340,delay:R.kind==='normal'||R.kind==='mime'?520:0,easing:'cubic-bezier(.2,.9,.3,1.15)',fill:'backwards'});
}
$('#who-none').onclick=()=>pickWho(null);
function pickWho(id){if(!R||!R.who)return;R.who=false;R.cur.by=id;Snd.play(id?'pick':'toggle');Hap.play(id?'thump':'tick');if(id&&R.el)stampOn(R.el);
 if(R.kind==='open'||R.kind==='tie'){const pts=R.kind==='open'?2:1,moves=[];if(id){const t=G.teams.find(t=>t.id===id);moves.push({t,from:t.score,to:t.score+pts});t.score+=pts;t.last++}R.moves=moves;return setTimeout(()=>cable(moves),id?420:160)}
 setTimeout(review,id?420:160)}

/* the review: tap a word to fix a mis-tap */
function roundSum(){let free=3,d=0;const mult=R.kind==='mime'?2:1,me=G.teams[R.team].id;R.words.forEach(w=>{if(w.res==='ok')d+=mult;else if(w.res==='skip'){const c=cfg.skip==='minus'?1:cfg.skip==='free'?0:(free-->0?0:1);w.cost=c;d-=c}else if(w.res==='last'&&w.by===me)d+=mult});return d}
function review(){
 const t=G.teams[R.team];teamVars(t.id);$('#rv-shp').innerHTML=shape(t.id);$('#rv-name').textContent=TEAMS[t.id].name;go('review');drawReview();
 anim($('#s-review .sheet'),[{transform:'translateY(40%)',opacity:.3},{transform:'none',opacity:1}],{duration:320,easing:'cubic-bezier(.2,.9,.3,1)'});
 $$('#rv-l .rv').forEach((r,i)=>anim(r,[{opacity:0,transform:'translateX(-18px)'},{opacity:1,transform:'none'}],{duration:200,delay:120+i*45,fill:'backwards'}));
}
function drawReview(){const l=$('#rv-l');l.innerHTML='';const d=roundSum(),me=G.teams[R.team].id;$('#rv-t').textContent=(d>0?'+':d<0?'−':'')+Math.abs(d);
 R.words.forEach(w=>{const b=document.createElement('button');b.className='rv'+(w.res==='skip'?' sk':'');let em;
  if(w.res==='ok')em=`<em style="background:var(--tc);color:var(--ti)${me==='black'?';box-shadow:inset 0 0 0 1.5px rgba(255,255,255,.5)':''}">${ic('ok')}</em>`;
  else if(w.res==='skip')em=`<em style="background:var(--glass2)">${ic('skip')}${w.cost?'<span class="num">−1</span>':''}</em>`;
  else em=w.by?`<em style="background:${TEAMS[w.by].c};color:#fff${w.by==='black'?';box-shadow:inset 0 0 0 1.5px rgba(255,255,255,.5)':''}"><span class="shp" style="width:14px;height:14px">${shape(w.by,{fill:'#fff',stroke:'none'})}</span>${ic('ok')}</em>`:`<em style="background:var(--glass2)">אף אחד</em>`;
  b.innerHTML=`<span>${w.w}</span>${em}`;b.setAttribute('aria-label',w.w+', '+(w.res==='ok'?'נכון':w.res==='skip'?'דילוג':w.by?'ניחשו '+TEAMS[w.by].the:'אף אחד לא ניחש'));
  b.onclick=()=>{if(w.res==='last'){const ids=[null].concat(G.teams.map(t=>t.id));w.by=ids[(ids.indexOf(w.by)+1)%ids.length]}else w.res=w.res==='ok'?'skip':'ok';Snd.play('toggle');Hap.play('tick');drawReview()};l.appendChild(b)})}
$('#b-tocable').onclick=()=>{const t=G.teams[R.team],d=roundSum(),moves=[],me=t.id;const to=Math.max(0,t.score+d);moves.push({t,from:t.score,to});t.score=to;t.rounds++;
 const oks=R.words.filter(w=>w.res==='ok').length,sks=R.words.filter(w=>w.res==='skip').length;t.words+=oks;t.best=Math.max(t.best,R.best);t.skips=Math.max(t.skips,sks);
 const lw=R.words.find(w=>w.res==='last');if(lw&&lw.by&&lw.by!==me){const o=G.teams.find(x=>x.id===lw.by);moves.push({t:o,from:o.score,to:o.score+1});o.score++;o.last++}else if(lw&&lw.by===me)t.last++;
 Snd.play('tap');cable(moves)};

/* ---------- the cable: Pirveli, Soliko, Kudebi; real lines on the painted mountain ---------- */
const LEGS=SCENE.chain.map(c=>{const p=c.pts,len=[0];for(let i=1;i<p.length;i++)len.push(len[i-1]+Math.hypot(p[i][0]-p[i-1][0],p[i][1]-p[i-1][1]));return{p,len,tot:len[len.length-1],c}});
function posAt(f){f=clamp(f,0,1);const k=Math.min(2,Math.floor(f*3)),u=f*3-k,g=LEGS[k],d=u*g.tot;let i=1;while(i<g.len.length-1&&g.len[i]<d)i++;const t=(d-g.len[i-1])/((g.len[i]-g.len[i-1])||1);return[lerp(g.p[i-1][0],g.p[i][0],t),lerp(g.p[i-1][1],g.p[i][1],t)]}
const OFF=[[-11,0],[11,0],[-27,5],[27,5]];
function buildCable(){
 let h='';LEGS.forEach(g=>{const d='M'+g.p.map(q=>q.join(' ')).join('L');h+=`<path d="${d}" stroke="rgba(4,8,18,.55)" stroke-width="7" fill="none" stroke-linecap="round"/><path d="${d}" stroke="#EEF3F8" stroke-width="2" fill="none"/>`});
 const a=LEGS[1].p[LEGS[1].p.length-1],b=LEGS[2].p[0];h+=`<path d="M${a.join(' ')}L${b.join(' ')}" stroke="#DCE5EF" stroke-width="1.4" stroke-dasharray="2 4" fill="none"/>`;
 for(let i=0;i<=60;i++){const f=i/60,[x,y]=posAt(f);h+=`<circle class="cl" data-f="${f}" cx="${x.toFixed(1)}" cy="${(y+4).toFixed(1)}" r="2.2" fill="rgba(255,255,255,.3)"/>`}
 [[LEGS[0].p[0],4],[LEGS[0].p[LEGS[0].p.length-1],5.5],[a,5.5],[LEGS[2].p[LEGS[2].p.length-1],6.5]].forEach(([q,r])=>h+=`<circle cx="${q[0]}" cy="${q[1]}" r="${r}" fill="#0A1322" stroke="#fff" stroke-width="2"/>`);
 $('#cb-svg').innerHTML=h;
 const s1=LEGS[0].p[LEGS[0].p.length-1],top=LEGS[2].p[LEGS[2].p.length-1],base=LEGS[0].p[0];
 $('#cb-stn').innerHTML=`<div class="stn" style="left:${s1[0]+84}px;top:${s1[1]+2}px">${ic('bell')}מילה לכולם</div><div class="stn" style="left:${a[0]+76}px;top:${a[1]+6}px">${ic('mute')}בלי מילים</div><div class="stn" style="left:${top[0]-10}px;top:${top[1]-24}px;background:#fff;color:#0E2233">${ic('flag')}Kudebi · <span class="num">2,985</span></div><div class="stn" style="left:${base[0]+74}px;top:${base[1]-2}px">Pirveli · <span class="num">1,993</span></div>`;
 $('#cb-stn').style.cssText='position:absolute;left:0;top:0;width:390px;height:844px;pointer-events:none';
 let cabs=$('#cabs');if(!cabs){cabs=document.createElement('div');cabs.id='cabs';cabs.style.cssText='position:absolute;left:0;top:0;width:390px;height:844px;pointer-events:none';$('#s-cable').insertBefore(cabs,$('#cb-top'))}
 cabs.innerHTML='';G.teams.forEach((t,i)=>{const c=document.createElement('div');c.style.cssText=`position:absolute;left:-15px;top:-15px;width:30px;height:30px;border-radius:10px;background:${TEAMS[t.id].c};box-shadow:0 0 0 2px #fff,0 4px 12px rgba(0,0,0,.5);padding:6px;will-change:transform`;c.innerHTML=shape(t.id,{fill:'#fff',stroke:'none'});t.cab=c;cabs.appendChild(c)});
 const tp=$('#cb-top');tp.innerHTML='';G.teams.forEach(t=>{const e=document.createElement('div');e.className='sc';e.innerHTML=`<span class="shp">${shape(t.id)}</span><span class="num n"></span><small class="num">/${G.target}</small>`;t.sc=e;tp.appendChild(e)});applyBg(true);
}
function cabPut(t,score){const i=G.teams.indexOf(t),[x,y]=posAt(score/G.target);t.cab.style.transform=`translate(${x+OFF[i][0]}px,${y+OFF[i][1]}px)`;t.sc.querySelector('.n').textContent=Math.round(score);
 const lead=Math.max(...G.teams.map(q=>q===t?score:q.shown||0))/G.target;t.shown=score;$$('.cl').forEach(c=>{const on=+c.dataset.f<=lead;c.setAttribute('fill',on?'#FFD27A':'rgba(255,255,255,.3)');c.setAttribute('r',on?3:2.2);c.style.filter=on?'drop-shadow(0 0 4px #FFC766)':''})}
function cable(moves){
 teamVars('all');go('cable');lightTo(3,700);snow(.18);buildCable();
 G.teams.forEach(t=>{const m=moves.find(m=>m.t===t);cabPut(t,m?m.from:t.score)});$('#b-next').style.visibility='hidden';$('#cb-msg').textContent='';
 const s1=Math.ceil(G.target/3),s2=Math.ceil(G.target*2/3);let events=[],i=0;
 const run=()=>{if(i>=moves.length)return setTimeout(()=>afterCable(events),200);const m=moves[i++],n=Math.abs(m.to-m.from);if(!n)return run();
  const dur=FAST?120:340+n*150,t0=performance.now();let lastInt=m.from;Snd.play(m.to>m.from?'run':'back',dur/1000);m.t.sc.classList.add('hit');
  (function f(now){const k=clamp((now-t0)/dur,0,1),e=cfg.calm?(k<1?0:1):k*k*(3-2*k),v=lerp(m.from,m.to,e);cabPut(m.t,v);const r=m.to>m.from?Math.floor(v):Math.ceil(v);if(r!==lastInt){lastInt=r;Snd.play('step',r);Hap.play('tick')}
   if(k<1)return requestAnimationFrame(f);cabPut(m.t,m.to);m.t.sc.classList.remove('hit');Snd.play('clunk');Hap.play('thump');
   if(m.to>m.from){if(m.t.st<1&&m.to>=s1&&m.to<G.target){m.t.st=1;events.push({k:'open',t:m.t})}if(m.t.st<2&&m.to>=s2&&m.to<G.target){m.t.st=2;m.t.mime=true;events.push({k:'mime',t:m.t})}}
   if(events.length&&events[events.length-1].t===m.t&&!events[events.length-1].rung){events[events.length-1].rung=1;Snd.play('station');const[x,y]=posAt(m.to/G.target);puff(x,y+L.cableBg,14,'#FFD27A')}
   setTimeout(run,FAST?30:260)})(t0)};
 setTimeout(run,FAST?60:520);
}
function afterCable(events){
 const n=G.teams.length,was=R.kind;if(was==='mime')G.teams[R.team].mime=false;
 if(was==='tie'){const top=Math.max(...G.teams.map(t=>t.score)),w=G.teams.filter(t=>t.score===top);if(w.length===1)return nextBtn('לפסגה',()=>win(w[0]));return nextBtn('עוד מילה מכריעה',()=>{G.next={team:0,kind:'tie',tied:w.map(t=>t.id)};handover()},'עדיין שוויון')}
 const op=events.find(e=>e.k==='open');
 if(op&&was!=='open'&&n>1){G.pendingTurn=true;return nextBtn('מילה לכולם',()=>{G.next={team:G.teams.indexOf(op.t),kind:'open'};handover()},TEAMS[op.t.id].the+' בתחנה')}
 if(was!=='open'||G.pendingTurn){G.pendingTurn=false;G.turn++}
 const top=Math.max(...G.teams.map(t=>t.score));
 if(top>=G.target){if(G.turn%n===0||n===1){const w=G.teams.filter(t=>t.score===top);if(w.length===1)return nextBtn('לפסגה',()=>win(w[0]),TEAMS[w[0].id].the+' בפסגה');return nextBtn('מילה מכריעה',()=>{G.next={team:0,kind:'tie',tied:w.map(t=>t.id)};handover()},'שוויון בפסגה')}G.final=true}
 const ti=G.turn%n,t=G.teams[ti];G.next={team:ti,kind:t.mime?'mime':'normal'};
 const mm=events.find(e=>e.k==='mime');nextBtn(TEAMS[t.id].the+', תורכם',handover,G.final?'סיבוב אחרון':mm?TEAMS[mm.t.id].the+': הסיבוב הבא בלי מילים':'');
}
function nextBtn(label,fn,msg){const b=$('#b-next');b.textContent=label;b.style.visibility='';b.onclick=()=>{Snd.play('tap');Hap.play('tick');fn()};$('#cb-msg').textContent=msg||'';anim(b,[{transform:'translateY(30px)',opacity:0},{transform:'none',opacity:1}],{duration:260,easing:'cubic-bezier(.2,.9,.3,1.2)'})}

/* ---------- the winner ---------- */
function win(t){
 G.over=true;teamVars(t.id);$('#win-shp').innerHTML=shape(t.id,{stroke:'none'});$('#win-name').textContent=TEAMS[t.id].the+' בפסגה';
 const words=G.teams.reduce((s,x)=>s+x.words,0),best=Math.max(...G.teams.map(x=>x.best));
 $('#win-st').innerHTML=`<div><b class="num">${t.words}</b><small>מילים</small></div><div><b class="num">${t.best}</b><small>רצף שיא</small></div><div><b class="num">${t.rounds}</b><small>סיבובים</small></div>`;
 board.games++;board.words+=words;board.best=Math.max(board.best,best);board.last+=G.teams.reduce((s,x)=>s+x.last,0);board.skips=Math.max(board.skips,...G.teams.map(x=>x.skips));
 const lows=G.teams.filter(x=>x!==t),min=Math.min(...lows.map(x=>x.score));G.losers=lows.filter(x=>x.score===min).map(x=>x.id);
 board.nights.unshift({d:new Date().toISOString().slice(0,10),g:'explain',w:t.id,s:G.teams.map(x=>[x.id,x.score])});board.nights=board.nights.slice(0,20);store.set('board',board);
 go('win');lightTo(3,600);$('#b-forf').style.display=G.losers.length?'':'none';
 G.teams.forEach(x=>{x.shown=0});const cb=$('#cb-svg');$('#s-win').insertBefore(cb,$('#win-sign'));cb.style.transform=`translateY(${L.cableBg}px)`;
 const cls=$$('.cl');cls.forEach(c=>{c.setAttribute('fill','rgba(255,255,255,.28)')});cls.forEach((c,i)=>setTimeout(()=>{c.setAttribute('fill',TEAMS[t.id].c==='#14171B'?'#fff':TEAMS[t.id].c);c.setAttribute('r',2.8);c.style.filter='drop-shadow(0 0 3px #fff)'},FAST?0:300+i*22));
 Snd.play('win');Hap.play('rise');const cols=[TEAMS[t.id].c==='#14171B'?'#9AA7B5':TEAMS[t.id].c,'#fff','#FFD27A'];
 const top=LEGS[2].p[LEGS[2].p.length-1];setTimeout(()=>confetti(top[0],top[1]+L.cableBg,cols,70),FAST?0:900);setTimeout(()=>confetti(195,S.H*.5,cols,60),FAST?0:1400);
 anim($('#win-sign'),[{transform:'translateY(-120%) rotate(-4deg)'},{transform:'translateY(4%) rotate(1.5deg)',offset:.7},{transform:'none'}],{duration:620,delay:200,easing:'cubic-bezier(.2,.8,.3,1)',fill:'backwards'});
 anim($('#win-bot'),[{transform:'translateY(60px)',opacity:0},{transform:'none',opacity:1}],{duration:320,delay:1100,fill:'backwards'});
}
$('#b-again').onclick=()=>{Snd.play('tap');back();newGame()};
$('#b-board2').onclick=()=>{Snd.play('tap');back();go('board')};
$('#b-forf').onclick=()=>{Snd.play('tap');back();goForf(G.losers)};
function back(){$('#s-cable').insertBefore($('#cb-svg'),$('#s-cable').firstChild)}

/* ---------- the losers' sign ---------- */
let FF={n:0,re:true,text:''};
function goForf(ids){
 go('forf');lightTo(3,400);FF={re:true,ids};teamVars(ids&&ids.length===1?ids[0]:'all');
 $('#ff-who').innerHTML=ids&&ids.length?ids.map(id=>`<span class="shp">${shape(id)}</span>`).join('')+`<span>${ids.length===1?TEAMS[ids[0]].the:'המפסידים'}</span>`:'<span>השלט של המפסידים</span>';
 $('#b-ffre').style.visibility='';spin();
}
function spin(){
 const s=$('#ff-sign'),pool=forfeits.length?forfeits:NIGHT.forfeits;let i=0,n=FAST?4:18+Math.floor(rnd()*6);$('#b-ffdone').style.visibility=$('#b-ffre').style.visibility='hidden';
 const pick=Math.floor(rnd()*pool.length);
 const step=()=>{const last=i===n,idx=(pick-(n-i)+pool.length*40)%pool.length;s.textContent=pool[idx];FF.text=pool[idx];
  if(last){Snd.play('slam');Hap.play('slam');shake(5,300);anim(s,[{transform:'scale(1.22) rotate(-3deg)'},{transform:'scale(.97) rotate(1deg)',offset:.6},{transform:'none'}],{duration:320,easing:'cubic-bezier(.2,.8,.3,1)'});puff(195,S.top+300,18,'#fff');
   $('#b-ffdone').style.visibility='';if(FF.re)$('#b-ffre').style.visibility='';return}
  Snd.play('spin',i);if(i%2===0)Hap.play('tick');anim(s,[{transform:'rotateX(86deg)'},{transform:'none'}],{duration:Math.min(160,40+i*6),easing:'ease-out'});i++;setTimeout(step,FAST?20:55+Math.pow(i/n,2.6)*420)};step();
}
$('#b-ffre').onclick=()=>{FF.re=false;Snd.play('tap');spin()};
$('#b-ffdone').onclick=()=>{board.ff++;if(board.nights[0]&&!board.nights[0].ff)board.nights[0].ff=FF.text;store.set('board',board);Snd.play('pick');Hap.play('thump');toast('נרשם בלוח של הטיול');go('hub')};
function renderFF(){const l=$('#ff-list');l.innerHTML='';forfeits.forEach((f,i)=>{const d=document.createElement('div');d.className='fi';d.innerHTML=`<span></span><button aria-label="מחיקה">${ic('x')}</button>`;d.firstChild.textContent=f;d.lastChild.onclick=()=>{forfeits.splice(i,1);store.set('forfeits',forfeits);Snd.play('toggle');renderFF()};l.appendChild(d)})}
$('#ff-add').onclick=()=>{const v=$('#ff-new').value.trim();if(!v)return;forfeits.unshift(v);store.set('forfeits',forfeits);$('#ff-new').value='';Snd.play('pick');renderFF()};

/* ---------- the trip board ---------- */
function renderBoard(){
 lightTo(3,400);const p=$('#bd-page'),ex={hunter:['blue',7],caller:['red',4],lander:['green',2],freefall:['black',6],landlord:['blue',3],coffee:['red',2],owl:['green','01:40']};
 const mine={mouth:board.best,dictionary:board.words,skipper:board.skips,thief:board.last},lastW=board.nights[0]&&board.nights[0].w;
 let h=`<div class="cardg"><h3>תסביר · בטלפון הזה</h3><div class="rec"><div><b class="num">${board.games}</b><small>משחקים</small></div><div><b class="num">${board.words}</b><small>מילים</small></div><div><b class="num">${board.best}</b><small>רצף שיא</small></div></div></div><div class="cardg"><h3>התארים של הטיול</h3>`;
 NIGHT.titles.forEach(t=>{const real=t.game==='explain'&&mine[t.id]>0,e=ex[t.id]||['red',[9,41,5,3][['mouth','dictionary','skipper','thief'].indexOf(t.id)]],who=real?(lastW||'red'):e[0],n=real?mine[t.id]:e[1];
  h+=`<div class="tt"><div class="tg"><span class="shp">${shape(who)}</span></div><div><b>${t.name}</b><small>${t.line}${real?'':' · דוגמה'}</small></div><span class="n num">${n}</span></div>`});
 h+='</div>';if(board.nights.length){h+='<div class="cardg"><h3>הערבים</h3>';board.nights.slice(0,6).forEach(n=>{h+=`<div class="tt"><div class="tg"><span class="shp">${shape(n.w)}</span></div><div><b>${TEAMS[n.w].the} · <span class="num">${n.s.map(x=>x[1]).join(' : ')}</span></b><small><span class="num">${n.d.split('-').reverse().slice(0,2).join('.')}</span>${n.ff?' · '+n.ff:''}</small></div></div>`});h+='</div>'}
 p.innerHTML=h;p.scrollTop=0}

/* ---------- pause and interruptions ---------- */
function pause(away){if(S.scr==='fh'){if(F&&F.run){F.run=false;F.paused=true;fhMsg(`<h2>עצרנו</h2><button class="cta" id="fh-go">ממשיכים</button>`);$('#fh-go').onclick=()=>{$('#fh-msg').innerHTML='';F.paused=false;F.run=true;F.t0=performance.now();fhWord();requestAnimationFrame(fhTick)}}return}
 const plain=!R||!R.run;if(plain&&(away||!G||S.scr==='round'))return;PZ=plain;if(!plain){R.run=false;R.away=!!away;$('#signs').style.visibility='hidden'}$('#pz-h').textContent=plain?'תסביר':'עצרנו';$('#pz-k').textContent=away?'השעון חיכה. המילה הוחלפה.':'';$('#pz-k').style.display=away?'':'none';$('#ov-pause').classList.add('on');
 anim($('#ov-pause .sheet'),[{transform:'translateY(60%)'},{transform:'none'}],{duration:240,easing:'cubic-bezier(.2,.9,.3,1)'})}
$('#b-pause').onclick=()=>{Snd.play('tap');pause(false)};
let PZ=false;
$('#pz-go').onclick=()=>{$$('.ov').forEach(o=>o.classList.remove('on'));Snd.play('tap');if(PZ)return;$('#signs').style.visibility='';if(R.away){R.el.remove();nextWord()}R.run=true;R.t0=performance.now();requestAnimationFrame(tick)};
$('#pz-end').onclick=()=>{$$('.ov').forEach(o=>o.classList.remove('on'));$('#signs').style.visibility='';R=null;G=null;floodOff();go('hub')};
document.addEventListener('visibilitychange',()=>{if(document.hidden)pause(true)});
let wl=null;function wake(){try{navigator.wakeLock&&navigator.wakeLock.request('screen').then(l=>wl=l).catch(()=>{})}catch(e){}}function releaseWake(){try{wl&&wl.release();wl=null}catch(e){}}

/* ---------- on the forehead: landscape, the room explains ---------- */
let F=null,tilt={nz:0,ok:false,armed:true};
function onTilt(e){if(e.beta==null||e.gamma==null)return;tilt.ok=true;const b=e.beta*Math.PI/180,g=e.gamma*Math.PI/180;tilt.nz=Math.cos(b)*Math.cos(g);
 if(F&&F.run){if(tilt.armed&&tilt.nz<-.52){tilt.armed=false;fhHit(true)}else if(tilt.armed&&tilt.nz>.52){tilt.armed=false;fhHit(false)}else if(Math.abs(tilt.nz)<.28)tilt.armed=true}}
function fhOpen(){
 try{const D=window.DeviceOrientationEvent;if(D&&D.requestPermission)D.requestPermission().then(r=>{if(r==='granted')addEventListener('deviceorientation',onTilt)}).catch(()=>{});else addEventListener('deviceorientation',onTilt)}catch(e){}
 F={turn:(F&&F.turn||0),best:0};go('fh');setLight(1);fhPlace()}
function fhMsg(h){$('#fh-msg').innerHTML=h;$('#fh-word').textContent='';$('#fh-hint').innerHTML=''}
function fhPlace(){
 $('#fh-recap').style.display='none';$('#fh-n').textContent='';$('#fh-sc').style.visibility='hidden';$('#fh-bar').firstElementChild.style.transform='scaleX(1)';
 fhMsg(`<h2>על המצח</h2><svg id="fh-ring" viewBox="0 0 100 100" aria-hidden="true"><circle cx="50" cy="50" r="42" fill="none" stroke="rgba(255,255,255,.3)" stroke-width="8"/><circle id="fh-arc" cx="50" cy="50" r="42" fill="none" stroke="#fff" stroke-width="8" stroke-linecap="round" stroke-dasharray="264" stroke-dashoffset="264" transform="rotate(-90 50 50)"/></svg><button class="cta w" id="fh-ready">מוכנים</button>`);
 let held=0,last=performance.now(),done=false;const start=()=>{if(done)return;done=true;fhMsg('<div id="fh-cnt" class="num" style="font-size:210px;font-weight:800;line-height:1"></div>');countIn(fhStart,$('#fh-cnt'))};
 $('#fh-ready').onclick=()=>{Snd.unlock();start()};
 (function w(n){if(done||S.scr!=='fh'||!$('#fh-arc'))return;const dt=n-last;last=n;held=tilt.ok&&Math.abs(tilt.nz)<.25?held+dt:0;$('#fh-arc').setAttribute('stroke-dashoffset',264*(1-clamp(held/900,0,1)));if(held>=900){Hap.play('thump');return start()}requestAnimationFrame(w)})(last)}
function fhStart(){const T=FAST||cfg.clock;Object.assign(F,{T,left:T,words:[],ok:0,run:true,t0:performance.now(),sec:T,lock:0});$('#fh-msg').innerHTML='';$('#fh-cnt')&&($('#fh-cnt').style.display='none');$('#fh-sc').style.visibility='';$('#fh-ok').textContent='0';
 const r=cfg.left?['שמאל','ימין']:['ימין','שמאל'];$('#fh-hint').innerHTML=tilt.ok?`<span>${ic('down')}למטה: נכון</span><span>${ic('up')}למעלה: דלג</span>`:`<span>${ic('ok')}${r[0]}: נכון</span><span>${ic('skip')}${r[1]}: דלג</span>`;
 $('#fh-zok').style.cssText=cfg.left?'left:0':'right:0';$('#fh-zsk').style.cssText=cfg.left?'right:0':'left:0';wake();fhWord();requestAnimationFrame(fhTick)}
function fhWord(){const w=SHOT&&shotWord?shotWord():draw(cfg.packs);F.cur={w,res:null};const e=$('#fh-word');e.innerHTML=`<span>${w}</span>`;const box={w:(S.land?844:S.H)-80,h:262};fit(e.firstChild,box,150,40);anim(e,[{transform:'translateY(40px) scale(.9)',opacity:0},{transform:'none',opacity:1}],{duration:200,easing:'cubic-bezier(.2,.9,.3,1.2)'})}
function fhTick(n){if(!F||!F.run)return;const dt=Math.max(0,(n-F.t0)/1000);F.t0=n;F.left=Math.max(0,F.left-Math.min(dt,.25));$('#fh-bar').firstElementChild.style.transform=`scaleX(${F.left/F.T})`;const sec=Math.ceil(F.left);if(sec!==F.sec){F.sec=sec;$('#fh-n').textContent=sec;if(sec<=5&&sec>0){Snd.play('tick',sec);Hap.play('tick')}}
 if(F.left<=0){F.run=false;F.cur.res='skip';F.cur.free=true;F.words.push(F.cur);Snd.play('buzzer');Hap.play('slam');releaseWake();return setTimeout(fhRecap,FAST?50:1300)}requestAnimationFrame(fhTick)}
function fhHit(ok){if(!F||!F.run)return;const n=performance.now();if(n-F.lock<420)return;F.lock=n;F.cur.res=ok?'ok':'skip';F.words.push(F.cur);if(ok){F.ok++;$('#fh-ok').textContent=F.ok}
 Snd.play(ok?'fhok':'fhskip');Hap.play(ok?'thump':'double');const fl=$('#fh-flash');fl.style.background=ok?'#FFE7A6':'#16224F';fl.animate([{opacity:.95},{opacity:.95,offset:.5},{opacity:0}],{duration:cfg.calm?200:420});fhWord()}
$('#fh-zok').addEventListener('pointerdown',()=>fhHit(true));$('#fh-zsk').addEventListener('pointerdown',()=>fhHit(false));
function fhRecap(){const l=$('#fh-list');const draw_=()=>{l.innerHTML='';let s=0;F.words.forEach(w=>{if(w.res==='ok')s++;const b=document.createElement('button');b.className='rv'+(w.res==='skip'?' sk':'');b.innerHTML=`<span>${w.w}</span><em style="background:${w.res==='ok'?'#FFD27A;color:#3A2500':'var(--glass2)'}">${ic(w.res==='ok'?'ok':'skip')}</em>`;b.onclick=()=>{w.res=w.res==='ok'?'skip':'ok';Snd.play('toggle');draw_()};l.appendChild(b)});$('#fh-total').textContent=s;F.score=s};draw_();
 $('#fh-recap').style.display='block';$('#fh-word').textContent='';$('#fh-hint').innerHTML='';anim($('#fh-recap'),[{opacity:0},{opacity:1}],{duration:260})}
function fhSave(){board.fh=Math.max(board.fh,F.score||0);board.words+=F.score||0;store.set('board',board)}
$('#fh-next').onclick=()=>{fhSave();F.turn++;Snd.play('tap');fhPlace()};
$('#fh-end').onclick=()=>{fhSave();F=null;Snd.play('tap');go('setup')};
$('#fh-x').onclick=()=>{if(F)F.run=false;F=null;releaseWake();go('setup')};

/* ---------- boot ---------- */
for(let i=0;i<10;i++){const l=document.createElement('i');l.className='lan';$('#lans').appendChild(l)}
Snd.set(cfg.sound);Hap.set(cfg.hap);addEventListener('resize',layout);addEventListener('pointerdown',()=>Snd.unlock(),{once:true});
layout();setLight(2);go('hub');
window.T={S,cfg,get G(){return G},get R(){return R},get F(){return F},Snd,Hap,go,newGame,hitOk,hitSkip,pickWho,pause,fhHit,board,L:()=>L};
/*SHOTS*/
