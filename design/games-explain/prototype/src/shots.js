/* Frozen states for the canvas stills (?shot=<name>). Not part of the game. */
var shotWord=null;
function mkG(ids,scores,o){cfg.teams=ids;G={teams:ids.map((id,i)=>({id,score:scores?scores[i]:0,best:0,words:0,rounds:0,st:0,mime:false,last:0,skips:0})),turn:0,target:cfg.target,next:{team:0,kind:'normal'},final:false};Object.assign(G,o||{})}
function mkR(o){const ws=(o.words||[]).slice();shotWord=()=>ws.shift()||o.word||'רכבל';G.next={team:o.team||0,kind:o.kind||'normal',tied:o.tied};startRound();R.run=false;const p=o.p||0;R.left=R.T*(1-p);R.ok=o.ok||0;R.sk=o.sk||0;R.streak=o.streak||0;if(o.free!=null)R.free=o.free;
 sunDraw(p);setLight(Math.min(1,p));$('#c-ok').textContent=R.ok;$('#c-sk').textContent=R.sk;lanterns(Math.min(R.streak,10));skipCost();if(R.streak>=3){$('#st-n').textContent=R.streak;$('#streak').style.opacity=1}
 if(o.snow)snow(o.snow);if(R.left<=5&&R.left>0){$('#big5').textContent=Math.ceil(R.left);$('#big5').style.opacity=1;$('#vig').style.opacity=.7}}
function past(list){R.words=list.map(([w,res,by])=>({w,res,cost:0,by:by||null}))}
const SHOTS={
 hub(){},
 setup(){go('setup')},
 'setup-4'(){cfg.teams=ORDER.slice();cfg.clock=45;cfg.skip='three';cfg.target=45;cfg.packs=['general','ski','nineties'];go('setup')},
 'setup-fh'(){cfg.mode='fh';go('setup')},
 packs(){go('setup');sheet('packs')},
 settings(){cfg.left=true;go('setup');sheet('set')},
 'hand-red'(){mkG(['red','blue'],[0,0]);handover()},
 'hand-black'(){mkG(['red','blue','green','black'],[9,12,7,11],{turn:7});G.next={team:3,kind:'normal'};handover()},
 'hand-open'(){mkG(['red','blue'],[11,8],{turn:4});G.next={team:0,kind:'open'};handover()},
 'hand-mime'(){mkG(['red','blue'],[14,21],{turn:9});G.next={team:1,kind:'mime'};handover()},
 'hand-tie'(){mkG(['red','blue'],[31,31],{turn:12});G.next={team:0,kind:'tie',tied:['red','blue']};handover()},
 count(){mkG(['red','blue'],[0,0]);handover();setTimeout(()=>{const c=$('#count');c.style.display='flex';c.textContent='2';$('#b-ready').style.visibility='hidden'},700)},
 'round-start'(){mkG(['red','blue'],[0,0]);mkR({word:'הודעה קולית ארוכה',p:.03})},
 'round-mid'(){mkG(['red','blue'],[6,9]);mkR({team:1,word:'פרה על הכביש',p:.46,ok:5,sk:1,streak:4,snow:.25})},
 'round-stamp'(){mkG(['red','blue'],[6,9]);mkR({word:'מחיאות כפיים בנחיתה',p:.3,ok:3,streak:3});setTimeout(()=>{const s=R.el.querySelector('.stamp');s.style.opacity=1;puff(64,L.plateTop+L.signH-40,12,'#fff')},600)},
 'round-streak'(){mkG(['red','blue','green'],[6,9,4]);mkR({team:2,word:'שכן מלמעלה',p:.72,ok:9,sk:0,streak:9,snow:1})},
 'round-long'(){mkG(['red','blue'],[3,2]);mkR({word:'מוזיאון שאף אחד לא רצה',p:.2,ok:1})},
 'round-one'(){mkG(['red','blue'],[3,2]);mkR({word:'קרח',p:.55,ok:6,sk:2})},
 'round-last5'(){mkG(['red','blue'],[6,9]);mkR({word:'חותמת בדרכון',p:.955,ok:7,sk:1,streak:2})},
 'round-black'(){mkG(['red','blue','green','black'],[6,9,4,8]);mkR({team:3,word:'אדים על המשקפיים',p:.35,ok:3,sk:0,streak:3,snow:.25})},
 'round-three'(){cfg.skip='three';mkG(['red','blue'],[6,9]);mkR({word:'תור בדואר',p:.4,ok:3,sk:1,free:2})},
 'round-lefty'(){cfg.left=true;layout();mkG(['red','blue'],[6,9]);mkR({team:1,word:'מגנט למקרר',p:.4,ok:4,sk:1,streak:3})},
 'round-big'(){cfg.big=true;layout();mkG(['red','blue'],[6,9]);mkR({word:'ארוחת בוקר במלון',p:.5,ok:4,sk:1,streak:3})},
 'round-mime'(){mkG(['red','blue'],[14,21]);mkR({team:1,kind:'mime',word:'לנהוג ברוורס',p:.4,ok:2})},
 'round-open'(){mkG(['red','blue','green'],[11,8,6]);mkR({team:0,kind:'open',word:'הזנב של החינקלי',p:.3})},
 who(){mkG(['red','blue'],[6,9]);mkR({word:'מושב אמצעי',p:1,ok:6,sk:1});R.cur.res='last';R.words.push(R.cur);setLight(2);openWho()},
 'who-4'(){mkG(['red','blue','green','black'],[6,9,4,8]);mkR({team:2,word:'שוקו חם',p:1,ok:5});R.cur.res='last';R.words.push(R.cur);setLight(2);openWho()},
 'who-1'(){mkG(['green'],[6]);mkR({word:'מפת מסלולים',p:1,ok:5});R.cur.res='last';R.words.push(R.cur);setLight(2);openWho()},
 review(){mkG(['red','blue'],[6,9]);mkR({word:'מושב אמצעי',p:1});past([['שכן מלמעלה','ok'],['דוח חניה','ok'],['חינקלי','ok'],['ביורוקרטיה','skip'],['מחמם ידיים','ok'],['טונה במזוודה','ok'],['גוגואים','ok'],['קלקול קיבה','skip'],['הרכבל האחרון','ok'],['מושב אמצעי','last','blue']]);R.best=4;setLight(2);review()},
 cable(){mkG(['red','blue'],[13,9],{turn:3});R={kind:'normal',team:0};cable([{t:G.teams[0],from:6,to:13}])},
 'cable-4'(){mkG(['red','blue','green','black'],[17,22,9,14],{turn:10});R={kind:'normal',team:1};G.teams[0].st=1;G.teams[3].st=1;G.teams[1].st=1;cable([{t:G.teams[1],from:16,to:22}])},
 'cable-final'(){mkG(['red','blue'],[31,27],{turn:10});G.teams.forEach(t=>t.st=2);R={kind:'normal',team:0};cable([{t:G.teams[0],from:25,to:31}])},
 win(){mkG(['red','blue'],[27,32],{turn:12});Object.assign(G.teams[1],{words:34,best:7,rounds:6});R={kind:'normal',team:1};buildCable();G.teams.forEach(t=>cabPut(t,t.score));win(G.teams[1])},
 forf(){goForf(['red'])},
 'forf-edit'(){goForf(['red']);setTimeout(()=>sheet('ffed'),100)},
 board(){Object.assign(board,{games:3,words:126,best:9,skips:5,last:4,nights:[{d:'2027-01-12',g:'explain',w:'blue',s:[['red',27],['blue',32]],ff:'מכינים קפה לכולם מחר בבוקר'},{d:'2027-01-11',g:'explain',w:'red',s:[['red',31],['blue',30],['green',22]],ff:'שרים שיר שהמנצחים בוחרים'}]});go('board')},
 pause(){mkG(['red','blue'],[6,9]);mkR({word:'מושב אמצעי',p:.4,ok:3});R.run=true;pause(false)},
 'pause-away'(){mkG(['red','blue'],[6,9]);mkR({word:'מושב אמצעי',p:.4,ok:3});R.run=true;pause(true)},
 'fh-place'(){cfg.mode='fh';fhOpen()},
 'fh-word'(){cfg.mode='fh';shotWord=()=>'מחיאות כפיים בנחיתה';fhOpen();fhStart();F.run=false;F.left=38;$('#fh-n').textContent=38;$('#fh-ok').textContent=4;$('#fh-bar').firstElementChild.style.transform='scaleX(.63)'},
 'fh-ok'(){SHOTS['fh-word']();const f=$('#fh-flash');f.style.background='#FFE7A6';f.style.opacity=.95;$('#fh-word').innerHTML='<svg style="width:180px;height:180px;color:#3A2500"><use href="#i-ok"/></svg>'},
 'fh-skip'(){SHOTS['fh-word']();const f=$('#fh-flash');f.style.background='#16224F';f.style.opacity=.95;$('#fh-word').innerHTML='<svg style="width:180px;height:180px"><use href="#i-skip"/></svg>'},
 'fh-recap'(){cfg.mode='fh';fhOpen();fhStart();F.run=false;F.words=[['שכן מלמעלה','ok'],['דוח חניה','ok'],['חינקלי','ok'],['ביורוקרטיה','skip'],['מחמם ידיים','ok'],['טונה במזוודה','ok'],['גוגואים','ok'],['קלקול קיבה','skip'],['הרכבל האחרון','ok'],['מושב אמצעי','skip']].map(([w,res])=>({w,res}));fhRecap()},
};
if(SHOT&&SHOTS[SHOT]){stage.classList.add('shot');SHOTS[SHOT]()}
