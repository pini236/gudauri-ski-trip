#!/usr/bin/env python3
"""Writes the canvas source of "Gudi: תסביר" into design/games-explain/project/: canvas.json (the index), g.css and one
.dc.html per board. Phone boards are stills of the prototype (assets/s-*.jpg, uploaded to the canvas: assets.json maps
each to its upload); wide boards are text and tables. Usage: python3 design/games-explain/tools/boards.py"""
import os,json,html
R=os.path.join(os.path.dirname(os.path.abspath(__file__)),'..');P=os.path.join(R,'project');os.makedirs(P,exist_ok=True)
A=json.load(open(os.path.join(R,'assets.json'),encoding='utf-8'));M=A['map']
PACKS=json.load(open(os.path.join(R,'content','packs.json'),encoding='utf-8'));NIGHT=json.load(open(os.path.join(R,'content','night.json'),encoding='utf-8'))
PROTO='https://claude.ai/artifact/Nw1oE13dV4Uc1Em4ArcNCy'
blob=lambda n:'/_blob/'+M[n]
def page(title,body,w,h,extra=''):
    return '''<!doctype html>
<html lang="he" dir="rtl">
<head>
<meta charset="utf-8">
<title>%s</title>
<script src="./support.js"></script>
<link rel="stylesheet" href="./g.css">
</head>
<body>
<x-dc>
<helmet>
<link rel="stylesheet" href="https://fonts.googleapis.com/css2?family=Heebo:wght@300;400;700;800&display=swap">
<style>
body{margin:0}
a{color:#6B3FD4}a:hover{color:#4B27A8}%s
</style>
</helmet>
%s
</x-dc>
<script type="text/x-dc" data-dc-script data-props='{"$preview":{"width":%d,"height":%d}}'>
class Component extends DCLogic {
renderVals() {
return {};
}
}
</script>
</body>
</html>
'''%(html.escape(title),extra,body,w,h)
boards={};order=[]
def add(name,title,pg,x,y,w,h,body):
    f=name+'.dc.html';open(os.path.join(P,f),'w',encoding='utf-8').write(page(title,body,w,h));boards[f]=dict(x=x,y=y,w=w,h=h,title=title,page=pg);order.append(f)
def phone(name,shot,title,pg,col,row):
    add(name,title,pg,col*470,row*1184,390,844,'<div class="ph"><img class="bg" src="%s" alt="%s"></div>'%(blob('s-'+shot),html.escape(title)))
def land(name,shot,title,pg,x,y):
    add(name,title,pg,x,y,844,390,'<div class="ph" style="width: 844px; height: 390px"><img class="bg" src="%s" alt="%s"></div>'%(blob('s-'+shot),html.escape(title)))
def shot(n,cap,sub,top=-90,w=275,h=400):
    return '<div class="shot" style="width: %dpx; height: %dpx"><img src="%s" alt="%s" style="top: %dpx"><div class="cap">%s<small>%s</small></div></div>'%(w,h,blob('s-'+n),html.escape(cap),top,cap,sub)
num=lambda s:'<span class="num">%s</span>'%s

# ---------------------------------------------------------------- page 1: summary and questions
Q=[('השם.','שלוש הצעות בלוח השמות: תסביר, נו כבר, מה שמו.','להישאר עם תסביר. אם רוצים שם בלי מגדר: נו כבר.'),
   ('הרכבל והתחנות.','מטפסים בשלושה רכבלים אמיתיים, מהכפר עד הפסגה של Kudebi. בתחנה הראשונה מילה אחת לכל הקבוצות (2 נקודות), ובשנייה סיבוב בלי מילים, בפנטומימה (כל מילה 2).','לאשר. שתי התחנות הן הרגעים הכי מצחיקים בערב.'),
   ('נכון בצבע הקבוצה.','המשטח הגדול הוא בצבע של הקבוצה שמסבירה, לא ירוק קבוע. ככה רואים מרחוק של מי התור.','לאשר.'),
   ('שמות בלוח הטיול (החלטה 55).','בלוח מופיעים צבע וצורה. בקבוצה שלך אפשר להציג במקומם את השם שכל אחד כבר בחר בקבוצה. במשחק הזה הקבוצות הן צבעים, אז התארים שלו שייכים לשולחן ולא לאדם.','לאשר שמות רק בלוח הטיול, ורק בתוך הקבוצה.'),
   ('צלילים אמיתיים.','באב־טיפוס כל הצלילים מסונתזים: התזמון נכון, החומר לא. נייר נשמע כמו רחש והצופר כמו זמזום.','מעצב סאונד ליומיים עד שלושה, או ספרייה ברישיון. אותה ערכה משרתת גם את יניב.'),
   ('מי קורא את המילים.','כתובות 475 מילים לדוגמה בשבע חבילות, 25 משימות ו־11 תארים. אף דובר עברית עוד לא עבר עליהן.','אתה או חבר קוראים הכול ומוחקים בלי רחמים. אחר כך נכתבות 1,500.')]
main='''<div class="wb" style="height: 1530px; display: flex; flex-direction: column; gap: 24px">
  <div style="display: flex; flex-direction: column; gap: 10px">
    <p class="k">Gudi · משחקי ערב · 3.12.2026 · עיצוב בלבד, שום קוד לא נבנה</p>
    <h1>תסביר</h1>
    <p style="font-size: 20px; max-width: 900px">מילה על שלט, שלט על כבל. מסבירים אותה בלי להגיד אותה, והשמש שוקעת מאחורי הרכס.</p>
    <p style="font-size: 17px"><a href="%s">אב־טיפוס שאפשר לשחק בו בטלפון</a> · עם תנועה, צליל ורטט · הלוחות כאן הם צילומים שלו</p>
  </div>
  <div style="display: flex; gap: 20px">%s</div>
  <div style="display: grid; grid-template-columns: repeat(2, minmax(0, 1fr)); gap: 20px">
    <div class="box"><h2>מה יש</h2><ul>
      <li>המסך הראשון הוא ההתחלה: קבוצות, חבילות, שעון, מתחילים</li>
      <li>נכון הוא משטח אחד בשליש התחתון. דלג קטן ורחוק</li>
      <li>השעון הוא השמש. בחמש השניות האחרונות היא נוגעת ברכס</li>
      <li>רצף מדליק פנסים על הכבל. משלוש ברצף מתחיל לרדת שלג</li>
      <li>אחרי הצופר המילה פתוחה לכולם, ואז רשימה שאפשר לתקן</li>
      <li>על המצח: אותן חבילות, לרוחב, בהטיה</li>
      <li>הבית של משחקי הערב, לוח הטיול והשלט של המפסידים, גם בשביל יניב</li>
    </ul></div>
    <div class="box"><h2>מה עוד לא</h2><ul>
      <li>האב־טיפוס נבדק בדפדפן בסקריפט (משחקים מלאים, בלי שגיאות). אף אחד עוד לא שיחק בו בטלפון</li>
      <li>ההטיה במצב המצח לא נוסתה על מכשיר. בלי חיישן מקישים: ימין נכון, שמאל דלג</li>
      <li>האריח של יניב בבית המשחקים הוא ממלא מקום, עד שהסשן של יניב שולח את שלו</li>
      <li>המספרים של יניב בלוח הטיול הם דוגמה</li>
      <li>המשחק בעברית בלבד. בשלוש השפות האחרות האריח שלו לא מופיע</li>
    </ul></div>
  </div>
  <div class="box"><h2>שש שאלות</h2>%s</div>
</div>'''%(PROTO,shot('round-start','אחר צהריים','הסיבוב מתחיל, 60 שניות')+shot('round-last5','שקיעה','חמש שניות אחרונות')+shot('cable','לילה','הרכבל: Pirveli, Soliko, Kudebi',-250)+shot('win','הפסגה','הפנסים נדלקים מהכפר עד למעלה',-60),
   ''.join('<div class="q"><b>%d</b><span><strong>%s</strong> %s <em>ההמלצה: %s</em></span></div>'%(i+1,a,b,c) for i,(a,b,c) in enumerate(Q)))
add('Main','תסביר: סיכום ושאלות','sum',0,0,1280,1530,main)

def table(head,rows,widths):
    return '<table class="tb"><thead><tr>%s</tr></thead><tbody>%s</tbody></table>'%(''.join('<th style="width: %s">%s</th>'%(w,h) for h,w in zip(head,widths)),''.join('<tr>%s</tr>'%''.join('<td>%s</td>'%c for c in r) for r in rows))
MOTION=[('מעבר בין מסכים','ההר זז למעלה או למטה למסגור החדש, והאור מתחלף','0.7 שניות'),
 ('הקבוצה מגיעה','הצבע מציף מלמטה בעיגול. הצורה נופלת ומתיישבת, השם עולה, ואז הכפתור','0.46, ואז 0.5'),
 ('3, 2, 1','כל ספרה גדלה, נעצרת ונעלמת. הספירה על הצבע, כדי שאף אחד לא יראה את המילה','0.65 לספרה'),
 ('מילה חדשה','השלט מחליק על הכבל מהצד, מתנדנד פעמיים ונעצר','0.34'),
 ('נכון','גל מהאצבע על המשטח. חותמת נוחתת על השלט. השלט מתכווץ ועף לפנס שלו, והפנס נדלק. המילה הבאה כבר בדרך','0.12 לחותמת, 0.33 לשלט'),
 ('רצף','משלוש: המספר קופץ. בשלוש, חמש ושמונה השלג מתחזק. משמונה הפנסים לבנים','0.22'),
 ('דלג','השלט משתחרר מצד אחד, נופל ומסתובב. כל הפנסים כבים','0.38'),
 ('חמש שניות אחרונות','השמש נוגעת ברכס. בכל שנייה ספרה גדולה קופצת והשוליים מהבהבים באדום','0.26 לספרה'),
 ('הזמן נגמר','המסך רועד, השלט מתנדנד, האור יורד לשעה הכחולה, וכפתורי הקבוצות עולים מלמטה','0.9'),
 ('הרכבל','לילה. הקרון נוסע על הקו האמיתי, נקודה אחרי נקודה, והפנסים על הכבל נדלקים עד המוביל','0.34 ועוד 0.15 לנקודה'),
 ('הפסגה','הפנסים נדלקים מהכפר עד הפסגה בצבע המנצחים. השלט נופל, ואז קונפטי מהפסגה','1.3, ואז 0.6'),
 ('השלט של המפסידים','השלט מתהפך בין המשימות, מאט ונעצר בחבטה','כ־4.5 שניות')]
add('M1-Motion','תנועה: מה זז, מתי וכמה זמן','sum',1360,0,1280,940,'''<div class="wb" style="height: 940px; display: flex; flex-direction: column; gap: 20px">
  <div><p class="k">תנועה</p><h1 style="font-size: 36px">שום דבר לא מופיע בלי מעבר, ושום דבר לא מעכב את המילה הבאה</h1></div>
  <div class="box">%s</div>
  <div style="display: grid; grid-template-columns: repeat(2, minmax(0, 1fr)); gap: 20px">
    <div class="box"><h2>מה לא זז</h2><p>משטח נכון, כפתור דלג והמונים עומדים במקום לאורך כל הסיבוב. האגודל לומד איפה הם.</p></div>
    <div class="box"><h2>פחות תנועה</h2><p>כל מעבר הופך לעמעום קצר. אין רעד, אין שלג, אין קונפטי. השמש ממשיכה לנוע, כי היא השעון.</p></div>
  </div>
</div>'''%table(['רגע','מה זז','זמן'],MOTION,['200px','auto','200px']))
SOUND=[('מילה חדשה','נייר','החלקה קצרה','—'),('נכון','עץ ותו','נקישת עץ ותו גבוה. ברצף התו עולה בכל מילה','חבטה אחת'),('דלג','עץ עמום','פוף נמוך בלי תו. כשהדילוג עולה נקודה: שתי נקישות','כפולה'),
 ('חמש שניות אחרונות','עץ','תקתוק יבש פעם בשנייה, שלושת האחרונים חזקים','נקישה'),('הזמן נגמר','צופר','צופר של תחנת רכבל, ארוך, ואז תוף ונפילה','חבטה כבדה עם זנב'),
 ('מי ניחש','עץ ותו','נקישה ותו נמוך יותר','חבטה אחת'),('הקרון נוסע','פלדה וכבל','זמזום הכבל, וקליק לכל נקודה שעולה עם הניקוד','נקישה לכל נקודה'),
 ('תחנה','פלדה ופעמון','עצירה ושני צלילי פעמון','חבטה אחת'),('הפסגה','תוף, פעמונים, צופר','תוף, שלושה תווים עולים, ושתי צפירות קצרות','שלוש מתחזקות'),
 ('השלט של המפסידים','עץ','תקתוקים שמאטים, ואז חבטה','נקישות, ואז חבטה כבדה'),('על המצח: נכון / דלג','עץ ותווים / עץ','שני תווים עולים, או שתי נקישות נמוכות. מבדילים בעיניים עצומות','אחת / כפולה')]
add('A1-Sound','צליל ורטט: לכל אירוע','sum',2720,0,1280,900,'''<div class="wb" style="height: 900px; display: flex; flex-direction: column; gap: 20px">
  <div><p class="k">צליל ורטט · לפי העקרונות המשותפים עם יניב</p><h1 style="font-size: 36px">בקתה בהר בלילה: נייר, עץ, כבל וצופר</h1></div>
  <div class="box">%s</div>
  <div style="display: grid; grid-template-columns: repeat(3, minmax(0, 1fr)); gap: 20px">
    <div class="box"><h2>טוב עולה, רע יורד</h2><p>נכון הוא תו שעולה. דלג הוא עץ בלי תו. הצופר נמוך ונופל. כל התווים באותו סולם של יניב.</p></div>
    <div class="box"><h2>בלי צליל ובלי רטט</h2><p>הספרות, ההבהוב, הפנסים, החותמת והרעד אומרים את אותו הדבר. מצב שקט בטלפון משתיק הכול.</p></div>
    <div class="box"><h2>מה חסר</h2><p>באב־טיפוס הכול מסונתז. לגרסה אמיתית צריך ערכה מוקלטת: נייר, עץ, צופר אמיתי, תו מנגן, תוף וכבל.</p></div>
  </div>
</div>'''%table(['אירוע','חומר','הצליל','הרטט'],SOUND,['230px','170px','auto','220px']))
add('X1-Access','נגישות, קצוות ושפות','sum',0,1650,1280,770,'''<div class="wb" style="height: 770px; display: flex; flex-direction: column; gap: 20px">
  <div><p class="k">נגישות, מקרי קצה ושפות</p><h1 style="font-size: 36px">הכול חלק מהעיצוב, לא תוספת</h1></div>
  <div style="display: grid; grid-template-columns: repeat(3, minmax(0, 1fr)); gap: 20px">
    <div class="box"><h2>לכל אחד</h2><ul>
      <li>קבוצה היא תמיד צבע, צורה ושם: משולש אדום, ריבוע כחול, עיגול ירוק, מעוין שחור</li>
      <li>נכון ודלג נבדלים במקום, בגודל, בסמל ובצליל</li>
      <li>טקסט גדול מגדיל את הכיתובים. המילה על השלט תמיד בגודל המרבי שנכנס</li>
      <li>יד שמאל: דלג והרצף מחליפים צד</li>
      <li>קורא מסך: קבוצה, שניות, מילה, נכון, דלג. הזמן נאמר ב־30, ב־10 ובחמש האחרונות</li>
    </ul></div>
    <div class="box"><h2>מה קורה כש</h2><ul>
      <li>שיחה או יציאה מהאפליקציה: השעון עוצר, המילה מוחלפת, שום נקודה לא הולכת</li>
      <li>עצירה ביד: המילה מוסתרת וחוזרת</li>
      <li>לחיצה כפולה בטעות: 0.26 שניות בלי קלט אחרי כל לחיצה, והרשימה מתקנת את השאר</li>
      <li>ויכוח על מילה: מתקנים ברשימה לפני הרכבל. האפליקציה לא שופטת</li>
      <li>שוויון בפסגה: מילה מכריעה. מסביר הכי צעיר בשולחן</li>
      <li>קבוצה אחת: אותו משחק, והתוצאה היא מספר הסיבובים עד הפסגה</li>
      <li>המסך לא נכבה באמצע סיבוב</li>
    </ul></div>
    <div class="box"><h2>עברית בלבד</h2><ul>
      <li>כל הטקסטים של המשחק בעברית בלבד</li>
      <li>באנגלית, ברוסית ובגאורגית האריח של המשחק לא מופיע, כמו יכולות של גודאורי באתרים אחרים</li>
      <li>יניב, לוח הטיול והמשימות נשארים בכל השפות</li>
      <li>לא עוצבו מסכים מתורגמים. רוסית היא השפה הטבעית הבאה, עם כותב דובר רוסית</li>
    </ul></div>
  </div>
  <div class="box"><h2>מה אמיתי ומה דוגמה</h2><p>אמיתי: ההר וארבעת האורות שלו, הרכס שמאחוריו השמש שוקעת, שלושת קווי הרכבל והגבהים (1,993, 2,148, 2,690 ו־2,985 מ׳), צבעי המסלולים. דוגמה: כל ניקוד, רצף ושיא בלוחות, והמספרים של יניב בלוח הטיול. לא נבדק: המילים, המשימות והתארים.</p></div>
</div>''')
WHY={'תסביר':'אומר מה עושים במילה אחת. ככה כבר מזמינים למשחק: בוא, תסביר. שם העבודה, וההמלצה.','נו כבר':'מה שהקבוצה צועקת על המסביר. בלי מגדר, שתי מילים קצרות, כיף לצעוק מעבר לשולחן.','מה שמו':'מה שכולם אומרים כשהמילה בורחת: זה ה... מה שמו. יבש ושלנו. קצת פחות ברור כהזמנה לשחק.'}
add('N1-Names','שלוש הצעות לשם','sum',1360,1060,1280,420,'''<div class="wb" style="height: 420px; display: flex; flex-direction: column; gap: 20px">
  <div><p class="k">השם · לבדיקה משפטית ולהחלטה שלך</p><h1 style="font-size: 36px">קצר, בעברית, קל להגיד מעבר לשולחן, ולא קרוב לשום משחק קופסה</h1></div>
  <div style="display: grid; grid-template-columns: repeat(3, minmax(0, 1fr)); gap: 20px">%s</div>
</div>'''%''.join('<div class="box"><div class="sgn">%s</div><p style="margin-top: 14px">%s</p></div>'%(n['name'],WHY[n['name']]) for n in NIGHT['names']))

# ---------------------------------------------------------------- page 2: the screens
F=[[('S1-Setup','setup','פתיחה: המסך הראשון הוא ההתחלה'),('S2-Setup4','setup-4','פתיחה: ארבע קבוצות, שלושה דילוגים חופשיים'),('S3-Packs','packs','חבילות: מדף עם טעימה מכל חבילה'),('S4-Settings','settings','הגדרות: צליל, רטט, יד שמאל, טקסט גדול, פחות תנועה')],
 [('H1-Hand','hand-red','העברת הטלפון: הצבע של הקבוצה מציף את המסך'),('H2-Count','count','3, 2, 1 על הצבע'),('H3-HandBlack','hand-black','הקבוצה השחורה'),('H4-HandOpen','hand-open','תחנה ראשונה: מילה לכולם'),('H5-HandMime','hand-mime','תחנה שנייה: בלי מילים'),('H6-HandTie','hand-tie','שוויון בפסגה: מילה מכריעה')],
 [('R1-Start','round-start','הסיבוב: המילה הראשונה, אור של אחר צהריים'),('R2-Mid','round-mid','אמצע הסיבוב: ארבע ברצף, ארבעה פנסים'),('R3-Stamp','round-stamp','נכון: החותמת על השלט'),('R4-Streak','round-streak','תשע ברצף: פנסים לבנים ושלג'),('R5-Last5','round-last5','חמש שניות אחרונות: השמש ברכס'),('R6-Who','who','הזמן נגמר: מי ניחש?'),('R7-Who4','who-4','מי ניחש? ארבע קבוצות'),('R8-Review','review','הרשימה: נוגעים במילה כדי לתקן')],
 [('C1-Cable','cable','הרכבל: האדומים הגיעו לתחנה'),('C2-Cable4','cable-4','הרכבל: ארבע קבוצות'),('C3-Final','cable-final','הרכבל: סיבוב אחרון'),('C4-Win','win','הפסגה: הפנסים בצבע המנצחים')],
 [('E1-Long','round-long','ביטוי ארוך: שלוש מילים בשורה'),('E2-Short','round-one','מילה קצרה: הכי גדול שנכנס'),('E3-Black','round-black','הקבוצה השחורה בסיבוב'),('E4-Three','round-three','שלושה דילוגים חופשיים: נשארו שניים'),('E5-Lefty','round-lefty','יד שמאל: דלג בצד השני'),('E6-Big','round-big','טקסט גדול'),('E7-Mime','round-mime','סיבוב בלי מילים: רק פעלים, כל מילה 2'),('E8-Open','round-open','מילה לכולם: ניחשו, או מילה אחרת'),('E9-Who1','who-1','קבוצה אחת: ניחשתם?'),('E10-Pause','pause','עצירה ביד'),('E11-Away','pause-away','אחרי שיחה: השעון חיכה, המילה הוחלפה')]]
for r,row in enumerate(F):
    for c,(n,s,t) in enumerate(row):phone(n,s,t,'flow',c,r)
# ---------------------------------------------------------------- page 3: forehead
phone('F1-SetupFh','setup-fh','על המצח: אותה פתיחה, בלי קבוצות','fh',0,0)
for i,(n,s,t) in enumerate([('F2-Place','fh-place','שמים על המצח: הטבעת מתמלאת כשהטלפון זקוף'),('F3-Word','fh-word','המילה על כל המסך. החדר מסביר'),('F4-Ok','fh-ok','נכון: הבזק בהיר ושני תווים עולים'),('F5-Skip','fh-skip','דלג: הבזק כהה ושתי נקישות'),('F6-Recap','fh-recap','סוף התור: הרשימה והתוצאה')]):
    land(n,s,t,'fh',470+(i%2)*924,(i//2)*510)
# ---------------------------------------------------------------- page 4: the evening hub, the board, the losers' sign
for c,(n,s,t) in enumerate([('B1-Hub','hub','הערב: הבית של משחקי הערב'),('B2-Board','board','הלוח של הטיול: שיאים, תארים וערבים'),('B3-Forf','forf','השלט של המפסידים: נעצר על משימה'),('B4-ForfEdit','forf-edit','המשימות: הקבוצה עורכת את הרשימה')]):phone(n,s,t,'night',c,0)
tile=lambda t,s,h=132:'<div style="height: %dpx; border-radius: 28px; background: linear-gradient(160deg, #18263F, #0A1222); padding: 0 20px 16px; display: flex; flex-direction: column; justify-content: flex-end"><b style="font-size: 28px; font-weight: 800; color: #fff">%s</b><span style="font-size: 13.5px; color: #C3CCD8">%s</span></div>'%(h,t,s)
add('B5-Lang','בשפות האחרות: האריח של תסביר לא מופיע','night',1880,0,390,844,'''<div class="ph n l" style="box-sizing: border-box; background: #101A2E; padding: 54px 14px 18px; display: flex; flex-direction: column; gap: 12px">
  <div style="height: 44px; display: flex; align-items: center; color: #fff; font-size: 30px; font-weight: 800">Evening</div>
  <div style="flex: 1"></div>
  %s
  <div style="display: flex; gap: 12px"><div class="gl">Trip board</div><div class="gl">Forfeits</div></div>
  <div style="height: 48px; border-radius: 22px; border: 1.5px dashed rgba(255,255,255,.3); display: flex; align-items: center; justify-content: center; font-size: 13.5px; color: #C3CCD8">Soon: another table game</div>
  <div style="font-size: 12.5px; color: #C3CCD8; text-align: center">סכמה. הטקסט באנגלית הוא דוגמה שלא נבדקה</div>
</div>'''%tile('Yaniv','with Assaf'))
add('B6-Night','משימות למפסידים ותארים: הטקסט המלא','night',0,1184,1280,1070,'''<div class="wb" style="height: 1070px; display: flex; flex-direction: column; gap: 20px">
  <div><p class="k">סוף הערב · דוגמאות לקריאה שלך, לא נבדקו</p><h1 style="font-size: 36px">25 משימות למפסידים ו־11 תארים ללוח הטיול</h1><p style="margin-top: 8px">נקודות ובדיחות בלבד. שום דבר שנראה כמו כסף, משפיל, מסוכן או קשור לגלישה. הקבוצה מוחקת ומוסיפה בטלפון.</p></div>
  <div style="display: grid; grid-template-columns: repeat(2, minmax(0, 1fr)); gap: 20px">
    <div class="box"><h2>המשימות</h2><ol>%s</ol></div>
    <div class="box"><h2>התארים</h2>%s<p style="margin-top: 12px; font-size: 14.5px">יניב מזין חמישה, תסביר ארבעה, ושניים משותפים. בוטים לא מקבלים תארים ולא משימות.</p></div>
  </div>
</div>'''%(''.join('<li>%s</li>'%f for f in NIGHT['forfeits']),''.join('<div class="q" style="padding: 9px 0"><b style="background: %s">%s</b><span><strong>%s</strong> <em>%s</em></span></div>'%({'yaniv':'#1B6FDB','explain':'#D8362C','both':'#178A4A'}[t['game']],{'yaniv':'י','explain':'ת','both':'+'}[t['game']],t['name'],t['line']) for t in NIGHT['titles'])))
# ---------------------------------------------------------------- page 5: the packs
tot=sum(len(p['words'])+len(p['maybe']) for p in PACKS['packs'])
cols=''.join('<div class="box"><h2>%s <span style="font-weight: 400; color: #5B6B7B; font-size: 15px">%s מילים</span></h2><div class="ws">%s%s</div></div>'%(p['name'],num(len(p['words'])+len(p['maybe'])),''.join('<i>%s</i>'%w for w in p['words']),''.join('<i class="m">%s</i>'%w for w in p['maybe'])) for p in PACKS['packs'])
add('W1-Packs','שבע חבילות, %d מילים לדוגמה'%tot,'packs',0,0,1680,2040,'''<div class="wb" style="width: 1680px; height: 2040px; display: flex; flex-direction: column; gap: 20px">
  <div><p class="k">חבילות · דוגמאות לקריאה שלך, לא נבדקו</p><h1 style="font-size: 36px">%s מילים בשבע חבילות</h1><p style="margin-top: 8px; max-width: 1100px">הכלל: ישראלי בן שלושים מסביר את זה בעשר שניות. כל מה שבספק נמחק. בלי מותגים ובלי שמות של אנשים. מילה בקו מקווקו צריכה החלטה: סלנג, ביטוי, שם מקום, או מילה שלא כולם מכירים. אחרי האישור נכתבות 1,500.</p></div>
  <div style="display: grid; grid-template-columns: repeat(4, minmax(0, 1fr)); gap: 20px; align-items: start">%s</div>
</div>'''%(num(tot),cols))
fb=PACKS['later']
add('W2-Forbidden','בהמשך: חבילת אסור להגיד','packs',1760,0,390,620,'''<div class="ph" style="box-sizing: border-box; height: 620px; background: #101A2E; padding: 40px 24px; display: flex; flex-direction: column; gap: 16px">
  <div style="background: #F7FAFD; border-radius: 20px; overflow: hidden; color: #0E2233; box-shadow: 0 14px 34px rgba(3,6,14,.42)">
    <div style="height: 9px; background: #D8362C"></div>
    <div style="padding: 22px 18px 16px; text-align: center; font-size: 58px; font-weight: 800; line-height: 1">%s</div>
    <div style="display: flex; flex-direction: column; gap: 0; padding: 0 18px 16px">%s</div>
  </div>
  <div style="color: #C3CCD8; font-size: 14px; text-align: center">בהמשך · המילה למעלה, ומתחתיה ארבע מילים שאסור להגיד. לא נכתב לה תוכן</div>
</div>'''%(fb['example']['word'],''.join('<div style="display: flex; align-items: center; gap: 10px; height: 46px; border-top: 1px solid rgba(14,34,51,.12); font-size: 21px; font-weight: 700"><span style="width: 22px; height: 22px; border-radius: 50%%; border: 3px solid #D8362C; position: relative; flex: none"><span style="position: absolute; left: -2px; right: -2px; top: 6.5px; height: 3px; background: #D8362C; transform: rotate(-45deg)"></span></span><span>%s</span></div>'%w for w in fb['example']['forbidden'])))

css=open(os.path.join(R,'..','games-redesign','project','g.css'),encoding='utf-8').read().split('/* play HUD')[0]+'''/* boards of the explaining game: the redesign's wide-board styles, with tables and word lists */
.ph.l{direction:ltr}
.gl{flex:1;height:64px;border-radius:22px;background:rgba(255,255,255,.1);display:flex;align-items:center;justify-content:center;color:#fff;font-weight:700;font-size:15px}
'''+'\n'.join(l for l in open(os.path.join(R,'..','games-redesign','project','g.css'),encoding='utf-8').read().split('\n') if l.startswith(('.wb','.shot','.cap','.q')))+'''
.wb strong{font-weight:800;color:#0E2233}
.tb{width:100%;border-collapse:collapse;font-size:15.5px;line-height:1.4;color:#22364A}
.tb th{text-align:start;font-size:13px;color:#5B6B7B;font-weight:700;padding:0 10px 8px}
.tb td{padding:9px 10px;border-top:1px solid rgba(14,34,51,.12);vertical-align:top}
.tb td:first-child{font-weight:800;color:#0E2233}
.sgn{display:inline-block;background:#0E2233;color:#fff;font-size:40px;font-weight:800;padding:8px 22px;border-radius:14px;border-top:8px solid #D8362C}
.ws{display:flex;flex-wrap:wrap;gap:6px}
.ws i{font-style:normal;font-size:14.5px;font-weight:700;color:#0E2233;background:#EEF2F7;padding:3px 9px;border-radius:8px}
.ws i.m{background:none;border:1.5px dashed #9AA7B5;color:#33475B}
'''
open(os.path.join(P,'g.css'),'w',encoding='utf-8').write(css)
idx={"v":3,"createdOnFiles":{"v":1,"at":"2026-12-03T19:40:00Z"},"title":"Gudi: תסביר","launch":{"view":"canvas","page":"sum"},
 "pages":[{"id":"sum","name":"תסביר: סיכום ושאלות"},{"id":"flow","name":"תסביר: המסכים"},{"id":"fh","name":"על המצח"},{"id":"night","name":"הערב, הלוח והמשימות"},{"id":"packs","name":"החבילות"}],
 "boards":boards,"order":order,"notes":{},"designSystems":[]}
json.dump(idx,open(os.path.join(P,'canvas.json'),'w',encoding='utf-8'),ensure_ascii=False,indent=1)
print(len(order),'boards')
