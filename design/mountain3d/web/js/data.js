// Loading with byte progress, and turning the small files into GPU textures
'use strict';
const DATA = { h: {}, tex: {} };
const LEV = { // the three relief levels: centre, half size, fine texel, coarse texel count
  core: { x: 0, y: 0, half: 6144, r: 3, n: 1024, lo: 900, rng: 9, hv: 2048 },
  mid: { x: 0, y: 4000, half: 20480, r: 10, n: 1024, lo: 800, rng: 24, hv: 2048 },
  far: { x: 0, y: 12000, half: 81920, r: 80, n: 512, lo: 0, rng: 120, hv: 2048 }
};
DATA.fetchAll = async function (list, base, onBytes) {
  const out = {}; let done = 0; const total = list.reduce((a, f) => a + f[1], 0); let next = 0;
  const one = async () => {
    while (next < list.length) {
      const [name, size] = list[next++], r = await fetch(base + name); if (!r.ok) throw new Error(name + ' ' + r.status);
      let got = 0; const parts = [];
      if (r.body && r.body.getReader) { const rd = r.body.getReader(); for (;;) { const { value, done: end } = await rd.read(); if (end) break; parts.push(value); got += value.length; done += value.length; onBytes(Math.min(done / total, 1)); } }
      else { const b = await r.arrayBuffer(); parts.push(new Uint8Array(b)); got = b.byteLength; done += got; onBytes(Math.min(done / total, 1)); }
      out[name] = new Blob(parts, { type: /webp$/.test(name) ? 'image/webp' : /jpg$/.test(name) ? 'image/jpeg' : 'application/octet-stream' }); done += size - got;
    }
  };
  await Promise.all([one(), one(), one(), one()]); return out;
};
DATA.bytes = async b => { const s = atob(JSON.parse(await b.text())), u = new Uint8Array(s.length); for (let i = 0; i < u.length; i++) u[i] = s.charCodeAt(i); return u; };
DATA.inflate = async b => new Uint8Array(await new Response(new Blob([await DATA.bytes(b)]).stream().pipeThrough(new DecompressionStream('deflate'))).arrayBuffer());
DATA.heights = function (u8, n) { // two byte planes, zig-zag, 2D prediction
  const N = n * n, v = new Uint16Array(N); for (let i = 0; i < N; i++) { const z = (u8[i] << 8) | u8[N + i]; v[i] = ((z >>> 1) ^ -(z & 1)) & 65535; }
  for (let i = 1; i < n; i++) v[i] += v[i - 1];
  for (let j = 1; j < n; j++) { let left = 0; for (let i = 0; i < n; i++) { const k = j * n + i; left = (left + v[k]) & 65535; v[k] = (left + v[k - n]) & 65535; } }
  return v;
};
DATA.image = b => createImageBitmap(b, { premultiplyAlpha: 'none', colorSpaceConversion: 'none' });
const DECODE = `
uniform usampler2D uB; uniform sampler2D uD; uniform float uLo,uRng; uniform vec3 uOrg;
// Kazbek stands higher over its shoulders than in the survey: from the slopes the eye sees it that way
float kf(vec2 i){ vec2 p=vec2(uOrg.x+(i.x+.5)*uOrg.z,uOrg.y-(i.y+.5)*uOrg.z); return .45*(1.-smoothstep(5500.,12500.,distance(p,vec2(2040.,20780.)))); }
float kh(float h,float s){ float e=max(h-3000.,0.); return h+s*(e-400.*(1.-exp(-e/400.))); }
float kg(float h,float s){ return 1.+s*(1.-exp(-max(h-3000.,0.)/400.)); }
// and the ranges behind it, to the east, stand up a little out of the haze (the real ridges, only higher)
float hb(vec2 i){ vec2 p=vec2(uOrg.x+(i.x+.5)*uOrg.z,uOrg.y-(i.y+.5)*uOrg.z); return smoothstep(24000.,28000.,p.y)*(1.-smoothstep(52000.,62000.,p.y))*smoothstep(4300.,8300.,p.x-.1*(p.y-27000.))*(1.-smoothstep(20000.,30000.,p.x))*(.50+.60*smoothstep(33000.,42000.,p.y)); }
float bs(ivec2 k){ return uLo+float(texelFetch(uB,clamp(k,ivec2(0),textureSize(uB,0)-1),0).r)*.1; }
float rs(ivec2 k){ float c=(texelFetch(uD,clamp(k,ivec2(0),textureSize(uD,0)-1),0).r*255.-127.5)/127.5; return sign(c)*c*c*uRng; }
vec4 cw(float t){ return vec4(t*(-.5+t*(1.-.5*t)),1.+t*t*(-2.5+1.5*t),t*(.5+t*(2.-1.5*t)),t*t*(-.5+.5*t)); }
vec4 cd(float t){ return vec4(-.5+t*(2.-1.5*t),t*(-5.+4.5*t),.5+t*(4.-4.5*t),t*(-1.+1.5*t)); }
vec3 up(ivec2 i){ // height and its two derivatives per fine texel
  vec2 u=(vec2(i)+.5)/4.-.5; ivec2 k=ivec2(floor(u)); vec2 f=u-vec2(k); vec4 wx=cw(f.x),wy=cw(f.y),dx=cd(f.x),dy=cd(f.y); vec3 s=vec3(0.);
  for(int a=0;a<4;a++){ vec4 q=vec4(bs(k+ivec2(-1,a-1)),bs(k+ivec2(0,a-1)),bs(k+ivec2(1,a-1)),bs(k+ivec2(2,a-1))); float h=dot(q,wx); s+=vec3(h*wy[a],dot(q,dx)*wy[a]*.25,h*dy[a]*.25); }
  return s; }`;
DATA.build = async function (files, tick) {
  const gl = GLX.gl, F = { r8: { i: gl.R8, f: gl.RED, t: gl.UNSIGNED_BYTE, mag: gl.NEAREST, min: gl.NEAREST }, rgb: { i: gl.RGB8, f: gl.RGB, t: gl.UNSIGNED_BYTE } };
  const pN = GLX.program(GLX.FULLVS, DECODE + `uniform sampler2D uR,uM; uniform float uCell,uFa; in vec2 vUV; out vec4 o;
    float hash(vec2 p){ vec3 q=fract(vec3(p.xyx)*.1031); q+=dot(q,q.yzx+33.33); return fract((q.x+q.y)*q.z); }
    void main(){ ivec2 i=ivec2(gl_FragCoord.xy); vec3 b=up(i); vec2 g=vec2(b.y+.5*(rs(i+ivec2(1,0))-rs(i-ivec2(1,0))),b.z+.5*(rs(i+ivec2(0,1))-rs(i-ivec2(0,1))))/uCell*(kg(b.x,kf(vec2(i)))+hb(vec2(i))*1.8*pow(max(b.x-1500.,0.)/1700.,.8));
      vec3 n=normalize(vec3(-g.x,g.y,1.)); vec2 d=vec2(hash(vec2(i)),hash(vec2(i)+91.7))-.5; o=uFa>.5?vec4(n.xy*.5+.5+d/255.,texture(uM,vUV).gr):vec4(n.xy*.5+.5+d/1023.,texelFetch(uR,i,0).r,1.); }`, 'normals');
  const pH = GLX.program(GLX.FULLVS, DECODE + `uniform int uK; uniform vec2 uOff; out vec4 o; void main(){ ivec2 i=ivec2(gl_FragCoord.xy)*uK+ivec2(uOff); float h=0.; for(int a=0;a<uK;a++)for(int b=0;b<uK;b++){ ivec2 k=i+ivec2(b,a); h+=up(k).x+rs(k); } h/=float(uK*uK); { vec2 k=vec2(i)+.5*float(uK)-.5; float w=max(h-1500.,0.); h=kh(h,kf(k))+hb(k)*w*pow(w/1700.,.8); } float v=floor(clamp(h*10.,0.,65535.)+.5); o=vec4(floor(v/256.)/255.,mod(v,256.)/255.,0.,1.); }`, 'heights');
  // image compression leaves flat blocks in the slow gradients of the sun times: smooth them (never across a real edge) and keep four more bits in the two channels that only broken days need
  const pS = GLX.program(GLX.FULLVS, SUNCODE + `in vec2 vUV; uniform sampler2D uA,uC,uG,uW; uniform float uPk; out vec4 o; float hs(vec2 p){ vec3 q=fract(vec3(p.xyx)*.1031); q+=dot(q,q.yzx+33.33); return fract((q.x+q.y)*q.z); }
    void main(){ ivec2 i=ivec2(gl_FragCoord.xy),m=textureSize(uA,0)-1; vec2 c=vec2(tFirst(texelFetch(uA,i,0).r),tLast(texelFetch(uC,i,0).r)),s=c,w=vec2(1.),e=vec2(tFirst(min(cFirst(c.x)+1./255.,1.))-c.x,c.y-tLast(max(cLast(c.y)-1./255.,0.))); /* in minutes; e: one step of the code here */ float a=hs(gl_FragCoord.xy)*6.2832;
      for(float k=0.;k<22.;k++){ float r=sqrt((k+.6)/22.)*8.5; ivec2 q=clamp(i+ivec2(round(r*vec2(cos(a),sin(a)))),ivec2(0),m); vec2 v=vec2(tFirst(texelFetch(uA,q,0).r),tLast(texelFetch(uC,q,0).r)),b=1.-smoothstep(3.+2.*e,4.5+4.*e,abs(v-c)); s+=b*v; w+=b; a+=2.39996; }
      vec2 v=s/w; v=vec2(cFirst(v.x),cLast(v.y)); float g=texture(uW,vUV).r; if(uPk>.5&&g<12./255.){ vec2 t=clamp(v,0.,1.)*255.+.5,f=floor(fract(t)*15.999); o=vec4(floor(t)/255.,(f.x*16.+f.y)/255.,0.); } else o=vec4(v+(vec2(hs(gl_FragCoord.yx+3.),hs(gl_FragCoord.xy+91.))-.5)/255.,texture(uG,vUV).r,g); }`, 'sun times');
  const free = t => gl.deleteTexture(t.t);
  const maps = { core: ['l'], mid: [], far: [] }, one = GLX.tex(1, 1, F.r8, new Uint8Array([0]));
  const pZ = GLX.program(GLX.FULLVS, `uniform sampler2D uA,uC,uG,uW; out vec4 o; void main(){ ivec2 i=ivec2(gl_FragCoord.xy); o=vec4(texelFetch(uA,i,0).r,texelFetch(uC,i,0).r,texelFetch(uG,i,0).r,texelFetch(uW,i,0).r); }`, 'kazbek');
  const pM = GLX.program(GLX.FULLVS, `uniform sampler2D uA,uC; out vec4 o; void main(){ ivec2 i=ivec2(gl_FragCoord.xy); o=vec4(texelFetch(uA,i,0).rgb,texelFetch(uC,i,0).r); }`, 'hollows');
  for (const L of ['far', 'mid', 'core']) {
    const c = LEV[L], fine = Math.round(2 * c.half / c.r), g = v => files[L + '_' + v], T = DATA.tex[L] = {};
    const v16 = DATA.heights(await DATA.inflate(g('b.b64.json')), c.n); DATA.h[L] = L === 'core' ? v16 : DATA.kazbek(v16, c);
    const tB = GLX.tex(c.n, c.n, { i: gl.R16UI, f: gl.RED_INTEGER, t: gl.UNSIGNED_SHORT, mag: gl.NEAREST, min: gl.NEAREST }, v16);
    let im = await DATA.image(g('d.webp')); const tD = GLX.tex(im.width, im.height, F.r8, im); im.close && im.close(); await tick();
    let tR; if (g('rock.webp')) { im = await DATA.image(g('rock.webp')); tR = GLX.tex(im.width, im.height, F.r8, im); im.close && im.close(); } else tR = GLX.tex(1, 1, F.r8, new Uint8Array([0]));
    await tick();
    const draw = (fmt, w, prog, extra) => { const t = GLX.tex(w, w, fmt), fb = GLX.target([t]); gl.bindFramebuffer(gl.FRAMEBUFFER, fb.fb); GLX.use(prog); GLX.sets(Object.assign({ uB: tB, uD: tD, uLo: c.lo, uRng: c.rng, uOrg: [c.x - c.half, c.y + c.half, c.r] }, extra)); return { t, fb, w }; };
    const tiles = async (d) => { gl.enable(gl.SCISSOR_TEST); const k = 4, s = d.w / k; for (let a = 0; a < k * k; a++) { gl.bindFramebuffer(gl.FRAMEBUFFER, d.fb.fb); gl.viewport(0, 0, d.w, d.w); gl.scissor((a % k) * s, Math.floor(a / k) * s, s, s); GLX.full(); if (a % 4 === 3) { gl.flush(); } } gl.disable(gl.SCISSOR_TEST); gl.bindFramebuffer(gl.FRAMEBUFFER, null); gl.deleteFramebuffer(d.fb.fb); await tick(); };
    gl.disable(gl.DEPTH_TEST); gl.disable(gl.BLEND); gl.disable(gl.CULL_FACE);
    let tM = one; if (L === 'far') { im = await DATA.image(g('m.jpg')); tM = GLX.tex(im.width, im.height, F.rgb, im); im.close && im.close(); }
    let d = draw(L === 'far' ? { i: gl.RGBA8, f: gl.RGBA, t: gl.UNSIGNED_BYTE, mips: true, aniso: 8 } : { i: gl.RGB10_A2, f: gl.RGBA, t: gl.UNSIGNED_INT_2_10_10_10_REV, mips: true, aniso: 8 }, fine, pN, { uR: tR, uM: tM, uFa: L === 'far' ? 1 : 0, uCell: c.r }); await tiles(d); T.n = d.t; gl.bindTexture(gl.TEXTURE_2D, T.n.t); gl.generateMipmap(gl.TEXTURE_2D); if (APP.lite && fine === 4096) T.n = GLX.half(T.n);
    d = draw({ i: gl.RGBA8, f: gl.RGBA, t: gl.UNSIGNED_BYTE, mag: gl.NEAREST, min: gl.NEAREST }, c.hv, pH, { uK: fine / c.hv, uOff: [0, 0] }); await tiles(d); T.h = d.t;
    if (L === 'mid') { // Kazbek closer: its outline at 10 m; slope, rock and light at 5 m
      d = draw({ i: gl.RGBA8, f: gl.RGBA, t: gl.UNSIGNED_BYTE, mag: gl.NEAREST, min: gl.NEAREST }, 1024, pH, { uK: 1, uOff: [1738, 228] }); await tiles(d); T.kh = d.t;
      const q = []; for (const k of ['x', 'y', 'r', 'v']) { im = await DATA.image(files['kaz_' + k + '.webp']); q.push(GLX.tex(im.width, im.height, F.r8, im)); im.close && im.close(); }
      d = draw({ i: gl.RGBA8, f: gl.RGBA, t: gl.UNSIGNED_BYTE, mips: true, aniso: 8 }, q[0].w, pZ, { uA: q[0], uC: q[1], uG: q[2], uW: q[3] }); await tiles(d); T.k = d.t; gl.bindTexture(gl.TEXTURE_2D, T.k.t); gl.generateMipmap(gl.TEXTURE_2D); q.forEach(free);
    }
    free(tB); free(tD); free(tR); if (tM !== one) free(tM);
    // minutes at which the sun arrives and leaves
    const s = []; for (const k of ['s0', 's1', 'g0', 'g1']) { im = await DATA.image(g(k + '.webp')); s.push(GLX.tex(im.width, im.height, Object.assign({}, F.r8, k[0] === 'g' ? { mag: gl.LINEAR, min: gl.LINEAR } : {}), im)); im.close && im.close(); }
    const w = s[0].w; T.s = GLX.tex(w, w, { i: gl.RGBA8, f: gl.RGBA, t: gl.UNSIGNED_BYTE, mips: true, aniso: 4 }); const fb = GLX.target([T.s]); gl.bindFramebuffer(gl.FRAMEBUFFER, fb.fb); gl.viewport(0, 0, w, w); GLX.use(pS); GLX.sets({ uA: s[0], uC: s[1], uG: s[2], uW: s[3], uPk: 0 }); GLX.full(); gl.activeTexture(gl.TEXTURE15); gl.bindTexture(gl.TEXTURE_2D, T.s.t); gl.generateMipmap(gl.TEXTURE_2D); await tick(); gl.bindFramebuffer(gl.FRAMEBUFFER, fb.fb); gl.viewport(0, 0, w, w); GLX.use(pS); GLX.sets({ uA: s[0], uC: s[1], uG: s[2], uW: s[3], uPk: 1 }); GLX.full(); gl.bindFramebuffer(gl.FRAMEBUFFER, null); gl.deleteFramebuffer(fb.fb); s.forEach(free);
    if (L !== 'far') { // light in the hollows, forest, and how wide the edge of a shadow is in the morning and in the evening: both levels in one texture of two sheets
      const q = []; for (const k of ['m.jpg', 'w.webp']) { im = await DATA.image(g(k)); q.push(GLX.tex(im.width, im.height, k[0] === 'm' ? Object.assign({}, F.rgb, { mag: gl.NEAREST, min: gl.NEAREST }) : F.r8, im)); im.close && im.close(); }
      const A = gl.TEXTURE_2D_ARRAY, n = q[0].w; let m = DATA.tex.mm; if (!m) { m = DATA.tex.mm = { t: gl.createTexture(), target: A, w: n, h: n }; gl.activeTexture(gl.TEXTURE15); gl.bindTexture(A, m.t); gl.texStorage3D(A, 11, gl.RGBA8, n, n, 4); gl.texParameteri(A, gl.TEXTURE_WRAP_S, gl.REPEAT); gl.texParameteri(A, gl.TEXTURE_WRAP_T, gl.REPEAT); gl.texParameteri(A, gl.TEXTURE_MIN_FILTER, gl.LINEAR_MIPMAP_LINEAR); gl.texParameteri(A, gl.TEXTURE_MAG_FILTER, gl.LINEAR); if (GLX.cap.aniso) gl.texParameterf(A, GLX.cap.aniso.TEXTURE_MAX_ANISOTROPY_EXT, 4); }
      const fb = gl.createFramebuffer(); gl.bindFramebuffer(gl.FRAMEBUFFER, fb); gl.framebufferTextureLayer(gl.FRAMEBUFFER, gl.COLOR_ATTACHMENT0, m.t, 0, L === 'core' ? 1 : 0); gl.viewport(0, 0, n, n); GLX.use(pM); GLX.sets({ uA: q[0], uC: q[1] }); GLX.full(); gl.bindFramebuffer(gl.FRAMEBUFFER, null); gl.deleteFramebuffer(fb); q.forEach(free); gl.activeTexture(gl.TEXTURE15); gl.bindTexture(A, m.t); gl.generateMipmap(A);
    }
    for (const k of maps[L]) { im = await DATA.image(g(k + '.jpg')); T[k] = GLX.tex(im.width, im.height, Object.assign({ mips: true, aniso: 4 }, F.rgb), im); gl.generateMipmap(gl.TEXTURE_2D); im.close && im.close(); }
    await tick();
  }
  { // bare rock from close: 64 m of wall, slope across and down, clefts, where snow lies
    const pR = GLX.program(GLX.FULLVS, `uniform sampler2D uA; out vec4 o; void main(){ ivec2 i=ivec2(gl_FragCoord.xy),n=textureSize(uA,0)/2; o=vec4(texelFetch(uA,i,0).r,texelFetch(uA,i+ivec2(n.x,0),0).r,texelFetch(uA,i+ivec2(0,n.y),0).r,texelFetch(uA,i+n,0).r); }`, 'rock'), A3 = gl.TEXTURE_2D_ARRAY;
    let t = null; for (const [k, f] of ['rock.webp', 'snow.webp'].entries()) { // and the small forms of open slopes, from the same scan, under snow: slope across and down, hollows, stones
      const im = await DATA.image(files[f]), a = GLX.tex(im.width, im.height, F.r8, im), w = im.width / 2; im.close && im.close();
      if (!t) { t = DATA.tex.rock = { t: gl.createTexture(), target: A3, w, h: w }; gl.activeTexture(gl.TEXTURE15); gl.bindTexture(A3, t.t); gl.texStorage3D(A3, 1 + Math.round(Math.log2(w)), gl.RGBA8, w, w, 2); gl.texParameteri(A3, gl.TEXTURE_WRAP_S, gl.REPEAT); gl.texParameteri(A3, gl.TEXTURE_WRAP_T, gl.REPEAT); gl.texParameteri(A3, gl.TEXTURE_MIN_FILTER, gl.LINEAR_MIPMAP_LINEAR); gl.texParameteri(A3, gl.TEXTURE_MAG_FILTER, gl.LINEAR); if (GLX.cap.aniso) gl.texParameterf(A3, GLX.cap.aniso.TEXTURE_MAX_ANISOTROPY_EXT, 8); }
      const fb = gl.createFramebuffer(); gl.bindFramebuffer(gl.FRAMEBUFFER, fb); gl.framebufferTextureLayer(gl.FRAMEBUFFER, gl.COLOR_ATTACHMENT0, t.t, 0, k); gl.viewport(0, 0, t.w, t.w); GLX.use(pR); GLX.sets({ uA: a }); GLX.full(); gl.bindFramebuffer(gl.FRAMEBUFFER, null); gl.deleteFramebuffer(fb); free(a); await tick();
    }
    gl.activeTexture(gl.TEXTURE15); gl.bindTexture(A3, t.t); gl.generateMipmap(A3);
    // and a kilometre of a real alpine wall, the same four things: the fourth sheet beside the two levels' light and the runs (TER.runs)
    const iw = await DATA.image(files['wall.webp']), b = GLX.tex(iw.width, iw.height, F.r8, iw), A = gl.TEXTURE_2D_ARRAY, m = DATA.tex.mm, f4 = gl.createFramebuffer(); iw.close && iw.close(); gl.bindFramebuffer(gl.FRAMEBUFFER, f4); gl.framebufferTextureLayer(gl.FRAMEBUFFER, gl.COLOR_ATTACHMENT0, m.t, 0, 3); gl.viewport(0, 0, m.w, m.h); GLX.use(pR); GLX.sets({ uA: b }); GLX.full(); gl.bindFramebuffer(gl.FRAMEBUFFER, null); gl.deleteFramebuffer(f4); gl.activeTexture(gl.TEXTURE15); gl.bindTexture(A, m.t); gl.generateMipmap(A); free(b); gl.deleteProgram(pR.p); await tick();
  }
  free(one); [pN, pH, pS, pZ, pM].forEach(p => gl.deleteProgram(p.p));
  DATA.sky = JSON.parse(await files['sky.json'].text()); DATA.skyTab = DATA.halfs(new Uint16Array((await DATA.bytes(files['sky.b64.json'])).buffer));
};
DATA.kazbek = function (v, c) { const o = new Uint16Array(v), n = c.n, q = 2 * c.half / n; for (let j = 0; j < n; j++) for (let i = 0; i < n; i++) { const x = c.x - c.half + (i + .5) * q, y = c.y + c.half - (j + .5) * q, d = Math.hypot(x - 2040, y - 20780), b = y > 24000 && y < 62000 && x > 4000 && x < 30000; if (d > 12500 && !b) continue; const k = j * n + i, h = c.lo + v[k] * .1, e = h - 3000; if (e > 0 && d < 12500) o[k] = Math.round(v[k] + 10 * .45 * (1 - sstep(5500, 12500, d)) * (e - 400 * (1 - Math.exp(-e / 400)))); if (b && h > 1500) o[k] += Math.round(10 * (h - 1500) * Math.pow((h - 1500) / 1700, .8) * sstep(24000, 28000, y) * (1 - sstep(52000, 62000, y)) * sstep(4300, 8300, x - .1 * (y - 27000)) * (1 - sstep(20000, 30000, x)) * (.5 + .6 * sstep(33000, 42000, y))); } return o; };
DATA.halfs = function (a) { const o = new Float32Array(a.length); for (let i = 0; i < a.length; i++) { const h = a[i], e = (h >> 10) & 31, m = h & 1023; o[i] = (h & 32768 ? -1 : 1) * (e === 0 ? m * Math.pow(2, -24) : (1 + m / 1024) * Math.pow(2, e - 15)) / 1000; } return o; };
// Ground height on the CPU from the coarse grids (good to a metre or two): camera, culling
DATA.ground = function (x, y) {
  for (const L of ['core', 'mid', 'far']) { const c = LEV[L]; if (Math.abs(x - c.x) > c.half * .98 || Math.abs(y - c.y) > c.half * .98) continue;
    const n = c.n, s = 2 * c.half / n, u = Math.max(0, Math.min(n - 1.001, (x - c.x + c.half) / s - .5)), v = Math.max(0, Math.min(n - 1.001, (c.y + c.half - y) / s - .5)), i = u | 0, j = v | 0, f = u - i, g = v - j, h = DATA.h[L], k = j * n + i;
    return c.lo + .1 * ((h[k] * (1 - f) + h[k + 1] * f) * (1 - g) + (h[k + n] * (1 - f) + h[k + n + 1] * f) * g); }
  return 0;
};
