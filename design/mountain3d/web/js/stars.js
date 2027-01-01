// The real stars of the evening of 12 January 2027, each in its true place, size and colour; fainter ones and the Milky Way are drawn in the sky itself
'use strict';
const STAR = {};
// equatorial to local directions (east, north, up) at a local minute; columns
STAR.eq = m => { const R = Math.PI / 180, th = (280.46061837 + 360.98564736629 * (2461417.5 + (m / 60 - 4) / 24 - 2451545) + 44.495) * R, s = Math.sin(th), c = Math.cos(th), sl = Math.sin(42.51 * R), cl = Math.cos(42.51 * R); return new Float32Array([-s, -sl * c, cl * c, c, -sl * s, cl * s, 0, cl, sl]); };
// how much of a star the high ice cloud covers; the same cloud is drawn in the sky
const CIRG = `float cirA(vec3 D,vec3 eye,vec2 wd,float dv,sampler2D no,out float w1){ float tt=(9800.-eye.z)/(D.z+.022),hl=length(D.xy); vec2 p=eye.xy+D.xy*tt+wd; w1=textureLod(no,p/150000.,3.).b; float w2=textureLod(no,p/64000.+.3,2.).b,lr=log(tt*hl/10000.),th=atan(D.y,D.x)/6.2831853;
    float ac=th-.050*lr+(w2-.5)*.030+(w1-.5)*.045,al=lr*.40-dot(wd,vec2(.8,.6))/190000.+w1*.16,pu=dv*1.,gu=.40*pu/(D.z+.022),gv=pu/6.2832/max(hl,.3);
    float f=textureGrad(no,vec2(al,ac*9.),vec2(gu,0.),vec2(0.,gv*9.)).b*.50+textureGrad(no,vec2(al*2.1+.2,ac*31.+.2),vec2(gu*2.1,0.),vec2(0.,gv*31.)).b*.31+textureGrad(no,vec2(al*4.6+.7,ac*93.+.7),vec2(gu*4.6,0.),vec2(0.,gv*93.)).b*.19; float cov=smoothstep(.40,.68,w1*.45+w2*.55);
    float a=smoothstep(.40,.80,f+cov*.30-.14); return a*a*(.25+.75*smoothstep(.10,.55,a))*smoothstep(.006,.11,D.z); }`;
STAR.init = async function (files) {
  const gl = GLX.gl, u = await DATA.inflate(files['stars.b64.json']), n = STAR.n = u.length / 6, A = new Float32Array(n * 5), R = Math.PI / 180;
  for (let i = 0; i < n; i++) { const ra = (u[i] * 256 + u[n + i]) / 65536 * 360 * R, de = ((u[2 * n + i] * 256 + u[3 * n + i]) / 65535 * 180 - 90) * R; A.set([Math.cos(de) * Math.cos(ra), Math.cos(de) * Math.sin(ra), Math.sin(de), u[4 * n + i] / 28 - 2, 2000 * Math.pow(2, u[5 * n + i] / 64)], i * 5); }
  STAR.vao = gl.createVertexArray(); gl.bindVertexArray(STAR.vao); const b = gl.createBuffer(); gl.bindBuffer(gl.ARRAY_BUFFER, b); gl.bufferData(gl.ARRAY_BUFFER, A, gl.STATIC_DRAW); gl.enableVertexAttribArray(0); gl.vertexAttribPointer(0, 3, gl.FLOAT, false, 20, 0); gl.enableVertexAttribArray(1); gl.vertexAttribPointer(1, 2, gl.FLOAT, false, 20, 12); gl.bindVertexArray(null);
};
STAR.program = () => { STAR.p = GLX.program(CIRG + `layout(location=0) in vec3 aD; layout(location=1) in vec2 aM; uniform mat4 uVP; uniform mat3 uEq; uniform vec3 uEye; uniform vec2 uWd; uniform sampler2D uNo; uniform float uStars,uCir,uDv,uDpx,uTime; out vec3 vC; out vec2 vR;
  void main(){ vec3 D=uEq*aD; float el=degrees(asin(D.z)); gl_Position=vec4(2.,2.,2.,1.); gl_PointSize=1.; vC=vec3(0.); vR=vec2(1.); if(el<-3.||uStars<=0.) return; vec4 c=uVP*vec4(D*150000.,1.); if(c.w<=0.||abs(c.x)>c.w*1.05||abs(c.y)>c.w*1.05) return; gl_Position=vec4(c.xy,c.w*.99999,c.w);
    float F=pow(10.,-.4*(aM.x-6.)),I=.098*pow(F,.74),w1=0.,a=uCir*cirA(D,uEye,uWd,uDv,uNo,w1); I*=(1.-.80*smoothstep(0.,.5,a))*smoothstep(-.8,7.,el)*uStars; I*=1.+.16*sin(uTime*(3.+fract(aM.y*.37)*5.)+aM.y)*(1.-smoothstep(4.,30.,el)*.7);
    float k=clamp(aM.y,3000.,12000.); vec3 h=k<6000.?mix(vec3(1.,.66,.40),vec3(1.,.95,.90),smoothstep(3000.,6000.,k)):mix(vec3(1.,.95,.90),vec3(.66,.80,1.),smoothstep(6000.,11500.,k)); vC=h*I; float s=(.62+.20*clamp(log2(F)*.22,0.,2.2))*max(uDpx,.8),r=ceil(s*3.2+1.); gl_PointSize=2.*r; vR=vec2(r,s); }`,
  `in vec3 vC; in vec2 vR; layout(location=0) out vec4 o; void main(){ vec2 q=(gl_PointCoord-.5)*2.*vR.x; float d=dot(q,q),g=exp(-d/(2.*vR.y*vR.y))+.012*exp(-d/(vR.x*vR.x)*3.)*step(2.6,vR.y); o=vec4(vC*g,0.); }`, 'stars'); };
STAR.draw = function (U, cam, O, cir) { if (!(O.night > 0)) return; const gl = GLX.gl; gl.enable(gl.BLEND); gl.blendFunc(gl.ONE, gl.ONE); gl.depthMask(false); GLX.use(STAR.p); GLX.sets(U); GLX.sets({ uEq: STAR.eq(APP.t), uNo: TER.noise, uStars: O.night, uCir: cir, uWd: APP.wind(60), uDv: cam.tan[1] * 2 / 1700, uDpx: APP.h / APP.canvas.clientHeight / 2 }); gl.bindVertexArray(STAR.vao); gl.drawArrays(gl.POINTS, 0, STAR.n); gl.bindVertexArray(null); gl.disable(gl.BLEND); };
