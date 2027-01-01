// The sea of cloud in the valleys: a relief of domes upon domes that shades itself, drawn with the mountain and as sharp as the mountain
'use strict';
const CLOUD = { G: 16, ROOT: 327680 };
// one tile of cauliflower: the upper edge of many round caps, five sizes, small ones sitting on large ones
const TILEFS = `in vec2 vUV; out vec4 o; vec3 h3(vec3 p){ p=fract(p*vec3(.1031,.1030,.0973)); p+=dot(p,p.yxz+33.33); return fract((p.xxy+p.yxx)*p.zyx); }
float sm(float a,float b,float k){ float h=max(k-abs(a-b),0.)/k; return max(a,b)+h*h*k*.25; }
float dome(vec2 p,float f,float sd){ p*=f; vec2 i=floor(p),r=p-i; float m=0.; for(int y=-1;y<2;y++) for(int x=-1;x<2;x++){ vec2 g=vec2(x,y),c=mod(i+g,f); vec3 h=h3(vec3(c+.5,sd)); vec2 v=g+h.xy-r; float R=.60+.44*h.z,d=dot(v,v)/(R*R); if(d<1.) m=sm(m,(R-.10)*pow(1.-d,.72),.16); } return m; }
void main(){ vec2 u=vUV,w=.010*vec2(sin(u.y*6.2832*3.+1.)+.6*sin(u.y*6.2832*7.),sin(u.x*6.2832*2.+2.)+.6*sin(u.x*6.2832*5.+1.)); float a=dome(u+w,5.,1.),b=dome(u+w*.8+.13,11.,2.),c=dome(u+w*.6+.31,24.,3.),d=dome(u+.57,51.,4.),e=dome(u+.77,108.,5.);
  float h=.46*a; h+=.30*b*(.35+.9*a); h+=.175*c*(.35+.85*b); h+=.085*d*(.35+.85*c); h+=.036*e*(.35+.85*d); o=vec4(h,0.,0.,1.); }`;
const SLOPEFS = `in vec2 vUV; out vec4 o; uniform sampler2D uT; void main(){ vec2 e=vec2(1./1024.,0.); float h=textureLod(uT,vUV,0.).r; vec2 g=vec2(textureLod(uT,vUV+e.xy,0.).r-textureLod(uT,vUV-e.xy,0.).r,textureLod(uT,vUV+e.yx,0.).r-textureLod(uT,vUV-e.yx,0.).r)*512.; float a=0.; for(float l=2.;l<8.;l++) a+=clamp((h-textureLod(uT,vUV,l).r)*(10.5-l*.9),-1.,1.); o=vec4(h,g,clamp(.58+a*.17,0.,1.)); }`;
// light of the moment on the tile: how much sun comes through the neighbours, for the large and for the small (turned) layer
const TLITFS = `in vec2 vUV; out vec4 o; uniform sampler2D uT; uniform vec3 uS;
float go(vec2 u,vec2 dir,float rel){ float h0=textureLod(uT,u,0.).r,tau=0.,s=.0024,te=max(uS.z,.012); for(float i=0.;i<19.;i++){ float ds=s*.33; float h=textureLod(uT,u+dir*s,max(log2(ds*1024.)-.6,0.)).r; tau+=clamp((h-h0)*rel/.0058-s*te/.0058,0.,1.)*ds; s+=ds; } return exp(-tau/.0115); }
void main(){ vec2 d=uS.xy; o=vec4(go(vUV,d,.0700),go(vUV,vec2(.8*d.x-.6*d.y,.6*d.x+.8*d.y),.0300),0.,1.); }`;
// height above which a point is in the sun, for the whole region: the highest ray past every ridge toward the sun, found by doubling
const RAYFS = `in vec2 vUV; out vec4 o; uniform sampler2D uT; uniform vec3 uS; void main(){ vec2 q=vUV+uS.xy; float a=textureLod(uT,vUV,0.).r,b=q.x<0.||q.y<0.||q.x>1.||q.y>1.?-3000.:textureLod(uT,q,0.).r-uS.z; o=vec4(max(a,b),0.,0.,1.); }`;
const CSH = GH + GLIGHT + `uniform sampler2D uTi,uNo; uniform vec2 uWd; uniform float uTop,uQ,uBank; const float S1=5200.,S2=1370.,A1=430.,A2=46.;
void cu(vec2 p,out vec2 u1,out vec2 u2,out float am,out float sw){ vec2 a=p+uWd; vec2 w=vec2(sin(a.y/4300.+1.3)+.55*sin(a.x/2700.+a.y/5200.),sin(a.x/3900.)+.55*sin(a.y/3100.-a.x/6100.+2.)); a+=w*560.; u1=a/S1; vec2 b=a+uWd*.35; u2=vec2(.8*b.x-.6*b.y,.6*b.x+.8*b.y)/S2; float n=textureLod(uNo,a/47000.+.2,1.).b; float n2=textureLod(uNo,a/13000.+.6,2.).b; am=(.42+.95*smoothstep(.30,.70,n))*(.52+.98*smoothstep(.34,.68,n2)); sw=(w.x+w.y)*14.+(n-.5)*120.; }
// north of the watershed the cloud lies higher, and pours over the Cross Pass
float bk(vec2 p){ float a=(p.x+3800.)/1500.,y=mix(-100.,-1300.,exp(-a*a)); return uBank*smoothstep(y,y+2000.,p.y); }`;
const CVS = CSH + `layout(location=0) in vec2 aG; layout(location=1) in vec4 aI; uniform mat4 uVP; out vec3 vW; out vec2 vA;
void main(){ float q=aI.z/16.; vec2 p=aI.xy+aG*q; float d=length(vec3(p,uTop)-uEye),k=smoothstep(.70,.96,d/aI.w); vec2 g=aG-fract(aG*.5)*2.*k; p=aI.xy+g*q; vec2 u1,u2; float am,sw; cu(p,u1,u2,am,sw); float qs=d*uQ,gh=H(p),sh=mix(.30,1.,smoothstep(10.,230.,uTop+bk(p)-gh))*am;
  float lv=uTop+bk(p)+sw,y=A1*(textureLod(uTi,u1,max(log2(qs/5.1)-.3,0.)).r-.42)+A2*(textureLod(uTi,u2,max(log2(qs/1.1)-.3,0.)).r-.42)*(1.-smoothstep(20.,90.,qs)),room=max(lv-gh,0.)*.55+1.,k2=sh; if(y<0.){ k2=am*exp(y*am/room); y=-room*(1.-exp(y*am/room)); } else y*=sh;
  vW=vec3(p,lv+y); vA=vec2(k2,lv+y-uTop); vec3 e=vW-uEye; e.z-=bend(e.xy); gl_Position=uVP*vec4(e,1.); }`;
const CFS = CSH + `in vec3 vW; in vec2 vA; layout(location=0) out vec4 oC; uniform sampler2D uLt,uSh,uGlow; uniform float uSeaL,uLampOn;
void main(){ vec3 V=uEye-vW; float d=length(V); V/=d; vec2 p=vW.xy,u1,u2; float am,sw; cu(p,u1,u2,am,sw); float px=d*uQ/6.5,near=1.-smoothstep(5.,16.,px); vec2 rg=(textureLod(uNo,(p+uWd)/410.,max(log2(px*512./410.),0.)).rg-.5)*near; u1+=rg*10./S1; u2+=rg*12./S2; vec4 a=texture(uTi,u1),b=texture(uTi,u2),as=texture(uTi,u1,2.4); vec2 w3=p+uWd*1.6; vec4 e3=texture(uTi,vec2(.6*w3.x-.8*w3.y,.8*w3.x+.6*w3.y)/330.); vec2 gb=vec2(.8*b.y+.6*b.z,-.6*b.y+.8*b.z),g=vA.x*(mix(a.yz,as.yz,.34)*A1/S1+gb*A2/S2+vec2(.6*e3.y+.8*e3.z,-.8*e3.y+.6*e3.z)*(9./330.)*near),gs=vA.x*as.yz*A1/S1; float b0=bk(p); vec2 gl=vec2(bk(p+vec2(60.,0.))-b0,bk(p+vec2(0.,60.))-b0)/60.; vec3 N=normalize(vec3(-g-gl,1.)),Ns=normalize(vec3(-gs-gl,1.));
  float th=vW.z-H(p)+(b.r-.42)*26.; float al=1.-exp(-max(th,0.)*.030/max(abs(V.z),.06)); al*=1.-smoothstep(100000.,150000.,d); if(al<.004) discard;
  float te=max(uL.z/max(length(uL.xy),.05),.03); vec2 Lh=normalize(uL.xy+1e-5); float ins=wMid(p); float vt=mix(uSeaL,smoothstep(-60.,60.,vW.z-3000.-texture(uSh,uvm(p+Lh*200.)).r)*uSeaL,ins);
  float v1=texture(uLt,u1).r,v2=texture(uLt,u2).g; float vis=vt*mix(.10,1.,v1)*mix(1.,v2,.45),ao=mix(1.,as.a,.40)*mix(1.,a.a,.42)*mix(1.,b.a,.42)*mix(1.,e3.a,.22*near); vec3 key=keyCol(vW.z); float mu=dot(N,uL),di=smoothstep(-.55,1.,mu),bk2=max(dot(-V,uL),0.);
  vec3 am2=skyE(normalize(vec3(Ns.xy*1.15,Ns.z)))/3.14159; am2=mix(am2,vec3(dot(am2,vec3(.25,.65,.10))),.22); vec3 c=key*vis*di*.325+am2*(.56+.58*ao)*1.12+key*vt*(.030+.030*ao)+key*vt*pow(bk2,5.)*(.055+.20*pow(1.-max(dot(N,V),0.),3.))*(.35+.65*v1);
  c*=uExp; if(uLampOn>.01){ vec2 q=(p+vec2(6144.,-6144.))*vec2(1.,-1.)/12288.; if(q.x>0.&&q.y>0.&&q.x<1.&&q.y<1.) c+=vec3(1.,.50,.15)*textureLod(uGlow,q,0.).r*uLampOn*.17*(.5+.9*(1.-ao)); }
  oC=vec4(air(c,uEye,vW,d),al); }`;
// the cloud we arrive through
const COMP = `in vec2 vUV; layout(location=0) out vec4 o; uniform sampler2D uHdr,uNo; uniform float uMist,uTime,uAsp; uniform vec3 uMistC,uSunC;
void main(){ vec3 col=texelFetch(uHdr,ivec2(gl_FragCoord.xy),0).rgb; vec4 f=fog(vUV,uAsp,uTime,uMist,uNo); vec3 k=mix(vec3(.082,.108,.165),vec3(.40,.46,.56),f.y)*(.72+.56*f.x)+vec3(.10,.06,.03)*f.w; vec3 mc=mix(uMistC*(.7+.6*f.x)+uSunC*f.w,k,smoothstep(.15,.9,uMist)); o=vec4(mix(mc,col,exp(-f.z)),1.); }`;
CLOUD.programs = function () { CLOUD.pT = GLX.program(GLX.FULLVS, TILEFS, 'cloud tile'); CLOUD.pG = GLX.program(GLX.FULLVS, SLOPEFS, 'cloud slopes'); CLOUD.pL = GLX.program(GLX.FULLVS, TLITFS, 'cloud light'); CLOUD.pR = GLX.program(GLX.FULLVS, RAYFS, 'sun height'); CLOUD.pS = GLX.program(CVS, CFS, 'cloud sea'); CLOUD.pC = GLX.program(GLX.FULLVS, FOG + COMP, 'veil'); };
CLOUD.init = async function () {
  const gl = GLX.gl, N = 1024, hf = { i: gl.RGBA16F, f: gl.RGBA, t: gl.HALF_FLOAT, mips: true, wrap: gl.REPEAT }, pass = (tx, w, p, u) => { const f = GLX.target([tx]); gl.bindFramebuffer(gl.FRAMEBUFFER, f.fb); gl.viewport(0, 0, w, w); gl.disable(gl.DEPTH_TEST); gl.disable(gl.BLEND); GLX.use(p); GLX.sets(u); GLX.full(); gl.bindFramebuffer(gl.FRAMEBUFFER, null); gl.deleteFramebuffer(f.fb); gl.activeTexture(gl.TEXTURE15); gl.bindTexture(gl.TEXTURE_2D, tx.t); gl.generateMipmap(gl.TEXTURE_2D); };
  const raw = GLX.tex(N, N, hf); pass(raw, N, CLOUD.pT, {}); CLOUD.tile = GLX.tex(N, N, Object.assign({ aniso: 6 }, hf)); pass(CLOUD.tile, N, CLOUD.pG, { uT: raw }); gl.deleteTexture(raw.t);
  CLOUD.lit = GLX.tex(512, 512, { i: gl.RGBA8, f: gl.RGBA, t: gl.UNSIGNED_BYTE, mips: true, wrap: gl.REPEAT, aniso: 4 }); CLOUD.litF = GLX.target([CLOUD.lit]);
  CLOUD.vao = gl.createVertexArray(); gl.bindVertexArray(CLOUD.vao); const v = [], ix = [], n = CLOUD.G; for (let j = 0; j <= n; j++) for (let i = 0; i <= n; i++) v.push(i, j); for (let j = 0; j < n; j++) for (let i = 0; i < n; i++) { const a = j * (n + 1) + i, b = a + 1, c = a + n + 1, d = c + 1; if ((i + j) & 1) ix.push(a, b, c, b, d, c); else ix.push(a, b, d, a, d, c); }
  let b = gl.createBuffer(); gl.bindBuffer(gl.ARRAY_BUFFER, b); gl.bufferData(gl.ARRAY_BUFFER, new Float32Array(v), gl.STATIC_DRAW); gl.enableVertexAttribArray(0); gl.vertexAttribPointer(0, 2, gl.FLOAT, false, 0, 0); b = gl.createBuffer(); gl.bindBuffer(gl.ELEMENT_ARRAY_BUFFER, b); gl.bufferData(gl.ELEMENT_ARRAY_BUFFER, new Uint16Array(ix), gl.STATIC_DRAW); CLOUD.count = ix.length;
  CLOUD.inst = new Float32Array(4 * 4096); CLOUD.ib = gl.createBuffer(); gl.bindBuffer(gl.ARRAY_BUFFER, CLOUD.ib); gl.bufferData(gl.ARRAY_BUFFER, CLOUD.inst.byteLength, gl.DYNAMIC_DRAW); gl.enableVertexAttribArray(1); gl.vertexAttribPointer(1, 4, gl.FLOAT, false, 0, 0); gl.vertexAttribDivisor(1, 1); gl.bindVertexArray(null);
  { const q = TER.pyr.mid.find(v => v.n === 256), h = new Float32Array(65536); for (let i = 0; i < h.length; i++) h[i] = q.hi[i] * .6 + q.lo[i] * .4 - 3000; CLOUD.ray0 = GLX.tex(256, 256, { i: gl.R16F, f: gl.RED, t: gl.FLOAT, mag: gl.LINEAR, min: gl.LINEAR }, h); CLOUD.ray = [0, 1].map(() => { const t = GLX.tex(256, 256, { i: gl.RGBA16F, f: gl.RGBA, t: gl.HALF_FLOAT }); t.fb = GLX.target([t]); return t; }); }
  // the light of the village seen through the cloud
  const G = 128, g = new Float32Array(G * G), put = (x, y, a) => { const u = (x + 6144) / 12288 * G - .5, v = (6144 - y) / 12288 * G - .5; for (let j = -5; j < 6; j++) for (let i = -5; i < 6; i++) { const X = Math.round(u) + i, Y = Math.round(v) + j; if (X < 0 || Y < 0 || X >= G || Y >= G) continue; g[Y * G + X] += a * Math.exp(-((X - u) ** 2 + (Y - v) ** 2) / 4.5); } };
  LIFE.S.lamp.forEach(p => put(p[0], p[1], .05)); LIFE.S.w.forEach(w => put(w[0], w[1], .010 + w[3] * w[7] * .00012)); const o = new Uint8Array(G * G); for (let i = 0; i < o.length; i++) o[i] = Math.min(255, 255 * (1 - Math.exp(-g[i] * 1.3))); CLOUD.glow = GLX.tex(G, G, { i: gl.R8, f: gl.RED, t: gl.UNSIGNED_BYTE }, o);
};
CLOUD.top = t => { const X = [0, 480, 560, 640, 720, 840, 930, 1010, 1080, 1160, 1440], Y = [2075, 2120, 2135, 2090, 1960, 1880, 1890, 1950, 2030, 2075, 2075]; let i = 0; while (i < X.length - 2 && X[i + 1] < t) i++; const f = clamp((t - X[i]) / (X[i + 1] - X[i]), 0, 1), s = f * f * (3 - 2 * f); return Y[i] + (Y[i + 1] - Y[i]) * s; };
CLOUD.bank = t => { const X = [0, 560, 660, 760, 930, 1010, 1060, 1440], Y = [930, 930, 520, 300, 300, 650, 930, 930]; let i = 0; while (i < X.length - 2 && X[i + 1] < t) i++; return mixf(Y[i], Y[i + 1], sstep(X[i], X[i + 1], t)) * (1 - .65 * (APP.map || 0)); };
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
  gl.bindFramebuffer(gl.FRAMEBUFFER, CLOUD.litF.fb); gl.viewport(0, 0, 512, 512); gl.disable(gl.DEPTH_TEST); gl.disable(gl.BLEND); GLX.use(CLOUD.pL); GLX.sets({ uT: CLOUD.tile, uS: k }); GLX.full(); gl.activeTexture(gl.TEXTURE15); gl.bindTexture(gl.TEXTURE_2D, CLOUD.lit.t); gl.generateMipmap(gl.TEXTURE_2D);
};
CLOUD.draw = function (U, cam, O) { // into the picture, after mountain and sky
  const gl = GLX.gl, top = CLOUD.top(O.t), bank = CLOUD.bank(O.t); if (!CLOUD.select(cam, APP.tpx * 1.15, top, bank)) return;
  gl.enable(gl.DEPTH_TEST); gl.depthMask(true); gl.enable(gl.BLEND); gl.blendFuncSeparate(gl.SRC_ALPHA, gl.ONE_MINUS_SRC_ALPHA, gl.ZERO, gl.ONE); gl.disable(gl.CULL_FACE);
  GLX.use(CLOUD.pS); GLX.sets(U); GLX.sets({ uTi: CLOUD.tile, uNo: TER.noise, uWd: APP.wind(26), uTop: top, uBank: bank, uQ: APP.tpx * 1.15 / cam.focal, uLt: CLOUD.lit, uSh: CLOUD.sh, uGlow: CLOUD.glow, uSeaL: O.keyMoon ? 1 : sstep(-1.9, -.2, O.el), uLampOn: LIFE.Q.lamp }); gl.bindVertexArray(CLOUD.vao); gl.drawElementsInstanced(gl.TRIANGLES, CLOUD.count, gl.UNSIGNED_SHORT, 0, CLOUD.n); gl.bindVertexArray(null); gl.disable(gl.BLEND);
};
CLOUD.veil = function (O) {
  const gl = GLX.gl, hf = { i: gl.RGBA16F, f: gl.RGBA, t: gl.HALF_FLOAT }; if (!CLOUD.b || CLOUD.b.w !== APP.w || CLOUD.b.h !== APP.h) { if (CLOUD.b) { gl.deleteTexture(CLOUD.b.t); gl.deleteFramebuffer(CLOUD.b.fb.fb); } CLOUD.b = GLX.tex(APP.w, APP.h, hf); CLOUD.b.fb = GLX.target([CLOUD.b]); }
  gl.disable(gl.BLEND); gl.disable(gl.DEPTH_TEST); gl.bindFramebuffer(gl.FRAMEBUFFER, CLOUD.b.fb.fb); gl.viewport(0, 0, APP.w, APP.h); GLX.use(CLOUD.pC); GLX.sets({ uHdr: APP.T.hdr, uNo: TER.noise, uMist: APP.mist, uTime: APP.time, uAsp: APP.w / APP.h, uMistC: O.E0.map(v => v / 3.14 * O.exp * 1.15 + .02), uSunC: [.35, .25, .16] }); GLX.full(); return CLOUD.b;
};
CLOUD.rest = function () { if (CLOUD.b) { const gl = GLX.gl; gl.deleteTexture(CLOUD.b.t); gl.deleteFramebuffer(CLOUD.b.fb.fb); CLOUD.b = null; } };
