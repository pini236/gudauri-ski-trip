'use strict';
const APP = { t: 1025, head: 7, zoom: 1, time: 0, q: 1, sel: -1, map: 0 };
const $ = s => document.querySelector(s), clamp = (x, a, b) => Math.max(a, Math.min(b, x)), mixf = (a, b, t) => a + (b - a) * t, sstep = (a, b, x) => { x = clamp((x - a) / (b - a), 0, 1); return x * x * (3 - 2 * x); };
const SKYFS = GLIGHT + `in vec2 vUV; uniform vec3 uEye; layout(location=0) out vec4 oC; uniform vec3 uF,uR,uU; uniform vec2 uTan; uniform sampler2D uSky,uNo; uniform float uStars,uTime,uSid,uCir; uniform vec3 uCirC,uCirA; uniform vec2 uWd;
float hs(vec3 p){ p=fract(p*vec3(.1031,.1030,.0973)); p+=dot(p,p.yxz+33.33); return fract((p.x+p.y)*p.z); }
void main(){ vec2 q=vUV*2.-1.; vec3 D=normalize(uF+q.x*uTan.x*uR+q.y*uTan.y*uU); float el=degrees(asin(D.z)),v=el<0.?-sqrt(-el/14.):sqrt(el/90.); float az=acos(clamp(dot(normalize(D.xy),uLaz),-1.,1.))/3.14159265;
  vec3 c=texture(uSky,vec2(pow(az,.625)*(47./48.)+.5/48.,(clamp(v,-1.,1.)*.5+.5)*(63./64.)+.5/64.)).rgb*uExp;
  if(uStars>0.){ // stars turn around the pole
    float ca=cos(uSid),sa=sin(uSid); const float cl=.7372,sl=.6757; vec3 e=vec3(D.x,D.y*sl-D.z*cl,D.y*cl+D.z*sl); e=vec3(ca*e.x-sa*e.y,sa*e.x+ca*e.y,e.z); 
    vec3 g=e*150.; vec3 i=floor(g+.5); float s=0.; vec3 sc=vec3(1.); float r=hs(i); if(r>.985){ vec3 o=(vec3(hs(i+3.1),hs(i+5.7),hs(i+9.2))-.5)*.5; float dd=length(g-i-o)/150.; float m=pow((r-.985)/.015,7.)*5.+.12; float px=uTan.y*2./1400.; s=m*exp(-dd*dd/(px*px*1.1)); sc=mix(vec3(1.,.82,.66),vec3(.72,.84,1.),hs(i+1.7)); }
    float band=exp(-pow(dot(e,normalize(vec3(.46,.77,.44)))/.16,2.)); c+=(s*sc*.9+band*vec3(.016,.017,.022)*(.4+1.2*texture(uNo,e.xy*1.3).b))*uStars*smoothstep(-.5,9.,el); }
  if(uCir>0.&&D.z>.004){ float tt=(9800.-uEye.z)/(D.z+.022); vec2 p=uEye.xy+D.xy*tt+uWd,r=vec2(.80*p.x+.60*p.y,-.60*p.x+.80*p.y); float w1=textureLod(uNo,p/150000.,3.).b,w2=textureLod(uNo,p/64000.+.3,2.).b; vec2 q2=vec2(r.x/170000.,r.y/36000.)+vec2(w1*.30,w2*.16); vec2 gx=vec2(tt*uTan.y*2./1700.)/vec2(150000.,38000.)*vec2(1.,3.); 
    float f=textureGrad(uNo,q2,gx*vec2(1.,0.),gx*vec2(0.,1.)).b*.52+textureGrad(uNo,q2*vec2(2.3,3.7)+.2,gx*2.3*vec2(1.,0.),gx*3.7*vec2(0.,1.)).b*.30+textureGrad(uNo,q2*vec2(5.,11.)+.7,gx*5.*vec2(1.,0.),gx*11.*vec2(0.,1.)).b*.18; float cov=smoothstep(.40,.68,w1*.45+w2*.55);
    float a=smoothstep(.40,.80,f+cov*.30-.14); a=a*a*uCir*smoothstep(.004,.12,D.z); float mu=max(dot(D,uL),0.); c=c*(1.-a*.5)+a*(uCirC*(.75+.9*pow(mu,6.)+3.5*pow(mu,60.))+uCirA)*uExp; }
  oC=vec4(c,900.); }`;
const POSTFS = `in vec2 vUV; out vec4 o; uniform sampler2D uHdr,uBl; uniform vec2 uRes; uniform float uTime,uBloom,uFade,uSat; uniform vec3 uFadeC;
float hs(vec2 p){ vec3 q=fract(vec3(p.xyx)*.1031); q+=dot(q,q.yzx+33.33); return fract((q.x+q.y)*q.z); }
vec3 film(vec3 c){ const mat3 X=mat3(.90,.05,.05,.055,.89,.055,.04,.04,.92); c=X*max(c,vec3(0.)); vec3 l=log2(max(c,vec3(1e-6))/.18); vec3 y=1./(1.+exp(-(l*.84-.10))); return y; }
void main(){ vec3 c=texture(uHdr,vUV).rgb; vec3 b=texture(uBl,vUV).rgb; c=mix(c,b,uBloom); vec2 q=vUV*2.-1.; c*=1.-.16*dot(q,q)*.5; c=film(c); float g=dot(c,vec3(.3,.6,.1)); c=mix(vec3(g),c,uSat); c=c*(1.+.055*(c-.5)*(1.-c)*4.); 
  c=mix(c,uFadeC,uFade); float n=hs(gl_FragCoord.xy+fract(uTime)*61.)+hs(gl_FragCoord.yx+fract(uTime*1.7)*37.)-1.; c+=n*(.012+.010*(1.-g)); o=vec4(c,1.); }`;
const DOWNFS = `in vec2 vUV; out vec4 o; uniform sampler2D uS; uniform vec2 uPxl; uniform float uFirst; vec3 s(vec2 d){ vec3 c=texture(uS,vUV+d*uPxl).rgb; return uFirst>.5?min(c,vec3(30.)):c; }
void main(){ vec3 a=s(vec2(-1,-1))+s(vec2(1,-1))+s(vec2(-1,1))+s(vec2(1,1)),b=s(vec2(-2,-2))+s(vec2(2,-2))+s(vec2(-2,2))+s(vec2(2,2)),c=s(vec2(0,-2))+s(vec2(-2,0))+s(vec2(2,0))+s(vec2(0,2)),d=s(vec2(0)); o=vec4(a*.125+b*.03125+c*.0625+d*.125,1.); }`;
const UPFS = `in vec2 vUV; out vec4 o; uniform sampler2D uS; uniform vec2 uPxl; uniform float uW; vec3 s(vec2 d){ return texture(uS,vUV+d*uPxl).rgb; }
void main(){ vec3 c=s(vec2(0))*4.+(s(vec2(1,0))+s(vec2(-1,0))+s(vec2(0,1))+s(vec2(0,-1)))*2.+s(vec2(1,1))+s(vec2(-1,1))+s(vec2(1,-1))+s(vec2(-1,-1)); o=vec4(c/16.,uW); }`;
const CAM = { px: 60, py: -1500, dist: 12200, z: 3700, pitch: -5.2, fov: 29 };
APP.camera = function () {
  const R = Math.PI / 180, h = APP.head * R, d = CAM.dist, e = [CAM.px - Math.sin(h) * d, CAM.py - Math.cos(h) * d, CAM.z]; const g = DATA.ground(e[0], e[1]) + 350; if (e[2] < g) e[2] = g;
  const asp = APP.w / APP.h, fv = 2 * Math.atan(Math.tan(CAM.fov * R / 2) / APP.zoom) , ty = Math.tan(fv / 2) * (asp > .75 ? Math.pow(.75 / asp, .5) : 1), tx = ty * asp;
  const ha = (APP.head + (APP.lookX || 0)) * R, pi = (CAM.pitch + (APP.lookY || 0)) * R, F = [Math.sin(ha) * Math.cos(pi), Math.cos(ha) * Math.cos(pi), Math.sin(pi)], Rt = [Math.cos(ha), -Math.sin(ha), 0], U = [-Math.sin(ha) * Math.sin(pi), -Math.cos(ha) * Math.sin(pi), Math.cos(pi)];
  const n = 150, f = 190000, a = (f + n) / (n - f), b = 2 * f * n / (n - f), V = new Float32Array(16);
  for (let i = 0; i < 3; i++) { V[i * 4] = Rt[i] / tx; V[i * 4 + 1] = U[i] / ty; V[i * 4 + 2] = -F[i] * a; V[i * 4 + 3] = F[i]; } V[14] = b;
  const pl = (s, k, t) => { const v = s === 0 ? [F[0] * t + k * Rt[0], F[1] * t + k * Rt[1], F[2] * t + k * Rt[2]] : [F[0] * t + k * U[0], F[1] * t + k * U[1], F[2] * t + k * U[2]], l = Math.hypot(v[0], v[1], v[2]); return [v[0] / l, v[1] / l, v[2] / l, 0]; };
  return { eye: e, F, Rt, U, tan: [tx, ty], vp: V, focal: APP.h / 2 / ty, planes: [pl(0, 1, tx), pl(0, -1, tx), pl(1, 1, ty), pl(1, -1, ty), [F[0], F[1], F[2], -n]] };
};
APP.targets = function () {
  const gl = GLX.gl, c = GLX.cap, w = APP.w, h = APP.h, T = {}; const hf = c.half ? { i: gl.RGBA16F, f: gl.RGBA, t: gl.HALF_FLOAT } : { i: gl.RGBA8, f: gl.RGBA, t: gl.UNSIGNED_BYTE };
  const s = Math.min(APP.msaa, c.samples); T.ms = s > 1; T.hdr = GLX.tex(w, h, hf); if (T.ms) { T.col = GLX.rb(w, h, gl.RGBA16F, s); T.dep = GLX.rb(w, h, gl.DEPTH_COMPONENT24, s); T.draw = GLX.target([T.col], T.dep); if (!T.draw.ok) T.ms = false; }
  if (!T.ms) { T.dep = GLX.rb(w, h, gl.DEPTH_COMPONENT24, 0); T.draw = GLX.target([T.hdr], T.dep); } T.res = GLX.target([T.hdr]);
  T.bl = []; let a = w, b = h; for (let i = 0; i < 6; i++) { a = Math.max(2, a >> 1); b = Math.max(2, b >> 1); const t = GLX.tex(a, b, c.half ? { i: gl.RGBA16F, f: gl.RGBA, t: gl.HALF_FLOAT } : hf); t.fb = GLX.target([t]); T.bl.push(t); }
  APP.T = T;
};
APP.size = function () { const c = APP.canvas, d = Math.min(window.devicePixelRatio || 1, APP.dpr) * APP.q, w = Math.max(2, Math.round(c.clientWidth * d)), h = Math.max(2, Math.round(c.clientHeight * d)); if (w === APP.w && h === APP.h) return; APP.w = c.width = w; APP.h = c.height = h; APP.targets(); };
APP.frame = function () {
  const gl = GLX.gl; APP.size(); const T = APP.T, cam = APP.cam = APP.camera(), O = APP.O = LIGHT.at(APP.t), H = { uHc: DATA.tex.core.h, uHm: DATA.tex.mid.h, uHf: DATA.tex.far.h, uEye: cam.eye }, U = Object.assign({ uVP: cam.vp, uTime: APP.time, uNight: O.night }, H, LIGHT.uniforms(O));
  { const k = sstep(620, 700, O.t) * (1 - sstep(900, 985, O.t)), wd = APP.wind(40); U.uCs = [wd[0] * 1.6, wd[1] * 1.6, .62 * k * (APP.cs === undefined ? 1 : APP.cs)]; }
  TER.bounce(U); APP.patches = TER.select(cam, APP.tpx);
  gl.bindFramebuffer(gl.FRAMEBUFFER, T.draw.fb); gl.viewport(0, 0, APP.w, APP.h); gl.enable(gl.DEPTH_TEST); gl.depthMask(true); gl.depthFunc(gl.LEQUAL); gl.clearColor(0, 0, 0, 900); gl.clear(gl.COLOR_BUFFER_BIT | gl.DEPTH_BUFFER_BIT); gl.disable(gl.BLEND);
  gl.enable(gl.CULL_FACE); gl.cullFace(gl.BACK); TER.draw(U); gl.disable(gl.CULL_FACE);
  LIFE.solid(U, cam, O);
  gl.depthMask(false); GLX.use(APP.pSky); GLX.sets(U); GLX.sets({ uF: cam.F, uR: cam.Rt, uU: cam.U, uTan: cam.tan, uSky: LIGHT.skyT, uNo: TER.noise, uStars: O.night, uSid: APP.t / 1440 * 6.2832 * 1.0027, uCir: APP.cir === undefined ? 1 : APP.cir, uCirC: O.cir, uCirA: O.E0.map(v => v / 3.14 * .8), uWd: APP.wind(60) }); APP.skyTri(); gl.depthMask(true); LIFE.soft(U, cam, O);
  gl.disable(gl.DEPTH_TEST); if (T.ms) { gl.bindFramebuffer(gl.READ_FRAMEBUFFER, T.draw.fb); gl.bindFramebuffer(gl.DRAW_FRAMEBUFFER, T.res.fb); gl.blitFramebuffer(0, 0, APP.w, APP.h, 0, 0, APP.w, APP.h, gl.COLOR_BUFFER_BIT, gl.NEAREST); }
  const HD = APP.noCloud ? T.hdr : CLOUD.draw(U, cam, O);
  // bloom
  let src = HD; GLX.use(APP.pDown); T.bl.forEach((t, i) => { gl.bindFramebuffer(gl.FRAMEBUFFER, t.fb.fb); gl.viewport(0, 0, t.w, t.h); GLX.sets({ uS: src, uPxl: [1 / src.w, 1 / src.h], uFirst: i ? 0 : 1 }); GLX.full(); src = t; });
  GLX.use(APP.pUp); gl.enable(gl.BLEND); gl.blendFunc(gl.SRC_ALPHA, gl.ONE_MINUS_SRC_ALPHA); for (let i = T.bl.length - 1; i > 0; i--) { const t = T.bl[i - 1]; gl.bindFramebuffer(gl.FRAMEBUFFER, t.fb.fb); gl.viewport(0, 0, t.w, t.h); GLX.sets({ uS: T.bl[i], uPxl: [1 / T.bl[i].w, 1 / T.bl[i].h], uW: .62 }); GLX.full(); } gl.disable(gl.BLEND);
  gl.bindFramebuffer(gl.FRAMEBUFFER, null); gl.viewport(0, 0, APP.w, APP.h); GLX.use(APP.pPost); GLX.sets({ uHdr: HD, uBl: T.bl[0], uRes: [APP.w, APP.h], uTime: APP.time, uBloom: .055 + .05 * O.night, uFade: APP.fade || 0, uFadeC: [.9, .93, .97], uSat: 1.2 }); GLX.full();
};
APP.wind = v => { const m = (APP.tu === undefined ? APP.t : APP.tu) * 48 + APP.time * v; return [m * .9, m * .44]; };
APP.skyTri = function () { const gl = GLX.gl; gl.bindVertexArray(GLX.vao0 || (GLX.vao0 = gl.createVertexArray())); gl.drawArrays(gl.TRIANGLES, 0, 3); };
APP.start = async function () {
  APP.canvas = $('#gl'); const gl = GLX.start(APP.canvas); if (!gl) { document.body.classList.add('nogl'); return; }
  const q = new URLSearchParams(location.search); APP.shot = q.has('shot'); APP.dpr = +(q.get('dpr') || 2); APP.msaa = +(q.get('ms') || 4); APP.tpx = +(q.get('tpx') || 7);
  APP.pSky = GLX.program(GLX.FULLVS.replace('vec4(p,0.,1.)', 'vec4(p,.999999,1.)'), SKYFS, 'sky'); APP.pPost = GLX.program(GLX.FULLVS, POSTFS, 'post'); APP.pDown = GLX.program(GLX.FULLVS, DOWNFS, 'down'); APP.pUp = GLX.program(GLX.FULLVS, UPFS, 'up');
  const files = await DATA.fetchAll(FILES, 'data/', p => { APP.loaded = p; }); await DATA.build(files, () => new Promise(r => setTimeout(r, 0))); TER.init(); LIGHT.init(); await LIFE.init(files); await CLOUD.init(files);
  APP.size(); APP.ready = true; window.__ready = true; if (!APP.shot) requestAnimationFrame(APP.loop);
};
APP.loop = function (ms) { APP.time = ms / 1000; APP.frame(); requestAnimationFrame(APP.loop); };
APP.start().catch(e => { console.error(e && e.stack || e); window.__err = String(e && e.message || e); });
