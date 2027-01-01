// The villages: every footprint is a set of wings with pitched roofs, cross gables, balconies and a thick coat of snow
'use strict';
const VIL = {};
VIL.build = function (S) {
  const gl = GLX.gl, P = [], A = [], hex = h => [1, 3, 5].map(i => Math.pow(parseInt(h.substr(i, 2), 16) / 255, 2.2)); let sd = 1; const rnd = () => { sd = (sd * 16807) % 2147483647; return sd / 2147483647; };
  const WALL = ['#d9cbb0', '#c9b795', '#e4dccb', '#b9a789', '#a88d6c', '#8f6f52', '#c4bdb0', '#dcd2bf'], WOOD = ['#6d4a31', '#5b3d29', '#7c5638', '#8a6242', '#4d3a2d'], snow = [.90, .92, .945], eave = hex('#4a382c');
  const BAL = ['#8a5d38', '#a06c40', '#6b4a30', '#7d6a55'];
  let u, v, cx, cy, seed = 1; const at = (a, b, z) => [cx + u[0] * a + v[0] * b, cy + u[1] * a + v[1] * b, z], dir = (a, b, z) => [u[0] * a + v[0] * b, u[1] * a + v[1] * b, z];
  // one triangle: points, normal, kind (0 wall, 1 snow, 2 plain), wall coordinates, colours of wall and balcony
  const tri = (p, n, k, uv, c, d) => { const l = Math.hypot(n[0], n[1], n[2]) || 1; for (let i = 0; i < 3; i++) { P.push(p[i][0], p[i][1], p[i][2]); A.push([n[0] / l, n[1] / l, n[2] / l, k, uv ? uv[i][0] : 0, uv ? uv[i][1] : 0, seed, c, d || c]); } };
  const quad = (a, b, c, d, n, k, uv, col, bal) => { tri([a, b, c], n, k, uv && [uv[0], uv[1], uv[2]], col, bal); tri([a, c, d], n, k, uv && [uv[0], uv[2], uv[3]], col, bal); };
  const wall = (a0, b0, a1, b1, z0, z1, zr, n, col, bal) => { const L = Math.hypot(a1 - a0, b1 - b0); quad(at(a0, b0, z0), at(a1, b1, z0), at(a1, b1, z1), at(a0, b0, z1), n, 0, [[0, z0 - zr], [L, z0 - zr], [L, z1 - zr], [0, z1 - zr]], col, bal); };
  // a pitched roof with its ridge along the first axis (sw: along the second)
  const roof = (sw, a0, a1, bc, hb, z, rh, ov, og, s) => { const pt = (a, b, h) => sw ? at(b, a, h) : at(a, b, h), dn = (a, b, h) => sw ? dir(b, a, h) : dir(a, b, h), k = rh / hb, ze = z - ov * k, w = hb + ov; a0 -= og; a1 += og;
    for (const q of [-1, 1]) { const E0 = pt(a0, bc + q * w, ze), E1 = pt(a1, bc + q * w, ze), up = (p, h) => [p[0], p[1], p[2] + h], R0 = pt(a0, bc, z + rh), R1 = pt(a1, bc, z + rh), N = dn(0, q * k, 1), F = dn(0, q, 0);
      quad(up(E0, s), up(E1, s), up(R1, s), up(R0, s), N, 1, null, snow); quad(E0, E1, up(E1, s), up(E0, s), F, 1, null, snow); quad(up(E0, -.32), up(E1, -.32), E1, E0, F, 2, null, eave);
      for (const [X, Y, d] of [[E0, R0, -1], [E1, R1, 1]]) { const G = dn(d, 0, 0); quad(X, Y, up(Y, s), up(X, s), G, 1, null, snow); quad(up(X, -.32), up(Y, -.32), Y, X, G, 2, null, eave); } } };
  let iw = 0;
  for (const w of S.w) {
    iw++; const jj = (iw * 7 % 11) * .055, [x, y, an, L0, D0, z0, zm, h, rh, si, sdd] = w, L = L0 - jj, D = D0 - jj * .9, R = an * Math.PI / 180; cx = x; cy = y; u = [Math.cos(R), Math.sin(R)]; v = [-u[1], u[0]]; seed = sdd; sd = sdd * 7919 + 13; const st = S.st[S.sn[si]], big = h > 9.4 && L > 17, b0 = z0 - 3.5, T = zm + h;
    const c1 = st ? hex(st[0]) : hex(WALL[Math.floor(rnd() * WALL.length)]), dark = !st && !big && rnd() < .45, c2 = st ? hex(st[1]) : hex(WOOD[Math.floor(rnd() * WOOD.length)]), lo = dark ? c2 : c1, bal = st ? hex(st[2]) : hex(BAL[Math.floor(rnd() * BAL.length)]), split = big ? T - (h > 13 ? 6.1 : 3.05) : T - h * .42, ov = big ? 1.15 : .75, s = big ? .85 : .6;
    const box = (a0, a1, b, zt, both) => { for (const q of both) { const f = dir(0, q, 0), A0 = q > 0 ? a1 : a0, A1 = q > 0 ? a0 : a1; wall(A0, b * q, A1, b * q, b0, Math.min(split, zt), zm, f, lo, bal); if (zt > split) wall(A0, b * q, A1, b * q, split, zt, zm, f, c2, bal); } };
    box(-L / 2, L / 2, D / 2, T, [-1, 1]);
    for (const q of [-1, 1]) { const f = dir(q, 0, 0), B0 = -q * D / 2, B1 = q * D / 2, a = q * L / 2; wall(a, B0, a, B1, b0, split, zm, f, lo, bal); wall(a, B0, a, B1, split, T, zm, f, c2, bal); tri([at(a, B0, T), at(a, B1, T), at(a, 0, T + rh)], f, 0, [[0, h], [D, h], [D / 2, h + rh]], c2, bal); }
    roof(false, -L / 2, L / 2, 0, D / 2, T, rh, ov, big ? 1. : .7, s);
    if (big && si !== 10) { // projecting bays with their own gables
      const n = Math.max(1, Math.round(L / 12.5)), sp = L / n, bw = Math.min(sp * .60, 8.4) / 2, r2 = Math.min(bw * .95, rh * .96);
      for (let i = 0; i < n; i++) { const a = -L / 2 + sp * (i + .5), z = T + rh * (.80 + .16 * rnd()) - r2, pr = 1.0 + .9 * rnd(), W = D / 2 + pr;
        for (const q of [-1, 1]) { const f = dir(0, q, 0), A0 = a + q * bw, A1 = a - q * bw; wall(A0, W * q, A1, W * q, b0, split, zm, f, lo, bal); wall(A0, W * q, A1, W * q, split, z, zm, f, c2, bal); tri([at(A0, W * q, z), at(A1, W * q, z), at(a, W * q, z + r2)], f, 0, [[0, z - zm], [2 * bw, z - zm], [bw, z + r2 - zm]], c2, bal);
          for (const e of [-1, 1]) { const g = dir(e, 0, 0), b1 = e * q > 0 ? D / 2 * q : W * q, b2 = e * q > 0 ? W * q : D / 2 * q; wall(a + e * bw, b1, a + e * bw, b2, b0, split, zm, g, lo, bal); wall(a + e * bw, 0, a + e * bw, W * q, split, z, zm, g, c2, bal); } }
        roof(true, -W, W, a, bw, z, r2, .8, .9, s * .92); } }
    const nc = big ? 1 + Math.floor(L / 24) : rnd() < .7 ? 1 : 0; // chimneys
    for (let i = 0; i < nc; i++) { const a = (rnd() - .5) * L * .8, b = (rnd() < .5 ? -1 : 1) * D * .16, z1 = T + rh * .66, z2 = T + rh + 1.3, c = big ? .75 : .42; for (const [i0, j0, i1, j1, n] of [[-1, -1, 1, -1, [0, -1]], [1, -1, 1, 1, [1, 0]], [1, 1, -1, 1, [0, 1]], [-1, 1, -1, -1, [-1, 0]]]) quad(at(a + i0 * c, b + j0 * c, z1), at(a + i1 * c, b + j1 * c, z1), at(a + i1 * c, b + j1 * c, z2), at(a + i0 * c, b + j0 * c, z2), dir(n[0], n[1], 0), 2, null, hex('#7d6d60')); quad(at(a - c, b - c, z2), at(a + c, b - c, z2), at(a + c, b + c, z2), at(a - c, b + c, z2), [0, 0, 1], 1, null, snow); }
  }
  const n = P.length / 3, buf = new ArrayBuffer(n * 32), F = new Float32Array(buf), I8 = new Int8Array(buf), I16 = new Int16Array(buf), U8 = new Uint8Array(buf), q = c => Math.round(Math.sqrt(c) * 255);
  for (let i = 0; i < n; i++) { const a = A[i], o = i * 32; F[i * 8] = P[i * 3]; F[i * 8 + 1] = P[i * 3 + 1]; F[i * 8 + 2] = P[i * 3 + 2]; I8[o + 12] = a[0] * 127; I8[o + 13] = a[1] * 127; I8[o + 14] = a[2] * 127; I8[o + 15] = a[3]; I16[o / 2 + 8] = a[4] * 50; I16[o / 2 + 9] = a[5] * 50; I16[o / 2 + 10] = a[6]; for (let k = 0; k < 3; k++) { U8[o + 24 + k] = q(a[7][k]); U8[o + 28 + k] = q(a[8][k]); } }
  VIL.n = n; VIL.vao = gl.createVertexArray(); gl.bindVertexArray(VIL.vao); const b = gl.createBuffer(); gl.bindBuffer(gl.ARRAY_BUFFER, b); gl.bufferData(gl.ARRAY_BUFFER, buf, gl.STATIC_DRAW); [[0, 3, gl.FLOAT, false, 0], [1, 4, gl.BYTE, false, 12], [2, 3, gl.SHORT, false, 16], [3, 4, gl.UNSIGNED_BYTE, true, 24], [4, 4, gl.UNSIGNED_BYTE, true, 28]].forEach(([l, c, t, m, o]) => { gl.enableVertexAttribArray(l); gl.vertexAttribPointer(l, c, t, m, 32, o); }); gl.bindVertexArray(null);
  VIL.p = GLX.program(GH + PROJ + 'uniform sampler2D uNo; uniform float uLampOn;' + SEAG + `layout(location=0) in vec3 aP; layout(location=1) in vec4 aN; layout(location=2) in vec3 aU; layout(location=3) in vec4 aC; layout(location=4) in vec4 aB; out vec3 vW,vC,vB,vU; out vec4 vN; out float vK; void main(){ vW=aP; vK=uLampOn>.004?uLampOn*mix(.01,1.,above(aP)):0.; vN=vec4(aN.xyz/127.,aN.w); vU=vec3(aU.xy/50.,aU.z); vC=aC.rgb*aC.rgb; vB=aB.rgb*aB.rgb; gl_Position=proj(aP,1.5); }`,
    GH + GLIGHT + GSHD + `in vec3 vW,vC,vB,vU; in vec4 vN; in float vK; layout(location=0) out vec4 oC; uniform sampler2D uSc,uSm,uRad,uNo; uniform float uWin;
    float hs(vec2 p){ vec3 q=fract(vec3(p.xyx)*.1031); q+=dot(q,q.yzx+33.33); return fract((q.x+q.y)*q.z); }
    float bx(float x,float a,float b,float w){ return clamp((x-a)/w+.5,0.,1.)*clamp((b-x)/w+.5,0.,1.); }
    void main(){ vec3 N=normalize(vN.xyz),V=uEye-vW; float d=length(V); V/=d; float sn=vN.w>.5&&vN.w<1.5?1.:0.; vec3 al=vC,em=vec3(0.); float gl=0.; vec2 wid=vec2(0.);
      float gz=max(vU.y,0.); 
      if(vN.w<.5){ vec2 g=vU.xy/vec2(3.3,3.05),fw=max(fwidth(g),vec2(1e-3)),id=floor(g),f=g-id; float fa=smoothstep(.45,1.15,max(fw.x,fw.y)); float ty=hs(vec2(id.x*1.7,vU.z)),ho=hs(vec2(id.y*2.3,vU.z+9.)); float bal=step(ty,.42)+step(.80,ho); bal=min(bal,1.);
        float w1=bx(f.x,.30,.72,fw.x)*bx(f.y,.30,.80,fw.y),w2=bx(f.x,.10,.90,fw.x)*bx(f.y,.03,.76,fw.y); float win=mix(w1,w2,bal); float rail=bal*bx(f.y,-.02,.34,fw.y)*step(1.,g.y),sh=bal*bx(f.y,.80,1.02,fw.y); float gr=bx(g.y,-9.,.92,fw.y); 
        win=mix(win,mix(.21,.42,.45),fa); rail=mix(rail,.15,fa); sh=mix(sh,.1,fa); al=mix(al,al*.62+vec3(.035,.032,.03),gr); al*=.88+.22*texture(uNo,vU.xy*vec2(.031,.012)+vU.z*.1).b; al*=1.-.62*sh; vec3 gls=mix(vec3(.020,.026,.034),vec3(.10,.085,.07),.35*hs(id+vU.z)); al=mix(al,gls,win); al=mix(al,vB*.8,rail); gl=win*(1.-rail); wid=id;
        float k=max(0.,ceil(log2(max(max(fw.x,fw.y)*1.3,1.)))); float cs=exp2(k); vec2 ci=floor(g/cs)+vU.z*vec2(1.7,3.1); float r=hs(id+vU.z*vec2(1.7,3.1)); float on=step(1.-uWin,r)*(.22+1.9*pow(hs(id+3.+vU.z),2.2)); float av=pow(hs(ci+k*7.),4.)*5.*uWin; float hu=hs(id.yx+vU.z); vec3 ti=hu<.60?mix(vec3(1.,.52,.21),vec3(1.,.68,.38),hu*1.6):hu<.84?vec3(1.,.80,.56):hu<.94?vec3(.80,.88,1.):vec3(.30,.50,1.)*.8; em=ti*mix(gl*on,.30*av,fa); al*=.70+.30*smoothstep(-1.5,5.,vU.y); }
      else if(sn>.5){ // every roof has its own winter: most are white, from some the snow has slid
        float h=hs(vec2(vU.z*.37,vU.z*.11+2.)),q=texture(uNo,vW.xy/19.+h*3.).b*.62+texture(uNo,vW.xy/5.7).b*.38+.06*dot(N.xy,vec2(.3,-.95)),th=h<.50?1.2:h<.76?.60:.515; vec3 rf=h*7.-floor(h*7.)<.4?vec3(.115,.042,.032):h*13.-floor(h*13.)<.5?vec3(.050,.055,.064):vec3(.10,.066,.045); al*=.90+.16*texture(uNo,vW.xy/23.).b; al=mix(al,rf,smoothstep(th,th+.035,q)*step(N.z,.985)*.9); }
      float L=lit(textureLod(uSm,uvm(vW.xy),0.))*houses(vW,N); float nl=max(dot(N,uL),0.); vec3 key=keyCol(vW.z); vec3 B=textureLod(uRad,uvm(vW.xy+N.xy*160.),1.).rgb; float sk=vN.w<.5?mix(.50,.86,smoothstep(0.,16.,gz)):.96; vec3 A=skyE(N)*sk+B*(.5-.5*N.z)*.95;
      vec3 c=al*(key*L*nl+A)/3.14159; if(gl>.01){ vec3 n2=normalize(N+vec3((hs(wid+vU.z)-.5)*.05,(hs(wid.yx+vU.z)-.5)*.05,(hs(wid*3.)-.5)*.03)); vec3 R=reflect(-V,n2); float fr=.06+.7*pow(1.-max(dot(V,N),0.),4.); c+=gl*fr*skyE(vec3(R.xy,max(R.z,.12)))/3.14; c+=gl*key*L*pow(max(dot(R,uL),0.),900.)*28.; }
      c=c*uExp+em*2.1*vK+al*vec3(1.,.50,.19)*vK*(.62*exp(-gz/5.5)+.10)*(vN.w<.5?1.:0.); oC=vec4(air(c,uEye,vW,d),d*.001); }`, 'village');
};
VIL.draw = function (U, Q) { const gl = GLX.gl; GLX.use(VIL.p); GLX.sets(U); GLX.sets(SHD.uniforms()); GLX.sets({ uSm: DATA.tex.mid.s, uRad: TER.radT, uNo: TER.noise, uLampOn: Q.lamp, uWin: Q.win, uWd: APP.wind(26), uTop: CLOUD.top(APP.t), uBank: CLOUD.bank(APP.t) }); gl.bindVertexArray(VIL.vao); gl.drawArrays(gl.TRIANGLES, 0, VIL.n); gl.bindVertexArray(null); };
