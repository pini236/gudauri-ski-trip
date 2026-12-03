#!/usr/bin/env python3
"""Writes the canvas source of "Gudi: אליאס" into design/games-explain/project/: canvas.json (the index), g.css and one
.dc.html per board. Phone boards are stills of the prototype (assets/s-*.jpg, uploaded to the canvas: assets.json maps
each to its upload); wide boards are text and tables. Usage: python3 design/games-explain/tools/boards.py"""
import os,json,html
R=os.path.join(os.path.dirname(os.path.abspath(__file__)),'..');P=os.path.join(R,'project');os.makedirs(P,exist_ok=True)
M=json.load(open(os.path.join(R,'assets.json'),encoding='utf-8'))['map']
PACKS=json.load(open(os.path.join(R,'content','packs.json'),encoding='utf-8'));NIGHT=json.load(open(os.path.join(R,'content','night.json'),encoding='utf-8'))
PROTO='https://claude.ai/artifact/Nw1oE13dV4Uc1Em4ArcNCy';NAME='אליאס'
blob=lambda n:'/_blob/'+M[n]
def page(title,body,w,h):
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
<link rel="stylesheet" href="https://fonts.googleapis.com/css2?family=Rubik:wght@400;500;700;800&family=Suez+One&display=swap">
<style>
body{margin:0}
a{color:#1A2A6C}a:hover{color:#0F1A49}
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
'''%(html.escape(title),body,w,h)
boards={};order=[]
def add(name,title,pg,x,y,w,h,body):
    f=name+'.dc.html';open(os.path.join(P,f),'w',encoding='utf-8').write(page(title,body,w,h));boards[f]=dict(x=x,y=y,w=w,h=h,title=title,page=pg);order.append(f)
def phone(name,shot,title,pg,col,row):
    add(name,title,pg,col*470,row*1184,390,844,'<div class="ph"><img class="bg" src="%s" alt="%s"></div>'%(blob('s-'+shot),html.escape(title)))
def land(name,shot,title,pg,x,y):
    add(name,title,pg,x,y,844,390,'<div class="ph" style="width: 844px; height: 390px"><img class="bg" src="%s" alt="%s"></div>'%(blob('s-'+shot),html.escape(title)))
def shot(n,cap,sub,top=-60,w=275,h=400):
    return '<div class="shot" style="width: %dpx; height: %dpx"><img src="%s" alt="%s" style="top: %dpx"><div class="cap">%s<small>%s</small></div></div>'%(w,h,blob('s-'+n),html.escape(cap),top,cap,sub)
num=lambda s:'<span class="num">%s</span>'%s
def table(head,rows,widths):
    return '<table class="tb"><thead><tr>%s</tr></thead><tbody>%s</tbody></table>'%(''.join('<th style="width: %s">%s</th>'%(w,h) for h,w in zip(head,widths)),''.join('<tr>%s</tr>'%''.join('<td>%s</td>'%c for c in r) for r in rows))

# ---------------------------------------------------------------- page 1: summary, the clocks, questions
Q=[('השעון.','שלושה שעונים בלוח השעונים, ובאב־טיפוס מתג שמחליף ביניהם גם באמצע סיבוב.','הירידה. חמש השניות האחרונות הן חמישה שערי סלאלום, וזה השעון היחיד שמספר סיפור של סקי.'),
   ('השם בחנויות.','במסכים המשחק נקרא אליאס, במקום אחד בקוד. זה סימן מסחר של משחק קופסה, ולכן השם בחנויות מחכה לבדיקה משפטית. שמות חלופיים בלוח השמות.','אם אי אפשר אליאס בחנות: נו כבר.'),
   ('התחנות בדרך.','בתחנה הראשונה מילה אחת לכל הקבוצות (2 נקודות). בשנייה סיבוב בלי מילים, בפנטומימה (כל מילה 2).','לאשר. אלה שני הרגעים הכי מצחיקים בערב.'),
   ('שמות בלוח הטיול (החלטה 55).','בלוח מופיעים צבע וצורה. בקבוצה שלך אפשר להציג במקומם את השם שכל אחד כבר בחר בקבוצה. באליאס הקבוצות הן צבעים, אז התארים שלו שייכים לשולחן ולא לאדם.','לאשר שמות רק בלוח הטיול, ורק בתוך הקבוצה.'),
   ('צלילים אמיתיים.','באב־טיפוס כל הצלילים מסונתזים: התזמון נכון, החומר לא. נייר נשמע כמו רחש והצופר כמו זמזום.','מעצב סאונד ליומיים עד שלושה, או ספרייה ברישיון. אותה ערכה משרתת גם את יניב.'),
   ('מי קורא את המילים.','כתובות 475 מילים לדוגמה בשבע חבילות, 25 משימות ו־11 תארים. אף דובר עברית עוד לא עבר עליהן.','אתה או חבר קוראים הכול ומוחקים בלי רחמים. אחר כך נכתבות 1,500.')]
main='''<div class="wb" style="height: 1620px; display: flex; flex-direction: column; gap: 24px">
  <div style="display: flex; flex-direction: column; gap: 10px">
    <p class="k">Gudi · משחקי ערב · 3.12.2026 · עיצוב בלבד, שום קוד לא נבנה</p>
    <h1><span class="sgn">%s</span></h1>
    <p style="font-size: 20px; max-width: 900px">מילה על קלף נייר, מתחת למנורה. מסבירים אותה בלי להגיד אותה, וחותמת נוחתת על כל מילה שנוחשה.</p>
    <p style="font-size: 17px"><a href="%s">אב־טיפוס שאפשר לשחק בו בטלפון</a> · עם תנועה, צליל ורטט · הלוחות כאן הם צילומים שלו · שפת העיצוב היא של משחקי הערב, משותפת עם יניב</p>
  </div>
  <div style="display: flex; gap: 20px">%s</div>
  <div style="display: grid; grid-template-columns: repeat(2, minmax(0, 1fr)); gap: 20px">
    <div class="box"><h2>מה יש</h2><ul>
      <li>המסך הראשון הוא ההתחלה: קבוצות, חבילות, שעון, מתחילים</li>
      <li>נכון הוא משטח אחד בשליש התחתון, בצבע הקבוצה. דלג קטן ורחוק</li>
      <li>שלושה שעונים לבחירה. אף אחד מהם לא צריך מספר</li>
      <li>כל מילה שנוחשה נחתמת ועפה לערימה. ברצף הערימה גדלה והמנורה מתחזקת</li>
      <li>אחרי הצופר המילה פתוחה לכולם, ואז רשימה שאפשר לתקן</li>
      <li>הדרך לפסגה: קו תפור עם אסימון לכל קבוצה ושתי תחנות</li>
      <li>על המצח: אותן חבילות, לרוחב, בהטיה</li>
      <li>בית משחקי הערב, לוח הטיול והמשימה למפסידים, גם בשביל יניב</li>
    </ul></div>
    <div class="box"><h2>מה עוד לא</h2><ul>
      <li>האב־טיפוס נבדק בדפדפן בסקריפט (משחקים מלאים בכל אחד מהשעונים, בלי שגיאות). אף אחד עוד לא שיחק בו בטלפון</li>
      <li>ההטיה במצב המצח לא נוסתה על מכשיר. בלי חיישן מקישים: ימין נכון, שמאל דלג</li>
      <li>המספרים של יניב בלוח הטיול הם דוגמה</li>
      <li>המשחק בעברית בלבד. בשלוש השפות האחרות הוא לא מופיע</li>
      <li>פיני עוד לא ראה את שפת העיצוב החדשה. אם היא משתנה אצל יניב, היא משתנה גם כאן</li>
    </ul></div>
  </div>
  <div class="box"><h2>שש שאלות</h2>%s</div>
</div>'''%(NAME,PROTO,shot('run-mid','הירידה','השעון המומלץ')+shot('stamp','נכון','החותמת נוחתת על הקלף')+shot('route','הדרך לפסגה','אסימון לכל קבוצה, שתי תחנות',-120)+shot('win','הפסגה','החותמת של המנצחים',-120),
   ''.join('<div class="q"><b>%d</b><span><strong>%s</strong> %s <em>ההמלצה: %s</em></span></div>'%(i+1,a,b,c) for i,(a,b,c) in enumerate(Q)))
add('Main',NAME+': סיכום ושאלות','sum',0,0,1280,1620,main)
CK=[('הירידה','run','גולש יורד במדרון בסיבובים, והקו נמשך אחריו. חמש השניות האחרונות הן ריצה מהירה דרך חמישה שערי סלאלום עד קו הסיום.',
     ['קוראים במבט: כמה מהמדרון כבר מאחוריו','חמש אחרונות: הקו הופך ענברי, הגולש מאיץ פי ארבעה, שער ותקתוק בכל שנייה','הסוף: חוצה את קו הסיום, דיו ניתז, צופר','פחות תנועה: הגולש עדיין זז, בלי קפיצות','מחיר: קו אחד ועיגול אחד, כלום']),
    ('הכרטיס','pass','כרטיס רכבל מנייר. כל חמש שניות מנוקבת משבצת. במשבצת האחרונה חמש נקודות, ניקוב בכל שנייה. בסוף הכרטיס נקרע.',
     ['קוראים במבט: כמה משבצות נשארו שלמות','חמש אחרונות: הכרטיס מקבל את אור המנורה ורועד, ניקוב חזק בכל שנייה','הסוף: הכרטיס נקרע ונופל, צופר','פחות תנועה: המשבצות מתמלאות בלי רעד','מחיר: כמה מלבנים, כלום. הכי קרוב לשפת הנייר והחותמות']),
    ('כדור השלג','ball','כדור שלג מתגלגל במדרון וגדל. בחמש השניות האחרונות הוא יורד בקטע התלול ומתנפח, ובסוף מתפוצץ ומשאיר שלג על הקלף.',
     ['קוראים במבט: איפה הכדור וכמה הוא גדול','חמש אחרונות: קטע תלול, הכדור גדל מהר ורועד בכל שנייה','הסוף: מתפוצץ, שלג נשאר על המילה, צופר','פחות תנועה: גדל בלי סיבוב, נעלם בלי פיצוץ','מחיר: עיגול אחד וכחמישים חלקיקים לשנייה אחת. הכי מצחיק, הכי פחות מדויק'])]
add('K0-Clocks','השעון: שלוש הצעות','sum',1360,0,1560,970,'''<div class="wb" style="width: 1560px; height: 970px; display: flex; flex-direction: column; gap: 20px">
  <div><p class="k">השעון · לא השמש · באב־טיפוס: שורה בפתיחה ובמסך העצירה מחליפה ביניהם, גם באמצע סיבוב</p><h1 style="font-size: 36px">שלושה שעונים. כולם נקראים בלי מספר, וחמש השניות האחרונות משנות להם את האופי</h1></div>
  <div style="display: grid; grid-template-columns: repeat(3, minmax(0, 1fr)); gap: 20px">%s</div>
  <div class="box"><h2>ההמלצה: הירידה</h2><p>היא היחידה שמספרת סיפור של סקי, והשערים נותנים לחמש השניות האחרונות צורה שרואים גם מהצד השני של השולחן. הכרטיס הוא הבחירה השנייה: הכי שקט, והכי קרוב לשפה של נייר וחותמות. כדור השלג הכי מצחיק בסוף, אבל באמצע הסיבוב קשה לדעת ממנו כמה זמן נשאר. נשקלו ונפסלו: כיסא שעולה על כבל (נראה כמו הדרך לפסגה), כוס שמתמלאת בשלג (לא שייכת לסקי), פתיל בוער (לא שייך לשולחן).</p></div>
</div>'''%''.join('<div class="box"><h2>%s</h2><div style="display: flex; gap: 10px; margin-bottom: 12px">%s%s</div><p style="margin-bottom: 8px">%s</p><ul>%s</ul></div>'%(n,shot(k+'-mid','אמצע הסיבוב','',-40,218,250),shot(k+'-last5','חמש אחרונות','',-40,218,250),d,''.join('<li style="font-size: 14.5px">%s</li>'%x for x in li)) for n,k,d,li in CK))
MOTION=[('מעבר בין מסכים','המנורה זזה למקום החדש. המפה עצמה לא זזה אף פעם','0.6 שניות'),
 ('הקבוצה מגיעה','החדר מחשיך. החותמת של הקבוצה נוחתת מלמעלה: המסך רועד פעם אחת, דיו ניתז, והמנורה מתנדנדת על החוט','0.17 לנחיתה, 1.7 לנדנוד'),
 ('3, 2, 1','כל ספרה נוחתת בתוך טבעת, נעצרת ונעלמת. אין קלף על השולחן עד הסוף, כדי שאף אחד לא יראה את המילה','0.65 לספרה'),
 ('מילה חדשה','קלף נייר מחליק פנימה מהצד ונוחת בסיבוב קטן, קצת מעבר למקום ובחזרה','0.3'),
 ('נכון','גל מהאצבע על המשטח. חותמת בדיו של הקבוצה נוחתת על הקלף. הקלף מתכווץ ועף לערימה. המילה הבאה כבר בדרך','0.12 לחותמת, 0.33 לקלף'),
 ('רצף','הערימה גדלה קלף אחרי קלף, והמנורה מתחזקת. משלוש כתוב כמה ברצף','0.5 לאור'),
 ('דלג','הקלף מחליק החוצה לצד השני. הערימה נעלמת והאור חוזר','0.3'),
 ('חמש שניות אחרונות','לפי השעון: שערים, ניקובים או כדור שמתנפח. בכל שנייה השעון קופץ פעם אחת','0.24 לקפיצה'),
 ('הזמן נגמר','המסך רועד, המנורה מתנדנדת, החדר מחשיך מעט, וכפתורי הקבוצות עולים מלמטה','0.46, ואז 0.34'),
 ('הדרך','האסימון זז על הקו התפור, נקודה אחרי נקודה. בתחנה: דיו בצבע ענבר','0.3 ועוד 0.17 לנקודה'),
 ('הפסגה','החדר מחשיך והחותמת של המנצחים נוחתת. אחריה קלף עם שלושה מספרים, ואז הכפתורים','0.17, ואז 0.34'),
 ('המשימה למפסידים','קלף מתהפך בין המשימות, מאט ונעצר. ואז נחתם בחותמת של המפסידים','כ־4.5 שניות')]
add('M1-Motion','תנועה: מה זז, מתי וכמה זמן','sum',0,1740,1280,980,'''<div class="wb" style="height: 980px; display: flex; flex-direction: column; gap: 20px">
  <div><p class="k">תנועה</p><h1 style="font-size: 36px">נייר זז בקשת, חותמת רק נוחתת, והמפה לא זזה</h1></div>
  <div class="box">%s</div>
  <div style="display: grid; grid-template-columns: repeat(2, minmax(0, 1fr)); gap: 20px">
    <div class="box"><h2>מה לא זז</h2><p>משטח נכון, כפתור דלג והמונים עומדים במקום לאורך כל הסיבוב. האגודל לומד איפה הם. שום דבר לא מעכב את המילה הבאה.</p></div>
    <div class="box"><h2>פחות תנועה</h2><p>כל מעבר הופך לעמעום קצר. אין רעד, אין נדנוד של המנורה, אין דיו. השעון ממשיך לנוע, כי הוא השעון.</p></div>
  </div>
</div>'''%table(['רגע','מה זז','זמן'],MOTION,['200px','auto','210px']))
SOUND=[('מילה חדשה','נייר','החלקה קצרה','—'),('נכון','עץ ותו','נקישת עץ ותו גבוה. ברצף התו עולה בכל מילה','חבטה אחת'),('דלג','עץ עמום','פוף נמוך בלי תו. כשהדילוג עולה נקודה: שתי נקישות','כפולה'),
 ('הכרטיס מנוקב','מתכת ונייר','קליק קטן כל חמש שניות','—'),('חמש שניות אחרונות','עץ','תקתוק יבש פעם בשנייה, שלושת האחרונים חזקים','נקישה'),
 ('הזמן נגמר','צופר','צופר של תחנת רכבל, ארוך, ואז תוף ונפילה. בכרטיס גם קריעה, בכדור גם פיצוץ עמום','חבטה כבדה עם זנב'),
 ('הקבוצה מגיעה','עץ ותוף','חותמת כבדה על השולחן','חבטה כבדה'),('מי ניחש','עץ ותו','נקישה ותו נמוך יותר','חבטה אחת'),
 ('האסימון זז','עץ','נקישת עץ לכל נקודה, ונקישה עמומה בעצירה','נקישה לכל נקודה'),('תחנה','פעמון','שני צלילי פעמון','חבטה אחת'),
 ('הפסגה','תוף, פעמונים, צופר','תוף, שלושה תווים עולים ושתי צפירות קצרות','שלוש מתחזקות'),
 ('המשימה למפסידים','נייר ועץ','דפדוף שמאט, ואז חותמת','נקישות, ואז חבטה כבדה'),('על המצח: נכון / דלג','עץ ותווים / עץ','שני תווים עולים, או שתי נקישות נמוכות. מבדילים בעיניים עצומות','אחת / כפולה')]
add('A1-Sound','צליל ורטט: לכל אירוע','sum',1360,1090,1280,1005,'''<div class="wb" style="height: 1005px; display: flex; flex-direction: column; gap: 20px">
  <div><p class="k">צליל ורטט · לפי העקרונות המשותפים עם יניב</p><h1 style="font-size: 36px">שולחן בבקתה בלילה: נייר, עץ וצופר</h1></div>
  <div class="box">%s</div>
  <div style="display: grid; grid-template-columns: repeat(3, minmax(0, 1fr)); gap: 20px">
    <div class="box"><h2>טוב עולה, רע יורד</h2><p>נכון הוא תו שעולה. דלג הוא עץ בלי תו. הצופר נמוך ונופל. כל התווים באותו סולם של יניב.</p></div>
    <div class="box"><h2>בלי צליל ובלי רטט</h2><p>השעון, החותמת, הערימה, המנורה והרעד אומרים את אותו הדבר. מצב שקט בטלפון משתיק הכול.</p></div>
    <div class="box"><h2>מה חסר</h2><p>באב־טיפוס הכול מסונתז. לגרסה אמיתית צריך ערכה מוקלטת: נייר, עץ, צופר אמיתי, תו מנגן ותוף.</p></div>
  </div>
</div>'''%table(['אירוע','חומר','הצליל','הרטט'],SOUND,['230px','170px','auto','220px']))
add('X1-Access','נגישות, קצוות ושפות','sum',0,2840,1280,765,'''<div class="wb" style="height: 765px; display: flex; flex-direction: column; gap: 20px">
  <div><p class="k">נגישות, מקרי קצה ושפות</p><h1 style="font-size: 36px">הכול חלק מהעיצוב, לא תוספת</h1></div>
  <div style="display: grid; grid-template-columns: repeat(3, minmax(0, 1fr)); gap: 20px">
    <div class="box"><h2>לכל אחד</h2><ul>
      <li>קבוצה היא תמיד צבע, צורה ושם: עיגול כתום, ריבוע כחול, מחומש ירוק, מעוין סגול. אותן צורות וצבעים של המושבים ביניב</li>
      <li>נכון ודלג נבדלים במקום, בגודל, בסמל ובצליל</li>
      <li>טקסט: קרם על המפה או דיו על נייר, תמיד בניגוד גבוה</li>
      <li>טקסט גדול מגדיל את הכיתובים. המילה על הקלף תמיד בגודל המרבי שנכנס</li>
      <li>יד שמאל: דלג והערימה מחליפים צד</li>
      <li>קורא מסך: קבוצה, שניות, מילה, נכון, דלג. הזמן נאמר ב־30, ב־10 ובחמש האחרונות</li>
    </ul></div>
    <div class="box"><h2>מה קורה כש</h2><ul>
      <li>שיחה או יציאה מהאפליקציה: השעון עוצר, המילה מוחלפת, שום נקודה לא הולכת</li>
      <li>עצירה ביד: המילה מוסתרת וחוזרת</li>
      <li>לחיצה כפולה בטעות: 0.26 שניות בלי קלט אחרי כל לחיצה, והרשימה מתקנת את השאר</li>
      <li>ויכוח על מילה: מתקנים ברשימה לפני הדרך. האפליקציה לא שופטת</li>
      <li>שוויון בפסגה: מילה מכריעה. מסביר הכי צעיר בשולחן</li>
      <li>קבוצה אחת: אותו משחק, והתוצאה היא מספר הסיבובים עד הפסגה</li>
      <li>המסך לא נכבה באמצע סיבוב</li>
    </ul></div>
    <div class="box"><h2>עברית בלבד</h2><ul>
      <li>כל הטקסטים של המשחק בעברית בלבד</li>
      <li>באנגלית, ברוסית ובגאורגית המשחק לא מופיע על השולחן, כמו יכולות של גודאורי באתרים אחרים</li>
      <li>יניב, לוח הטיול והמשימות נשארים בכל השפות</li>
      <li>לא עוצבו מסכים מתורגמים. רוסית היא השפה הטבעית הבאה, עם כותב דובר רוסית</li>
    </ul></div>
  </div>
  <div class="box"><h2>מה דוגמה</h2><p>כל ניקוד, רצף ושיא בלוחות, והמספרים של יניב בלוח הטיול. לא נבדקו: המילים, המשימות, התארים, ודוגמת המפה (עין גאורגית צריכה לראות אותה, כמו ביניב).</p></div>
</div>''')
WHY={'תסביר':'אומר מה עושים במילה אחת. ככה כבר מזמינים למשחק: בוא, תסביר.','נו כבר':'מה שהקבוצה צועקת על המסביר. בלי מגדר, שתי מילים קצרות, כיף לצעוק מעבר לשולחן. ההמלצה אם צריך שם אחר.','מה שמו':'מה שכולם אומרים כשהמילה בורחת: זה ה... מה שמו. יבש ושלנו. קצת פחות ברור כהזמנה לשחק.'}
add('N1-Names','השם, ושלושה שמות חלופיים','sum',1360,2215,1280,410,'''<div class="wb" style="height: 410px; display: flex; flex-direction: column; gap: 20px">
  <div><p class="k">השם · במסכים: אליאס (פיני, 3.12.2026), במקום אחד בקוד · בחנויות: אחרי בדיקה משפטית</p><h1 style="font-size: 36px">אם צריך שם אחר בחנות: קצר, בעברית, קל להגיד מעבר לשולחן</h1></div>
  <div style="display: grid; grid-template-columns: repeat(3, minmax(0, 1fr)); gap: 20px">%s</div>
</div>'''%''.join('<div class="box"><div class="sgn">%s</div><p style="margin-top: 14px">%s</p></div>'%(n['name'],WHY[n['name']]) for n in NIGHT['names']))

# ---------------------------------------------------------------- page 2: the screens
F=[[('S1-Setup','setup','פתיחה: המסך הראשון הוא ההתחלה'),('S2-Setup4','setup-4','פתיחה: ארבע קבוצות, שלושה דילוגים חופשיים'),('S3-Packs','packs','חבילות: טעימה מכל חבילה, וכמה מילים נשארו'),('S4-Settings','settings','הגדרות: צליל, רטט, יד שמאל, טקסט גדול, פחות תנועה')],
 [('H1-Hand','hand','העברת הטלפון: החותמת של הקבוצה נוחתת'),('H2-Count','count','3, 2, 1: עוד אין קלף על השולחן'),('H3-HandViolet','hand-violet','הקבוצה הסגולה'),('H4-HandOpen','hand-open','תחנה ראשונה: מילה לכולם'),('H5-HandMime','hand-mime','תחנה שנייה: בלי מילים'),('H6-HandTie','hand-tie','שוויון בפסגה: מילה מכריעה')],
 [('K1-RunStart','run-start','הירידה: תחילת הסיבוב'),('K2-RunMid','run-mid','הירידה: אמצע הסיבוב'),('K3-RunLast5','run-last5','הירידה: חמש שניות אחרונות, בין השערים'),('K4-PassMid','pass-mid','הכרטיס: אמצע הסיבוב'),('K5-PassLast5','pass-last5','הכרטיס: חמש שניות אחרונות'),('K6-BallMid','ball-mid','כדור השלג: אמצע הסיבוב'),('K7-BallLast5','ball-last5','כדור השלג: חמש שניות אחרונות'),('K8-BallEnd','ball-end','כדור השלג: הזמן נגמר, שלג על הקלף')],
 [('R1-Stamp','stamp','נכון: החותמת על הקלף'),('R2-Streak','streak','תשע ברצף: ערימה מלאה ומנורה חזקה'),('R3-Who','who','הזמן נגמר: מי ניחש?'),('R4-Who4','who-4','מי ניחש? ארבע קבוצות'),('R5-Review','review','הרשימה: נוגעים במילה כדי לתקן')],
 [('C1-Route','route','הדרך: הכתומים הגיעו לתחנה'),('C2-Route4','route-4','הדרך: ארבע קבוצות'),('C3-Final','route-final','הדרך: סיבוב אחרון'),('C4-Win','win','הפסגה: החותמת של המנצחים')],
 [('E1-Long','long','ביטוי ארוך'),('E2-Short','short','מילה קצרה: הכי גדול שנכנס'),('E3-Three','three','שלושה דילוגים חופשיים: נשארו שניים'),('E4-Lefty','lefty','יד שמאל: דלג בצד השני'),('E5-Big','big','טקסט גדול'),('E6-Mime','mime','סיבוב בלי מילים: רק פעלים, כל מילה 2'),('E7-Open','open','מילה לכולם: ניחשו, או מילה אחרת'),('E8-Who1','who-1','קבוצה אחת: ניחשתם?'),('E9-Pause','pause','עצירה ביד, עם מתג השעונים'),('E10-Away','pause-away','אחרי שיחה: השעון חיכה, המילה הוחלפה')]]
for r,row in enumerate(F):
    for c,(n,s,t) in enumerate(row):phone(n,s,t,'flow',c,r)
# ---------------------------------------------------------------- page 3: forehead
phone('F1-SetupFh','setup-fh','על המצח: אותה פתיחה, בלי קבוצות','fh',0,0)
for i,(n,s,t) in enumerate([('F2-Place','fh-place','שמים על המצח: הטבעת מתמלאת כשהטלפון זקוף'),('F3-Word','fh-word','המילה על קלף בכל המסך. החדר מסביר'),('F4-Ok','fh-ok','נכון: הבזק בהיר ושני תווים עולים'),('F5-Skip','fh-skip','דלג: הבזק כהה ושתי נקישות'),('F6-Recap','fh-recap','סוף התור: הרשימה והתוצאה')]):
    land(n,s,t,'fh',470+(i%2)*924,(i//2)*510)
# ---------------------------------------------------------------- page 4: the evening hub, the board, the losers' card
for c,(n,s,t) in enumerate([('B1-Hub','hub','הערב: השולחן לפני שמתיישבים'),('B2-Board','board','הלוח של הטיול: שיאים, תארים וערבים'),('B3-Forf','forf','המשימה למפסידים: נשלפה ונחתמה'),('B4-ForfEdit','forf-edit','המשימות: הקבוצה עורכת את הרשימה')]):phone(n,s,t,'night',c,0)
add('B5-Lang','בשפות האחרות: אליאס לא על השולחן','night',1880,0,390,844,'''<div class="ph l" style="box-sizing: border-box; background: #1A2A6C; padding: 54px 16px 52px; display: flex; flex-direction: column; gap: 12px; color: #F7EFD9; font-family: Rubik, system-ui, sans-serif">
  <div style="height: 44px; display: flex; align-items: center; font-size: 28px; font-weight: 800">Evening</div>
  <div style="flex: 1; display: flex; align-items: center; justify-content: center"><div style="width: 108px; height: 150px; border-radius: 10px; background: #E2472F; border: 3px solid #F7EFD9; display: flex; align-items: center; justify-content: center; transform: rotate(-3deg)"><span style="background: #F7EFD9; color: #1A1B25; font: 400 28px 'Suez One', serif; padding: 4px 14px 6px; border-radius: 10px">Yaniv</span></div></div>
  <div style="display: flex; gap: 12px"><div class="gl">Trip board</div><div class="gl">Forfeits</div></div>
  <div style="height: 46px; border-radius: 14px; border: 1.5px dashed rgba(247,239,217,.3); display: flex; align-items: center; justify-content: center; font-size: 13.5px; opacity: .7">Soon: another table game</div>
  <div style="font-size: 12.5px; opacity: .7; text-align: center; direction: rtl">סכמה. הטקסט באנגלית הוא דוגמה שלא נבדקה</div>
</div>''')
add('B6-Night','משימות למפסידים ותארים: הטקסט המלא','night',0,1184,1280,1070,'''<div class="wb" style="height: 1070px; display: flex; flex-direction: column; gap: 20px">
  <div><p class="k">סוף הערב · דוגמאות לקריאה שלך, לא נבדקו</p><h1 style="font-size: 36px">25 משימות למפסידים ו־11 תארים ללוח הטיול</h1><p style="margin-top: 8px">נקודות ובדיחות בלבד. שום דבר שנראה כמו כסף, משפיל, מסוכן או קשור לגלישה. הקבוצה מוחקת ומוסיפה בטלפון.</p></div>
  <div style="display: grid; grid-template-columns: repeat(2, minmax(0, 1fr)); gap: 20px">
    <div class="box"><h2>המשימות</h2><ol>%s</ol></div>
    <div class="box"><h2>התארים</h2>%s<p style="margin-top: 12px; font-size: 14.5px">יניב מזין חמישה, אליאס ארבעה, ושניים משותפים. בוטים לא מקבלים תארים ולא משימות.</p></div>
  </div>
</div>'''%(''.join('<li>%s</li>'%f for f in NIGHT['forfeits']),''.join('<div class="q" style="padding: 9px 0"><b style="background: %s">%s</b><span><strong>%s</strong> <em>%s</em></span></div>'%({'yaniv':'#E2472F','explain':'#1A2A6C','both':'#17824F'}[t['game']],{'yaniv':'י','explain':'א','both':'+'}[t['game']],t['name'],t['line']) for t in NIGHT['titles'])))
# ---------------------------------------------------------------- page 5: the packs
tot=sum(len(p['words'])+len(p['maybe']) for p in PACKS['packs'])
cols=''.join('<div class="box"><h2>%s <span style="font-weight: 400; color: #5B6B7B; font-size: 15px">%s מילים</span></h2><div class="ws">%s%s</div></div>'%(p['name'],num(len(p['words'])+len(p['maybe'])),''.join('<i>%s</i>'%w for w in p['words']),''.join('<i class="m">%s</i>'%w for w in p['maybe'])) for p in PACKS['packs'])
add('W1-Packs','שבע חבילות, %d מילים לדוגמה'%tot,'packs',0,0,1680,1900,'''<div class="wb" style="width: 1680px; height: 1900px; display: flex; flex-direction: column; gap: 20px">
  <div><p class="k">חבילות · דוגמאות לקריאה שלך, לא נבדקו · כתובות על ידינו, שום דבר לא נלקח ממשחק קופסה</p><h1 style="font-size: 36px">%s מילים בשבע חבילות</h1><p style="margin-top: 8px; max-width: 1100px">הכלל: ישראלי בן שלושים מסביר את זה בעשר שניות. כל מה שבספק נמחק. בלי מותגים ובלי שמות של אנשים. מילה בקו מקווקו צריכה החלטה: סלנג, ביטוי, שם מקום, או מילה שלא כולם מכירים. אחרי האישור נכתבות 1,500.</p></div>
  <div style="display: grid; grid-template-columns: repeat(4, minmax(0, 1fr)); gap: 20px; align-items: start">%s</div>
</div>'''%(num(tot),cols))
fb=PACKS['later']
add('W2-Forbidden','בהמשך: חבילת אסור להגיד','packs',1760,0,390,620,'''<div class="ph" style="box-sizing: border-box; height: 620px; background: #1A2A6C; padding: 40px 24px; display: flex; flex-direction: column; gap: 16px; font-family: Rubik, system-ui, sans-serif">
  <div style="background: #FBF5E6; border-radius: 14px; overflow: hidden; color: #1A1B25; box-shadow: 0 5px 0 #EFE5CC, 0 14px 26px rgba(0,0,0,.5)">
    <div style="padding: 26px 18px 16px; text-align: center; font-size: 58px; font-weight: 800; line-height: 1">%s</div>
    <div style="display: flex; flex-direction: column; gap: 0; padding: 0 18px 16px">%s</div>
  </div>
  <div style="color: #F7EFD9; opacity: .7; font-size: 14px; text-align: center">בהמשך · המילה למעלה, ומתחתיה ארבע מילים שאסור להגיד. לא נכתב לה תוכן</div>
</div>'''%(fb['example']['word'],''.join('<div style="display: flex; align-items: center; gap: 10px; height: 46px; border-top: 1px solid rgba(26,27,37,.15); font-size: 21px; font-weight: 700"><span style="width: 22px; height: 22px; border-radius: 50%%; border: 3px solid #E2472F; position: relative; flex: none"><span style="position: absolute; left: -2px; right: -2px; top: 6.5px; height: 3px; background: #E2472F; transform: rotate(-45deg)"></span></span><span>%s</span></div>'%w for w in fb['example']['forbidden'])))

open(os.path.join(P,'g.css'),'w',encoding='utf-8').write('''/* Boards of the canvas "Gudi: אליאס". Phone boards are stills; wide boards are plain documents in the family's type (Rubik) and colours. */
.ph{position:relative;width:390px;height:844px;overflow:hidden;font-family:Rubik,system-ui,sans-serif;direction:rtl;background:#0F1A49;color:#F7EFD9}
.ph.l{direction:ltr}
.ph *{box-sizing:border-box}
.bg{position:absolute;inset:0;width:100%;height:100%;object-fit:cover;display:block}
.num{font-variant-numeric:tabular-nums;direction:ltr;unicode-bidi:isolate}
.gl{flex:1;height:56px;border-radius:16px;background:rgba(9,15,48,.82);border:1.5px solid rgba(247,239,217,.2);display:flex;align-items:center;justify-content:center;color:#F7EFD9;font-weight:700;font-size:15px}
.wb{width:1280px;box-sizing:border-box;padding:56px 60px;background:#F4EFE2;color:#1A1B25;font-family:Rubik,system-ui,sans-serif;direction:rtl}
.wb *{box-sizing:border-box}
.wb h1{font-size:44px;font-weight:800;margin:0;line-height:1.15}
.wb h2{font-size:20px;font-weight:800;margin:0 0 10px}
.wb p{margin:0;font-size:17px;line-height:1.5;color:#3A3B48}
.wb .k{font-size:14px;font-weight:700;color:#1A2A6C;margin:0 0 8px}
.wb .box{background:#FBF5E6;border:1px solid rgba(26,27,37,.12);border-radius:16px;padding:22px 24px}
.wb li{font-size:16px;line-height:1.5;margin:0 0 6px;color:#2A2B38}
.wb ul,.wb ol{margin:0;padding-inline-start:20px}
.wb strong{font-weight:800;color:#1A1B25}
.shot{position:relative;border-radius:16px;overflow:hidden;background:#0F1A49;flex:none}
.shot img{position:absolute;left:0;width:100%;display:block}
.cap{position:absolute;left:0;right:0;bottom:0;padding:26px 14px 12px;color:#F7EFD9;font-size:14px;font-weight:700;background:linear-gradient(rgba(5,8,24,0),rgba(5,8,24,.8))}
.cap small{display:block;font-weight:400;font-size:12.5px;opacity:.9}
.q{display:flex;gap:12px;align-items:flex-start;padding:12px 0;border-top:1px solid rgba(26,27,37,.12)}
.q b{flex:none;width:28px;height:28px;border-radius:8px;background:#1A2A6C;color:#F7EFD9;display:flex;align-items:center;justify-content:center;font-size:14px}
.q span{font-size:16px;line-height:1.45;color:#2A2B38}
.q em{font-style:normal;color:#5A5B6A}
.tb{width:100%;border-collapse:collapse;font-size:15.5px;line-height:1.4;color:#2A2B38}
.tb th{text-align:start;font-size:13px;color:#5A5B6A;font-weight:700;padding:0 10px 8px}
.tb td{padding:9px 10px;border-top:1px solid rgba(26,27,37,.12);vertical-align:top}
.tb td:first-child{font-weight:800;color:#1A1B25}
.sgn{display:inline-block;color:#1A2A6C;font:400 40px/1 "Suez One",Rubik,serif;padding:8px 22px 11px;border-radius:13px;border:4px solid #1A2A6C;transform:rotate(-3deg)}
.ws{display:flex;flex-wrap:wrap;gap:6px}
.ws i{font-style:normal;font-size:14.5px;font-weight:700;color:#1A1B25;background:#EFE5CC;padding:3px 9px;border-radius:6px}
.ws i.m{background:none;border:1.5px dashed #8A8B99;color:#3A3B48}
''')
idx={"v":3,"createdOnFiles":{"v":1,"at":"2026-12-03T19:40:00Z"},"title":"Gudi: "+NAME,"launch":{"view":"canvas","page":"sum"},
 "pages":[{"id":"sum","name":NAME+": סיכום, שעונים ושאלות"},{"id":"flow","name":NAME+": המסכים"},{"id":"fh","name":"על המצח"},{"id":"night","name":"הערב, הלוח והמשימות"},{"id":"packs","name":"החבילות"}],
 "boards":boards,"order":order,"notes":{},"designSystems":[]}
json.dump(idx,open(os.path.join(P,'canvas.json'),'w',encoding='utf-8'),ensure_ascii=False,indent=1)
print(len(order),'boards')
