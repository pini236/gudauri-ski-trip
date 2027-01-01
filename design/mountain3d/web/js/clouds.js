// The sea of cloud in the valleys: a relief of domes upon domes that shades itself, drawn with the mountain and as sharp as the mountain
'use strict';
const CLOUD = { G: 16, ROOT: 327680 };
// one tile of 3.8 km: the relief of the sea, domes upon domes with round valleys (bake/cloudtile.py)
const TILEFS = `in vec2 vUV; out vec4 o; uniform sampler2D uT; uniform vec2 uR; float v(ivec2 i){ vec2 c=floor(texelFetch(uT,i&511,0).rg*255.+.5); return (c.x*16.+floor(c.y/16.))/4095.; }
vec4 w4(float f){ float g=1.-f; return vec4(g*g*g,4.-3.*f*f*(2.-f),4.-3.*g*g*(2.-g),f*f*f)/6.; }
void main(){ vec2 u=vec2(vUV.x,1.-vUV.y)*512.-.5; ivec2 i=ivec2(floor(u)); vec4 a=w4(fract(u.x)),b=w4(fract(u.y)); float s=0.; for(int y=0;y<4;y++) for(int x=0;x<4;x++) s+=v(i+ivec2(x-1,y-1))*a[x]*b[y]; o=vec4(s*uR.y+uR.x,0.,0.,1.); }`;
// the grain of vapour, in three dimensions: big soft puffs, and small ones
const PUFFS = `in vec2 vUV; out vec4 o; uniform float uZ; vec3 h3(vec3 p,float n){ p=mod(p,n)+n*.37; vec3 q=fract(p*vec3(.1031,.1030,.0973)); q+=dot(q,q.yxz+33.33); return fract((q.xxy+q.yxx)*q.zyx); }
float wo(vec3 p,float n){ p*=n; vec3 i=floor(p),f=p-i; float m=1.; for(int a=-1;a<2;a++) for(int b=-1;b<2;b++) for(int c=-1;c<2;c++){ vec3 g=vec3(a,b,c),r=g+h3(i+g,n)-f; m=min(m,dot(r,r)); } return 1.-sqrt(m); }
float vn(vec3 p,float n){ p*=n; vec3 i=floor(p),f=p-i; f=f*f*(3.-2.*f); float s=0.; for(int k=0;k<8;k++){ vec3 g=vec3(k&1,(k>>1)&1,k>>2),w=mix(1.-f,f,g); s+=h3(i+g,n).x*w.x*w.y*w.z; } return s; }
void main(){ vec3 p=vec3(vUV,uZ); float a=vn(p,4.)*.5+vn(p,8.)*.32+vn(p,16.)*.18,w=wo(p,4.)*.58+wo(p,8.)*.29+wo(p,16.)*.13; o=vec4(clamp(a*.45+w*.55,0.,1.),wo(p,9.)*.6+wo(p,18.)*.4,0.,1.); }`;
// height above which a point is in the sun, for the whole region: the highest ray past every ridge toward the sun, found by doubling
const RAYFS = `in vec2 vUV; out vec4 o; uniform sampler2D uT; uniform vec3 uS; void main(){ vec2 q=vUV+uS.xy; float a=textureLod(uT,vUV,0.).r,b=q.x<0.||q.y<0.||q.x>1.||q.y>1.?-3000.:textureLod(uT,q,0.).r-uS.z; o=vec4(max(a,b),0.,0.,1.); }`;
// the highest and the lowest land under every cell, and under every larger cell
const EXTFS = `uniform sampler2D uT; uniform float uF; out vec4 o; void main(){ ivec2 i=ivec2(gl_FragCoord.xy)*2; vec2 m=vec2(-9e3,9e3); for(int k=0;k<4;k++){ vec2 t=texelFetch(uT,i+ivec2(k&1,k>>1),0).rg; if(uF>.5) t=vec2(dot(t,vec2(6528.,25.5))-3000.); m=vec2(max(m.x,t.x),min(m.y,t.y)); } o=vec4(m,0.,1.); }`;
const CSH = GH + GLIGHT + `uniform sampler2D uTh,uNo,uCo; uniform sampler2D uMx,uMy; uniform vec2 uWd; uniform float uTop,uQ,uBank,uSilk,uUp,uFoc; const float S1=3800.;
// the highest and the lowest land within about r of a point
vec2 peak(vec2 p,float r){ float m=wMid(p); vec2 o=vec2(0.); if(m>0.) o+=textureLod(uMx,uvm(p),max(log2(r/40.)+.35,0.)).rg*m; if(m<1.) o+=textureLod(uMy,uvf(p),max(log2(r/160.)+.35,0.)).rg*(1.-m); return o+3000.; }
void cu(vec2 p,out vec2 u1,out float am,out float sw){ vec2 a=p+uWd; vec2 w=vec2(sin(a.y/4300.+1.3)+.55*sin(a.x/2700.+a.y/5200.),sin(a.x/3900.)+.55*sin(a.y/3100.-a.x/6100.+2.)); float n=textureLod(uNo,a/47000.+.2,1.).b,n2=textureLod(uNo,a/13000.+.6,2.).b; a+=w*560.; u1=a/S1; am=(.55+.65*smoothstep(.30,.70,n))*(.62+.70*smoothstep(.34,.68,n2)); sw=(w.x+w.y)*14.+(n-.5)*120.; }
// where the cloud is thin over the land its domes are small; far away the eye no longer parts them
float low(float t,float d){ return mix(.30,1.,smoothstep(10.,240.,t))*(1.-.35*smoothstep(9000.,40000.,d)); }
float cover(float g,float l){ return 52.*(1.-smoothstep(-38.,6.,g-l)); }
// a wall does not hold cloud: how steep the land is, over a few hundred metres (y: how far a gully lies under its ribs)
vec2 wall(vec2 p,float g){ vec2 o=uvm(p); float h=textureLod(uCo,o,0.).r,q=(h+3000.-g)/130.,st=length(vec2(textureLod(uCo,o+vec2(1./256.,0.),0.).r-h,textureLod(uCo,o+vec2(0.,1./256.),0.).r-h))/160.; return vec2(1.-.94*smoothstep(.26,.50,st),q/(1.+abs(q))*wMid(p)); }
float tongue(vec2 p,float g,float l,vec2 k){ float q=(g-l+10.)/95.; vec2 a=p+uWd*.6; return exp(-q*q)*k.x*(58.*k.y+95.*(textureLod(uNo,a/2900.,1.).b*.6+textureLod(uNo,a.yx/1150.+.3,1.).b*.4-.5)); }
// north of the watershed the cloud lies higher, and pours over the Cross Pass
float bk(vec2 p){ float a=(p.x+3800.)/1500.,y=mix(-100.,-1300.,exp(-a*a)); return uBank*smoothstep(y,y+2000.,p.y); }`;
// how much of a light at w comes out of the cloud
const SEAG = `uniform vec2 uWd; uniform float uTop,uBank;
float cover(float g,float l){ return 52.*(1.-smoothstep(-38.,6.,g-l)); }
float bk(vec2 p){ float a=(p.x+3800.)/1500.,y=mix(-100.,-1300.,exp(-a*a)); return uBank*smoothstep(y,y+2000.,p.y); }
float above(vec3 w){ vec2 a=w.xy+uWd; float sw=(sin(a.y/4300.+1.3)+.55*sin(a.x/2700.+a.y/5200.)+sin(a.x/3900.)+.55*sin(a.y/3100.-a.x/6100.+2.))*14.+(textureLod(uNo,a/47000.+.2,1.).b-.5)*120.,l=uTop+bk(w.xy)+sw,g=H(w.xy); return 1.-smoothstep(-6.,40.,max(l+12.,g+cover(g,l))-w.z); }`;
// the mesh is only the outer skin, a little above the cloud; what is seen is found inside it
const CVS = CSH + `layout(location=0) in vec2 aG; layout(location=1) in vec4 aI; uniform mat4 uVP; out vec3 vW; out float vG;
void main(){ float q=aI.z/16.; vec2 p=aI.xy+aG*q; float d=length(vec3(p,uTop)-uEye),k=smoothstep(.70,.96,d/aI.w); vec2 g=aG-fract(aG*.5)*2.*k; p=aI.xy+g*q; vec2 u1; float am,sw; cu(p,u1,am,sw); float qs=d*uQ,l=uTop+bk(p)+sw,gr=H(p); vec2 pk=uUp>0.?peak(p,q*(1.+k)):vec2(gr); float y=textureLod(uTh,u1,max(log2(qs/3.7)-.4,0.)).r*am*low(l-gr,d)+uUp*(1.+qs*.010);
  // the skin never lets a ridge through where cloud may lie on it: it goes by the highest land between its points
  vec2 wk=wall(p,gr); float tg=tongue(p,gr,l,wk); l+=tg; float z=max(l+y,min(pk.x,l+95.)+cover(pk.y,l)*wk.x+uUp*.6); vG=pk.y-l; vW=vec3(p,z); vec3 e=vW-uEye; e.z-=bend(e.xy); gl_Position=uVP*vec4(e,1.); }`;
// The eye goes into the cloud and gathers light on its way: from the sun as far as the domes before it let it through, from the sky as far as it is open
const CFS = CSH + `in vec3 vW; in float vG; layout(location=0) out vec4 oC; layout(location=1) out vec4 oD; uniform sampler2D uSh,uGlow,uRad; uniform sampler3D uN3; uniform float uPk,uSeaL,uLampOn,uSoft,uBr,uEvo,uAm,uNight;
float ign(vec2 p){ return fract(52.9829189*fract(dot(p,vec2(.06711056,.00583715)))); }
float tq(vec2 u,float l){ return textureLod(uTh,u,l).r; }
void main(){ vec3 D=vW-uEye; float d=length(D); D/=d; vec2 p=vW.xy,u1,u2,u3; float am,sw,am2,sw2; 
  // toward the horizon the sea dissolves in the haze of the sky, evenly over more than a degree
  float hl=length(vW.xy-uEye.xy),dep=(uEye.z-vW.z)/hl+hl*6.828e-8-2.*sqrt(max(uEye.z-uTop,1.)*6.828e-8),hz=smoothstep(-.0005,.026,dep); if(hz<.004) discard;
  cu(p,u1,am,sw); cu(p+D.xy*500.,u2,am2,sw2); vec2 du=(u2-u1)/500.,Ld=normalize(uL.xy+1e-5); { float a,b; cu(p+Ld*400.,u3,a,b); } vec2 dL=(u3-u1)/400.;
  float l0=uTop+bk(p)+sw,dl=(uTop+bk(p+D.xy*500.)+sw2-l0)/500.,px=d/uFoc*uPk,sl=max(abs(D.z),.03),lod=max(log2(px/3.7),0.),ln=max(log2(px/7.),0.);
  float g0=H(p); vec2 wk=wall(p,g0); l0+=tongue(p,g0,l0,wk); if(vG>84.) discard;
  float tz=uL.z/max(length(uL.xy),.03),ds0=max(13.,px*1.4),jt=ign(gl_FragCoord.xy),s=jt*ds0*.7,de=ds0,pd=-1.,ps=0.,gr=1./(abs(D.z)+.40*length(D.xy)),T=1.,W=0.,S=0.,Th=0.,Cs=0.,Cf=0.,Cg=0.,sx=-1e5,hb=0.,sm=1.,mu=dot(D,uL); bool in0=false; vec4 hs=vec4(0.); vec3 Ck=vec3(0.),sk=vec3(0.);
  float La=clamp(90./sl,70.,700.),sa=0.,ga=g0,gb=H(p+D.xy*La);
  for(int i=0;i<34;i++){ vec3 q=vec3(p,vW.z)+D*s; if(s>sa+La){ sa+=La*floor((s-sa)/La); ga=H(p+D.xy*sa); gb=H(p+D.xy*(sa+La)); } float g=mix(ga,gb,(s-sa)/La); if(q.z<g-1.) break;
    float l=l0+dl*s,sh=am*low(l-g,d); vec2 u=u1+du*s; vec2 n=textureLod(uN3,vec3(q.xy+uWd*1.35,q.z*1.3+uEvo)/480.,ln).rg-vec2(.48,.50);
    float nz=n.r*92.+n.g*30.,h=max(l+tq(u,lod)*sh,g+cover(g,l)*wk.x)+nz,dd=h-q.z,ds=ds0;
    if(dd<0.&&(!in0||dd<-25.)){ in0=false; pd=dd; ps=s; ds=max(-dd*gr*.95,de); de*=1.13; }
    else if(!in0){ in0=true; s=mix(ps,s,pd/(pd-dd))+jt*ds0; continue; } // on the edge of the cloud exactly, then one free part of a step
    else { float t=h-g,e=smoothstep(0.,1.,t/110.+n.r*2.2+n.g*1.1+.35)*smoothstep(-4.,55.,t)*(1.-smoothstep(-6.,50.,g-l)),den=smoothstep(0.,1.,dd/62.)*e,a=1.-exp(-.024*den*ds);
      if(a>.0015){ if(s-sx>150.){ sx=s; u+=du*45.; float h0=tq(u,max(lod,2.)); hs=vec4(tq(u+dL*80.,max(lod,2.)),tq(u+dL*240.,max(lod,3.)),tq(u+dL*680.,max(lod,4.)),tq(u+dL*1700.,max(lod,4.8)))*sh; hb=tq(u,max(lod,5.4))*sh; sm=mix(1.,.56+.58*smoothstep(.05,.72,uL.z+(h0*sh-hs.x)/80.*length(uL.xy)),smoothstep(.08,.34,uL.z)); sk=skyE(normalize(vec3(-Ld*(hs.x-h0*sh)/80.*2.2,1.)))/3.14159; }
        float z=q.z-l-min(nz,0.)*.62; const vec4 A=vec4(80.,240.,680.,1700.),W0=vec4(.95,1.15,1.05,.75),E0=vec4(-25.,-25.,-20.,-15.),E1=vec4(45.,55.,70.,80.);
        float tau=dot(smoothstep(E0,E1,hs-z-A*tz),W0)+dd*.011,ta2=dot(smoothstep(E0,E1,hs-z-A*.27),W0)+dd*.011,sun=.72*exp(-1.55*tau)+.28*exp(-.38*tau); sun=mix(sun,.50,.55*uSoft);
        float op=mix(.58,1.,exp(-dd/80.))*mix(1.20,.56,smoothstep(-105.,95.,hb-z)); op=mix(op,.80,.45*uSoft);
        sun*=sm; float k=T*a; Cs+=k*sun; Cf+=k*exp(-2.6*tau); Cg+=k*exp(-1.3*ta2); Ck+=k*sk*op; }
      S+=T*a*s; Th+=T*a*t; W+=T*a; T*=1.-a; }
    s+=ds; if(in0) ds0*=1.10; if(T<.03) break; }
  if(W<.004){ oC=vec4(0.); oD=vec4(0.,1.,0.,0.); return; } /* looked at, and nothing there */ s=S/W; float th=Th/W,iw=1./W; Cs*=iw; Cf*=iw; Cg*=iw; Ck*=iw; W=min(W*1.032,1.);
  vec3 q=vec3(p,vW.z)+D*s; float dq=d+s,ins=wMid(q.xy),vt=mix(uSeaL,smoothstep(-90.,90.,q.z-3000.-texture(uSh,uvm(q.xy+Ld*200.)).r)*uSeaL,ins);
  float pf=.34*pow(max(mu,0.),4.)+2.9*pow(max(mu,0.),20.); Cg*=1.9; vec3 B=(textureLod(uRad,uvm(q.xy),3.6).rgb*.5+textureLod(uRad,uvm(q.xy),5.).rgb*.5)*ins; float hi=smoothstep(.10,.36,uL.z)*(1.-step(.001,uSoft)); float lo=uSoft>.0?0.:1.-smoothstep(.06,.22,uL.z); Ck+=B*mix(mix(.52,.26,lo),.20,hi)*(1.-.72*uSoft)*min(dot(Ck,vec3(1.))/max(dot(skyE(vec3(0.,0.,1.)),vec3(.3183)),1e-7),1.2); vec3 ks=mix(Ck,vec3(dot(Ck,vec3(.25,.65,.10))),.10)*mix(1.,.60+.40*Cg,.50+.45*uSilk)+uGl*.318*Cg*Cg*.15; ks*=mix(vec3(1.),vec3(.89,.97,1.06),uNight); // after sunset the glow of the sky models the cloud
  vec3 K=keyCol(q.z+1300.)*vt/3.14159; float Kl=dot(K,vec3(.25,.65,.10)); K=mix(K,vec3(Kl)*vec3(1.12,.97,.90),.26*lo);
  vec3 c=K*Cs*uBr*mix(1.,.80,hi)*(1.+.22*uNight)+mix(K,Kl*vec3(2.5,1.16,.36),.8*lo)*Cf*pf*1.25+ks*(1.20+.16*uSilk-.34*uSoft)*uAm;
  c*=uExp; if(uLampOn>.01){ vec2 g=(q.xy+vec2(6144.,-6144.))*vec2(1.,-1.)/12288.; if(g.x>0.&&g.y>0.&&g.x<1.&&g.y<1.) { float gg=textureLod(uGlow,g,0.).r; c+=vec3(1.,.50,.17)*gg*gg*.34*exp(-max(th,0.)/150.)*uLampOn; } }
  float A=W*hz; oC=vec4(air(c,uEye,q,dq)*A,A); oD=vec4(d*.001,0.,0.,1.); }`;
// The sea is soft, so it is worked out with half the pixels; then its own mesh lays it over the picture, and every ridge in front of it keeps its clean edge.
// Where one billow stands before another only the nearer lays down the picture, which already holds both; and the skin that runs on over bare ground lays down nothing
const CALMFS = `layout(location=0) out vec4 o; layout(location=1) out vec4 oD; uniform sampler2D uC,uD; void main(){ ivec2 p=ivec2(gl_FragCoord.xy),m=textureSize(uC,0)-1; vec2 D=texelFetch(uD,p,0).rg; float d=D.r; vec4 s=vec4(0.); float w=0.; bool em=d<=0.&&D.g>0.,no=d<=0.&&!em; if(d<=0.){ float n=1e9; int r=no?2:1; for(int j=-r;j<=r;j++) for(int i=-r;i<=r;i++){ float e=texelFetch(uD,clamp(p+ivec2(i,j),ivec2(0),m),0).r; if(e>0.&&e<n) n=e; } if(n>1e8){ o=vec4(0.); oD=vec4(0.); return; } d=n; }
  int r=no?2:1; for(int j=-r;j<=r;j++) for(int i=-r;i<=r;i++){ ivec2 q=clamp(p+ivec2(i,j),ivec2(0),m); vec2 E=texelFetch(uD,q,0).rg; float e=E.r,k=(float(r)+1.-abs(float(i)))*(float(r)+1.-abs(float(j))); if(e<=0.){ if(E.g<=0.||no) continue; } else if(abs(e-d)>.06*d+.25) k*=.15; s+=texelFetch(uC,q,0)*k; w+=k; } o=s/w; oD=vec4(d,0.,0.,1.); }`;
const LAYFS = `in vec3 vW; in float vG; layout(location=0) out vec4 o; uniform vec3 uEye; uniform sampler2D uCl,uCd; uniform vec2 uRes; uniform float uGap;
void main(){ if(vG>72.) discard; /* no cloud stands on ground so high */ vec2 u=gl_FragCoord.xy/uRes,z=vec2(textureSize(uCl,0)); ivec2 i=ivec2(floor(u*z-.5)),m=ivec2(z)-1; float n=0.,f=1e5,d=length(vW-uEye)*.001; for(int k=0;k<4;k++){ float e=texelFetch(uCd,clamp(i+ivec2(k&1,k>>1),ivec2(0),m),0).r; n=max(n,e); f=min(f,e>0.?e:1e5); } if(d>n*1.03+uGap||d<f*.987-uGap*.3) discard; o=texture(uCl,u)*(1.-smoothstep(40.,72.,vG)); }`;
// the cloud we arrive through
const COMP = `in vec2 vUV; layout(location=0) out vec4 o; uniform sampler2D uHdr,uNo; uniform float uMist,uTime,uAsp,uLoad; uniform vec3 uMistC,uSunC;
void main(){ vec4 hd=texelFetch(uHdr,ivec2(gl_FragCoord.xy),0); vec3 col=hd.rgb; vec4 f=fog(vUV,uAsp,uTime,uMist,uNo); f.z*=mix(1.,hd.a>200.?.62:.05+1.15*(1.-exp(-hd.a/13.)),smoothstep(.70,.16,uMist)); /* as it thins the near ridge stands out first, the far ones stay veiled */ vec3 k=mix(vec3(.082,.108,.165),vec3(.40,.46,.56),f.y)*(.72+.56*f.x)+vec3(.10,.06,.03)*f.w; vec3 mc=uMistC*(.50+.55*f.y)*(.62+.76*f.x)+uSunC*f.w*(.4+f.x); mc=mix(mc,k,uLoad); float T=exp(-f.z); col=mix(col,col/(1.+max(max(col.r,col.g),col.b)*.9),clamp((1.-T)*1.4,0.,1.)); o=vec4(mix(mc,col,T),1.); }`;
CLOUD.programs = function () { CLOUD.pT = GLX.program(GLX.FULLVS, TILEFS, 'cloud tile'); CLOUD.pP = GLX.program(GLX.FULLVS, PUFFS, 'vapour'); CLOUD.pR = GLX.program(GLX.FULLVS, RAYFS, 'sun height'); CLOUD.pX = GLX.program(GLX.FULLVS, EXTFS, 'extremes'); CLOUD.pS = GLX.program(CVS, CFS, 'cloud sea'); CLOUD.pD = GLX.program(CVS, 'void main(){}', 'cloud depth'); CLOUD.pQ = GLX.program(GLX.FULLVS, CALMFS, 'cloud calm'); CLOUD.pA = GLX.program(CVS, LAYFS, 'cloud lay'); CLOUD.pG = GLX.program(TVS.replace('vW=vec3(p,h);', 'h-=length(vec3(p,h)-uEye)*uLow; vW=vec3(p,h);').replace('out vec3 vW;', 'out vec3 vW; uniform float uLow;'), 'void main(){}', 'ground depth'); CLOUD.pC = GLX.program(GLX.FULLVS, FOG + COMP, 'veil'); };
CLOUD.init = async function (files) {
  const gl = GLX.gl, N = 1024, hf = { i: gl.RGBA16F, f: gl.RGBA, t: gl.HALF_FLOAT, mips: true, wrap: gl.REPEAT }, pass = (tx, w, p, u) => { const f = GLX.target([tx]); gl.bindFramebuffer(gl.FRAMEBUFFER, f.fb); gl.viewport(0, 0, w, w); gl.disable(gl.DEPTH_TEST); gl.disable(gl.BLEND); GLX.use(p); GLX.sets(u); GLX.full(); gl.bindFramebuffer(gl.FRAMEBUFFER, null); gl.deleteFramebuffer(f.fb); gl.activeTexture(gl.TEXTURE15); gl.bindTexture(gl.TEXTURE_2D, tx.t); gl.generateMipmap(gl.TEXTURE_2D); };
  const M = CLOUD.meta = JSON.parse(await files['cloud.json'].text()), im = await DATA.image(files['cloud_h.webp']), th = GLX.tex(im.width, im.height, { i: gl.RGB8, f: gl.RGB, t: gl.UNSIGNED_BYTE, wrap: gl.REPEAT, min: gl.NEAREST, mag: gl.NEAREST }, im); im.close && im.close();
  CLOUD.tileH = GLX.tex(N, N, { i: gl.R16F, f: gl.RED, t: gl.HALF_FLOAT, mips: true, wrap: gl.REPEAT }); pass(CLOUD.tileH, N, CLOUD.pT, { uT: th, uR: [M.lo - M.mean, M.hi - M.lo] }); gl.deleteTexture(th.t);
  { const n = 64, t = gl.createTexture(), D3 = gl.TEXTURE_3D, fb = gl.createFramebuffer(); gl.activeTexture(gl.TEXTURE15); gl.bindTexture(D3, t); gl.texStorage3D(D3, 7, gl.RG8, n, n, n); [gl.TEXTURE_WRAP_S, gl.TEXTURE_WRAP_T, gl.TEXTURE_WRAP_R].forEach(k => gl.texParameteri(D3, k, gl.REPEAT)); gl.texParameteri(D3, gl.TEXTURE_MAG_FILTER, gl.LINEAR); gl.texParameteri(D3, gl.TEXTURE_MIN_FILTER, gl.LINEAR_MIPMAP_LINEAR);
    gl.bindFramebuffer(gl.FRAMEBUFFER, fb); gl.viewport(0, 0, n, n); gl.disable(gl.DEPTH_TEST); gl.disable(gl.BLEND); GLX.use(CLOUD.pP); for (let z = 0; z < n; z++) { gl.framebufferTextureLayer(gl.FRAMEBUFFER, gl.COLOR_ATTACHMENT0, t, 0, z); GLX.set('uZ', (z + .5) / n); GLX.full(); } gl.bindFramebuffer(gl.FRAMEBUFFER, null); gl.deleteFramebuffer(fb); gl.activeTexture(gl.TEXTURE15); gl.bindTexture(D3, t); gl.generateMipmap(D3); CLOUD.puff = { t, target: D3 }; }
  CLOUD.vao = gl.createVertexArray(); gl.bindVertexArray(CLOUD.vao); const v = [], ix = [], n = CLOUD.G; for (let j = 0; j <= n; j++) for (let i = 0; i <= n; i++) v.push(i, j); for (let j = 0; j < n; j++) for (let i = 0; i < n; i++) { const a = j * (n + 1) + i, b = a + 1, c = a + n + 1, d = c + 1; if ((i + j) & 1) ix.push(a, b, c, b, d, c); else ix.push(a, b, d, a, d, c); }
  let b = gl.createBuffer(); gl.bindBuffer(gl.ARRAY_BUFFER, b); gl.bufferData(gl.ARRAY_BUFFER, new Float32Array(v), gl.STATIC_DRAW); gl.enableVertexAttribArray(0); gl.vertexAttribPointer(0, 2, gl.FLOAT, false, 0, 0); b = gl.createBuffer(); gl.bindBuffer(gl.ELEMENT_ARRAY_BUFFER, b); gl.bufferData(gl.ELEMENT_ARRAY_BUFFER, new Uint16Array(ix), gl.STATIC_DRAW); CLOUD.count = ix.length;
  CLOUD.inst = new Float32Array(4 * 4096); CLOUD.ib = gl.createBuffer(); gl.bindBuffer(gl.ARRAY_BUFFER, CLOUD.ib); gl.bufferData(gl.ARRAY_BUFFER, CLOUD.inst.byteLength, gl.DYNAMIC_DRAW); gl.enableVertexAttribArray(1); gl.vertexAttribPointer(1, 4, gl.FLOAT, false, 0, 0); gl.vertexAttribDivisor(1, 1); gl.bindVertexArray(null);
  { const q = TER.pyr.mid.find(v => v.n === 256), h = new Float32Array(65536); for (let i = 0; i < h.length; i++) h[i] = q.hi[i] * .6 + q.lo[i] * .4 - 3000; CLOUD.ray0 = GLX.tex(256, 256, { i: gl.R16F, f: gl.RED, t: gl.FLOAT, mag: gl.LINEAR, min: gl.LINEAR }, h); CLOUD.ray = [0, 1].map(() => { const t = GLX.tex(256, 256, { i: gl.RGBA16F, f: gl.RGBA, t: gl.HALF_FLOAT }); t.fb = GLX.target([t]); return t; }); }
  const ext = (src, n) => { const t = gl.createTexture(), T2 = gl.TEXTURE_2D, L = Math.log2(n) + 1, fb = gl.createFramebuffer(); gl.activeTexture(gl.TEXTURE15); gl.bindTexture(T2, t); gl.texStorage2D(T2, L, gl.RG16F, n, n); gl.texParameteri(T2, gl.TEXTURE_MAG_FILTER, gl.LINEAR); gl.texParameteri(T2, gl.TEXTURE_WRAP_S, gl.CLAMP_TO_EDGE); gl.texParameteri(T2, gl.TEXTURE_WRAP_T, gl.CLAMP_TO_EDGE); gl.disable(gl.DEPTH_TEST); gl.disable(gl.BLEND); GLX.use(CLOUD.pX); gl.bindFramebuffer(gl.FRAMEBUFFER, fb);
    for (let l = 0; l < L; l++) { gl.activeTexture(gl.TEXTURE15); gl.bindTexture(T2, t); if (l) { gl.texParameteri(T2, gl.TEXTURE_BASE_LEVEL, l - 1); gl.texParameteri(T2, gl.TEXTURE_MAX_LEVEL, l - 1); } gl.texParameteri(T2, gl.TEXTURE_MIN_FILTER, gl.NEAREST); gl.framebufferTexture2D(gl.FRAMEBUFFER, gl.COLOR_ATTACHMENT0, T2, t, l); gl.viewport(0, 0, n >> l, n >> l); GLX.sets({ uT: l ? { t } : src, uF: l ? 0 : 1 }); GLX.full(); }
    gl.bindFramebuffer(gl.FRAMEBUFFER, null); gl.deleteFramebuffer(fb); gl.activeTexture(gl.TEXTURE15); gl.bindTexture(T2, t); gl.texParameteri(T2, gl.TEXTURE_BASE_LEVEL, 0); gl.texParameteri(T2, gl.TEXTURE_MAX_LEVEL, L - 1); gl.texParameteri(T2, gl.TEXTURE_MIN_FILTER, gl.LINEAR_MIPMAP_LINEAR); return { t }; };
  CLOUD.mx = ext(DATA.tex.mid.h, 1024); CLOUD.my = ext(DATA.tex.far.h, 1024);
  // the light of the village seen through the cloud
  const G = 128, g = new Float32Array(G * G), put = (x, y, a) => { const u = (x + 6144) / 12288 * G - .5, v = (6144 - y) / 12288 * G - .5; for (let j = -9; j < 10; j++) for (let i = -9; i < 10; i++) { const X = Math.round(u) + i, Y = Math.round(v) + j; if (X < 0 || Y < 0 || X >= G || Y >= G) continue; g[Y * G + X] += a * 1.9 * Math.exp(-((X - u) ** 2 + (Y - v) ** 2) / 7.5); } };
  LIFE.S.lamp.forEach(p => put(p[0], p[1], .016)); LIFE.S.w.forEach(w => put(w[0], w[1], .0032 + w[3] * w[7] * .00004)); const o = new Uint8Array(G * G); for (let i = 0; i < o.length; i++) o[i] = Math.min(255, 255 * (1 - Math.exp(-g[i] * .55))); CLOUD.glow = GLX.tex(G, G, { i: gl.R8, f: gl.RED, t: gl.UNSIGNED_BYTE }, o);
};
CLOUD.UP = 62; // how far the skin stands above the mean top of the domes
CLOUD.top = t => { const X = [0, 480, 556, 600, 660, 840, 930, 1010, 1080, 1160, 1440], Y = [2075, 2120, 2130, 2040, 1900, 1860, 1880, 1945, 2030, 2075, 2075]; let i = 0; while (i < X.length - 2 && X[i + 1] < t) i++; const f = clamp((t - X[i]) / (X[i + 1] - X[i]), 0, 1), s = f * f * (3 - 2 * f); return Y[i] + (Y[i + 1] - Y[i]) * s; };
CLOUD.bank = t => { const X = [0, 400, 500, 660, 760, 930, 1010, 1046, 1440], Y = [740, 740, 500, 400, 300, 300, 560, 740, 740]; let i = 0; while (i < X.length - 2 && X[i + 1] < t) i++; return mixf(Y[i], Y[i + 1], sstep(X[i], X[i + 1], t)) * (1 - .65 * (APP.map || 0)); };
CLOUD.select = function (cam, tpx, top, bank) { // patches of the surface in view, far ones first
  let n = 0; const I = CLOUD.inst, e = cam.eye, F = cam.planes, D0 = cam.focal / tpx, G = CLOUD.G, lo = top - 260 - e[2], hi0 = top + 420 - e[2], far = [];
  const walk = (x, y, s, l) => {
    const hi = hi0 + (y + s > -1300 ? bank : 0), hx = s / 2, cx = x + hx - e[0], cy = y + hx - e[1], dh = Math.max(Math.hypot(cx, cy) - s, 0), d0 = dh * dh * 6.828e-8, zc = (lo + hi) / 2 - d0 * .9, hz = (hi - lo) / 2 + d0 * .1 + s * s * 7e-8 + dh * s * 1.4e-7; if (dh > 165000) return;
    for (let i = 0; i < 5; i++) { const p = F[i]; if (p[0] * cx + p[1] * cy + p[2] * zc + Math.abs(p[0]) * hx + Math.abs(p[1]) * hx + Math.abs(p[2]) * hz + p[3] < 0) return; }
    if (s <= 20480 && TER.bounds(x, y, s)[0] > hi + e[2]) return; // the ground stands above the cloud
    const dx = Math.max(Math.abs(cx) - hx, 0), dy = Math.max(Math.abs(cy) - hx, 0), dz = Math.max(Math.abs((lo + hi) / 2) - (hi - lo) / 2, 0), d = Math.sqrt(dx * dx + dy * dy + dz * dz), q = s / G;
    if (l < 13 && d < q * D0) { const a = cx > 0 ? 0 : 1, c = cy > 0 ? 0 : 1; walk(x + a * hx, y + c * hx, hx, l + 1); walk(x + (1 - a) * hx, y + c * hx, hx, l + 1); walk(x + a * hx, y + (1 - c) * hx, hx, l + 1); walk(x + (1 - a) * hx, y + (1 - c) * hx, hx, l + 1); return; }
    if (n < 4096) { far.push(x, y, s, 2 * q * D0); n++; }
  };
  walk(-CLOUD.ROOT / 2, -CLOUD.ROOT / 2, CLOUD.ROOT, 0); for (let i = 0; i < n; i++) for (let k = 0; k < 4; k++) I[i * 4 + k] = far[(n - 1 - i) * 4 + k]; const gl = GLX.gl; gl.bindBuffer(gl.ARRAY_BUFFER, CLOUD.ib); gl.bufferSubData(gl.ARRAY_BUFFER, 0, I.subarray(0, n * 4)); return CLOUD.n = n;
};
CLOUD.light = function (O) { // the tile in the sun of the moment
  const L = O.L, l = Math.hypot(L[0], L[1]) || 1, k = [L[0] / l, L[1] / l, L[2] / l]; if (CLOUD.k && Math.abs(k[0] - CLOUD.k[0]) + Math.abs(k[1] - CLOUD.k[1]) + Math.abs(k[2] - CLOUD.k[2]) < .0025) return; CLOUD.k = k;
  const gl = GLX.gl; GLX.use(CLOUD.pR); gl.disable(gl.DEPTH_TEST); gl.disable(gl.BLEND); let src = CLOUD.ray0; for (let i = 0; i < 8; i++) { const t = CLOUD.ray[i & 1], s = 160 * (1 << i); gl.bindFramebuffer(gl.FRAMEBUFFER, t.fb.fb); gl.viewport(0, 0, 256, 256); GLX.sets({ uT: src, uS: [k[0] * s / 40960, -k[1] * s / 40960, k[2] * s] }); GLX.full(); src = t; } CLOUD.sh = src;
};
CLOUD.pre = function (U, cam, O) { // the sea at part of the sharpness, in a picture of its own, before the mountain is drawn
  const gl = GLX.gl, top = CLOUD.top(O.t), bank = CLOUD.bank(O.t), tp = APP.tpx * (APP.ctp || 2), k = APP.ck || .5, w = Math.max(2, Math.round(APP.w * k)), h = Math.max(2, Math.round(APP.h * k)); CLOUD.X = null; if (!CLOUD.select(cam, tp, top, bank)) return;
  if (!CLOUD.hf || CLOUD.hf.w !== w || CLOUD.hf.h !== h) { const o = CLOUD.hf; if (o) { gl.deleteTexture(o.q.t); gl.deleteTexture(o.qd.t); gl.deleteFramebuffer(o.qf); gl.deleteTexture(o.c.t); gl.deleteTexture(o.d.t); gl.deleteRenderbuffer(o.z.rb); gl.deleteFramebuffer(o.fb); } const c = GLX.tex(w, h, { i: gl.RGBA16F, f: gl.RGBA, t: gl.HALF_FLOAT }), d = GLX.tex(w, h, { i: gl.RG16F, f: gl.RG, t: gl.HALF_FLOAT, min: gl.NEAREST, mag: gl.NEAREST }), z = GLX.rb(w, h, gl.DEPTH_COMPONENT24, 0), f = GLX.target([c, d], z); gl.bindFramebuffer(gl.FRAMEBUFFER, f.fb); gl.drawBuffers([gl.COLOR_ATTACHMENT0, gl.COLOR_ATTACHMENT1]); const qt = GLX.tex(w, h, { i: gl.RGBA16F, f: gl.RGBA, t: gl.HALF_FLOAT }); const qd = GLX.tex(w, h, { i: gl.R16F, f: gl.RED, t: gl.HALF_FLOAT, min: gl.NEAREST, mag: gl.NEAREST }), g = GLX.target([qt, qd]); gl.bindFramebuffer(gl.FRAMEBUFFER, g.fb); gl.drawBuffers([gl.COLOR_ATTACHMENT0, gl.COLOR_ATTACHMENT1]); CLOUD.hf = { w, h, c, d, z, fb: f.fb, q: qt, qd, qf: g.fb }; }
  const Z = CLOUD.hf; gl.bindFramebuffer(gl.FRAMEBUFFER, Z.fb); gl.viewport(0, 0, w, h); gl.enable(gl.DEPTH_TEST); gl.depthFunc(gl.LEQUAL); gl.depthMask(true); gl.clearColor(0, 0, 0, 0); gl.clear(gl.COLOR_BUFFER_BIT | gl.DEPTH_BUFFER_BIT); gl.disable(gl.BLEND);
  // the ground hides the sea behind it, but stands three pixels lower here, so that no ridge gets a dark rim
  gl.colorMask(false, false, false, false); gl.enable(gl.CULL_FACE); gl.cullFace(gl.BACK); GLX.use(CLOUD.pG); GLX.sets(U); GLX.set('uLow', 3 / k / cam.focal); gl.bindVertexArray(TER.vao); gl.drawElementsInstanced(gl.TRIANGLES, TER.count, gl.UNSIGNED_SHORT, 0, TER.n); gl.disable(gl.CULL_FACE); gl.colorMask(true, true, true, true);
  const X = CLOUD.X = { uMx: CLOUD.mx, uMy: CLOUD.my, uTh: CLOUD.tileH, uNo: TER.noise, uCo: CLOUD.ray0, uWd: APP.wind(26), uTop: top, uBank: bank, uQ: tp / cam.focal, uFoc: cam.focal, uSilk: O.t > 720 ? sstep(1030, 1068, O.t) : O.t < 440 ? 1 : 1 - sstep(470, 515, O.t) };
  gl.bindVertexArray(CLOUD.vao); const draw = CLOUD.mesh = () => gl.drawElementsInstanced(gl.TRIANGLES, CLOUD.count, gl.UNSIGNED_SHORT, 0, CLOUD.n);
  gl.depthMask(false); gl.enable(gl.BLEND); gl.blendFunc(gl.ONE, gl.ONE_MINUS_SRC_ALPHA); GLX.use(CLOUD.pS); GLX.sets(U); GLX.sets(X); GLX.sets({ uPk: 1 / k, uUp: CLOUD.UP, uN3: CLOUD.puff, uEvo: APP.time * 1.6, uSh: CLOUD.sh, uGlow: CLOUD.glow, uRad: TER.radT, uSeaL: O.keyMoon ? 1 : sstep(-1.9, -.2, O.el), uLampOn: LIFE.Q.lamp, uSoft: O.mk, uBr: APP.cbr || 1.22, uAm: Math.pow(1 / O.dark, .65) }); draw();
  gl.disable(gl.BLEND); gl.depthMask(true); gl.bindVertexArray(null); gl.invalidateFramebuffer(gl.FRAMEBUFFER, [gl.DEPTH_ATTACHMENT]);
  gl.bindFramebuffer(gl.FRAMEBUFFER, Z.qf); gl.disable(gl.DEPTH_TEST); GLX.use(CLOUD.pQ); GLX.sets({ uC: Z.c, uD: Z.d }); GLX.full();
};
CLOUD.draw = function (U) { // into the picture, after mountain and sky
  const X = CLOUD.X, gl = GLX.gl; if (!X) return; gl.enable(gl.DEPTH_TEST); gl.disable(gl.CULL_FACE); gl.bindVertexArray(CLOUD.vao);
  gl.depthMask(false); gl.enable(gl.BLEND); gl.blendFuncSeparate(gl.ONE, gl.ONE_MINUS_SRC_ALPHA, gl.ZERO, gl.ONE); GLX.use(CLOUD.pA); GLX.sets(U); GLX.sets(X); GLX.sets({ uUp: CLOUD.UP, uCl: CLOUD.hf.q, uCd: CLOUD.hf.qd, uRes: [APP.w, APP.h], uGap: .08 });
  gl.enable(gl.STENCIL_TEST); gl.stencilFunc(gl.EQUAL, 0, 255); gl.stencilOp(gl.KEEP, gl.KEEP, gl.INCR); CLOUD.mesh(); gl.disable(gl.STENCIL_TEST); // laid once on every point, however many folds of the skin stand there
  // where the cloud is thick it hides the lights and cables behind it
  gl.disable(gl.BLEND); gl.depthMask(true); gl.colorMask(false, false, false, false); GLX.use(CLOUD.pD); GLX.sets(U); GLX.sets(X); GLX.sets({ uUp: -50 }); CLOUD.mesh(); gl.colorMask(true, true, true, true); gl.bindVertexArray(null);
};
CLOUD.veil = function (O) {
  // colour of the veil, slow to change, so a cut of hour or side inside the cloud is not seen
  const grey = (c, k) => { const l = .25 * c[0] + .65 * c[1] + .10 * c[2]; return [l + (c[0] - l) * k, (l + (c[1] - l) * k) * .985, l + (c[2] - l) * k]; }, now = [grey(O.E0.map((v, q) => (v * 1.15 + O.key[15 + q] * .30 + O.cir[q] * .3) / 3.14 * O.exp + .008), .34).map((v, q) => v * [.82, .98, 1.20][q]), grey(O.cir.map(v => v * .55 * O.exp), .7)], dt = CLOUD.vt === undefined ? 9 : Math.max(0, APP.time - CLOUD.vt), e = dt > .5 ? 1 : 1 - Math.exp(-dt * 2.4); CLOUD.vt = APP.time; const V = CLOUD.vc = (CLOUD.vc || now).map((c, i) => c.map((v, q) => v + (now[i][q] - v) * e));
  const gl = GLX.gl, hf = { i: gl.RGBA16F, f: gl.RGBA, t: gl.HALF_FLOAT }; if (!CLOUD.b || CLOUD.b.w !== APP.w || CLOUD.b.h !== APP.h) { if (CLOUD.b) { gl.deleteTexture(CLOUD.b.t); gl.deleteFramebuffer(CLOUD.b.fb.fb); } CLOUD.b = GLX.tex(APP.w, APP.h, hf); CLOUD.b.fb = GLX.target([CLOUD.b]); }
  gl.disable(gl.BLEND); gl.disable(gl.DEPTH_TEST); gl.bindFramebuffer(gl.FRAMEBUFFER, CLOUD.b.fb.fb); gl.viewport(0, 0, APP.w, APP.h); GLX.use(CLOUD.pC); GLX.sets({ uHdr: APP.T.hdr, uNo: TER.noise, uMist: APP.mist, uTime: APP.time, uAsp: APP.w / APP.h, uLoad: APP.veil0 || 0, uMistC: V[0], uSunC: V[1] }); GLX.full(); return CLOUD.b;
};
CLOUD.rest = function () { if (CLOUD.b) { const gl = GLX.gl; gl.deleteTexture(CLOUD.b.t); gl.deleteFramebuffer(CLOUD.b.fb.fb); CLOUD.b = null; } };
