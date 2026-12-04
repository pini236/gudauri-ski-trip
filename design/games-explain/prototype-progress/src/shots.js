/* Frozen states for the canvas stills (?shot=<name>). Not part of the game. */
var shotWord=null;
function mkG(ids,scores,o){cfg.teams=ids;G={teams:ids.map((id,i)=>({id,score:scores?scores[i]:0,best:0,words:0,rounds:0,st:0,mime:false,last:0,skips:0})),turn:0,target:cfg.target,next:{team:0,kind:'normal'},final:false};Object.assign(G,o||{})}
function mkR(o){const ws=(o.words||[]).slice();shotWord=()=>ws.shift()||o.word||'רכבל';if(o.look){cfg.look=o.look;layout()}G.next={team:o.team||0,kind:o.kind||'normal',tied:o.tied};startRound();R.run=false;const p=o.p||0;R.left=R.T*(1-p);R.ok=o.ok||0;R.sk=o.sk||0;R.streak=o.streak||0;if(o.free!=null)R.free=o.free;
 clockDraw(p,R.left);$('#c-ok').textContent=R.ok;$('#c-sk').textContent=R.sk;pile(R.streak);skipCost()}
function past(list){R.words=list.map(([w,res,by])=>({w,res,cost:0,by:by||null}))}
const A2=['orange','blue'],A4=['orange','blue','green','violet'];
const SHOTS={
 hub(){},
 setup(){go('setup')},
 'setup-4'(){cfg.teams=A4.slice();cfg.clock=45;cfg.skip='three';cfg.target=45;cfg.look='pass';cfg.packs=['general','ski','nineties'];go('setup')},
 'setup-fh'(){cfg.mode='fh';go('setup')},
 packs(){go('setup');sheet('packs')},
 settings(){cfg.left=true;go('setup');sheet('set')},
 hand(){mkG(A2,[0,0]);handover()},
 'hand-violet'(){mkG(A4,[9,12,7,11],{turn:7});G.next={team:3,kind:'normal'};handover()},
 'hand-open'(){mkG(A2,[11,8],{turn:4});G.next={team:0,kind:'open'};handover()},
 'hand-mime'(){mkG(A2,[14,21],{turn:9});G.next={team:1,kind:'mime'};handover()},
 'hand-tie'(){mkG(A2,[31,31],{turn:12});G.next={team:0,kind:'tie',tied:A2};handover()},
 count(){mkG(A2,[0,0]);handover();setTimeout(()=>{$('#hd-st').style.visibility=$('#hd-k').style.visibility='hidden';const c=$('#count');c.style.display='flex';c.firstChild.textContent='2';$('#b-ready').style.visibility='hidden'},700)},
 'run-start'(){mkG(A2,[0,0]);mkR({look:'run',word:'הודעה קולית ארוכה',p:.04})},
 'run-mid'(){mkG(A2,[6,9]);mkR({look:'run',team:1,word:'פרה על הכביש',p:.46,ok:5,sk:1,streak:4})},
 'run-last5'(){mkG(A2,[6,9]);mkR({look:'run',word:'חותמת בדרכון',p:.955,ok:7,sk:1,streak:2})},
 'pass-mid'(){mkG(A2,[6,9]);mkR({look:'pass',team:1,word:'פרה על הכביש',p:.46,ok:5,sk:1,streak:4})},
 'pass-last5'(){mkG(A2,[6,9]);mkR({look:'pass',word:'חותמת בדרכון',p:.955,ok:7,sk:1,streak:2})},
 'ball-mid'(){mkG(A2,[6,9]);mkR({look:'ball',team:1,word:'פרה על הכביש',p:.46,ok:5,sk:1,streak:4})},
 'ball-last5'(){mkG(A2,[6,9]);mkR({look:'ball',word:'חותמת בדרכון',p:.955,ok:7,sk:1,streak:2})},
 'ball-end'(){mkG(A2,[6,9]);mkR({look:'ball',word:'מושב אמצעי',p:1,ok:6,sk:1});R.run=true;timeUp()},
 stamp(){mkG(A2,[6,9]);mkR({look:'run',word:'מחיאות כפיים בנחיתה',p:.3,ok:3,streak:3});setTimeout(()=>{R.el.querySelector('.okst').style.opacity=1;ink(72,L.cardTop+L.cardH-56,12,[TEAMS.orange.p,'#FBF5E6'],{v:120})},600)},
 streak(){mkG(['orange','blue','green'],[6,9,4]);mkR({look:'run',team:2,word:'שכן מלמעלה',p:.72,ok:9,sk:0,streak:9})},
 long(){mkG(A2,[3,2]);mkR({look:'run',word:'מוזיאון שאף אחד לא רצה',p:.2,ok:1,streak:1})},
 short(){mkG(A2,[3,2]);mkR({look:'run',word:'קרח',p:.55,ok:6,sk:2})},
 three(){cfg.skip='three';mkG(A2,[6,9]);mkR({look:'pass',word:'תור בדואר',p:.4,ok:3,sk:1,free:2})},
 lefty(){cfg.left=true;layout();mkG(A2,[6,9]);mkR({look:'run',team:1,word:'מגנט למקרר',p:.4,ok:4,sk:1,streak:3})},
 big(){cfg.big=true;layout();mkG(A2,[6,9]);mkR({look:'run',word:'ארוחת בוקר במלון',p:.5,ok:4,sk:1,streak:3})},
 mime(){mkG(A2,[14,21]);mkR({look:'run',team:1,kind:'mime',word:'לנהוג ברוורס',p:.4,ok:2,streak:2})},
 open(){mkG(['orange','blue','green'],[11,8,6]);mkR({look:'run',team:0,kind:'open',word:'הזנב של החינקלי',p:.3})},
 who(){mkG(A2,[6,9]);mkR({look:'run',word:'מושב אמצעי',p:1,ok:6,sk:1});R.run=true;timeUp()},
 'who-4'(){mkG(A4,[6,9,4,8]);mkR({look:'pass',team:2,word:'שוקו חם',p:1,ok:5});R.cur.res='last';R.words.push(R.cur);dim(.3);$('#pass').style.opacity=0;openWho()},
 'who-1'(){mkG(['green'],[6]);mkR({look:'run',word:'מפת מסלולים',p:1,ok:5});R.cur.res='last';R.words.push(R.cur);dim(.3);openWho()},
 review(){mkG(A2,[6,9]);mkR({word:'מושב אמצעי',p:1});past([['שכן מלמעלה','ok'],['דוח חניה','ok'],['חינקלי','ok'],['ביורוקרטיה','skip'],['מחמם ידיים','ok'],['טונה במזוודה','ok'],['גוגואים','ok'],['קלקול קיבה','skip'],['הרכבל האחרון','ok'],['מושב אמצעי','last','blue']]);R.best=4;review()},
 route(){mkG(A2,[13,9],{turn:3});R={kind:'normal',team:0};route([{t:G.teams[0],from:6,to:13}])},
 'route-4'(){mkG(A4,[17,22,9,14],{turn:10});R={kind:'normal',team:1};G.teams[0].st=1;G.teams[3].st=1;G.teams[1].st=1;route([{t:G.teams[1],from:16,to:22}])},
 'route-final'(){mkG(A2,[31,27],{turn:10});G.teams.forEach(t=>t.st=2);R={kind:'normal',team:0};route([{t:G.teams[0],from:25,to:31}])},
 win(){mkG(A2,[27,32],{turn:12});Object.assign(G.teams[1],{words:34,best:7,rounds:6});R={kind:'normal',team:1};win(G.teams[1])},
 forf(){goForf(['orange'])},
 'forf-edit'(){goForf(['orange']);setTimeout(()=>sheet('ffed'),100)},
 board(){Object.assign(board,{games:3,words:126,best:9,skips:5,last:4,nights:[{d:'2027-01-12',g:'explain',w:'blue',s:[['orange',27],['blue',32]],ff:'מכינים קפה לכולם מחר בבוקר'},{d:'2027-01-11',g:'explain',w:'orange',s:[['orange',31],['blue',30],['green',22]],ff:'שרים שיר שהמנצחים בוחרים'}]});go('board')},
 pause(){mkG(A2,[6,9]);mkR({look:'run',word:'מושב אמצעי',p:.4,ok:3});R.run=true;pause(false)},
 'pause-away'(){mkG(A2,[6,9]);mkR({look:'run',word:'מושב אמצעי',p:.4,ok:3});R.run=true;pause(true)},
 'fh-place'(){cfg.mode='fh';fhOpen()},
 'fh-word'(){cfg.mode='fh';shotWord=()=>'מחיאות כפיים בנחיתה';fhOpen();fhStart();F.run=false;F.left=38;$('#fh-n').textContent=38;$('#fh-ok').textContent=4;$('#fh-line').firstElementChild.style.transform='scaleX(.63)'},
 'fh-ok'(){SHOTS['fh-word']();const f=$('#fh-flash');f.style.background='#FFE2B0';f.style.color='#1A1B25';f.innerHTML=ic('ok');f.style.opacity=.97},
 'fh-skip'(){SHOTS['fh-word']();const f=$('#fh-flash');f.style.background='#050818';f.style.color='#F7EFD9';f.innerHTML=ic('skip');f.style.opacity=.97},
 'fh-recap'(){cfg.mode='fh';fhOpen();fhStart();F.run=false;F.words=[['שכן מלמעלה','ok'],['דוח חניה','ok'],['חינקלי','ok'],['ביורוקרטיה','skip'],['מחמם ידיים','ok'],['טונה במזוודה','ok'],['גוגואים','ok'],['קלקול קיבה','skip'],['הרכבל האחרון','ok'],['מושב אמצעי','skip']].map(([w,res])=>({w,res}));fhRecap()},
};

/* the fixed test and the density cases of the progress displays */
function scene(ids,vals,o){o=o||{};if(o.prog)cfg.prog=o.prog;mkG(ids,vals,{turn:3,target:o.target||cfg.target});G.teams.forEach((t,i)=>t.st=(o.st||[])[i]||0);R={kind:'normal',team:0,words:[]};LM=null;teamVars('all');go('route');rbuild();G.teams.forEach((t,i)=>tokPut(t,o.from?o.from[i]:vals[i]));if(useProg())PG.init();if(o.settle&&useProg())PG.settle();$('#rt-msg').textContent=o.msg||'';$('#b-next').style.visibility='hidden'}
const A3=['orange','blue','green'];
SHOTS['pt-before']=()=>scene(A3,[2,9,10],{target:12,st:[0,2,2]});
SHOTS['pt-mid']=()=>scene(A3,[4,9,10],{target:12,st:[1,2,2]});
SHOTS['pt-after']=()=>scene(A3,[5,10,10],{target:12,st:[1,2,2],from:[2,9,10],settle:1});
SHOTS['pt-after2']=()=>{scene(A3,[5,10,10],{target:12,st:[1,2,2],from:[2,9,10]});G.teams.forEach((t,i)=>tokPut(t,[5,10,10][i]));PG.settle&&PG.settle();$('#rt-msg').textContent='הכתומים בתחנה';$('#b-next').textContent='מילה לכולם';$('#b-next').style.visibility=''};
SHOTS['pt-four']=()=>scene(A4,[17,22,9,14],{target:30,st:[1,1,0,1],settle:1});
SHOTS['pt-long']=()=>scene(A4,[31,40,12,27],{target:45,st:[2,2,1,1],settle:1});
SHOTS['pt-two']=()=>scene(A2,[13,9],{target:30,st:[1,0],settle:1});
SHOTS['pt-big']=()=>{cfg.big=true;layout();scene(A4,[17,22,9,14],{target:30,st:[1,1,0,1],settle:1})};
SHOTS['pt-start']=()=>scene(A4,[0,0,0,0],{target:30});
SHOTS['pt-last']=()=>scene(A3,[11,12,9],{target:12,st:[2,2,2],settle:1});

if(SHOT&&SHOTS[SHOT]){stage.classList.add('shot');SHOTS[SHOT]()}
