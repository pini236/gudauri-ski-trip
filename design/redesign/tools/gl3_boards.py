#!/usr/bin/env python3
"""Group live location, round 3 (17.12.2026; design only, nothing is built).
Brief: docs/handoff/2026-12-17-group-location-card-3/BRIEF.md (Pini's eight comments on page `grp`: every text must say
plainly that it is about sharing LOCATION; the role label in the group sheet; the way from the group page to the members on
the map; option A with every group checked). Handoff: design/handoff/2026-12-15-group-location/README.md, section "Round 3".

Round 3 does not add a parallel set of boards: it rewrites the wording of every board on the page in the sources of rounds
1 and 2 (gl_boards.py, gl2_boards.py: one vocabulary), removes the boards that were no longer true (GL4 the old card, GL16
its large-text version, GL18 and GL35 the two old string tables), and adds:
  GL37  what changed: old and new wording, the three entry options, Pini's questions (Hebrew), the architect's question
  GL38  entry option A: a text button "מיקום חברי הקבוצה"
  GL39  entry option B: the members' faces "נועה, איתי ודנה במפה"
        (GL28 is option C, a small map of the members, recommended; GL12 the same for one group)
  GL40  the role tag in the member row, measured in the four languages with the app's fonts
  GL41  every string of the feature in four languages, with what changed (the single table)
This file also owns the page layout (write_canvas) for all rounds.

Usage:
  python3 design/redesign/tools/gl3_boards.py boards <live canvas.json>        # writes every GL board and the grp page
  python3 design/redesign/tools/gl3_boards.py preview <dir> <live canvas.json>  # plus plain pages for a local screenshot
"""
import os, sys, json, re, io, contextlib
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, HERE)
with contextlib.redirect_stdout(io.StringIO()):
    import gl_boards as G
    import gl2_boards as G2
S, MB, PB, ROOT, OUT = G.S, G.MB, G.PB, G.ROOT, G.OUT
PAGE = G.PAGE
PAGE_NAME = 'מיקום חי בקבוצה · סבב 3: הכל אומר ״מיקום״ (17.12)'
g = G.g
WSTY = G2.WSTY
REMOVED = ['GL4.dc.html', 'GL16.dc.html', 'GL18.dc.html', 'GL35.dc.html']

# ------------------------------------------------------------------ the vocabulary (every changed text; one table)
# key, status, boards, old (he, as shipped or as drawn), he, en, ru, ka
VOC = [
    ('app.loc_pill', 'changed', 'GL5, GL7', 'מיקום משותף עם {group} (בלוח: משותף עם גודאורי 2027)',
     'המיקום שלך משותף עם {group}', 'Your location is shared with {group}', 'Геопозиция видна группе «{group}» (unchanged)', 'მდებარეობა ზიარდება: {group} (unchanged)'),
    ('app.loc_pill_n', 'changed', 'GL9, GL27', 'מיקום משותף עם {n} קבוצות',
     'המיקום שלך משותף עם {n} קבוצות', 'Your location is shared with {n} groups', 'Геопозиция видна группам: {n} (unchanged)', 'მდებარეობა ზიარდება {n} ჯგუფთან (unchanged)'),
    ('app.loc_paused', 'changed', 'GL3, GL27', 'השיתוף עצור',
     'שיתוף המיקום עצור', 'Location sharing paused', 'Показ геопозиции на паузе', 'მდებარეობის გაზიარება შეჩერებულია'),
    ('app.loc_joined', 'changed; now a line under the pill, up to two lines', 'GL6', 'בקבוצה עכשיו גם {name}',
     'המיקום שלך משותף גם עם {name}', 'Your location is now also shared with {name}', 'Ваша геопозиция видна и новому участнику: {name}', 'თქვენი მდებარეობა ახალ წევრსაც უზიარდება: {name}'),
    ('app.loc_on_mountain', 'changed, plural', 'GL1', '{n} על ההר עכשיו',
     'one: חבר אחד משתף מיקום עכשיו · other: {n} חברים משתפים מיקום עכשיו', '{n} sharing their location now', 'Сейчас делятся геопозицией: {n}', 'ახლა მდებარეობას აზიარებს: {n}'),
    ('app.loc_menu_sub', 'changed, plural', 'GL2', '{n} על ההר עכשיו',
     'one: חבר אחד משתף מיקום · other: {n} חברים משתפים מיקום', '{n} sharing location', 'Делятся геопозицией: {n}', 'მდებარეობა ჩანს: {n}'),
    ('app.loc_box_on', 'new (replaces app.loc_me_and)', 'GL12, GL28', 'אני ועוד {n} על ההר',
     'המיקום שלך משותף עם הקבוצה', 'Your location is shared with the group', 'Ваша геопозиция видна группе', 'თქვენი მდებარეობა ჯგუფს უზიარდება'),
    ('app.loc_box_sub', 'new, plural', 'GL12, GL28', 'עד {date}',
     'עד {date} · {n} חברים משתפים גם (one: חבר אחד משתף גם)', 'Until {date} · {n} more sharing', 'До {date} · делятся ещё: {n}', '{date}-მდე · კიდევ აზიარებს: {n}'),
    ('app.loc_open_mountain', 'changed (the label of the small map, C)', 'GL12, GL28', 'פתיחה על ההר',
     'לראות את החברים במפה', 'See the group on the map', 'Группа на карте', 'ჯგუფი რუკაზე'),
    ('app.loc_pause', 'changed', 'GL12, GL28', 'עצירה',
     'עצירת שיתוף המיקום', 'Pause location sharing', 'Остановить показ геопозиции', 'მდებარეობის გაზიარების შეჩერება'),
    ('app.loc_pill_a11y', 'changed', 'GL17', '{text}. פתיחת הקבוצה על ההר',
     '{text}. לראות את החברים במפה', '{text}. See the group on the map', '{text}. Показать группу на карте', '{text}. ჯგუფის ნახვა რუკაზე'),
    ('app.loc_mode_bar', 'changed', 'GL7 to GL10', '{group} · {n} על ההר',
     '{group} · {n} משתפים מיקום', '{group} · {n} sharing location', '{group} · делятся геопозицией: {n}', '{group} · მდებარეობას აზიარებს: {n}'),
    ('app.loc_mode_title', 'new (the board said הקבוצה על ההר)', 'GL7, GL9', 'הקבוצה על ההר',
     'מיקום חברי הקבוצה', 'Where the group is', 'Где группа', 'სად არის ჯგუფი'),
    ('app.loc_offline', 'changed', 'GL13', 'מיקום משותף · אין קליטה',
     'אין קליטה · המיקום לא מתעדכן', 'No signal · location not updating', 'Нет сети · геопозиция не обновляется', 'უკავშიროდ · მდებარეობა არ ახლდება'),
    ('app.loc_outside', 'changed', 'GL13', 'מחוץ לגודאורי · לא נשלח',
     'מחוץ לגודאורי · המיקום לא נשלח', 'Outside Gudauri · location not sent', 'Вне Гудаури · геопозиция не отправляется', 'გუდაურის გარეთ · არ იგზავნება (unchanged)'),
    ('app.loc_hide', 'changed', 'GL14', 'הסתרה הדדית מ{name}',
     'הסתרת מיקום הדדית עם {name}', 'Hide locations from each other: {name}', 'Скрыть геопозиции друг от друга: {name}', 'მდებარეობების ურთიერთ დამალვა: {name}'),
    ('app.loc_hide_sub', 'changed', 'GL14, GL15', 'בלי מיקום, לשני הכיוונים, בכל הקבוצות',
     'המיקום לא יוצג לאף צד, בכל הקבוצות', "Neither of you sees the other's location, in any group", 'Никто из вас не увидит геопозицию другого ни в одной группе', 'ვერცერთი ვერ დაინახავს მეორის მდებარეობას, არცერთ ჯგუფში'),
    ('app.loc_report_hide', 'changed', 'GL15', 'גם הסתרה הדדית',
     'גם הסתרת מיקום הדדית', 'Also hide locations from each other', 'Также скрыть геопозиции друг от друга', 'ასევე მდებარეობების ურთიერთ დამალვა'),
    ('app.loc_card_stop', 'changed (round 2, not shipped)', 'GL21 to GL33', 'אפשר לעצור בכל רגע, בלחיצה על הפס במפה.',
     G2.TX['stop'][0], G2.TX['stop'][1], G2.TX['stop'][2], G2.TX['stop'][3]),
    ('app.loc_join_n', 'changed (round 2, not shipped), plural', 'GL22, GL23', 'לשתף עם {n} קבוצות',
     'לשתף מיקום עם {n} קבוצות (one: לשתף מיקום עם קבוצה אחת)', 'Share location with {n} groups', 'Показывать геопозицию {n} группам', 'მდებარეობის გაზიარება {n} ჯგუფთან'),
    ('app.loc_sheet_sub', 'changed (round 2, not shipped), plural', 'GL27, GL28', 'משותף עם {n} מתוך {m} קבוצות',
     G2.TX['sheet_sub'][0], G2.TX['sheet_sub'][1], G2.TX['sheet_sub'][2], G2.TX['sheet_sub'][3]),
    ('app.loc_change', 'new (replaces app.loc_choose_groups)', 'GL28', 'בחירת קבוצות',
     'שינוי', 'Change', 'Изменить', 'შეცვლა'),
    ('app.loc_card_row_a11y', 'changed (round 2; architect 17.12 condition 4)', 'GL22', '{group}, {members}. ייכלל בשיתוף',
     '{group}, {members}. כלולה בשיתוף. נגיעה מוציאה', '{group}, {members}. Included. Tap to leave out', '{group}, {members}. Включена. Нажмите, чтобы убрать', '{group}, {members}. ჩართულია. შეეხეთ ამოსაღებად'),
    ('app.loc_card_row_out_a11y', 'changed (round 2; architect 17.12 condition 4)', 'GL23', '{group}, לא ישותף',
     '{group}, {members}. לא כלולה. נגיעה מחזירה', '{group}, {members}. Not included. Tap to add back', '{group}, {members}. Не включена. Нажмите, чтобы вернуть', '{group}, {members}. არ არის ჩართული. შეეხეთ დასაბრუნებლად'),
    ('group.admin (role tag)', 'reused, short key', 'GL12, GL40', 'app.g_role_admin: מנהל (ru Администратор, ka ადმინისტრატორი)',
     'מנהל', 'Admin', 'Админ', 'ადმინი'),
]
GONE = ['app.loc_me_and (replaced by app.loc_box_on)', 'app.loc_choose_groups (replaced by app.loc_change)',
        'app.loc_card_out, app.loc_card_back, app.loc_card_out_line, app.loc_card_out_a11y (B, round 2; A has checks)',
        'app.loc_card_who, _what, _when, _until (round 2, once both apps move)']

# every other app.loc_* string, as shipped (they already say location, or say nothing about it): key, he, en, ru, ka
KEEP = ['app.loc_card_title', 'app.loc_join', 'app.loc_not_now', 'app.loc_resume', 'app.loc_until', 'app.loc_near', 'app.loc_in',
        'app.loc_now', 'app.loc_ago_s', 'app.loc_ago_m', 'app.loc_stale', 'app.loc_quiet', 'app.loc_from_you', 'app.loc_updated',
        'app.loc_both', 'app.loc_meet_here', 'app.loc_more_n', 'app.loc_member_a11y', 'app.loc_off_screen_a11y', 'app.loc_no_perm',
        'app.loc_settings', 'app.loc_trip_over', 'app.loc_left_group', 'app.loc_hide_confirm', 'app.loc_report', 'app.loc_report_sub',
        'app.loc_r_harass', 'app.loc_r_unknown', 'app.loc_r_other', 'app.loc_report_send', 'app.loc_invite_hint', 'app.loc_pause_a11y',
        'app.loc_people_on_map', 'app.loc_err_not_sharing', 'app.loc_err_consent_ended', 'app.loc_err_trip_ended', 'app.loc_km', 'app.loc_m',
        'app.loc_report_title', 'app.loc_report_mail_subject', 'app.loc_more_a11y']
NEW2 = [('app.loc_card_title_n', 'title_n'), ('app.loc_card_see', 'see'), ('app.loc_card_see_n', 'see_n'), ('app.loc_card_open', 'open'),
        ('app.loc_card_end', 'end'), ('app.loc_card_end_each', 'end_each'), ('app.loc_card_groups', 'groups'), ('app.loc_card_alone', 'alone'),
        ('app.loc_card_also', 'also_n'), ('app.loc_saved', 'saved'), ('app.loc_failed', 'failed'), ('app.loc_done', 'done'),
        ('app.loc_sheet_title', 'sheet_title'), ('app.loc_not_shared', 'not_shared'), ('app.loc_pause_all', 'pause_all')]


def shipped():
    d = json.load(open(os.path.join(ROOT, 'i18n/strings.json'), encoding='utf8'))['strings']
    def one(v):
        if isinstance(v, dict): return v.get('other') or next(iter(v.values()))
        return v or ''
    return {k: tuple(one(d[k].get(L)) for L in ('he', 'en', 'ru', 'ka')) for k in d if k.startswith('app.loc_')}


# ------------------------------------------------------------------ phone boards of round 3
def gl38(): return G.gl12('he', 'text', groups=2)
def gl39(): return G.gl12('he', 'faces', groups=2)


# ------------------------------------------------------------------ wide boards
def thumb(fn, scale=.5):
    """a phone board drawn small inside a wide board (same parts, scaled; day)"""
    return ('<div style="width: %dpx; height: %dpx; border-radius: 18px; overflow: hidden; position: relative; border: 1px solid rgba(14,34,51,.14); flex: none">'
            '<div style="width: 390px; height: 844px; transform: scale(%s); transform-origin: 0 0; position: absolute; left: 0; top: 0">'
            '<div class="day"><div class="scr" dir="rtl">%s</div></div></div></div>' % (390 * scale, 844 * scale, scale, fn()))


def gl37():
    q = lambda n, tt, r: ('<div style="border: 1px solid rgba(14,34,51,.14); border-radius: 16px; padding: 14px 18px; background: #fff; display: flex; flex-direction: column; gap: 6px">'
                          '<b style="font-size: 17px">%d. %s</b><span style="font-size: 15px; color: #0F5C31"><b>ההמלצה:</b> %s</span></div>' % (n, tt, r))
    pairs = [('GL5', 'הפס במפה', 'משותף עם גודאורי 2027', 'המיקום שלך משותף עם גודאורי 2027'),
             ('GL3', 'עצירה', 'השיתוף עצור', 'שיתוף המיקום עצור'),
             ('GL6', 'חבר חדש', 'בקבוצה עכשיו גם תמר אברהם (על הפס)', 'המיקום שלך משותף גם עם תמר אברהם (שורה מתחת לפס, פעם אחת)'),
             ('GL1', 'מי שעוד לא משתף', '3 על ההר עכשיו · להצטרף למפה', '3 חברים משתפים מיקום עכשיו · לשתף מיקום'),
             ('GL2', 'אריח הקבוצה בתפריט', '3 על ההר עכשיו', '3 חברים משתפים מיקום'),
             ('GL12', 'עמוד הקבוצה, כשאני משתף', 'אני ועוד 3 על ההר · פתיחה על ההר · עצירה', 'המיקום שלך משותף עם הקבוצה · לראות את החברים במפה · עצירת שיתוף המיקום'),
             ('GL28', 'הקישור לגיליון', 'בחירת קבוצות · משותף עם 2 מתוך 4 קבוצות', 'המיקום שלך משותף עם 2 מתוך 4 קבוצות · שינוי'),
             ('GL7', 'החברים במפה', 'הקבוצה על ההר · 4 על ההר · עוד 2 לא על המפה', 'מיקום חברי הקבוצה · 4 משתפים מיקום · עוד 2 לא משתפים מיקום'),
             ('GL8', 'חבר נבחר', 'שנינו על המפה', 'להראות את שנינו'),
             ('GL13', 'קצוות', 'משותף · אין קליטה · מחוץ לגודאורי · לא נשלח · המפה של הקבוצה נסגרה', 'אין קליטה · המיקום לא מתעדכן · מחוץ לגודאורי · המיקום לא נשלח · שיתוף המיקום נפסק'),
             ('GL14', 'הסתרה', 'הסתרה הדדית מנועה כהן · בלי מיקום, לשני הכיוונים', 'הסתרת מיקום הדדית עם נועה כהן · המיקום לא יוצג לאף צד'),
             ('GL22', 'הכפתור בכרטיס', 'לשתף עם 4 קבוצות', 'לשתף מיקום עם 4 קבוצות'),
             ('GL21', 'השורה הרביעית בכרטיס', 'אפשר לעצור בכל רגע, בלחיצה על הפס במפה', 'אפשר לעצור את שיתוף המיקום בכל רגע, בלחיצה על הפס במפה')]
    tr = ''.join('<tr><td style="white-space: nowrap; font-weight: 700">%s</td><td>%s</td><td style="color: #8A2F27; text-decoration: line-through; text-decoration-color: rgba(138,47,39,.45)">%s</td><td style="color: #0F5C31; font-weight: 700">%s</td></tr>' % p for p in pairs)
    opts = ''.join('<div style="display: flex; flex-direction: column; gap: 8px; align-items: center">%s<b style="font-size: 15px">%s</b></div>' % (thumb(f, .46), t)
                   for f, t in ((lambda: G.gl12('he', 'map', 2), 'C · מפה קטנה (GL28) · מומלץ'), (lambda: G.gl12('he', 'text', 2), 'A · טקסט (GL38)'),
                                (lambda: G.gl12('he', 'faces', 2), 'B · הפנים של החברים (GL39)')))
    nogo = ''.join('<li>%s</li>' % x for x in (
        'שיתוף המיקום לא נדלק אף פעם בלי הכרטיס; אף אחד לא מדליק לאדם אחר (גם לא מנהל).',
        'נשלח רק כשהאפליקציה פתוחה והפס על המסך; אף פעם ברקע.',
        'הפס תמיד גלוי כל עוד המיקום נשלח; לחיצה אחת עוצרת.',
        'רק באזור גודאורי. בלי היסטוריה. נגמר יום אחרי הטיול.'))
    return ('<div class="H HW" dir="rtl" style="width: 2300px; height: 1320px; %s">' % WSTY
            + '<p style="font-size: 13px; font-weight: 700; letter-spacing: .04em; color: #6B3FD4">GL37 · סבב 3 (17.12) · מה השתנה ושאלות לפיני</p>'
            '<h1 style="margin: 6px 0 10px">כל טקסט אומר עכשיו שמדובר במיקום</h1>'
            '<p class="lead" style="max-width: 2100px">פיני השאיר שמונה הערות על הדף, וכולן אומרות אותו דבר: מהטקסט לא ברור שמדובר בשיתוף מיקום. '
            'בסבב הזה כל הלוחות בדף, גם של סבב 1, עברו לאוצר מילים אחד שבנוי על המילה ״מיקום״: <b>המיקום שלך משותף</b>, <b>שיתוף המיקום עצור</b>, <b>לשתף מיקום</b>, <b>מיקום חברי הקבוצה</b>. '
            'הכרטיס הישן (GL4, GL16) ושתי טבלאות המחרוזות הישנות (GL18, GL35) הוסרו; כל המחרוזות בטבלה אחת, GL41.</p>'
            '<div style="display: grid; grid-template-columns: 1.25fr 1fr; gap: 36px; margin-top: 22px">'
            '<div><h2 style="margin-bottom: 10px">לפני ואחרי</h2>'
            '<style>.g3t{border-collapse: collapse; width: 100%; font-size: 14.5px; background: #fff} .g3t td,.g3t th{border: 1px solid rgba(14,34,51,.14); padding: 7px 10px; vertical-align: top; text-align: start; line-height: 1.4} .g3t th{background: #E9EEF4}</style>'
            '<table class="g3t"><thead><tr><th>לוח</th><th>איפה</th><th>היה</th><th>עכשיו</th></tr></thead><tbody>' + tr + '</tbody></table>'
            '<h2 style="margin: 20px 0 8px">עוד שני תיקונים</h2><ul style="font-size: 15px; line-height: 1.55; padding-inline-start: 20px; margin: 0">'
            '<li><b>״מנהל״ בשורת החבר (GL12, GL40):</b> התווית עברה לשורת השם, צמוד לשם, באמצע הגובה. השם מתקצר עם שלוש נקודות, התווית אף פעם לא. ברוסית ובגאורגית המילה הקצרה שכבר יש באפליקציה (״Админ״, ״ადმინი״). חבר רגיל: בלי תווית.</li>'
            '<li><b>הכרטיס (GL22 עד GL24):</b> כמו שפיני בחר: A, סימון ליד כל קבוצה, הכל מסומן כשהכרטיס נפתח. הכפתור אומר כמה קבוצות ומתעדכן; ביטול סימון הוא נגיעה אחת בשורה; בלי סימון הכפתור כבוי. B (״להוציא״) הוסר.</li></ul>'
            '<div style="margin-top: 16px; border: 2px solid #C98A1B; background: #FFF6E5; border-radius: 16px; padding: 12px 16px; font-size: 14.5px; line-height: 1.55">'
            '<b>הארכיטקט (17.12): סימון מראש מותר, בתנאים.</b> ההסכמה היא הלחיצה על הכפתור, לא הסימון, ולכן זה לא ״תיבה מסומנת מראש״. התנאים, וכולם מצוירים: '
            '(1) הכפתור אומר את הפעולה ואת המספר (״לשתף מיקום עם 4 קבוצות״), המספר הולך אחרי הסימונים, ובאפס הכפתור כבוי; (2) הכרטיס לא שואל שום דבר אחר (לא הצטרפות, לא כניסה); '
            '(3) כלום לא נשלח ושום הסכמה לא נרשמת לפני הלחיצה, ואז הסכמה אחת לכל קבוצה שנשארה מסומנת; (4) השורה כולה היא מטרת הנגיעה, וקורא המסך אומר ״כלולה בשיתוף, נגיעה מוציאה״; '
            '(5) ״לא עכשיו״ כפתור באותו משקל ולא רושם כלום. אסור: קבוצה שכבר סירבתי לה מסומנת בכרטיס מאוחר יותר.</div>'
            '<h2 style="margin: 18px 0 6px">מה לא משתנה</h2><ul style="font-size: 14.5px; line-height: 1.55; padding-inline-start: 20px; margin: 0">' + nogo + '</ul></div>'
            '<div><h2 style="margin-bottom: 10px">הכניסה מעמוד הקבוצה לחברים במפה: שלוש אפשרויות</h2>'
            '<p style="font-size: 14.5px; line-height: 1.5; margin-bottom: 12px">פיני על GL28: ״פתיחה על ההר״ לא ברור. (ההערה הייתה על הכפתור הזה; גם הקישור שמתחתיו נוסח מחדש.)</p>'
            '<div style="display: flex; gap: 22px; justify-content: space-between">' + opts + '</div>'
            '<h2 style="margin: 22px 0 10px">שאלות לפיני</h2><div style="display: flex; flex-direction: column; gap: 12px">'
            + q(1, 'הכניסה מעמוד הקבוצה לחברים במפה: מפה קטנה עם העיגולים של החברים (C), כפתור ״מיקום חברי הקבוצה״ (A), או הפנים של החברים (B)?',
                'C. רואים מיד שמדובר במיקום ובמי, בלי לקרוא; לחיצה בכל מקום על המפה הקטנה פותחת את המפה הגדולה. היא מצוירת (לא עוד טעינה של ההר).')
            + q(2, 'הנוסח החדש (הטבלה מימין): ״המיקום שלך משותף עם גודאורי 2027״ על הפס, ״שיתוף המיקום עצור״, ״לשתף מיקום״, ״מיקום חברי הקבוצה״. מאשר?',
                'כן. המילה ״מיקום״ בכל שורה, בלי לשון שמסבירה. רוסית וגאורגית עוד לא נקראו בידי דובר.')
            + q(3, 'לשנות אחר כך: גיליון אחד ״שיתוף מיקום״ עם מתג לכל קבוצה (GL27), נפתח מהשורה ״המיקום שלך משותף עם 2 מתוך 4 קבוצות · שינוי״?',
                'כן (שאלה 2 מסבב 2, עוד לא נענתה). עם ארבע קבוצות צריך מקום אחד לראות ולשנות; לחיצה על הפס עדיין עוצרת הכל.')
            + '</div></div></div></div>')


ROLES = [  # language, the shipped key's word, the short key's word (group.admin), a long name
    ('he', 'מנהל', 'מנהל', 'נועה כהן-אברהמי'), ('en', 'Admin', 'Admin', 'Noa Cohen-Avrahami'),
    ('ru', 'Администратор', 'Админ', 'Ноа Коэн-Авраами'), ('ka', 'ადმინისტრატორი', 'ადმინი', 'ნოა კოენ-ავრაამი')]


def gl40():
    """the role tag: before (the shipped bordered box at the row end, its text sat high) and after (beside the name),
    in four languages, with widths measured in the app's fonts (tools: PIL on app/android/.../res/font)"""
    try:
        from PIL import ImageFont
        R = os.path.join(ROOT, 'app/android/app/src/main/res/font/')
        FN = {'he': 'heebo.ttf', 'en': 'heebo.ttf', 'ru': 'plex_sans.ttf', 'ka': 'noto_sans_georgian.ttf'}
        def W(s, L, size, w):
            f = ImageFont.truetype(R + FN[L], size=int(size * 4))
            ax = f.get_variation_axes(); f.set_variation_by_axes([w if b'eight' in a['name'] else a['default'] for a in ax])
            return f.getlength(s) / 4
    except Exception:
        W = lambda s, L, size, w: 0
    fam = {'he': "'Heebo'", 'en': "'Heebo'", 'ru': "'Roboto'", 'ka': "'Noto Sans Georgian'"}
    def row(L, name, tag, after=True):
        d = 'rtl' if L == 'he' else 'ltr'
        av = '<span style="width: 36px; height: 36px; border-radius: 50%%; background: %s; color: #fff; font-weight: 700; display: flex; align-items: center; justify-content: center; flex: none">%s</span>' % (G.COL[0], name[0])
        t = ('<i style="height: 22px; line-height: 22px; border-radius: 11px; padding: 0 8px; background: rgba(14,34,51,.08); font-size: 11.5px; font-weight: 700; color: #5A6573; flex: none; font-style: normal; white-space: nowrap">%s</i>' % tag) if tag else ''
        old = ('<span style="height: 20px; border: 1px solid rgba(14,34,51,.16); border-radius: 9px; padding: 0 7px; font-size: 11px; font-weight: 700; color: #5A6573; line-height: 15px; flex: none; white-space: nowrap">%s</span>' % tag) if tag else ''
        name_line = ('<span style="display: flex; align-items: center; gap: 6px; min-width: 0"><span style="overflow: hidden; text-overflow: ellipsis; white-space: nowrap; min-width: 0; font-size: 15.5px; font-weight: 500">%s</span>%s</span>'
                     % (name, t if after else ''))
        return ('<div dir="%s" style="display: flex; align-items: center; gap: 12px; height: 62px; width: 330px; border-bottom: 1px solid rgba(14,34,51,.12); font-family: %s, sans-serif; color: #0E2233; background: #fff; padding: 0 12px; box-sizing: border-box">%s'
                '<span style="flex: 1; min-width: 0; display: flex; flex-direction: column">%s<span style="font-size: 12.5px; color: #5A6573; display: flex; gap: 3px; align-items: center"><span style="color: #6B3FD4; display: flex">%s</span>%s</span></span>%s'
                '<span style="width: 44px; display: flex; justify-content: center; color: #5A6573; flex: none">%s</span></div>'
                % (d, fam[L], av, name_line, g('pin', 14, 2.2), {'he': 'ליד Kudebi · עכשיו', 'en': 'Near Kudebi · now', 'ru': 'У Kudebi · сейчас', 'ka': 'Kudebi-სთან · ახლა'}[L], '' if after else old, G.MORE))
    cols = ''
    for L, longw, short, longname in ROLES:
        first = {'he': 'נועה כהן', 'en': 'Noa Cohen', 'ru': 'Ноа Коэн', 'ka': 'ნოა კოენი'}[L]
        member = {'he': 'חבר', 'en': 'Member', 'ru': 'Участник', 'ka': 'წევრი'}[L]
        meas = ('<div style="font-size: 13px; line-height: 1.5; color: #3C4753; margin-top: 8px; direction: rtl">״%s״ %d px · ״%s״ %d px (Bold 11.5). שם ארוך עם תווית: %d + 6 + %d מתוך %d. %s</div>'
                % (longw, round(W(longw, L, 11.5, 700) + 16), short, round(W(short, L, 11.5, 700) + 16), round(W(longname, L, 15.5, 500)), round(W(short, L, 11.5, 700) + 16),
                   330 - 24 - 36 - 12 - 44, 'לא נכנס: השם מתקצר בשלוש נקודות, התווית לא.' if W(longname, L, 15.5, 500) + W(short, L, 11.5, 700) + 22 > 330 - 116 else ('על הגבול: אם לא נכנס, השם מתקצר, התווית לא.' if W(longname, L, 15.5, 500) + W(short, L, 11.5, 700) + 22 > 330 - 126 else 'נכנס.')))
        cols += ('<div style="display: flex; flex-direction: column; gap: 6px; width: 330px"><b style="font-size: 16px">%s</b>'
                 '<span style="font-size: 13px; color: #8A2F27">לפני (כמו היום)</span>%s'
                 '<span style="font-size: 13px; color: #0F5C31; margin-top: 8px">אחרי</span>%s%s%s%s%s</div>'
                 % ({'he': 'עברית', 'en': 'English', 'ru': 'Русский', 'ka': 'ქართული'}[L], row(L, first, longw, after=False),
                    row(L, first, short), row(L, longname, short), row(L, first, ''),
                    '<div style="font-size: 12.5px; color: #5A6573; margin-top: 2px; direction: rtl">חבר רגיל (״%s״): בלי תווית. אם פיני רוצה תווית גם לחבר, זה אותו סלוט.</div>' % member, meas))
    fonts = '<link href="https://fonts.googleapis.com/css2?family=Heebo:wght@400;500;700&family=Roboto:wght@400;500;700&family=Noto+Sans+Georgian:wght@400;500;700&display=swap" rel="stylesheet">'
    return ('<div class="H HW" dir="rtl" style="width: 1600px; height: 860px; %s">%s' % (WSTY, fonts)
            + '<p style="font-size: 13px; font-weight: 700; letter-spacing: .04em; color: #6B3FD4">GL40 · התווית ״מנהל״ בשורת החבר</p>'
            '<h2 style="margin: 6px 0 6px">התווית צמודה לשם, באמצע הגובה; השם מתקצר, התווית לא</h2>'
            '<p class="cap" style="margin-bottom: 18px; max-width: 1480px">היום (LivePeople.kt, Members): קופסה של 20 עם מסגרת בסוף השורה, והטקסט בה לא ממורכז לגובה, אז הוא יושב גבוה. ליד עיגול ״על המפה״ זה נראה כמו שני כפתורים. '
            'עכשיו: אותה מילה בתוך גלולה של 22 בלי מסגרת, צמודה לשם באותה שורה; סימן המיקום עובר לשורת המקום. ברוסית ובגאורגית המילה של היום ארוכה (״Администратор״, ״ადმინისტრატორი״), אז המפתח הקצר שכבר קיים: group.admin. '
            'נמדד בגופנים של האפליקציה: Heebo לעברית ולאנגלית, Noto Sans Georgian; לרוסית IBM Plex Sans במקום Roboto של המערכת (Roboto לא בקונטיינר, הרוחב קרוב).</p>'
            '<div style="display: flex; gap: 40px">%s</div></div>' % cols)


def gl41():
    sh = shipped()
    rows = ''
    td = lambda x, ff='': '<td style="direction: ltr; text-align: left%s">%s</td>' % (ff, x)
    for v in VOC:
        rows += ('<tr style="background: #F2FBF4"><td style="direction: ltr; text-align: left; font-family: monospace; font-size: 12.5px">%s</td><td>%s</td><td>%s</td><td style="color: #8A2F27">%s</td><td><b>%s</b></td>%s%s%s</tr>'
                 % (v[0], v[1], v[2], v[3], v[4], td(v[5]), td(v[6], '; font-family: Roboto, sans-serif'), td(v[7], "; font-family: 'Noto Sans Georgian', sans-serif")))
    for k, tk in NEW2:
        x = G2.TX[tk]
        rows += ('<tr><td style="direction: ltr; text-align: left; font-family: monospace; font-size: 12.5px">%s</td><td>new (round 2, not shipped)</td><td>GL21 to GL33</td><td></td><td>%s</td>%s%s%s</tr>'
                 % (k, x[0], td(x[1]), td(x[2], '; font-family: Roboto, sans-serif'), td(x[3], "; font-family: 'Noto Sans Georgian', sans-serif")))
    for k in KEEP:
        if k not in sh: continue
        x = sh[k]
        rows += ('<tr style="color: #3C4753"><td style="direction: ltr; text-align: left; font-family: monospace; font-size: 12.5px">%s</td><td>unchanged (shipped)</td><td></td><td></td><td>%s</td>%s%s%s</tr>'
                 % (k, x[0], td(x[1]), td(x[2], '; font-family: Roboto, sans-serif'), td(x[3], "; font-family: 'Noto Sans Georgian', sans-serif")))
    gone = ''.join('<li style="direction: ltr; text-align: left">%s</li>' % x for x in GONE)
    return ('<div class="H HW" dir="rtl" style="width: 2600px; height: 3500px; box-sizing: border-box; padding: 40px 50px; background: #F6F7F9">'
            + G2.FONTS + '<p style="font-size: 13px; font-weight: 700; letter-spacing: .04em; color: #6B3FD4">GL41 · כל המחרוזות של שיתוף המיקום (סבב 3)</p>'
            '<h2 style="margin: 6px 0 6px">טבלה אחת: מה השתנה (ירוק), מה חדש מסבב 2, ומה נשאר כמו באפליקציה</h2>'
            '<p class="cap" style="margin-bottom: 14px">ב-i18n/strings.json, אזור app; בונה האנדרואיד הוא הבעלים של הקובץ המשותף, כאן רק הטבלה. ריבוי דרך plurals (he one, two, other; ru one, few, many). '
            'עברית ניטרלית במגדר (״שלך״, שמות פועל, ״חברים״ בלשון רבים כמו ״6 חברים״ בראש העמוד). שמות קבוצות ואנשים בתוך bdi. רוסית וגאורגית לבדיקת תוכן: עוד לא נקראו בידי דובר. '
            'כשמילים ארוכות לא נכנסות (רוסית, גאורגית): שם הקבוצה מתקצר עם שלוש נקודות, המילים על המיקום אף פעם לא; השורה על חבר חדש יורדת לשתי שורות.</p>'
            '<style>.gls{border-collapse: collapse; width: 100%%; font-size: 13.5px; background: #fff} .gls td,.gls th{border: 1px solid rgba(14,34,51,.14); padding: 5px 9px; vertical-align: top; text-align: start} .gls th{background: #E9EEF4}</style>'
            '<table class="gls"><thead><tr><th>מפתח</th><th>מצב</th><th>לוחות</th><th>היה (עברית)</th><th>עברית</th><th>English</th><th>Русский</th><th>ქართული</th></tr></thead><tbody>%s</tbody></table>'
            '<h3 style="margin: 16px 0 6px">יוצאים</h3><ul style="font-size: 13.5px">%s</ul></div>' % (rows, gone))


BOARDS = [('GL38', 'עמוד הקבוצה · A טקסט: ״מיקום חברי הקבוצה״ (GL38)', gl38, None, 'he'),
          ('GL39', 'עמוד הקבוצה · B הפנים של החברים (GL39)', gl39, None, 'he')]
WIDE = [('GL37', 'סבב 3 · מה השתנה ושאלות לפיני (GL37)', gl37, 2300, 1320), ('GL40', 'התווית ״מנהל״ בשורת החבר (GL40)', gl40, 1600, 860),
        ('GL41', 'כל המחרוזות בארבע שפות (GL41)', gl41, 2600, 3500)]
MINE = [w[0] + '.dc.html' for w in WIDE] + [b[0] + '.dc.html' for b in BOARDS]

# board titles of rounds 1 and 2 that change with round 3
TITLES = {'GL1': 'גיליון הקבוצה · מי שעוד לא משתף מיקום (GL1)', 'GL2': 'התפריט · כמה חברים משתפים מיקום (GL2)',
          'GL5': 'במפה · הפס: ״המיקום שלך משותף״ (GL5)', 'GL3': 'עצירה · ״שיתוף המיקום עצור״ (GL3)',
          'GL6': 'חבר חדש · שורה אחת מתחת לפס (GL6)', 'GL7': 'מיקום חברי הקבוצה · רשימה וצ׳יפ קצה (GL7)',
          'GL12': 'גיליון הקבוצה · כשהמיקום שלי משותף, C (GL12)', 'GL14': 'פעולות על חבר · הסתרת מיקום ודיווח (GL14)',
          'GL15': 'דיווח · מייל לצוות, והסתרת מיקום הדדית (GL15)'}


def all_boards():
    """(code, title, w, h) of every board on the page, rounds 1 to 3"""
    out = {}
    for code, tt, fn, fx, lang in G.BOARDS + G2.BOARDS + BOARDS: out[code] = (TITLES.get(code, tt), 390, 844)
    for code, tt, fn, w, h in G.WIDE + G2.WIDE + WIDE: out[code] = (TITLES.get(code, tt), w, h)
    return out


def write_canvas(src):
    """one layout for the page: round 3 on top (what changed, then the boards grouped by where they are in the app), the
    history (round 1 and 2 summaries, the comparisons with the real app) at the bottom"""
    j = json.load(open(src, encoding='utf8'))
    for p in j['pages']:
        if p['id'] == PAGE: p['name'] = PAGE_NAME
    B_ = all_boards()
    for fn in [f for f, b in j['boards'].items() if b.get('page') == PAGE]: j['boards'].pop(fn)
    old_order = [f for f in j['order'] if f not in j['boards']]
    j['notes'] = {k: v for k, v in j.get('notes', {}).items() if v.get('page') != PAGE}
    place, y = [], 0
    def note(k, yy, text, w=3200): j['notes'][k] = dict(kind='title1', maxW=w, page=PAGE, x=0, y=yy, text=text)
    note('grp3_t0', -300, 'סבב 3 (17.12): כל טקסט אומר ״מיקום״. הכרטיס כמו שפיני בחר (A, הכל מסומן), הכניסה למפה מעמוד הקבוצה, והתווית ״מנהל״')
    place += [('GL37', 0, 0), ('GL40', 2380, 0)]
    y = 1320 + 420
    rows = [('1 · הכרטיס: A כמו שפיני בחר, הכל מסומן מראש (הארכיטקט: מותר בתנאים, GL37)', ['GL22', 'GL23', 'GL24', 'GL21', 'GL25', 'GL26']),
            ('2 · עמוד הקבוצה: הכניסה לחברים במפה (C מומלץ, A, B) והתווית ״מנהל״', ['GL28', 'GL38', 'GL39', 'GL12', 'GL1', 'GL2']),
            ('3 · במפה: הפס, עצירה, חבר חדש, ומיקום חברי הקבוצה', ['GL5', 'GL3', 'GL6', 'GL7', 'GL8', 'GL9', 'GL10']),
            ('4 · שינוי אחר כך, הסתרה ודיווח, קצוות, שפות וטקסט גדול', ['GL27', 'GL14', 'GL15', 'GL29', 'GL30', 'GL31', 'GL32', 'GL33'])]
    for i, (name, codes) in enumerate(rows):
        note('grp3_t%d' % (i + 1), y - 300, name, 3600)
        for k, c in enumerate(codes): place.append((c, 470 * k, y))
        y += 844 + 480
    note('grp3_t5', y - 300, '5 · מקרי קצה, סימנים שנפגשים, כללים ונגישות')
    place += [('GL13', 0, y), ('GL34', 1900, y)]; y += 980 + 160
    place += [('GL11', 0, y), ('GL17', 2380, y)]; y += 1000 + 420
    note('grp3_t6', y - 300, '6 · כל המחרוזות, טבלה אחת')
    place.append(('GL41', 0, y)); y += 3500 + 420
    note('grp3_t7', y - 300, '7 · היסטוריה: הסיכומים של סבב 1 ושל סבב 2 (בנוסח החדש), ומול האפליקציה האמיתית')
    place += [('GL20', 0, y), ('GL00', 1580, y)]; y += 960 + 160
    place += [('GL36', 0, y), ('GL19', 1580, y)]
    for c, x, yy in place:
        t, w, h = B_[c]
        j['boards'][c + '.dc.html'] = dict(x=x, y=yy, w=w, h=h, title=t, page=PAGE)
    missing = set(B_) - {p[0] for p in place}
    assert not missing, missing
    # the page's boards where the page used to start in the order, in the new order
    first = [c[0] + '.dc.html' for c in place]
    idx = next((i for i, f in enumerate(old_order) if f.startswith('GL')), len(old_order))
    rest = [f for f in j['order'] if f in j['boards'] and f not in first]
    k = sum(1 for f in j['order'][:idx] if f in j['boards'] and f not in first)
    j['order'] = rest[:k] + first + rest[k:]
    open(os.path.join(OUT, 'canvas.json'), 'w', encoding='utf8').write(json.dumps(j, ensure_ascii=False, indent=1) + '\n')


def boards(src):
    G2.load_assets()
    for code, tt, fn, fx, lang in G.BOARDS:
        PB.phone(code + '.dc.html', TITLES.get(code, tt), fn(), night=fx == 'night', fixed=fx, lang=lang)
    for code, tt, fn, w, h in G.WIDE: G.wide_html(code + '.dc.html', TITLES.get(code, tt), fn(), w, h)
    G2.write_boards()
    for code, tt, fn, fx, lang in BOARDS: PB.phone(code + '.dc.html', tt, fn(), night=fx == 'night', fixed=fx, lang=lang)
    for code, tt, fn, w, h in WIDE: G.wide_html(code + '.dc.html', tt, fn(), w, h)
    write_canvas(src)
    for f in REMOVED:
        p = os.path.join(OUT, f)
        if os.path.exists(p): os.remove(p)
    import subprocess
    tracked = set(subprocess.run(['git', 'ls-files', OUT], capture_output=True, text=True, cwd=ROOT).stdout.split())
    known = set(json.load(open(os.path.join(OUT, 'canvas.json'), encoding='utf8'))['boards'])
    for f in os.listdir(OUT):
        rel = os.path.relpath(os.path.join(OUT, f), ROOT)
        if f.endswith('.dc.html') and f not in known and rel not in tracked: os.remove(os.path.join(OUT, f))
    print('wrote', len(all_boards()), 'GL boards to', OUT)


def preview(out):
    os.makedirs(out, exist_ok=True)
    loc = {G.IMG[k]: os.path.join(G.A, v) for k, v in G.LOCAL.items() if k in G.IMG}
    if G2.IMG2.get('cmp2'): loc[G2.IMG2['cmp2']] = os.path.join(G2.ASSETS, 'compare2.jpg')
    for code in all_boards():
        fn = code + '.dc.html'
        s = open(os.path.join(OUT, fn), encoding='utf8').read()
        s = s.replace('<script src="./support.js"></script>', '').replace('<x-dc>', '').replace('</x-dc>', '').replace('<helmet>', '').replace('</helmet>', '')
        s = re.sub(r'<script type="text/x-dc".*?</script>', '', s, flags=re.S)
        s = re.sub(r'/_blob/([0-9a-f]{32})', lambda m: 'file://' + loc.get(m.group(1), '/missing/' + m.group(1)), s)
        for mode in ('day', 'night'):
            open(os.path.join(out, fn.replace('.dc.html', '-%s.html' % mode)), 'w', encoding='utf8').write(s.replace('{{mode}}', mode))


if __name__ == '__main__':
    a = sys.argv[1:] or ['boards']
    if a[0] == 'boards': boards(a[1])
    elif a[0] == 'preview': boards(a[2]); preview(a[1])
