// The mountain: distance-driven patches over three nested relief levels, and the snow / rock / forest surface
'use strict';
const TER = { G: 16, ROOT: 163840, RX: -81920, RY: -69920, MAXL: 12 };
const TVS = GH + `
layout(location=0) in vec2 aG; layout(location=1) in vec4 aI; uniform mat4 uVP; out vec3 vW; 
void main(){ float q=aI.z/16.; vec2 p=aI.xy+aG*q; float h=H(p); vec3 d=vec3(p,h)-uEye; float k=smoothstep(.70,.96,length(d)/aI.w); vec2 g=aG-fract(aG*.5)*2.*k; p=aI.xy+g*q; h=k>0.?H(p):h; vW=vec3(p,h); d=vW-uEye; d.z-=bend(d.xy); gl_Position=uVP*vec4(d,1.); }`;
const TFS = GH + GLIGHT + GSHD + `
in vec3 vW; layout(location=0) out vec4 oC;
uniform sampler2D uNc,uNm,uNf,uSc,uSm,uSf,uMc,uMm,uMf,uLc,uNo,uRad,uTrk,uVg; uniform float uRel,uTime,uMap,uPx,uNight,uVl,uFl,uEv; uniform vec4 uTouch,uCat[8]; uniform float uCatOn; uniform vec3 uCs;
// Sun or shade now, from the minutes at which the sun comes and goes. Where the minute changes slowly it is blended and then compared (a clean line between texels).
// Across a real edge it is compared first; the yes and no of 5 x 5 texels give a smooth outline without steps, which is then drawn as sharp as the picture allows
float lit4(sampler2D s,vec2 u,float t,float soft){ vec2 z=vec2(textureSize(s,0)); float fw=max(fwidth(u.x),fwidth(u.y))*z.x; int l=int(clamp(log2(fw+1e-4)+.2,0.,6.)); z=vec2(textureSize(s,l)); u+=uL.xy/max(length(uL.xy),.05)*vec2(1.3,-1.3)/z; /* read a step toward the sun: on a crest the slope itself, which is finer, draws the edge */ fw=sqrt(fwidth(u.x)*fwidth(u.x)+fwidth(u.y)*fwidth(u.y))*z.x*.5; vec2 q=u*z,f=fract(q)-.5; ivec2 i=ivec2(floor(q)),m=ivec2(z)-1;
  vec2 L=vec2(0.),S=vec2(0.),lo=vec2(9999.),hi=vec2(0.); float G=0.,W=0.;
  for(int k=0;k<9;k++){ ivec2 o=ivec2(k%3,k/3)-1; vec2 e=vec2(o)-f; float w=exp(-dot(e,e)*.62)-.012; vec4 v=texelFetch(s,clamp(i+o,ivec2(0),m),l); vec2 a=sunT(v,l==0); L+=w*vec2(pen(t-a.x),pen(a.y-t)); S+=w*a; G+=w*sunG(v,t); W+=w; lo=min(lo,a); hi=max(hi,a); }
  vec3 q9=vec3(L,G)/W; if(fw<1.1&&(any(greaterThan(hi-lo,vec2(14.)))||q9.z<.99)&&any(greaterThan(q9*(1.-q9),vec3(.0004)))) for(int k=0;k<16;k++){ ivec2 o=k<5?ivec2(k-2,-2):k<10?ivec2(k-7,2):k<13?ivec2(-2,k-11):ivec2(2,k-14); vec2 e=vec2(o)-f; float w=exp(-dot(e,e)*.62)-.012; if(w<=0.) continue; vec4 v=texelFetch(s,clamp(i+o,ivec2(0),m),l); vec2 a=sunT(v,l==0); L+=w*vec2(pen(t-a.x),pen(a.y-t)); S+=w*a; G+=w*sunG(v,t); W+=w; } // the outer ring only where an edge passes
  L/=W; S/=W; G/=W; float h=clamp(.20*fw+soft,.07,.5); vec2 E=smoothstep(.5-h,.5+h,L); L=mix(vec2(pen(t-S.x),pen(S.y-t)),E,smoothstep(vec2(14.),vec2(46.),hi-lo)); return L.x*L.y*smoothstep(.5-h,.5+h,G); }
float nA(vec2 u,float S,float foot){ return textureLod(uNo,u,max(log2(foot*512./S),0.)).a; }
// how much rock shows at a place: the steepness map, broken up in clusters, blocks and stones, with ledges that keep their snow
float rockAt(vec2 q,float z,float rk,float foot,out float led){ q+=z*vec2(.72,-.50); vec4 a=textureLod(uNo,q/330.+.5,max(log2(foot*1.55),0.)); float kz=smoothstep(12000.,15000.,q.y-z*-.50),n=(nA(q/1050.+.31,1050.,foot)-mix(.50,.47,kz))*mix(1.15,.62,kz)+(a.a-.5)*mix(.74,.44,kz)+(nA(q/97.,97.,foot)-.5)*mix(.50,.72,kz)*(1.-smoothstep(4.,30.,foot))+(nA(q/23.+.2,23.,foot)-.5)*.34*(1.-smoothstep(.4,2.6,foot));
  float dp=dot(q,vec2(.8,.6)),dq=dot(q,vec2(.6,-.8)); led=nA(vec2(dp/210.+a.b*.4,(z+.22*dp)/58.),58.,foot)*.65+nA(vec2(dq/90.,(z+.22*dp)/21.),21.,foot)*.35*(1.-smoothstep(3.,14.,foot));
  return rk+n*smoothstep(.16,.50,rk)-smoothstep(.34,.56,led)*.46*smoothstep(.42,.85,rk)*(1.-.85*smoothstep(4.,10.,foot)); }
// bare trees as single crowns, drawn out upward as they stand in the picture; far away only how many there are
float crowns(vec2 p,vec2 v,float foot,float dn){ vec2 q=p/9.,i=floor(q); float aa=clamp(foot/9.*.7,.10,.5),a=0.; for(int y=-1;y<2;y++) for(int x=-1;x<2;x++){ vec2 k=i+vec2(x,y); vec3 h=fract(sin(vec3(dot(k,vec2(127.1,311.7)),dot(k,vec2(269.5,183.3)),dot(k,vec2(74.7,246.1))))*43758.5453); vec2 w=q-k-.5-(h.xy-.5)*.9; float l=length(vec2(dot(w,v)*.50,dot(w,vec2(-v.y,v.x))*1.15))/(.55+.75*h.z); a=max(a,step(fract(h.z*7.7),dn)*(1.-smoothstep(.34-aa*.6,.34+aa,l))); } return mix(a,dn*.62,smoothstep(3.5,9.,foot)); }
vec2 rot(vec2 p,float a){ float c=cos(a),s=sin(a); return vec2(c*p.x-s*p.y,s*p.x+c*p.y); }
void main(){
  vec2 p=vW.xy,dx=dFdx(p),dy=dFdy(p); vec3 V=uEye-vW; float d=length(V); V/=d; float foot=max(length(dx),length(dy)),px=sqrt(max(abs(dx.x*dy.y-dx.y*dy.x),1e-4));
  float wc=wCore(p),wm=wMid(p); vec3 N=vec3(0.); float L=0.; float uTz=uT-uEv*9.*smoothstep(3700.,4900.,vW.z); vec3 M=vec3(1.,0.,0.); float rk=0.; vec2 ln=vec2(0.);
  if(wm<1.){ vec2 u=uvf(p); vec3 n=textureGrad(uNf,u,dx/163840.,dy/163840.).rgb; vec3 m=texture(uMf,u).rgb; N=vec3(n.xy*2.-1.,0.); L=lit4(uSf,u,uTz,.05); M=vec3(m.r,0.,1.-m.b); rk=m.g; }
  if(wm>0.){ vec2 u=uvm(p),k=vec2(1.,-1.)/40960.; vec3 n=textureGrad(uNm,u,dx*k,dy*k).rgb; vec3 m=texture(uMm,u).rgb; N=mix(N,vec3(n.xy*2.-1.,0.),wm); L=mix(L,lit4(uSm,u,uTz,.08),wm); M=mix(M,vec3(m.r,m.g,0.),wm); rk=mix(rk,n.b,wm); }
  if(wc>0.){ vec2 u=uvc(p),k=vec2(1.,-1.)/12288.; vec3 n=textureGrad(uNc,u,dx*k,dy*k).rgb; vec3 m=texture(uMc,u).rgb; N=mix(N,vec3(n.xy*2.-1.,0.),wc); L=mix(L,lit4(uSc,u,uTz,.06),wc); M=mix(M,vec3(m.r,m.g,0.),wc); rk=mix(rk,n.b,wc); ln=(textureGrad(uLc,u,dx*k,dy*k).rg*255.-128.)/vec2(14.,5.)*step(.5,wc)-vec2(9.,25.)*(1.-step(.5,wc)); } else ln=vec2(-9.,-25.);
  N.z=sqrt(max(1.-dot(N.xy,N.xy),.02)); vec3 Nb=N;
  // finer relief than the data holds: patches of wind-packed snow between smooth powder, lanes of the groomer, ski tracks
  float gr=smoothstep(-3.,3.,ln.y),road=smoothstep(-px*.6-.3,px*.6+.3,ln.x);
  vec4 n3=texture(uNo,p/1900.),n4=texture(uNo,p/330.+.5); vec2 wp=p+(vec2(n4.b,n3.b)-.5)*260.; vec4 n1=texture(uNo,rot(wp,.55+n3.r)/230.),n2=texture(uNo,rot(wp,-.1)/61.+.3),n5=texture(uNo,p/520.+.2); float f1=1.-smoothstep(1.2,9.,foot),f2=1.-smoothstep(.3,2.2,foot);
  float wind=smoothstep(.42,.72,n5.b*.6+n3.b*.5)*(.35+.65*smoothstep(.985,.90,N.z)); 
  vec2 sl=(n1.rg-.5)*.20*f1*(1.-.9*gr)*(.12+wind)+(n2.rg-.5)*.15*f2*(1.-.75*gr)*(.25+wind); 
  vec2 gL; { float jx=dFdx(ln.y),jy=dFdy(ln.y),det=dx.x*dy.y-dx.y*dy.x; gL=vec2(jx*dy.y-jy*dx.y,jy*dx.x-jx*dy.x)/(abs(det)<1e-5?1e-5:det); gL/=max(length(gL),.3); } // across the run, toward its middle
  float ste=smoothstep(.965,.86,Nb.z)*(1.-gr)*(1.-road),nr9=1.-smoothstep(6.,20.,foot),wG=gr*step(.5,wc)*(1.-smoothstep(3.,8.,foot)),wS=max(ste*nr9,wG),ski=0.; vec2 fs=vec2(0.);
  if(wS>.01){ bool onr=gr>.5; vec2 fd=onr?vec2(-gL.y,gL.x):Nb.xy/max(length(Nb.xy),.05)+(vec2(n3.r,n3.g)-.5)*.9; float sc=onr?150.:380.,l0=max(log2(mix(foot,px,.5)*512./sc),2.2); vec3 q=vec3(0.); for(float k=-2.;k<2.5;k++) q+=textureLod(uNo,(p+fd*k*(onr?12.+k:36.+4.*k))/sc,l0).rgb; fs=q.rg/5.-.5; ski=(q.b/5.-.5)*wG; sl+=fs*(onr?wG*.55:ste*nr9*(.50+.5*n5.b)); }
  float lane=sin(ln.y*1.12)*gr*smoothstep(21.,15.,ln.y)*(1.-smoothstep(1.4,4.5,foot));
  if(wc>.5&&ln.y>-9.){ float w=max(1.15,foot*1.1),q=(ln.y+.9)/w; sl-=gL*(.33*1.15/w*-2.*q*exp(-q*q)*(1.-road)+cos(ln.y*1.12)*.038*gr*smoothstep(21.,15.,ln.y)*(1.-smoothstep(1.2,3.6,foot))+cos(ln.y*5.7)*.075*gr*(1.-smoothstep(.28,.62,foot))); } // windrow at the edge, a ridge between two passes, corduroy
  { float mg=step(.5,wc)*(1.-gr)*smoothstep(-25.,-14.,ln.y)*smoothstep(.950,.905,Nb.z)*smoothstep(.42,.56,n5.r)*(1.-smoothstep(1.4,3.6,foot)); if(mg>.01){ vec2 q=p/6.2,i=floor(q),g=vec2(0.); for(int y=-1;y<2;y++) for(int x=-1;x<2;x++){ vec2 k=i+vec2(x,y),h=fract(sin(vec2(dot(k,vec2(127.1,311.7)),dot(k,vec2(269.5,183.3))))*43758.5453),v=q-k-.15-.7*h; g-=v*exp(-dot(v,v)*4.2); } sl-=g*mg*.85; } } // moguls beside the steep runs
  float tk=0.,sd=-12.,st=0.; if(wc>.5){ vec2 u=uvc(p),e=vec2(1./4096.,0.); float l=log2(max(foot/3.,.5)); vec2 t0=textureGrad(uTrk,u,dx*vec2(1.,-1.)/12288.,dy*vec2(1.,-1.)/12288.).rg,ta=textureLod(uTrk,u+e.xy,l).rg-textureLod(uTrk,u-e.xy,l).rg,tb=textureLod(uTrk,u-e.yx,l).rg-textureLod(uTrk,u+e.yx,l).rg; tk=t0.r; sl-=vec2(ta.r,tb.r)*.23*(1.-gr)*(1.-smoothstep(5.,13.,foot));
    if(t0.g>.01){ sd=(t0.g-.5)*24.+(n2.b-.5)*2.6*f2; st=smoothstep(-px*.6-.45,px*.6+.45,sd)*(1.-.8*gr); vec2 gs=vec2(ta.g,tb.g)*4.; float q=(sd+1.9)/1.25,bk=exp(-q*q); sl=sl*(1.-.5*st)-gs*(q*bk*1.15)*(1.-gr)*(1.-smoothstep(1.6,4.5,foot)); } } // streets and yards lie lower, with the ploughed snow along them
  // rock breaks through the snow: a threshold broken up by ridged noise, and ledges that keep their snow
  float cl=wc>.5?.5:.52,w=.05+.10*smoothstep(2.,30.,foot),led=.5,rf=0.; if(rk>.03) rf=rockAt(p,vW.z,rk,foot,led); float rock=smoothstep(cl-w,cl+w+.02,rf);
  float far9=smoothstep(4.,11.,foot); if(far9>.01&&rk>.02){ float dp=dot(p,vec2(.8,.6)),lf=texture(uNo,vec2(dp/2900.+n3.b*.5,(vW.z+.30*dp+260.*(n3.a-.5)+90.*(n4.b-.5))/900.)).a,l2=texture(uNo,p/760.+.13).a; rock*=1.-far9*max(.58*smoothstep(.54,.80,lf),.55*smoothstep(.56,.80,l2)); led=mix(led,lf*.6+l2*.4,far9)+far9*(clamp((rk-.60)/.40,0.,1.)-.5)*.9; }
  vec2 gR=vec2(0.); if(rf>cl-.16&&foot<16.){ float e=max(1.1,foot*.85),l2; vec2 gz=-Nb.xy/max(Nb.z,.2); float fa=rockAt(p+vec2(e,0.),vW.z+gz.x*e,rk,foot,l2),fb=rockAt(p+vec2(0.,e),vW.z+gz.y*e,rk,foot,l2); vec3 hr=5.*smoothstep(vec3(cl-.07),vec3(cl+.34),vec3(rf,fa,fb))+2.6*max(vec3(rf,fa,fb)-cl,0.); gR=(hr.yz-hr.x)/e; float l=length(gR); gR*=min(1.,1.5/max(l,1e-4))*(1.-smoothstep(6.,16.,foot)); } // the rock stands out of the snow: a lit side, a side in shade, a hollow around it
  rock*=1.-road; rock=mix(rock,clamp(rk*.95,0.,1.),smoothstep(22.,80.,foot)*.7);
  N=normalize(vec3(N.xy-(sl*(1.-rock)+gR+rock*((texture(uNo,p/33.).rg-.5)*1.1*f2+(n1.rg-.5)*.8*f1+vec2(led-.45)*.35*(1.-smoothstep(4.,30.,foot))))*N.z,N.z));
  float fo=M.y*(1.-smoothstep(2230.,2400.,vW.z+(n4.b-.5)*160.)); vec3 al=vec3(.895,.915,.94)*(1.-.10*M.z)*(.955+.08*n3.b)*(1.-.050*gr)*(1.+.035*lane+.30*ski)*(1.-.085*tk*(1.-gr));
  vec3 rc=mix(vec3(.085,.074,.068),vec3(.265,.222,.186),clamp(n4.b*.7+(led-.4)*.9+(n2.b-.5)*.9*f2,0.,1.))*(.72+.56*n1.b); rc*=mix(vec3(1.),vec3(1.02,.92,.84)*(.16+.50*clamp((n3.a-.45)*1.9+(led-.45)*1.3+.42,0.,1.)),smoothstep(3.,11.,foot)); rc=mix(rc,al,(.06+.30*smoothstep(.55,.95,N.z)*n4.b)*(1.-.6*smoothstep(5.,12.,foot))); al=mix(al,rc,rock);
  // bare forest: grey-brown twigs over snow, seen as a grain of crowns
  float tr=texture(uNo,p/120.).b*.35+texture(uNo,p/41.+.1).b*.4+texture(uNo,p/15.).b*.25*f2; float fd=smoothstep(.40,.62,tr+fo*.62-.30)*smoothstep(.05,.3,fo); fd=mix(fd,fo*.9,smoothstep(8.,30.,foot)); if(fd>.02) fd=crowns(p,normalize(V.xy),foot,fd); al=mix(al,mix(vec3(.115,.10,.092),vec3(.20,.175,.16),n2.b),fd*.84*(1.-road)*(1.-rock));
  al=mix(al,mix(vec3(.60,.585,.565),vec3(.34,.33,.325),smoothstep(.30,.66,n2.b*.55+n4.b*.30+n1.b*.15)*smoothstep(-.5,2.6,sd)),st*.86*(1.-rock)); al=mix(al,vec3(.20,.205,.215),road*.80);
  float vg=0.,vf=0.,Lh=1.; if(wc>.5){ vec2 v2=texture(uVg,uvc(p)).rg; vg=v2.r; vf=v2.g; Lh=houses(vW,vec3(0.,0.,1.)); float tr=smoothstep(.07,.60,vg)*(.25+.75*smoothstep(.38,.60,n4.b*.5+n2.b*.5)); al*=mix(vec3(1.),vec3(.86,.84,.815),tr*(1.-rock)*.8); } 
  // light
  float nl=dot(N,uL),ao=M.x,vis=ao*(.5+.5*Nb.z); if(uCs.z>0.){ vec2 q=p+uCs.xy; float cv=textureLod(uNo,q/21000.,3.).b*.55+textureLod(uNo,q/7600.+.37,2.).b*.33+textureLod(uNo,q/2500.,2.).b*.12; L*=1.-uCs.z*smoothstep(.50,.60,cv); } L*=1.-.85*clamp(dot(gR,uL.xy)/max(length(uL.xy),.05)*1.3,0.,1.); if(d<22000.){ float q9=smoothstep(.40,.64,textureLod(uNo,p/260.,2.).b*.65+textureLod(uNo,p/67.+.4,1.).b*.35),cg=min(smoothstep(.015,.12,px*px/(foot*foot)),1.-smoothstep(.10,.60,fwidth(L))); L*=mix(q9,1.,cg); } /* the far side of a crest, seen on edge: a broken thread of light, not a drawn line */ L*=Lh; vec3 key=keyCol(vW.z); float nlw=max(nl,0.); /* under a high sun the eye opens the shading of white snow, and so does the picture */ { float fl=uL.z*.927+length(uL.xy)*.375; nlw=fl*pow(nlw/fl,1.+uRel*smoothstep(.10,.34,uL.z)); }
  float snow=(1.-rock)*(1.-fd)*(1.-road); vec3 R=reflect(-uL,N); float fw=pow(max(dot(R,V),0.),5.)*.55+pow(max(dot(-uL,V),0.),4.)*.25; 
  vec3 E=key*L*nlw*(1.+fw*snow);
  float aor=mix(ao,ao/(1.-.80*(1.-ao)),.85); float sh9=1.-clamp(L*nlw*6.,0.,1.); vec3 Ns=mix(N,Nb,.55*rock); Ns.xy*=1.+1.1*sh9*(1.-rock); /* where there is no sun the eye opens up and reads the form from the sky alone */ aor=mix(aor,aor*mix(1.,ao,.75),sh9); vec3 Es=skyE(normalize(Ns))*aor*(1.-.40*smoothstep(.22,.92,vg))*(1.+.45*rock); /* rock among snow is lit by the snow around it */
  vec2 ub=uvm(p+Nb.xy*650.); vec3 B=textureLod(uRad,ub,2.6).rgb*.6+textureLod(uRad,ub,4.2).rgb*.4; Es+=B*(1.-vis)*.66; Es=mix(Es,dot(Es,vec3(.25,.60,.15))*mix(vec3(1.05,1.,.90),vec3(1.0,1.,.99),smoothstep(.13,.28,uL.z)),.50*L*abs(uEv)*(1.-.55*smoothstep(.16,.40,uL.z))*smoothstep(0.,.06,nl)); // in the sun the eye takes the blue out of white snow
  E+=key*L*snow*smoothstep(.0,.07,nl)*pow(max(dot(-uL,V),0.),6.)*pow(1.-max(dot(N,V),0.),3.)*.42; // silk on the snow toward the sun
  Es=mix(Es,dot(Es,vec3(.25,.60,.15))*vec3(1.02,1.,1.08),.42*rock); // bare rock is grey, also in blue light
  vec3 c=al*(E+Es)/3.14159265;
  c*=uExp; if(px<1.1&&snow>.5&&L>.3&&uL.z>.02){ float cs=exp2(ceil(log2(px*1.5))); vec2 q=p/cs,i=floor(q); vec3 h=fract(sin(vec3(dot(i,vec2(12.99,78.23)),dot(i,vec2(39.35,11.13)),dot(i,vec2(73.16,52.24))))*43758.5453); if(h.x>.982){ vec2 f=(fract(q)-.5)*cs/px; float tw=pow(.5+.5*sin(h.y*40.+dot(V,vec3(h.yz,.4)-.5)*900.+uTime*(.5+h.z)),10.),mu=max(dot(-V,uL),0.); c+=key*uExp*L*tw*exp(-dot(f,f)*2.2)*(.30+2.4*mu*mu)*(1.-smoothstep(.45,1.1,px))*smoothstep(0.,.12,nl)*1.3; } } // glints of single crystals, close by
   if(uFl>.004&&vf>.004){ vec2 u=uvc(p),e=vec2(2.5/2048.,0.),g=vec2(texture(uVg,u+e.xy).g-texture(uVg,u-e.xy).g,texture(uVg,u-e.yx).g-texture(uVg,u+e.yx).g); g/=max(length(g),.05); float gn=(n2.b-.5)*.5*f2+(n1.b-.5)*.35+ski*1.2; c+=al*vec3(.93,.965,1.)*-log(1.-.996*vf)*clamp(.62*N.z+2.1*dot(N.xy-Nb.xy*.55,g)+gn,.12,1.7)*uFl; } if(uVl>.004&&wc>.5){ float g=-log(1.-.996*vg); c+=al*vec3(1.,.585,.285)*(g*(.55+.45*Nb.z)+g*g*.25)*uVl; }
  if(uCatOn>.004&&wc>.5){ float g=0.; for(int i=0;i<8;i++){ vec2 q=p-uCat[i].xy; float a=dot(q,uCat[i].zw),b=dot(q,vec2(-uCat[i].w,uCat[i].z)); if(a>-20.&&a<230.&&abs(b)<110.){ float w=4.5+.44*max(a,0.); g+=exp(-b*b/(w*w)*1.3)*smoothstep(-3.,10.,a)*smoothstep(230.,70.,a)/(1.+a*a/5200.)*.85+.30*exp(-dot(q,q)/60.); } } c+=al*vec3(1.,.96,.88)*g*uCatOn*(.55+.45*clamp(Nb.z,0.,1.)); }
  oC=vec4(air(c,uEye,vW,d),d*.001);
}`;
// low resolution top view of the light leaving the ground: feeds the bounce light
const RADFS = GH + GLIGHT + `in vec2 vUV; uniform sampler2D uNm,uSm,uMm; out vec4 o; void main(){ vec2 u=vUV; vec3 n=textureLod(uNm,u,4.).rgb,N=vec3(n.xy*2.-1.,0.); N.z=sqrt(max(1.-dot(N.xy,N.xy),.02)); vec4 S=textureLod(uSm,u,3.); vec3 M=textureLod(uMm,u,2.).rgb; float z=h16(uHm,u); vec3 al=mix(vec3(.88,.90,.92),vec3(.2,.18,.17),clamp(n.b+M.g*.7,0.,1.)); o=vec4(al*(keyCol(z)*lit(S)*max(dot(N,uL),0.)+skyE(N)*M.r),1.); }`;
TER.programs = function () { TER.prog = GLX.program(TVS, TFS, 'terrain'); TER.rad = GLX.program(GLX.FULLVS, RADFS, 'bounce'); };
TER.noiseMap = function () {
  const gl = GLX.gl;
  const p = GLX.program(GLX.FULLVS, NOISEFS, 'noise'); TER.noise = GLX.tex(512, 512, { i: gl.RGBA8, f: gl.RGBA, t: gl.UNSIGNED_BYTE, mips: true, wrap: gl.REPEAT, aniso: 4 }); const f = GLX.target([TER.noise]); gl.bindFramebuffer(gl.FRAMEBUFFER, f.fb); gl.viewport(0, 0, 512, 512); GLX.use(p); GLX.full(); gl.bindFramebuffer(gl.FRAMEBUFFER, null); gl.activeTexture(gl.TEXTURE15); gl.bindTexture(gl.TEXTURE_2D, TER.noise.t); gl.generateMipmap(gl.TEXTURE_2D);
};
TER.init = function () {
  const gl = GLX.gl, n = TER.G, v = [], ix = [];
  for (let j = 0; j <= n; j++) for (let i = 0; i <= n; i++) v.push(i, j);
  for (let j = 0; j < n; j++) for (let i = 0; i < n; i++) { const a = j * (n + 1) + i, b = a + 1, c = a + n + 1, d = c + 1; if ((i + j) & 1) ix.push(a, b, c, b, d, c); else ix.push(a, b, d, a, d, c); }
  TER.vao = gl.createVertexArray(); gl.bindVertexArray(TER.vao);
  let b = gl.createBuffer(); gl.bindBuffer(gl.ARRAY_BUFFER, b); gl.bufferData(gl.ARRAY_BUFFER, new Float32Array(v), gl.STATIC_DRAW); gl.enableVertexAttribArray(0); gl.vertexAttribPointer(0, 2, gl.FLOAT, false, 0, 0);
  b = gl.createBuffer(); gl.bindBuffer(gl.ELEMENT_ARRAY_BUFFER, b); gl.bufferData(gl.ELEMENT_ARRAY_BUFFER, new Uint16Array(ix), gl.STATIC_DRAW); TER.count = ix.length;
  TER.inst = new Float32Array(4 * 4096); TER.ib = gl.createBuffer(); gl.bindBuffer(gl.ARRAY_BUFFER, TER.ib); gl.bufferData(gl.ARRAY_BUFFER, TER.inst.byteLength, gl.DYNAMIC_DRAW); gl.enableVertexAttribArray(1); gl.vertexAttribPointer(1, 4, gl.FLOAT, false, 0, 0); gl.vertexAttribDivisor(1, 1); gl.bindVertexArray(null);
  TER.radT = GLX.tex(256, 256, { i: gl.RGBA16F, f: gl.RGBA, t: gl.HALF_FLOAT, mips: true }); TER.radF = GLX.target([TER.radT]);
  // height bounds for culling: pyramids of min and max
  TER.pyr = {}; for (const L of ['mid', 'far']) { const c = LEV[L], h = DATA.h[L]; let n0 = c.n, lo = new Float32Array(n0 * n0), hi = new Float32Array(n0 * n0); for (let i = 0; i < lo.length; i++) lo[i] = hi[i] = c.lo + h[i] * .1; const P = [{ n: n0, lo, hi }]; while (n0 > 4) { const m = n0 >> 1, a = new Float32Array(m * m), b2 = new Float32Array(m * m), q = P[P.length - 1]; for (let j = 0; j < m; j++) for (let i = 0; i < m; i++) { const k = 2 * j * n0 + 2 * i; a[j * m + i] = Math.min(q.lo[k], q.lo[k + 1], q.lo[k + n0], q.lo[k + n0 + 1]); b2[j * m + i] = Math.max(q.hi[k], q.hi[k + 1], q.hi[k + n0], q.hi[k + n0 + 1]); } P.push({ n: m, lo: a, hi: b2 }); n0 = m; } TER.pyr[L] = P; }
  TER.cache = new Map();
};
TER.bounds = function (x, y, s) {
  const key = x * 4e6 + y + s * 1e-3; let r = TER.cache.get(key); if (r) return r;
  const inMid = Math.abs(x + s / 2) + s / 2 < 20000 && Math.abs(y + s / 2 - 4000) + s / 2 < 20000, L = inMid ? 'mid' : 'far', c = LEV[L], P = TER.pyr[L]; let k = 0; while (k < P.length - 1 && 2 * c.half / P[k].n < s * .5) k++;
  const q = P[k], cs = 2 * c.half / q.n; let lo = 1e9, hi = -1e9; const i0 = Math.max(0, Math.floor((x - c.x + c.half) / cs) - 1), i1 = Math.min(q.n - 1, Math.floor((x + s - c.x + c.half) / cs) + 1), j0 = Math.max(0, Math.floor((c.y + c.half - y - s) / cs) - 1), j1 = Math.min(q.n - 1, Math.floor((c.y + c.half - y) / cs) + 1);
  for (let j = j0; j <= j1; j++) for (let i = i0; i <= i1; i++) { const m = j * q.n + i; if (q.lo[m] < lo) lo = q.lo[m]; if (q.hi[m] > hi) hi = q.hi[m]; }
  if (lo > hi) { lo = 0; hi = 5100; } r = [lo - 25, hi + 25]; if (TER.cache.size > 60000) TER.cache.clear(); TER.cache.set(key, r); return r;
};
TER.select = function (cam, tpx) { // tpx: wanted size of one quad in pixels
  let n = 0; const I = TER.inst, e = cam.eye, F = cam.planes, D0 = cam.focal / tpx, G = TER.G;
  const walk = (x, y, s, l) => {
    const b = TER.bounds(x, y, s), hx = s / 2, cx = x + hx - e[0], cy = y + hx - e[1], dh = Math.max(Math.hypot(cx, cy) - s, 0), drop0 = dh * dh * 6.828e-8, zc = (b[0] + b[1]) / 2 - e[2] - drop0 * .9, hz = (b[1] - b[0]) / 2 + drop0 * .1 + s * s * 7e-8 + dh * s * 1.4e-7;
    for (let i = 0; i < 5; i++) { const p = F[i]; if (p[0] * cx + p[1] * cy + p[2] * zc + Math.abs(p[0]) * hx + Math.abs(p[1]) * hx + Math.abs(p[2]) * hz + p[3] < 0) return; }
    const dx = Math.max(Math.abs(cx) - hx, 0), dy = Math.max(Math.abs(cy) - hx, 0), dz = Math.max(Math.abs((b[0] + b[1]) / 2 - e[2]) - (b[1] - b[0]) / 2, 0), d = Math.sqrt(dx * dx + dy * dy + dz * dz), q = s / G;
    if (l < TER.MAXL && d < q * D0) { const h = hx, a = cx > 0 ? 0 : 1, c = cy > 0 ? 0 : 1; walk(x + a * h, y + c * h, h, l + 1); walk(x + (1 - a) * h, y + c * h, h, l + 1); walk(x + a * h, y + (1 - c) * h, h, l + 1); walk(x + (1 - a) * h, y + (1 - c) * h, h, l + 1); return; }
    if (n < 4096) { I[n * 4] = x; I[n * 4 + 1] = y; I[n * 4 + 2] = s; I[n * 4 + 3] = 2 * q * D0; n++; }
  };
  walk(TER.RX, TER.RY, TER.ROOT, 0); TER.n = n;
  const gl = GLX.gl; gl.bindBuffer(gl.ARRAY_BUFFER, TER.ib); gl.bufferSubData(gl.ARRAY_BUFFER, 0, I.subarray(0, n * 4)); return n;
};
TER.draw = function (U) { const gl = GLX.gl, T = DATA.tex; GLX.use(TER.prog); GLX.sets(U); GLX.sets(SHD.uniforms()); GLX.sets({ uRel: APP.rel === undefined ? .9 : APP.rel, uNc: T.core.n, uNm: T.mid.n, uNf: T.far.n, uSc: T.core.s, uSm: T.mid.s, uSf: T.far.s, uMc: T.core.m, uMm: T.mid.m, uMf: T.far.m, uLc: T.core.l, uNo: TER.noise, uRad: TER.radT, uTrk: TER.tracks, uEv: APP.O.keyMoon ? 0 : APP.t > 720 ? 1 : -1, uVg: LIFE.spillT, uVl: (LIFE.Q0 = LIFE.times(APP.t)).lamp * .55, uFl: LIFE.Q0.flood * .60, uCatOn: LIFE.Q0.groom * .9, uCat: LIFE.catLights() }); gl.bindVertexArray(TER.vao); gl.drawElementsInstanced(gl.TRIANGLES, TER.count, gl.UNSIGNED_SHORT, 0, TER.n); gl.bindVertexArray(null); };
TER.bounce = function (U) { const gl = GLX.gl, T = DATA.tex; gl.bindFramebuffer(gl.FRAMEBUFFER, TER.radF.fb); gl.viewport(0, 0, 256, 256); gl.disable(gl.DEPTH_TEST); GLX.use(TER.rad); GLX.sets(U); GLX.sets({ uNm: T.mid.n, uSm: T.mid.s, uMm: T.mid.m }); GLX.full(); gl.activeTexture(gl.TEXTURE15); gl.bindTexture(gl.TEXTURE_2D, TER.radT.t); gl.generateMipmap(gl.TEXTURE_2D); };
