// The film: a pure function of time, one frame at a time (tools/film.mjs). index.html?film
const {S,E,R,rideStep,overlay,clock,frameRun,HOME,mix,ez,flag}=window.G,$=i=>document.getElementById(i),{min,max,sin}=Math;const T2=R.find(r=>r.k==='Tatra 2');
const cm=(K,t)=>{let i=0;while(i<K.length-2&&K[i+1][0]<t)i++;const a=K[i],b=K[i+1],p=K[max(0,i-1)],q=K[min(K.length-1,i+2)],h=b[0]-a[0],u=min(1,max(0,(t-a[0])/h)),o={};for(const k in a[1]){const m0=i?(b[1][k]-p[1][k])/(b[0]-p[0])*h:0,m1=i<K.length-2?(q[1][k]-a[1][k])/(q[0]-a[0])*h:0,u2=u*u,u3=u2*u;o[k]=(2*u3-3*u2+1)*a[1][k]+(u3-2*u2+u)*m0+(-2*u3+3*u2)*b[1][k]+(u3-u2)*m1}return o};
const FR=frameRun(T2),C=(x,z,y,dist,yaw,pitch,shift=0)=>({x,z,y,dist,yaw,pitch,shift});
// [length, state(t)] : every shot one camera move
const shots=[
 [5.2,t=>({hour:8.72,sea:1,lines:0,names:t>2.4?1:0,cam:cm([[0,C(-300,-600,2700,9800,.62,.115,.02)],[5.2,C(200,-200,2750,8200,.20,.185,-.02)]],t)})],
 [4.4,t=>({hour:9.6,sea:0,lines:0,names:0,wind:1.6,cam:cm([[0,C(800,250,3080,3300,.95,.17)],[4.4,C(1000,60,3130,2500,.42,.20)]],t)})],
 [5.0,t=>({hour:10.6,sea:0,lines:ez((t-.7)/1.1),names:t>1.4?1:0,cam:cm([[0,{...HOME,dist:9200,yaw:-.16,pitch:.30,shift:-.06}],[5,{...HOME,dist:9700,yaw:.07,pitch:.275,shift:-.04}]],t)})],
 [3.8,t=>({hour:10.6,chosen:T2,dim:ez((t-.35)/.8),rev:T2.main.len*ez((t-.7)/1.5),lines:1,names:1,cam:cm([[0,{...HOME,dist:9700,yaw:.07,pitch:.275,shift:-.04}],[2.2,FR],[3.8,{...FR,yaw:FR.yaw+.07,dist:FR.dist*.95}]],t)})],
 [6.6,t=>({hour:10.8,ride:1290+t*18,lines:0,names:0})],
 [6.4,t=>{const k=ez(t/5.6);return{hour:mix(14.6,20.1,k),sea:0,lines:1-.0*k,names:t<1.5||t>5?1:0,cam:cm([[0,C(60,1500,2560,9300,.20,.27,-.05)],[6.4,C(60,1700,2530,8600,-.10,.25,-.05)]],t)}}],
 [4.6,t=>({hour:20.1,sea:0,lines:0,names:0,cam:cm([[0,C(-250,4100,2190,1500,.42,.19,-.02)],[4.6,C(-60,3300,2330,2100,.02,.07,-.02)]],t)})]];
export const LEN=shots.reduce((a,s)=>a+s[0],0);let kChosen=0;const chip=document.createElement('div');chip.className='t '+T2.c;chip.textContent=T2.ref[0]+' · '+T2.n;chip.style.cssText='position:absolute;top:82px;right:14px;box-shadow:0 0 0 2px #fff,0 6px 14px rgba(10,25,45,.3)';$('ui').append(chip);
const state=t=>{let a=0,i=0;while(i<shots.length-1&&t>=a+shots[i][0]){a+=shots[i][0];i++}const s=shots[i][1](t-a);return{wind:1,sea:0,dim:0,chosen:null,skier:null,...s,t:t+4,i}};
window.filmAt=(t,w,h,n)=>{E.size(w,h);const s=state(t);if((s.chosen?1:0)!==kChosen){kChosen=s.chosen?1:0;E.mask(s.chosen)}S.ride=null;if(s.ride){S.ride={r:T2};rideStep(s.ride);Object.assign(s,{cam:S.cam,skier:S.skier,track:S.track,trackW:1.1})}else S.track=S.skier=null;
  Object.assign(S,{chosen:null,rev:1e9},s,{names:s.names});S.ride=s.ride?S.ride:null;S.dp=w/390;if(s.chosen||s.ride){flag.className='t '+T2.c;flag.textContent=T2.ref[0]+' · '+T2.n}
  const at=k=>{const q=state(min(t+k/60,LEN-.001));if(q.i!==s.i||s.ride)return S;return{...S,...q}};E.frame(S,n,n>1?at:null);E.finish();clock();overlay();G.open(!!(s.chosen&&s.dim>.5));chip.style.display=s.ride?'':'none';for(const r of R)r.el.classList.toggle('on',r===T2);const sh=$('shelf');sh.scrollLeft=0;const d=T2.el.getBoundingClientRect(),c=innerWidth/2;sh.scrollLeft+=d.left+d.width/2-c;return s.i};
window.filmLen=LEN;
