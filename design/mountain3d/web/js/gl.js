// Small WebGL2 helpers. No library: the same shaders move to OpenGL ES 3 on Android and translate to Metal on iPhone.
'use strict';
const GLX = {};
GLX.start = function (canvas) {
  const gl = canvas.getContext('webgl2', { antialias: false, alpha: false, depth: false, stencil: false, powerPreference: 'high-performance' });
  if (!gl) return null;
  const cap = {
    half: !!(gl.getExtension('EXT_color_buffer_float') || gl.getExtension('EXT_color_buffer_half_float')),
    aniso: gl.getExtension('EXT_texture_filter_anisotropic'),
    maxTex: gl.getParameter(gl.MAX_TEXTURE_SIZE)
  };
  const info = gl.getExtension('WEBGL_debug_renderer_info');
  cap.name = info ? gl.getParameter(info.UNMASKED_RENDERER_WEBGL) : '';
  cap.soft = /swiftshader|llvmpipe|software/i.test(cap.name);
  if (cap.half) { const s = gl.getInternalformatParameter(gl.RENDERBUFFER, gl.RGBA16F, gl.SAMPLES); cap.samples = s && s.length ? Math.max.apply(null, s) : 0; } else cap.samples = 0;
  GLX.gl = gl; GLX.cap = cap; return gl;
};
const HEAD = '#version 300 es\nprecision highp float;\nprecision highp int;\nprecision highp sampler2D;\nprecision highp usampler2D;\nprecision highp sampler3D;\nprecision highp sampler2DArray;\nprecision highp sampler2DShadow;\n';
GLX.program = function (vs, fs, name) {
  const gl = GLX.gl, p = gl.createProgram(), sh = [];
  [[gl.VERTEX_SHADER, vs], [gl.FRAGMENT_SHADER, fs]].forEach(([k, src]) => { const s = gl.createShader(k); gl.shaderSource(s, HEAD + src); gl.compileShader(s); gl.attachShader(p, s); sh.push(s); });
  gl.linkProgram(p);
  const o = { p, name, u: {}, sh, ready: false }; (GLX.all || (GLX.all = [])).push(o);
  return o;
};
// Linking is checked at first use, so that all programs compile side by side
GLX.use = function (o) {
  const gl = GLX.gl;
  if (!o.ready) {
    if (!gl.getProgramParameter(o.p, gl.LINK_STATUS)) throw new Error('shader ' + o.name + ': ' + (gl.getProgramInfoLog(o.p) || '') + o.sh.map(s => gl.getShaderInfoLog(s) || '').join('\n'));
    const n = gl.getProgramParameter(o.p, gl.ACTIVE_UNIFORMS); let unit = 0;
    gl.useProgram(o.p);
    for (let i = 0; i < n; i++) {
      const a = gl.getActiveUniform(o.p, i), k = a.name.replace(/\[0\]$/, ''), l = gl.getUniformLocation(o.p, a.name);
      const smp = a.type === gl.SAMPLER_2D || a.type === gl.SAMPLER_3D || a.type === gl.UNSIGNED_INT_SAMPLER_2D || a.type === gl.SAMPLER_2D_ARRAY || a.type === gl.SAMPLER_2D_SHADOW;
      o.u[k] = { l, t: a.type, n: a.size, unit: smp ? unit : -1 };
      if (smp) { gl.uniform1i(l, unit); unit++; }
    }
    o.ready = true;
  } else gl.useProgram(o.p);
  GLX.cur = o; return o;
};
GLX.set = function (k, v) {
  const gl = GLX.gl, u = GLX.cur.u[k]; if (!u) return;
  if (u.unit >= 0) { gl.activeTexture(gl.TEXTURE0 + u.unit); gl.bindTexture(v.target || gl.TEXTURE_2D, v.t || v); return; }
  switch (u.t) {
    case gl.FLOAT: u.n > 1 ? gl.uniform1fv(u.l, v) : gl.uniform1f(u.l, v); break;
    case gl.FLOAT_VEC2: gl.uniform2fv(u.l, v); break;
    case gl.FLOAT_VEC3: gl.uniform3fv(u.l, v); break;
    case gl.FLOAT_VEC4: gl.uniform4fv(u.l, v); break;
    case gl.INT: gl.uniform1i(u.l, v); break;
    case gl.FLOAT_MAT4: gl.uniformMatrix4fv(u.l, false, v); break;
    case gl.FLOAT_MAT3: gl.uniformMatrix3fv(u.l, false, v); break;
  }
};
GLX.sets = o => { for (const k in o) GLX.set(k, o[k]); };
// f: {i: internal format, f: format, t: type, min, mag, wrap, mips, aniso}
GLX.tex = function (w, h, f, data) {
  const gl = GLX.gl, t = gl.createTexture(); gl.activeTexture(gl.TEXTURE15); gl.bindTexture(gl.TEXTURE_2D, t);
  gl.texParameteri(gl.TEXTURE_2D, gl.TEXTURE_WRAP_S, f.wrap || gl.CLAMP_TO_EDGE); gl.texParameteri(gl.TEXTURE_2D, gl.TEXTURE_WRAP_T, f.wrapT || f.wrap || gl.CLAMP_TO_EDGE);
  gl.texParameteri(gl.TEXTURE_2D, gl.TEXTURE_MAG_FILTER, f.mag || gl.LINEAR); gl.texParameteri(gl.TEXTURE_2D, gl.TEXTURE_MIN_FILTER, f.min || (f.mips ? gl.LINEAR_MIPMAP_LINEAR : f.mag || gl.LINEAR));
  if (f.aniso && GLX.cap.aniso) gl.texParameterf(gl.TEXTURE_2D, GLX.cap.aniso.TEXTURE_MAX_ANISOTROPY_EXT, f.aniso);
  gl.pixelStorei(gl.UNPACK_ALIGNMENT, 1);
  if (data && !(data.buffer || data instanceof ArrayBuffer)) gl.texImage2D(gl.TEXTURE_2D, 0, f.i, f.f, f.t, data); // an image
  else if (f.mips && !data) gl.texStorage2D(gl.TEXTURE_2D, 1 + Math.floor(Math.log2(Math.max(w, h))), f.i, w, h);
  else gl.texImage2D(gl.TEXTURE_2D, 0, f.i, w, h, 0, f.f, f.t, data || null);
  return { t, w, h, f };
};
// the same picture at half its size, for a phone that ran out of memory once
GLX.half = function (s) {
  const gl = GLX.gl, o = GLX.tex(s.w / 2, s.h / 2, s.f), a = gl.createFramebuffer(), b = gl.createFramebuffer(), T = gl.TEXTURE_2D;
  for (let l = 0, w = s.w / 2; w >= 1; l++, w >>= 1) { gl.bindFramebuffer(gl.READ_FRAMEBUFFER, a); gl.framebufferTexture2D(gl.READ_FRAMEBUFFER, gl.COLOR_ATTACHMENT0, T, s.t, l + 1); gl.bindFramebuffer(gl.DRAW_FRAMEBUFFER, b); gl.framebufferTexture2D(gl.DRAW_FRAMEBUFFER, gl.COLOR_ATTACHMENT0, T, o.t, l); gl.blitFramebuffer(0, 0, w, w, 0, 0, w, w, gl.COLOR_BUFFER_BIT, gl.NEAREST); }
  gl.bindFramebuffer(gl.FRAMEBUFFER, null); gl.deleteFramebuffer(a); gl.deleteFramebuffer(b); gl.deleteTexture(s.t); return o;
};
GLX.target = function (list, depth) { // framebuffer from textures or renderbuffers
  const gl = GLX.gl, fb = gl.createFramebuffer(); gl.bindFramebuffer(gl.FRAMEBUFFER, fb);
  list.forEach((c, i) => { if (c.rb) gl.framebufferRenderbuffer(gl.FRAMEBUFFER, gl.COLOR_ATTACHMENT0 + i, gl.RENDERBUFFER, c.rb); else gl.framebufferTexture2D(gl.FRAMEBUFFER, gl.COLOR_ATTACHMENT0 + i, gl.TEXTURE_2D, c.t, 0); });
  if (depth) gl.framebufferRenderbuffer(gl.FRAMEBUFFER, depth.fmt === gl.DEPTH24_STENCIL8 ? gl.DEPTH_STENCIL_ATTACHMENT : gl.DEPTH_ATTACHMENT, gl.RENDERBUFFER, depth.rb);
  const ok = gl.checkFramebufferStatus(gl.FRAMEBUFFER) === gl.FRAMEBUFFER_COMPLETE; gl.bindFramebuffer(gl.FRAMEBUFFER, null);
  return { fb, w: list[0].w, h: list[0].h, ok };
};
GLX.rb = function (w, h, fmt, samples) { const gl = GLX.gl, rb = gl.createRenderbuffer(); gl.bindRenderbuffer(gl.RENDERBUFFER, rb); if (samples > 1) gl.renderbufferStorageMultisample(gl.RENDERBUFFER, samples, fmt, w, h); else gl.renderbufferStorage(gl.RENDERBUFFER, fmt, w, h); return { rb, w, h, fmt }; };
GLX.full = function () { const gl = GLX.gl; if (!GLX.vao0) GLX.vao0 = gl.createVertexArray(); gl.bindVertexArray(GLX.vao0); gl.drawArrays(gl.TRIANGLES, 0, 3); };
GLX.FULLVS = 'out vec2 vUV;void main(){vec2 p=vec2(gl_VertexID==1?3.:-1.,gl_VertexID==2?3.:-1.);vUV=p*.5+.5;gl_Position=vec4(p,0.,1.);}';
