// "The storm that builds the mountain": the timeline, the camera and the drawing. All seconds are film seconds.
const DUR=19.5,VE=1.3;
const T={boom:2.0,runs:4.5,whip:7.3,ski:8.0,slow0:11.0,slow1:12.15,out:13.3,burst:15.5};
const V=(x,y,z)=>[x,y,z],add=(a,b,k=1)=>[a[0]+b[0]*k,a[1]+b[1]*k,a[2]+b[2]*k],sub=(a,b)=>add(a,b,-1),mul=(a,k)=>a.map(v=>v*k),
 dot=(a,b)=>a[0]*b[0]+a[1]*b[1]+a[2]*b[2],len=a=>Math.hypot(...a),nrm=a=>mul(a,1/(len(a)||1)),cross=(a,b)=>[a[1]*b[2]-a[2]*b[1],a[2]*b[0]-a[0]*b[2],a[0]*b[1]-a[1]*b[0]],
 mix=(a,b,k)=>Array.isArray(a)?a.map((v,i)=>v+(b[i]-v)*k):a+(b-a)*k,cl=(x,a=0,b=1)=>Math.min(b,Math.max(a,x)),
 ss=(a,b,x)=>{x=cl((x-a)/(b-a));return x*x*(3-2*x)},s5=(a,b,x)=>{x=cl((x-a)/(b-a));return x*x*x*(x*(x*6-15)+10)},
 exO=(a,b,x)=>{x=cl((x-a)/(b-a));return x>=1?1:1-Math.pow(2,-10*x)};
const hex=h=>[1,3,5].map(i=>Math.pow(parseInt(h.substr(i,2),16)/255,2.2));
const sunD=(az,el)=>{const a=az*Math.PI/180,e=el*Math.PI/180;return[Math.sin(a)*Math.cos(e),Math.sin(e),-Math.cos(a)*Math.cos(e)]};
// light by the hour of the film
const LIGHT={
 storm:{sun:[14,27],sunC:[.25,.245,.48],amb:[.017,.021,.066],zen:[.004,.005,.021],hor:[.015,.016,.056],glow:[.085,.08,.18],stars:0,fog:.00030,exp:1.1},
 dusk:{sun:[236,11],sunC:[2.9,1.10,.62],amb:[.055,.07,.26],zen:[.016,.022,.13],hor:[.40,.15,.36],glow:[1.5,.55,.35],stars:.35,fog:.00003,exp:.80},
 night:{sun:[228,24],sunC:[.075,.10,.32],amb:[.014,.020,.085],zen:[.004,.006,.032],hor:[.032,.030,.15],glow:[.10,.10,.3],stars:1.1,fog:.00004,exp:1.15},
 first:{sun:[128,3.5],sunC:[2.1,.74,.46],amb:[.05,.065,.25],zen:[.012,.022,.12],hor:[.42,.16,.36],glow:[1.7,.62,.36],stars:.3,fog:.00004,exp:.9},
 rise:{sun:[128,9],sunC:[3.1,1.38,.66],amb:[.065,.095,.32],zen:[.022,.055,.25],hor:[.62,.28,.33],glow:[2.1,.85,.36],stars:0,fog:.000035,exp:.78},
 name:{sun:[128,6],sunC:[.30,.17,.42],amb:[.022,.024,.12],zen:[.005,.006,.036],hor:[.095,.045,.27],glow:[.45,.2,.6],stars:1,fog:.00006,exp:1.05}};
const LK=[[0,'storm'],[1.95,'storm'],[2.5,'dusk'],[4.2,'dusk'],[5.1,'night'],[8.0,'night'],[9.9,'first'],[11.2,'rise'],[15.3,'rise'],[16.4,'name'],[99,'name']];
function light(t){let i=0;while(t>=LK[i+1][0])i++;const k=ss(LK[i][0],LK[i+1][0],t),a=LIGHT[LK[i][1]],b=LIGHT[LK[i+1][1]],o={};for(const n in a)o[n]=mix(a[n],b[n],k);
 if(Math.abs(a.sun[0]-b.sun[0])>30){/* moon and sun change places only while neither lights anything */const u=1-ss(0,.44,k),v=ss(.46,1,k);o.sun=k<.45?a.sun:b.sun;for(const n of['sunC','glow'])o[n]=add(mul(a[n],u),b[n],v)}o.dir=sunD(...o.sun);return o}
let M,Hm,gl,W,H,prog={},tex={},fb={},vao,run=[],sk={},rib={},ov,oc,NT=0;
function ground(x,z){const fx=cl((x-M.x0)/(M.x1-M.x0))*(M.W-1),fy=cl((z-M.y0)/(M.y1-M.y0))*(M.H-1),i=Math.min(fx|0,M.W-2),j=Math.min(fy|0,M.H-2),a=fx-i,b=fy-j,q=j*M.W+i;
 return((Hm[q]*(1-a)+Hm[q+1]*a)*(1-b)+(Hm[q+M.W]*(1-a)+Hm[q+M.W+1]*a)*b-1950)*VE}
// the real line of Tatra 2, smoothed for riding (Catmull-Rom through the source points, then a short average)
function buildRun(){const P=M.hero,o=[];for(let i=0;i<P.length-1;i++){const a=P[Math.max(i-1,0)],b=P[i],c=P[i+1],d=P[Math.min(i+2,P.length-1)],n=Math.max(2,Math.hypot(c[0]-b[0],c[1]-b[1])/4|0);
  for(let k=0;k<n;k++){const t=k/n,f=j=>.5*(2*b[j]+(c[j]-a[j])*t+(2*a[j]-5*b[j]+4*c[j]-d[j])*t*t+(3*b[j]-a[j]-3*c[j]+d[j])*t*t*t);o.push([f(0),f(1)])}}
 let q=o;for(let r=0;r<3;r++)q=q.map((_,i)=>{let x=0,y=0,n=0;for(let k=-5;k<=5;k++){const p=q[cl(i+k,0,q.length-1)];x+=p[0];y+=p[1];n++}return[x/n,y/n]});
 let s=0;run=q.map((p,i)=>{if(i)s+=Math.hypot(p[0]-q[i-1][0],p[1]-q[i-1][1]);return[p[0],p[1],s]})}
function onRun(s){s=cl(s,0,run.at(-1)[2]-.01);let a=0,b=run.length-1;while(b-a>1){const m=(a+b)>>1;run[m][2]<=s?a=m:b=m}const p=run[a],q=run[b],k=(s-p[2])/(q[2]-p[2]);return[mix(p[0],q[0],k),mix(p[1],q[1],k)]}
const box=(a,n)=>{const p=[0];a.forEach((v,i)=>p.push(p[i]+v));return a.map((_,i)=>{const lo=Math.max(0,i-n),hi=Math.min(a.length,i+n+1);return(p[hi]-p[lo])/(hi-lo)})};
function buildSki(){ // giant-slalom turns at the speed and the lean a person can hold: about 75 km/h, one turn in a second and a half. Position by film time, 480 a second
 const F=480,out=[],sim=[];let s=612,c=0,ph=.9,nextSim=0;
 for(let i=0;i<F*7.6;i++){const t=T.ski-.6+i/F,slow=ss(T.slow0-.16,T.slow0+.14,t)*(1-ss(T.slow1-.14,T.slow1+.16,t)),rate=mix(1,.24,slow),v=mix(15,21,ss(T.ski-.2,T.ski+1.8,t));
  const p=onRun(s),n=onRun(s+16),m=onRun(s-16),h=nrm([n[0]-m[0],0,n[1]-m[1]]),amp=3.1*(1-ss(T.slow0-1.15,T.slow0-.15,t))+2.3*ss(T.slow1+.05,T.slow1+1.1,t),w=Math.sin(ph)*amp;
  const air=ss(T.slow0-.10,T.slow0+.22,t)*(1-ss(T.slow1-.24,T.slow1+.02,t)),ax=cl((t-T.slow0+.10)/(T.slow1-T.slow0+.12));
  out.push({s,x:p[0]-h[2]*w,z:p[1]+h[0]*w,cx:p[0]-h[2]*w*.5,cz:p[1]+h[0]*w*.5,jump:Math.pow(Math.sin(Math.PI*ax),.8)*1.2,air,slow,v,c,g:h});s+=v*rate/F;ph+=2*Math.PI/2.9*rate/F;c+=rate/F}
 const col=(k,n)=>{const a=box(box(out.map(o=>o[k]),n),n);out.forEach((o,i)=>o[k]=a[i])};
 out.forEach(o=>{o.y=ground(o.x,o.z);o.cy=ground(o.cx,o.cz)});col('y',14);col('cy',110);col('cx',60);col('cz',60);
 // heading and lean from the path itself, in the skier's own seconds
 out.forEach((o,i)=>{const a=out[Math.max(0,i-16)],b=out[Math.min(out.length-1,i+16)];o.an=Math.atan2(b.x-a.x,-(b.z-a.z))});for(let i=1;i<out.length;i++){while(out[i].an-out[i-1].an>Math.PI)out[i].an-=2*Math.PI;while(out[i].an-out[i-1].an<-Math.PI)out[i].an+=2*Math.PI}
 const an=out.map(o=>o.an);out.forEach((o,i)=>{const a=Math.max(0,i-24),b=Math.min(out.length-1,i+24);o.lean=Math.atan((an[b]-an[a])/(out[b].c-out[a].c)*o.v/9.8)*.80});col('lean',26);
 out.forEach(o=>{o.lean*=1-o.air;o.f=[Math.sin(o.an),0,-Math.cos(o.an)];o.y+=o.jump+.015;
  if(o.c>=nextSim){sim.push([0,0,0,0]);nextSim+=1/240;const q=sim.at(-1);q[0]=o.x;q[1]=o.y;q[2]=o.z;q[3]=o.air>.3?10:0}});
 let land=1e9;sim.forEach((q,i)=>{if(i&&sim[i-1][3]===10&&!q[3])land=i;if(!q[3]){const o=out.find(o=>o.c>=i/240)||out.at(-1);q[3]=i-land<50&&i>=land?20:o.lean}});
 sk={F,out,sim,t0:T.ski-.6}}
const S=t=>{const f=cl((t-sk.t0)*sk.F,0,sk.out.length-1.001),i=f|0,k=f-i,a=sk.out[i],b=sk.out[i+1],o={};for(const n in a)o[n]=mix(a[n],b[n],k);return o};
const tail=t=>{const s=S(t).s-.7;let i=Math.min(sk.out.length-1,((t-sk.t0)*sk.F)|0);while(i>0&&sk.out[i].s>s)i--;return sk.t0+i/sk.F};
// ---- the skier's body. Joints in the skier's frame: x right, y off the snow, z the way the skis point. Feet and hands are placed, knees and elbows follow.
function ik(a,b,l1,l2,to){let d=sub(b,a),D=len(d);const u=mul(d,1/D);D=cl(D,.05,(l1+l2)*.995);const x=(l1*l1-l2*l2+D*D)/(2*D),h=Math.sqrt(Math.max(l1*l1-x*x,0)),n=nrm(sub(to,mul(u,dot(to,u))));return add(add(a,u,x),n,h)}
function pose(o,t,F3,R3){const L=o.lean,a=o.air,sL=Math.sin(L),cL=Math.cos(L),load=Math.abs(sL),br=Math.sin(t*2.1)*.008;
 const hipH=mix(.86-.16*load,.66,a)+br,pel=[sL*hipH,cL*hipH,mix(-.17,-.24,a)],su=[sL,cL,0],J=[];const th=L*.42,pi=mix(.66,.80,a);
 const up=nrm([Math.sin(th),Math.cos(th)*Math.cos(pi),Math.sin(pi)]),r0=[Math.cos(th),-Math.sin(th),0],r1=nrm(sub(r0,mul(up,dot(r0,up)))),f1=cross(r1,up);
 const psi=cl(Math.atan2(dot(o.g,R3),dot(o.g,F3))*.8,-.5,.5)+a*.10,fw=add(mul(f1,Math.cos(psi)),r1,Math.sin(psi)),rt=sub(mul(r1,Math.cos(psi)),mul(f1,Math.sin(psi)));
 const flat=nrm([fw[0],0,fw[2]]),pr=[Math.cos(L*.55),-Math.sin(L*.55),0],ch=add(pel,up,.45),g=[-1,1];
 const foot=g.map(k=>[k*mix(.17,.12,a),a*(k>0?.05:0),k*sL*.11+a*(k>0?.07:-.04)]),ank=foot.map(f=>add(add(f,su,.165),[0,0,-.03])),hip=g.map(k=>add(pel,pr,k*.10));
 const knee=g.map((k,i)=>ik(hip[i],ank[i],.44,.43,[sL*.35+k*.10,.25,1]));
 const sho=g.map(k=>add(add(ch,rt,k*.185),up,.0));
 const hand=g.map(k=>{const p=add(add(add(pel,flat,mix(.50,.44,a)),[flat[2]*k,0,-flat[0]*k],mix(.36,.44,a)),[0,mix(.20,.25,a)+(k>0?1:-1)*sL*-.10,0]);p[1]=Math.max(p[1],.40);return p});
 const elb=g.map((k,i)=>ik(sho[i],hand[i],.30,.28,add(mul(rt,k*.8),[0,-.55,-.45])));
 const head=add(add(ch,up,.15),[0,.115,.05]),hf=nrm([flat[0],-.10,flat[2]]);
 const pole=g.map((k,i)=>{let d=nrm([k*.16,mix(-.42,-.30,a),-.88]);const lo=-(hand[i][1]-.04)/1.08;if(d[1]<lo)d=nrm([d[0],lo,d[2]]);return d});
 const sf=g.map(k=>nrm([k*a*.05,a*.13,1]));
 return new Float32Array([...hip,...knee,...ank,...sho,...elb,...hand,pel,ch,up,fw,rt,head,hf,...foot,su,...sf,...pole].flat())}
// ---- camera
const orbit=(c,r,az,y)=>{const a=az*Math.PI/180;return[c[0]+Math.sin(a)*r,y,c[2]-Math.cos(a)*r]};
function chase(t){const o=S(t),sl=s5(T.slow0-.55,T.slow0+.35,t)*(1-s5(T.slow1-.25,T.slow1+.75,t));
 const ang0=Math.atan2(-o.g[0],o.g[2]),sun=sunD(128,9);let ang1=Math.atan2(-sun[0],sun[2])-.20+(t-T.slow0)*.13;while(ang1-ang0>Math.PI)ang1-=2*Math.PI;while(ang1-ang0<-Math.PI)ang1+=2*Math.PI;
 const a=mix(ang0,ang1,sl),r=mix(5.6,5.5,sl),c=[o.cx+Math.sin(a)*r,0,o.cz-Math.cos(a)*r],g=ground(c[0],c[2]);c[1]=Math.max(g+mix(1.2,.45,sl),mix(o.cy+1.75,o.cy+.75,sl));
 const hh=.018;c[0]+=(Math.sin(t*3.1)+.5*Math.sin(t*7.3))*hh;c[1]+=(Math.sin(t*3.9+1)+.4*Math.sin(t*8.7))*hh;
 const look=add([mix(o.cx,o.x,sl),mix(o.cy+.95,o.cy+2.25,sl),mix(o.cz,o.z,sl)],o.g,mix(.35,4.5,Math.pow(cl(Math.cos(a-ang0)),16)));
 return{p:c,l:look,roll:-o.lean*.10*(1-sl)-.05*sl,fov:mix(mix(56,62,ss(T.ski,T.ski+1.5,t)),42,sl)}}
function A(t){ // storm, birth
 const k=s5(1.7,4.7,t),d=t*2.5;return{p:mix([-120+d,150+t*1.2,7350-d*2],[-1050,980,8150],k),l:mix([60,640+t*12,1500],[80,560,1900],k),roll:.012*Math.sin(t*1.1)*(1-k),fov:mix(56,43,k)}}
function C(t){const u=(t-T.runs)/(T.whip-T.runs+.6);const az=mix(196,226,s5(0,1,u)),c=[20,0,2550];return{p:orbit(c,mix(5700,4300,s5(0,1,u)),az,mix(1180,1900,s5(0,1,u))),l:mix([80,560,1900],[-60,430,2650],s5(0,.9,u)),roll:mix(0,-.07,s5(0,1,u)),fov:50}}
function E(t){const u=(t-T.out)/(T.burst-T.out),k=1-Math.pow(1-cl(u),3);const az=mix(214,200,k)-(t-T.burst)*1.1;return{p:orbit([-350,0,3000],mix(3000,4700,k),az,mix(900,1500,k)-(t>T.burst?(t-T.burst)*10:0)),l:[-250,mix(300,450,k),2750],roll:.05*(1-k),fov:50}}
function lerpC(a,b,k){return{p:mix(a.p,b.p,k),l:mix(a.l,b.l,k),roll:mix(a.roll,b.roll,k),fov:mix(a.fov,b.fov,k)}}
function camAt(t){let c;
 if(t<T.runs-.5)c=A(t);else if(t<T.whip)c=lerpC(A(t),C(t),s5(T.runs-.5,T.runs+1.1,t));
 else if(t<T.ski+.12){const k=s5(T.whip,T.ski+.12,t),a=C(t),b=chase(t);c=lerpC(a,b,k);const d0=len(sub(a.p,a.l)),e=Math.pow(1-k,1.6);c.p=add(b.p,sub(a.p,b.p),e);c.p[1]=Math.max(c.p[1],ground(c.p[0],c.p[2])+1.2*k+20*(1-k));c.roll+=Math.sin(k*Math.PI)*.55}
 else if(t<T.out)c=chase(t);
 else if(t<T.out+1.15){const k=s5(T.out,T.out+1.15,t),a=chase(Math.min(t,T.out+.5)),b=E(t);c=lerpC(a,b,k);c.p=add(a.p,sub(b.p,a.p),Math.pow(k,1.5));c.p[1]=Math.max(c.p[1],ground(c.p[0],c.p[2])+1.2+200*k);c.roll+=Math.sin(k*Math.PI)*-.35}
 else c=E(t);
 if(t>T.burst){const k=s5(T.burst+.15,T.burst+1.7,t);c.l=add(c.l,[0,1830*k,0]);}
 // the blow of the birth
 const b=t-T.boom;if(b>0&&b<1.6){const a=Math.exp(-b*3.2)*26;c.l=add(c.l,[Math.sin(t*71)*a*2,Math.sin(t*83)*a*3,0])}
 const f=nrm(sub(c.l,c.p));let r=nrm(cross(f,[0,1,0])),u=cross(r,f);const cr=Math.cos(c.roll),sr=Math.sin(c.roll);const R=add(mul(r,cr),u,sr),U=add(mul(u,cr),r,-sr);
 const ty=Math.tan(c.fov*Math.PI/360);return{p:c.p,f,r:R,u:U,tan:[ty*W/H,ty]}}
// ---- gl helpers
function sh(type,src){const s=gl.createShader(type);gl.shaderSource(s,src);gl.compileShader(s);if(!gl.getShaderParameter(s,gl.COMPILE_STATUS))throw new Error(gl.getShaderInfoLog(s));return s}
function mk(n,v,f){const p=gl.createProgram();gl.attachShader(p,sh(gl.VERTEX_SHADER,v));gl.attachShader(p,sh(gl.FRAGMENT_SHADER,f));gl.linkProgram(p);if(!gl.getProgramParameter(p,gl.LINK_STATUS))throw new Error(n+gl.getProgramInfoLog(p));const u={};for(let i=0;i<gl.getProgramParameter(p,gl.ACTIVE_UNIFORMS);i++){const a=gl.getActiveUniform(p,i);u[a.name]=[gl.getUniformLocation(p,a.name),a.type]}prog[n]={p,u}}
function t2(w,h,i,f,ty,d,flt,wr){const t=gl.createTexture();gl.bindTexture(gl.TEXTURE_2D,t);gl.pixelStorei(gl.UNPACK_ALIGNMENT,1);gl.texImage2D(gl.TEXTURE_2D,0,i,w,h,0,f,ty,d);for(const k of[gl.TEXTURE_MIN_FILTER,gl.TEXTURE_MAG_FILTER])gl.texParameteri(gl.TEXTURE_2D,k,flt);for(const k of[gl.TEXTURE_WRAP_S,gl.TEXTURE_WRAP_T])gl.texParameteri(gl.TEXTURE_2D,k,wr||gl.CLAMP_TO_EDGE);t.w=w;t.h=h;return t}
function fbo(...ts){const f=gl.createFramebuffer();gl.bindFramebuffer(gl.FRAMEBUFFER,f);ts.forEach((t,i)=>gl.framebufferTexture2D(gl.FRAMEBUFFER,gl.COLOR_ATTACHMENT0+i,gl.TEXTURE_2D,t,0));gl.drawBuffers(ts.map((_,i)=>gl.COLOR_ATTACHMENT0+i));if(gl.checkFramebufferStatus(gl.FRAMEBUFFER)!==gl.FRAMEBUFFER_COMPLETE)throw new Error('fbo');return{f,w:ts[0].w,h:ts[0].h,t:ts}}
function use(n,target,un){const P=prog[n];gl.useProgram(P.p);gl.bindFramebuffer(gl.FRAMEBUFFER,target?target.f:null);const w=target?target.w:W,h=target?target.h:H;gl.viewport(0,0,w,h);un={uRes:[w,h],...un};let k=0;
 for(const a in P.u){const[l,ty]=P.u[a],v=un[a];if(v===undefined){if(!P.warn)console.log('unset',n,a);continue}
  if(ty===gl.SAMPLER_2D||ty===gl.UNSIGNED_INT_SAMPLER_2D){gl.activeTexture(gl.TEXTURE0+k);gl.bindTexture(gl.TEXTURE_2D,v);gl.uniform1i(l,k++)}else if(ty===gl.FLOAT)gl.uniform1f(l,v);else if(ty===gl.FLOAT_VEC2)gl.uniform2fv(l,v);else if(ty===gl.FLOAT_VEC3)gl.uniform3fv(l,v);else gl.uniform4fv(l,v)}P.warn=1}
const tri=()=>{gl.bindVertexArray(vao);gl.drawArrays(gl.TRIANGLES,0,3)};
function ribbon(n,segs){const d=[];for(const g of segs)for(const[e,s]of[[0,-1],[1,-1],[1,1],[0,-1],[1,1],[0,1]])d.push(...g.a,...g.b,...g.c,s,e?g.t1:g.t0,0,e,0);
 let R=rib[n];if(!R){R=rib[n]={v:gl.createVertexArray(),b:gl.createBuffer()};gl.bindVertexArray(R.v);gl.bindBuffer(gl.ARRAY_BUFFER,R.b);[[3,0],[3,12],[4,24],[4,40]].forEach(([k,o],i)=>{gl.enableVertexAttribArray(i);gl.vertexAttribPointer(i,k,gl.FLOAT,false,56,o)})}
 gl.bindBuffer(gl.ARRAY_BUFFER,R.b);gl.bufferData(gl.ARRAY_BUFFER,new Float32Array(d),gl.DYNAMIC_DRAW);R.n=d.length/14}
const SPEED=['#A98BEE','#8F66E8','#7C4FE0','#B02FC4','#E0246E'].map(hex);
async function init(cv,scale){W=cv.width=Math.round(1080*scale);H=cv.height=Math.round(1920*scale);
 gl=cv.getContext('webgl2',{antialias:false,preserveDrawingBuffer:true,alpha:false});for(const e of['EXT_color_buffer_float','OES_texture_float_linear'])if(!gl.getExtension(e))throw new Error(e);
 const g=async f=>(await fetch('gen/'+f)).arrayBuffer();M=await(await fetch('gen/meta.json')).json();const hb=await g('height.f32');Hm=new Float32Array(hb);
 await Promise.all([900,800,700,500].map(w=>document.fonts.load(`${w} 80px Heebo`,'שלום Gudi')));
 tex.H=t2(M.W,M.H,gl.R32F,gl.RED,gl.FLOAT,Hm,gl.LINEAR);tex.run=t2(M.FW,M.FH,gl.RG32F,gl.RG,gl.FLOAT,new Float32Array(await g('runs.f32')),gl.LINEAR);
 tex.id=t2(M.FW,M.FH,gl.R8UI,gl.RED_INTEGER,gl.UNSIGNED_BYTE,new Uint8Array(await g('runsid.u8')),gl.NEAREST);
 // tiling fractal noise, 512
 {const N=512,a=new Float32Array(N*N);let sd=9;const rnd=()=>(sd=(sd*16807)%2147483647)/2147483647;let am=1,sum=0;for(let c=8;c<=256;c*=2){const G=new Float32Array(c*c).map(rnd);for(let y=0;y<N;y++)for(let x=0;x<N;x++){const u=x*c/N,v=y*c/N,i=u|0,j=v|0,q=e=>e*e*(3-2*e),f=q(u-i),h=q(v-j),I=(i+1)%c,J=(j+1)%c;a[y*N+x]+=am*((G[j*c+i]*(1-f)+G[j*c+I]*f)*(1-h)+(G[J*c+i]*(1-f)+G[J*c+I]*f)*h)}sum+=am;am*=.5}
  let lo=1e9,hi=-1e9;a.forEach(v=>{lo=Math.min(lo,v);hi=Math.max(hi,v)});tex.noise=t2(N,N,gl.R32F,gl.RED,gl.FLOAT,a.map(v=>(v-lo)/(hi-lo)),gl.LINEAR,gl.REPEAT)}
 buildRun();buildSki();
 {const n=sk.sim.length,h=Math.ceil(n/512),a=new Float32Array(512*h*4);sk.sim.forEach((p,i)=>a.set(p,i*4));tex.path=t2(512,h,gl.RGBA32F,gl.RGBA,gl.FLOAT,a,gl.NEAREST)}
 // the name, as places for the snow
 {const c=document.createElement('canvas');c.width=1100;c.height=520;const x=c.getContext('2d');x.font='900 400px Heebo';x.textAlign='center';x.textBaseline='alphabetic';x.fillText('Gudi',550,360);const d=x.getImageData(0,0,1100,520).data,q=[];for(let y=0;y<520;y++)for(let i=0;i<1100;i++)if(d[(y*1100+i)*4+3]>127)q.push([i-550,230-y]);
  let sd=5;const rnd=()=>(sd=(sd*16807)%2147483647)/2147483647;const h=256,a=new Float32Array(512*h*2);for(let i=0;i<512*h;i++){const p=q[rnd()*q.length|0];a[i*2]=p[0]+rnd()-.5;a[i*2+1]=p[1]+rnd()-.5}tex.name=t2(512,h,gl.RG32F,gl.RG,gl.FLOAT,a,gl.NEAREST)}
 mk('shadow',VS,FS_SHADOW);mk('pre',VS,FS_PRE);mk('scene',VS,FS_SCENE);mk('rib',VS_RIB,FS_RIB);mk('snow',VS_SNOW,FS_SNOW);mk('down',VS,FS_DOWN);mk('up',VS,FS_UP);mk('blur',VS,FS_BLUR);mk('final',VS,FS_FINAL);
 vao=gl.createVertexArray();const F=(w,h)=>t2(w,h,gl.RGBA16F,gl.RGBA,gl.HALF_FLOAT,null,gl.LINEAR);
 fb.shadow=fbo(F(560,740));fb.pre=fbo(t2(W>>2,H>>2,gl.R32F,gl.RED,gl.FLOAT,null,gl.NEAREST));fb.depth=t2(W,H,gl.R32F,gl.RED,gl.FLOAT,null,gl.NEAREST);const c=F(W,H);fb.scene=fbo(c,fb.depth);fb.col=fbo(c);fb.mb=fbo(F(W,H));
 fb.d=[];fb.u=[];for(let i=1;i<=7;i++){fb.d.push(fbo(F(W>>i,H>>i)));fb.u.push(fbo(F(W>>i,H>>i)))}
 ov=document.createElement('canvas');ov.width=W;ov.height=H;oc=ov.getContext('2d');tex.ov=t2(W,H,gl.RGBA8,gl.RGBA,gl.UNSIGNED_BYTE,null,gl.LINEAR);
 // tracks of the skis, and apart from them the line of the whole descent as the app draws it
 const tr=[],tw=[],E_=run.at(-1)[2],so=S(T.out+.1).s;for(let i=0;i<sk.out.length-6;i+=6){const a=sk.out[i],b=sk.out[i+6];if(a.air>.25||b.air>.25)continue;const t0=sk.t0+i/sk.F;for(const g of[-.17,.17])tw.push({a:[a.x-a.f[2]*g,a.y-a.jump+.02,a.z+a.f[0]*g],b:[b.x-b.f[2]*g,b.y-b.jump+.02,b.z+b.f[0]*g],c:SPEED[1],t0,t1:t0+6/sk.F})}
 const tp=s=>{const p=onRun(s),n=onRun(s+12),m=onRun(s-12),h=nrm([n[0]-m[0],0,n[1]-m[1]]),w=Math.sin(s/30)*8*ss(0,120,s)*ss(E_,E_-120,s),x=p[0]-h[2]*w,z=p[1]+h[0]*w;return[x,ground(x,z)+.6,z]},tm=s=>s<so?T.out-.5+s/so*.4:T.out+.1+Math.pow((s-so)/(E_-so),.8)*(T.burst-T.out-.75);
 for(let s=4;s<E_-6;s+=5){const v=cl(2.1+1.4*Math.sin(s/210)+.9*Math.sin(s/83+1),0,3.99),j=v|0;tr.push({a:tp(s),b:tp(s+5),c:mix(SPEED[j],SPEED[Math.min(j+1,4)],v-j),t0:tm(s),t1:tm(s+5)});}ribbon('trail',tr);ribbon('tracks',tw);
 // cables: straight between the stations in the data, sampled so that they clear the ground
 M.lifts.forEach(l=>{const P=l.p,o=[];for(let i=0;i<P.length-1;i++){const n=Math.max(1,Math.hypot(P[i+1][0]-P[i][0],P[i+1][1]-P[i][1])/60|0);for(let k=0;k<n;k++){const x=mix(P[i][0],P[i+1][0],k/n),z=mix(P[i][1],P[i+1][1],k/n);o.push([x,ground(x,z)+16,z])}}const e=P.at(-1);o.push([e[0],ground(...e)+16,e[1]]);if(o[0][1]>o.at(-1)[1])o.reverse();l.c=o});
 const cb=[];M.lifts.forEach(l=>{const n=l.c.length-1;for(let i=0;i<n;i++)cb.push({a:l.c[i],b:l.c[i+1],c:[.55,.62,.85],t0:i/n,t1:(i+1)/n})});ribbon('cable',cb);
 await gl.finish()}
function cabins(t,on,eye){const s=[];M.lifts.forEach((l,q)=>{const n=l.c.length-1,L=n*60,k=Math.round(L/130);for(let i=0;i<k;i++)for(const d of[1,-1]){let f=((i+(d>0?0:.5))/k+d*t*70/L+q*.13)%1;if(f<0)f+=1;if(f>on)continue;const g=f*n,j=Math.min(g|0,n-1),p=mix(l.c[j],l.c[j+1],g-j),v=nrm(sub(l.c[j+1],l.c[j]));p[0]+=-v[2]*d*4;p[2]+=v[0]*d*4;if(len(sub(p,eye))>160)s.push({a:add(p,v,-5),b:add(p,v,5),c:[1.,.78,.42],t0:.5,t1:.5})}});ribbon('cab',s);return s.length}
function project(c,P){const v=sub(P,c.p),z=dot(v,c.f);return[(dot(v,c.r)/z/c.tan[0]*.5+.5)*1080,(.5-dot(v,c.u)/z/c.tan[1]*.5)*1920,z]}
// ---- words. They grow from behind a line and then stand still; nothing slides sideways.
function word(t,t0,t1,txt,y,size,o={}){if(t<t0||t>t1)return;const x=oc,k=o.now?1:exO(t0,t0+.42,t),out=1-ss(t1-.16,t1,t);x.save();x.font=`${o.w||900} ${size}px Heebo`;x.textAlign='center';x.textBaseline='alphabetic';x.direction=o.ltr?'ltr':'rtl';
 const h=size*1.12;x.beginPath();x.rect(0,y-h*.92,1080,h*1.34);if(!o.now&&t<t0+.42)x.clip();x.globalAlpha=out*cl(k*1.6);const cx=o.x||540;x.translate(cx,y+(1-k)*h);
 x.shadowColor=o.sh||'rgba(6,11,22,.62)';x.shadowBlur=size*.30*(W/1080);x.shadowOffsetY=0;x.fillStyle=o.c||'#fff';x.fillText(txt,0,0);x.shadowBlur=size*.07*(W/1080);x.fillText(txt,0,0);x.restore()}
function pill(t,t0,t1,c){if(t<t0||t>t1)return;const m=onRun(1050),P=project(c,[m[0],ground(...m)+6,m[1]]),x=oc,k=exO(t0,t0+.4,t),a=1-ss(t1-.15,t1,t);if(P[2]<0)return;const top=P[1]-150*k;x.save();x.globalAlpha=a*cl(k*2);x.strokeStyle='#fff';x.lineWidth=5;x.beginPath();x.moveTo(P[0],P[1]);x.lineTo(P[0],top);x.stroke();x.fillStyle='#fff';x.beginPath();x.arc(P[0],P[1],11,0,7);x.fill();x.fillStyle='#1B6FDB';x.beginPath();x.arc(P[0],P[1],6,0,7);x.fill();
 x.font='800 50px Heebo';x.direction='rtl';const s='Tatra 2 · מסלול כחול',w=x.measureText(s).width+68;const cx=cl(P[0],w/2+50,1030-w/2);x.shadowColor='rgba(6,11,22,.6)';x.shadowBlur=26;x.fillStyle='#1B6FDB';x.beginPath();x.roundRect(cx-w/2,top-88,w,88,26);x.fill();x.shadowBlur=0;x.lineWidth=5;x.stroke();x.fillStyle='#fff';x.textAlign='center';x.textBaseline='middle';x.fillText(s,cx,top-42);x.restore()}
function words(t,c){oc.setTransform(W/1080,0,0,H/1920,0,0);oc.clearRect(0,0,1080,1920);const L='#C9B4FF';
 word(t,-1,1.98,'טסים לסקי',560,186,{now:1});word(t,-1,1.98,'בגודאורי?',752,186,{now:1,c:L});word(t,-1,1.98,'גאורגיה',868,74,{now:1,w:700});
 word(t,2.75,4.75,'זה ההר',470,230);
 word(t,5,7.45,'אלה המסלולים',430,134);
 pill(t,6.0,7.45,c);
 word(t,8.45,11.0,'אתם גולשים',470,156);
 word(t,11.25,13.2,'האפליקציה',400,150);word(t,11.4,13.2,'מקליטה',560,176,{c:L});
 word(t,13.85,15.6,'ובסוף היום',305,128);word(t,14,15.6,'רואים הכול',446,156,{c:L});
 word(t,17.3,99,'האפליקציה לגולשים בגודאורי',1010,72,{w:800});
 word(t,17.55,99,'בעברית · בחינם',1112,72,{w:800,c:L});
 word(t,17.8,99,'לאנדרואיד ולאייפון',1204,60,{w:700});
 gl.bindTexture(gl.TEXTURE_2D,tex.ov);gl.pixelStorei(gl.UNPACK_PREMULTIPLY_ALPHA_WEBGL,false);gl.texImage2D(gl.TEXTURE_2D,0,gl.RGBA8,gl.RGBA,gl.UNSIGNED_BYTE,ov)}
function draw(t){const SH=.55,dt=1/30,c=camAt(t),pc=camAt(t-dt),L=light(t);
 const col=t>T.burst?t-T.burst:-1;const rise=t<T.burst?(t<T.boom?-9:t>T.boom+4?9:t-T.boom):9;const sink=col>0?Math.max(1-s5(.05,1.25,col),s5(1.5,2.9,col)):1;
 const o=t>sk.t0?S(t):null,skOn=t>7.62&&t<T.out+.75?1:0;let F=[0,0,1],U=[0,1,0],R=[1,0,0],J=new Float32Array(90);if(o){const hr=[-o.f[2],0,o.f[0]],sl=(d,e)=>(ground(o.x+d[0]*e,o.z+d[2]*e)-ground(o.x-d[0]*e,o.z-d[2]*e))/(2*e)*(1-o.air*.8);
  F=nrm([o.f[0],sl(o.f,5),o.f[2]]);R=nrm([hr[0],sl(hr,5),hr[2]]);U=nrm(cross(R,F));R=cross(F,U);J=pose(o,t,F,R)}
 const front=t<T.runs+.3?1e4:mix(3300,1900,Math.pow(cl((t-T.runs-.3)/1.75),.85));
 const cm={uH:tex.H,uRun:tex.run,uNoise:tex.noise,uRunId:tex.id,uHB:[M.x0,M.y0,M.x1,M.y1],uFB:[M.fx0,M.fy0,M.fx1,M.fy1],uVE:VE*Math.max(sink,.0001),uT:t,uRise:rise,uDet:1,uCam:c.p,uF:c.f,uR:c.r,uU:c.u,uTan:c.tan,uPCam:pc.p,uPF:pc.f,uPR:pc.r,uPU:pc.u,uDepth:fb.depth,
  uSun:L.dir,uSunC:L.sunC,uAmb:L.amb,uZen:L.zen,uHor:L.hor,uGlow:L.glow,uStars:L.stars,uFog:L.fog,uSB:[-3400,-1800,3400,7200],uShadow:fb.shadow.t[0],uPre:fb.pre.t[0],
  uLine:t>T.burst?Math.max(1-ss(0,.5,col),ss(2.5,3.4,col)*.85):1,uFront:col>2?mix(3300,1900,ss(2.4,3.7,col)):front,uChase:ss(7.4,7.75,t)*(1-ss(T.out+.1,T.out+.7,t)),uShock:t>T.boom&&t<T.boom+2.2?(t-T.boom)*2900:0,uTrailGlow:0,uSk:o?[o.x,o.y,o.z]:[0,-1e4,0],uSkF:F,uSkU:U,uSkR:R,uSkOn:skOn,'uJ[0]':J,uStorm:1-ss(T.boom,T.boom+.9,t),uAirS:o?o.air:0};
 gl.disable(gl.BLEND);use('shadow',fb.shadow,cm);tri();use('pre',fb.pre,cm);tri();use('scene',fb.scene,cm);tri();
 use('blur',fb.mb,{...cm,uS:fb.scene.t[0],uSh:SH});tri();
 gl.enable(gl.BLEND);gl.blendFunc(gl.ONE,gl.ONE_MINUS_SRC_ALPHA);
 const R0=(n,un)=>{use('rib',fb.mb,{...cm,uNow:0,uI:1,uMode:0,uBias:.004,uPx:H/1920*3,uW:.5,...un});gl.bindVertexArray(rib[n].v);gl.drawArrays(gl.TRIANGLES,0,rib[n].n)};
 const lf=ss(T.runs+.9,T.runs+2.4,t)*(1-ss(T.burst,T.burst+.25,t));if(lf>0){R0('cable',{uMode:1,uNow:lf*1.02,uI:.55,uPx:H/1920*1.3,uW:.12});if(cabins(t,lf,c.p))R0('cab',{uMode:1,uNow:1,uI:5,uPx:H/1920*2.6,uW:1.4})}
 if(col>3.1)R0('trail',{uNow:99,uI:1.1*ss(3.1,3.7,col),uPx:H/1920*9,uW:.5,uBias:.02});if(t>T.ski&&t<T.burst+.4){const far=ss(T.out+.22,T.out+.75,t),fd=1-ss(T.burst,T.burst+.3,t);if(far<1)R0('tracks',{uNow:tail(t),uI:.40*(1-far),uPx:H/1920*1.6,uW:.042});if(far>0)R0('trail',{uNow:t+.004,uI:1.35*far*fd,uPx:H/1920*mix(4,13,far),uW:.5,uBias:mix(.004,.02,far)})}
 const N=(n,un)=>{use('snow',fb.mb,{...cm,uTxt:tex.name,uPath:tex.path,uSnowT:wt(t),uSh:wt(t)-wt(t-dt*SH),uShC:t<T.boom?mix(.48,1,ss(1.55,1.95,t)):1-.6*(o&&t<T.out?o.slow:0),uMode:0,uBurst:T.burst,uAmt:1,uTxW:512,uPathN:sk.sim.length,uSim:0,uSimP:0,uWind:[0,0,0],uTC:[0,0,0],uTR:[1,0,0],uTU:[0,1,0],uTint:[0,0,0],...un});gl.bindVertexArray(vao);gl.drawArraysInstanced(gl.TRIANGLES,0,6,n)};
 const st=t<T.boom?1:t<5?mix(.9,.10,ss(T.boom,T.boom+1.3,t)):t<T.ski?.10:t<T.out?.42-.12*(o?o.slow:0):.12;
 const wind=[6.4,-2.1,2.6],wt=x=>x<sk.t0?x:sk.t0+S(x).c+Math.max(0,x-T.ski-7);N(t<T.boom+1.3?131072:40000,{uWind:wind,uAmt:st,uTint:mix([0,0,0],[.075,.078,.13],1-ss(T.boom,T.boom+.8,t))});
 if(o&&t>T.ski&&t<T.out+.9){const p=S(t-dt*SH);N(36000,{uMode:1,uSim:o.c,uSimP:p.c,uShC:1-.6*o.slow,uSnowT:t,uSh:dt*SH,uAmt:.9})}
 if(col>0){const D=620,k=D*c.tan[0]*2/1100*.86,ctr=add(add(c.p,c.f,D),c.u,D*c.tan[1]*(1-2*.40));N(131072,{uMode:2,uTC:ctr,uTR:mul(c.r,k),uTU:mul(c.u,k),uSnowT:t,uSh:dt*SH,uShC:1,uAmt:.95,uTint:mix([.0,.0,.0],[.50,.45,.82],ss(0,.5,col))})}
 gl.disable(gl.BLEND);
 let s=fb.mb.t[0];fb.d.forEach((d,i)=>{use('down',d,{uS:s,uTh:i?0:1.5});tri();s=d.t[0]});for(let i=5;i>=0;i--){use('up',fb.u[i],{uS:fb.d[i].t[0],uB:i===5?fb.d[6].t[0]:fb.u[i+1].t[0],uK:.85});tri()}
 words(t,c);const b=t-T.boom,b2=t-T.burst,fl=(b>=0?Math.exp(-b*10)*.9:0)+(b2>=0?Math.exp(-b2*7)*.8:0);
 use('final',null,{uS:fb.mb.t[0],uB:fb.u[0].t[0],uTx:tex.ov,uExp:L.exp,uFlash:fl,uFlashC:[.62,.48,1.],uT:t%1.7,uAb:(b>=0?Math.exp(-b*4)*.10:0)+(b2>=0?Math.exp(-b2*4)*.08:0)+(t>T.ski&&t<T.out?.006:.004),uBl:.075,uFade:1});tri();gl.finish()}
