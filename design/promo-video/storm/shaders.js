// GLSL of the film. World: X east, Y up (metres above 1950 m, times VE), Z south.
const COMMON=`#version 300 es
precision highp float;precision highp int;precision highp sampler2D;
uniform sampler2D uH,uRun,uNoise;uniform highp usampler2D uRunId;
uniform vec4 uHB,uFB;uniform float uVE,uT,uRise,uDet;
uniform vec3 uCam,uF,uR,uU;uniform vec2 uTan,uRes;
float n2(vec2 p){return texture(uNoise,p).r;}
float riseF(vec2 p){float t=uRise-length(p-vec2(150.,900.))/4600.-(n2(p/2600.)*.6+n2(p/900.)*.4-.5)*.55-.05;if(t<=0.)return 0.;if(t>3.4)return 1.;return 1.-exp(-3.1*t)*(cos(4.6*t)+.67*sin(4.6*t));}
float terr0(vec2 p){vec2 u=(p-uHB.xy)/(uHB.zw-uHB.xy);vec2 e=min(p-uHB.xy,uHB.zw-p);
  float k=smoothstep(0.,1700.,min(e.x,e.y));
  float h=(texture(uH,clamp(u,0.,1.)).r-1950.)*uVE;h=mix(-500.,h,k);
  return uRise>4.?h:h*riseF(p);}
float cloudH(vec2 p){vec2 w=vec2(uT*.0012,uT*.0005);float a=n2(p/5200.+w)*.6+n2(p/1700.-w*2.)*.28+n2(p/520.+w*3.)*.12;return -250.+a*300.;}
vec2 runF(vec2 p){vec2 u=(p-uFB.xy)/(uFB.zw-uFB.xy);if(any(lessThan(u,vec2(0.)))||any(greaterThan(u,vec2(1.))))return vec2(1e3,0.);return texture(uRun,u).rg;}
int runC(vec2 p){vec2 u=(p-uFB.xy)/(uFB.zw-uFB.xy);return int(texelFetch(uRunId,ivec2(clamp(u,0.,1.)*vec2(textureSize(uRunId,0)-1)+.5),0).r);}
float detail(vec2 p,float d){float m=smoothstep(34.,95.,d);return ((n2(p/310.)-.5)*9.+(n2(p/83.)-.5)*3.2)*m+(n2(p/21.)-.5)*mix(.12,.9,m);}
vec3 rayD(vec2 q){return normalize(uF+uR*q.x*uTan.x+uU*q.y*uTan.y);}
`;
const VS=`#version 300 es
void main(){vec2 p=vec2((gl_VertexID<<1)&2,gl_VertexID&2);gl_Position=vec4(p*2.-1.,0.,1.);}`;
// shadow factor of the key light on the ground, from above
const FS_SHADOW=COMMON+`uniform vec3 uSun;uniform vec4 uSB;out vec4 o;
void main(){vec2 p=mix(uSB.xy,uSB.zw,gl_FragCoord.xy/uRes);float y=terr0(p)+3.;float s=1.;float t=14.;vec2 dh=uSun.xz;
 for(int i=0;i<44;i++){vec2 q=p+dh*t;float yy=y+uSun.y*t;float h=terr0(q);s=min(s,.5+(yy-h)/(t*.045+2.));if(s<=0.||yy>2000.)break;t*=1.135;t+=6.;}
 s=clamp(s,0.,1.);o=vec4(s*s*(3.-2.*s));}`;
const MARCH=`
float march(vec3 ro,vec3 rd,float t,float cone,int N,bool fine){
 float top=1400.*uVE;if(ro.y>top){if(rd.y>=0.)return 1e6;t=max(t,(top-ro.y)/rd.y);}
 for(int i=0;i<N;i++){vec3 p=ro+rd*t;if(p.y>top&&rd.y>0.)return 1e6;
  float h=max(terr0(p.xz),cloudH(p.xz));float d=p.y-h;
  if(fine&&t<900.&&d<12.)d-=detail(p.xz,runF(p.xz).x)*uDet*smoothstep(900.,500.,t);
  if(d<cone*t+.004)return t;t+=max(d*(fine?.5:.55),.02+t*.0006);if(t>19000.)return 1e6;}
 return t;}`;
const FS_PRE=COMMON+MARCH+`out vec4 o;void main(){vec2 q=gl_FragCoord.xy/uRes*2.-1.;o=vec4(march(uCam,rayD(q),.3,uTan.y/uRes.y*3.2,110,false));}`;
const FS_SCENE=COMMON+MARCH+`
uniform sampler2D uPre,uShadow;uniform vec4 uSB;uniform vec3 uSun,uSunC,uAmb,uZen,uHor,uGlow;uniform float uStars,uFog,uLine,uFront,uChase,uShock,uTrailGlow;
uniform vec3 uSk,uSkF,uSkU,uSkR;uniform float uSkOn,uAir,uTuck,uSkSide;
layout(location=0) out vec4 o;layout(location=1) out vec4 oz;
float h1(vec2 p){p=fract(p*vec2(123.34,456.21));p+=dot(p,p+45.32);return fract(p.x*p.y);}
vec3 sky(vec3 d){float e=max(d.y,0.);float sd=max(dot(d,uSun),0.);
 vec3 c=mix(uHor,uZen,1.-exp(-e*3.6));c+=uGlow*(pow(sd,5.)*.35+pow(sd,40.)*.7+pow(sd,900.)*9.)*smoothstep(-.12,.05,uSun.y);
 vec2 a=vec2(atan(d.x,-d.z)*90.,asin(clamp(d.y,-1.,1.))*90.);
 for(int k=0;k<2;k++){vec2 g=a*(k==0?1.:2.1);vec2 i=floor(g);float r=h1(i+float(k)*17.);vec2 f=fract(g)-.5-.35*vec2(h1(i+3.)-.5,h1(i+7.)-.5);
  c+=uStars*step(.86,r)*(k==0?1.5:.6)*exp(-dot(f,f)*(k==0?260.:140.))*(.4+.6*h1(i+9.))*smoothstep(.02,.3,d.y)*vec3(.85,.9,1.);}
 // far ridges of the Caucasus, painted (not measured)
 float az=atan(d.x,-d.z);for(int k=2;k>=0;k--){float fk=float(k);vec2 q=vec2(az*(.55+fk*.3)+fk*.37,.13+fk*.21);
  float r=(1.-abs(2.*n2(q*.5)-1.))*.6+(1.-abs(2.*n2(q*1.7)-1.))*.28+n2(q*6.)*.1;float y=-.055+r*(.095+.03*fk);
  float m=smoothstep(.0016,-.0016,d.y-y);float l=n2(q*5.+vec2(0.,d.y*3.));vec3 rc=mix(uHor*.95,uZen*.7+uAmb*.35,.55-.16*fk)+uSunC*.07*smoothstep(.45,.75,l);
  c=mix(c,mix(uHor,rc,smoothstep(-.04,.05,d.y)),m*.92);}
 return c;}
// ---- skier: capsules in the body frame (x right, y up, z forward)
float cap(vec3 p,vec3 a,vec3 b,float r,float r2){vec3 pa=p-a,ba=b-a;float h=clamp(dot(pa,ba)/dot(ba,ba),0.,1.);return length(pa-ba*h)-mix(r,r2,h);}
float sm(float a,float b,float k){float h=max(k-abs(a-b),0.)/k;return min(a,b)-h*h*k*.25;}
vec2 mn(vec2 a,vec2 b){return a.x<b.x?a:b;}
vec2 sk(vec3 p){float tk=uTuck,a=uAir,s=uSkSide;
 float kn=.5-.08*tk;vec3 hip=vec3(-.10*s,.80-.16*tk+.04*a,-.26);vec3 sh=vec3(-.02*s,1.24-.26*tk,.10+.10*tk);
 vec2 d=vec2(1e3,0.);
 for(int i=0;i<2;i++){float g=i==0?-1.:1.;float sp=.15+.05*a;vec3 ft=vec3(g*sp,.10,0.);
  vec3 kp=vec3(g*sp-.13*s,kn,.24);
  float leg=sm(cap(p,ft+vec3(0,.05,0),kp,.078,.082),cap(p,kp,hip+vec3(g*.09,0,0),.085,.125),.09);d=mn(d,vec2(leg,2.));
  d=mn(d,vec2(cap(p,ft+vec3(0,.0,-.10),ft+vec3(0,.0,.12),.075,.07),5.));
  vec3 q=p-ft-vec3(0.,-.075,.12);float ta=a*(i==0?.16:-.10);q.xz=mat2(cos(ta),-sin(ta),sin(ta),cos(ta))*q.xz;q.y-=.10*smoothstep(.55,.95,q.z)+.03*smoothstep(.6,.9,-q.z);
  vec3 b=abs(q)-vec3(.052-.012*smoothstep(.2,.0,abs(q.z)),.012,.88);d=mn(d,vec2(length(max(b,0.))+min(max(b.x,max(b.y,b.z)),0.)-.008,3.));
  vec3 s0=sh+vec3(g*.19,-.03,0.);vec3 el=s0+vec3(g*(.17+.16*a),-.20+.16*a,.10);vec3 ha=el+vec3(g*(.02+.16*a),-.03+.08*a,.27);
  float arm=sm(cap(p,s0,el,.075,.062),cap(p,el,ha,.062,.05),.08);d=mn(d,vec2(arm,7.));d=mn(d,vec2(length(p-ha)-.065,5.));
  vec3 pv=normalize(vec3(g*.16,-.62+.12*tk,-.72));d=mn(d,vec2(cap(p,ha-pv*.10,ha+pv*.98,.014,.010),5.));{vec3 bq=p-ha-pv*.90;float al=dot(bq,pv);d=mn(d,vec2(length(vec2(max(length(bq-pv*al)-.04,0.),al))-.008,5.));}}
 float to=sm(cap(p,hip,sh,.165,.185),cap(p,sh+vec3(-.15,0,0),sh+vec3(.15,0,0),.09,.09),.10);d=mn(d,vec2(to,1.));
 vec3 hd=sh+vec3(0.,.27,.09);d=mn(d,vec2(cap(p,hd,hd+vec3(0,.02,-.05),.135,.13),4.));
 vec3 gq=p-hd-vec3(0.,-.01,.085);d=mn(d,vec2(length(gq*vec3(1.,1.5,1.))-.085,6.));
 d=mn(d,vec2(cap(p,hip+vec3(-.15,.0,0.),hip+vec3(.15,0.,0.),.10,.10),2.));
 return d;}
vec3 lc(int c){return c==1?vec3(.10,.72,.32):c==2?vec3(.055,.24,1.):c==3?vec3(1.,.13,.08):vec3(.95,.90,1.);}
void main(){vec2 fc=gl_FragCoord.xy;vec2 q=fc/uRes*2.-1.;vec3 rd=rayD(q);vec3 ro=uCam;
 vec2 ps=vec2(textureSize(uPre,0));vec2 pu=fc/uRes*ps-.5;ivec2 pi=ivec2(floor(pu));float t0=1e6;
 for(int j=0;j<2;j++)for(int i=0;i<2;i++)t0=min(t0,texelFetch(uPre,clamp(pi+ivec2(i,j),ivec2(0),ivec2(ps)-1),0).r);
 float px=uTan.y*2./uRes.y;float t=1e6;
 if(t0<1e5)t=march(ro,rd,max(t0*.985-3.,.3),px*.35,120,true);
 vec3 col=sky(rd);float mark=0.;
 float sdd=max(dot(rd,uSun),0.);vec3 fogC=uHor+uGlow*pow(sdd,6.)*.28*smoothstep(-.12,.05,uSun.y);
 if(t<1e5){vec3 p=ro+rd*t;float te=terr0(p.xz),cl=cloudH(p.xz);vec2 rf=runF(p.xz);
  float e=max(t*px*1.3,.22);vec2 E=vec2(e,0.);bool nr=t<900.;float df=uDet*smoothstep(900.,500.,t);
  #define HH(a) (max(terr0(a),cloudH(a))+(nr?detail(a,runF(a).x)*df:0.))
  vec3 n=normalize(vec3(HH(p.xz-E.xy)-HH(p.xz+E.xy),2.*e,HH(p.xz-E.yx)-HH(p.xz+E.yx)));
  float cm=smoothstep(26.,-18.,te-cl);
  // macro slope and hollows from the model
  vec2 M=vec2(24.,0.);vec3 nm=normalize(vec3(terr0(p.xz-M.xy)-terr0(p.xz+M.xy),48.*uVE,terr0(p.xz-M.yx)-terr0(p.xz+M.yx)));
  vec2 A=vec2(170.,0.);float ao=clamp(1.-((terr0(p.xz-A.xy)+terr0(p.xz+A.xy)+terr0(p.xz-A.yx)+terr0(p.xz+A.yx))*.25-te)/95.,.35,1.25);
  float rn=n2(p.xz/260.)*.6+n2(p.xz/57.+p.y/300.)*.4;
  float rock=smoothstep(.775,.70,nm.y+(rn-.5)*.42)*smoothstep(12.,45.,rf.x)*(1.-cm)*smoothstep(.2,.9,uVE);
  vec2 su=(p.xz-uSB.xy)/(uSB.zw-uSB.xy);float sh=all(greaterThan(su,vec2(0.)))&&all(lessThan(su,vec2(1.)))?texture(uShadow,su).r:1.;
  float nl=dot(n,uSun);float dif=clamp(nl,0.,1.);float wrap=clamp((nl+.35)/1.35,0.,1.);
  vec3 alb=mix(vec3(.86,.90,1.),vec3(.085,.085,.15),rock);
  vec3 L=uSunC*mix(dif,wrap,.35)*sh+uAmb*(.55+.45*n.y)*ao;
  col=alb*L;
  // snow lit through from behind, and grains that catch the light
  float back=pow(max(dot(rd,uSun),0.),3.)*sh*(1.-rock);col+=uSunC*back*.16;
  if(t<420.){vec2 g=p.xz*(t<40.?26.:t<130.?9.:3.);float r=h1(floor(g));vec2 gf=fract(g)-.5;float tw=step(.986,r)*smoothstep(.45,.1,length(gf));col+=(uSunC*sh+uAmb)*tw*2.4*(1.-rock)*(1.-cm)*smoothstep(420.,200.,t);}
  // groomed corduroy
  if(uChase>.01&&rf.x<15.&&t<160.){float c=sin(rf.x*9.)*.5+.5;col*=1.-.22*c*smoothstep(160.,20.,t)*uChase;}
  vec3 cc=mix(uAmb*1.15,uAmb*1.5+uSunC*.75*wrap,.75)+uGlow*pow(sdd,8.)*.5;col=mix(col,cc,cm);
  // the runs, on the mountain
  if(rf.x<175.&&uLine>.0&&cm<.9){float real=te/uVE+1950.;float on=smoothstep(0.,14.,real-uFront);float hot=exp(-abs(real-uFront-10.)/26.)*step(uFront,real+30.)*step(1960.,uFront);
   float w=max(4.6,t*px*1.5);vec3 c=lc(runC(p.xz));
   float farK=mix(1.,smoothstep(500.,1500.,t),uChase);
   float cas=smoothstep(w*2.3,w*1.7,rf.x)*on*farK*uLine;col=mix(col,col*.12,cas*.85);
   float core=smoothstep(w*1.12,w*.72,rf.x);float pul=pow(fract(rf.y/900.+uT*1.1),10.);
   col=mix(col,c*1.25,core*on*farK*uLine);col+=c*core*on*farK*uLine*(.5+3.2*pul);
   col+=c*exp(-rf.x/(w*3.2))*on*.33*farK*uLine*(1.+2.*pul);
   col+=mix(c,vec3(1.,.86,1.),.55)*hot*(core*16.+exp(-rf.x/(w*3.))*2.6)*uLine;
   // the edge of the run, close by
   if(uChase>.01){float ed=abs(rf.x-17.);float dash=smoothstep(.0,.1,fract(rf.y/24.))*smoothstep(.62,.52,fract(rf.y/24.));float ww=max(.32,t*px*1.1);
    col+=vec3(.10,.33,1.)*(smoothstep(ww*1.3,ww*.7,ed)*dash*7.+exp(-ed/1.6)*.22)*uChase*smoothstep(700.,250.,t);}}
  // shock ring of the birth of the mountain
  if(uShock>0.){float r=length(p.xz-vec2(150.,900.))-uShock;col+=(vec3(.55,.36,1.)*exp(-abs(r)/45.)*5.+vec3(1.,.55,.8)*exp(-abs(r)/16.)*7.)*exp(-uShock/3800.);
   col+=vec3(.30,.16,.7)*exp(-max(-r,0.)/600.)*step(r,0.)*.55*exp(-uShock/3000.);}
  // contact shade and the light of the trail near the skier
  if(uSkOn>0.){vec3 dq=p-uSk;float dl=length(dq.xz);col*=1.-.6*exp(-dl*dl*1.3)*exp(-max(uAir*3.,0.));}
  float f=1.-exp(-t*uFog*(1.+1.6*exp(-max(p.y,0.)/260.)));col=mix(col,fogC,f);
 }
 float z=t<1e5?t*dot(rd,uF):1e6;
 if(uSkOn>0.){vec3 c=uSk+uSkU*.75;vec3 oc=ro-c;float b=dot(oc,rd);float cc=dot(oc,oc)-1.9*1.9;float D=b*b-cc;
  if(D>0.){float ts=max(-b-sqrt(D),.05);vec3 lo=vec3(dot(ro-uSk,uSkR),dot(ro-uSk,uSkU),dot(ro-uSk,uSkF)),ld=vec3(dot(rd,uSkR),dot(rd,uSkU),dot(rd,uSkF));vec2 h=vec2(1.);float tE=-b+sqrt(D);float mr=1e3,mt=ts;
   for(int i=0;i<70;i++){h=sk(lo+ld*ts);if(ts>tE)break;float q=h.x/(px*ts);if(q<mr){mr=q;mt=ts;}if(q<.12)break;ts+=h.x*.88;}
   float cov=clamp(1.15-mr,0.,1.);if(mr>=.12)ts=mt;
   if(cov>0.&&ts<t+.6){h=sk(lo+ld*ts);vec3 lp=lo+ld*ts;vec2 e=vec2(.004,0.);vec3 n=normalize(vec3(sk(lp+e.xyy).x-sk(lp-e.xyy).x,sk(lp+e.yxy).x-sk(lp-e.yxy).x,sk(lp+e.yyx).x-sk(lp-e.yyx).x));
    vec3 N=uSkR*n.x+uSkU*n.y+uSkF*n.z;int m=int(h.y+.5);
    vec3 al=m==1||m==7?vec3(.205,.078,.745):m==2?vec3(.012,.022,.055):m==3?vec3(.95,.12,.42):m==4?vec3(.85,.87,.95):m==6?vec3(1.,.35,.12):vec3(.02,.025,.05);
    if(m==1&&abs(lp.y-1.02+.2*uTuck)<.05)al=vec3(.9,.88,1.);
    float ds=max(dot(N,uSun),0.);float fr=1.-max(dot(N,-rd),0.);float rim=pow(fr,4.);float occ=clamp(.35+.65*sk(lp+n*.16).x/.16,0.,1.);
    vec3 s=al*(uSunC*ds*1.25+uAmb*occ*(1.3+.8*N.y)+vec3(.16,.14,.30)*occ*max(dot(N,-rd),0.));s+=rim*uSunC*smoothstep(-.45,.35,dot(N,uSun))*1.5+pow(fr,3.)*uAmb*.35;
    vec3 hv=normalize(uSun-rd);s+=uSunC*pow(max(dot(N,hv),0.),m==6||m==4?90.:30.)*(m==6?1.6:.35);
    col=mix(col,s,cov);if(cov>.35){z=ts*dot(rd,uF);mark=1.;}}}}
 o=vec4(col,mark);oz=vec4(z);}`;
// ---- things with a depth test against the scene: ribbons (trail, cables), and snow
const PROJ=`vec4 pj(vec3 P){vec3 v=P-uCam;float z=dot(v,uF);return vec4(dot(v,uR)/uTan.x,dot(v,uU)/uTan.y,0.,z);}
`;
const VS_RIB=COMMON+PROJ+`layout(location=0) in vec3 a;layout(location=1) in vec3 b;layout(location=2) in vec4 c;layout(location=3) in vec4 d;
uniform float uPx,uW;out vec4 vC;out vec2 vS;out float vZ;
// a,b: neighbours along the line; c: colour, side; d: birth time or phase, metres along, end flag, -
void main(){vec4 p=pj(a),q=pj(b);float nz=.4;vec4 P=p,Q=q;if(P.w<nz&&Q.w>nz)P=mix(P,Q,(nz-P.w)/(Q.w-P.w));if(Q.w<nz&&P.w>nz)Q=mix(Q,P,(nz-Q.w)/(P.w-Q.w));
 vec2 s=(P.xy/P.w),e=(Q.xy/Q.w);vec2 dir=(e-s)*uRes*.5;float L=length(dir);dir=L>1e-4?dir/L:vec2(1.,0.);vec2 nn=vec2(-dir.y,dir.x);
 vec4 O=d.z<.5?P:Q;float pxw=max(uPx,uW/(O.w*uTan.y*2.)*uRes.y);pxw=min(pxw,uRes.y*.05);
 O.xy+=(nn*c.a+dir*(d.z<.5?-1.:1.)*.3)*pxw*2./uRes*O.w;if(P.w<nz&&Q.w<nz)O=vec4(2.,2.,2.,1.);
 vC=vec4(c.rgb,c.a);vS=d.xy;vZ=O.w;O.z=0.;gl_Position=O;}`;
const FS_RIB=COMMON+`uniform sampler2D uDepth;uniform float uNow,uI,uMode,uBias;in vec4 vC;in vec2 vS;in float vZ;out vec4 o;
void main(){float z=texelFetch(uDepth,ivec2(gl_FragCoord.xy),0).r;if(vZ>z*(1.+uBias)+.5)discard;float x=abs(vC.a);float k;vec3 c=vC.rgb;
 if(uMode<.5){if(vS.x>uNow)discard;float age=uNow-vS.x;k=smoothstep(.62,.4,x)*1.5+exp(-x*x*5.)*.5+exp(-age*9.)*exp(-x*x*5.)*3.;}
 else{k=smoothstep(1.,.2,x)*smoothstep(0.,.04,vS.x)*step(vS.x,uNow);}
o=vec4(c*k*uI,uMode<.5?smoothstep(1.,.68,x)*.9:0.);}`;
const VS_SNOW=COMMON+PROJ+`uniform sampler2D uTxt,uPath;uniform vec3 uPCam,uPF,uPR,uPU;uniform float uSnowT,uSh,uMode,uBurst,uAmt,uTxW,uPathN,uSim,uSimP;uniform vec3 uWind,uTC,uTR,uTU,uTint;uniform vec3 uSunC,uAmb,uSun;
out vec2 vP;out vec4 vC;out float vZ;out float vL;
uvec3 pcg(uvec3 v){v=v*1664525u+1013904223u;v.x+=v.y*v.z;v.y+=v.z*v.x;v.z+=v.x*v.y;v^=v>>16u;v.x+=v.y*v.z;v.y+=v.z*v.x;v.z+=v.x*v.y;return v;}
vec3 h3(int i,int k){return vec3(pcg(uvec3(uint(i),uint(k),77u))>>8u)/16777216.;}
float ez(float x){x=clamp(x,0.,1.);return x*x*x*(x*(x*6.-15.)+10.);}
vec3 path(float s){float f=clamp(s,0.,uPathN-1.);int i=int(f);ivec2 a=ivec2(i%512,i/512),b=ivec2((i+1)%512,(i+1)/512);return mix(texelFetch(uPath,a,0).xyz,texelFetch(uPath,b,0).xyz,fract(f));}
float L0;float al;float sz;vec3 cv=vec3(1.);
vec3 pos(int i,float t,float sim,vec3 cam){vec3 r=h3(i,1),r2=h3(i,2),r3=h3(i,3);al=1.;sz=.5+r2.x*r2.x;
 if(uMode<.5){ // storm: a box of snow that follows the camera
  float L=r2.y<.35?140.:r2.y<.75?520.:1700.;L0=L;vec3 w=uWind*(.7+.6*r3)*(r2.y<.35?.75:r2.y<.75?1.6:3.);
  vec3 p=r*L+w*t+vec3(sin(t*2.1+r3.x*40.),cos(t*1.7+r3.y*40.),sin(t*1.9+r3.z*40.))*L*.012;
  p=mod(p-cam,L)-.5*L;float e=max(max(abs(p.x),abs(p.y)),abs(p.z))/(L*.5);al=smoothstep(1.,.7,e);sz*=r2.y<.35?.16:r2.y<.75?.75:2.4;return cam+p;}
 if(uMode<1.5){ // spray thrown up by the skis; sim = seconds of the skier's own clock
  float life=.35+1.1*r2.x;float tot=sim/life+r.x;float age=fract(tot)*life;float te=sim-age*.05;if(te<0.02||age>sim){al=0.;return cam;}
  float idx=te*240.;vec3 a=path(idx),b=path(idx+4.);vec3 v=(b-a)*60.;float air=texelFetch(uPath,ivec2(int(idx)%512,int(idx)/512),0).w;
  vec3 dir=normalize(v+vec3(0.,.001,0.));vec3 side=normalize(cross(dir,vec3(0.,1.,0.)));vec3 c2=path(idx+60.)-path(idx);float turn=clamp(dot(normalize(c2+vec3(.001)),side)*14.,-1.,1.);
  float sp=min(length(v),42.);vec3 jt=h3(i,4)-.5;vec3 vel=-side*turn*9.*r3.y*r3.y+vec3(0.,.5+5.5*r3.z*r3.z*r3.z*(.35+abs(turn)),0.)+jt*vec3(6.,2.5,6.)*(.3+r2.y);a-=dir*r2.z*3.5;
  vec3 p=a+vel*(1.-exp(-age*2.4))/2.4-vec3(0.,2.4*age*age,0.);al=(1.-age/life)*smoothstep(.02,.16,age)*mix(.48,.55,air);sz=.012+.03*r2.z*r2.z+age*.05*r3.x*r3.x;L0=1.;return p;}
 // the mountain turns back into snow, and the snow into the name
 float u=t-uBurst;vec2 xz=mix(vec2(-2300.,300.),vec2(2300.,6200.),r.xy);float g=max(terr0(xz),0.);
 vec3 a=vec3(xz.x,g+2.,xz.y);float dl=r2.x*.35+length(xz-vec2(-200.,3200.))/9000.;float k=max(u-dl*.6,0.);
 vec3 vel=vec3((r2.y-.5)*1300.,700.+2900.*r3.x*r3.x,(r2.z-.3)*1100.);vec3 p=a+vel*(1.-exp(-k*1.7))/1.7;
 float an=k*(1.5+r3.y);vec2 cxz=p.xz-vec2(-300.,3600.);p.xz=vec2(-300.,3600.)+mat2(cos(an*.35),sin(an*.35),-sin(an*.35),cos(an*.35))*cxz;
 vec2 tx=texelFetch(uTxt,ivec2(i%512,i/512),0).xy;float form=ez((u-.42-r3.z*.6)/1.);
 bool keep=r2.z<.86;vec3 tg=uTC+uTR*tx.x+uTU*tx.y+(r3-.5)*mix(60.,1.5,ez((u-1.)/1.3))+vec3(sin(t*1.3+r.x*30.),cos(t*1.1+r.y*30.),0.)*.3;
 float sw=tx.x+tx.y*.45-(t-17.15)*1500.;vec3 nc=mix(vec3(.36,.20,1.),vec3(.95,.90,1.),smoothstep(-110.,190.,tx.y+(r2.y-.5)*60.))*(.42+1.15*r3.x*r3.x+3.*step(.985,r3.y)*(.4+.6*sin(t*5.+r.x*60.)))+vec3(1.,.75,.95)*exp(-sw*sw/9000.)*1.5;cv=mix(vec3(1.),nc*1.25,form);
 vec3 mid=mix(p,tg,form);al=smoothstep(0.,.06,k)*(keep?1.:smoothstep(3.2,.4,k)*.8);sz=mix(3.2*(.5+r2.x),.40+.55*r2.x*r2.x,form);L0=2.;return keep?mid:p+vec3(0.,-60.*k*k,0.);}
void main(){int id=gl_InstanceID;vec3 A=pos(id,uSnowT,uSim,uCam);float a1=al,s1=sz;vec3 c1=cv;vec3 B=pos(id,uSnowT-uSh,uSimP,uPCam);
 // previous place on the screen, with the previous camera
 vec4 p=pj(A);vec3 v=B-uPCam;vec4 q=vec4(dot(v,uPR)/uTan.x,dot(v,uPU)/uTan.y,0.,dot(v,uPF));
 vec2 c=vec2(gl_VertexID==1||gl_VertexID==2||gl_VertexID==4?1.:-1.,gl_VertexID==2||gl_VertexID==4||gl_VertexID==5?1.:-1.);
 if(p.w<.25||q.w<.25||a1<=.003){gl_Position=vec4(3.);vP=c;vC=vec4(0.);vZ=0.;vL=0.;return;}
 vec2 s=p.xy/p.w*uRes*.5,e=q.xy/q.w*uRes*.5;vec2 d=s-e;float L=length(d);float mx=uRes.y*.16;if(L>mx){e=s-d/L*mx;d=s-e;L=mx;}vec2 dir=L>.01?d/L:vec2(1.,0.);
 float r=s1/(p.w*uTan.y)*uRes.y*.5;float mr=uRes.y/1920.*1.15;float a=a1;if(r<mr){a*=(r*r)/(mr*mr);r=mr;}
 float bk=uRes.y*.012;if(r>bk){a*=.35*bk/r+.08;r=min(r,bk*2.6);}
 a*=clamp(1.6*r/(r+L*.5),.05,1.);
 vec2 P=mix(e,s,c.x*.5+.5)+dir*c.x*r+vec2(-dir.y,dir.x)*c.y*r;gl_Position=vec4(P/(uRes*.5),0.,1.);
 vP=c;vL=L/r;vZ=p.w;vec3 rd=normalize(A-uCam);float bc=pow(max(dot(rd,uSun),0.),6.);
 vC=vec4((uAmb*1.25+uSunC*(.35+2.6*bc)+uTint)*c1,a*uAmt);}`;
const FS_SNOW=COMMON+`uniform sampler2D uDepth;in vec2 vP;in vec4 vC;in float vZ,vL;out vec4 o;
void main(){float z=texelFetch(uDepth,ivec2(gl_FragCoord.xy),0).r;float f=clamp((z-vZ)/(.02*vZ+.15)+.5,0.,1.);if(f<=0.)discard;
 float x=max(abs(vP.x)*(1.+vL*.5)-vL*.5,0.);float r=length(vec2(x,vP.y));float k=smoothstep(1.,.15,r)*vC.a*f;o=vec4(vC.rgb*k,k*.92);}`;
const FS_DOWN=`#version 300 es
precision highp float;uniform sampler2D uS;uniform vec2 uRes;uniform float uTh;out vec4 o;
void main(){vec2 u=gl_FragCoord.xy/uRes,p=1./vec2(textureSize(uS,0));vec3 c=vec3(0.);float w=0.;
 for(int j=-1;j<=1;j++)for(int i=-1;i<=1;i++){vec3 s=min(texture(uS,u+vec2(i,j)*p*1.3).rgb,vec3(30.));if(uTh>0.){float l=max(s.r,max(s.g,s.b));s*=smoothstep(uTh,uTh*2.6,l);}float k=i==0&&j==0?4.:i==0||j==0?2.:1.;k/=uTh>0.?1.+max(s.r,max(s.g,s.b))*.35:1.;c+=s*k;w+=k;}
 o=vec4(c/w,1.);}`;
const FS_UP=`#version 300 es
precision highp float;uniform sampler2D uS,uB;uniform vec2 uRes;uniform float uK;out vec4 o;
void main(){vec2 u=gl_FragCoord.xy/uRes,p=1./vec2(textureSize(uB,0));vec3 c=vec3(0.);for(int j=-1;j<=1;j++)for(int i=-1;i<=1;i++)c+=texture(uB,u+vec2(i,j)*p).rgb*(i==0&&j==0?4.:i==0||j==0?2.:1.);
 o=vec4(texture(uS,u).rgb+c/16.*uK,1.);}`;
const FS_BLUR=`#version 300 es
precision highp float;uniform sampler2D uS,uDepth;uniform vec2 uRes,uTan;uniform vec3 uCam,uF,uR,uU,uPCam,uPF,uPR,uPU;uniform float uSh;out vec4 o;
float h(vec2 p){return fract(52.9829189*fract(dot(p,vec2(.06711056,.00583715))));}
void main(){vec2 fc=gl_FragCoord.xy,u=fc/uRes,q=u*2.-1.;float z=min(texelFetch(uDepth,ivec2(fc),0).r,30000.);vec4 c0=texelFetch(uS,ivec2(fc),0);
 vec3 P=uCam+(uF+uR*q.x*uTan.x+uU*q.y*uTan.y)*z;vec3 v=P-uPCam;float w=max(dot(v,uPF),.1);vec2 e=vec2(dot(v,uPR)/uTan.x,dot(v,uPU)/uTan.y)/w;
 vec2 d=(q-e)*.5*uSh;float L=length(d*uRes);float mx=uRes.y*.055;if(L>mx)d*=mx/L;if(c0.a>.5||L<.6){o=vec4(c0.rgb,1.);return;}
 vec3 s=vec3(0.);float n=0.;float j=h(fc);for(int i=0;i<24;i++){float t=(float(i)+j)/24.-.5;vec4 c=texture(uS,clamp(u+d*t,vec2(.001),vec2(.999)));float k=c.a>.5?0.:1.;s+=min(c.rgb,vec3(24.))*k;n+=k;}
 o=vec4(n>0.?s/n:c0.rgb,1.);}`;
const FS_FINAL=`#version 300 es
precision highp float;uniform sampler2D uS,uB,uTx;uniform vec2 uRes;uniform float uExp,uFlash,uT,uAb,uBl,uFade;uniform vec3 uFlashC;out vec4 o;
vec3 aces(vec3 x){return clamp((x*(2.51*x+.03))/(x*(2.43*x+.59)+.14),0.,1.);}
float h(vec2 p){p=fract(p*vec2(123.34,456.21)+uT);p+=dot(p,p+45.32);return fract(p.x*p.y);}
void main(){vec2 u=gl_FragCoord.xy/uRes;vec2 c=u-.5;float r2=dot(c,c);vec2 a=c*r2*uAb;
 vec3 x=vec3(texture(uS,u-a).r,texture(uS,u).g,texture(uS,u+a).b);x+=texture(uB,u).rgb*uBl;
 x*=uExp*(1.-r2*.75);x+=uFlashC*uFlash;x=aces(x);x=pow(x,vec3(1./2.2));x=mix(x,x*x*(3.-2.*x),.22);
 x+=(h(gl_FragCoord.xy)-.5)*.022;vec4 t=texture(uTx,vec2(u.x,1.-u.y));x=mix(x,t.rgb,t.a);o=vec4(x*uFade,1.);}`;
