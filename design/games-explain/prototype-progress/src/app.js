/* The explaining game: a design prototype of the real interaction (not the build). One phone, Hebrew, offline.
   The look is the evening games' own language (ink on cloth and paper). PACKS and NIGHT are inlined above by tools/build_proto.py. */
const NAME='אליאס';   /* the game's name, in one place (Pini, 3.12.2026); the store name is a legal gate */
const $=(q,e=document)=>e.querySelector(q),$$=(q,e=document)=>[...e.querySelectorAll(q)];
const Q=new URLSearchParams(location.search),SHOT=Q.get('shot'),FAST=+Q.get('fast')||0;
let rnd=Math.random;
if(Q.get('seed')||SHOT){let a=+(Q.get('seed')||7);rnd=()=>{a|=0;a=a+0x6D2B79F5|0;let t=Math.imul(a^a>>>15,1|a);t=t+Math.imul(t^t>>>7,61|t)^t;return((t^t>>>14)>>>0)/4294967296}}
const clamp=(v,a,b)=>Math.max(a,Math.min(b,v)),lerp=(a,b,t)=>a+(b-a)*t,sstep=(a,b,x)=>{const t=clamp((x-a)/(b-a),0,1);return t*t*(3-2*t)};
/* teams: the family's seat colours and shapes (a colour is never alone); c = on the cloth, p = printed on paper */
const TEAMS={orange:{name:'כתומים',the:'הכתומים',c:'#FF9A3D',p:'#C9610F',shape:'circ'},blue:{name:'כחולים',the:'הכחולים',c:'#62B5FF',p:'#2456C9',shape:'sq'},green:{name:'ירוקים',the:'הירוקים',c:'#55D694',p:'#17824F',shape:'pent'},violet:{name:'סגולים',the:'הסגולים',c:'#C9A8FF',p:'#6E46C8',shape:'dia'},all:{name:'מילה לכולם',the:'כולם',c:'#F7EFD9',p:'#1A1B25',shape:'all'}};
const ORDER=['orange','blue','green','violet'];
const SH={circ:'<circle cx="12" cy="12" r="9.5"/>',sq:'<rect x="3" y="3" width="18" height="18" rx="2.5"/>',pent:'<path d="M12 2l10 7.3-3.8 11.7H5.8L2 9.3z"/>',dia:'<path d="M12 1.8L22.2 12 12 22.2 1.8 12z"/>',all:'<circle cx="7" cy="7.5" r="4"/><rect x="13" y="3.5" width="8" height="8" rx="1"/><path d="M7 13.2l4.3 3.1-1.6 5H4.3l-1.6-5zM17 13.2l4.3 4.3-4.3 4.3-4.3-4.3z"/>'};
const shape=(id,fill)=>`<svg viewBox="0 0 24 24" width="100%" height="100%" aria-hidden="true" fill="${fill||TEAMS[id].c}" stroke-linejoin="round">${SH[TEAMS[id].shape]}</svg>`;
const ic=n=>`<svg aria-hidden="true"><use href="#i-${n}"/></svg>`;
const store={get(k,d){if(SHOT)return d;try{const v=localStorage.getItem('gx2.'+k);return v?JSON.parse(v):d}catch(e){return d}},set(k,v){if(SHOT)return;try{localStorage.setItem('gx2.'+k,JSON.stringify(v))}catch(e){}}};
const cfg=Object.assign({teams:['orange','blue'],packs:['general','ski','georgia','trip'],clock:60,look:'run',prog:'wheels',skip:'minus',target:30,mode:'pass',left:false,big:false,calm:false,sound:true,hap:true},store.get('cfg',{}));
if(matchMedia('(prefers-reduced-motion: reduce)').matches&&store.get('cfg',null)==null)cfg.calm=true;
if(Q.get('clock'))cfg.look=Q.get('clock');if(Q.get('prog'))cfg.prog=Q.get('prog');
const save=()=>store.set('cfg',cfg);
const board=Object.assign({games:0,words:0,best:0,fh:0,last:0,skips:0,ff:0,nights:[]},store.get('board',{}));
let forfeits=store.get('forfeits',null)||NIGHT.forfeits.slice();
const decks=store.get('decks',{});
const S={scr:'',H:844,scale:1,land:false,top:+(Q.get('top')||16)};
const LOOKS=[['run','הירידה'],['pass','הכרטיס'],['ball','כדור השלג']];
let G=null,R=null,L={},CK={};
const stage=$('#stage');

/* ---------- words: no repeat until a pack is used up ---------- */
const packOf=id=>PACKS.packs.find(p=>p.id===id),wordsOf=p=>p.words.concat(p.maybe);
function shuffle(n){const a=[...Array(n).keys()];for(let i=n-1;i>0;i--){const j=Math.floor(rnd()*(i+1));[a[i],a[j]]=[a[j],a[i]]}return a}
function draw(ids){const tot=ids.reduce((s,id)=>s+wordsOf(packOf(id)).length,0);let r=rnd()*tot,id=ids[0];for(const k of ids){r-=wordsOf(packOf(k)).length;if(r<0){id=k;break}}
 const ws=wordsOf(packOf(id));let d=decks[id];if(!d||d.i>=d.o.length||d.o.length!==ws.length)d=decks[id]={o:shuffle(ws.length),i:0};const w=ws[d.o[d.i++]];store.set('decks',decks);return w}
const leftIn=id=>{const d=decks[id],n=wordsOf(packOf(id)).length;return d&&d.o.length===n?n-d.i:n};

/* ---------- layout: a 390 wide stage; its height follows the phone ---------- */
function layout(){
 const vw=document.body.clientWidth||innerWidth,vh=document.body.clientHeight||innerHeight;S.land=S.scr==='fh'&&vw>vh;
 if(S.land){S.scale=Math.min(vw/844,vh/390);stage.classList.add('land');stage.style.height='390px';stage.style.top=((vh-390*S.scale)/2)+'px';$('#fh').style.cssText='width:844px;height:390px;transform:none'}
 else{stage.classList.remove('land');stage.style.top='0';if(vw/vh<390/640){S.scale=vw/390;S.H=clamp(Math.round(vh/S.scale),600,980)}else{S.scale=vh/844;S.H=844}
  stage.style.height=S.H+'px';$('#fh').style.cssText=`width:${S.H}px;height:390px;transform:translate(390px,0) rotate(90deg)`}
 stage.style.transform=`translateX(-50%) scale(${S.scale})`;stage.style.setProperty('--top',S.top+'px');stage.style.setProperty('--fs',cfg.big?1.2:1);
 stage.classList.toggle('lefty',cfg.left);stage.classList.toggle('calm',cfg.calm);stage.dataset.clock=cfg.look;
 const H=S.H,fx=$('#fx'),dpr=Math.min(devicePixelRatio||1,2);fx.width=390*dpr;fx.height=H*dpr;fx.style.width='390px';fx.style.height=H+'px';FX.dpr=dpr;
 const surfH=clamp(Math.round(H*.27),170,236),surfTop=H-16-surfH,skipTop=surfTop-12-52,CH=H<720?92:110,clockTop=S.top+56,cardTop=clockTop+CH+14,cardH=skipTop-14-cardTop;
 L={surfH,surfTop,skipTop,CH,clockTop,cardTop,cardH};
 $('#b-ok').style.height=surfH+'px';$('#b-skip').style.top=$('#streak').style.top=skipTop+'px';
 const c=$('#clock');c.style.top=clockTop+'px';c.style.height=CH+'px';const cs=$('#cards');cs.style.top=cardTop+'px';cs.style.height=cardH+'px';$('#kind').style.top=(cardTop-17)+'px';
 $$('.stack').forEach(s=>s.style.top=Math.round(H*.43)+'px');
 buildClock(R?R.T:FAST||cfg.clock);if(R)clockDraw(1-R.left/R.T,R.left);if(S.scr)lampFor(S.scr);
}
const LY={hub:.43,setup:.2,hand:.34,review:.2,route:.5,win:.34,forf:.34,board:.25,fh:.5};
function lampFor(n){stage.style.setProperty('--ly',(n==='round'?L.cardTop+L.cardH/2:Math.round(S.H*(LY[n]||.45)))+'px')}
const dim=v=>{$('#dim').style.opacity=v};
function swing(){if(cfg.calm)return;const l=$('#lamp');l.classList.remove('swing');void l.offsetWidth;l.classList.add('swing')}
$('#medal').innerHTML='<g fill="none" stroke="#F7EFD9" stroke-opacity=".34"><circle cx="165" cy="165" r="160" stroke-width="2"/><circle cx="165" cy="165" r="150" stroke-width="1.5" stroke-dasharray="2 7" stroke-linecap="round"/><circle cx="165" cy="165" r="118" stroke-width="2"/></g><g fill="#F7EFD9" fill-opacity=".2">'+[...Array(24)].map((_,i)=>`<ellipse cx="165" cy="31" rx="5.5" ry="13" transform="rotate(${i*15} 165 165)"/><circle cx="165" cy="56" r="2.6" transform="rotate(${i*15+7.5} 165 165)"/>`).join('')+'</g>';

/* ---------- particles (ink, paper, snow): one canvas, alive only while something moves ---------- */
const FX={ps:[],raf:0,dpr:1,last:0};
function fxLoop(n){const c=$('#fx'),x=c.getContext('2d'),dt=Math.min(.05,(n-FX.last)/1000);FX.last=n;x.setTransform(FX.dpr,0,0,FX.dpr,0,0);x.clearRect(0,0,390,S.H);
 FX.ps=FX.ps.filter(p=>{p.life-=dt;p.x+=p.vx*dt;p.y+=p.vy*dt;p.vy+=p.g*dt;p.vx*=.985;p.a=Math.min(1,p.life*2.2);if(p.life<=0||p.y>S.H+20)return false;x.globalAlpha=clamp(p.a,0,1);x.fillStyle=p.c;x.beginPath();x.arc(p.x,p.y,p.r,0,6.3);x.fill();return true});
 x.globalAlpha=1;FX.raf=FX.ps.length?requestAnimationFrame(fxLoop):0}
function ink(x,y,n,cols,o){if(cfg.calm)return;o=o||{};for(let i=0;i<n;i++){const a=o.up?-Math.PI/2+(rnd()-.5)*2.4:rnd()*6.3,v=(o.v||160)*(.35+rnd());FX.ps.push({x,y,vx:Math.cos(a)*v,vy:Math.sin(a)*v,g:o.g==null?260:o.g,r:(o.r||3.2)*(.4+rnd()),life:.5+rnd()*(o.life||.5),c:cols[i%cols.length],a:1})}
 if(!FX.raf){FX.last=performance.now();FX.raf=requestAnimationFrame(fxLoop)}}
const anim=(el,kf,o)=>{if(cfg.calm){const last=kf[kf.length-1];o=Object.assign({},o,{duration:Math.min(120,o.duration||120),easing:'linear',delay:Math.min(o.delay||0,200)});kf=[{opacity:kf[0].opacity!=null?kf[0].opacity:1,transform:last.transform||'none'},{opacity:last.opacity!=null?last.opacity:1,transform:last.transform||'none'}]}return el.animate(kf,o)};
function shake(px,ms){if(cfg.calm)return;stage.animate([0,1,-1,.7,-.6,.4,-.2,0].map(k=>({transform:`translateX(-50%) scale(${S.scale}) translate(${k*px}px,${-k*px*.4}px)`})),{duration:ms})}
/* a stamp lands: it comes down, and on the frame it lands the table answers */
function slam(el,o){o=o||{};const r=o.rot==null?-5:o.rot;el.style.transform=`rotate(${r}deg)`;el.style.opacity=1;const a=anim(el,[{transform:`translateY(-60px) scale(2.5) rotate(${r-9}deg)`,opacity:0},{transform:`scale(.94) rotate(${r}deg)`,opacity:1,offset:.82},{transform:`rotate(${r}deg)`,opacity:1}],{duration:o.ms||170,delay:o.delay||0,easing:'cubic-bezier(.6,0,.9,.4)',fill:'backwards'});
 setTimeout(()=>{const b=el.getBoundingClientRect(),s=stage.getBoundingClientRect();if(o.sound!==false)Snd.play(o.sound||'slam');Hap.play(o.hap||'slam');if(o.big!==false){shake(o.px||7,380);swing()}ink((b.left+b.width/2-s.left)/S.scale,(b.top+b.height/2-s.top)/S.scale,o.n||22,o.cols||['#F7EFD9',TEAMS[cur].c],{v:240})},(o.delay||0)+(cfg.calm?0:(o.ms||170)*.82));return a}
function toast(t){const e=$('#toast');e.textContent=t;e.classList.add('on');clearTimeout(toast.t);toast.t=setTimeout(()=>e.classList.remove('on'),1900)}
let cur='orange';
function teamVars(id){cur=id;stage.style.setProperty('--tc',TEAMS[id].c);stage.style.setProperty('--tp',TEAMS[id].p)}
function fit(el,box,max,min){let lo=min,hi=max;while(hi-lo>1){const m=(lo+hi)>>1;el.style.fontSize=m+'px';if(el.scrollWidth<=box.w&&el.offsetHeight<=box.h)lo=m;else hi=m}el.style.fontSize=lo+'px'}

/* ---------- screens ---------- */
function go(name){const prev=S.scr;S.scr=name;$$('.scr').forEach(s=>s.classList.toggle('on',s.id==='s-'+name));$('#fh').classList.toggle('on',name==='fh');
 if((prev==='fh')!==(name==='fh'))layout();lampFor(name);dim({setup:.3,hand:.5,review:.45,win:.55,forf:.45,board:.5,route:.25}[name]||0);
 $('#medal').style.opacity=name==='hub'||name==='round'||name==='route'?.5:.22;$('#flare').style.opacity=0;
 if(name==='hub')releaseWake();if(name==='setup')renderSetup();if(name==='board')renderBoard()}
$$('[data-name]').forEach(e=>e.textContent=NAME);
$$('[data-go]').forEach(b=>b.onclick=()=>{Snd.play('tap');go(b.dataset.go)});
$$('[data-sheet]').forEach(b=>b.onclick=()=>{Snd.play('tap');sheet(b.dataset.sheet)});
$$('[data-close]').forEach(b=>b.onclick=()=>{Snd.play('tap');b.closest('.ov').classList.remove('on');if(S.scr==='setup')renderSetup()});
function sheet(n){$$('.ov').forEach(o=>{if(o.id!=='ov-pause')o.classList.remove('on')});const o=$('#ov-'+n);o.classList.add('on');if(n==='packs')renderPacks();if(n==='set')renderSet();if(n==='ffed')renderFF();
 anim(o.firstElementChild,[{transform:'translateY(60%)',opacity:.4},{transform:'none',opacity:1}],{duration:300,easing:'cubic-bezier(.2,.8,.2,1)'})}
$('#t-explain').onclick=()=>{Snd.unlock();Snd.play('paper');go('setup')};
$('#t-board').onclick=()=>{Snd.play('tap');go('board')};
$('#t-forf').onclick=()=>{Snd.play('tap');goForf(null)};
$('#b-set').onclick=()=>{Snd.play('tap');sheet('set')};

/* setup */
function chipRow(el,opts,curv,cb){el.innerHTML='';opts.forEach(([v,t])=>{const b=document.createElement('button');b.className=(el.classList.contains('seg')?'':'chip')+(v===curv?' on':'');b.innerHTML=t;b.setAttribute('aria-pressed',v===curv);b.onclick=()=>{Snd.play('toggle');Hap.play('tick');cb(v);save();layout();renderSetup();lookRows()};el.appendChild(b)})}
function lookRows(){chipRow($('#ch-prog'),PROGS,cfg.prog,v=>cfg.prog=v);chipRow($('#ch-prog2'),PROGS,cfg.prog,v=>cfg.prog=v);chipRow($('#seg-look'),LOOKS,cfg.look,v=>cfg.look=v);chipRow($('#seg-look2'),LOOKS,cfg.look,v=>cfg.look=v)}
function renderSetup(){
 const fh=cfg.mode==='fh';$$('#seg-mode button').forEach(b=>b.classList.toggle('on',b.dataset.mode===cfg.mode));
 $('#rows-pass').style.display=$('#rows-pass2').style.display=$('#rows-pass3').style.display=fh?'none':'';
 const tm=$('#teams');tm.innerHTML='';ORDER.forEach(id=>{const b=document.createElement('button'),on=cfg.teams.includes(id);b.className='tm'+(on?' on':'');b.setAttribute('aria-label',TEAMS[id].name);b.setAttribute('aria-pressed',on);b.innerHTML=`<span class="shp">${shape(id)}</span>`;
  b.onclick=()=>{if(on&&cfg.teams.length===1)return toast('צריך לפחות קבוצה אחת');cfg.teams=on?cfg.teams.filter(t=>t!==id):ORDER.filter(t=>t===id||cfg.teams.includes(t));Snd.play(on?'toggle':'pick');Hap.play('thump');save();renderSetup()};tm.appendChild(b)});
 const pr=$('#pk-row');pr.innerHTML='';cfg.packs.forEach(id=>{const b=document.createElement('button');b.className='chip on';b.textContent=packOf(id).name;b.onclick=()=>sheet('packs');pr.appendChild(b)});
 const more=document.createElement('button');more.className='chip';more.textContent='עוד חבילות';more.onclick=()=>{Snd.play('paper');sheet('packs')};pr.appendChild(more);
 chipRow($('#ch-clock'),[30,45,60,90].map(v=>[v,`<span class="num">${v}</span>`]),cfg.clock,v=>cfg.clock=v);
 chipRow($('#ch-skip'),[['minus','<span class="num">−1</span>'],['three','3 חופשיים'],['free','חופשי']],cfg.skip,v=>cfg.skip=v);
 chipRow($('#ch-target'),[[15,'קצר'],[30,'רגיל'],[45,'ארוך']].map(([v,t])=>[v,`${t} · <span class="num">${v}</span>`]),cfg.target,v=>cfg.target=v);lookRows();
}
$$('#seg-mode button').forEach(b=>b.onclick=()=>{cfg.mode=b.dataset.mode;Snd.play('toggle');Hap.play('tick');save();renderSetup()});
function renderPacks(){const l=$('#pk-list');l.innerHTML='';PACKS.packs.forEach(p=>{const on=cfg.packs.includes(p.id),b=document.createElement('button');b.className='pk';b.setAttribute('aria-pressed',on);const n=wordsOf(p).length;
  b.innerHTML=`<div class="tx"><b>${p.name}</b><div class="ts">${p.taste.map(t=>`<i>${t}</i>`).join('')}</div><small><span class="num">${n}</span> מילים · נשארו <span class="num">${leftIn(p.id)}</span></small></div><span class="sw${on?' on':''}"></span>`;
  b.onclick=()=>{if(on&&cfg.packs.length===1)return toast('צריך לפחות חבילה אחת');cfg.packs=on?cfg.packs.filter(x=>x!==p.id):cfg.packs.concat(p.id);Snd.play('toggle');Hap.play('tick');save();renderPacks()};l.appendChild(b)});
 const f=PACKS.later,d=document.createElement('div');d.className='pk';d.style.opacity=.6;d.innerHTML=`<div class="tx"><b>${f.name}</b><div class="ts"><i>${f.example.word}</i>${f.example.forbidden.map(t=>`<i style="background:var(--soft);color:var(--cream);text-decoration:line-through">${t}</i>`).join('')}</div><small>בהמשך</small></div>`;l.appendChild(d)}
function renderSet(){const l=$('#set-list');l.innerHTML='';[['sound','צליל'],['hap','רטט'],['left','יד שמאל'],['big','טקסט גדול'],['calm','פחות תנועה']].forEach(([k,t])=>{const b=document.createElement('button');b.className='ln';b.setAttribute('role','switch');b.setAttribute('aria-checked',!!cfg[k]);b.innerHTML=`<span>${t}</span><i class="sw${cfg[k]?' on':''}"></i>`;
  b.onclick=()=>{cfg[k]=!cfg[k];Snd.set(cfg.sound);Hap.set(cfg.hap);Snd.play('toggle');Hap.play('tick');save();layout();renderSet()};l.appendChild(b)});
 const r=document.createElement('button');r.className='ln';r.innerHTML='<span>להתחיל את המילים מחדש</span>';r.onclick=()=>{for(const k in decks)delete decks[k];store.set('decks',decks);toast('כל המילים חזרו לחבילות')};l.appendChild(r)}

/* ---------- the three clocks: the run, the lift pass, the snowball. All read without a number; the last five seconds change character. ---------- */
function buildClock(T){
 const W=342,Hh=L.CH,u5=1-5/T,tc='var(--tc)';
 /* 1. the run: a skier carves down the slope; the last five seconds are a sprint through five slalom gates to the finish (40% of the course) */
 const N=240,pts=[],dl=Math.hypot(308,Hh-36),nx=(Hh-36)/dl,ny=308/dl,GZ=.6;
 for(let i=0;i<=N;i++){const u=i/N,phi=u<GZ?-(GZ-u)/GZ*8:(u-GZ)/.08,a=(u<GZ?12:10)*(1-sstep(.955,1,u))*Math.cos(Math.PI*phi);pts.push([324-308*u+nx*a,13+(Hh-36)*u+ny*a])}
 const len=[0];for(let i=1;i<pts.length;i++)len.push(len[i-1]+Math.hypot(pts[i][0]-pts[i-1][0],pts[i][1]-pts[i-1][1]));const LEN=len[N];
 const at=u=>{const f=clamp(u,0,1)*N,i=Math.min(N-1,Math.floor(f)),t=f-i;return[lerp(pts[i][0],pts[i+1][0],t),lerp(pts[i][1],pts[i+1][1],t),lerp(len[i],len[i+1],t)]};
 const d='M'+pts.map(p=>p[0].toFixed(1)+' '+p[1].toFixed(1)).join('L'),dz='M'+pts.slice(Math.round(N*GZ)).map(p=>p[0].toFixed(1)+' '+p[1].toFixed(1)).join('L');let g='';
 for(let s=5;s>=1;s--){const[x,y]=at(GZ+.08*(5-s)),up=s%2?1:-1;g+=`<g class="gate" data-s="${s}"><path d="M${x} ${y+up*8}v${up*15}" stroke="#F7EFD9" stroke-width="2.2" stroke-linecap="round"/><path d="M${x} ${y+up*23}l-11 ${-up*4} 11 ${-up*4}z" fill="${s%2?tc:'#F7EFD9'}"/></g>`}
 const e=at(1),st=at(0);
 $('#run-svg').setAttribute('viewBox',`0 0 ${W} ${Hh}`);$('#run-svg').innerHTML=`<path d="${d}" fill="none" stroke="#F7EFD9" stroke-opacity=".1" stroke-width="22" stroke-linecap="round" stroke-linejoin="round"/><path d="${dz}" fill="none" stroke="#FFC27A" stroke-opacity=".13" stroke-width="22" stroke-linecap="round" stroke-linejoin="round"/><path d="${d}" fill="none" stroke="#F7EFD9" stroke-opacity=".4" stroke-width="1.6" stroke-dasharray="1 6" stroke-linecap="round"/>
  <path id="run-done" d="${d}" fill="none" stroke="#F7EFD9" stroke-width="3" stroke-linecap="round" stroke-linejoin="round" stroke-dasharray="${LEN}" stroke-dashoffset="${LEN}"/><path id="run-hot" d="${d}" fill="none" stroke="#FFC27A" stroke-width="4" stroke-linecap="round" stroke-linejoin="round" stroke-dasharray="0 ${LEN}"/>${g}
  <path d="M${st[0]-10} ${st[1]-9}l10-9 10 9v10h-20z" fill="#F7EFD9"/><g id="run-fin"><path d="M${e[0]-2} ${e[1]-20}v32M${e[0]-2} ${e[1]-20}h-18v12h18" fill="none" stroke="#F7EFD9" stroke-width="2.4" stroke-linejoin="round"/><path d="M${e[0]-20} ${e[1]-20}h6v6h-6zM${e[0]-14} ${e[1]-14}h6v6h-6zM${e[0]-8} ${e[1]-20}h6v6h-6z" fill="#F7EFD9"/></g>
  <g id="run-sk"><circle r="12" fill="${tc}" fill-opacity=".32"/><circle r="7" fill="#FBF5E6" stroke="${tc}" stroke-width="3.4"/></g>`;
 /* 2. the lift pass: a box is punched every five seconds; the last box takes one punch a second; at the end the pass is torn */
 const n=Math.max(1,Math.round((T-5)/5));$('#pass-bx').innerHTML='<i><u></u></i>'.repeat(n);$$('#pass-fin b').forEach(b=>b.classList.remove('p'));$('#pass').classList.remove('hot');$('#pass').style.cssText='';
 /* 3. the snowball: it rolls down and grows; the last five seconds are the steep pitch at the end, where it swells; at the end it bursts */
 const A=[330,18],B=[128,Math.round(Hh*.44)],C=[20,Hh-8],seg=(p,q)=>{const l=Math.hypot(q[0]-p[0],q[1]-p[1]);return{p,q,n:[-(q[1]-p[1])/l,-(p[0]-q[0])/l]}};
 const s1=seg(A,B),s2=seg(B,C);
 $('#ball-svg').setAttribute('viewBox',`0 0 ${W} ${Hh}`);$('#ball-svg').innerHTML=`<path d="M${A}L${B}L${C}" fill="none" stroke="#F7EFD9" stroke-opacity=".55" stroke-width="2.4" stroke-dasharray="8 7" stroke-linecap="round" stroke-linejoin="round"/><path d="M${B}L${C}" stroke="#FFC27A" stroke-opacity=".5" stroke-width="2.4" stroke-dasharray="8 7" stroke-linecap="round"/><path id="ball-tr" d="M${A}L${A}" fill="none" stroke="#F7EFD9" stroke-opacity=".3" stroke-width="8" stroke-linecap="round" stroke-linejoin="round"/>
  ${[.3,.62,.9].map(f=>{const x=lerp(A[0],B[0],f),y=lerp(A[1],B[1],f)+7;return `<path d="M${x} ${y}l6 11h-12zM${x} ${y+7}l7 12h-14z" fill="#F7EFD9" fill-opacity=".3"/>`}).join('')}
  <g id="ball-g"><circle r="1" fill="#FBF5E6"/><path d="M-.5 -.35a.62 .62 0 0 1 .7 -.4M.2 .55a.62 .62 0 0 0 .5 -.5" fill="none" stroke="#1A1B25" stroke-opacity=".3" stroke-width=".1" stroke-linecap="round"/></g>`;
 const bn=[s1,s2,A,B,C];
 CK={T,u5,at,LEN,n,Hh,bn,GZ,punched:0,done:false};
}
function clockDraw(p,left){
 const T=CK.T,look=cfg.look;p=clamp(p,0,1);
 if(look==='run'){const u=p<CK.u5?CK.GZ*p/CK.u5:CK.GZ+(1-CK.GZ)*(p-CK.u5)/(1-CK.u5),[x,y,l]=CK.at(u),lz=CK.at(CK.GZ)[2];$('#run-sk').setAttribute('transform',`translate(${x.toFixed(1)} ${y.toFixed(1)})`);$('#run-done').setAttribute('stroke-dashoffset',CK.LEN-Math.min(l,lz));
  $('#run-hot').setAttribute('stroke-dasharray',l>lz?`0 ${lz} ${l-lz} ${CK.LEN}`:`0 ${CK.LEN}`);
  $$('#run-svg .gate').forEach(g=>g.setAttribute('opacity',left<+g.dataset.s?.32:1))}
 else if(look==='pass'){const el=T-left,k=Math.min(CK.n,Math.floor(el/5+1e-6));const bs=$$('#pass-bx i');bs.forEach((b,i)=>{b.classList.toggle('p',i<k);b.firstChild.style.transform=`scaleX(${i<k?0:i===k?(el-5*k)/5:0})`});
  if(k>CK.punched&&R&&R.run){Snd.play('punch');const b=bs[k-1].getBoundingClientRect(),s=stage.getBoundingClientRect();ink((b.left+b.width/2-s.left)/S.scale,(b.top+b.height/2-s.top)/S.scale,1,['#FBF5E6'],{v:20,g:500,r:8,life:.3})}CK.punched=k;
  const dn=left<=5?5-Math.ceil(left-1e-6):0;$$('#pass-fin b').forEach((b,i)=>b.classList.toggle('p',i<dn));$('#pass').classList.toggle('hot',left<=5)}
 else{const[s1,s2,A,B,C]=CK.bn,two=p>CK.u5,f=two?(p-CK.u5)/(1-CK.u5):p/CK.u5,sg=two?s2:s1,r=two?22+15*f:6+16*f,x=lerp(sg.p[0],sg.q[0],f),y=lerp(sg.p[1],sg.q[1],f),cx=x+sg.n[0]*r,cy=y+sg.n[1]*r;
  $('#ball-g').setAttribute('transform',`translate(${cx.toFixed(1)} ${cy.toFixed(1)}) rotate(${(-p*CK.T*56)%360}) scale(${r.toFixed(2)})`);$('#ball-tr').setAttribute('d',two?`M${A}L${B}L${x} ${y}`:`M${A}L${x} ${y}`);$('#ball-g').style.opacity=CK.done?0:1}
}
function clockTick(sec){ /* each of the last five seconds */
 if(cfg.calm)return;const look=cfg.look,el=look==='run'?$('#run-sk'):look==='pass'?$('#pass'):$('#ball-svg');
 if(look==='pass')el.animate([{transform:'rotate(-2deg) translateY(0)'},{transform:'rotate(-3.4deg) translateY(3px)'},{transform:'rotate(-2deg)'}],{duration:240});
 else if(look==='ball')el.animate([{transform:'translate(0,0)'},{transform:'translate(-2px,3px)'},{transform:'translate(2px,-1px)'},{transform:'none'}],{duration:300});
 else $('#clock').animate([{transform:'translateY(0)'},{transform:'translateY(3px)'},{transform:'none'}],{duration:220})}
function clockEnd(){
 CK.done=true;const look=cfg.look,s=stage.getBoundingClientRect(),c=$('#clock').getBoundingClientRect(),ox=(c.left-s.left)/S.scale,oy=(c.top-s.top)/S.scale;
 if(look==='run'){const[x,y]=CK.at(1);ink(ox+x-10,oy+y-8,18,['#F7EFD9',TEAMS[cur].c,'#FFC27A'],{up:1,v:200});if(!cfg.calm)$('#run-fin').animate([{transform:'translateY(0)'},{transform:'translateY(-7px)'},{transform:'none'}],{duration:380,easing:'ease-out'})}
 else if(look==='pass'){Snd.play('rip');const p=$('#pass');anim(p,[{transform:'rotate(-2deg)',opacity:1},{transform:'translateY(150px) rotate(-16deg)',opacity:0}],{duration:420,easing:'cubic-bezier(.6,0,.9,.4)',fill:'forwards'})}
 else{Snd.play('burst');$('#ball-g').style.opacity=0;ink(ox+44,oy+CK.Hh-36,54,['#fff','#FBF5E6'],{v:330,g:420,r:5,life:.7});
  if(R&&R.el)[[10,64],[96,92],[214,58],[286,40]].forEach(([l,w])=>{const d=document.createElement('i');d.className='lump';d.style.left=l+'px';d.style.width=w+'px';R.el.appendChild(d);anim(d,[{transform:'translateY(-30px) scale(.4)',opacity:0},{transform:'none',opacity:1}],{duration:220,easing:'cubic-bezier(.2,1.25,.35,1)'})})}
}

/* ---------- the game ---------- */
$('#b-start').onclick=()=>{Snd.unlock();Hap.play('thump');if(cfg.mode==='fh')return fhOpen();newGame()};
function newGame(){G={teams:cfg.teams.map(id=>({id,score:0,best:0,words:0,rounds:0,st:0,mime:false,last:0,skips:0})),turn:0,target:cfg.target,next:{team:0,kind:'normal'},final:false,over:false};handover()}
const nameOf=d=>d.kind==='open'?'מילה לכולם':d.kind==='tie'?'מילה מכריעה':TEAMS[G.teams[d.team].id].name;
function handover(){
 const d=G.next,open=d.kind==='open'||d.kind==='tie',tid=open?'all':G.teams[d.team].id;teamVars(tid);
 $('#hd-st').innerHTML=`<span class="stamp big rough ${open?'fill':'team'}" style="font-size:${open?44:58}px;opacity:0">${open?'':`<span class="shp">${shape(tid,'#1A1B25')}</span>`}${nameOf(d)}</span>`;
 $('#hd-k').textContent=d.kind==='open'?`מסבירים ${TEAMS[G.teams[d.team].id].the} · מי שמנחש +2`:d.kind==='tie'?'מסביר: הכי צעיר בשולחן':d.kind==='mime'?'בלי מילים · כל מילה 2':'הטלפון למסביר';
 $('#hd-rd').textContent=G.final?'סיבוב אחרון':'סיבוב '+(Math.floor(G.turn/G.teams.length)+1);
 go('hand');slam($('#hd-st').firstChild,{rot:-4,delay:160,sound:'arrive'});
 anim($('#hd-k'),[{opacity:0},{opacity:1}],{duration:260,delay:420,fill:'backwards'});
 anim($('#b-ready'),[{transform:'translateY(40px)',opacity:0},{transform:'none',opacity:1}],{duration:300,delay:480,easing:'cubic-bezier(.2,1.25,.35,1)',fill:'backwards'});
}
$('#b-menu').onclick=()=>{Snd.play('tap');pause(false)};
$('#b-ready').onclick=()=>{Snd.unlock();$('#hd-st').style.visibility=$('#hd-k').style.visibility='hidden';countIn(()=>{$('#hd-st').style.visibility=$('#hd-k').style.visibility='';startRound()})};
function countIn(done,host){const c=host||$('#count'),b=c.querySelector('b')||c;c.style.display='flex';$('#b-ready').style.visibility='hidden';let n=3;const step=()=>{if(n===0){c.style.display='none';$('#b-ready').style.visibility='';return done()}
  b.textContent=n;Snd.play('count',n);Hap.play('tick');anim(b,[{transform:'scale(1.8)',opacity:0},{transform:'scale(.96)',opacity:1,offset:.22},{transform:'scale(1)',opacity:1,offset:.8},{transform:'scale(.9)',opacity:0}],{duration:FAST?140:640});n--;setTimeout(step,FAST?150:650)};step()}

function startRound(){
 const d=G.next,t=G.teams[d.team],T=FAST||(d.kind==='open'||d.kind==='tie'?30:d.kind==='mime'?45:cfg.clock);
 R={d,team:d.team,kind:d.kind,T,left:T,words:[],cur:null,streak:0,best:0,ok:0,sk:0,free:3,run:false,lastTap:0,sec:Math.ceil(T),who:false};
 const s=$('#s-round');s.classList.remove('open');$('#cards').innerHTML='';
 const open=d.kind==='open'||d.kind==='tie',tid=open?'all':t.id;teamVars(tid);
 $('#r-team').innerHTML=`<span class="shp">${open?ic('all'):shape(tid)}</span><span>${nameOf(d)}</span>`;
 const k=$('#kind');k.style.display=d.kind==='mime'?'':'none';k.innerHTML=ic('mute')+'בלי מילים · כל מילה 2';
 $('#ok-t').textContent=open?'ניחשו':'נכון';$('#b-skip').querySelector('span').textContent=open?'מילה אחרת':'דלג';
 $('#c-ok').textContent=$('#c-sk').textContent='0';$('.cnt').style.visibility=open?'hidden':'';skipCost();pile(0);
 buildClock(T);go('round');clockDraw(0,T);nextWord(true);R.run=true;R.t0=performance.now();wake();requestAnimationFrame(tick);
}
function skipCost(){const open=R.kind==='open'||R.kind==='tie',c=open?0:cfg.skip==='minus'?1:cfg.skip==='free'?0:(R.free>0?0:1);$('#sk-cost').textContent=c?'−1':(cfg.skip==='three'&&!open?R.free+' חופשיים':'');return c}
function pile(n){const p=$('#pile'),m=Math.min(n,6);p.innerHTML='';for(let i=0;i<m;i++){const c=document.createElement('i');c.style.left=(38-i*7)+'px';c.style.transform=`rotate(${((i*37)%11)-5}deg)`;p.appendChild(c)}
 $('#streak').style.opacity=n?1:0;$('#st-n').parentNode.style.visibility=n>=3?'':'hidden';$('#st-n').textContent=n;$('#flare').style.opacity=Math.min(1,n/8)}
function nextWord(first){
 const ids=R.kind==='mime'?['verbs']:(R.kind==='open'&&G.teams[R.team].st>=2?['hard']:cfg.packs),w=SHOT&&shotWord?shotWord():draw(ids),tilt=(rnd()*2.4-1.2).toFixed(2);
 R.cur={w,res:null,cost:0,by:null};
 const e=document.createElement('div');e.className='wcard';e.style.transform=`rotate(${tilt}deg)`;e.dataset.tilt=tilt;e.innerHTML=`<span class="word">${w}</span><i class="okst">${ic('ok')}</i>`;
 $('#cards').appendChild(e);fit(e.querySelector('.word'),{w:303,h:L.cardH-52},84,22);R.el=e;
 anim(e,[{transform:`translate(440px,-30px) rotate(${+tilt+16}deg)`},{transform:`translate(-6px,2px) rotate(${+tilt-1.5}deg)`,offset:.72},{transform:`rotate(${tilt}deg)`}],{duration:first?380:300,easing:'cubic-bezier(.2,.8,.2,1)'});
 Snd.play('paper');
}
function tick(now){
 if(!R||!R.run)return;const dt=Math.max(0,(now-R.t0)/1000);R.t0=now;R.left=Math.max(0,R.left-Math.min(dt,.25));const p=clamp(1-R.left/R.T,0,1);
 clockDraw(p,R.left);
 const sec=Math.ceil(R.left);if(sec!==R.sec){R.sec=sec;if(sec<=5&&sec>0){Snd.play('tick',sec);Hap.play('tick');clockTick(sec)}}
 if(R.left<=0)return timeUp();requestAnimationFrame(tick)}
$('#b-ok').addEventListener('pointerdown',ev=>{ev.preventDefault();hitOk(ev)});
$('#b-skip').addEventListener('pointerdown',ev=>{ev.preventDefault();hitSkip()});
function stampOn(e){const s=e.querySelector('.okst');s.style.opacity=1;anim(s,[{transform:'scale(2.8) rotate(-22deg)',opacity:0},{transform:'scale(.92) rotate(-9deg)',opacity:1,offset:.8},{transform:'scale(1) rotate(-9deg)',opacity:1}],{duration:120,easing:'cubic-bezier(.6,0,.9,.4)'})}
function hitOk(ev){
 if(!R||!R.run)return;const now=performance.now();if(now-R.lastTap<260)return;R.lastTap=now;
 const b=$('#b-ok'),r=b.getBoundingClientRect(),i=b.querySelector('i');if(ev&&ev.clientX!=null){i.style.left=((ev.clientX-r.left)/S.scale)+'px';i.style.top=((ev.clientY-r.top)/S.scale)+'px'}else{i.style.left='50%';i.style.top='50%'}
 anim(i,[{transform:'scale(.4)',opacity:.7},{transform:'scale(11)',opacity:0}],{duration:420,easing:'ease-out'});
 if(R.kind==='open'||R.kind==='tie'){R.run=false;R.cur.res='last';R.words.push(R.cur);stampOn(R.el);Snd.play('ok',3);Hap.play('thump');return openWho()}
 R.cur.res='ok';R.words.push(R.cur);R.ok++;R.streak++;R.best=Math.max(R.best,R.streak);$('#c-ok').textContent=R.ok;
 Snd.play('ok',R.streak);Hap.play('thump');const e=R.el,n=R.streak;stampOn(e);
 const pr=$('#pile').getBoundingClientRect(),cr=$('#cards').getBoundingClientRect(),dx=(pr.left+pr.width/2-cr.left-cr.width/2)/S.scale,dy=(pr.top+pr.height/2-cr.top-cr.height/2)/S.scale;
 ink(cfg.left?296:72,L.cardTop+L.cardH-56,9,[TEAMS[cur].p,'#FBF5E6'],{v:120});
 anim(e,[{transform:`rotate(${e.dataset.tilt}deg)`,opacity:1},{transform:`translateY(4px) rotate(${e.dataset.tilt}deg)`,opacity:1,offset:.34},{transform:`translate(${dx}px,${dy}px) scale(.07) rotate(8deg)`,opacity:.8}],{duration:330,easing:'cubic-bezier(.5,0,.7,.4)',fill:'forwards'}).onfinish=()=>{e.remove();if(R&&R.streak>=n)pile(R.streak)};
 if(n===1)$('#streak').style.opacity=1;if(n===3||n===5||n===8)Snd.play('streak');
 nextWord();
}
function hitSkip(){
 if(!R||!R.run)return;const now=performance.now();if(now-R.lastTap<260)return;R.lastTap=now;const e=R.el,open=R.kind==='open'||R.kind==='tie',cost=skipCost();
 if(!open){R.cur.res='skip';R.cur.cost=cost;R.words.push(R.cur);R.sk++;if(cfg.skip==='three'&&R.free>0)R.free--;R.streak=0;$('#c-sk').textContent=R.sk;pile(0);skipCost()}
 Snd.play('skip',cost);Hap.play(cost?'double':'tick');
 anim(e,[{transform:`rotate(${e.dataset.tilt}deg)`,opacity:1},{transform:'translate(-470px,26px) rotate(-17deg)',opacity:.5}],{duration:300,easing:'cubic-bezier(.6,0,.9,.4)',fill:'forwards'}).onfinish=()=>e.remove();
 if(cost){const c=$('#c-sk');anim(c,[{transform:'scale(1.7)'},{transform:'scale(1)'}],{duration:300})}
 nextWord();
}
function timeUp(){
 R.run=false;R.left=0;clockDraw(1,0);clockEnd();Snd.play('buzzer');Hap.play('slam');shake(7,460);swing();dim(.3);$('#flare').style.opacity=0;releaseWake();
 R.cur.res='last';R.words.push(R.cur);openWho();
}
function openWho(){
 R.who=true;const s=$('#s-round'),g=$('#who-g');g.innerHTML='';const tie=R.kind==='tie',ids=G.teams.filter(t=>!tie||R.d.tied.includes(t.id)).map(t=>t.id);
 $('#who-h').textContent=ids.length===1?'ניחשתם?':'מי ניחש?';$('#who-none').textContent=ids.length===1?'לא':'אף אחד';g.style.gridTemplateColumns=ids.length===1||ids.length===3?'1fr':'';
 ids.forEach(id=>{const b=document.createElement('button');b.className='wb';b.style.background=TEAMS[id].c;b.innerHTML=`<span class="shp">${shape(id,'#1A1B25')}</span>${ids.length===1?'כן':TEAMS[id].name}`;b.onclick=()=>pickWho(id);g.appendChild(b)});
 s.classList.add('open');anim($('#who'),[{transform:'translateY(120px)',opacity:0},{transform:'none',opacity:1}],{duration:340,delay:R.kind==='normal'||R.kind==='mime'?520:0,easing:'cubic-bezier(.2,1.25,.35,1)',fill:'backwards'});
}
$('#who-none').onclick=()=>pickWho(null);
function pickWho(id){if(!R||!R.who)return;R.who=false;R.cur.by=id;Snd.play(id?'pick':'toggle');Hap.play(id?'thump':'tick');if(id&&R.el){stage.style.setProperty('--tp',TEAMS[id].p);stampOn(R.el)}
 if(R.kind==='open'||R.kind==='tie'){const pts=R.kind==='open'?2:1,moves=[];if(id){const t=G.teams.find(t=>t.id===id);moves.push({t,from:t.score,to:t.score+pts});t.score+=pts;t.last++}return setTimeout(()=>route(moves),id?420:160)}
 setTimeout(review,id?420:160)}

/* the review: tap a word to fix a mis-tap */
function roundSum(){let free=3,d=0;const mult=R.kind==='mime'?2:1,me=G.teams[R.team].id;R.words.forEach(w=>{if(w.res==='ok')d+=mult;else if(w.res==='skip'){const c=cfg.skip==='minus'?1:cfg.skip==='free'?0:(free-->0?0:1);w.cost=c;d-=c}else if(w.res==='last'&&w.by===me)d+=mult});return d}
function review(){
 const t=G.teams[R.team];teamVars(t.id);$('#rv-shp').innerHTML=shape(t.id);$('#rv-name').textContent=TEAMS[t.id].name;go('review');drawReview();
 anim($('#s-review .sheet'),[{transform:'translateY(40%)',opacity:.3},{transform:'none',opacity:1}],{duration:320,easing:'cubic-bezier(.2,.8,.2,1)'});
 $$('#rv-l .rv').forEach((r,i)=>anim(r,[{opacity:0,transform:'translateX(-18px)'},{opacity:1,transform:'none'}],{duration:200,delay:120+i*45,fill:'backwards'}));
}
function drawReview(){const l=$('#rv-l');l.innerHTML='';const d=roundSum();$('#rv-t').textContent=(d>0?'+':d<0?'−':'')+Math.abs(d);
 R.words.forEach(w=>{const b=document.createElement('button');b.className='rv'+(w.res==='skip'?' sk':'');let em;
  if(w.res==='ok')em=`<em style="background:var(--tc)">${ic('ok')}</em>`;
  else if(w.res==='skip')em=`<em class="q">${ic('skip')}${w.cost?'<span class="num">−1</span>':''}</em>`;
  else em=w.by?`<em style="background:${TEAMS[w.by].c}"><span class="shp" style="width:14px;height:14px">${shape(w.by,'#1A1B25')}</span>${ic('ok')}</em>`:`<em class="q">אף אחד</em>`;
  b.innerHTML=`<span>${w.w}</span>${em}`;b.setAttribute('aria-label',w.w+', '+(w.res==='ok'?'נכון':w.res==='skip'?'דילוג':w.by?'ניחשו '+TEAMS[w.by].the:'אף אחד לא ניחש'));
  b.onclick=()=>{if(w.res==='last'){const ids=[null].concat(G.teams.map(t=>t.id));w.by=ids[(ids.indexOf(w.by)+1)%ids.length]}else w.res=w.res==='ok'?'skip':'ok';Snd.play('toggle');Hap.play('tick');drawReview()};l.appendChild(b)})}
$('#b-toroute').onclick=()=>{const t=G.teams[R.team],d=roundSum(),moves=[],me=t.id,to=Math.max(0,t.score+d);moves.push({t,from:t.score,to});t.score=to;t.rounds++;
 const oks=R.words.filter(w=>w.res==='ok').length,sks=R.words.filter(w=>w.res==='skip').length;t.words+=oks;t.best=Math.max(t.best,R.best);t.skips=Math.max(t.skips,sks);
 const lw=R.words.find(w=>w.res==='last');if(lw&&lw.by&&lw.by!==me){const o=G.teams.find(x=>x.id===lw.by);moves.push({t:o,from:o.score,to:o.score+1});o.score++;o.last++}else if(lw&&lw.by===me)t.last++;
 Snd.play('tap');route(moves)};

/* ---------- the route: a stitched line from the village to the summit, a token per team ---------- */
const OFF=[[-13,3],[13,3],[-27,-9],[27,-9]];
function rpt(u){u=clamp(u,0,1);return[195+118*Math.cos(Math.PI*2.5*u)*(1-.25*u),lerp(S.H-178,S.top+140,u)]}
function buildRoute(){
 const N=90,d='M'+[...Array(N+1)].map((_,i)=>rpt(i/N).map(v=>v.toFixed(1)).join(' ')).join('L'),a=rpt(0),s1=rpt(1/3),s2=rpt(2/3),e=rpt(1);let len=0;for(let i=1;i<=N;i++){const p=rpt(i/N),q=rpt((i-1)/N);len+=Math.hypot(p[0]-q[0],p[1]-q[1])}
 $('#rt-svg').setAttribute('viewBox',`0 0 390 ${S.H}`);
 $('#rt-svg').innerHTML=`<path d="${d}" fill="none" stroke="#050818" stroke-opacity=".35" stroke-width="9" stroke-linecap="round"/><path d="${d}" fill="none" stroke="#F7EFD9" stroke-opacity=".5" stroke-width="2.4" stroke-dasharray="9 8" stroke-linecap="round"/><path id="rt-done" d="${d}" fill="none" stroke="#F7EFD9" stroke-width="3.4" stroke-linecap="round" stroke-dasharray="${len}" stroke-dashoffset="${len}" data-len="${len}"/>
  ${[s1,s2].map(p=>`<circle cx="${p[0]}" cy="${p[1]}" r="11" fill="#0F1A49" stroke="#F7EFD9" stroke-width="2.4"/>`).join('')}
  <path d="M${a[0]-12} ${a[1]+4}l12-11 12 11v12h-24z" fill="#F7EFD9"/><path d="M${e[0]-22} ${e[1]+8}l22-34 22 34z" fill="#F7EFD9"/><path d="M${e[0]-8.5} ${e[1]-13}l8.5-13 8.5 13-4.5-3-4 4-4-4z" fill="#1A2A6C"/>`;
 $('#rt-lab').innerHTML=`<div class="bub" style="left:${s1[0]+84}px;top:${s1[1]}px">${ic('all')}מילה לכולם</div><div class="bub" style="left:${s2[0]-82}px;top:${s2[1]}px">${ic('mute')}בלי מילים</div>`;
 const tk=$('#toks');tk.innerHTML='';G.teams.forEach(t=>{const c=document.createElement('div');c.className='tok';c.style.background=TEAMS[t.id].c;c.innerHTML=shape(t.id,'#1A1B25');t.tok=c;t.shown=0;tk.appendChild(c)});
 const tp=$('#rt-top');tp.innerHTML='';G.teams.forEach(t=>{const el=document.createElement('div');el.className='sc';el.innerHTML=`<span class="shp">${shape(t.id)}</span><span class="num n"></span><small class="num">/${G.target}</small>`;t.sc=el;tp.appendChild(el)});
}
function tokPut(t,score){if(useProg())return PG.put(t,score);return tokPutOld(t,score)}
function tokPutOld(t,score){const i=G.teams.indexOf(t),[x,y]=rpt(score/G.target);t.tok.style.transform=`translate(${x+OFF[i][0]}px,${y+OFF[i][1]}px)`;t.sc.querySelector('.n').textContent=Math.round(score);t.shown=score;
 const lead=clamp(Math.max(...G.teams.map(q=>q.shown||0))/G.target,0,1),dn=$('#rt-done');dn.setAttribute('stroke-dashoffset',dn.dataset.len*(1-lead))}
function route(moves){
 LM=moves;RP++;teamVars('all');go('route');rbuild();G.teams.forEach(t=>{const m=moves.find(m=>m.t===t);tokPut(t,m?m.from:t.score)});if(useProg())PG.init();$('#b-next').style.visibility='hidden';$('#rt-msg').textContent='';
 const s1=Math.ceil(G.target/3),s2=Math.ceil(G.target*2/3);let events=[],i=0;
 const run=()=>{if(i>=moves.length)return setTimeout(()=>afterRoute(events),useProg()?PG.settle()+200:200);const m=moves[i++],n=Math.abs(m.to-m.from);if(!n)return run();
  const dur=FAST?120:300+n*170,t0=performance.now();let lastInt=m.from;if(m.to<m.from)Snd.play('back');m.t.sc.classList.add('hit');m.t.tok.style.zIndex=2;
  (function f(now){const k=clamp((now-t0)/dur,0,1),e=cfg.calm?(k<1?0:1):k*k*(3-2*k),v=lerp(m.from,m.to,e);tokPut(m.t,v);const r=m.to>m.from?Math.floor(v):Math.ceil(v);if(r!==lastInt){lastInt=r;Snd.play(stepSnd(),r);Hap.play('tick')}
   if(k<1)return requestAnimationFrame(f);tokPut(m.t,m.to);m.t.sc.classList.remove('hit');m.t.tok.style.zIndex='';Snd.play('clunk');Hap.play('thump');let ev=null;
   if(m.to>m.from){if(m.t.st<1&&m.to>=s1&&m.to<G.target){m.t.st=1;ev={k:'open',t:m.t};events.push(ev)}if(m.t.st<2&&m.to>=s2&&m.to<G.target){m.t.st=2;m.t.mime=true;ev={k:'mime',t:m.t};events.push(ev)}}
   if(ev){Snd.play('station');const[x,y]=useProg()?PG.pos(m.t):rpt(m.to/G.target);ink(x,y,16,['#FFC27A','#F7EFD9'],{v:150})}
   setTimeout(run,FAST?30:260)})(t0)};
 setTimeout(run,FAST?60:480);
}
function afterRoute(events){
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
function nextBtn(label,fn,msg){const b=$('#b-next');b.textContent=label;b.style.visibility='';b.onclick=()=>{Snd.play('tap');Hap.play('tick');fn()};$('#rt-msg').textContent=msg||'';anim(b,[{transform:'translateY(30px)',opacity:0},{transform:'none',opacity:1}],{duration:260,easing:'cubic-bezier(.2,1.25,.35,1)'})}

/* ---------- the winner: the team's stamp ---------- */
function win(t){
 G.over=true;teamVars(t.id);$('#win-st').innerHTML=`<span class="stamp big rough team" style="font-size:58px;opacity:0"><span class="shp">${shape(t.id,'#1A1B25')}</span>${TEAMS[t.id].the}</span>`;
 const words=G.teams.reduce((s,x)=>s+x.words,0),best=Math.max(...G.teams.map(x=>x.best));
 $('#win-card').innerHTML=`<div><b class="num">${t.words}</b><small>מילים</small></div><div><b class="num">${t.best}</b><small>רצף שיא</small></div><div><b class="num">${t.rounds}</b><small>סיבובים</small></div>`;
 board.games++;board.words+=words;board.best=Math.max(board.best,best);board.last+=G.teams.reduce((s,x)=>s+x.last,0);board.skips=Math.max(board.skips,...G.teams.map(x=>x.skips));
 const lows=G.teams.filter(x=>x!==t),min=Math.min(...lows.map(x=>x.score));G.losers=lows.filter(x=>x.score===min).map(x=>x.id);
 board.nights.unshift({d:new Date().toISOString().slice(0,10),g:'explain',w:t.id,s:G.teams.map(x=>[x.id,x.score])});board.nights=board.nights.slice(0,20);store.set('board',board);
 go('win');$('#b-forf').style.display=G.losers.length?'':'none';
 slam($('#win-st').firstChild,{rot:-5,delay:FAST?0:260,sound:'win',hap:'rise',n:60,px:9,cols:[TEAMS[t.id].c,'#F7EFD9','#FFC27A']});
 anim($('#win-k'),[{opacity:0},{opacity:1}],{duration:260,delay:620,fill:'backwards'});
 anim($('#win-card'),[{transform:'translateY(50px) rotate(6deg)',opacity:0},{transform:'rotate(1.2deg)',opacity:1}],{duration:340,delay:760,easing:'cubic-bezier(.2,1.25,.35,1)',fill:'backwards'});
 anim($('#win-bot'),[{transform:'translateY(60px)',opacity:0},{transform:'none',opacity:1}],{duration:320,delay:1050,fill:'backwards'});
}
$('#b-again').onclick=()=>{Snd.play('tap');newGame()};
$('#b-board2').onclick=()=>{Snd.play('tap');go('board')};
$('#b-forf').onclick=()=>{Snd.play('tap');goForf(G.losers)};

/* ---------- the end of the night: the losers' card is drawn and sealed ---------- */
let FF={re:true,text:''};
function goForf(ids){
 go('forf');FF={re:true,ids};teamVars(ids&&ids.length===1?ids[0]:'all');
 $('#ff-who').innerHTML=ids&&ids.length?ids.map(id=>`<span class="shp">${shape(id)}</span>`).join('')+`<span>${ids.length===1?TEAMS[ids[0]].the:'המפסידים'}</span>`:'<span>משימה למפסידים</span>';
 spin();
}
function spin(){
 const s=$('#ff-card'),seal=$('#ff-seal'),pool=forfeits.length?forfeits:NIGHT.forfeits;let i=0,n=FAST?4:16+Math.floor(rnd()*6);$('#b-ffdone').style.visibility=$('#b-ffre').style.visibility='hidden';seal.style.opacity=0;
 const pick=Math.floor(rnd()*pool.length);
 const step=()=>{const last=i===n,idx=(pick-(n-i)+pool.length*40)%pool.length;s.textContent=pool[idx];FF.text=pool[idx];
  if(last){Snd.play('clunk');anim(s,[{transform:'scale(1.12) rotate(-3deg)'},{transform:'scale(.98) rotate(1deg)',offset:.6},{transform:'none'}],{duration:300,easing:'cubic-bezier(.2,.8,.2,1)'});
   const id=FF.ids&&FF.ids.length===1?FF.ids[0]:'all';seal.innerHTML=`<span class="stamp mini rough ${id==='all'?'fill':'team'}" style="opacity:0;height:44px;font-size:24px">${id==='all'?'':`<span class="shp">${shape(id,'#1A1B25')}</span>`}נחתם</span>`;seal.style.opacity=1;
   slam(seal.firstChild,{rot:-8,delay:FAST?0:340,n:18,px:5});setTimeout(()=>{$('#b-ffdone').style.visibility='';if(FF.re)$('#b-ffre').style.visibility=''},FAST?0:560);return}
  Snd.play(i%2?'paper':'spin',i);if(i%2===0)Hap.play('tick');anim(s,[{transform:'rotateX(86deg)'},{transform:'none'}],{duration:Math.min(160,40+i*6),easing:'ease-out'});i++;setTimeout(step,FAST?20:55+Math.pow(i/n,2.6)*420)};step();
}
$('#b-ffre').onclick=()=>{FF.re=false;Snd.play('tap');spin()};
$('#b-ffdone').onclick=()=>{board.ff++;if(board.nights[0]&&!board.nights[0].ff)board.nights[0].ff=FF.text;store.set('board',board);Snd.play('pick');Hap.play('thump');toast('נרשם בלוח של הטיול');go('hub')};
function renderFF(){const l=$('#ff-list');l.innerHTML='';forfeits.forEach((f,i)=>{const d=document.createElement('div');d.className='fi';d.innerHTML=`<span></span><button aria-label="מחיקה">${ic('x')}</button>`;d.firstChild.textContent=f;d.lastChild.onclick=()=>{forfeits.splice(i,1);store.set('forfeits',forfeits);Snd.play('toggle');renderFF()};l.appendChild(d)})}
$('#ff-add').onclick=()=>{const v=$('#ff-new').value.trim();if(!v)return;forfeits.unshift(v);store.set('forfeits',forfeits);$('#ff-new').value='';Snd.play('pick');renderFF()};

/* ---------- the trip board ---------- */
function renderBoard(){
 const p=$('#bd-page'),ex={hunter:['blue',7],caller:['orange',4],lander:['green',2],freefall:['violet',6],landlord:['blue',3],coffee:['orange',2],owl:['green','01:40']};
 const mine={mouth:board.best,dictionary:board.words,skipper:board.skips,thief:board.last},lastW=board.nights[0]&&board.nights[0].w;
 let h=`<div class="pan"><h3>${NAME} · בטלפון הזה</h3><div class="rec"><div><b class="num">${board.games}</b><small>משחקים</small></div><div><b class="num">${board.words}</b><small>מילים</small></div><div><b class="num">${board.best}</b><small>רצף שיא</small></div></div></div><div class="pan"><h3>התארים של הטיול</h3>`;
 NIGHT.titles.forEach(t=>{const real=t.game==='explain'&&mine[t.id]>0,e=ex[t.id]||['orange',[9,41,5,3][['mouth','dictionary','skipper','thief'].indexOf(t.id)]],who=real?(lastW||'orange'):e[0],n=real?mine[t.id]:e[1];
  h+=`<div class="tt"><span class="tg">${shape(who)}</span><div class="tx"><span class="stamp mini">${t.name}</span><small>${t.line}${real?'':' · דוגמה'}</small></div><span class="n num">${n}</span></div>`});
 h+='</div>';if(board.nights.length){h+='<div class="pan"><h3>הערבים</h3>';board.nights.slice(0,6).forEach(n=>{h+=`<div class="tt"><span class="tg">${shape(n.w)}</span><div class="tx"><b>${TEAMS[n.w].the} · <span class="num">${n.s.map(x=>x[1]).join(' : ')}</span></b><small><span class="num">${n.d.split('-').reverse().slice(0,2).join('.')}</span>${n.ff?' · '+n.ff:''}</small></div></div>`});h+='</div>'}
 p.innerHTML=h;p.scrollTop=0}

/* ---------- pause and interruptions ---------- */
let PZ=false;
function pause(away){if(S.scr==='fh'){if(F&&F.run){F.run=false;fhMsg(`<span class="stamp" style="transform:rotate(-4deg)">עצרנו</span><button class="btn" id="fh-go">ממשיכים</button>`);$('#fh-go').onclick=()=>{$('#fh-msg').innerHTML='';F.run=true;F.t0=performance.now();fhWord();requestAnimationFrame(fhTick)}}return}
 const plain=!R||!R.run;if(plain&&(away||!G||S.scr==='round'))return;PZ=plain;if(!plain){R.run=false;R.away=!!away;$('#cards').style.visibility='hidden'}
 $('#pz-h').textContent=plain?NAME:'עצרנו';$('#pz-k').textContent=away?'השעון חיכה. המילה הוחלפה.':'';$('#pz-k').style.display=away?'':'none';$('#pz-look').style.display=plain?'none':'';lookRows();$('#ov-pause').classList.add('on');
 anim($('#ov-pause .sheet'),[{transform:'translateY(60%)'},{transform:'none'}],{duration:260,easing:'cubic-bezier(.2,.8,.2,1)'})}
$('#b-pause').onclick=()=>{Snd.play('tap');pause(false)};
$('#pz-go').onclick=()=>{$$('.ov').forEach(o=>o.classList.remove('on'));Snd.play('tap');if(PZ||!R)return;$('#cards').style.visibility='';if(R.away){R.el.remove();nextWord()}R.run=true;R.t0=performance.now();requestAnimationFrame(tick)};
$('#pz-end').onclick=()=>{$$('.ov').forEach(o=>o.classList.remove('on'));$('#cards').style.visibility='';R=null;G=null;go('hub')};
document.addEventListener('visibilitychange',()=>{if(document.hidden)pause(true)});
let wl=null;function wake(){try{navigator.wakeLock&&navigator.wakeLock.request('screen').then(l=>wl=l).catch(()=>{})}catch(e){}}function releaseWake(){try{wl&&wl.release();wl=null}catch(e){}}

/* ---------- on the forehead: landscape, the room explains ---------- */
let F=null,tilt={nz:0,ok:false,armed:true};
function onTilt(e){if(e.beta==null||e.gamma==null)return;tilt.ok=true;const b=e.beta*Math.PI/180,g=e.gamma*Math.PI/180;tilt.nz=Math.cos(b)*Math.cos(g);
 if(F&&F.run){if(tilt.armed&&tilt.nz<-.52){tilt.armed=false;fhHit(true)}else if(tilt.armed&&tilt.nz>.52){tilt.armed=false;fhHit(false)}else if(Math.abs(tilt.nz)<.28)tilt.armed=true}}
function fhOpen(){
 try{const D=window.DeviceOrientationEvent;if(D&&D.requestPermission)D.requestPermission().then(r=>{if(r==='granted')addEventListener('deviceorientation',onTilt)}).catch(()=>{});else addEventListener('deviceorientation',onTilt)}catch(e){}
 F={turn:(F&&F.turn||0)};go('fh');fhPlace()}
function fhMsg(h){$('#fh-msg').innerHTML=h;$('#fh-word').textContent='';$('#fh-hint').innerHTML=''}
function fhPlace(){
 $('#fh-recap').style.display='none';$('#fh-n').textContent='';$('#fh-sc').style.visibility='hidden';$('#fh-line').firstElementChild.style.transform='scaleX(1)';
 fhMsg(`<span class="stamp rough" style="transform:rotate(-4deg);height:74px;font-size:48px">על המצח</span><svg id="fh-ring" viewBox="0 0 100 100" aria-hidden="true"><circle cx="50" cy="50" r="42" fill="none" stroke="rgba(247,239,217,.25)" stroke-width="8"/><circle id="fh-arc" cx="50" cy="50" r="42" fill="none" stroke="#F7EFD9" stroke-width="8" stroke-linecap="round" stroke-dasharray="264" stroke-dashoffset="264" transform="rotate(-90 50 50)"/></svg><button class="btn" id="fh-ready">מוכנים</button>`);
 let held=0,last=performance.now(),done=false;const start=()=>{if(done)return;done=true;fhMsg('<div id="fh-cnt" class="num" style="font:400 190px/1 var(--shout)"></div>');countIn(fhStart,$('#fh-cnt'))};
 $('#fh-ready').onclick=()=>{Snd.unlock();start()};
 (function w(n){if(done||S.scr!=='fh'||!$('#fh-arc'))return;const dt=n-last;last=n;held=tilt.ok&&Math.abs(tilt.nz)<.25?held+dt:0;$('#fh-arc').setAttribute('stroke-dashoffset',264*(1-clamp(held/900,0,1)));if(held>=900){Hap.play('thump');return start()}requestAnimationFrame(w)})(last)}
function fhStart(){const T=FAST||cfg.clock;Object.assign(F,{T,left:T,words:[],ok:0,run:true,t0:performance.now(),sec:T,lock:0});$('#fh-msg').innerHTML='';$('#fh-sc').style.visibility='';$('#fh-ok').textContent='0';
 const r=cfg.left?['שמאל','ימין']:['ימין','שמאל'];$('#fh-hint').innerHTML=tilt.ok?`<span>${ic('down')}למטה: נכון</span><span>${ic('up')}למעלה: דלג</span>`:`<span>${ic('ok')}${r[0]}: נכון</span><span>${ic('skip')}${r[1]}: דלג</span>`;
 $('#fh-zok').style.cssText=cfg.left?'left:0':'right:0';$('#fh-zsk').style.cssText=cfg.left?'right:0':'left:0';wake();fhWord();requestAnimationFrame(fhTick)}
function fhWord(){const w=SHOT&&shotWord?shotWord():draw(cfg.packs);F.cur={w,res:null};const e=$('#fh-word');e.innerHTML=`<span>${w}</span>`;fit(e.firstChild,{w:(S.land?844:S.H)-110,h:250},150,40);anim(e,[{transform:'translateX(160px) rotate(5deg)',opacity:0},{transform:'none',opacity:1}],{duration:220,easing:'cubic-bezier(.2,1.25,.35,1)'});Snd.play('paper')}
function fhTick(n){if(!F||!F.run)return;const dt=Math.max(0,(n-F.t0)/1000);F.t0=n;F.left=Math.max(0,F.left-Math.min(dt,.25));$('#fh-line').firstElementChild.style.transform=`scaleX(${F.left/F.T})`;const sec=Math.ceil(F.left);if(sec!==F.sec){F.sec=sec;$('#fh-n').textContent=sec;if(sec<=5&&sec>0){Snd.play('tick',sec);Hap.play('tick')}}
 if(F.left<=0){F.run=false;F.cur.res='skip';F.words.push(F.cur);Snd.play('buzzer');Hap.play('slam');releaseWake();return setTimeout(fhRecap,FAST?50:1300)}requestAnimationFrame(fhTick)}
function fhHit(ok){if(!F||!F.run)return;const n=performance.now();if(n-F.lock<420)return;F.lock=n;F.cur.res=ok?'ok':'skip';F.words.push(F.cur);if(ok){F.ok++;$('#fh-ok').textContent=F.ok}
 Snd.play(ok?'fhok':'fhskip');Hap.play(ok?'thump':'double');const fl=$('#fh-flash');fl.style.background=ok?'#FFE2B0':'#050818';fl.style.color=ok?'#1A1B25':'#F7EFD9';fl.innerHTML=ic(ok?'ok':'skip');fl.animate([{opacity:.97},{opacity:.97,offset:.5},{opacity:0}],{duration:cfg.calm?200:420});fhWord()}
$('#fh-zok').addEventListener('pointerdown',()=>fhHit(true));$('#fh-zsk').addEventListener('pointerdown',()=>fhHit(false));
function fhRecap(){const l=$('#fh-list');const dr=()=>{l.innerHTML='';let s=0;F.words.forEach(w=>{if(w.res==='ok')s++;const b=document.createElement('button');b.className='rv'+(w.res==='skip'?' sk':'');b.innerHTML=`<span>${w.w}</span><em ${w.res==='ok'?'style="background:var(--cream)"':'class="q"'}>${ic(w.res==='ok'?'ok':'skip')}</em>`;b.onclick=()=>{w.res=w.res==='ok'?'skip':'ok';Snd.play('toggle');dr()};l.appendChild(b)});$('#fh-total').textContent=s;F.score=s};dr();
 $('#fh-recap').style.display='block';$('#fh-word').textContent='';$('#fh-hint').innerHTML='';anim($('#fh-recap'),[{opacity:0},{opacity:1}],{duration:260})}
function fhSave(){board.fh=Math.max(board.fh,F.score||0);board.words+=F.score||0;store.set('board',board)}
$('#fh-next').onclick=()=>{fhSave();F.turn++;Snd.play('tap');fhPlace()};
$('#fh-end').onclick=()=>{fhSave();F=null;Snd.play('tap');go('setup')};
$('#fh-x').onclick=()=>{if(F)F.run=false;F=null;releaseWake();go('setup')};

/*PROG*/
/* ---------- boot ---------- */
Snd.set(cfg.sound);Hap.set(cfg.hap);addEventListener('resize',layout);addEventListener('pointerdown',()=>Snd.unlock(),{once:true});
layout();go('hub');if(Q.get('test')==='1'){setTimeout(testRound,300)}
window.T={S,cfg,get G(){return G},get R(){return R},get F(){return F},Snd,Hap,go,newGame,hitOk,hitSkip,pickWho,pause,fhHit,board,L:()=>L};
/*SHOTS*/
