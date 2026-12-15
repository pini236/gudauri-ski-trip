// The season flight renderer: a ray-marched view of the site's own elevation model (WebGL2, runs in headless
// Chromium on software GL). Pass 1 marches the terrain and shades snow, rock, sky, haze, the new lines and the lamps'
// light; pass 2 adds sprites (lamp glare, village lights, snow-gun spray) against pass 1's depth; sub-frames are
// accumulated (anti-aliasing and motion blur); the last pass blooms, tone-maps and grades.
(function () {
'use strict';
const F = window.Flight = window.Flight || {};
const MAXL = 12, MAXP = 64, MAXLAMP = 32;

const VS = `#version 300 es
in vec2 aP; out vec2 vU; void main(){ vU=aP*.5+.5; gl_Position=vec4(aP,0.,1.); }`;

const COMMON = `#version 300 es
precision highp float; precision highp sampler2D;
uniform sampler2D uH, uN, uL, uM;
uniform vec4 uExt;
uniform vec3 uCam, uFwd, uRight, uUp; uniform float uTan, uAspect, uTime;
uniform vec2 uJit, uRes;
uniform vec3 uSunDir, uSunCol, uMoonDir, uMoonCol, uSkyZen, uSkyHor, uAmb, uFogCol, uGlowCol;
uniform float uFogDen, uStars, uCloud, uCirrus, uNight, uBelt;
uniform sampler2D uB; uniform vec4 uBext;
float rdg(float v){ v=1.-min(abs(v-.5)*4.6,1.); return v*v; }
// height, sky visibility, slope: the site's model inside, a high invented range far outside it (never a real place)
vec3 hT(vec2 p){
  vec2 uv=(p-uExt.xy)*uExt.zw; vec3 t=texture(uH,clamp(uv,0.,1.)).rgb;
  vec2 o=max(-uv,uv-1.); float e=max(o.x,o.y);
  if(e>-.05){ vec4 n=textureLod(uN,p/61000.+.37,3.5), m=textureLod(uN,p/17000.+.11,2.5);
    float far=1150.+2500.*n.r*n.r+1100.*m.g*n.r+(m.b-.5)*300.;
    float k=smoothstep(-.05,.3,e); t.x=mix(t.x,far,k); t.y=mix(t.y,.9,k); t.z=mix(t.z,.3,k); }
  return t;
}
float h0(vec2 p){ return hT(p).x; }
vec3 tx(vec2 p){ return hT(p); }
vec2 bld(vec2 p){ vec2 uv=(p-uBext.xy)*uBext.zw; if(uv.x<0.||uv.y<0.||uv.x>1.||uv.y>1.) return vec2(0.); return texture(uB,uv).rg; }
float cloudTop(vec2 p){ vec4 a=texture(uN,p/9000.+vec2(uTime*.004,0.)), b=texture(uN,p/2300.-vec2(0.,uTime*.006)); return uCloud+260.*(a.r-.5)+90.*(b.g-.5); }
float det(vec2 p, float sl){
  vec4 a=texture(uN,p/1900.), b=texture(uN,p/430.+.23);
  float st=smoothstep(.5,1.,sl+(a.a-.5)*.3);
  float rib=(rdg(a.r)-.35)*20.*(.35+.65*rdg(b.g))+(rdg(b.r)-.35)*7.;
  return st*rib;
}
float hd(vec2 p){ vec3 t=hT(p); return t.x+det(p,t.z)+bld(p).r*40.; }
float hash(vec3 p){ p=fract(p*.3183099+.1); p*=17.; return fract(p.x*p.y*p.z*(p.x+p.y+p.z)); }
`;

const FS_SCENE = COMMON + `
in vec2 vU; out vec4 oC;
uniform int uNL; uniform ivec2 uLrng[${MAXL}]; uniform vec4 uLbb[${MAXL}]; uniform vec4 uLst[${MAXL}]; uniform vec4 uLcol[${MAXL}];
uniform int uNLamp; uniform vec4 uLamp[${MAXLAMP}]; uniform vec3 uLampCol; uniform vec4 uLampBB;
uniform float uSnowBand, uShK;

vec3 skyCol(vec3 rd){
  float y=max(rd.y,0.); vec3 c=mix(uSkyHor,uSkyZen,pow(smoothstep(0.,.5,y),.62));
  float sd=max(dot(rd,uSunDir),0.);
  float az=dot(normalize(rd.xz+1e-5),normalize(uSunDir.xz+1e-5));
  c+=uGlowCol*(pow(sd,6.)*.55+exp(-y*7.)*(.06+.94*smoothstep(-.35,1.,az))*.5);
  c+=vec3(.20,.10,.16)*uBelt*exp(-pow((y-.085)/.05,2.))*smoothstep(.3,-.6,az);
  c+=uSunCol*(smoothstep(.99985,.99996,sd)*30.+pow(sd,900.)*3.+pow(sd,60.)*.25);
  if(rd.y>.012){ vec2 cp=(uCam.xz+rd.xz*(9000.-uCam.y)/rd.y)/52000.+vec2(uTime*.0006,0.); vec4 cn=texture(uN,cp*vec2(1.,2.6)), cm=texture(uN,cp*5.3);
    float ci=smoothstep(.5,.82,cn.r*.75+cm.g*.25)*smoothstep(.012,.14,rd.y)*uCirrus;
    c=mix(c,uSkyHor*.55+uGlowCol*(.55+1.6*pow(sd,3.))+uAmb*.6+uMoonCol*2.,ci*.62); }
  if(uStars>0.01){
    vec3 d=rd*310.; vec3 id=floor(d), f=fract(d)-.5; float h=hash(id);
    float s=smoothstep(.22,0.,length(f))*step(.955,h)*(.3+3.*pow(hash(id+7.),6.));
    float tw=.75+.25*sin(uTime*3.+h*90.);
    float mw=texture(uN,vec2(atan(rd.z,rd.x)*.6,rd.y*1.3)).a; mw=smoothstep(.45,.8,mw)*smoothstep(.5,.0,abs(dot(rd,normalize(vec3(.5,.55,-.67)))));
    c+=uStars*(s*tw*vec3(.9,.95,1.1)*.3*smoothstep(0.,.12,rd.y)+mw*vec3(.045,.05,.075));
    float md=max(dot(rd,uMoonDir),0.); c+=uStars*uMoonCol*(smoothstep(.999955,.99998,md)*26.+pow(md,2600.)*1.2+pow(md,160.)*.12+pow(md,12.)*.03);
  }
  return c;
}
float shadow(vec3 p, vec3 l, float k){
  float res=1., t=14.;
  for(int i=0;i<30;i++){ vec3 q=p+l*t; float h=q.y-h0(q.xz); res=min(res,k*h/t); if(res<.004||q.y>5200.) break; t+=clamp(h,18.,520.); }
  return smoothstep(0.,1.,res);
}
// distance to a polyline of the lines texture: returns (distance, metres along)
vec2 sdLine(vec2 p, ivec2 rng){
  float bd=1e9, bu=0.; vec3 a=texelFetch(uL,ivec2(rng.x,0),0).xyz;
  for(int i=rng.x+1;i<rng.x+rng.y;i++){ vec3 b=texelFetch(uL,ivec2(i,0),0).xyz; vec2 ab=b.xy-a.xy; float tt=clamp(dot(p-a.xy,ab)/dot(ab,ab),0.,1.);
    float dd=length(p-a.xy-ab*tt); if(dd<bd){ bd=dd; bu=mix(a.z,b.z,tt); } a=b; }
  return vec2(bd,bu);
}
void main(){
  vec2 ndc=(vU*2.-1.)+uJit*2./uRes;
  vec3 rd=normalize(uFwd+uRight*ndc.x*uTan*uAspect+uUp*ndc.y*uTan), ro=uCam;
  float t=1., tp=0., tmax=60000.; bool hit=false;
  for(int i=0;i<200;i++){
    vec3 p=ro+rd*t; float hh=h0(p.xz); float h=p.y-hh;
    if(h<96.){ h=p.y-hd(p.xz); if(h<.0012*t){ hit=true; break; } }
    else h-=64.;
    tp=t; t+=max(h*.42,.6+t*.0016);
    if(t>tmax||(rd.y>0.&&p.y>5300.)) break;
  }
  vec3 col; float dist=tmax;
  vec3 sky=skyCol(rd);
  if(hit){
    for(int i=0;i<7;i++){ float tm=.5*(tp+t); vec3 p=ro+rd*tm; if(p.y-hd(p.xz)<0.) t=tm; else tp=tm; }
    dist=t; vec3 p=ro+rd*t;
    float e=max(1.2,t*.0013);
    vec3 n=normalize(vec3(hd(p.xz-vec2(e,0.))-hd(p.xz+vec2(e,0.)),2.*e,hd(p.xz-vec2(0.,e))-hd(p.xz+vec2(0.,e))));
    vec3 T=tx(p.xz); float vis=T.g, sl=T.b; vec4 n2=texture(uN,p.xz/263.), n3=texture(uN,p.xz/61.), n4=texture(uN,p.xz/13.7);
    vec3 M=texture(uM,(p.xz-uExt.xy)*uExt.zw).rgb; vec2 Bd=bld(p.xz); float isB=step(.03,Bd.r);
    float rk=.86*smoothstep(.80,.98,sl+(n3.r-.5)*.2+(n4.g-.5)*.42)*smoothstep(.16,.30,1.-n.y)*(1.-M.r)*(1.-isB);
    rk*=1.-.5*smoothstep(.5,.72,n4.b);                                   // snow caught on ledges
    float near=smoothstep(1500.,120.,t);
    vec3 ng=n;
    n=normalize(n+(vec3(n4.r-n4.g,0.,n4.b-n4.a)*.05*smoothstep(420.,40.,t))*(1.-rk)*(1.-.6*M.r)*(1.-isB)+vec3(n4.r-.5,0.,n4.a-.5)*.5*rk);
    vec3 snow=vec3(.90,.92,.96)*(.97+.05*(n2.b-.5));
    float strata=.5+.5*sin(p.y*.21+n2.g*11.);
    vec3 rock=mix(vec3(.10,.095,.10),vec3(.25,.22,.20),n2.g*.55+strata*.45)*(.6+.8*n3.r);
    vec3 alb=mix(snow,rock,rk);
    // groomed runs, the road and the village, from the repo's own map data
    float cord=.5+.5*sin(dot(p.xz,vec2(.8,.6))*2.6);
    alb=mix(alb,vec3(.92,.935,.97)*(1.-.04*cord*near),M.r*(.12+.5*near)*(1.-rk)); alb=mix(alb,vec3(.40,.41,.45),M.g*.5*(1.-isB));
    vec3 emis=vec3(1.,.8,.5)*M.g*step(.93,hash(vec3(floor(p.xz/34.),4.)))*uNight*.35*(1.-isB);
    if(isB>0.){
      float mx=max(max(bld(p.xz+vec2(3.2,0.)).r,bld(p.xz-vec2(3.2,0.)).r),max(bld(p.xz+vec2(0.,3.2)).r,bld(p.xz-vec2(0.,3.2)).r)); float wall=smoothstep(.5,2.,(mx-Bd.r)*40.); vec2 tg=normalize(vec2(-ng.z,ng.x)+1e-4); float cu=dot(p.xz,tg)/2.7, cv=p.y/3.1;
      float tone=fract(Bd.g*7.31); vec3 wc=mix(mix(vec3(.66,.60,.50),vec3(.36,.24,.16),step(.5,tone)),vec3(.5,.5,.52),step(.82,tone));
      float win=step(.24,fract(cv))*step(fract(cv),.74)*step(.2,fract(cu))*step(fract(cu),.72)*wall;
      float lit=step(.42,hash(vec3(floor(cu),floor(cv),floor(Bd.g*255.))));
      alb=mix(vec3(.93,.94,.97),wc,wall); alb=mix(alb,vec3(.05,.06,.08),win);
      emis+=vec3(1.,.66,.30)*win*lit*uNight*2.6; rk=wall;
    }
    emis+=vec3(1.,.72,.38)*M.b*step(.992,hash(vec3(floor(p.xz/7.),3.)))*uNight*1.2*(1.-isB);
    float snowiness=(1.-rk)*(1.-M.g*.6);
    float pix=t*uTan*2./uRes.y;
    // lines on the snow
    for(int k=0;k<uNL;k++){
      vec4 st=uLst[k]; if(st.x<=0.) continue;                      // st: x drawn metres, y kind (1 run, 2 lift, 3 glow band), z half width, w total length
      vec4 bb=uLbb[k]; float m=140.+pix*8.; if(p.x<bb.x-m||p.z<bb.y-m||p.x>bb.z+m||p.z>bb.w+m) continue;
      vec2 du=sdLine(p.xz,uLrng[k]); float d=du.x, u=du.y; vec3 lc=uLcol[k].rgb; float aa=max(pix*.8,.25);
      float w=max(st.z,pix*2.6);
      float on=smoothstep(st.x,st.x-max(12.,pix*3.),u);            // drawn part
      float head=exp(-pow((u-st.x)/max(40.,pix*10.),2.))*step(st.x,st.w-1.)*step(1.,st.x);
      if(st.y<1.5){                                                  // a new run, the approximate look: hollow line
        float ring=smoothstep(w+aa,w-aa,d)*smoothstep(w*.42-aa,w*.42+aa,d);
        float core=smoothstep(w*.42+aa,w*.42-aa,d);
        float glow=exp(-d/(w*2.6))*.55;
        alb=mix(alb,lc*.5,ring*on*.92); alb=mix(alb,vec3(.97),core*on*.75);
        emis+=lc*(ring*1.25+glow*.5)*on*uLcol[k].a + vec3(.8,.9,1.)*head*exp(-d/(w*1.6))*5.;
      } else if(st.y<2.5){                                           // a new lift, the approximate look: hollow cable with ticks
        float ring=smoothstep(w+aa,w-aa,d)*smoothstep(w*.5-aa,w*.5+aa,d);
        float tick=smoothstep(w*2.3+aa,w*2.3-aa,d)*smoothstep(3.+aa,3.-aa,abs(mod(u,st.w/max(2.,floor(st.w/95.)))-1.5)-1.5+3.);
        float endp=min(length(p.xz-texelFetch(uL,ivec2(uLrng[k].x,0),0).xy),length(p.xz-texelFetch(uL,ivec2(uLrng[k].x+uLrng[k].y-1,0),0).xy));
        float stn=smoothstep(w*3.+aa,w*3.-aa,endp)*smoothstep(w*1.6-aa,w*1.6+aa,endp);
        float m2=max(max(ring,tick*.9)*on,stn*step(1.,st.x));
        alb=mix(alb,lc*.45,m2*.9);
        emis+=lc*(m2*1.3+exp(-d/(w*3.))*.3*on)*uLcol[k].a + vec3(1.,.9,.7)*head*exp(-d/(w*1.6))*4.;
      } else {                                                       // light spill band (snowmaking: fresh bright corduroy)
        float band=smoothstep(st.z+18.,st.z-10.,d)*on;
        float cord=.5+.5*sin(d*1.9);
        alb=mix(alb,vec3(.985,.99,1.)*(.93+.07*cord),band*snowiness);
        emis+=lc*band*uLcol[k].a*(.55+.45*n3.g)*snowiness + lc*head*exp(-d/38.)*.16;
      }
    }
    float nd=dot(n,uSunDir), ndl=mix(max(nd,0.),clamp((nd+.16)/1.16,0.,1.),snowiness*.7); vec3 ps=vec3(p.x,p.y+2.5+.002*t,p.z);
    float sh=(ndl>0.&&uSunCol.r+uSunCol.b>.002)?shadow(ps,uSunDir,uShK):0.;
    float ndm=max(dot(n,uMoonDir),0.); float shm=(ndm>0.&&uMoonCol.b>.002)?shadow(ps,uMoonDir,14.):0.;
    vec3 Ld=uSunCol*ndl*sh+uMoonCol*ndm*shm;
    vec3 La=uAmb*(.2+.8*vis)*(.5+.5*n.y);
    vec3 Lb=(uSunCol*.5+uMoonCol)*.13*(1.-vis)*(.5+.5*n.y)+uSunCol*.06*clamp(.5-.5*dot(normalize(n.xz+1e-4),normalize(uSunDir.xz)),0.,1.);
    col=alb*(Ld+La+Lb);
    // the lamps of the night slope: real point lights on the snow
    if(uNLamp>0&&p.x>uLampBB.x&&p.z>uLampBB.y&&p.x<uLampBB.z&&p.z<uLampBB.w){
      vec3 acc=vec3(0.);
      for(int k=0;k<uNLamp;k++){ vec4 L=uLamp[k]; if(L.w<=0.) continue; vec3 lp=L.xyz; vec3 dl=lp-p; float r2=dot(dl,dl);
        float nl=max(dot(n,dl)/sqrt(r2),0.); acc+=L.w*nl*1500./(r2+90.)*smoothstep(260.,60.,sqrt(r2)); }
      col+=alb*uLampCol*acc;
    }
    // snow sheen and sparkle
    vec3 hv=normalize(uSunDir-rd); float sp=pow(max(dot(n,hv),0.),48.)*.10*sh;
    float gl=step(.985,hash(floor(p*3.)))*pow(max(dot(n,hv),0.),5.)*smoothstep(260.,20.,t)*sh;
    col+=uSunCol*(sp+gl*.7)*snowiness;
    hv=normalize(uMoonDir-rd); col+=uMoonCol*pow(max(dot(n,hv),0.),30.)*.6*shm*snowiness;
    col+=emis;
    // haze: analytic height fog, with the sun's glow in it
    float b=1./1300.; float od=uFogDen*exp(-(ro.y-1500.)*b)*(1.-exp(-rd.y*t*b))/(rd.y*b+sign(rd.y+1e-6)*1e-5);
    float fa=1.-exp(-max(od,0.)); float sd=max(dot(rd,uSunDir),0.);
    vec3 fc=uFogCol+uGlowCol*pow(sd,5.)*.6+uSunCol*pow(sd,40.)*.08;
    col=mix(col,fc,fa); col=mix(col,sky,smoothstep(26000.,45000.,t));
  } else col=sky;
  // the sea of cloud in the valleys: a second soft surface under uCloud
  if(uCloud>0.&&rd.y<0.){
    float tc=(uCloud+190.-ro.y)/rd.y; 
    if(tc>0.&&tc<dist){ float te=min(dist,(uCloud-260.-ro.y)/rd.y), ts=(te-tc)/14., tt=tc; bool ch=false;
      for(int i=0;i<14;i++){ vec3 q=ro+rd*tt; if(q.y<cloudTop(q.xz)){ ch=true; break; } tt+=ts; }
      if(ch){ for(int i=0;i<4;i++){ ts*=.5; vec3 q=ro+rd*(tt-ts); if(q.y<cloudTop(q.xz)) tt-=ts; }
        vec3 q=ro+rd*tt; float ec=140.; vec3 cn=normalize(vec3(cloudTop(q.xz-vec2(ec,0.))-cloudTop(q.xz+vec2(ec,0.)),2.*ec*.55,cloudTop(q.xz-vec2(0.,ec))-cloudTop(q.xz+vec2(0.,ec))));
        float thick=dist>=tmax-1.?1.:1.-exp(-(dist-tt)*abs(rd.y)/70.-(dist-tt)/900.);
        vec3 cl=vec3(.9,.92,.96)*(uSunCol*(.25+.75*pow(max(dot(cn,uSunDir)*.6+.4,0.),1.5))*.55+uMoonCol*(.4+.6*max(dot(cn,uMoonDir),0.))*1.2+uAmb*(.7+.3*cn.y)*1.15);
        float sd2=max(dot(rd,uSunDir),0.); cl+=uGlowCol*pow(sd2,4.)*.25;
        float b=1./1300.; float od=uFogDen*exp(-(ro.y-1500.)*b)*(1.-exp(-rd.y*tt*b))/(rd.y*b-1e-5); float fa=1.-exp(-max(od,0.));
        cl=mix(cl,uFogCol+uGlowCol*pow(sd2,5.)*.6,fa); cl=mix(cl,sky,smoothstep(26000.,45000.,tt));
        col=mix(col,cl,thick); dist=mix(dist,tt,step(.5,thick)); } } }
  oC=vec4(col,dist);
}`;

const FS_SPR = `#version 300 es
precision highp float; in vec4 vC; in float vD, vK; out vec4 oC; uniform sampler2D uS; uniform vec2 uRes;
void main(){
  vec2 q=gl_PointCoord*2.-1.; float r=length(q);
  float sd=texture(uS,gl_FragCoord.xy/uRes).a; float vis=smoothstep(-0.015,0.012,(sd-vD)/vD+ (vK>1.5?0.02:0.));
  float a;
  if(vK<.5) a=exp(-r*r*7.)+.25*exp(-r*2.6);                               // a light: core and halo
  else if(vK<1.5) a=exp(-r*r*3.2);                                        // soft particle
  else { a=exp(-r*r*60.)*2.4+.35*exp(-r*r*7.)+.12*exp(-r*2.4); } // lamp head and its halo
  a*=smoothstep(1.,.7,r);
  oC=vec4(vC.rgb*vC.a*a*vis,0.);
}`;
const VS_SPR = `#version 300 es
in vec4 aPos; in vec4 aCol; in float aKind; out vec4 vC; out float vD, vK;
uniform vec3 uCam, uFwd, uRight, uUp; uniform float uTan, uAspect; uniform vec2 uRes, uJit;
void main(){
  vec3 d=aPos.xyz-uCam; float z=dot(d,uFwd); vec2 s=vec2(dot(d,uRight)/(z*uTan*uAspect),dot(d,uUp)/(z*uTan))-uJit*2./uRes;
  float px=aPos.w/(max(z,1.)*uTan)*uRes.y*.5;            // world radius to pixels
  float mn=aKind>.5&&aKind<1.5?1.2:3.; float fade=clamp(px/mn,0.,1.)*(aKind>.5&&aKind<1.5?smoothstep(25.,110.,z):1.); px=max(px,mn);
  gl_Position=vec4(s,z>1.?0.:2.,1.); gl_PointSize=min(px*2.,420.);
  vC=vec4(aCol.rgb,aCol.a*fade*fade); vD=length(d); vK=aKind;
}`;

const VS_OV = `#version 300 es
in vec3 aA, aB, aP; in vec4 aCol; out vec4 vC; out float vD;
uniform vec3 uCam, uFwd, uRight, uUp; uniform float uTan, uAspect; uniform vec2 uRes, uJit;
void main(){
  vec3 a=aA-uCam, b=aB-uCam; float za=dot(a,uFwd), zb=dot(b,uFwd); const float NEAR=2.;
  if(za<NEAR&&zb<NEAR){ gl_Position=vec4(2.,2.,2.,1.); return; }
  if(za<NEAR){ a=mix(a,b,(NEAR-za)/(zb-za)); za=NEAR; } if(zb<NEAR){ b=mix(b,a,(NEAR-zb)/(za-zb)); zb=NEAR; }
  vec2 pa=vec2(dot(a,uRight)/(za*uTan*uAspect),dot(a,uUp)/(za*uTan))*uRes*.5, pb=vec2(dot(b,uRight)/(zb*uTan*uAspect),dot(b,uUp)/(zb*uTan))*uRes*.5;
  vec2 d=pb-pa; float l=length(d); d=l>1e-4?d/l:vec2(1.,0.); vec2 nr=vec2(-d.y,d.x);
  float z=mix(za,zb,aP.x), hw=aP.z/(z*uTan)*uRes.y*.5, f=clamp(hw/.55,0.,1.); hw=max(hw,.55);
  vec2 px=mix(pa,pb,aP.x)+nr*aP.y*hw;
  gl_Position=vec4(px/(uRes*.5)-uJit*2./uRes,0.,1.); vC=vec4(aCol.rgb,aCol.a*f); vD=length(mix(a,b,aP.x));
}`;
const FS_OV = `#version 300 es
precision highp float; in vec4 vC; in float vD; out vec4 oC; uniform sampler2D uS; uniform vec2 uRes; uniform vec3 uLight, uFogCol; uniform float uFogK;
void main(){ float sd=texture(uS,gl_FragCoord.xy/uRes).a; if(vD>sd*1.003+1.5) discard;
  vec3 c=mix(vC.rgb*uLight,uFogCol,1.-exp(-vD*uFogK)); oC=vec4(c*vC.a,vC.a); }`;
const FS_COPY = `#version 300 es
precision highp float; in vec2 vU; out vec4 oC; uniform sampler2D uA, uB, uC; uniform float uW;
void main(){ vec4 o=texture(uC,vU); oC=vec4((texture(uA,vU).rgb*(1.-o.a)+o.rgb+texture(uB,vU).rgb)*uW,1.); }`;
const FS_DOWN = `#version 300 es
precision highp float; in vec2 vU; out vec4 oC; uniform sampler2D uA; uniform vec2 uPx; uniform float uThr;
void main(){ vec3 c=vec3(0.); for(int y=-1;y<=1;y++) for(int x=-1;x<=1;x++){ vec3 s=texture(uA,vU+vec2(x,y)*uPx*1.2).rgb; c+=s*(x==0&&y==0?4.:(x==0||y==0?2.:1.)); }
  c/=16.; if(uThr>0.){ float l=max(c.r,max(c.g,c.b)); c*=smoothstep(uThr*.6,uThr*1.6,l); } oC=vec4(c,1.); }`;
const FS_POST = `#version 300 es
precision highp float; in vec2 vU; out vec4 oC; uniform sampler2D uA, uB1, uB2, uB3, uB4; uniform float uExp, uVig, uSat, uBloom; uniform vec3 uTint; uniform vec2 uRes;
vec3 aces(vec3 x){ return clamp((x*(2.51*x+.03))/(x*(2.43*x+.59)+.14),0.,1.); }
float hash(vec2 p){ return fract(sin(dot(p,vec2(12.9898,78.233)))*43758.5453); }
void main(){
  vec3 c=texture(uA,vU).rgb;
  vec3 b=texture(uB1,vU).rgb*.5+texture(uB2,vU).rgb*.7+texture(uB3,vU).rgb*.8+texture(uB4,vU).rgb*.9;
  c+=b*uBloom; c*=uExp*uTint;
  vec2 q=vU-.5; c*=1.-uVig*dot(q,q)*1.6;
  c=aces(c); float l=dot(c,vec3(.2126,.7152,.0722)); c=mix(vec3(l),c,uSat);
  c=pow(c,vec3(1./2.2)); c=mix(c,c*c*(3.-2.*c),.34); c+=(hash(gl_FragCoord.xy)-.5)/255.;
  oC=vec4(c,1.);
}`;

F.Renderer = function (canvas, terrain, noise) {
  const gl = canvas.getContext('webgl2', { antialias: false, preserveDrawingBuffer: true, alpha: false });
  if (!gl) throw new Error('no webgl2');
  const exts = ['EXT_color_buffer_float', 'OES_texture_float_linear', 'EXT_float_blend'].map(e => [e, !!gl.getExtension(e)]);
  this.info = { exts, renderer: gl.getParameter(gl.RENDERER) };
  const W = canvas.width, H = canvas.height;
  const sh = (type, src) => { const s = gl.createShader(type); gl.shaderSource(s, src); gl.compileShader(s); if (!gl.getShaderParameter(s, gl.COMPILE_STATUS)) throw new Error(gl.getShaderInfoLog(s) + '\n' + src.split('\n').map((l, i) => (i + 1) + ': ' + l).join('\n').slice(0, 0)); return s; };
  const prog = (vs, fs) => { const p = gl.createProgram(); gl.attachShader(p, sh(gl.VERTEX_SHADER, vs)); gl.attachShader(p, sh(gl.FRAGMENT_SHADER, fs)); gl.linkProgram(p); if (!gl.getProgramParameter(p, gl.LINK_STATUS)) throw new Error(gl.getProgramInfoLog(p));
    const u = {}; const n = gl.getProgramParameter(p, gl.ACTIVE_UNIFORMS); for (let i = 0; i < n; i++) { const a = gl.getActiveUniform(p, i); u[a.name.replace(/\[0\]$/, '')] = gl.getUniformLocation(p, a.name); } return { p, u }; };
  const P = { scene: prog(VS, FS_SCENE), spr: prog(VS_SPR, FS_SPR), ov: prog(VS_OV, FS_OV), copy: prog(VS, FS_COPY), down: prog(VS, FS_DOWN), post: prog(VS, FS_POST) };
  const quad = gl.createVertexArray(); gl.bindVertexArray(quad); const qb = gl.createBuffer(); gl.bindBuffer(gl.ARRAY_BUFFER, qb); gl.bufferData(gl.ARRAY_BUFFER, new Float32Array([-1, -1, 3, -1, -1, 3]), gl.STATIC_DRAW);
  gl.enableVertexAttribArray(0); gl.vertexAttribPointer(0, 2, gl.FLOAT, false, 0, 0);
  for (const k in P) gl.bindAttribLocation(P[k].p, 0, 'aP');
  const tex = (w, h, ifmt, fmt, type, data, filt, wrap) => { const t = gl.createTexture(); gl.bindTexture(gl.TEXTURE_2D, t); gl.texImage2D(gl.TEXTURE_2D, 0, ifmt, w, h, 0, fmt, type, data);
    gl.texParameteri(gl.TEXTURE_2D, gl.TEXTURE_MIN_FILTER, filt); gl.texParameteri(gl.TEXTURE_2D, gl.TEXTURE_MAG_FILTER, filt === gl.NEAREST ? gl.NEAREST : gl.LINEAR);
    gl.texParameteri(gl.TEXTURE_2D, gl.TEXTURE_WRAP_S, wrap); gl.texParameteri(gl.TEXTURE_2D, gl.TEXTURE_WRAP_T, wrap); return t; };
  const tH = tex(terrain.W, terrain.H, gl.RGBA32F, gl.RGBA, gl.FLOAT, terrain.data, gl.LINEAR, gl.CLAMP_TO_EDGE);
  const tN = tex(512, 512, gl.RGBA8, gl.RGBA, gl.UNSIGNED_BYTE, noise, gl.LINEAR_MIPMAP_LINEAR, gl.REPEAT); gl.generateMipmap(gl.TEXTURE_2D);
  const tM = tex(2048, 2048, gl.RGBA8, gl.RGBA, gl.UNSIGNED_BYTE, null, gl.LINEAR, gl.CLAMP_TO_EDGE);
  this.setMask = cv => { gl.bindTexture(gl.TEXTURE_2D, tM); gl.pixelStorei(gl.UNPACK_FLIP_Y_WEBGL, false); gl.texImage2D(gl.TEXTURE_2D, 0, gl.RGBA8, gl.RGBA, gl.UNSIGNED_BYTE, cv); };
  const tB = tex(2048, 2048, gl.RGBA8, gl.RGBA, gl.UNSIGNED_BYTE, null, gl.LINEAR, gl.CLAMP_TO_EDGE); let bext = [0, 0, 1, 1];
  this.setBuildings = (cv, x0, z0, size) => { gl.bindTexture(gl.TEXTURE_2D, tB); gl.pixelStorei(gl.UNPACK_FLIP_Y_WEBGL, false); gl.texImage2D(gl.TEXTURE_2D, 0, gl.RGBA8, gl.RGBA, gl.UNSIGNED_BYTE, cv); bext = [x0, z0, 1 / size, 1 / size]; };
  const tL = tex(1024, 1, gl.RGBA32F, gl.RGBA, gl.FLOAT, null, gl.NEAREST, gl.CLAMP_TO_EDGE);
  const fbo = (w, h) => { const t = tex(w, h, gl.RGBA16F, gl.RGBA, gl.HALF_FLOAT, null, gl.LINEAR, gl.CLAMP_TO_EDGE); const f = gl.createFramebuffer(); gl.bindFramebuffer(gl.FRAMEBUFFER, f); gl.framebufferTexture2D(gl.FRAMEBUFFER, gl.COLOR_ATTACHMENT0, gl.TEXTURE_2D, t, 0);
    if (gl.checkFramebufferStatus(gl.FRAMEBUFFER) !== gl.FRAMEBUFFER_COMPLETE) throw new Error('fbo'); return { f, t, w, h }; };
  // the scene target keeps distance in alpha: needs full float
  const sceneT = tex(W, H, gl.RGBA32F, gl.RGBA, gl.FLOAT, null, gl.NEAREST, gl.CLAMP_TO_EDGE); const sceneF = gl.createFramebuffer(); gl.bindFramebuffer(gl.FRAMEBUFFER, sceneF); gl.framebufferTexture2D(gl.FRAMEBUFFER, gl.COLOR_ATTACHMENT0, gl.TEXTURE_2D, sceneT, 0);
  const sprF = fbo(W, H), ovF = fbo(W, H), accF = fbo(W, H), B = [fbo(W >> 1, H >> 1), fbo(W >> 2, H >> 2), fbo(W >> 3, H >> 3), fbo(W >> 4, H >> 4), fbo(W >> 5, H >> 5)];
  // lines
  const lines = []; let lcur = 0; const lbuf = new Float32Array(1024 * 4);
  this.addLine = (pts, kind, halfW, col) => { let cum = 0; const start = lcur; let bb = [1e9, 1e9, -1e9, -1e9];
    pts.forEach((p, i) => { if (i) cum += Math.hypot(p[0] - pts[i - 1][0], p[1] - pts[i - 1][1]); lbuf.set([p[0], p[1], cum, 0], lcur * 4); lcur++; bb = [Math.min(bb[0], p[0]), Math.min(bb[1], p[1]), Math.max(bb[2], p[0]), Math.max(bb[3], p[1])]; });
    lines.push({ start, n: pts.length, bb, len: cum, kind, halfW, col, drawn: 0, gain: 1 });
    gl.bindTexture(gl.TEXTURE_2D, tL); gl.texSubImage2D(gl.TEXTURE_2D, 0, 0, 0, 1024, 1, gl.RGBA, gl.FLOAT, lbuf); return lines[lines.length - 1]; };
  // sprites
  const sprVao = gl.createVertexArray(), sprBuf = gl.createBuffer(); gl.bindVertexArray(sprVao); gl.bindBuffer(gl.ARRAY_BUFFER, sprBuf);
  const aPos = gl.getAttribLocation(P.spr.p, 'aPos'), aCol = gl.getAttribLocation(P.spr.p, 'aCol'), aKind = gl.getAttribLocation(P.spr.p, 'aKind');
  gl.enableVertexAttribArray(aPos); gl.vertexAttribPointer(aPos, 4, gl.FLOAT, false, 36, 0); gl.enableVertexAttribArray(aCol); gl.vertexAttribPointer(aCol, 4, gl.FLOAT, false, 36, 16); gl.enableVertexAttribArray(aKind); gl.vertexAttribPointer(aKind, 1, gl.FLOAT, false, 36, 32);
  const ovVao = gl.createVertexArray(), ovBuf = gl.createBuffer(); gl.bindVertexArray(ovVao); gl.bindBuffer(gl.ARRAY_BUFFER, ovBuf);
  ['aA', 'aB', 'aP', 'aCol'].forEach((nm, i) => { const l = gl.getAttribLocation(P.ov.p, nm); gl.enableVertexAttribArray(l); gl.vertexAttribPointer(l, i === 3 ? 4 : 3, gl.FLOAT, false, 52, i * 12); });

  const set = (p, S) => { const u = p.u;
    gl.uniform3fv(u.uCam, S.cam); gl.uniform3fv(u.uFwd, S.fwd); gl.uniform3fv(u.uRight, S.right); gl.uniform3fv(u.uUp, S.up);
    gl.uniform1f(u.uTan, S.tan); gl.uniform1f(u.uAspect, W / H); gl.uniform2f(u.uRes, W, H); gl.uniform2fv(u.uJit, S.jit); };
  const pass = (p, target, w, h) => { gl.bindFramebuffer(gl.FRAMEBUFFER, target); gl.viewport(0, 0, w, h); gl.useProgram(p.p); gl.bindVertexArray(quad); };
  const bind = (unit, t, loc) => { gl.activeTexture(gl.TEXTURE0 + unit); gl.bindTexture(gl.TEXTURE_2D, t); gl.uniform1i(loc, unit); };

  // one finished frame from sub-frame states (camera, light, lines, lamps, sprites)
  this.render = (subs, post) => {
    gl.disable(gl.DEPTH_TEST);
    subs.forEach((S, si) => {
      const E = S.env, p = P.scene, u = p.u; pass(p, sceneF, W, H); gl.disable(gl.BLEND); set(p, S);
      bind(0, tH, u.uH); bind(1, tN, u.uN); bind(2, tL, u.uL); bind(3, tM, u.uM); bind(4, tB, u.uB); gl.uniform4fv(u.uBext, bext); gl.uniform1f(u.uShK, E.shk || 24); gl.uniform1f(u.uBelt, E.belt || 0); gl.uniform1f(u.uNight, E.night);
      gl.uniform4f(u.uExt, terrain.x0, terrain.y0, 1 / (terrain.x1 - terrain.x0), 1 / (terrain.y1 - terrain.y0)); gl.uniform1f(u.uTime, S.time);
      for (const k of ['uSunDir', 'uSunCol', 'uMoonDir', 'uMoonCol', 'uSkyZen', 'uSkyHor', 'uAmb', 'uFogCol', 'uGlowCol', 'uLampCol']) gl.uniform3fv(u[k], E[k]);
      gl.uniform1f(u.uFogDen, E.fog); gl.uniform1f(u.uStars, E.stars); gl.uniform1f(u.uCloud, E.cloud); gl.uniform1f(u.uCirrus, E.cirrus);
      gl.uniform1i(u.uNL, lines.length);
      lines.forEach((L, i) => { gl.uniform2i(gl.getUniformLocation(p.p, `uLrng[${i}]`), L.start, L.n); gl.uniform4fv(gl.getUniformLocation(p.p, `uLbb[${i}]`), L.bb);
        gl.uniform4f(gl.getUniformLocation(p.p, `uLst[${i}]`), (S.lines && S.lines[i] ? S.lines[i].drawn : 0), L.kind, L.halfW, L.len);
        gl.uniform4f(gl.getUniformLocation(p.p, `uLcol[${i}]`), L.col[0], L.col[1], L.col[2], S.lines && S.lines[i] ? S.lines[i].gain : 0); });
      const lamps = S.lamps || []; gl.uniform1i(u.uNLamp, lamps.length); let bb = [1e9, 1e9, -1e9, -1e9];
      lamps.forEach((L, i) => { gl.uniform4f(gl.getUniformLocation(p.p, `uLamp[${i}]`), L[0], L[3], L[1], L[2]); bb = [Math.min(bb[0], L[0] - 280), Math.min(bb[1], L[1] - 280), Math.max(bb[2], L[0] + 280), Math.max(bb[3], L[1] + 280)]; });
      gl.uniform4fv(u.uLampBB, bb);
      gl.drawArrays(gl.TRIANGLES, 0, 3);
      // sprites
      gl.bindFramebuffer(gl.FRAMEBUFFER, sprF.f); gl.viewport(0, 0, W, H); gl.clearColor(0, 0, 0, 0); gl.clear(gl.COLOR_BUFFER_BIT);
      const sp = S.sprites; if (sp && sp.n) { gl.useProgram(P.spr.p); set(P.spr, S); bind(0, sceneT, P.spr.u.uS); gl.bindVertexArray(sprVao); gl.bindBuffer(gl.ARRAY_BUFFER, sprBuf); gl.bufferData(gl.ARRAY_BUFFER, sp.data.subarray(0, sp.n * 9), gl.DYNAMIC_DRAW);
        gl.enable(gl.BLEND); gl.blendFunc(gl.ONE, gl.ONE); gl.drawArrays(gl.POINTS, 0, sp.n); }
      // thin geometry: segments as screen-space quads, tested against the marched distance
      gl.bindFramebuffer(gl.FRAMEBUFFER, ovF.f); gl.viewport(0, 0, W, H); gl.clearColor(0, 0, 0, 0); gl.clear(gl.COLOR_BUFFER_BIT);
      const og = S.segs; if (og && og.n) { const q = P.ov; gl.useProgram(q.p); set(q, S); bind(0, sceneT, q.u.uS); gl.uniform3fv(q.u.uLight, S.ovLight); gl.uniform3fv(q.u.uFogCol, E.uFogCol); gl.uniform1f(q.u.uFogK, E.fog * 1.6);
        gl.bindVertexArray(ovVao); gl.bindBuffer(gl.ARRAY_BUFFER, ovBuf); gl.bufferData(gl.ARRAY_BUFFER, og.data.subarray(0, og.n * 13), gl.DYNAMIC_DRAW);
        gl.enable(gl.BLEND); gl.blendFunc(gl.ONE, gl.ONE_MINUS_SRC_ALPHA); gl.drawArrays(gl.TRIANGLES, 0, og.n); }
      // accumulate
      pass(P.copy, accF.f, W, H); if (si === 0) { gl.disable(gl.BLEND); } else { gl.enable(gl.BLEND); gl.blendFunc(gl.ONE, gl.ONE); }
      bind(0, sceneT, P.copy.u.uA); bind(1, sprF.t, P.copy.u.uB); bind(2, ovF.t, P.copy.u.uC); gl.uniform1f(P.copy.u.uW, 1 / subs.length); gl.drawArrays(gl.TRIANGLES, 0, 3);
    });
    gl.disable(gl.BLEND);
    let src = accF; B.forEach((b, i) => { pass(P.down, b.f, b.w, b.h); bind(0, src.t, P.down.u.uA); gl.uniform2f(P.down.u.uPx, 1 / src.w, 1 / src.h); gl.uniform1f(P.down.u.uThr, i === 0 ? post.thr : 0); gl.drawArrays(gl.TRIANGLES, 0, 3); src = b; });
    pass(P.post, null, W, H); const u = P.post.u; bind(0, accF.t, u.uA); bind(1, B[1].t, u.uB1); bind(2, B[2].t, u.uB2); bind(3, B[3].t, u.uB3); bind(4, B[4].t, u.uB4);
    gl.uniform1f(u.uExp, post.exp); gl.uniform1f(u.uVig, post.vig); gl.uniform1f(u.uSat, post.sat); gl.uniform1f(u.uBloom, post.bloom); gl.uniform3fv(u.uTint, post.tint); gl.uniform2f(u.uRes, W, H);
    gl.drawArrays(gl.TRIANGLES, 0, 3); gl.finish();
  };
  this.lines = lines; this.lbuf = lbuf;
};
})();
