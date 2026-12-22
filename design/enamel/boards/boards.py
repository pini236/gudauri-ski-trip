"""The target boards of the enamel language (design/enamel/README.md): the native screens at 390x844, in Hebrew."""
import json, pathlib, sys
R = pathlib.Path(__file__).resolve().parents[3]; FONTS = pathlib.Path(sys.argv[1]); OUT = pathlib.Path(sys.argv[2])
v = json.load(open(R/'site/data/peak.json'))['views'][0]; runs = {p['key']: p for p in json.load(open(R/'site/data/runs-and-lifts.json'))['pistes']}
def path(a): return 'M' + ' L'.join(f'{a[i]},{a[i+1]}' for i in range(0, len(a), 2))
def mountain(tod='morning', night=False, dim='', hot=None):
    pal = dict(green='#4FD893', blue='#6CB4FF', red='#FF776A', black='#EEF2F6') if night else dict(green='#178A4A', blue='#1B6FDB', red='#D8362C', black='#14171B')
    s = ''
    for l in v['lifts']:
        s += ''.join(f'<path d="{path(w)}" stroke="{"#C9D5E2" if night else "#22303F"}" stroke-width=".9" fill="none"/>' for w in l['wire'])
    for casing in (1, 0):
        for r in v['runs']:
            c = pal[runs.get(r['key'], {}).get('color', 'blue')]; w = 2.1; op = 1
            if hot: op = 1 if r['key'] == hot else .35; w = 4.2 if r['key'] == hot else 1.6
            s += ''.join(f'<path d="{path(q)}" fill="none" stroke-linecap="round" stroke-linejoin="round" opacity="{op}" stroke="{("#081020" if night else "#fff") if casing else c}" stroke-width="{w+2.2 if casing else w}"/>' for q in r['l'])
    return f'<img class="mt" src="{R}/app/android/app/src/main/assets/redesign/img/hero-{tod}.webp"><svg class="mt" viewBox="0 0 390 844">{s}</svg>{dim}'
A = lambda n, st='': f'<img class="art" src="{R}/design/enamel/out/{n}.webp" style="{st}">'
def status(c='#fff'): return f'<div class="sb" style="color:{c}"><b>9:41</b><i></i></div>'
def ring(n, t, c='#FFC02E', s=38, txt=None):
    import math; cc = 2*math.pi*15
    return f'<svg width="{s}" height="{s}" viewBox="0 0 38 38"><circle cx="19" cy="19" r="15" fill="none" stroke="#fff3" stroke-width="5"/><circle cx="19" cy="19" r="15" fill="none" stroke="{c}" stroke-width="5" stroke-dasharray="{cc*n/t} {cc}" transform="rotate(-90 19 19)"/><text x="19" y="23.5" text-anchor="middle" font-family="Fr" font-size="13" font-weight="600" fill="#fff">{txt or n}</text></svg>'
SUN = '<svg width="26" height="26" viewBox="0 0 24 24"><circle cx="12" cy="12" r="5" fill="#FFC02E"/><g stroke="#FFC02E" stroke-width="2.4" stroke-linecap="round"><path d="M12 2v2M12 20v2M2 12h2M20 12h2M5 5l1.4 1.4M17.6 17.6L19 19M5 19l1.4-1.4M17.6 6.4L19 5"/></g></svg>'
TOP = f'<div class="strip top"><div class="cell g">{ring(11,13)}<span><b>11 מתוך 13 פתוחים</b><small>רכבלים · עד 16:00</small></span></div><div class="cell">{SUN}<b class="n">‎−8°</b></div><div class="cell av"><em>נ</em></div></div>'
def dock(rec=''): return '<div class="dock"><div class="cell"><svg width="20" height="20" viewBox="0 0 20 20" fill="none" stroke="#fff" stroke-width="2.4" stroke-linejoin="round"><path d="M2 2h7v9H2zM12 2h6v5h-6zM12 10h6v8h-6zM2 14h7v4H2z"/></svg><b>תפריט</b></div><div class="gap"></div><div class="cell"><b>מסלולים</b><b class="n sf">28</b></div></div><div class="pin"><i></i></div>'
CTL = '<div class="ctl"><div class="on"><svg width="20" height="20" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.4" stroke-linejoin="round"><path d="M12 2l9 5v10l-9 5-9-5V7zM3 7l9 5 9-5M12 12v10"/></svg></div><div><svg width="20" height="20" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.4" stroke-linejoin="round"><path d="M3 5h18v14H3zM3 16l5-5 4 4 3-3 6 5"/></svg></div><div><svg width="20" height="20" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.4" stroke-linejoin="round"><path d="M21 3L3 10l8 3 3 8z"/></svg></div></div>'
TAG = lambda t, st, c='': f'<div class="tag {c}" style="{st}">{t}</div>'
PK = '<div class="pk" style="right:22px;top:180px">Sadzele<br><small>3,307 מ׳</small></div><div class="pk" style="left:76px;top:190px">Bidara<br><small>3,174 מ׳</small></div>'
def phone(name, body, cls=''): return f'<section><h4>{name}</h4><div class="ph {cls}">{body}</div></section>'
def sheet(top, color, title, art, body, sub=''):
    return f'<div class="sheet" style="top:{top}px"><header style="background-color:{color}"><i class="grab"></i><h1>{title}</h1><p>{sub}</p>{A(art)}</header><div class="bd">{body}</div></div>'
def row(a, t, s, e='', ic=''): return f'<div class="row">{ic}<span class="g"><b>{t}</b><small>{s}</small></span>{e}</div>'
def mos(area, col, title, line, art, ast, ink=''): return f'<div class="m {ink}" style="grid-area:{area};--c:{col}">{A(art, ast)}<div><b>{title}</b><small>{line}</small></div></div>'
MENU = f'''<div class="mosaic">
{mos('t','#2440A8','תל אביב ← טביליסי','10 עד 15 בינואר · 4 ימי סקי','trip','width:150px;left:-14px;top:-16px')}
<div class="m dk" style="grid-area:d;--c:#FFC02E"><div class="cnt"><b>19</b><small>ימים לטיסה</small></div></div>
{mos('p','#0B7F77','כרטיס סקי','4 ימים · 390 ₾','skipass','width:92px;left:2px;top:-10px')}
{mos('g','#F0702C','הקבוצה שלי','3 על ההר עכשיו','group','width:104px;left:-4px;top:-8px','dk')}
{mos('l','#A5163B','מזג אוויר ורכבלים','11 מתוך 13 · ‎−8°','lifts','width:120px;left:0;top:-10px')}
{mos('f','#8FD0EA','אוכל','25 מקומות','food','width:88px;left:2px;top:-4px','dk')}
{mos('a','#5E2470','משחקים','7 משחקים','games','width:92px;left:0;top:-2px')}
{mos('y','#0B3F48','הימים שלי','3 ימים · 46.3 ק״מ','days','width:92px;left:0;top:-4px')}
{mos('u','#2F8049','שימושי','73 מקומות','useful','width:84px;left:4px;top:-2px')}
{mos('c','#FFC02E','מצלמות','2 בשידור','cams','width:92px;left:0;top:0','dk')}
</div>'''
def plate(k, code, color, sub): return f'<div class="plate" style="background-color:{color}"><em>{code}</em><span><h1>{k}</h1><p>{sub}</p></span></div>'
prof = '<svg viewBox="0 0 330 120" class="prof"><path d="M0,116 L0,96 Q40,92 74,80 T140,52 T214,30 L330,12 L330,116 Z" fill="#12A79C" opacity=".18"/><path d="M0,96 Q40,92 74,80 T140,52 T214,30 L330,12" fill="none" stroke="#1B6FDB" stroke-width="7" stroke-linecap="round"/><path d="M110,65 Q140,50 176,41" fill="none" stroke="#FFC02E" stroke-width="7"/><circle cx="142" cy="51" r="8" fill="#fff" stroke="#0A1F26" stroke-width="4"/></svg>'
CARD = f'<div class="card" style="top:300px">{plate("Soliko 1","2A","#1B5FC9","כחול · קל · Soliko")}<div class="bd">{prof}<div class="nums"><div><b>2.8</b><small>ק״מ אורך</small></div><div><b>541</b><small>מ׳ ירידה</small></div><div><b>19°</b><small>הקטע התלול</small></div></div><div class="cta">טיסה מעל המסלול</div></div></div>'
def sc(k, code, col, deg, l, on=''):
    a = v['runs'][[r['key'] for r in v['runs']].index(k)]['l']; xs = [x for q in a for x in q[::2]]; ys = [y for q in a for y in q[1::2]]
    x0, y0, w, h = min(xs)-8, min(ys)-8, max(xs)-min(xs)+16, max(ys)-min(ys)+16
    return f'<div class="sc {on}" style="background-color:{col}"><svg viewBox="{x0} {y0} {w} {h}" preserveAspectRatio="xMidYMid meet">' + ''.join(f'<path d="{path(q)}" fill="none" stroke="#fff" stroke-width="{max(w,h)*.06}" stroke-linecap="round" stroke-linejoin="round"/>' for q in a) + f'</svg><em>{code}</em><h2>{k}</h2><p>{deg} · {l}</p></div>'
SHELF = f'<div class="shelf"><div class="chips"><b class="on">לפי קושי</b><b>הארוכים</b><b>בשמש</b><b>חדש העונה</b></div><div class="scs">{sc("Baby","1","#178A4A","7°","160 מ׳")}{sc("Tatra 1","7","#1B5FC9","18°","2.6 ק״מ","on")}{sc("Kudebi 1","5","#C92A23","26°","1.9 ק״מ")}</div><div class="bars">' + ''.join(f'<i style="background:{c};height:{h}px"></i>' for c, h in [('#178A4A',10+i*2) for i in range(5)]+[('#1B5FC9',18+i) for i in range(15)]+[('#C92A23',30+i*2) for i in range(5)]+[('#0A1F26',40+i*2) for i in range(3)]) + '</div></div>'
L = lambda n, t, o=1: row('', n, t, f'<span class="st {"" if o else "off"}">{"פתוח" if o else "סגור"}</span>')
NOW = sheet(250, '#A5163B', 'ההר עכשיו', 'lifts', '<div class="seg"><b class="on">רכבלים</b><b>מזג אוויר</b></div>'+L('Pirveli','רכבל כיסאות · 3 דק׳ · 178 מ׳ למעלה')+L('Soliko','גונדולה · 6 דק׳ · 541 מ׳ למעלה')+L('Goodaura','גונדולה · 6 דק׳ · 544 מ׳ למעלה')+L('Sadzele','רכבל כיסאות · 10 דק׳ · 481 מ׳ למעלה',0)+L('Kudebi','רכבל כיסאות · 6 דק׳ · 298 מ׳ למעלה')+L('Kobi','גונדולה · 9 דק׳ · 610 מ׳ למעלה'), '11 מתוך 13 פתוחים, עודכן לפני 4 דקות')
def av(n, c): return f'<em class="avt" style="background:{c}">{n}</em>'
GRP = sheet(96, '#F0702C', 'גודאורי 2027', 'group', '<div class="seg s4"><b class="on">חברים</b><b>טיסות</b><b>מפגשים</b><b>שיאים</b></div><div class="note"><b>יואב שחר מבקש להצטרף</b><div class="two"><span class="cta">אישור</span><span class="cta o">דחייה</span></div></div>'+row('','נועה כהן','על ההר · ליד Goodaura','<span class="st o">מנהל</span>',av('נ','#5E2470'))+row('','איתי לוי','הלוך 11.1 · XY 455','',av('א','#2F8049'))+row('','דנה מזרחי','הלוך 10.1 · GD 101','',av('ד','#A5163B'))+row('','עומר פרץ','הלוך 10.1 · GD 101','',av('ע','#2440A8')), '6 חברים · 10 עד 15 בינואר').replace('<header style="', '<header class="dk" style="')
TRIP = f'<div class="pass"><div class="ptop" style="background-color:#2440A8"><small>הלוך · יום א׳ 10.1.2027</small><div class="od"><h1>TLV</h1>{A("trip","position:static;width:104px")}<h1>TBS</h1></div></div><div class="pmid"><div><small>המראה</small><b>16:00</b></div><div><small>נחיתה</small><b>20:35</b></div><div><small>טיסה</small><b>XX 101</b></div></div><div class="pend"><b class="big">19</b><span><b>ימים לטיסה</b><small>4 ימי סקי, 11 עד 14.1</small></span></div></div>'
GAMES = '<div class="gh"><h1>משחקים</h1></div><div class="gg">' + ''.join(f'<div class="gt {w}" style="--c:{c}">{A(a,"width:"+s+";left:50%;transform:translateX(-50%);top:14px")}<b>{t}</b></div>' for t, c, a, w, s in [('יניב','#2440A8','g_yaniv','w','176px'),('אליאס','#A5163B','g_alias','','122px'),('הירידה של החבר׳ה','#0B7F77','g_descent','','126px'),('בית הספר לסקי','#FFC02E','g_school','dk','122px'),('איחוד כדורי שלג','#8FD0EA','g_merge','dk','122px')]) + '</div>'
DAY = sheet(300, '#0B3F48', 'יום ג׳, 12 בינואר', 'days', '<div class="nums b"><div><b>12</b><small>ירידות</small></div><div><b>5,545</b><small>מ׳ למטה</small></div><div><b>31.3</b><small>ק״מ גלישה</small></div><div><b>69</b><small>קמ״ש, מרבית</small></div></div><div class="cta">לצפות בסיפור</div>'+row('','השחור הראשון שלך','Sadzele 1 · 12:17','',av('1','#0A1F26'))+row('','הרגע הכי מהיר','69 קמ״ש ב-Tatra 2','',av('2','#1B5FC9'))+row('','הזמן בתורים','13 דק׳ בסך הכול','',av('3','#C98A00')), '3.5 שעות על ההר')
css = f'''@font-face{{font-family:Fr;src:url({FONTS}/fredoka/files/fredoka-hebrew-standard-normal.woff2);font-weight:300 700;font-stretch:75% 125%;unicode-range:U+590-5FF,U+FB1D-FB4F}}@font-face{{font-family:Fr;src:url({FONTS}/fredoka/files/fredoka-latin-standard-normal.woff2);font-weight:300 700;font-stretch:75% 125%;unicode-range:U+0-FF,U+2000-206F,U+2212}}
@font-face{{font-family:Ru;src:url({FONTS}/rubik/files/rubik-hebrew-wght-normal.woff2);font-weight:300 900;unicode-range:U+590-5FF,U+FB1D-FB4F,U+20AA}}@font-face{{font-family:Ru;src:url({FONTS}/rubik/files/rubik-latin-wght-normal.woff2);font-weight:300 900}}'''
html = f'<!doctype html><html dir=rtl lang=he><meta charset=utf8><style>{css}{(pathlib.Path(__file__).parent/"boards.css").read_text()}</style><body>' + ''.join([
 phone('home', mountain()+status()+TOP+PK+TAG('צד Kobi','left:150px;top:226px')+CTL+dock()),
 phone('home-night', mountain('night', True)+status()+TOP+PK+TAG('צד Kobi','left:150px;top:226px')+CTL+dock(), 'night'),
 phone('menu', mountain('morning', dim='<div class="veil"></div>')+status()+TOP+MENU),
 phone('shelf', mountain('after', hot='Tatra 1')+status()+TOP+SHELF),
 phone('run', mountain('noon', hot='Soliko 1')+status()+TOP+CARD),
 phone('now', mountain('morning', dim='<div class="veil"></div>')+status()+TOP+NOW),
 phone('group', mountain('sunset')+status()+GRP),
 phone('group-night', mountain('night', True)+status()+GRP, 'night'),
 phone('trip', mountain('dawn', dim='<div class="veil"></div>')+status()+TRIP),
 phone('games', status()+GAMES, 'games'),
 phone('day', mountain('blue', True)+status()+DAY, ''),
 phone('day-night', mountain('blue', True)+status()+DAY, 'night')]) + '</body></html>'
OUT.write_text(html)
