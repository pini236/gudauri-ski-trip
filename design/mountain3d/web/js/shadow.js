// Shadows of the houses: the villages drawn once more as the sun sees them, so every roof throws a sharp and true shadow
'use strict';
const SHD = { N: 2048, on: false };
const GSHD = `uniform highp sampler2DShadow uShd; uniform mat4 uShM; uniform vec2 uShK;
float houses(vec3 w,vec3 n){ if(uShK.y<.5) return 1.; vec3 q=(uShM*vec4(w+n*uShK.x*1.4,1.)).xyz; if(any(lessThan(q.xy,vec2(.002)))||any(greaterThan(q.xy,vec2(.998)))||q.z>1.) return 1.; float e=1./2048.; 
  float s=.25*(textureLod(uShd,q+vec3(.5,1.4,0.)*e,0.)+textureLod(uShd,q+vec3(-1.4,.5,0.)*e,0.)+textureLod(uShd,q+vec3(-.5,-1.4,0.)*e,0.)+textureLod(uShd,q+vec3(1.4,-.5,0.)*e,0.)); if(s<.02||s>.98) return s;
  s=0.; for(int k=0;k<9;k++){ vec2 o=vec2(float(k%3)-1.,float(k/3)-1.); s+=textureLod(uShd,q+vec3(o*1.35,0.)*e,0.)*exp2(-dot(o,o)); } return smoothstep(.20,.80,s*.25); }`;
SHD.init = function (S) {
  const gl = GLX.gl; SHD.b = S.w.map(w => [w[0], w[1], w[6] + w[7] / 2, .5 * Math.hypot(w[3], w[4]) + w[7] * .6 + w[8]]);
  const t = { t: gl.createTexture(), w: SHD.N, h: SHD.N }; gl.activeTexture(gl.TEXTURE15); gl.bindTexture(gl.TEXTURE_2D, t.t); gl.texStorage2D(gl.TEXTURE_2D, 1, gl.DEPTH_COMPONENT24, SHD.N, SHD.N);
  [[gl.TEXTURE_MIN_FILTER, gl.LINEAR], [gl.TEXTURE_MAG_FILTER, gl.LINEAR], [gl.TEXTURE_WRAP_S, gl.CLAMP_TO_EDGE], [gl.TEXTURE_WRAP_T, gl.CLAMP_TO_EDGE], [gl.TEXTURE_COMPARE_MODE, gl.COMPARE_REF_TO_TEXTURE], [gl.TEXTURE_COMPARE_FUNC, gl.LEQUAL]].forEach(([k, v]) => gl.texParameteri(gl.TEXTURE_2D, k, v)); SHD.t = t;
  SHD.fb = gl.createFramebuffer(); gl.bindFramebuffer(gl.FRAMEBUFFER, SHD.fb); gl.framebufferTexture2D(gl.FRAMEBUFFER, gl.DEPTH_ATTACHMENT, gl.TEXTURE_2D, t.t, 0); gl.drawBuffers([gl.NONE]); gl.readBuffer(gl.NONE); gl.clear(gl.DEPTH_BUFFER_BIT); gl.bindFramebuffer(gl.FRAMEBUFFER, null);
  SHD.p = GLX.program(`layout(location=0) in vec3 aP; uniform mat4 uShM; void main(){ gl_Position=vec4((uShM*vec4(aP,1.)).xyz*2.-1.,1.); }`, `void main(){}`, 'house shadows');
};
SHD.draw = function (cam, O) { // fits the map to the houses in view
  const gl = GLX.gl, L = O.L, e = cam.eye, F = cam.planes; SHD.on = false; if (L[2] < .008) return; const V = []; let d0 = 1e9;
  for (const b of APP.zoom > 2.4 && VIL.st ? SHD.b.concat(VIL.st) : SHD.b) { const x = b[0] - e[0], y = b[1] - e[1], z = b[2] - e[2], R = b[3] + 140; let ok = true; for (let i = 0; i < 5 && ok; i++) ok = F[i][0] * x + F[i][1] * y + F[i][2] * z + R > 0; if (!ok) continue; const d = Math.hypot(x, y); V.push([b, d]); if (d < d0) d0 = d; }
  if (!V.length || d0 > 16000) return; const l = Math.hypot(L[0], L[1]), r = [L[1] / l, -L[0] / l, 0], u = [r[1] * L[2] - r[2] * L[1], r[2] * L[0] - r[0] * L[2], r[0] * L[1] - r[1] * L[0]].map(v => -v); let lo = [1e9, 1e9, 1e9], hi = [-1e9, -1e9, -1e9];
  for (const [b, d] of V) { if (d > d0 + 3600) continue; const c = [b[0] * r[0] + b[1] * r[1], b[0] * u[0] + b[1] * u[1] + b[2] * u[2], -(b[0] * L[0] + b[1] * L[1] + b[2] * L[2])]; for (let k = 0; k < 3; k++) { lo[k] = Math.min(lo[k], c[k] - b[3]); hi[k] = Math.max(hi[k], c[k] + b[3]); } }
  const S = [0, 1].map(k => Math.pow(1.12, Math.ceil(Math.log(hi[k] - lo[k] + 4) / Math.log(1.12)))), px = S.map(s => s / SHD.N), o = [0, 1].map(k => Math.floor(lo[k] / px[k] - 1) * px[k]), z0 = lo[2] - 20, z1 = hi[2] + 2500; // receivers lie far behind the houses when the sun is low
  const M = new Float32Array(16); for (let k = 0; k < 3; k++) { M[k * 4] = r[k] / S[0]; M[k * 4 + 1] = u[k] / S[1]; M[k * 4 + 2] = -L[k] / (z1 - z0); } M[12] = -o[0] / S[0]; M[13] = -o[1] / S[1]; M[14] = -z0 / (z1 - z0); M[15] = 1;
  SHD.M = M; SHD.px = Math.max(px[0], px[1]); SHD.on = true; gl.bindFramebuffer(gl.FRAMEBUFFER, SHD.fb); gl.viewport(0, 0, SHD.N, SHD.N); gl.enable(gl.DEPTH_TEST); gl.depthMask(true); gl.depthFunc(gl.LEQUAL); gl.disable(gl.BLEND); gl.disable(gl.CULL_FACE); gl.clear(gl.DEPTH_BUFFER_BIT); GLX.use(SHD.p); GLX.set('uShM', M); gl.enable(gl.POLYGON_OFFSET_FILL); gl.polygonOffset(1.5, 2); gl.bindVertexArray(VIL.vao); gl.drawArrays(gl.TRIANGLES, 0, VIL.n); gl.bindVertexArray(null); gl.disable(gl.POLYGON_OFFSET_FILL);
};
SHD.uniforms = () => ({ uShd: SHD.t, uShM: SHD.M || new Float32Array(16), uShK: [SHD.px || 1, SHD.on ? 1 : 0] });
