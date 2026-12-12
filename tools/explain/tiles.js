/* The games page's tile rule, one shared rule for both apps (architect condition 5, docs/ARCHITECTURE.md; PAGE-HANDOFF.md).
   Extends the Android rule in LiveGames.kt (GamesRules.order): the first game is the last played, or merge with no history;
   the rest follow the default order. Seven games in Hebrew, six in every other language (alias is Hebrew only). */
'use strict';
(function (root) {
  var DEFAULT_ORDER = ['merge', 'yaniv', 'alias', 'descent', 'school', 'snowball', 'fresh'];
  /* lang: he|en|ru|ka; last: key played last or null; played: keys played at least once (their `חדש` stamp is gone);
     fontScale: Android font scale (iPhone: 1.31 or more when an accessibility size is on). */
  function layout(lang, last, played, fontScale) {
    var all = DEFAULT_ORDER.filter(function (g) { return g !== 'alias' || lang === 'he'; });
    var first = last && all.indexOf(last) >= 0 ? last : 'merge';
    var rest = all.filter(function (g) { return g !== first; });
    var one = fontScale > 1.3, wideTail = !one && rest.length % 2 === 1 ? rest[rest.length - 1] : null;
    return { count: all.length, card: first, grid: rest, columns: one ? 1 : 2, wideTail: wideTail, newStamp: all.filter(function (g) { return (g === 'yaniv' || g === 'alias') && (played || []).indexOf(g) < 0; }) };
  }
  var api = { layout: layout, DEFAULT_ORDER: DEFAULT_ORDER };
  if (typeof module !== 'undefined') module.exports = api; else root.Tiles = api;
})(this);
