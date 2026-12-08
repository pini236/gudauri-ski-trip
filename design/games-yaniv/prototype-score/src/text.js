/* Every word of the Yaniv prototype, in four languages, and the lift bots' lines.
   Hebrew is the source. English was written with it. Russian and Georgian are drafts that no speaker has read. */
var TXT = {
  he: { real: 'קלפים אמיתיים, אנחנו סופרים', dealer: 'מחלק', undo: 'לבטל סיבוב', players: 'שחקנים', voice: 'הקול שלך', record: 'להחזיק ולהקליט', listen: 'לשמוע', voiceNote: 'ההקלטה נשארת רק בטלפון הזה', yaniv: 'יניב', assaf: 'אסף!', slap: 'הדבק!', turn: 'תורך', deal: 'לחלק', next: 'עוד סיבוב', again: 'עוד משחק', exit: 'יציאה', cont: 'להמשיך',
    sound: 'צלילים', haptic: 'רטט', left: 'יד שמאל', calm: 'פחות תנועה', lang: 'שפה', newgame: 'משחק חדש', me: 'אני', won: 'ניצחת', wonBy: 'ניצחון', upto: 'עד',
    rules: 'חוקי השולחן', yanivAt: 'יניב מ־', penalty: 'אסף עולה', slapdown: 'הדבקה', landings: 'נחיתה מדויקת', lowest: 'הנמוך מקבל 0', jokerSets: 'ג׳וקר בזוג', cards: 'קלפים ביד',
    exact: 'מדויקת', fifties: 'כל 50', off: 'בלי', round: 'סיבוב', total: 'סה״כ', rounds: 'סיבובים', assafs: 'אסף', lands: 'נחיתות', out: 'בחוץ',
    sortRank: 'מיון לפי מספר', sortSuit: 'מיון לפי צורה', pause: 'הפסקה', table: 'טבלת הסיבובים', deckA: 'הקופה', placeA: 'לזרוק לכאן', handSum: 'סכום היד' },
  en: { real: 'Real cards, we keep score', dealer: 'Deals', undo: 'Undo round', players: 'Players', voice: 'Your voice', record: 'Hold to record', listen: 'Listen', voiceNote: 'The recording stays on this phone only', yaniv: 'Yaniv', assaf: 'Assaf!', slap: 'Slap!', turn: 'Your turn', deal: 'Deal', next: 'Next round', again: 'Play again', exit: 'Exit', cont: 'Continue',
    sound: 'Sound', haptic: 'Vibration', left: 'Left hand', calm: 'Less motion', lang: 'Language', newgame: 'New game', me: 'Me', won: 'You won', wonBy: 'Winner', upto: 'To',
    rules: 'Table rules', yanivAt: 'Yaniv at', penalty: 'Assaf costs', slapdown: 'Slapdown', landings: 'Exact landing', lowest: 'Lowest scores 0', jokerSets: 'Joker in a pair', cards: 'Cards in hand',
    exact: 'Exact', fifties: 'Every 50', off: 'Off', round: 'Round', total: 'Total', rounds: 'Rounds', assafs: 'Assafs', lands: 'Landings', out: 'Out',
    sortRank: 'Sort by number', sortSuit: 'Sort by suit', pause: 'Pause', table: 'Round table', deckA: 'The deck', placeA: 'Throw here', handSum: 'Hand total' },
  ru: { real: 'Настоящие карты, мы считаем', dealer: 'Сдаёт', undo: 'Отменить раунд', players: 'Игроки', voice: 'Твой голос', record: 'Держи и говори', listen: 'Послушать', voiceNote: 'Запись остаётся только на этом телефоне', yaniv: 'Янив', assaf: 'Асаф!', slap: 'Клади!', turn: 'Твой ход', deal: 'Раздать', next: 'Ещё раунд', again: 'Ещё игра', exit: 'Выход', cont: 'Продолжить',
    sound: 'Звук', haptic: 'Вибрация', left: 'Левая рука', calm: 'Меньше движения', lang: 'Язык', newgame: 'Новая игра', me: 'Я', won: 'Победа', wonBy: 'Победа', upto: 'До',
    rules: 'Правила стола', yanivAt: 'Янив от', penalty: 'Асаф стоит', slapdown: 'Подкладка', landings: 'Точное попадание', lowest: 'Младшему 0', jokerSets: 'Джокер в паре', cards: 'Карт в руке',
    exact: 'Точно', fifties: 'Каждые 50', off: 'Нет', round: 'Раунд', total: 'Итого', rounds: 'Раунды', assafs: 'Асаф', lands: 'Попадания', out: 'Вне игры',
    sortRank: 'По числу', sortSuit: 'По масти', pause: 'Пауза', table: 'Таблица раундов', deckA: 'Колода', placeA: 'Бросить сюда', handSum: 'Сумма руки' },
  ka: { real: 'ნამდვილი კარტი, ჩვენ ვითვლით', dealer: 'არიგებს', undo: 'რაუნდის გაუქმება', players: 'მოთამაშეები', voice: 'შენი ხმა', record: 'დააჭირე და ჩაწერე', listen: 'მოსმენა', voiceNote: 'ჩანაწერი მხოლოდ ამ ტელეფონში რჩება', yaniv: 'იანივ', assaf: 'ასაფ!', slap: 'დადე!', turn: 'შენი სვლაა', deal: 'დარიგება', next: 'კიდევ რაუნდი', again: 'კიდევ თამაში', exit: 'გასვლა', cont: 'გაგრძელება',
    sound: 'ხმა', haptic: 'ვიბრაცია', left: 'მარცხენა ხელი', calm: 'ნაკლები მოძრაობა', lang: 'ენა', newgame: 'ახალი თამაში', me: 'მე', won: 'მოიგე', wonBy: 'გამარჯვება', upto: 'მდე',
    rules: 'მაგიდის წესები', yanivAt: 'იანივი', penalty: 'ასაფი ღირს', slapdown: 'მიკვრა', landings: 'ზუსტი დაჯდომა', lowest: 'უმცირესს 0', jokerSets: 'ჯოკერი წყვილში', cards: 'კარტი ხელში',
    exact: 'ზუსტი', fifties: 'ყოველი 50', off: 'გამორთული', round: 'რაუნდი', total: 'ჯამი', rounds: 'რაუნდები', assafs: 'ასაფი', lands: 'დაჯდომები', out: 'გარეთ',
    sortRank: 'რიცხვით', sortSuit: 'ფერით', pause: 'პაუზა', table: 'რაუნდების ცხრილი', deckA: 'დასტა', placeA: 'აქ დააგდე', handSum: 'ხელის ჯამი' }
};
/* The lifts speak rarely and dryly: when they call, are caught, catch, win a round, slap a card down, go out,
   win the game, or are left holding a heavy hand. Eight lines each. Hebrew is the product; the rest follow it. */
var LINES = {
  he: {
    kudebi:  { call: 'יניב. לא חיכיתי, לא אחכה.', caught: 'שוב. מי היה מאמין.', 'catch': 'גם שעון מקולקל צודק.', win: 'אמרתי שזה עובד.', slap: 'ראיתם? ראיתם.', out: 'נסגרתי בגלל רוח.', champ: 'מהר וטוב. בעיקר מהר.', stuck: 'עוד רגע הייתי קורא.' },
    soliko:  { call: 'ספרתי פעמיים. יניב.', caught: 'זה לא היה בתוכנית.', 'catch': 'חיכיתי לזה בסבלנות.', win: 'לאט, ובלי הפתעות.', slap: 'במקרה. לא לספר.', out: 'יוצא מסודר.', champ: 'לא מיהרתי לשום מקום.', stuck: 'היה לי קלף אחד מיותר.' },
    sadzele: { call: 'עכשיו אפשר. יניב.', caught: 'חיכיתי יותר מדי.', 'catch': 'למטה תמיד יש מקום.', win: 'היה שווה לחכות.', slap: 'נפל לי מלמעלה.', out: 'מלמעלה רואים הכול. גם את זה.', champ: 'מי שמחכה, מגיע.', stuck: 'עוד סיבוב אחד והייתי שם.' },
    pirveli: { call: 'רגע, זה נחשב? יניב.', caught: 'אה. ככה זה עובד.', 'catch': 'אני? תפסתי?', win: 'פעם ראשונה שלי.', slap: 'לחצתי בטעות.', out: 'היה נחמד, תודה.', champ: 'מזל של מתחילים.', stuck: 'שכחתי שסופרים.' },
    shino:   { call: 'הגעתי. בדרך הארוכה.', caught: 'ניסיתי קיצור דרך. טעות.', 'catch': 'בסוף כולם עוברים אצלי.', win: 'ישר ושטוח, כמו שאני אוהב.', slap: 'זה היה בדרך.', out: 'ממשיך ברגל.', champ: 'לאט, אבל עם כולם.', stuck: 'חיכיתי לקלף שיחבר.' }
  },
  en: {
    kudebi:  { call: 'Yaniv. Never waited, never will.', caught: 'Again. Who knew.', 'catch': 'Even a broken clock.', win: 'Told you it works.', slap: 'You saw that. You saw.', out: 'Closed for wind.', champ: 'Fast and good. Mostly fast.', stuck: 'I was about to call.' },
    soliko:  { call: 'Counted twice. Yaniv.', caught: 'That was not the plan.', 'catch': 'I waited for this.', win: 'Slowly, no surprises.', slap: 'By accident. Tell no one.', out: 'Leaving in order.', champ: 'I was in no hurry.', stuck: 'One card too many.' },
    sadzele: { call: 'Now it is time. Yaniv.', caught: 'I waited too long.', 'catch': 'There is always room below.', win: 'Worth the wait.', slap: 'It fell from above.', out: 'You see it all from up here. This too.', champ: 'Those who wait, arrive.', stuck: 'One more round and I was there.' },
    pirveli: { call: 'Wait, does this count? Yaniv.', caught: 'Oh. So that is how.', 'catch': 'Me? I caught someone?', win: 'My first time.', slap: 'I pressed by mistake.', out: 'It was nice, thanks.', champ: "Beginner's luck.", stuck: 'I forgot we count.' },
    shino:   { call: 'I am here. The long way.', caught: 'Tried a shortcut. Mistake.', 'catch': 'Everyone passes through me.', win: 'Straight and flat, as I like it.', slap: 'It was on the way.', out: 'Walking from here.', champ: 'Slowly, but with everyone.', stuck: 'Waiting for the card that connects.' }
  }
};
var SUITNAMES = { he: { S: 'עלה', H: 'לב', D: 'יהלום', C: 'תלתן', X: 'ג׳וקר' }, en: { S: 'spades', H: 'hearts', D: 'diamonds', C: 'clubs', X: 'joker' } };

/* the test copy's own words: the switch between score displays (the product ships one display and no switch) */
(function () {
  var X = {
    he: { scoreView: 'תצוגת ניקוד', c_drum: 'גלגלי מספרים', c_pad: 'דף ניקוד', c_rank: 'טבלה מדורגת', c_flip: 'לוח מתהפך', c_snow: 'מד שלג', c_lift: 'רכבלים', c_route: 'המסלול של היום', test: 'סיבוב בדיקה' },
    en: { scoreView: 'Score display', c_drum: 'Number wheels', c_pad: 'Score pad', c_rank: 'Ranked table', c_flip: 'Flip board', c_snow: 'Snow stakes', c_lift: 'Lift lines', c_route: "Today's route", test: 'Test round' },
    ru: { scoreView: 'Счёт', c_drum: 'Барабаны', c_pad: 'Блокнот', c_rank: 'Таблица мест', c_flip: 'Табло', c_snow: 'Снегомер', c_lift: 'Канатки', c_route: 'Маршрут (сейчас)', test: 'Пробный раунд' },
    ka: { scoreView: 'ქულები', c_drum: 'ბორბლები', c_pad: 'ფურცელი', c_rank: 'ცხრილი', c_flip: 'დაფა', c_snow: 'თოვლი', c_lift: 'საბაგირო', c_route: 'მარშრუტი (დღეს)', test: 'სატესტო რაუნდი' }
  };
  for (var l in X) for (var k in X[l]) TXT[l][k] = X[l][k];
})();
