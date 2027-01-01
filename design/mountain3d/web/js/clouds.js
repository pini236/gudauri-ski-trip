// The sea of cloud in the valleys: a relief of domes upon domes that shades itself, drawn with the mountain and as sharp as the mountain
'use strict';
const CLOUD = { G: 16, ROOT: 327680 };
// one tile of 5.2 km, baked as a real volume (bake/cloudvol.py): height where the eye stops, and the light that comes back out of the cloud
const TILEFS = `in vec2 vUV; out vec4 o; uniform sampler2D uT,uK; uniform vec3 uR; float h(vec2 u){ vec2 e=vec2(.75/1024.,0.); return (texture(uT,u+e.xy).r+texture(uT,u-e.xy).r+texture(uT,u+e.yx).r+texture(uT,u-e.yx).r)*.25*uR.y+uR.x; }
void main(){ vec2 u=vec2(vUV.x,1.-vUV.y),e=vec2(1./1024.,0.); float s=texture(uK,u).r; o=vec4(h(u),vec2(h(u+e.xy)-h(u-e.xy),h(u-e.yx)-h(u+e.yx))*uR.z,s*s*.7); }`;
// light of the moment on the tile, between two of the eight baked suns; beside it a high soft sun, which stands for the glow of the sky after sunset
const TLITFS = `in vec2 vUV; out vec4 o; uniform sampler2D uT,uK,uN; uniform float uF; void main(){ vec2 u=vec2(vUV.x,1.-vUV.y); float a=texture(uT,u).r,b=texture(uK,u).r; o=vec4(sqrt(mix(a*a,b*b,uF)),texture(uN,u).r,0.,1.); }`;
// height above which a point is in the sun, for the whole region: the highest ray past every ridge toward the sun, found by doubling
const RAYFS = `in vec2 vUV; out vec4 o; uniform sampler2D uT; uniform vec3 uS; void main(){ vec2 q=vUV+uS.xy; float a=textureLod(uT,vUV,0.).r,b=q.x<0.||q.y<0.||q.x>1.||q.y>1.?-3000.:textureLod(uT,q,0.).r-uS.z; o=vec4(max(a,b),0.,0.,1.); }`;
const CSH = GH + GLIGHT + `uniform sampler2D uTi,uNo; uniform vec2 uWd; uniform float uTop,uQ,uBank,uSilk,uMir,uUp,uFoc; const float S1=3800.;
void cu(vec2 p,out vec2 u1,out float am,out float sw){ vec2 a=p+uWd; vec2 w=vec2(sin(a.y/4300.+1.3)+.55*sin(a.x/2700.+a.y/5200.),sin(a.x/3900.)+.55*sin(a.y/3100.-a.x/6100.+2.)); float n=textureLod(uNo,a/47000.+.2,1.).b,n2=textureLod(uNo,a/13000.+.6,2.).b; a+=w*560.; u1=a/S1*vec2(uMir,1.); am=(.36+.40*smoothstep(.30,.70,n))*(.60+.75*smoothstep(.34,.68,n2))*(1.-.30*uSilk); sw=(w.x+w.y)*14.+(n-.5)*120.; }
float cover(float g,float l){ return 52.*(1.-smoothstep(-38.,6.,g-l)); }
// north of the watershed the cloud lies higher, and pours over the Cross Pass
float bk(vec2 p){ float a=(p.x+3800.)/1500.,y=mix(-100.,-1300.,exp(-a*a)); return uBank*smoothstep(y,y+2000.,p.y); }`;
// how much of a light at w comes out of the cloud
const SEAG = `uniform vec2 uWd; uniform float uTop,uBank;
float cover(float g,float l){ return 52.*(1.-smoothstep(-38.,6.,g-l)); }
float bk(vec2 p){ float a=(p.x+3800.)/1500.,y=mix(-100.,-1300.,exp(-a*a)); return uBank*smoothstep(y,y+2000.,p.y); }
float above(vec3 w){ vec2 a=w.xy+uWd; float sw=(sin(a.y/4300.+1.3)+.55*sin(a.x/2700.+a.y/5200.)+sin(a.x/3900.)+.55*sin(a.y/3100.-a.x/6100.+2.))*14.+(textureLod(uNo,a/47000.+.2,1.).b-.5)*120.,l=uTop+bk(w.xy)+sw,g=H(w.xy); return 1.-smoothstep(-6.,40.,max(l+12.,g+cover(g,l))-w.z); }`;
// the mesh is only the outer skin, a little above the cloud; what is seen is found inside it
const CVS = CSH + `layout(location=0) in vec2 aG; layout(location=1) in vec4 aI; uniform mat4 uVP; out vec3 vW;
void main(){ float q=aI.z/16.; vec2 p=aI.xy+aG*q; float d=length(vec3(p,uTop)-uEye),k=smoothstep(.70,.96,d/aI.w); vec2 g=aG-fract(aG*.5)*2.*k; p=aI.xy+g*q; vec2 u1; float am,sw; cu(p,u1,am,sw); float qs=d*uQ,px=d/uFoc,far=smoothstep(6000.,32000.,d),y=textureLod(uTi,u1,max(log2(qs/3.7)-.4+1.5*far,0.)).r*am*(1.-.45*far)+uUp*(1.-smoothstep(7.,15.,px))*(1.+qs*.012),l=uTop+bk(p)+sw;
  float z=l+y; if(d<26000.){ float gr=H(p); z=max(z,gr+cover(gr,l)+uUp*.6); } vW=vec3(p,z); vec3 e=vW-uEye; e.z-=bend(e.xy); gl_Position=uVP*vec4(e,1.); }`;
const CFS = CSH + `in vec3 vW; layout(location=0) out vec4 oC; uniform sampler2D uLt,uSh,uGlow; uniform float uSeaL,uLampOn,uSoft,uAvg,uAvd,uBr,uDen;
float ign(vec2 p){ return fract(52.9829189*fract(dot(p,vec2(.06711056,.00583715)))); }
void main(){ vec3 D=vW-uEye; float d=length(D); D/=d; vec2 p=vW.xy,u1,u2; float am,sw,am2,sw2; cu(p,u1,am,sw); cu(p+D.xy*500.,u2,am2,sw2); vec2 du=(u2-u1)/500.; float l0=uTop+bk(p)+sw,dl=(uTop+bk(p+D.xy*500.)+sw2-l0)/500.,px=d/uFoc,near=1.-smoothstep(7.,15.,px),sl=max(abs(D.z),.05),lod=max(log2(px/3.7/sqrt(sl)),0.);
  // toward the horizon the sea dissolves in the haze of the sky, evenly over more than a degree
  float hl=length(vW.xy-uEye.xy),dep=(uEye.z-vW.z)/hl+hl*6.828e-8-2.*sqrt(max(uEye.z-uTop,1.)*6.828e-8),hz=smoothstep(-.0005,.026,dep); if(hz<.004) discard;
  float W=1.,s=0.,T=0.,nz=.5,th=1000.; float g0=H(p);
  if(near>0.){ float L=min(150./sl,1600.),dg=(H(p+D.xy*L)-g0)/L,ds0=max(15.,px*2.2),gr=1./(abs(D.z)+.42*length(D.xy)),S=0.,Z=0.,Th=0.,ln=max(log2(px*512./420.),0.),nb=textureLod(uNo,(p+uWd*1.35+vW.z*vec2(.9,.6)).yx/1130.+.3,ln).b*.38; W=0.; T=1.; s=ign(gl_FragCoord.xy)*ds0;
    for(int i=0;i<18;i++){ vec3 q=vec3(p,vW.z)+D*s; float g=g0+dg*s; if(q.z<g-1.) break; vec2 nq=q.xy+uWd*1.35+q.z*vec2(.9,.6); float n=textureLod(uNo,nq/420.,ln).b*.62+nb,l=l0+dl*s,h=max(l+textureLod(uTi,u1+du*s,lod).r*am,g+cover(g,l))+(n-.5)*(46.-34.*uSilk)*near,dd=h-q.z,t=h-g,e=smoothstep(0.,110.,t+(n-.5)*120.),den=clamp(dd/46.,0.,1.)*e,ds=dd<0.?max(-dd*gr,ds0):ds0,a=1.-exp(-.052*den*ds); S+=T*a*s; Z+=T*a*n; Th+=T*a*t; W+=T*a; T*=1.-a; s+=ds; ds0*=1.11; if(T<.03) break; }
    if(W<.004) discard; s=S/W; nz=Z/W; th=Th/W; W=mix(1.,W,near); nz=mix(.5,nz,near); s*=near; }
  vec3 q=vec3(p,vW.z)+D*s; float dq=d+s,far=smoothstep(5000.,42000.,d); vec2 ue=u1+du*s,Ld=normalize(uL.xy+1e-5),gx=vec2(D.y,-D.x)*px/S1*vec2(uMir,1.)*(1.+7.*uSilk),gy=normalize(D.xy+1e-5)*px/sl/S1*vec2(uMir,1.)*(1.+5.*uSilk); vec4 t=textureGrad(uTi,ue,gx,gy); vec2 kk=textureGrad(uLt,ue,gx,gy).rg; float k=kk.x,kd=kk.y*kk.y*.7,k2=0.; vec2 kw=textureGrad(uLt,ue/3.7+.31,gx/3.7,gy/3.7).rg; k2=kw.r; k*=k*.7; k2*=k2*.7; kd=mix(kd,kw.g*kw.g*.7,.45*uSilk);
  // small billows and wisps: the slope of the noise toward the sun, finer as the eye comes nearer
  vec2 nq=q.xy+uWd*1.35+q.z*vec2(.9,.6); float fine=0.; if(near>0.){ float ln=max(log2(px*512./300.),0.),l3=max(log2(px*512./95.),0.); fine=((textureLod(uNo,nq/300.+.17,ln).b-textureLod(uNo,(nq+Ld*13.)/300.+.17,ln).b)*.62+(textureLod(uNo,nq.yx/95.,l3).b-textureLod(uNo,(nq+Ld*4.).yx/95.,l3).b)*.16)*near; }
  float av=max(uAvg,.01); k=mix(av,k,min(.52+.50*am,1.)*(1.-.12*far))*mix(1.,k2/av,.52); k=mix(k,av*1.05,.16); k*=1.+(nz-.5)*.9*near+fine*1.3; k=max(k,av*.16);
  float ins=wMid(q.xy),vt=mix(uSeaL,smoothstep(-90.,90.,q.z-3000.-texture(uSh,uvm(q.xy+Ld*200.)).r)*uSeaL,ins);
  vec3 key=keyCol(q.z),N=normalize(vec3(-t.yz*vec2(uMir,1.)*am*.9,1.)),sk=skyE(N)/3.14159*mix(1.,t.a/.43,.66-.22*uSilk)*(1.+((nz-.5)*.34*near+fine*.40)*(1.-.85*uSilk)); sk=mix(sk,vec3(dot(sk,vec3(.25,.65,.10))),.10); sk*=mix(1.,.55+.45*min(kd/uAvd,1.8),uSilk*(1.-.35*uSoft)); // after sunset the glow of the sky models the cloud
  float mu=dot(D,uL),pf=.35*pow(max(mu,0.),4.)+2.2*pow(max(mu,0.),24.),thin=1.-W; vec3 c=(key*vt*(k*uBr+av*.10+pf*(.07+.9*thin)*(.5+.5*min(k/av,2.)))/3.14159)+sk*(1.02+.16*uSilk+.10*uSoft);
  c*=uExp; if(uLampOn>.01){ vec2 g=(q.xy+vec2(6144.,-6144.))*vec2(1.,-1.)/12288.; if(g.x>0.&&g.y>0.&&g.x<1.&&g.y<1.) { float gg=textureLod(uGlow,g,0.).r; c+=vec3(1.,.62,.29)*(gg*gg*.44+gg*.018)*exp(-max(th,0.)/120.)*uLampOn*(1.3-.7*t.a/.43); } }
  oC=vec4(air(c,uEye,q,dq),W*uDen*hz); }`;
// the cloud we arrive through
const COMP = `in vec2 vUV; layout(location=0) out vec4 o; uniform sampler2D uHdr,uNo; uniform float uMist,uTime,uAsp,uLoad; uniform vec3 uMistC,uSunC;
void main(){ vec4 hd=texelFetch(uHdr,ivec2(gl_FragCoord.xy),0); vec3 col=hd.rgb; vec4 f=fog(vUV,uAsp,uTime,uMist,uNo); f.z*=mix(1.,hd.a>200.?.62:.05+1.15*(1.-exp(-hd.a/13.)),smoothstep(.70,.16,uMist)); /* as it thins the near ridge stands out first, the far ones stay veiled */ vec3 k=mix(vec3(.082,.108,.165),vec3(.40,.46,.56),f.y)*(.72+.56*f.x)+vec3(.10,.06,.03)*f.w; vec3 mc=uMistC*(.50+.55*f.y)*(.62+.76*f.x)+uSunC*f.w*(.4+f.x); mc=mix(mc,k,uLoad); float T=exp(-f.z); col=mix(col,col/(1.+max(max(col.r,col.g),col.b)*.9),clamp((1.-T)*1.4,0.,1.)); o=vec4(mix(mc,col,T),1.); }`;
CLOUD.programs = function () { CLOUD.pT = GLX.program(GLX.FULLVS, TILEFS, 'cloud tile'); CLOUD.pL = GLX.program(GLX.FULLVS, TLITFS, 'cloud light'); CLOUD.pR = GLX.program(GLX.FULLVS, RAYFS, 'sun height'); CLOUD.pS = GLX.program(CVS, CFS, 'cloud sea'); CLOUD.pD = GLX.program(CVS, 'void main(){}', 'cloud depth'); CLOUD.pC = GLX.program(GLX.FULLVS, FOG + COMP, 'veil'); };
CLOUD.init = async function (files) {
  const gl = GLX.gl, N = 1024, hf = { i: gl.RGBA16F, f: gl.RGBA, t: gl.HALF_FLOAT, mips: true, wrap: gl.REPEAT }, pass = (tx, w, p, u) => { const f = GLX.target([tx]); gl.bindFramebuffer(gl.FRAMEBUFFER, f.fb); gl.viewport(0, 0, w, w); gl.disable(gl.DEPTH_TEST); gl.disable(gl.BLEND); GLX.use(p); GLX.sets(u); GLX.full(); gl.bindFramebuffer(gl.FRAMEBUFFER, null); gl.deleteFramebuffer(f.fb); gl.activeTexture(gl.TEXTURE15); gl.bindTexture(gl.TEXTURE_2D, tx.t); gl.generateMipmap(gl.TEXTURE_2D); };
  const g8 = async k => { const im = await DATA.image(files['cloud_' + k + '.webp']), t = GLX.tex(im.width, im.height, { i: gl.R8, f: gl.RED, t: gl.UNSIGNED_BYTE, wrap: gl.REPEAT }, im); im.close && im.close(); return t; }, M = CLOUD.meta = JSON.parse(await files['cloud.json'].text()), th = await g8('h'), ts = await g8('s');
  CLOUD.tile = GLX.tex(N, N, Object.assign({ aniso: 4 }, hf)); pass(CLOUD.tile, N, CLOUD.pT, { uT: th, uK: ts, uR: [M.lo - M.mean, M.hi - M.lo, N / 2 / 5200] }); gl.deleteTexture(th.t); gl.deleteTexture(ts.t); CLOUD.K = []; for (let i = 0; i < 8; i++) CLOUD.K.push(await g8(i));
  CLOUD.lit = GLX.tex(N, N, { i: gl.RG8, f: gl.RG, t: gl.UNSIGNED_BYTE, mips: true, wrap: gl.REPEAT, aniso: 4 }); CLOUD.litF = GLX.target([CLOUD.lit]);
  CLOUD.vao = gl.createVertexArray(); gl.bindVertexArray(CLOUD.vao); const v = [], ix = [], n = CLOUD.G; for (let j = 0; j <= n; j++) for (let i = 0; i <= n; i++) v.push(i, j); for (let j = 0; j < n; j++) for (let i = 0; i < n; i++) { const a = j * (n + 1) + i, b = a + 1, c = a + n + 1, d = c + 1; if ((i + j) & 1) ix.push(a, b, c, b, d, c); else ix.push(a, b, d, a, d, c); }
  let b = gl.createBuffer(); gl.bindBuffer(gl.ARRAY_BUFFER, b); gl.bufferData(gl.ARRAY_BUFFER, new Float32Array(v), gl.STATIC_DRAW); gl.enableVertexAttribArray(0); gl.vertexAttribPointer(0, 2, gl.FLOAT, false, 0, 0); b = gl.createBuffer(); gl.bindBuffer(gl.ELEMENT_ARRAY_BUFFER, b); gl.bufferData(gl.ELEMENT_ARRAY_BUFFER, new Uint16Array(ix), gl.STATIC_DRAW); CLOUD.count = ix.length;
  CLOUD.inst = new Float32Array(4 * 4096); CLOUD.ib = gl.createBuffer(); gl.bindBuffer(gl.ARRAY_BUFFER, CLOUD.ib); gl.bufferData(gl.ARRAY_BUFFER, CLOUD.inst.byteLength, gl.DYNAMIC_DRAW); gl.enableVertexAttribArray(1); gl.vertexAttribPointer(1, 4, gl.FLOAT, false, 0, 0); gl.vertexAttribDivisor(1, 1); gl.bindVertexArray(null);
  { const q = TER.pyr.mid.find(v => v.n === 256), h = new Float32Array(65536); for (let i = 0; i < h.length; i++) h[i] = q.hi[i] * .6 + q.lo[i] * .4 - 3000; CLOUD.ray0 = GLX.tex(256, 256, { i: gl.R16F, f: gl.RED, t: gl.FLOAT, mag: gl.LINEAR, min: gl.LINEAR }, h); CLOUD.ray = [0, 1].map(() => { const t = GLX.tex(256, 256, { i: gl.RGBA16F, f: gl.RGBA, t: gl.HALF_FLOAT }); t.fb = GLX.target([t]); return t; }); }
  // the light of the village seen through the cloud
  const G = 128, g = new Float32Array(G * G), put = (x, y, a) => { const u = (x + 6144) / 12288 * G - .5, v = (6144 - y) / 12288 * G - .5; for (let j = -5; j < 6; j++) for (let i = -5; i < 6; i++) { const X = Math.round(u) + i, Y = Math.round(v) + j; if (X < 0 || Y < 0 || X >= G || Y >= G) continue; g[Y * G + X] += a * Math.exp(-((X - u) ** 2 + (Y - v) ** 2) / 4.5); } };
  LIFE.S.lamp.forEach(p => put(p[0], p[1], .05)); LIFE.S.w.forEach(w => put(w[0], w[1], .010 + w[3] * w[7] * .00012)); const o = new Uint8Array(G * G); for (let i = 0; i < o.length; i++) o[i] = Math.min(255, 255 * (1 - Math.exp(-g[i] * .55))); CLOUD.glow = GLX.tex(G, G, { i: gl.R8, f: gl.RED, t: gl.UNSIGNED_BYTE }, o);
};
CLOUD.top = t => { const X = [0, 480, 556, 600, 660, 840, 930, 1010, 1080, 1160, 1440], Y = [2075, 2120, 2130, 2040, 1900, 1860, 1880, 1945, 2030, 2075, 2075]; let i = 0; while (i < X.length - 2 && X[i + 1] < t) i++; const f = clamp((t - X[i]) / (X[i + 1] - X[i]), 0, 1), s = f * f * (3 - 2 * f); return Y[i] + (Y[i + 1] - Y[i]) * s; };
CLOUD.bank = t => { const X = [0, 560, 660, 760, 930, 1010, 1060, 1440], Y = [710, 710, 460, 300, 300, 560, 740, 740]; let i = 0; while (i < X.length - 2 && X[i + 1] < t) i++; return mixf(Y[i], Y[i + 1], sstep(X[i], X[i + 1], t)) * (1 - .65 * (APP.map || 0)); };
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
  const E = CLOUD.meta.el, e = O.keyMoon ? 17 : Math.max(E[0], Math.min(E[7] - 1e-4, O.el)); let i = 0; while (E[i + 1] <= e) i++; const f = (e - E[i]) / (E[i + 1] - E[i]); CLOUD.avg = mixf(CLOUD.meta.avg[i], CLOUD.meta.avg[i + 1], f);
  gl.bindFramebuffer(gl.FRAMEBUFFER, CLOUD.litF.fb); gl.viewport(0, 0, 1024, 1024); gl.disable(gl.DEPTH_TEST); gl.disable(gl.BLEND); GLX.use(CLOUD.pL); GLX.sets({ uT: CLOUD.K[i], uK: CLOUD.K[i + 1], uN: CLOUD.K[6], uF: f }); GLX.full(); gl.activeTexture(gl.TEXTURE15); gl.bindTexture(gl.TEXTURE_2D, CLOUD.lit.t); gl.generateMipmap(gl.TEXTURE_2D);
};
CLOUD.draw = function (U, cam, O) { // into the picture, after mountain and sky
  const gl = GLX.gl, top = CLOUD.top(O.t), bank = CLOUD.bank(O.t), tp = APP.tpx * 1.5; if (!CLOUD.select(cam, tp, top, bank)) return;
  // the light inside the cloud was computed with the sun on the left; after noon the same cloud is mirrored, and around noon the two melt into each other
  const pm = O.t < 300 ? 1 : sstep(748, 776, O.t), X = { uTi: CLOUD.tile, uNo: TER.noise, uWd: APP.wind(26), uTop: top, uBank: bank, uQ: tp / cam.focal, uFoc: cam.focal, uSilk: O.t > 720 ? sstep(1030, 1068, O.t) : O.t < 440 ? 1 : 1 - sstep(470, 515, O.t) };
  gl.enable(gl.DEPTH_TEST); gl.disable(gl.CULL_FACE); gl.bindVertexArray(CLOUD.vao); const draw = () => gl.drawElementsInstanced(gl.TRIANGLES, CLOUD.count, gl.UNSIGNED_SHORT, 0, CLOUD.n);
  gl.depthMask(false); gl.enable(gl.BLEND); gl.blendFuncSeparate(gl.SRC_ALPHA, gl.ONE_MINUS_SRC_ALPHA, gl.ZERO, gl.ONE); GLX.use(CLOUD.pS); GLX.sets(U); GLX.sets(X); GLX.sets({ uUp: 30, uLt: CLOUD.lit, uSh: CLOUD.sh, uGlow: CLOUD.glow, uSeaL: O.keyMoon ? 1 : sstep(-1.9, -.2, O.el), uLampOn: LIFE.Q.lamp, uSoft: O.keyMoon ? 1 : 0, uAvg: CLOUD.avg, uAvd: CLOUD.meta.avg[6], uBr: APP.cbr || 1.45 });
  if (pm < 1) { GLX.sets({ uMir: 1, uDen: 1 }); draw(); } if (pm > 0) { GLX.sets({ uMir: -1, uDen: pm }); draw(); }
  // where the cloud is thick it hides the lights and cables behind it
  gl.disable(gl.BLEND); gl.depthMask(true); gl.colorMask(false, false, false, false); GLX.use(CLOUD.pD); GLX.sets(U); GLX.sets(X); GLX.sets({ uUp: -12, uMir: pm > .5 ? -1 : 1 }); draw(); gl.colorMask(true, true, true, true); gl.bindVertexArray(null);
};
CLOUD.veil = function (O) {
  // colour of the veil, slow to change, so a cut of hour or side inside the cloud is not seen
  const grey = (c, k) => { const l = .25 * c[0] + .65 * c[1] + .10 * c[2]; return [l + (c[0] - l) * k, (l + (c[1] - l) * k) * .985, l + (c[2] - l) * k]; }, now = [grey(O.E0.map((v, q) => (v * 1.15 + O.key[15 + q] * .30 + O.cir[q] * .3) / 3.14 * O.exp + .008), .34).map((v, q) => v * [.82, .98, 1.20][q]), grey(O.cir.map(v => v * .55 * O.exp), .7)], dt = CLOUD.vt === undefined ? 9 : Math.max(0, APP.time - CLOUD.vt), e = dt > .5 ? 1 : 1 - Math.exp(-dt * 2.4); CLOUD.vt = APP.time; const V = CLOUD.vc = (CLOUD.vc || now).map((c, i) => c.map((v, q) => v + (now[i][q] - v) * e));
  const gl = GLX.gl, hf = { i: gl.RGBA16F, f: gl.RGBA, t: gl.HALF_FLOAT }; if (!CLOUD.b || CLOUD.b.w !== APP.w || CLOUD.b.h !== APP.h) { if (CLOUD.b) { gl.deleteTexture(CLOUD.b.t); gl.deleteFramebuffer(CLOUD.b.fb.fb); } CLOUD.b = GLX.tex(APP.w, APP.h, hf); CLOUD.b.fb = GLX.target([CLOUD.b]); }
  gl.disable(gl.BLEND); gl.disable(gl.DEPTH_TEST); gl.bindFramebuffer(gl.FRAMEBUFFER, CLOUD.b.fb.fb); gl.viewport(0, 0, APP.w, APP.h); GLX.use(CLOUD.pC); GLX.sets({ uHdr: APP.T.hdr, uNo: TER.noise, uMist: APP.mist, uTime: APP.time, uAsp: APP.w / APP.h, uLoad: APP.veil0 || 0, uMistC: V[0], uSunC: V[1] }); GLX.full(); return CLOUD.b;
};
CLOUD.rest = function () { if (CLOUD.b) { const gl = GLX.gl; gl.deleteTexture(CLOUD.b.t); gl.deleteFramebuffer(CLOUD.b.fb.fb); CLOUD.b = null; } };
