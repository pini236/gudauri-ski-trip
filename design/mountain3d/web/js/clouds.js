// The sea of cloud in the valleys (ray-marched in a small buffer) and the cloud we arrive through
'use strict';
const CLOUD = { q: .5 };
const N3FS = `in vec2 vUV; out vec4 o; uniform float uZ;
vec3 h3(vec3 p){ p=vec3(dot(p,vec3(127.1,311.7,74.7)),dot(p,vec3(269.5,183.3,246.1)),dot(p,vec3(113.5,271.9,124.6))); return fract(sin(p)*43758.5453); }
float wr(vec3 p,float f){ p*=f; vec3 i=floor(p),r=p-i; float m=1.; for(int x=-1;x<2;x++) for(int y=-1;y<2;y++) for(int z=-1;z<2;z++){ vec3 g=vec3(x,y,z),c=mod(i+g,f),v=g+h3(c+17.)-r; m=min(m,dot(v,v)); } return 1.-m; }
float wo(vec3 p,float f){ p*=f; vec3 i=floor(p),r=p-i; float m=1.; for(int x=-1;x<2;x++) for(int y=-1;y<2;y++) for(int z=-1;z<2;z++){ vec3 g=vec3(x,y,z),c=mod(i+g,f),v=g+h3(c)-r; m=min(m,dot(v,v)); } return 1.-sqrt(m); }
void main(){ vec3 p=vec3(vUV,uZ); float a=wo(p,4.),b=wo(p,8.),c=wo(p,16.),d=wo(p,32.); o=vec4(a*.6+b*.28+c*.12,b*.6+c*.28+d*.12,c*.62+d*.38,wr(p,4.)*.72+wr(p,8.)*.28); }`;
const SEA = GH + GLIGHT + `
in vec2 vUV; layout(location=0) out vec4 oC; uniform sampler2D uNo,uSea,uHdr,uGlow; uniform highp sampler3D uN3; uniform vec3 uF,uR,uU; uniform vec2 uTan,uWd; uniform float uTop,uAmp,uSeed,uLampOn,uSteps,uDn,uSeaL; uniform vec2 uRes;
float topo(vec2 p,float l){ vec2 a=p+uWd; float s=textureLod(uNo,a/15000.,max(l-4.8,2.)).b-.5; vec2 w=vec2(s,textureLod(uNo,a/6100.+.4,max(l-3.6,2.5)).b-.5); float b=textureLod(uN3,vec3((a+w*2100.)/4300.,uWd.x*.00005),max(l-6.,0.)).a-.62; float c=textureLod(uN3,vec3((a+w*900.)/1380.,uWd.x*.0001+.3),max(l-4.4,0.)).a-.62; return uTop+uAmp*(s*300.+b*(230.+260.*w.y)+c*(80.+90.*s)); }
float deck(vec2 p,vec2 da,vec2 db){ vec2 a=p+uWd; float s=textureGrad(uNo,a/21000.,da/21000.,db/21000.).b-.5,b=textureGrad(uNo,a/8600.+.4,da/8600.,db/8600.).b-.5,c=textureGrad(uNo,a/3300.+.7,da/3300.,db/3300.).b-.5; return s*330.+b*190.+c*85.; }
float hg(float c,float g){ float k=1.+g*g-2.*g*c; return (1.-g*g)/(k*sqrt(k)); }
void main(){
  vec2 q=vUV*2.-1.; vec3 D=normalize(uF+q.x*uTan.x*uR+q.y*uTan.y*uU); float dep=texelFetch(uHdr,ivec2(gl_FragCoord.xy/uRes*vec2(textureSize(uHdr,0))),0).a*1000.; oC=vec4(0.,0.,0.,1.);
  const float K=6.828e-8; float A=K*dot(D.xy,D.xy),hi=uTop+uAmp*210.,B=D.z,C=uEye.z-hi,dq=B*B-4.*A*C; float t=0.; if(C>0.){ if(dq<=0.||B>=0.) return; t=(-B-sqrt(dq))/(2.*A); }
  vec4 FC=vec4(0.,0.,0.,1.); float w2=0.; { float C2=uEye.z-uTop-30.,q2=B*B-4.*A*C2; if(C2>0.&&q2>0.&&B<0.){ float tF=(-B-sqrt(q2))/(2.*A); w2=smoothstep(15000.,30000.,tF); if(w2>0.&&tF<dep){ vec2 p=uEye.xy+D.xy*tF,v=normalize(D.xy); float pq=uTan.y*2./uRes.y,g=max(abs(B+2.*A*tF),.004); vec2 da=v*pq*tF/g,db=vec2(-v.y,v.x)*pq*tF; vec2 lh=normalize(uL.xy+1e-5),o=lh*420.; float h0=deck(p,da,db),h1=deck(p+o,da,db),h2=deck(p-o,da,db),h3=deck(p+o.yx*vec2(-1.,1.),da,db); vec3 N=normalize(vec3(-(lh*(h1-h2)*.5+vec2(-lh.y,lh.x)*(h3-h0))/300.,1.)); float cv=clamp((h0-.5*(h1+h2))/38.,-1.,1.),hi2=clamp(h0/170.,-1.,1.),c0=dot(D,uL);
      float ps=.30*hg(c0,.62)+.55*hg(c0,-.12)+.15*hg(c0,.88),vs=mix(uSeaL,lit(textureLod(uSea,uvm(p),2.)),wMid(p)); vec3 k=keyCol(uTop)*vs,am=skyE(N)/3.14159*(.95+.30*cv+.14*hi2)*1.12; am=mix(am,vec3(dot(am,vec3(.25,.65,.10))),.26); vec3 c=k*(.318*(.10+.90*smoothstep(-.22,1.,dot(N,uL))*1.12)*(.80+.20*hi2+.22*cv)+.10*ps*(.85+.25*hi2))+am; vec3 w=vec3(p,uTop); float a=(1.-exp(-(dep-tF)*g/45.))*(1.-smoothstep(95000.,128000.,tF)); FC=vec4(air(c*uExp,uEye,w,tF)*a,1.-a); }
    if(w2>=1.){ oC=FC; return; } } }
  float te=min(dep,130000.); if(t>=te) return; float px=uTan.y*2./uRes.y; float j=fract(52.9829189*fract(dot(gl_FragCoord.xy,vec2(.06711056,.00583715))+uSeed*.618)); 
  float cs=dot(D,uL),ph=.30*hg(cs,.62)+.55*hg(cs,-.12)+.15*hg(cs,.88); vec2 Lh=normalize(uL.xy+1e-5); float sl=uL.z/max(length(uL.xy),.05); vec3 up=skyE(vec3(0.,0.,1.)); vec3 acc=vec3(0.); float tr=1.,tm=0.,wm=0.; bool first=true; float cl=abs(D.z)+.24,gz=clamp(.55/sqrt(max(abs(D.z),.004)),1.,8.);
  for(float i=0.;i<uSteps;i++){
    if(t>=te||tr<.015) break; vec3 d=D*t; vec2 p=uEye.xy+d.xy; float z=uEye.z+d.z+K*dot(d.xy,d.xy); float m=t*px,l=log2(max(m*gz,1.)); float T=topo(p,l),s=z-T,mn=max(16.,m*5.);
    if(s>42.){ t+=max((s-36.)/cl,mn); continue; }
    if(first){ t+=(j-.5)*mn; first=false; d=D*t; p=uEye.xy+d.xy; z=uEye.z+d.z+K*dot(d.xy,d.xy); T=topo(p,l); s=z-T; }
    float n=textureLod(uN3,vec3(p+uWd*1.3,z*1.5)/620.,max(l-3.3,0.)).g; float e=textureLod(uN3,vec3(p+uWd*1.7,z*1.3)/170.,max(l-1.5,0.)).b*(1.-smoothstep(4.,14.,m));
    float dn=clamp(-s/46.+(n-.52)*1.25+(e-.5)*.5,0.,1.); dn=dn*dn*(3.-2.*dn);
    float st=min(mn*mix(1.5,1.,dn),te-t); if(s<-60.) st*=1.6;
    if(dn>.004){
      float a=1.-exp(-dn*uDn*st); float t1=topo(p+Lh*55.,l),t2=topo(p+vec2(-Lh.y,Lh.x)*55.,l),t3=topo(p-Lh*55.,l+.5); float ff=smoothstep(26000.,80000.,t)*.85; vec3 N=normalize(vec3(-(Lh*(t1-T)+vec2(-Lh.y,Lh.x)*(t2-T))/55.*(1.-ff),1.)); float cv=clamp((T-.5*(t1+t3))/26.,-1.,1.)*(1.-ff); 
      float tau=0.; for(float k=0.;k<2.;k++){ float o=k<.5?210.:640.; tau+=clamp((topo(p+Lh*o,l+1.)-z-o*sl)/(k<.5?46.:90.),0.,1.8); }
      vec2 um=uvm(p); float ins=wMid(p); float vis=mix(uSeaL,lit(textureLod(uSea,um,max(l-5.3,.6))),ins),bl=mix(uSeaL,lit(textureLod(uSea,um,5.)),ins);
      tau*=1.-ff; float dp=mix(exp(min(s,0.)/38.),.85,ff); vec3 key=keyCol(z); float nl=dot(N,uL); vec3 c=key*vis*exp(-tau*1.15)*(.318*(.10+.90*smoothstep(-.22,1.,nl)*1.12)*(.62+.38*dp)+.10*ph*dp)+key*bl*.030;
      float du=1.-uSeaL; vec3 am=skyE(normalize(vec3(N.xy*(1.6+1.6*du),N.z)))/3.14159*(.92-.06*du+(.34+.30*du)*cv)*(.66-.14*du+(.34+.14*du)*dp)*1.22; c+=mix(am,vec3(dot(am,vec3(.25,.65,.10))),.26);
      c*=uExp; if(uLampOn>.01){ vec2 g=(p+vec2(6144.,-6144.))*vec2(1.,-1.)/12288.; if(g.x>0.&&g.y>0.&&g.x<1.&&g.y<1.) c+=vec3(1.,.54,.17)*textureLod(uGlow,g,0.).r*uLampOn*.17*(.35+.65*exp(min(s,0.)/140.)); }
      acc+=tr*a*c; tm+=tr*a*t; wm+=tr*a; tr*=1.-a; }
    t+=st; }
  if(wm>0.){ float tb=tm/wm; vec3 w=uEye+D*tb; w.z+=K*dot(D.xy,D.xy)*tb*tb; acc=air(acc/wm,uEye,w,tb)*wm; float T2=1.-wm; oC=vec4(acc,T2); }
  oC=mix(oC,FC,w2);
}`;
const COMP = `in vec2 vUV; layout(location=0) out vec4 o; uniform sampler2D uHdr,uC,uNo; uniform vec2 uLow; uniform float uMist,uTime,uAsp; uniform vec3 uMistC,uSunC; uniform vec2 uSunP;
void main(){ ivec2 P=ivec2(gl_FragCoord.xy); vec4 h=texelFetch(uHdr,P,0); vec2 S=vec2(textureSize(uHdr,0)); vec2 u=vUV*uLow-.5; ivec2 i=ivec2(floor(u)); vec2 f=u-vec2(i); vec4 c=vec4(0.); float ws=0.;
  for(int y=0;y<2;y++) for(int x=0;x<2;x++){ ivec2 k=clamp(i+ivec2(x,y),ivec2(0),ivec2(uLow)-1); float dk=texelFetch(uHdr,ivec2((vec2(k)+.5)/uLow*S),0).a; float w=(x==0?1.-f.x:f.x)*(y==0?1.-f.y:f.y)+.002; w*=1./(.012+abs(dk-h.a)/(h.a+.5)); c+=w*texelFetch(uC,k,0); ws+=w; } c/=ws;
  vec3 col=h.rgb*c.a+c.rgb;
  if(uMist>0.){ vec4 f=fog(vUV,uAsp,uTime,uMist,uNo); vec3 k=mix(vec3(.082,.108,.165),vec3(.40,.46,.56),f.y)*(.72+.56*f.x)+vec3(.10,.06,.03)*f.w; vec3 mc=mix(uMistC*(.7+.6*f.x)+uSunC*f.w,k,smoothstep(.15,.9,uMist)); col=mix(mc,col,exp(-f.z)); }
  o=vec4(col,h.a); }`;
CLOUD.programs = function () { CLOUD.pN = GLX.program(GLX.FULLVS, N3FS, 'noise3'); CLOUD.pS = GLX.program(GLX.FULLVS, SEA, 'sea'); CLOUD.pC = GLX.program(GLX.FULLVS, FOG + COMP, 'composite'); };
CLOUD.init = async function () {
  const gl = GLX.gl;
  const t = gl.createTexture(), n = 64; gl.activeTexture(gl.TEXTURE15); gl.bindTexture(gl.TEXTURE_3D, t); gl.texStorage3D(gl.TEXTURE_3D, 7, gl.RGBA8, n, n, n); [[gl.TEXTURE_MIN_FILTER, gl.LINEAR_MIPMAP_LINEAR], [gl.TEXTURE_MAG_FILTER, gl.LINEAR], [gl.TEXTURE_WRAP_S, gl.REPEAT], [gl.TEXTURE_WRAP_T, gl.REPEAT], [gl.TEXTURE_WRAP_R, gl.REPEAT]].forEach(a => gl.texParameteri(gl.TEXTURE_3D, a[0], a[1]));
  const f = gl.createFramebuffer(); gl.bindFramebuffer(gl.FRAMEBUFFER, f); gl.viewport(0, 0, n, n); GLX.use(CLOUD.pN); for (let z = 0; z < n; z++) { gl.framebufferTextureLayer(gl.FRAMEBUFFER, gl.COLOR_ATTACHMENT0, t, 0, z); GLX.sets({ uZ: (z + .5) / n }); GLX.full(); } gl.bindFramebuffer(gl.FRAMEBUFFER, null); gl.deleteFramebuffer(f); gl.activeTexture(gl.TEXTURE15); gl.bindTexture(gl.TEXTURE_3D, t); gl.generateMipmap(gl.TEXTURE_3D); CLOUD.n3 = { t, target: gl.TEXTURE_3D };
  // the light of the village seen through the cloud
  const G = 128, g = new Float32Array(G * G), put = (x, y, a) => { const u = (x + 6144) / 12288 * G - .5, v = (6144 - y) / 12288 * G - .5; for (let j = -5; j < 6; j++) for (let i = -5; i < 6; i++) { const X = Math.round(u) + i, Y = Math.round(v) + j; if (X < 0 || Y < 0 || X >= G || Y >= G) continue; g[Y * G + X] += a * Math.exp(-((X - u) ** 2 + (Y - v) ** 2) / 4.5); } };
  LIFE.S.lamp.forEach(p => put(p[0], p[1], .05)); LIFE.S.w.forEach(w => put(w[0], w[1], .010 + w[3] * w[7] * .00012)); const o = new Uint8Array(G * G); for (let i = 0; i < o.length; i++) o[i] = Math.min(255, 255 * (1 - Math.exp(-g[i] * 1.3))); CLOUD.glow = GLX.tex(G, G, { i: gl.R8, f: gl.RED, t: gl.UNSIGNED_BYTE }, o);
};
CLOUD.top = t => { const X = [0, 480, 560, 640, 720, 840, 930, 1010, 1080, 1160, 1440], Y = [2075, 2120, 2135, 2090, 1960, 1880, 1890, 1950, 2030, 2075, 2075]; let i = 0; while (i < X.length - 2 && X[i + 1] < t) i++; const f = clamp((t - X[i]) / (X[i + 1] - X[i]), 0, 1), s = f * f * (3 - 2 * f); return Y[i] + (Y[i + 1] - Y[i]) * s; };
CLOUD.draw = function (U, cam, O) {
  const gl = GLX.gl, w = Math.max(2, Math.round(APP.w * CLOUD.q)), h = Math.max(2, Math.round(APP.h * CLOUD.q)), hf = { i: gl.RGBA16F, f: gl.RGBA, t: gl.HALF_FLOAT };
  if (!CLOUD.a || CLOUD.a.w !== w || CLOUD.a.h !== h) { if (CLOUD.a) { gl.deleteTexture(CLOUD.a.t); gl.deleteFramebuffer(CLOUD.a.fb.fb); } CLOUD.a = GLX.tex(w, h, hf); CLOUD.a.fb = GLX.target([CLOUD.a]); }
  if (!CLOUD.b || CLOUD.b.w !== APP.w || CLOUD.b.h !== APP.h) { if (CLOUD.b) { gl.deleteTexture(CLOUD.b.t); gl.deleteFramebuffer(CLOUD.b.fb.fb); } CLOUD.b = GLX.tex(APP.w, APP.h, hf); CLOUD.b.fb = GLX.target([CLOUD.b]); }
  gl.disable(gl.BLEND); gl.bindFramebuffer(gl.FRAMEBUFFER, CLOUD.a.fb.fb); gl.viewport(0, 0, w, h); GLX.use(CLOUD.pS); GLX.sets(U); const wd = APP.wind(26); GLX.sets({ uHdr: APP.T.hdr, uNo: TER.noise, uSea: DATA.tex.seaS, uGlow: CLOUD.glow, uN3: CLOUD.n3, uF: cam.F, uR: cam.Rt, uU: cam.U, uTan: cam.tan, uWd: wd, uTop: CLOUD.top(O.t), uAmp: 1, uSeed: 0, uLampOn: LIFE.Q.lamp, uSeaL: O.keyMoon ? 1 : sstep(-1.5, .9, O.el), uSteps: APP.steps || 56, uDn: .085, uRes: [w, h] }); GLX.full();
  gl.bindFramebuffer(gl.FRAMEBUFFER, CLOUD.b.fb.fb); gl.viewport(0, 0, APP.w, APP.h); GLX.use(CLOUD.pC); const m = APP.mist || 0, e0 = O.E0.map(v => v / 3.14 * O.exp * 1.15 + .02), sp = [0, .3]; GLX.sets({ uHdr: APP.T.hdr, uC: CLOUD.a, uNo: TER.noise, uLow: [w, h], uMist: m, uTime: APP.time, uAsp: APP.w / APP.h, uMistC: e0, uSunC: [.35, .25, .16], uSunP: sp }); GLX.full();
  return CLOUD.b;
};
