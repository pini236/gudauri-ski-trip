// Shared GLSL: height lookup, light of the moment, air
'use strict';
const GH = `
uniform sampler2D uHc,uHm,uHf; uniform vec3 uEye;
float h16(sampler2D t,vec2 uv){ vec2 s=vec2(textureSize(t,0)),u=uv*s-.5; ivec2 i=ivec2(floor(u)),m=ivec2(s)-1; vec2 f=u-vec2(i); const vec2 K=vec2(6528.,25.5);
  float a=dot(texelFetch(t,clamp(i,ivec2(0),m),0).rg,K),b=dot(texelFetch(t,clamp(i+ivec2(1,0),ivec2(0),m),0).rg,K),c=dot(texelFetch(t,clamp(i+ivec2(0,1),ivec2(0),m),0).rg,K),d=dot(texelFetch(t,clamp(i+ivec2(1,1),ivec2(0),m),0).rg,K);
  return mix(mix(a,b,f.x),mix(c,d,f.x),f.y); }
vec2 uvc(vec2 p){ return vec2(p.x+6144.,6144.-p.y)/12288.; }
vec2 uvm(vec2 p){ return vec2(p.x+20480.,24480.-p.y)/40960.; }
vec2 uvf(vec2 p){ return vec2(p.x+81920.,93920.-p.y)/163840.; }
float wCore(vec2 p){ vec2 a=abs(p)/6144.; return 1.-smoothstep(.90,.985,max(a.x,a.y)); }
// the close picture of Kazbek: 10 km, its middle at (2020,17080)
vec2 uvz(vec2 p){ return vec2(p.x+3100.,22200.-p.y)/10240.; }
float wKz(vec2 p){ vec2 a=abs(p-vec2(2020.,17080.)); return 1.-smoothstep(4650.,5060.,max(a.x,a.y)); }
float wMid(vec2 p){ vec2 a=abs(p-vec2(0.,4000.))/20480.; return 1.-smoothstep(.92,.985,max(a.x,a.y)); }
float H(vec2 p){ float c=wCore(p); if(c>=1.) return h16(uHc,uvc(p)); float m=wMid(p),h=0.; if(m<1.) h=h16(uHf,uvf(p)); if(m>0.) h=mix(h,h16(uHm,uvm(p)),m); if(c>0.) h=mix(h,h16(uHc,uvc(p)),c); return h; }
float bend(vec2 d){ return dot(d,d)*6.828e-8; }`;
// the minutes of the sun in eight bits: about one minute a step while it is low, coarser toward the middle of the day
const SUNCODE = `float tFirst(float x){ x*=255.; return x<150.?485.+x*.96667:x<205.?630.+(x-150.)*1.63636:x<228.?720.+(x-205.)*3.47826:800.+(x-228.)*10.92593; }
float tLast(float x){ x*=255.; return x>105.?950.+(x-105.)*.96667:x>50.?860.+(x-50.)*1.63636:x>27.?780.+(x-27.)*3.47826:485.+x*10.92593; }
float cFirst(float t){ return (t<630.?(t-485.)/.96667:t<720.?150.+(t-630.)/1.63636:t<800.?205.+(t-720.)/3.47826:228.+(t-800.)/10.92593)/255.; }
float cLast(float t){ return (t>950.?105.+(t-950.)/.96667:t>860.?50.+(t-860.)/1.63636:t>780.?27.+(t-780.)/3.47826:(t-485.)/10.92593)/255.; }`;
const GLIGHT = `
uniform float uT,uPen,uExp,uKey; uniform vec3 uL,uKeyC[8],uE0,uEx,uEm,uGl; uniform vec2 uLaz; uniform sampler2D uAir; uniform float uHaze,uAirZ; uniform vec2 uShade;
const vec3 BR=vec3(.760,1.445,3.376)*1e-5, BM=vec3(.203,.241,.304)*1e-5;
vec3 keyCol(float z){ float u=z<4000.?clamp((z-1000.)/500.,0.,6.):6.+clamp((z-4000.)/1000.,0.,1.); int i=int(min(floor(u),6.)); return mix(uKeyC[i],uKeyC[i+1],u-float(i))*uKey; }
${SUNCODE}
vec2 sunT(vec4 s,bool fine){ if(fine&&s.w<.004){ float z=floor(s.z*255.+.5),h=floor(z/16.); s.xy=(floor(s.xy*255.+.5)+(vec2(h,z-16.*h)+.5)/16.-.5)/255.; } return vec2(tFirst(s.x),tLast(s.y)); }
float pen(float x){ return smoothstep(-.5,.5,x/uPen); }
float sunG(vec4 s,float t){ float g=max(s.w*255.-12.,0.)/240.; if(g<=.02) return 1.; float h=g*g*200.,m=485.+s.z*610.; return 1.-pen(t-m+h)*pen(m+h-t); }
float lit(vec4 s){ vec2 a=sunT(s,false); return pen(uT-a.x)*pen(a.y-uT)*sunG(s,uT); }
vec3 skyE(vec3 n){ float g=max(dot(n.xy,uLaz)*.96+n.z*.28,-1.)*.5+.5; g*=g; return max(uEm*.25+.5*(uEx*dot(n.xy,uLaz)+uE0*n.z),vec3(0.))+uGl*g*g; }
float dens(float a,float b,float H){ float d=b-a; return abs(d)<5.?exp(-a/H):H/d*(exp(-a/H)-exp(-b/H)); }
vec3 airT(float za,float zb,float d){ return exp(-(BR*dens(za,zb,8000.)+BM*uHaze*dens(za,zb,1300.)+vec3(.9,1.,1.12)*8.5e-5*dens(max(za-2000.,0.),max(zb-2000.,0.),420.)*smoothstep(7000.,18000.,d))*d); }
vec3 airJ(vec2 dir){ float c=clamp(dot(normalize(dir),uLaz),-1.,1.); return texture(uAir,vec2(pow(acos(c)/3.14159265,.625)*(23./24.)+.5/24.,.5)).rgb; }
vec3 air(vec3 c,vec3 eye,vec3 w,float d){ float hi=smoothstep(2700.,4300.,w.z)*(1.-smoothstep(36000.,41000.,d)); /* the great mountain stands above the haze, by day even more */ float hv=hi*smoothstep(.10,.30,uL.z); vec3 T=airT(eye.z,w.z,d*uAirZ*((1.+.45*smoothstep(13000.,34000.,d))*(1.-.36*hi-.38*hv)+2.6*smoothstep(48000.,82000.,d))); T=mix(T,vec3(dot(T,vec3(.2,.5,.3))),.60*smoothstep(0.,-2000.,uShade.x)); float zm=mix(w.z,eye.z,.38),k=max(smoothstep(-1.,1.,(zm-uShade.x)/uShade.y),smoothstep(15000.,95000.,d)*.92); vec2 dr=normalize(w.xy-eye.xy); vec3 J=airJ(dr); J=mix(J,dot(J,vec3(.3,.6,.1))*vec3(.78,.94,1.20),.55*(1.-smoothstep(5000.,24000.,d))*(1.-.55*smoothstep(.10,.75,dot(dr,uLaz)))); J*=1.-.38*(1.-smoothstep(4000.,20000.,d)); J=mix(J,dot(J,vec3(.3,.6,.1))*vec3(.90,.97,1.10),.62*hv); J=mix(J,dot(J,vec3(.3,.6,.1))*vec3(1.10,.95,1.12),.55*hi*(1.-smoothstep(.10,.30,uL.z))); return c*T+mix(uEm*.085,J,k)*(1.-T)*uExp; }`;
// Tileable noise made on the GPU at start: r,g slope of wind-packed snow, b soft noise, a ridged noise
const NOISEFS = `out vec4 o;
float hs(vec2 p){ vec3 q=fract(vec3(p.xyx)*.1031); q+=dot(q,q.yzx+33.33); return fract((q.x+q.y)*q.z); }
vec2 gr(vec2 p,vec2 r){ float a=6.2831853*hs(mod(p,r)+7.3); return vec2(cos(a),sin(a)); }
float pn(vec2 p,vec2 r){ vec2 i=floor(p),f=p-i,u=f*f*f*(f*(f*6.-15.)+10.); return mix(mix(dot(gr(i,r),f),dot(gr(i+vec2(1,0),r),f-vec2(1,0)),u.x),mix(dot(gr(i+vec2(0,1),r),f-vec2(0,1)),dot(gr(i+1.,r),f-1.),u.x),u.y)*1.5; }
float fbm(vec2 u,vec2 r,int n){ float s=0.,a=.5; for(int i=0;i<n;i++){ s+=a*pn(u*r,r); r*=2.; a*=.5; u+=.37; } return s; }
float drift(vec2 u){ vec2 w=u+.02*vec2(fbm(u,vec2(5.),3),fbm(u+.3,vec2(5.),3)); float s=0.,a=.5; vec2 r=vec2(6.,17.); for(int i=0;i<5;i++){ float n=pn(w*r,r); s+=a*(1.-sqrt(n*n+.006)*1.7)*.7; r*=2.; a*=.49; } return s; }
void main(){ vec2 u=gl_FragCoord.xy/1024.; float e=1./1024.; float h=drift(u),x=drift(u+vec2(e,0.))-h,y=drift(u+vec2(0.,e))-h; float b=fbm(u,vec2(4.),7); float q=0.,a=.55; vec2 r=vec2(5.); for(int i=0;i<7;i++){ q+=a*(1.-abs(pn(u*r,r))*2.); r*=2.; a*=.5; }
  o=vec4(clamp(vec2(x,y)*18.+.5,0.,1.),clamp(b*.8+.5,0.,1.),clamp(q*.5,0.,1.)); }`;
