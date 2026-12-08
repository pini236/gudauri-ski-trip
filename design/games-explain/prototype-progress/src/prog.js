/* ---------- progress displays (score redesign, design test) ----------
   Pini (3.12.2026): the route's tokens stand still and a difference of one point cannot be seen. These are five other ways to show
   the same score (the rules, stations and the numbers do not change); `route` is today's display, kept for comparison.
   A display implements build / init / put(t, value) / settle / pos. put() is called every frame while a token moves. */
const PROGS=[['wheels','גלגל וחותמות'],['stamps','כרטיס חותמות'],['ledger','טבלה'],['pile','ערימות'],['lanes','מסלולים'],['rings','טבעות'],['route','המסלול של היום']];
const useProg=()=>cfg.prog!=='route';
const stepSnd=()=>useProg()?({wheels:'wbox',stamps:'box',pile:'layer'}[cfg.prog]||'step'):'step';
let LM=null,RP=0;
const PG=(()=>{
 let el,T,s1,s2,sorted=[];
 const nm=id=>TEAMS[id].name;
 const rgb=t=>`--c:${TEAMS[t.id].c};--p:${TEAMS[t.id].p}`;
 const mkEl=(cls,html,style)=>{const e=document.createElement('div');e.className=cls;if(html!=null)e.innerHTML=html;if(style)e.style.cssText=style;return e};
 const num=v=>Math.round(v);
 const fl=v=>Math.floor(v+1e-6);
 const area=()=>({w:el.clientWidth,h:el.clientHeight});
 const sh=t=>`<span class="shp">${shape(t.id,'#1A1B25')}</span>`;
 const pips=v=>`<span class="pips" aria-hidden="true"><i class="${v>=s1?'on':''}"></i><i class="${v>=s2?'on':''}"></i><i class="pk ${v>=T?'on':''}"></i></span>`;
 /* ---- stamps: a card per team, a box per point, stations are the ends of the first two rows ---- */
 const D={};
 D.stamps={
  build(){const cols=s1,bs=Math.min(46,Math.floor((258-(cols-1)*3)/cols));el.className='fl';
   G.teams.forEach(t=>{let bx='';for(let k=1;k<=T;k++)bx+=`<i class="bx${k===s1||k===s2?' stn':''}${k===T?' sum':''}" style="width:${bs}px;height:${bs}px"><svg aria-hidden="true"><use href="#i-ok"/></svg></i>`;
    const c=mkEl('pc st',`<div class="inf">${sh(t)}<b class="num n">0</b><small>${nm(t.id)}</small></div><div class="gr" style="grid-template-columns:repeat(${cols},${bs}px)">${bx}</div>`,rgb(t));
    el.appendChild(c);t.sc=t.tok=c;t.pg={n:c.querySelector('.n'),bx:[...c.querySelectorAll('.bx')],k:0}})},
  put(t,v){const n=Math.min(T,fl(v));t.pg.n.textContent=num(v);if(n===t.pg.k)return;
   t.pg.bx.forEach((b,k)=>{const on=k<n;if(on!==b.classList.contains('on')){b.classList.toggle('on',on);if(on)anim(b,[{transform:'scale(2.1) rotate(-14deg)',opacity:0},{transform:'scale(.92) rotate(2deg)',opacity:1,offset:.78},{transform:'none',opacity:1}],{duration:130,easing:'cubic-bezier(.6,0,.9,.4)'})}});t.pg.k=n},
  pos(t){const b=t.pg.bx[Math.max(0,Math.min(T,t.pg.k)-1)];return b}
 };
 /* ---- wheels (8.12.2026): the stamp card, and the team's number is a paper drum that turns with every word (the same wheel as Yaniv's score) ---- */
 const WA=.85,WHL='<i class="w"><s></s><s></s><s></s><s></s></i>';
 const wroll=(dm,x)=>{const ws=dm._w||(dm._w=[...dm.querySelectorAll('.w')]),n=ws.length;x=Math.max(0,x);
  for(let j=0;j<n;j++){const p=10**j,pos=j===0?x:Math.floor(x/p+1e-9)+Math.max(0,(x%p)-(p-1)),k=Math.floor(pos+1e-6),f=Math.max(0,pos-k),cells=ws[n-1-j].children;
   for(let c=0;c<4;c++){const e=cells[c],d=k+c-1,g=d<0?'':String(d%10),th=(c-1-f)*WA;if(e._g!==g){e._g=g;e.textContent=g}e.classList.toggle('z',j>0&&d===0);
    if(g===''||Math.abs(th)>=1.52){e.style.opacity=0;continue}const cs=Math.cos(th);e.style.opacity=(.2+.8*cs*cs).toFixed(3);e.style.transform=`translateY(calc(var(--dh)*${(Math.sin(th)/WA).toFixed(4)})) scaleY(${cs.toFixed(4)})`}}};
 D.wheels={
  build(){const cols=s1,bs=Math.min(46,Math.floor((250-(cols-1)*3)/cols));el.className='fl';
   G.teams.forEach(t=>{let bx='';for(let k=1;k<=T;k++)bx+=`<i class="bx${k===s1||k===s2?' stn':''}${k===T?' sum':''}" style="width:${bs}px;height:${bs}px"><svg aria-hidden="true"><use href="#i-ok"/></svg></i>`;
    const c=mkEl('pc st wh',`<div class="inf"><span class="who">${sh(t)}<small>${nm(t.id)}</small></span><span class="dm"><span class="ws">${WHL}${WHL}</span><i class="sh"></i></span></div><div class="gr" style="grid-template-columns:repeat(${cols},${bs}px)">${bx}</div>`,rgb(t));
    el.appendChild(c);t.sc=t.tok=c;t.pg={dm:c.querySelector('.dm'),bx:[...c.querySelectorAll('.bx')],k:0};wroll(t.pg.dm,0)})},
  put(t,v){const n=Math.min(T,fl(v));wroll(t.pg.dm,v);if(n===t.pg.k)return;
   t.pg.bx.forEach((b,k)=>{const on=k<n;if(on!==b.classList.contains('on')){b.classList.toggle('on',on);if(on)anim(b,[{transform:'scale(2.1) rotate(-14deg)',opacity:0},{transform:'scale(.92) rotate(2deg)',opacity:1,offset:.78},{transform:'none',opacity:1}],{duration:130,easing:'cubic-bezier(.6,0,.9,.4)'})}});t.pg.k=n},
  pos(t){const b=t.pg.bx[Math.max(0,Math.min(T,t.pg.k)-1)];return b}
 };
 /* ---- ledger: ranked rows of big numbers, the order held while a token moves and re-sorted once ---- */
 const RH=()=>{const n=G.teams.length,{h}=area();return Math.min(104,Math.floor((h-(n-1)*10)/n))};
 const lyY=(t)=>{const n=G.teams.length,rh=RH(),{h}=area(),top=(h-(n*rh+(n-1)*10))/2;return top+sorted.indexOf(t)*(rh+10)};
 const orderOf=()=>G.teams.slice().sort((a,b)=>(b.shown||0)-(a.shown||0)||G.teams.indexOf(a)-G.teams.indexOf(b));
 const placeOf=(t)=>1+G.teams.filter(o=>(o.shown||0)>(t.shown||0)).length;
 D.ledger={
  build(){el.className='';const rh=RH();
   G.teams.forEach(t=>{const c=mkEl('pc lr',`<span class="pl num">1</span><div class="who">${sh(t)}<b>${nm(t.id)}</b></div><span class="gap num"></span>${pips(0)}<b class="num n">0</b>`,rgb(t)+`;height:${rh}px`);
    el.appendChild(c);t.sc=t.tok=c;t.pg={n:c.querySelector('.n'),pl:c.querySelector('.pl'),gap:c.querySelector('.gap'),pp:c.querySelector('.pips')}});sorted=G.teams.slice()},
  init(){sorted=orderOf();G.teams.forEach(t=>{t.sc.style.transition='none';t.sc.style.transform=`translateY(${lyY(t)}px)`;void t.sc.offsetWidth;t.sc.style.transition=''});D.ledger.labels()},
  labels(held){const lead=Math.max(...G.teams.map(t=>t.shown||0));G.teams.forEach(t=>{const v=t.shown||0;t.pg.gap.textContent=v<lead?'−'+num(lead-v):'';const q=t.pg.pp.children;q[0].classList.toggle('on',v>=s1);q[1].classList.toggle('on',v>=s2);q[2].classList.toggle('on',v>=T)});
   if(!held)G.teams.forEach(t=>{t.pg.pl.textContent=placeOf(t);t.sc.classList.toggle('first',placeOf(t)===1)})},
  put(t,v){t.pg.n.textContent=num(v);D.ledger.labels(true)},
  settle(){const before=sorted.slice();sorted=orderOf();const ch=before.some((t,i)=>t!==sorted[i]);G.teams.forEach(t=>{t.sc.style.transform=`translateY(${lyY(t)}px)`});D.ledger.labels(false);if(ch){Snd.play('sortS');Hap.play('double')}return ch?620:0},
  pos(t){return t.sc}
 };
 /* ---- pile: a stack of won word cards per team on one shared table line; height is the score ---- */
 const PL=()=>{const {h}=area();return h-70-58};
 const PH=()=>Math.min(38,Math.floor(PL()/T));
 D.pile={
  build(){el.className='';const {w,h}=area(),n=G.teams.length,ph=PH(),gap=10,cw=Math.floor((w-38-(n-1)*gap)/n),base=58;
   const lines=[[s1,'a'],[s2,'a'],[T,'s']].map(([k,c])=>`<div class="pln ${c}" style="bottom:${base+k*ph}px"><b class="num">${k}</b></div>`).join('');
   el.innerHTML=`<div class="tbl" style="bottom:${base-2}px"></div>${lines}`;
   G.teams.forEach((t,i)=>{const c=mkEl('col',`<div class="lay"></div><b class="num n">0</b><div class="foot">${sh(t)}<small>${nm(t.id)}</small></div>`,rgb(t)+`;width:${cw}px;inset-inline-start:${i*(cw+gap)}px;bottom:0;top:0`);
    el.appendChild(c);t.sc=t.tok=c;t.pg={n:c.querySelector('.n'),lay:c.querySelector('.lay'),k:0,ph,base}})},
  put(t,v){const g=t.pg,n=Math.min(T,fl(v));g.n.textContent=num(v);g.n.style.bottom=(g.base+Math.min(v,T)*g.ph+6)+'px';
   while(g.k<n){const k=g.k++,l=mkEl('ly',null,`bottom:${g.base+k*g.ph}px;height:${g.ph-2}px;transform:rotate(${(((k*37)%9)-4)*.3}deg) translateX(${(((k*53)%7)-3)}px)`);g.lay.appendChild(l);
    anim(l,[{transform:`translateY(-34px) rotate(${(k%2?1:-1)*7}deg)`,opacity:0},{transform:l.style.transform,opacity:1}],{duration:150,easing:'cubic-bezier(.3,0,.9,.5)'})}
   while(g.k>n){g.k--;const l=g.lay.lastElementChild;if(l)l.remove()}},
  pos(t){return t.pg.n}
 };
 /* ---- lanes: one lane per team in a fixed order, the same scale for all, the big number in a fixed column ---- */
 const LH=()=>{const n=G.teams.length,{h}=area();return Math.min(112,Math.floor((h-(n-1)*10)/n))};
 D.lanes={
  build(){el.className='fl';const lh=LH();
   G.teams.forEach(t=>{let tk='';for(let k=0;k<=T;k++)tk+=`<i class="tk${k===s1||k===s2?' st':''}${k===T?' su':''}" style="inset-inline-start:${k/T*100}%"></i>`;
    const c=mkEl('pc ln',`<div class="nb"><b class="num n">0</b>${sh(t)}</div><div class="trk"><div class="fillb"></div>${tk}<span class="mk">${shape(t.id,'#1A1B25')}</span></div>`,rgb(t)+`;height:${lh}px`);
    el.appendChild(c);t.sc=t.tok=c;t.pg={n:c.querySelector('.n'),f:c.querySelector('.fillb'),mk:c.querySelector('.mk')}})},
  put(t,v){const u=Math.max(0,Math.min(1,v/T))*100;t.pg.n.textContent=num(v);t.pg.f.style.width=u+'%';t.pg.mk.style.insetInlineStart=u+'%'},
  pos(t){return t.pg.mk}
 };
 /* ---- rings: a ring per team in a grid, the arc is the score, the number sits in the middle ---- */
 D.rings={
  build(){const n=G.teams.length,{w,h}=area(),cols=n===1?1:n===2?2:2,rows=Math.ceil(n/cols),dm=Math.min(n===1?210:164,Math.floor((w-14)/cols),Math.floor((h-rows*34)/rows));el.className='rg';el.style.setProperty('--dm',dm+'px');el.style.gridTemplateColumns=`repeat(${cols},${dm}px)`;
   const C=2*Math.PI*42,tick=u=>{const a=u*2*Math.PI-Math.PI/2;return `<line x1="${50+36*Math.cos(a)}" y1="${50+36*Math.sin(a)}" x2="${50+48*Math.cos(a)}" y2="${50+48*Math.sin(a)}" stroke="#FBF5E6" stroke-width="2.6" stroke-linecap="round"/>`};
   G.teams.forEach(t=>{const c=mkEl('rgc',`<div class="rgw"><svg viewBox="0 0 100 100" aria-hidden="true"><circle cx="50" cy="50" r="42" fill="none" stroke="rgba(247,239,217,.16)" stroke-width="10"/><circle class="arc" cx="50" cy="50" r="42" fill="none" stroke="var(--c)" stroke-width="10" stroke-dasharray="${C}" stroke-dashoffset="${C}" transform="rotate(-90 50 50)"/>${tick(1/3)}${tick(2/3)}</svg><div class="mid"><b class="num n">0</b><small class="num">/${T}</small></div></div><div class="cap2">${sh(t)}<b>${nm(t.id)}</b></div>`,rgb(t));
    el.appendChild(c);t.sc=t.tok=c;t.pg={n:c.querySelector('.n'),arc:c.querySelector('.arc'),C}})},
  put(t,v){t.pg.n.textContent=num(v);t.pg.arc.setAttribute('stroke-dashoffset',t.pg.C*(1-Math.max(0,Math.min(1,v/T))))},
  pos(t){return t.sc.querySelector('.rgw')}
 };
 const cur=()=>D[cfg.prog]||D.stamps;
 return{
  build(){el=$('#prog');el.innerHTML='';el.removeAttribute('style');el.dataset.m=cfg.prog;T=G.target;s1=Math.ceil(T/3);s2=Math.ceil(T*2/3);$('#s-route').classList.add('pg');cur().build();$('#pgName').textContent=(PROGS.find(p=>p[0]===cfg.prog)||PROGS[0])[1]},
  off(){$('#s-route').classList.remove('pg');$('#pgName').textContent=PROGS[PROGS.length-1][1]},
  init(){const c=cur();if(c.init)c.init()},
  put(t,v){t.shown=v;cur().put(t,v)},
  settle(){const c=cur();return c.settle?c.settle():0},
  pos(t){const e=cur().pos(t),sr=stage.getBoundingClientRect(),r=e.getBoundingClientRect();return[(r.left+r.width/2-sr.left)/S.scale,(r.top+r.height/2-sr.top)/S.scale]}
 };
})();
function rbuild(){useProg()?PG.build():(PG.off(),buildRoute())}
function useProgId(id){cfg.prog=id;save();Snd.play('toggle');Hap.play('tick');if(S.scr==='route')replayProg();renderSetup()}
function stepProg(d){const i=PROGS.findIndex(p=>p[0]===cfg.prog);useProgId(PROGS[(i+d+PROGS.length)%PROGS.length][0])}
/* replays the last change of the score on the new display, without touching the game */
function replayProg(){const mv=LM;if(!mv||!G||S.scr!=='route')return;const my=++RP;rbuild();
 G.teams.forEach(t=>{const m=mv.find(m=>m.t===t);tokPut(t,m?m.from:t.score)});if(useProg())PG.init();
 let i=0;const run=()=>{if(my!==RP)return;if(i>=mv.length){if(useProg()){const d=PG.settle();if(d)setTimeout(()=>{},d)}return}
  const m=mv[i++],n=Math.abs(m.to-m.from);if(!n)return run();const dur=FAST?120:300+n*170,t0=performance.now();let last=m.from;if(m.to<m.from)Snd.play('back');m.t.sc.classList.add('hit');
  (function f(now){if(my!==RP)return;const k=clamp((now-t0)/dur,0,1),e=cfg.calm?(k<1?0:1):k*k*(3-2*k),v=lerp(m.from,m.to,e);tokPut(m.t,v);const r=m.to>m.from?Math.floor(v):Math.ceil(v);if(r!==last){last=r;Snd.play(stepSnd(),r);Hap.play('tick')}
   if(k<1)return requestAnimationFrame(f);tokPut(m.t,m.to);m.t.sc.classList.remove('hit');Snd.play('clunk');Hap.play('thump');setTimeout(run,FAST?30:260)})(t0)};
 setTimeout(run,FAST?60:480)}
/* the fixed test: three teams at 2, 9 and 10 of 12 (stations at 4 and 8); orange wins 3 words and passes station 1, blue gets the last word and ties green at 10 */
function testRound(){const ids=['orange','blue','green'];cfg.teams=ids;mkG(ids,[5,10,10],{turn:3,target:12});G.teams.forEach((t,i)=>t.st=[1,2,2][i]);G.teams[0].st=0;R={kind:'normal',team:0,words:[]};
 route([{t:G.teams[0],from:2,to:5},{t:G.teams[1],from:9,to:10}])}
$('#b-test').onclick=()=>{Snd.play('tap');testRound()};
$('#pgPrev').onclick=()=>stepProg(-1);$('#pgNext').onclick=()=>stepProg(1);$('#pgRe').onclick=()=>{Snd.play('tap');replayProg()};
