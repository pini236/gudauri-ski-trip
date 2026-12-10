/* The real Gudauri mountain in 3D for the promo video.
   Geometry: only the project's own data (assets/m3d-data.js, built by prep4.py from site/data): the elevation model, every run and lift
   line, the peaks. Nothing is invented: a line is drawn where the data has it. The look (snow, rock, light, sky) is a render made for
   the video; fine detail on the snow and rock is shading only and does not move the surface or any line.
   window.M3D.create({w,h,hour}) -> {canvas, labels, render(cam, opts), elev(x,y)}
   cam = {tx,tz,az,el,dist,fov}: the point looked at (metres, x east, z south), azimuth (0 = from the south), elevation, distance. */
(function () {
'use strict';
const T = window.THREE, D = window.M3D_DATA;
const clamp = (x, a = 0, b = 1) => Math.min(b, Math.max(a, x)), mix = (a, b, u) => a + (b - a) * u;
const sstep = (a, b, x) => { const u = clamp((x - a) / (b - a)); return u * u * (3 - 2 * u); };
function i16(s) { const bin = atob(s), u = new Uint8Array(bin.length); for (let i = 0; i < bin.length; i++) u[i] = bin.charCodeAt(i); return new Int16Array(u.buffer); }
const H = i16(D.dem.b64), nx = D.dem.nx, ny = D.dem.ny, X0 = D.dem.x0, Y0 = D.dem.y0, SX = (D.dem.x1 - X0) / (nx - 1), SY = (D.dem.y1 - Y0) / (ny - 1);
const hAt = (c, r) => H[(r < 0 ? 0 : r > ny - 1 ? ny - 1 : r) * nx + (c < 0 ? 0 : c > nx - 1 ? nx - 1 : c)];
const cw = f => [((-f + 2) * f - 1) * f / 2, ((3 * f - 5) * f * f + 2) / 2, ((-3 * f + 4) * f + 1) * f / 2, (f - 1) * f * f / 2];
function elev(x, y) {                       // bicubic (Catmull-Rom) through the model's own heights: smooth, and exact at every data point
  const c = (x - X0) / SX, r = (y - Y0) / SY, c0 = Math.floor(c), r0 = Math.floor(r), wc = cw(c - c0), wr = cw(r - r0); let s = 0;
  for (let j = 0; j < 4; j++) { let q = 0; for (let i = 0; i < 4; i++) q += wc[i] * hAt(c0 - 1 + i, r0 - 1 + j); s += wr[j] * q; } return s;
}
function rng(a) { return () => { a |= 0; a = a + 0x6D2B79F5 | 0; let t = Math.imul(a ^ a >>> 15, 1 | a); t = t + Math.imul(t ^ t >>> 7, 61 | t) ^ t; return ((t ^ t >>> 14) >>> 0) / 4294967296; }; }

// ---- textures made once: fine normals (with shading detail), sky openness, sun shadow ----
const KM = 2, MX = (nx - 1) * KM + 1, MY = (ny - 1) * KM + 1;         // mesh grid, 20 m
const KT = 4, TX = (nx - 1) * KT + 1, TY = (ny - 1) * KT + 1;         // texture grid, 10 m
function fields(sun) {
  const hi = new Float32Array(TX * TY), cs = SX / KT;
  for (let r = 0; r < TY; r++) { const y = Y0 + r * SY / KT; for (let c = 0; c < TX; c++) hi[r * TX + c] = elev(X0 + c * cs, y); }
  // value noise for the shading detail (not geometry)
  const R = rng(11), NS = 256, nz = new Float32Array(NS * NS); for (let i = 0; i < nz.length; i++) nz[i] = R();
  const vn = (x, y) => { const xi = Math.floor(x), yi = Math.floor(y), fx = x - xi, fy = y - yi, u = fx * fx * (3 - 2 * fx), v = fy * fy * (3 - 2 * fy), a = (xi & 255) + (yi & 255) * NS, b = ((xi + 1) & 255) + (yi & 255) * NS, c2 = (xi & 255) + ((yi + 1) & 255) * NS, d = ((xi + 1) & 255) + ((yi + 1) & 255) * NS; return mix(mix(nz[a], nz[b], u), mix(nz[c2], nz[d], u), v); };
  const fbm = (x, y) => vn(x, y) * .5 + vn(x * 2.1 + 9, y * 2.1 + 3) * .27 + vn(x * 4.3 + 1, y * 4.3 + 7) * .15 + vn(x * 8.9, y * 8.9) * .08;
  // openness: how much lower the point is than its surroundings (soft, wide), for the sky light in gullies
  const blur = new Float32Array(TX * TY), tmp = new Float32Array(TX * TY), rad = 14;
  for (let r = 0; r < TY; r++) { let s = 0; for (let c = -rad; c <= rad; c++) s += hi[r * TX + clamp(c, 0, TX - 1)]; for (let c = 0; c < TX; c++) { tmp[r * TX + c] = s / (2 * rad + 1); s += hi[r * TX + Math.min(TX - 1, c + rad + 1)] - hi[r * TX + Math.max(0, c - rad)]; } }
  for (let c = 0; c < TX; c++) { let s = 0; for (let r = -rad; r <= rad; r++) s += tmp[clamp(r, 0, TY - 1) * TX + c]; for (let r = 0; r < TY; r++) { blur[r * TX + c] = s / (2 * rad + 1); s += tmp[Math.min(TY - 1, r + rad + 1) * TX + c] - tmp[Math.max(0, r - rad) * TX + c]; } }
  const N = new Uint8Array(TX * TY * 4);
  for (let r = 0; r < TY; r++) for (let c = 0; c < TX; c++) {
    const i = r * TX + c, l = hi[r * TX + Math.max(0, c - 1)], rr = hi[r * TX + Math.min(TX - 1, c + 1)], u = hi[Math.max(0, r - 1) * TX + c], d = hi[Math.min(TY - 1, r + 1) * TX + c];
    let gx = (rr - l) / (2 * cs), gy = (d - u) / (2 * cs); const sl = Math.hypot(gx, gy);
    // shading detail: stronger where the ground is steep (broken rock), faint wind texture on the open snow
    const a = .12 + .55 * sstep(.4, .9, sl), f = 1 / 22, e = .35;
    gx += a * (fbm((c + e) * f, r * f) - fbm((c - e) * f, r * f)) / (2 * e) * 9; gy += a * (fbm(c * f, (r + e) * f) - fbm(c * f, (r - e) * f)) / (2 * e) * 9;
    const k = 1 / Math.hypot(gx, 1, gy);
    N[i * 4] = (-gx * k * .5 + .5) * 255; N[i * 4 + 1] = (k * .5 + .5) * 255; N[i * 4 + 2] = (-gy * k * .5 + .5) * 255;
    N[i * 4 + 3] = clamp(1 - (blur[i] - hi[i]) / 110) * 255;
  }
  // sun shadow with a soft edge: march from every point toward the sun over the model
  const S = new Uint8Array(MX * MY), hl = Math.hypot(sun.x, sun.z), dx = sun.x / hl, dz = sun.z / hl, tn = sun.y / hl, cm = SX / KM;
  for (let r = 0; r < MY; r++) for (let c = 0; c < MX; c++) {
    const h0 = hi[r * 2 * TX + c * 2] + 2; let lit = 1;
    for (let k = 1; k < 240; k++) { const st = k * 1.5, cc = c + dx * st, rr = r + dz * st; if (cc < 0 || rr < 0 || cc > MX - 1 || rr > MY - 1) break;
      const hh = hi[Math.round(rr * 2) * TX + Math.round(cc * 2)], ray = h0 + st * cm * tn, m = (ray - hh) / (st * cm); if (m < .06) { lit = Math.min(lit, m / .06); if (lit <= 0) { lit = 0; break; } } if (ray > 3400) break; }
    S[r * MX + c] = lit * 255;
  }
  return { N, S, hi };
}

const SKIES = {
  morning: { sun: [.80, .30, .52], sunCol: [1.16, 1.02, .84], sky: [.15, .25, .56], zen: [.02, .13, .50], hor: [.36, .60, .97], fog: [.50, .69, .97], fogD: 1.5e-5, exp: 1.0 },
  gold: { sun: [-.80, .20, .56], sunCol: [1.25, .78, .42], sky: [.20, .25, .52], zen: [.10, .18, .50], hor: [.98, .70, .52], fog: [.86, .66, .60], fogD: 1.8e-5, exp: 1.0 },
  night: { sun: [-.5, .5, .7], sunCol: [.16, .21, .38], sky: [.04, .07, .18], zen: [.004, .012, .05], hor: [.05, .09, .22], fog: [.03, .06, .15], fogD: 1.8e-5, exp: 1.2 },
};
const RUNCOL = { blue: '#1E6FE8', red: '#E63328', black: '#14181F', green: '#27A64B' };

function create(o) {
  const W = o.w, Hh = o.h, sky = SKIES[o.hour || 'morning'], sun = new T.Vector3(...sky.sun).normalize();
  const renderer = new T.WebGLRenderer({ antialias: true, preserveDrawingBuffer: true, alpha: false });
  renderer.setPixelRatio(o.ratio || 2); renderer.setSize(W, Hh, false);
  const cvs = renderer.domElement; cvs.style.cssText = `display:block;width:${W}px;height:${Hh}px`;
  const scene = new T.Scene(), cam = new T.PerspectiveCamera(32, W / Hh, 30, 120000);
  const F = fields(sun);
  const tN = new T.DataTexture(F.N, TX, TY, T.RGBAFormat); tN.magFilter = tN.minFilter = T.LinearFilter; tN.needsUpdate = true;
  const tS = new T.DataTexture(F.S, MX, MY, T.LuminanceFormat); tS.magFilter = tS.minFilter = T.LinearFilter; tS.needsUpdate = true;
  const R = rng(3), nb = new Uint8Array(256 * 256 * 4); for (let i = 0; i < nb.length; i++) nb[i] = R() * 255;
  const tZ = new T.DataTexture(nb, 256, 256, T.RGBAFormat); tZ.wrapS = tZ.wrapT = T.RepeatWrapping; tZ.magFilter = T.LinearFilter; tZ.minFilter = T.LinearMipMapLinearFilter; tZ.generateMipmaps = true; tZ.needsUpdate = true;

  // terrain
  const pos = new Float32Array(MX * MY * 3), uv = new Float32Array(MX * MY * 2);
  for (let r = 0; r < MY; r++) for (let c = 0; c < MX; c++) { const i = r * MX + c; pos[i * 3] = X0 + c * SX / KM; pos[i * 3 + 1] = F.hi[r * 2 * TX + c * 2]; pos[i * 3 + 2] = Y0 + r * SY / KM; uv[i * 2] = c / (MX - 1); uv[i * 2 + 1] = r / (MY - 1); }
  const idx = new Uint32Array((MX - 1) * (MY - 1) * 6); let k = 0;
  for (let r = 0; r < MY - 1; r++) for (let c = 0; c < MX - 1; c++) { const a = r * MX + c, b = a + 1, e = a + MX, f = e + 1; idx[k++] = a; idx[k++] = e; idx[k++] = b; idx[k++] = b; idx[k++] = e; idx[k++] = f; }
  const geo = new T.BufferGeometry(); geo.setAttribute('position', new T.BufferAttribute(pos, 3)); geo.setAttribute('uv', new T.BufferAttribute(uv, 2)); geo.setIndex(new T.BufferAttribute(idx, 1));
  const U = { tN: { value: tN }, tS: { value: tS }, tZ: { value: tZ }, sun: { value: sun }, sunCol: { value: new T.Vector3(...sky.sunCol) }, skyCol: { value: new T.Vector3(...sky.sky) },
    fogCol: { value: new T.Vector3(...sky.fog) }, fogD: { value: sky.fogD }, expo: { value: sky.exp }, eye: { value: new T.Vector3() } };
  const FOG = `vec3 haze(vec3 col,vec3 w){float d=distance(w,eye);float f=1.-exp(-d*fogD*exp(-max(w.y-2000.,0.)/2600.));return mix(col,fogCol,clamp(f,0.,1.));}
    vec3 tone(vec3 c){c*=expo;c=(c*(2.51*c+.03))/(c*(2.43*c+.59)+.14);return pow(clamp(c,0.,1.),vec3(1./2.2));}`;
  const terrain = new T.Mesh(geo, new T.ShaderMaterial({ uniforms: U,
    vertexShader: `varying vec2 vUv;varying vec3 vW;void main(){vUv=uv;vW=position;gl_Position=projectionMatrix*viewMatrix*vec4(position,1.);}`,
    fragmentShader: `precision highp float;uniform sampler2D tN,tS,tZ;uniform vec3 sun,sunCol,skyCol,fogCol,eye;uniform float fogD,expo;varying vec2 vUv;varying vec3 vW;${FOG}
      void main(){vec4 n4=texture2D(tN,vUv);vec3 n=normalize(n4.xyz*2.-1.);float ao=n4.a,sh=texture2D(tS,vUv).r;
        float z1=texture2D(tZ,vW.xz/900.).r,z2=texture2D(tZ,vW.xz/170.).g,z3=texture2D(tZ,vW.xz/37.).b;
        float slope=1.-n.y;
        float rock=smoothstep(.13,.27,slope+(z1-.5)*.14+(z2-.5)*.10);                 // bare rock only where the ground is steep
        rock*=smoothstep(.0,.25,dot(n,normalize(vec3(sun.x,0.,sun.z)))*.5+.62);          // lee and shaded faces hold more snow
        vec3 snow=vec3(.93,.955,1.)*(.965+.07*z3);
        vec3 rk=mix(vec3(.16,.13,.11),vec3(.40,.31,.24),z2)*(.7+.6*z3);
        vec3 alb=mix(snow,rk,rock);
        float nd=dot(n,sun),dif=clamp(nd*.9+.1,0.,1.);
        float dd=clamp(nd,0.,1.);vec3 lit=sunCol*(dd*.92+.08*dif)*sh+skyCol*(.25+.75*ao)*(.5+.5*n.y)+sunCol*.06*(1.-n.y);
        vec3 v=normalize(eye-vW);float gl=pow(max(dot(reflect(-sun,n),v),0.),90.)*step(.86,z3)*(1.-rock)*sh;   // a few sparkles on sunlit snow
        float rim=pow(1.-max(dot(n,v),0.),3.)*.10;
        vec3 col=alb*lit+sunCol*gl*.7+skyCol*rim*(1.-rock);
        float e=min(min(vUv.x,1.-vUv.x),min(vUv.y,1.-vUv.y));col=mix(fogCol,haze(col,vW),smoothstep(0.,.05,e));
        gl_FragColor=vec4(tone(col),1.);}` }));
  scene.add(terrain);

  // sky: gradient, sun glow, thin high cloud, far ranges on the horizon
  const skyMesh = new T.Mesh(new T.SphereGeometry(100000, 48, 24), new T.ShaderMaterial({ side: T.BackSide, depthWrite: false,
    uniforms: { sun: U.sun, zen: { value: new T.Vector3(...sky.zen) }, hor: { value: new T.Vector3(...sky.hor) }, fogCol: U.fogCol, sunCol: U.sunCol, tZ: U.tZ, expo: U.expo, night: { value: o.hour === 'night' ? 1 : 0 } },
    vertexShader: `varying vec3 vD;void main(){vD=position;vec4 p=projectionMatrix*mat4(mat3(viewMatrix))*vec4(position,1.);gl_Position=p.xyww;}`,
    fragmentShader: `precision highp float;uniform vec3 sun,zen,hor,fogCol,sunCol;uniform sampler2D tZ;uniform float expo,night;varying vec3 vD;
      vec3 tone(vec3 c){c*=expo;c=(c*(2.51*c+.03))/(c*(2.43*c+.59)+.14);return pow(clamp(c,0.,1.),vec3(1./2.2));}
      void main(){vec3 d=normalize(vD);float e=d.y;vec3 col=mix(hor,zen,pow(clamp(e*3.4,0.,1.),.75));
        float s=max(dot(d,sun),0.);col+=sunCol*(pow(s,700.)*6.+pow(s,24.)*.22+pow(s,4.)*.08)*(1.-night*.6);
        vec2 cu=d.xz/max(e,.04);float c1=texture2D(tZ,cu*.035+vec2(.2,.1)).r*.6+texture2D(tZ,cu*.09).g*.4;col=mix(col,vec3(1.,.99,.98)*(1.-night*.8),smoothstep(.56,.84,c1)*.34*smoothstep(.02,.25,e));
        float st=step(.9965,texture2D(tZ,d.xz*3.1/(abs(e)+.35)).a)*night*smoothstep(.05,.3,e);col+=vec3(st)*1.4;
        float a=atan(d.x,-d.z);float r1=.010+.050*texture2D(tZ,vec2(a*.07,.3)).r+.016*texture2D(tZ,vec2(a*.22,.6)).g;float r2=.002+.034*texture2D(tZ,vec2(a*.11+.4,.8)).b+.012*texture2D(tZ,vec2(a*.33,.1)).r;
        col=mix(col,mix(fogCol,vec3(.93,.96,1.)*mix(1.,.25,night),.18),smoothstep(r1+.003,r1-.003,e)*.75);col=mix(col,mix(fogCol,vec3(.9,.94,1.)*mix(1.,.25,night),.34),smoothstep(r2+.002,r2-.002,e)*.9);
        col=mix(col,fogCol,smoothstep(.0,-.02,e));
        gl_FragColor=vec4(tone(col),1.);}` }));
  skyMesh.frustumCulled = false; skyMesh.renderOrder = -10; scene.add(skyMesh);

  // ---- lines on the ground: ribbons that lie in the slope, never thinner than a few pixels ----
  const lineU = { res: { value: Hh }, tanF: { value: 1 }, eye: U.eye, fogCol: U.fogCol, fogD: U.fogD, expo: U.expo };
  function nrm(x, y) { const e = 12, gx = (elev(x + e, y) - elev(x - e, y)) / (2 * e), gy = (elev(x, y + e) - elev(x, y - e)) / (2 * e), k = 1 / Math.hypot(gx, 1, gy); return [-gx * k, k, -gy * k]; }
  function dense(g, step) { const out = []; for (let i = 0; i < g.length - 1; i++) { const a = g[i], b = g[i + 1], n = Math.max(1, Math.ceil(Math.hypot(b[0] - a[0], b[1] - a[1]) / step)); for (let j = 0; j < n; j++) out.push([mix(a[0], b[0], j / n), mix(a[1], b[1], j / n)]); } out.push(g[g.length - 1]); return out; }
  function ribbon(pts3, nrms, mat) {     // pts3: [[x,y,z]], centre line; two vertices a point
    const n = pts3.length, P = new Float32Array(n * 6), Dd = new Float32Array(n * 6), Nn = new Float32Array(n * 6), Sd = new Float32Array(n * 2), L = new Float32Array(n * 2), ix = []; let len = 0; const cum = [0];
    for (let i = 1; i < n; i++) { len += Math.hypot(pts3[i][0] - pts3[i - 1][0], pts3[i][1] - pts3[i - 1][1], pts3[i][2] - pts3[i - 1][2]); cum.push(len); }
    for (let i = 0; i < n; i++) { const a = pts3[Math.max(0, i - 1)], b = pts3[Math.min(n - 1, i + 1)], d = [b[0] - a[0], b[1] - a[1], b[2] - a[2]], dl = Math.hypot(...d) || 1;
      for (let s = 0; s < 2; s++) { const j = i * 2 + s; P.set(pts3[i], j * 3); Dd.set([d[0] / dl, d[1] / dl, d[2] / dl], j * 3); Nn.set(nrms ? nrms[i] : [0, 1, 0], j * 3); Sd[j] = s ? 1 : -1; L[j] = cum[i] / (len || 1); }
      if (i < n - 1) ix.push(i * 2, i * 2 + 1, i * 2 + 2, i * 2 + 1, i * 2 + 3, i * 2 + 2); }
    const g = new T.BufferGeometry(); g.setAttribute('position', new T.BufferAttribute(P, 3)); g.setAttribute('aDir', new T.BufferAttribute(Dd, 3)); g.setAttribute('aNrm', new T.BufferAttribute(Nn, 3)); g.setAttribute('aSide', new T.BufferAttribute(Sd, 1)); g.setAttribute('aLen', new T.BufferAttribute(L, 1)); g.setIndex(ix);
    const m = new T.Mesh(g, mat); m.frustumCulled = false; scene.add(m); return m;
  }
  function lineMat(color, w, px, order, lift) {
    return new T.ShaderMaterial({ transparent: true, depthWrite: false, side: T.DoubleSide, polygonOffset: true, polygonOffsetFactor: -6 - order, polygonOffsetUnits: -6 - order,
      uniforms: Object.assign({ color: { value: new T.Color(color) }, uW: { value: w }, uPx: { value: px }, uLift: { value: lift || 4 }, reveal: { value: 1 }, opacity: { value: 1 }, lit: { value: 1 } }, lineU),
      vertexShader: `attribute vec3 aDir,aNrm;attribute float aSide,aLen;uniform float uW,uPx,uLift,res,tanF;varying float vL;varying vec3 vW;
        void main(){vec3 side=normalize(cross(aNrm,aDir));vec4 mv=viewMatrix*vec4(position,1.);float d=-mv.z;float w=max(uW,uPx*d*tanF/res);
          vec3 p=position+side*aSide*w+aNrm*(uLift+w*.35);vL=aLen;vW=p;gl_Position=projectionMatrix*viewMatrix*vec4(p,1.);}`,
      fragmentShader: `precision highp float;uniform vec3 color,fogCol,eye;uniform float reveal,opacity,fogD,expo,lit;varying float vL;varying vec3 vW;${FOG}
        void main(){if(vL>reveal)discard;vec3 c=color*color*lit;float d=distance(vW,eye);float f=1.-exp(-d*fogD*.5);c=mix(c,fogCol,clamp(f,0.,1.));gl_FragColor=vec4(pow(clamp(c,0.,1.),vec3(1./2.2)),opacity);}` });
  }
  const runs = [];
  D.pistes.forEach(p => p.segs.forEach(s => {
    const g = dense(s.area ? s.g.concat([s.g[0]]) : s.g, 12), pts = g.map(q => [q[0], elev(q[0], q[1]), q[1]]), ns = g.map(q => nrm(q[0], q[1]));
    const wide = p.kind === 'ski-way' ? .6 : 1, top = Math.max(pts[0][1], pts[pts.length - 1][1]);
    if (pts[0][1] < pts[pts.length - 1][1]) { pts.reverse(); ns.reverse(); }       // drawn from the top down
    const cas = ribbon(pts, ns, lineMat('#ffffff', 11 * wide, 7.4 * wide, 0)), core = ribbon(pts, ns, lineMat(RUNCOL[p.color], 6.5 * wide, 4.6 * wide, 1));
    cas.renderOrder = 2; core.renderOrder = 3; runs.push({ p, cas, core, top });
  }));
  const tops = runs.map(r => r.top), tmax = Math.max(...tops), tmin = Math.min(...tops);
  const lifts = [], st = [];
  D.lifts.forEach(l => { if (l.kind === 'magic_carpet') return;
    const g = l.g, a = g[0], b = g[g.length - 1], pts = []; const ya = elev(a[0], a[1]) + 9, yb = elev(b[0], b[1]) + 9;
    g.forEach(q => { st.push(q[0], elev(q[0], q[1]) + 10, q[1]); });
    const dg = dense(g, 30); let cum = [0], tot = 0; for (let i = 1; i < dg.length; i++) { tot += Math.hypot(dg[i][0] - dg[i - 1][0], dg[i][1] - dg[i - 1][1]); cum.push(tot); }
    dg.forEach((q, i) => pts.push([q[0], Math.max(elev(q[0], q[1]) + 9, mix(ya, yb, cum[i] / tot)), q[1]]));
    const c1 = ribbon(pts, null, lineMat('#ffffff', 5, 3.6, 2, 0)), c2 = ribbon(pts, null, lineMat('#1c212b', 2.6, 1.9, 3, 0)); c1.renderOrder = 4; c2.renderOrder = 5; lifts.push(c1, c2); });
  const sg = new T.BufferGeometry(); sg.setAttribute('position', new T.Float32BufferAttribute(st, 3));
  const stations = new T.Points(sg, new T.ShaderMaterial({ transparent: true, depthWrite: false, uniforms: { size: { value: 20 }, opacity: { value: 1 } },
    vertexShader: `uniform float size;void main(){vec4 mv=viewMatrix*vec4(position,1.);gl_Position=projectionMatrix*mv;gl_Position.z-=.0006*gl_Position.w;gl_PointSize=size;}`,
    fragmentShader: `precision highp float;uniform float opacity;void main(){vec2 q=abs(gl_PointCoord-.5);float m=max(q.x,q.y);if(m>.5)discard;gl_FragColor=vec4(m>.33?vec3(.10,.12,.16):vec3(1.),opacity);}` }));
  stations.renderOrder = 6; stations.frustumCulled = false; scene.add(stations);

  // the day's trace for the recording shot: up the Soliko lift, down Soliko 1
  // a polyline with its running length, to place a marker a share of the way along it
  function track(pts) { const cum = [0]; for (let i = 1; i < pts.length; i++) cum.push(cum[i - 1] + Math.hypot(pts[i][0] - pts[i - 1][0], pts[i][1] - pts[i - 1][1], pts[i][2] - pts[i - 1][2])); return { pts, cum, len: cum[cum.length - 1] }; }
  function along(tr, u) { const d = clamp(u) * tr.len; let i = 1; while (i < tr.cum.length - 1 && tr.cum[i] < d) i++; const a = tr.pts[i - 1], b = tr.pts[i], k = (d - tr.cum[i - 1]) / Math.max(1e-6, tr.cum[i] - tr.cum[i - 1]); return [mix(a[0], b[0], k), mix(a[1], b[1], k), mix(a[2], b[2], k)]; }
  // the recorded day: lifts and runs joined into one line (o.trace; by default one lift up and one run down). Gaps between an end and
  // the next start are crossed on the snow, as a recording would show them
  let trace = null, trPts = null, runPts = null; {
    const liftPart = name => { const L = D.lifts.find(l => l.name === name), lg = dense(L.g, 30), ya = elev(lg[0][0], lg[0][1]) + 14, yb = elev(lg[lg.length - 1][0], lg[lg.length - 1][1]) + 14;
      return { p: lg.map((q, i) => [q[0], Math.max(elev(q[0], q[1]) + 14, mix(ya, yb, i / (lg.length - 1))), q[1]]), n: lg.map(() => [0, 1, 0]) }; };
    const runPart = (key, order) => { let p; if (order) p = runTrack(key, order).pts; else { const P = D.pistes.find(q => q.key === key), sg2 = P.segs.filter(s => !s.area).sort((a, b) => b.g.length - a.g.length)[0];
        p = dense(sg2.g, 12).map(q => [q[0], elev(q[0], q[1]) + 3, q[1]]); if (p[0][1] < p[p.length - 1][1]) p.reverse(); } return { p, n: p.map(q => nrm(q[0], q[2])) }; };
    const link = (a, b) => { const p = dense([[a[0], a[2]], [b[0], b[2]]], 15).map(q => [q[0], elev(q[0], q[1]) + 3, q[1]]); return { p, n: p.map(q => nrm(q[0], q[2])) }; };
    let P = [], N = [], first = 0;
    (o.trace || [{ lift: 'Soliko' }, { run: 'Soliko 1' }]).forEach((sp, i) => { const part = sp.lift ? liftPart(sp.lift) : runPart(sp.run, sp.segs);
      if (P.length) { const a = P[P.length - 1], b = part.p[0]; if (Math.hypot(a[0] - b[0], a[2] - b[2]) > 25) { const l = link(a, b); P = P.concat(l.p); N = N.concat(l.n); } }
      P = P.concat(part.p); N = N.concat(part.n); if (i === 0) first = track(part.p).len; if (sp.run && !runPts) runPts = track(part.p); });
    trace = ribbon(P, N, lineMat('#FFD23A', 10, 7.5, 5, 6)); trace.renderOrder = 8; trPts = track(P); trPts.split = first / trPts.len; }
  // peak names, as page elements over the picture
  const labels = document.createElement('div'); labels.style.cssText = `position:absolute;left:0;top:0;width:${W}px;height:${Hh}px;pointer-events:none;overflow:hidden`;
  const LB = D.peaks.filter(p => !p.pass && p.n !== 'Sadzele West').map(p => { const e = document.createElement('div'); e.className = 'm3d-lbl'; e.innerHTML = `<b>${p.n}</b><i>${p.ele.toLocaleString('en-US')} מ'</i>`; labels.appendChild(e); return { e, v: new T.Vector3(p.x, elev(p.x, p.y) + 60, p.y) }; });

  const v3 = new T.Vector3();
  function render(c, op) {
    op = op || {};
    const ty = elev(c.tx, c.tz) + (c.ty || 0), ce = Math.cos(c.el), d = c.dist;
    cam.fov = c.fov || 32; cam.aspect = W / Hh; cam.position.set(c.tx + d * Math.sin(c.az) * ce, ty + d * Math.sin(c.el), c.tz + d * Math.cos(c.az) * ce);
    const g = elev(cam.position.x, cam.position.z) + 40; if (cam.position.y < g) cam.position.y = g;
    cam.lookAt(c.tx, ty, c.tz); if (c.roll) cam.rotateZ(c.roll); if (op.shiftY) cam.setViewOffset(W, Hh, 0, op.shiftY * Hh, W, Hh); else cam.clearViewOffset(); cam.updateProjectionMatrix(); cam.updateMatrixWorld();
    U.eye.value.copy(cam.position); lineU.tanF.value = 2 * Math.tan(cam.fov * Math.PI / 360); lineU.res.value = Hh;
    const rv = op.reveal == null ? 1 : op.reveal, lo = op.lines == null ? 1 : op.lines;
    runs.forEach(r => { const off = (tmax - r.top) / (tmax - tmin) * .45, u = clamp((rv - off) / .55), sel = op.sel && r.p.key === op.sel, dim = op.sel && !sel ? mix(1, .28, op.selK == null ? 1 : op.selK) : 1;
      [r.cas, r.core].forEach((m, i) => { m.material.uniforms.reveal.value = u; m.material.uniforms.opacity.value = lo * dim; m.material.uniforms.uPx.value = (i ? 4.6 : 7.4) * (r.p.kind === 'ski-way' ? .6 : 1) * (sel ? mix(1, 1.9, op.selK == null ? 1 : op.selK) : 1) * (o.lineK || 1) * (op.lineK || 1); m.visible = u > 0 && lo > 0; }); });
    const lv = clamp((rv - .1) / .5); lifts.forEach(m => { m.material.uniforms.reveal.value = lv; m.material.uniforms.opacity.value = lo * (op.sel ? .5 : 1); m.material.uniforms.uPx.value = (m.renderOrder === 4 ? 3.6 : 1.9) * (o.lineK || 1) * (op.lineK || 1); m.visible = lv > 0 && lo > 0; });
    stations.material.uniforms.opacity.value = lo * clamp((rv - .55) / .2) * (op.sel ? .5 : 1); stations.material.uniforms.size.value = 20 * (o.ratio || 2) / 2 * (o.lineK || 1);
    if (trace) { const tr = op.trace || 0; trace.visible = tr > 0; trace.material.uniforms.reveal.value = tr; }
    renderer.render(scene, cam);
    const la = op.labels == null ? 1 : op.labels;
    LB.forEach(l => { v3.copy(l.v).project(cam); const on = v3.z < 1 && la > 0; l.e.style.display = on ? 'block' : 'none'; if (on) { l.e.style.transform = `translate(${(v3.x * .5 + .5) * W}px,${(-v3.y * .5 + .5) * Hh}px) translate(-50%,-100%)`; l.e.style.opacity = la; } });
  }
  // screen position of a world point after the last render: [x, y, in front of the camera]
  function project(x, y, z) { v3.set(x, y, z).project(cam); return [(v3.x * .5 + .5) * W, (-v3.y * .5 + .5) * Hh, v3.z < 1]; }
  // a run as one line from its top: the listed segments joined in order (each turned to continue the one before)
  function runTrack(key, order) { const P = D.pistes.find(p => p.key === key); let pts = [];
    order.forEach(i => { const g = dense(P.segs[i].g, 12).map(q => [q[0], elev(q[0], q[1]) + 3, q[1]]); if (pts.length) { const l = pts[pts.length - 1]; if (Math.hypot(g[0][0] - l[0], g[0][2] - l[2]) > Math.hypot(g[g.length - 1][0] - l[0], g[g.length - 1][2] - l[2])) g.reverse(); } pts = pts.concat(g); });
    if (pts[0][1] < pts[pts.length - 1][1]) pts.reverse(); return track(pts); }
  const food = (D.food || []).map(q => [q[0], elev(q[0], q[1]) + 6, q[1]]);
  const liftTops = D.lifts.filter(l => l.name && l.kind !== 'magic_carpet' && l.kind !== 'drag_lift').map(l => { const q = l.g[l.g.length - 1]; return { name: l.name, top: [q[0], elev(q[0], q[1]) + 16, q[1]] }; });
  return { canvas: cvs, labels, render, elev, cam, runs: D.pistes, project, food, trace: trPts, run: runPts, along, runTrack, lifts: liftTops };
}
window.M3D = { create, elev };
})();
