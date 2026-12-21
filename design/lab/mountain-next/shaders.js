// Shaders of the mountain-next lab. World metres: x east, y up, z south. Light is linear HDR until the last pass.
const HEAD=`#version 300 es
precision highp float; precision highp int; precision highp sampler3D; precision highp sampler2D;
#define PI 3.14159265
`;
const COMMON=HEAD+`
uniform sampler2D uH; uniform sampler2D uF; uniform vec4 uNB; uniform vec4 uFB; // box: x0 z0 size texels
float tap(sampler2D t,vec2 p,float n){ p=clamp(p*n-.5,vec2(0.),vec2(n-1.001)); ivec2 i=ivec2(p); vec2 f=p-vec2(i);
  return mix(mix(texelFetch(t,i,0).r,texelFetch(t,i+ivec2(1,0),0).r,f.x),mix(texelFetch(t,i+ivec2(0,1),0).r,texelFetch(t,i+ivec2(1,1),0).r,f.x),f.y); }
bool inNear(vec2 p){ vec2 u=(p-uNB.xy)/uNB.z; return u.x>0.&&u.y>0.&&u.x<1.&&u.y<1.; }
float hN(vec2 p){ return tap(uH,(p-uNB.xy)/uNB.z,uNB.w); }
float hF(vec2 p){ return tap(uF,(p-uFB.xy)/uFB.z,uFB.w); }
float hW(vec2 p){ return inNear(p)?hN(p):hF(p); }
`;
const LIGHT=`
uniform vec3 uSun; uniform vec3 uSunC; uniform sampler2D uSky; uniform sampler2D uAmb; uniform vec3 uEye; uniform float uNight; uniform vec3 uTrue; uniform float uHazeK;
vec2 skyUV(vec3 d){ float el=asin(clamp(d.y,-1.,1.)); vec2 a=normalize(d.xz+vec2(1e-6)),b=normalize(uTrue.xz+vec2(1e-6));
  float az=acos(clamp(dot(a,b),-1.,1.))/PI; float v=sign(el)*sqrt(abs(el)/(PI*.5)); return vec2(az,v*.5+.5); }
vec3 sky(vec3 d){ return texture(uSky,skyUV(d)).rgb; }
vec3 amb(vec3 n){ vec3 q=n*n; return q.x*texelFetch(uAmb,ivec2(n.x>0.?0:1,0),0).rgb+q.y*texelFetch(uAmb,ivec2(n.y>0.?2:3,0),0).rgb+q.z*texelFetch(uAmb,ivec2(n.z>0.?4:5,0),0).rgb; }
// air between the eye and a point: blue thin air, a little dust, more in the valleys
vec3 air(vec3 col,vec3 p){ vec3 v=p-uEye; float d=length(v); v/=d; float dy=p.y-uEye.y;
  float k=abs(dy)<1.?1.:0.; float HR=8000.,HM=1500.,HV=330.;
  #define COL(H,b) (exp(-(uEye.y-b)/H)*(abs(dy)<2.?d:d*H*(1.-exp(-clamp(dy/H,-30.,30.)))/dy))
  float r=COL(HR,0.),m=COL(HM,1500.),val=COL(HV,1500.);
  vec3 od=vec3(5.8,13.5,33.1)*1e-6*r+vec3(6.2e-6)*uHazeK*m+vec3(2.6e-5)*uHazeK*min(val,9000.);
  vec3 T=exp(-od); vec3 hd=normalize(vec3(v.x,max(v.y,.035),v.z)); return col*T+sky(hd)*(1.-T); }
float h12(vec2 p){ vec3 q=fract(vec3(p.xyx)*.1031); q+=dot(q,q.yzx+33.33); return fract((q.x+q.y)*q.z); }
`;
const FULL=HEAD+`out vec2 uv; void main(){ vec2 p=vec2(gl_VertexID==1?3.:-1.,gl_VertexID==2?3.:-1.); uv=p*.5+.5; gl_Position=vec4(p,.99999,1.);}`;
export const S={
full:FULL,
// cast shadow with a real penumbra: the height field marched towards the light
shadow:COMMON+`in vec2 uv; out vec4 o; uniform vec4 uBox; uniform vec3 uSun; uniform float uStep;
void main(){ vec2 p=uBox.xy+uv*uBox.z; float h=hW(p)+1.5; float s=1.; vec2 d=normalize(uSun.xz); float tn=uSun.y/max(length(uSun.xz),1e-4);
  float t=uStep*1.2; for(int i=0;i<150;i++){ float y=h+t*tn-t*t/12742000.*-1.; if(y>5100.||t>42000.) break; float c=y-hW(p+d*t); s=min(s,.5+c/(t*.0125+2.)*.5); if(s<=0.) break; t+=max(uStep,max(c*.35,t*.018)); }
  s=clamp(s,0.,1.); o=vec4(s*s*(3.-2.*s)); }`,
skylut:HEAD+`in vec2 uv; out vec4 o; uniform vec3 uTrue; uniform float uNight; uniform vec3 uMoon;
const float R=6371e3,A=6461e3; const vec3 bR=vec3(5.8,13.5,33.1)*1e-6; const float bM=5e-6; const vec3 bO=vec3(.65,1.88,.085)*1e-6*1.1;
float ray(vec3 p,vec3 d,float r){ float b=dot(p,d),c=dot(p,p)-r*r,q=b*b-c; return q<0.?-1.:-b+sqrt(q); }
vec3 dens(float h){ return vec3(exp(-h/8000.),exp(-h/1400.),max(0.,1.-abs(h-25000.)/15000.)); }
vec3 odTo(vec3 p,vec3 s){ float b=dot(p,s),c=dot(p,p)-R*R; float L=ray(p,s,A); vec3 q=vec3(0.); for(int i=0;i<10;i++){ float t0=float(i)/10.,t1=float(i+1)/10.; t0*=t0;t1*=t1; vec3 x=p+s*L*(t0+t1)*.5; q+=dens(max(length(x)-R,0.))*L*(t1-t0);} return q; }
float lit(vec3 p,vec3 s){ float b=dot(p,s); if(b>0.) return 1.; float d=sqrt(max(dot(p,p)-b*b,0.)); return smoothstep(R-6000.,R+9000.,d); }
vec3 scat(vec3 d,vec3 s,float I){ vec3 p=vec3(0,R+2800.,0); float g=ray(p,d,A); float b=dot(p,d),c=dot(p,p)-(R+600.)*(R+600.),q=b*b-c; if(d.y<0.&&q>0.) g=min(g,-b-sqrt(q));
  float mu=dot(d,s),pr=.0597*(1.+mu*mu),gg=.78,pm=.1194*(1.-gg*gg)*(1.+mu*mu)/((2.+gg*gg)*pow(1.+gg*gg-2.*gg*mu,1.5)); vec3 od=vec3(0.),L=vec3(0.);
  for(int i=0;i<28;i++){ float t0=float(i)/28.,t1=float(i+1)/28.; t0*=t0;t1*=t1; float dt=g*(t1-t0); vec3 x=p+d*g*(t0+t1)*.5; vec3 n=dens(max(length(x)-R,0.)); od+=n*dt*.5; vec3 so=odTo(x,s);
    vec3 T=exp(-(bR*(od.x+so.x)+bM*1.1*(od.y+so.y)+bO*(od.z+so.z)))*lit(x,s); vec3 Tv=exp(-(bR*od.x+bM*1.1*od.y+bO*od.z));
    vec3 ms=exp(-(bR*so.x*.35+bO*so.z))*lit(x,s)*.055; L+=dt*(n.x*bR*(T*pr+ms*Tv)+n.y*bM*(T*pm+ms*Tv)); od+=n*dt*.5; }
  return L*I; }
void main(){ float v=uv.y*2.-1.; float el=sign(v)*v*v*PI*.5; float az=uv.x*PI; vec2 b=normalize(uTrue.xz+vec2(1e-6)); vec3 d=vec3(cos(el)*(b.x*cos(az)-b.y*sin(az)),sin(el),cos(el)*(b.y*cos(az)+b.x*sin(az)));
  vec3 c=scat(d,uTrue,20.); c+=uNight*(vec3(.0011,.0021,.0052)*(1.+1.6*exp(-max(d.y,0.)*5.))); o=vec4(c,1.); }`,
amb:HEAD+LIGHT+`out vec4 o; uniform vec3 uGnd; void main(){ int k=int(gl_FragCoord.x); vec3 n=k==0?vec3(1,0,0):k==1?vec3(-1,0,0):k==2?vec3(0,1,0):k==3?vec3(0,-1,0):k==4?vec3(0,0,1):vec3(0,0,-1);
  vec3 s=vec3(0.); for(int i=0;i<160;i++){ float y=1.-2.*(float(i)+.5)/160.,r=sqrt(1.-y*y),a=float(i)*2.3999632; vec3 d=vec3(r*cos(a),y,r*sin(a)); float w=max(dot(d,n),0.); if(w>0.) s+=w*(d.y>0.?sky(d):uGnd); } o=vec4(s*4.*PI/160.*vec3(.88,1.,1.03),1.); }`,
terrV:COMMON+`layout(location=0) in vec3 a; uniform vec4 uCh; uniform float uFar; uniform mat4 uVP; out vec3 P;
void main(){ vec2 p=uCh.xy+a.xy*uCh.z; float h=uFar>.5?hF(p):hN(p); P=vec3(p.x,h,p.y); gl_Position=uVP*vec4(p.x,h-a.z*uCh.w,p.y,1.); }`,
terrF:COMMON+LIGHT+`in vec3 P; out vec4 o; uniform float uFar; uniform sampler2D uNor,uCov,uTile,uShN,uShF,uMask; uniform float uDim; uniform float uT; uniform float uNewSnow; uniform sampler2D uVS; uniform vec4 uVB;
void main(){
  if(uFar>.5&&inNear(P.xz)) discard;
  vec3 V=P-uEye; float dist=length(V); V/=dist; vec2 s; float ao,rock,gd=1.,road=0.,sh; vec3 mask=vec3(0.);
  vec4 t1=texture(uTile,P.xz/47.),t2=texture(uTile,P.zx/311.+.3),t3=texture(uTile,P.xz/1730.+.6);
  if(uFar<.5){ vec2 u=(P.xz-uNB.xy)/uNB.z; vec3 q=texture(uNor,u).rgb; s=tan((q.rg-.5)*PI*.985); ao=q.b; vec3 c=texture(uCov,u).rgb; rock=c.r; gd=c.g*64.; road=c.b; sh=texture(uShN,u).r; mask=texture(uMask,u).rgb; }
  else { float e=uFB.z/uFB.w; vec2 x=vec2(e,0); float a=hF(P.xz-x.xy),b=hF(P.xz+x.xy),c=hF(P.xz-x.yx),d=hF(P.xz+x.yx); s=vec2(b-a,d-c)/(2.*e)*1.3; float q0=length(s); vec4 w1=texture(uTile,P.xz/5200.),w2=texture(uTile,P.zx/2100.+.4); s+=((w1.rg-.5)*1.15+(w2.rg-.5)*.42)*smoothstep(.12,.6,q0); float lap=(a+b+c+d)*.25-P.y; ao=clamp(.93-lap/110.,.45,1.); sh=texture(uShF,(P.xz-uFB.xy)/uFB.z).r;
    rock=clamp(.5+(degrees(atan(length(s)))-33.)/24.-lap/150.+(w2.b-.5)*.45+.09,0.,1.); }
  { vec2 u=(P.xz-uVB.xy)/uVB.z; if(u.x>0.&&u.y>0.&&u.x<1.&&u.y<1.) sh*=1.-(.93-.55*uNight)*texture(uVS,u).r; }
  float sl=length(s); float near=exp(-dist/2600.),mid=exp(-dist/9000.);
  // rock where the wind bares it: broken by streaks that run down the fall line
  vec2 f=s/(sl+1e-3); float st=mix(texture(uTile,vec2(dot(P.xz,f)/190.,dot(P.xz,vec2(-f.y,f.x))/31.)).b,t2.b,.45); st=mix(st,t2.a,uFar*.6);
  float r0=rock+(st-.5)*.62+(t3.a-.5)*.34+(t1.b-.5)*.20*near-uNewSnow*.10+smoothstep(2350.,1700.,P.y)*.015; float aa=fwidth(r0)*.7+.045; float rk=smoothstep(.66-aa,.66+aa*1.4,r0);
  rk*=smoothstep(9.,24.,gd);
  // snow relief: wind ripples far finer than the model, faded with distance
  float gr=1.-smoothstep(12.,16.,gd); float rough=(1.-gr);
  s+=(t2.rg-.5)*.34*rough*mid*(1.+uFar)+(t1.rg-.5)*.17*rough*near+(texture(uTile,P.xz/7.3).rg-.5)*.30*rough*exp(-dist/160.);
  s+=rk*((t1.gr-.5)*1.5*near+(t2.gr-.5)*1.1*mid);
  // the groomer's passes, side by side along the run, and the lip of loose snow at the edge
  float fw=fwidth(gd); float pass=sin(gd*2.*PI/5.2)*gr*(1.-smoothstep(.6,2.2,fw)); float lip=exp(-pow((gd-14.5)/1.7,2.))*(1.-smoothstep(3.,9.,fw));
  vec3 n=normalize(vec3(-s.x,1.,-s.y)); float nl=dot(n,uSun);
  float dif=max(nl,0.); float wrap=max((nl+.16)/1.16,0.);
  vec3 snowD=mix(vec3(dif),vec3(wrap*wrap,wrap*mix(wrap,1.,.12),wrap),.55);   // light leaks round into snow, blue last
  vec3 A=amb(n)*ao*mix(1.,ao,.35); vec3 bounce=(uSunC*max(uSun.y,0.)*.55*sh+amb(vec3(0,1,0))*.7)*.82*(1.-ao)*.55;
  vec3 alb=vec3(.90,.925,.945); alb*=1.-.05*gr*(1.-pass*.5)-.10*lip; alb*=.965+.07*t3.b; alb*=1.-.085*gr*(.5+.5*sin(gd*2.*PI/.9+t2.b*3.))*(1.-smoothstep(.18,.6,fw))*exp(-dist/90.);
  vec3 E=uSunC*sh; vec3 col=alb/PI*(E*snowD+A+bounce);
  vec3 H=normalize(uSun-V); float nh=max(dot(n,H),0.),fr=pow(1.-max(dot(n,-V),0.),4.);
  col+=E*dif*(pow(nh,14.)*.055+pow(nh,90.)*.10)*(1.+3.*fr)*(1.-rk);                 // glaze against a low sun
  col+=E*pow(max(dot(V,uSun),0.),6.)*.018*(1.-rk);
  // sparkle: single crystals that face the light, stable in place
  if(dist<1500.){ float cs=exp2(ceil(log2(max(dist*.0010,.03)))); vec2 g=P.xz/cs,c=floor(g); vec2 q=fract(g)-.5; float k=h12(c),k2=h12(c+71.3); float tw=pow(max(0.,cos((k2*40.+dot(V,vec3(31.,17.,23.))*9.))),18.);
    col+=E*step(.984,k)*tw*smoothstep(.42,.05,length(q))*1.5*max(nl,0.)*(1.-rk)*(1.-smoothstep(500.,1500.,dist))*sh; }
  // rock: warm schist, layered, a dust of snow on the ledges
  float lay=texture(uTile,vec2(P.y/64.+t2.a*.5,(P.x+P.z)/900.)).b; vec3 ra=mix(vec3(.115,.098,.088),vec3(.235,.195,.165),clamp(lay*.75+st*.5-.12,0.,1.)); ra=mix(ra,vec3(.17,.175,.185),t3.b*.6);
  ra=mix(ra,alb,smoothstep(.52,.72,n.y*.62+t1.b*.5-.12)*.38);
  col=mix(col,ra/PI*(E*dif*1.1+A*1.05+bounce),rk*.96);
  // cleared roads
  col=mix(col,vec3(.12,.125,.135)/PI*(E*dif+A),road*.62*(1.-smoothstep(5000.,14000.,dist)));
  // lamps of the lit runs and the village on the snow at night
  col+=(1.-rk*.7)*uNight*(mask.g*vec3(.0125,.0112,.0090)+mask.b*vec3(.0100,.0050,.0012));
  col*=mix(vec3(1.),vec3(.34,.42,.60),(1.-mask.r)*uDim);
  o=vec4(air(col,P),1.); }`,
skyF:HEAD+LIGHT+`in vec2 uv; out vec4 o; uniform mat4 uIV; uniform sampler2D uTile; uniform float uT; uniform vec3 uMoonD;
void main(){ vec4 w=uIV*vec4(uv*2.-1.,1.,1.); vec3 d=normalize(w.xyz/w.w-uEye); vec3 c=sky(d);
  float mu=dot(d,uTrue); vec3 disc=uSunC*(smoothstep(.99994,.99997,mu)*60.+exp(-(1.-mu)*2600.)*.9+exp(-(1.-mu)*260.)*.10)*(1.-uNight); c+=disc*smoothstep(-.02,.01,d.y);
  if(d.y>.005){ vec2 q=d.xz/(d.y+.10); float a=texture(uTile,q*.055+vec2(uT*.0004,0.)).a,b=texture(uTile,q*vec2(.31,.13)+a*.12+vec2(uT*.0009,0.)).b,e=texture(uTile,q.yx*.9+b*.1).a;
    float ci=smoothstep(.50,.95,a*.62+b*.42+e*.10)*smoothstep(.02,.22,d.y)*.62; vec3 cl=(uSunC*(.10+.32*pow(max(mu,0.),5.))+sky(normalize(vec3(d.x,.12,d.z)))*1.25); c=mix(c,cl,ci*mix(1.,.35,uNight)); 
    if(uNight>0.){ vec3 g=d*310.,ce=floor(g); float k=h12(ce.xy+ce.z*37.7),k2=h12(ce.yz+ce.x*11.3); vec3 off=fract(g)-.5; float st=smoothstep(.34,.0,length(off))*step(.9905,k); vec3 tint=mix(vec3(1.,.82,.66),vec3(.72,.84,1.),k2);
      float band=exp(-pow(dot(d,normalize(vec3(.55,.42,-.62)))*3.4,2.)); float mw=band*smoothstep(.25,.85,texture(uTile,q*.21).a*.6+texture(uTile,q*.53).b*.5);
      c+=uNight*uNight*(1.-ci)*smoothstep(.0,.2,d.y)*(tint*st*(.02+.30*pow(k2,7.))+vec3(.010,.011,.017)*mw*.8); } }
  o=vec4(c,1.); }`,
meshV:COMMON+`layout(location=0) in vec3 a; layout(location=1) in vec3 n; layout(location=2) in vec4 c; layout(location=3) in vec4 iP; layout(location=4) in vec4 iR; uniform mat4 uVP; uniform float uPx; uniform float uMin; uniform vec4 uPl; uniform vec3 uSun; out vec3 P,N; out vec4 C; out vec3 L;
void main(){ float w=(uVP*vec4(iP.xyz,1.)).w; float s=iP.w*clamp(w*uPx*uMin/3.,1.,uMin>0.?16.:1.); vec3 q=a*s; float cr=cos(iR.y),sr=sin(iR.y); q.xy=mat2(cr,sr,-sr,cr)*q.xy; vec3 m=n; m.xy=mat2(cr,sr,-sr,cr)*m.xy; float cp=cos(iR.z),sp=sin(iR.z); q.yz=mat2(cp,sp,-sp,cp)*q.yz; m.yz=mat2(cp,sp,-sp,cp)*m.yz;
  float cy=cos(iR.x),sy=sin(iR.x); q.xz=mat2(cy,sy,-sy,cy)*q.xz; m.xz=mat2(cy,sy,-sy,cy)*m.xz; P=iP.xyz+q; if(uPl.w>.5){ float t=dot(P-iP.xyz,uPl.xyz)/max(dot(uSun,uPl.xyz),.08); P-=uSun*t; P+=uPl.xyz*.05; } N=m; C=c; L=a; gl_Position=uVP*vec4(P,1.); }`,
meshF:COMMON+LIGHT+`in vec3 P,N,L; in vec4 C; out vec4 o; uniform sampler2D uShN; uniform vec4 uPl; void main(){ if(uPl.w>.5){ o=vec4(.86/PI*(amb(uPl.xyz)*.95+uSunC*.012),1.); return; } vec3 n=normalize(N); float sh=texture(uShN,(P.xz-uNB.xy)/uNB.z).r; vec3 V=normalize(P-uEye); vec3 col=C.rgb/PI*(uSunC*sh*max(dot(n,uSun),0.)+amb(n));
  if(C.a>.5&&C.a<1.5){ vec3 r=reflect(V,n); col+=sky(normalize(vec3(r.x,abs(r.y)+.02,r.z)))*.35+uNight*vec3(.42,.27,.12)*.10; col+=uSunC*sh*pow(max(dot(r,uSun),0.),60.)*.6; }
  o=vec4(air(col,P),1.); }`,
bldV:COMMON+`layout(location=0) in vec3 a; layout(location=1) in vec3 n; layout(location=2) in vec4 c; layout(location=3) in vec3 u; uniform mat4 uVP; out vec3 P,N,U; out vec4 C; void main(){ P=a;N=n;U=u;C=c; gl_Position=uVP*vec4(a,1.); }`,
bshV:HEAD+`layout(location=0) in vec3 a; layout(location=3) in vec3 u; uniform vec3 uSun; uniform vec4 uVB; void main(){ float k=min(length(uSun.xz)/max(uSun.y,.05),9.); vec2 q=a.xz-normalize(uSun.xz)*k*(u.y+.4); gl_Position=vec4((q-uVB.xy)/uVB.z*2.-1.,0.,1.); }`,
bshF:HEAD+`out vec4 o; void main(){ o=vec4(1.); }`,
bldF:COMMON+LIGHT+`in vec3 P,N,U; in vec4 C; out vec4 o; uniform sampler2D uShN; void main(){ vec3 n=normalize(N); float sh=texture(uShN,(P.xz-uNB.xy)/uNB.z).r; sh=mix(sh,1.,.4); vec3 V=normalize(P-uEye); vec3 al=C.rgb; vec3 em=vec3(0.);
  if(C.a<.5){ vec2 g=vec2(U.x/3.1,U.y/3.05); vec2 c=floor(g),q=fract(g)-.5; float w=(1.-smoothstep(.26,.30,abs(q.x)))*(1.-smoothstep(.24,.28,abs(q.y+.03)))*step(.4,U.y); float k=h12(c+U.z*7.13); float bal=smoothstep(.40,.44,abs(q.y+.06)); al=mix(al,al*.55,bal*.6); al=mix(al,vec3(.05,.06,.08),w);
    vec3 r=reflect(V,n); em=w*(sky(normalize(vec3(r.x,abs(r.y)+.02,r.z)))*.22); em+=w*uNight*step(.42,k)*mix(vec3(1.,.52,.20),vec3(1.,.70,.36),k)*.085; }
  vec3 col=al/PI*(uSunC*sh*max(dot(n,uSun),0.)+amb(n))+em; o=vec4(air(col,P),1.); }`,
driftV:HEAD+`layout(location=0) in vec3 a; uniform mat4 uVP; uniform float uT,uPx; uniform vec3 uEye; out float A; out float K; float h(float x){ return fract(sin(x*127.1)*43758.5453); }
void main(){ float id=float(gl_VertexID)+float(gl_InstanceID)*977.; float ph=h(id),sp=.5+h(id+3.)*.8; float t=fract(uT*.055*sp+ph); vec3 w=vec3(1.,.13,.28); vec3 p=a+w*t*(230.+200.*h(id+7.)); p.y+=sin(t*7.+ph*30.)*9.+t*t*46.-2.+t*20.*h(id+1.); p.z+=sin(t*5.+ph*50.)*17.*t; float gust=.45+.55*sin(uT*.33+a.x*.0011+a.z*.0017);
  gl_Position=uVP*vec4(p,1.); float d=distance(p,uEye); gl_PointSize=clamp((15.+t*105.)/(d*uPx),1.,220.); A=smoothstep(0.,.08,t)*pow(1.-t,1.7)*max(gust,0.)*smoothstep(30.,400.,d); K=ph; }`,
driftF:HEAD+LIGHT+`in float A,K; out vec4 o; uniform float uDriftK; void main(){ vec2 q=gl_PointCoord*2.-1.; float r=dot(q,q); if(r>1.) discard; float a=pow(1.-r,1.8)*A*.085*uDriftK; vec3 c=uSunC*.30+amb(vec3(0,1,0))*.3; o=vec4(c*a,a); }`,
cloud:COMMON+LIGHT+`in vec2 uv; out vec4 o; uniform mat4 uIV; uniform sampler2D uDepth; uniform sampler3D uN3; uniform float uT,uTop,uAmt,uJit; uniform int uSteps;
float den(vec3 p,bool fine){ float g=hF(p.xz); float hh=(uTop-p.y); vec3 q=vec3(p.x+uT*3.,p.y*1.5,p.z+uT*1.2); float a=texture(uN3,q/6800.).r,b=texture(uN3,q.zxy/2300.).r; float bil=clamp((a*.62+b*.38-.18)*1.5,0.,1.); float top=uTop+(bil-.5)*430.; float d=smoothstep(0.,130.,top-p.y)*smoothstep(1100.,1500.,p.y); if(d<=0.) return 0.;
  if(fine){ float e=texture(uN3,q/740.).r*.65+texture(uN3,q/260.).r*.35; d-=(1.-e)*.95*(1.-smoothstep(0.,300.,top-p.y)); } return clamp(d*1.6,0.,1.)*uAmt; }
void main(){ float z=texture(uDepth,uv).r; vec4 w=uIV*vec4(uv*2.-1.,z*2.-1.,1.); vec3 e=w.xyz/w.w; vec4 wf=uIV*vec4(uv*2.-1.,1.,1.); vec3 d=normalize(wf.xyz/wf.w-uEye); float L=z>=.9999?60000.:length(e-uEye);
  float hi=uTop+230.,lo=1350.; float t0=0.,t1=L; if(abs(d.y)>1e-4){ float a=(hi-uEye.y)/d.y,b=(lo-uEye.y)/d.y; t0=max(t0,min(a,b)); t1=min(t1,max(a,b)); } else if(uEye.y>hi) t1=-1.; t1=min(t1,min(L,48000.));
  if(t1<=t0||uAmt<=0.){ o=vec4(0,0,0,1); return; }
  float jit=fract(52.9829189*fract(dot(gl_FragCoord.xy+uJit*vec2(5.588,3.17),vec2(.06711056,.00583715)))); float T=1.; vec3 C=vec3(0.); float mu=dot(d,uSun); float ph=mix(.24,1.,.5)*(.55+.9*pow(max(mu,0.),4.)+2.2*pow(max(mu,0.),24.)); vec3 up=amb(vec3(0,1,0)),dn=amb(vec3(0,-1,0)); float n=float(uSteps),dav=0.;
  float span=t1-t0; float lim=min(span,9000.);
  for(int i=0;i<uSteps;i++){ float k=(float(i)+jit)/n; float t=t0+lim*k*k*(span>9000.?1.:1.); float dt=lim*(2.*k)/n+1.; vec3 p=uEye+d*t; float q=den(p,true); if(q>.002){ float od=0.; for(int j=1;j<5;j++) od+=den(p+uSun*float(j*j)*26.,false)*float(2*j-1)*26.; float s=q*.016; float a=1.-exp(-s*dt); float sh=exp(-od*.0075)*.75+exp(-od*.0016)*.25; float dp=clamp((uTop+160.-p.y)/420.,0.,1.);
      vec3 S=uSunC*sh*ph*.26+mix(up,dn*.6+up*.35,dp)*.26; vec3 q3=air(S,p); C+=T*a*q3; T*=1.-a; if(T<.012){T=0.;break;} } }
  o=vec4(C,T); }`,
bright:HEAD+`in vec2 uv; out vec4 o; uniform sampler2D a; uniform float uEx; uniform vec2 px; uniform float uK; void main(){ vec3 s=vec3(0.); for(int y=-1;y<2;y+=2)for(int x=-1;x<2;x+=2) s+=min(texture(a,uv+vec2(x,y)*px).rgb*uEx,vec3(24.)); s*=.25; if(uK>0.){ float l=max(s.r,max(s.g,s.b)); s*=smoothstep(.95,2.2,l);} o=vec4(s,1.); }`,
blur:HEAD+`in vec2 uv; out vec4 o; uniform sampler2D a; uniform vec2 px; void main(){ vec3 s=texture(a,uv).rgb*.227; s+=(texture(a,uv+px*1.385).rgb+texture(a,uv-px*1.385).rgb)*.316; s+=(texture(a,uv+px*3.23).rgb+texture(a,uv-px*3.23).rgb)*.0703; o=vec4(s,1.); }`,
post:HEAD+`in vec2 uv; out vec4 o; uniform sampler2D uC,uCl,uB1,uB2,uB3; uniform float uEx,uGrain,uNight; uniform vec3 uWB; uniform vec2 px;
vec3 tm(vec3 c){ c*=uEx*uWB; c=1.-exp(-c*1.7); float l=dot(c,vec3(.2126,.7152,.0722)); c=mix(vec3(l),c,1.22); c=clamp(c,0.,1.); c=pow(c,vec3(1./2.2)); return mix(c,c*c*(3.-2.*c),.55); }
vec3 g(vec2 u){ vec4 k=texture(uCl,u); return tm(texture(uC,u).rgb*k.a+k.rgb); }
void main(){ vec3 m=g(uv); vec3 L=vec3(.299,.587,.114); vec3 a=g(uv+px*vec2(-.75,-.75)),b=g(uv+px*vec2(.75,-.75)),c=g(uv+px*vec2(-.75,.75)),d=g(uv+px*vec2(.75,.75)); float la=dot(a,L),lb=dot(b,L),lc=dot(c,L),ld=dot(d,L),lm=dot(m,L); float mn=min(lm,min(min(la,lb),min(lc,ld))),mx=max(lm,max(max(la,lb),max(lc,ld)));
  vec3 r=m; if(mx-mn>max(.045,mx*.11)){ vec2 q=vec2(-((la+lb)-(lc+ld)),(la+lc)-(lb+ld)); float rd=max((la+lb+lc+ld)*.03,.008); q=clamp(q/(min(abs(q.x),abs(q.y))+rd),-6.,6.)*px; vec3 A=.5*(g(uv-q*.17)+g(uv+q*.17)),B=A*.5+.25*(g(uv-q*.5)+g(uv+q*.5)); float lB=dot(B,L); r=(lB<mn||lB>mx)?A:B; }
  vec3 bl=(texture(uB1,uv).rgb*.40+texture(uB2,uv).rgb*.34+texture(uB3,uv).rgb*.26)*mix(.17,.42,uNight); r=1.-(1.-r)*(1.-clamp(bl*.8,0.,1.));
  vec2 v=uv-.5; r*=1.-dot(v,v)*.26; r+=(fract(52.98*fract(dot(gl_FragCoord.xy+uGrain,vec2(.0671,.00584))))-.5)/160.; o=vec4(r,1.); }`,
lineV:HEAD+`layout(location=0) in vec3 a; layout(location=1) in vec3 b; layout(location=2) in vec3 c; layout(location=3) in vec2 sd; uniform mat4 uVP; uniform vec2 uRes; uniform float uW; out float S,M,Z; 
void main(){ vec4 p=uVP*vec4(a,1.),q=uVP*vec4(b,1.),r=uVP*vec4(c,1.); S=sd.x; M=sd.y; Z=p.w; if(min(p.w,min(q.w,r.w))<1.){ gl_Position=vec4(2.,2.,2.,1.); return; } vec2 A=p.xy/p.w*uRes,B=q.xy/q.w*uRes,C=r.xy/r.w*uRes; vec2 d1=A-B,d2=C-A; if(length(d1)<1e-3)d1=d2; if(length(d2)<1e-3)d2=d1; if(length(d1)<1e-3){d1=vec2(1,0);d2=d1;} d1=normalize(d1);d2=normalize(d2); vec2 t=d1+d2; t=length(t)<.01?d1:normalize(t); vec2 n=vec2(-t.y,t.x); float ml=1./max(dot(n,vec2(-d1.y,d1.x)),.55); p.xy+=n*sd.x*(uW+1.5)*ml/uRes*p.w; gl_Position=p; gl_Position.z=0.; }`,
lineF:HEAD+`in float S,M,Z; out vec4 o; uniform sampler2D uDepth,uCl; uniform vec2 uRes,uNF; uniform float uW,uA,uSoft,uFlow,uLen,uGhost,uRev,uFade; uniform vec3 uCol; 
void main(){ vec2 u=gl_FragCoord.xy/uRes; float z=texture(uDepth,u).r*2.-1.; float sz=2.*uNF.x*uNF.y/(uNF.y+uNF.x-z*(uNF.y-uNF.x)); float vis=smoothstep(-10.-Z*.010,-2.-Z*.004,sz-Z); if(M>uRev) discard; float e=abs(S)*(uW+1.5); float a=uSoft>0.?pow(max(0.,1.-abs(S)),2.2):1.-smoothstep(uW-.75,uW+.75,e); vis=mix(uGhost,1.,vis);
  vec3 c=uCol; if(uFlow>=0.){ float k=fract(M/260.-uFlow); c=mix(c,vec3(1.),pow(k,7.)*.95); }
  float k=texture(uCl,u).a; o=vec4(c,1.)*a*uA*vis*mix(.12,1.,k)*(1.-uFade*smoothstep(4000.,16000.,Z)); }`,
sprayV:HEAD+`layout(location=0) in vec4 a; uniform mat4 uVP; uniform float uPx; uniform vec3 uEye; out float A,K; void main(){ gl_Position=uVP*vec4(a.xyz,1.); gl_PointSize=clamp((.10+.55*a.w)/(gl_Position.w*uPx),1.,90.); A=pow(1.-a.w,1.6)*4.5; K=0.; }`,
lampV:HEAD+`layout(location=0) in vec4 a; uniform mat4 uVP; uniform float uPx; out float K; void main(){ gl_Position=uVP*vec4(a.xyz,1.); gl_PointSize=clamp(a.w/(gl_Position.w*uPx),2.2,60.); K=min(1.,gl_PointSize/6.); }`,
lampF:HEAD+`in float K; out vec4 o; uniform float uNight; uniform vec3 uCol; void main(){ vec2 q=gl_PointCoord*2.-1.; float r=length(q); o=vec4(uCol*uNight*(exp(-r*r*12.)*.55+pow(max(0.,1.-r),2.)*.035),0.); }`,
copy:HEAD+`in vec2 uv; out vec4 o; uniform sampler2D a; uniform float uK; void main(){ o=vec4(texture(a,uv).rgb*uK,1.); }`
};
