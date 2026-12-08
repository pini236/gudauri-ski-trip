/* Sound and haptics of the prototype. Follows design/games-yaniv/SOUND-HAPTICS-PRINCIPLES.md:
   the family's materials (paper, wood, the route's wooden tokens, voice and horn), one key (D major pentatonic), three sizes (touch, move, moment).
   Everything is synthesised in the browser: it proves timing, size and meaning, not material. */
const Snd=(()=>{
 let ac=null,out=null,duck=null,nbuf=null,on=true;const log=[];
 const N={D3:146.83,A3:220,D4:293.66,A4:440,D5:587.33,Fs5:739.99,A5:880,B5:987.77,D6:1174.66,E6:1318.51,Fs6:1479.98,A6:1760};
 const LADDER=[N.A5,N.B5,N.D6,N.E6,N.Fs6,N.A6];
 function ctx(){
  if(!ac){const C=window.AudioContext||window.webkitAudioContext;if(!C)return null;ac=new C();
   out=ac.createDynamicsCompressor();out.threshold.value=-10;out.ratio.value=5;out.connect(ac.destination);
   duck=ac.createGain();duck.connect(out);
   nbuf=ac.createBuffer(1,ac.sampleRate,ac.sampleRate);const d=nbuf.getChannelData(0);for(let i=0;i<d.length;i++)d[i]=Math.random()*2-1}
  if(ac.state==='suspended')ac.resume();return ac}
 function env(g,t,a,d,p){g.gain.setValueAtTime(.0001,t);g.gain.exponentialRampToValueAtTime(p,t+a);g.gain.exponentialRampToValueAtTime(.0001,t+a+d)}
 function tone(f,o={}){const c=ctx();if(!c)return;const t=c.currentTime+(o.t||0),os=c.createOscillator(),g=c.createGain();os.type=o.type||'sine';
  os.frequency.setValueAtTime(f*(o.vary?1+(Math.random()-.5)*.06:1),t);if(o.to)os.frequency.exponentialRampToValueAtTime(o.to,t+(o.d||.2));
  env(g,t,o.a||.004,o.d||.2,o.p||.3);os.connect(g);g.connect(o.moment?out:duck);os.start(t);os.stop(t+(o.a||.004)+(o.d||.2)+.05)}
 function noise(o={}){const c=ctx();if(!c)return;const t=c.currentTime+(o.t||0),s=c.createBufferSource(),f=c.createBiquadFilter(),g=c.createGain();s.buffer=nbuf;s.loop=true;
  f.type=o.type||'bandpass';f.frequency.setValueAtTime(o.f||1000,t);if(o.to)f.frequency.exponentialRampToValueAtTime(o.to,t+(o.d||.1));f.Q.value=o.q||1;
  env(g,t,o.a||.002,o.d||.1,o.p||.3);s.connect(f);f.connect(g);g.connect(o.moment?out:duck);s.start(t,Math.random()*.5);s.stop(t+(o.a||.002)+(o.d||.1)+.05)}
 const bell=(f,o={})=>{tone(f,{d:o.d||.5,p:o.p||.22,t:o.t,moment:o.moment});tone(f*2.76,{d:(o.d||.5)*.45,p:(o.p||.22)*.32,t:o.t,moment:o.moment});tone(f*5.4,{d:.08,p:(o.p||.22)*.16,t:o.t,moment:o.moment})};
 const wood=(o={})=>{noise({f:o.f||520,q:3,d:o.d||.05,p:o.p||.5,t:o.t,moment:o.moment});tone(o.low||170,{to:(o.low||170)*.62,d:.07,p:(o.p||.5)*.7,t:o.t,moment:o.moment})};
 const drum=(o={})=>{tone(150,{to:48,d:.34,p:o.p||.8,t:o.t,moment:true});noise({type:'lowpass',f:900,d:.1,p:(o.p||.8)*.5,t:o.t,moment:true})};
 function moment(len){if(!ac)return;const t=ac.currentTime;duck.gain.cancelScheduledValues(t);duck.gain.setTargetAtTime(.25,t,.02);duck.gain.setTargetAtTime(1,t+len,.08)}
 function horn(t0,len){const c=ctx();if(!c)return;const t=c.currentTime+t0,g=c.createGain(),lp=c.createBiquadFilter();lp.type='lowpass';lp.frequency.value=1100;lp.Q.value=.8;
  g.gain.setValueAtTime(.0001,t);g.gain.exponentialRampToValueAtTime(.34,t+.05);g.gain.setValueAtTime(.34,t+len-.2);g.gain.exponentialRampToValueAtTime(.0001,t+len);
  [N.D3,N.D3*1.006,N.A3,N.A3*.994,N.D4].forEach((f,i)=>{const o=c.createOscillator();o.type=i<4?'sawtooth':'square';o.frequency.value=f;const og=c.createGain();og.gain.value=i<4?.5:.12;o.connect(og);og.connect(lp);o.start(t);o.stop(t+len+.05)});
  lp.connect(g);g.connect(out)}
 const E={
  tap(){noise({f:2600,q:.9,d:.028,p:.09})},
  paper(){noise({f:1700,to:3400,q:.8,d:.09,p:.12})},
  whoosh(){noise({f:320,to:1900,q:1.2,a:.12,d:.3,p:.22})},
  count(n){wood({f:700,low:N.D4/2,p:.4});tone(n?N.D4:N.D5,{d:n?.09:.4,p:n?.16:.3,type:'triangle'})},
  ok(streak){wood({p:.42});bell(LADDER[Math.min(streak,LADDER.length)-1]||N.A5,{d:.42,p:.2,t:.012})},
  streak(){bell(N.D6,{d:.7,p:.12,t:.09});bell(N.A6,{d:.7,p:.09,t:.17})},
  skip(cost){noise({type:'lowpass',f:520,d:.15,p:.3});wood({f:300,low:105,p:.3});if(cost)wood({f:280,low:95,p:.3,t:.09})},
  tick(left){const loud=left<=3;wood({f:1250,low:N.A4,d:.04,p:loud?.5:.28});tone(N.A4,{d:.05,p:loud?.2:.1,type:'triangle'})},
  buzzer(){moment(1.7);horn(0,1.15);drum({t:1.1});tone(N.D3,{to:55,d:.6,p:.4,t:1.1,type:'triangle',moment:true});noise({f:600,to:160,q:1,d:.5,p:.14,t:1.1,moment:true})},
  pick(){wood({f:620,low:190,p:.36});bell(N.D5,{d:.4,p:.16,t:.01})},
  toggle(){wood({f:780,low:220,p:.22,d:.03})},
  run(len){const c=ctx();if(!c)return;const t=c.currentTime,o=c.createOscillator(),lp=c.createBiquadFilter(),g=c.createGain(),lf=c.createOscillator(),lg=c.createGain();o.type='sawtooth';o.frequency.value=58;lp.type='lowpass';lp.frequency.value=340;
   lf.frequency.value=13;lg.gain.value=.05;lf.connect(lg);lg.connect(g.gain);g.gain.setValueAtTime(.0001,t);g.gain.exponentialRampToValueAtTime(.2,t+.12);g.gain.setValueAtTime(.2,t+len-.1);g.gain.exponentialRampToValueAtTime(.0001,t+len+.08);
   o.connect(lp);lp.connect(g);g.connect(duck);o.start(t);lf.start(t);o.stop(t+len+.2);lf.stop(t+len+.2);noise({f:900,q:7,a:.1,d:len,p:.035})},
  step(i){wood({f:760+((i*5)%9)*22,low:210+((i*5)%9)*7,p:.3,d:.035})},
  arrive(){moment(.5);wood({f:420,low:120,p:.7,d:.08,moment:true});drum({p:.5,t:.01})},
  punch(){noise({f:3100,q:4,d:.03,p:.22});tone(1900,{d:.025,p:.1,type:'square'});wood({f:900,low:260,p:.18,d:.03,t:.012})},
  rip(){noise({f:3200,to:700,q:1.4,d:.26,p:.3,moment:true})},
  burst(){noise({type:'lowpass',f:700,d:.3,p:.5,moment:true});tone(120,{to:50,d:.25,p:.5,moment:true})},
  clunk(){noise({f:700,q:2,d:.08,p:.4});tone(110,{to:70,d:.16,p:.4})},
  station(){E.clunk();bell(N.D5,{d:1.3,p:.2,t:.05});bell(N.Fs5,{d:1.3,p:.16,t:.2})},
  box(){wood({f:900,low:260,p:.3,d:.03});noise({f:2200,q:2,d:.03,p:.12})},
  wbox(){noise({type:'highpass',f:3000,d:.012,p:.16});tone(720,{type:'triangle',to:480,d:.022,p:.14,vary:1});wood({f:900,low:240,p:.26,d:.03,t:.03})},
  layer(){noise({f:1500,to:900,q:.9,d:.07,p:.16});wood({f:420,low:140,p:.2,d:.05,t:.03})},
  sortS(){noise({f:700,to:2400,q:1.1,d:.34,p:.14});wood({f:520,low:150,p:.3,d:.05,t:.3})},
  back(){noise({f:1400,to:500,q:5,d:.3,p:.14})},
  win(){moment(2.2);drum({});[N.D5,N.Fs5,N.A5].forEach((f,i)=>bell(f,{d:1.4,p:.26,t:.02+i*.15,moment:true}));bell(N.D6,{d:1.8,p:.2,t:.55,moment:true});noise({type:'highpass',f:5200,a:.3,d:1.4,p:.05,t:.4,moment:true});horn(.9,.22);horn(1.2,.5)},
  spin(i){wood({f:900+((i*37)%5)*60,low:240,p:.26,d:.03})},
  slam(){moment(.6);wood({f:420,low:120,p:.7,d:.08,moment:true});drum({p:.6,t:.01})},
  fhok(){wood({p:.4});bell(N.D5,{d:.25,p:.2});bell(N.A5,{d:.5,p:.24,t:.1})},
  fhskip(){wood({f:300,low:105,p:.4});wood({f:280,low:95,p:.4,t:.1});noise({type:'lowpass',f:480,d:.2,p:.26})},
 };
 function play(name,...a){log.push(name);if(log.length>400)log.shift();if(!on||!E[name])return;try{if(ctx())E[name](...a)}catch(e){}}
 return{play,log,unlock(){if(on)ctx()},set(v){on=v},N};
})();
/* Haptics: three weights and two patterns. The browser only shows the timing (Android Chrome); iOS Safari has none. */
const Hap=(()=>{let on=true;const P={tick:8,thump:18,double:[14,90,14],slam:[60,40,220],rise:[10,100,16,100,24]};const log=[];
 return{play(n){log.push(n);if(log.length>400)log.shift();if(on&&navigator.vibrate){try{navigator.vibrate(P[n])}catch(e){}}},set(v){on=v},log}})();
