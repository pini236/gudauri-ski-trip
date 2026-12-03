/* The second deck of Yaniv, "the card room" (design/games-yaniv/casino/README.md). One generator for all 54 faces and the back:
   the prototype draws its cards with it, and casino/tools/export_faces.js writes the same drawings as stand-alone SVG files.
   Every face is 68 x 100 points. The numerals are outlines taken from Abril Fatface (glyphs-club.js), so a face needs no font.
   In the page the inks are CSS variables (--k the suit, --gi and --gi2 the gold, --paper); a stand-alone file gets plain colours. */
(function (root) {
  'use strict';
  var GL = root.CLUB_GLYPHS || (typeof require === 'function' ? require('./glyphs-club.js') : {});
  /* the four suits on a 24 x 24 grid: the classic shapes, a little sharper than the cloth deck's */
  var SUIT = {
    S: 'M12 1.5C9.6 5.6 2.6 9.3 2.6 14.3c0 2.7 2 4.6 4.5 4.6 1.6 0 3-.8 3.9-2-.2 2.4-1 4.2-2.4 5.6h6.8c-1.4-1.4-2.2-3.2-2.4-5.6.9 1.2 2.3 2 3.9 2 2.5 0 4.5-1.9 4.5-4.6 0-5-7-8.7-9.4-12.8z',
    H: 'M12 21.8C5.5 16.2 2 12.5 2 8.3 2 5.3 4.3 3 7.1 3c2 0 3.8 1.1 4.9 2.9C13.1 4.1 14.9 3 16.9 3 19.7 3 22 5.3 22 8.3c0 4.2-3.5 7.9-10 13.5z',
    D: 'M12 1.5C14 5.6 16.6 9 19.8 12 16.6 15 14 18.4 12 22.5 10 18.4 7.4 15 4.2 12 7.4 9 10 5.6 12 1.5z',
    C: 'M12 1.8a4.6 4.6 0 0 0-4.6 4.6c0 1.2.5 2.4 1.2 3.2A4.6 4.6 0 1 0 11 16.9c-.2 2.3-1 4.2-2.4 5.6h6.8c-1.4-1.4-2.2-3.3-2.4-5.6a4.6 4.6 0 1 0 2.4-7.3c.7-.8 1.2-2 1.2-3.2A4.6 4.6 0 0 0 12 1.8z'
  };
  var STAR8 = 'M12 1l2.7 6.4 6.4-2.5-2.5 6.4L25 14l-6.4 2.7 2.5 6.4-6.4-2.5L12 27l-2.7-6.4-6.4 2.5 2.5-6.4L-1 14l6.4-2.7L2.9 4.9l6.4 2.5z';   // 26 x 26 around (12, 14)
  /* the three small crowns that tell J, Q and K apart beyond the letter: a lily, a coronet with pearls, a crown. 12 wide, around (0, 0) */
  var CROWN = {
    J: '<path d="M0-5.4c1.7 1.9 1.7 4.2 0 6.3-1.7-2.1-1.7-4.4 0-6.3zM-1.5.5c-.6-2.6-3-3.5-4.5-2.1 1.6.2 2.2 1.4 2.4 2.9zM1.5.5c.6-2.6 3-3.5 4.5-2.1-1.6.2-2.2 1.4-2.4 2.9zM-3.6 1.6h7.2v1.3h-7.2zM0 2.9l1.3 1.9h-2.6z"/>',
    Q: '<path d="M-6 1c.4-3 1.2-4.2 2.4-4.2s2 1.2 2.4 2.5C-.9-2.6-.4-4.4 0-4.4s.9 1.8 1.2 3.7c.4-1.3 1.2-2.5 2.4-2.5S5.6-2 6 1zM-6 1.9h12v1.5h-12z"/><circle cx="-3.6" cy="-4.2" r="1.05"/><circle cx="0" cy="-5.5" r="1.15"/><circle cx="3.6" cy="-4.2" r="1.05"/>',
    K: '<path d="M-6 1l-.9-5.4 3.1 2.6L0-5.6l3.8 3.8 3.1-2.6L6 1zM-6 1.9h12v1.5h-12z"/><circle cx="-6.9" cy="-4.9" r=".95"/><circle cx="0" cy="-6.2" r="1.05"/><circle cx="6.9" cy="-4.9" r=".95"/>'
  };
  function f(n) { return (Math.round(n * 100) / 100).toString(); }
  /* one numeral or letter: cap height in points, x is the centre, y the baseline; squeezed to maxW when it is wider */
  function glyph(ch, cx, base, cap, maxW, fill, extra) {
    var g = GL[ch], s = cap / 700, w = (g.x1 - g.x0) * s, sx = maxW && w > maxW ? s * maxW / w : s, ww = (g.x1 - g.x0) * sx;
    return '<path d="' + g.d + '" transform="translate(' + f(cx - ww / 2 - g.x0 * sx) + ' ' + f(base) + ') scale(' + f(sx * 1000) / 1000 + ' ' + f(s * 1000) / 1000 + ')" fill="' + fill + '"' + (extra || '') + '/>';
  }
  function suit(s, cx, cy, size, fill, flip, extra) {
    var k = size / 24;
    return '<path d="' + SUIT[s] + '" transform="translate(' + f(cx) + ' ' + f(cy) + ')' + (flip ? ' rotate(180)' : '') + ' scale(' + f(k * 1000) / 1000 + ') translate(-12 -12)" fill="' + fill + '"' + (extra || '') + '/>';
  }
  function twice(inner) { return inner + '<g transform="rotate(180 34 50)">' + inner + '</g>'; }
  var K = 'var(--k)', GI = 'var(--gi)', GI2 = 'var(--gi2)', PAPER = 'var(--paper)';
  /* the corner index: a jumbo numeral with its suit under it, top left and again, turned, bottom right */
  function index(r, s) {
    var h = r === 'T' ? glyph('1', 6.7, 22.6, 17.5, 4.8, K) + glyph('0', 14.4, 22.6, 17.5, 9.8, K) : glyph(r, 11.6, 22.6, 17.5, 15, K);
    return twice(h + suit(s, 11.6, r === 'Q' ? 35 : 32.8, 11.5, K));
  }
  var COLS = { L: 27.4, C: 34, R: 40.6 }, Y4 = [21, 40.33, 59.67, 79];
  function pips(n, s) {
    var p = [], i;
    function side(ys) { ys.forEach(function (y) { p.push(['L', y], ['R', y]); }); }
    if (n === 2) p = [['C', 21], ['C', 79]];
    if (n === 3) p = [['C', 21], ['C', 50], ['C', 79]];
    if (n === 4) side([21, 79]);
    if (n === 5) { side([21, 79]); p.push(['C', 50]); }
    if (n === 6) side([21, 50, 79]);
    if (n === 7) { side([21, 50, 79]); p.push(['C', 35.5]); }
    if (n === 8) { side([21, 50, 79]); p.push(['C', 35.5], ['C', 64.5]); }
    if (n === 9) { side(Y4); p.push(['C', 50]); }
    if (n === 10) { side(Y4); p.push(['C', 30.7], ['C', 69.3]); }
    for (var h = '', i = 0; i < p.length; i++) h += suit(s, COLS[p[i][0]], p[i][1], 9.6, K, p[i][1] > 50.5);
    return h;
  }
  function ace(s) {
    var big = s === 'S' ? 37 : 30, h = suit(s, 34, s === 'S' ? 48.5 : 50, big, K);
    if (s === 'S') {                                        // the ace of spades carries the maker's mark, as it does in every real deck
      h += suit('S', 34, 49.4, 19, 'none', false, ' stroke="' + PAPER + '" stroke-width="1.5" stroke-linejoin="round"');
      h += '<path d="' + STAR8 + '" transform="translate(34 50.6) scale(.2) translate(-12 -14)" fill="' + GI2 + '"/>';
      'YANIV'.split('').forEach(function (c, i) { h += glyph(c, 34 + (i - 2) * 4.6, 78.6, 3.5, 0, GI); });
      h += '<path d="M22.2 77h-3.4M49.2 77h-3.4" stroke="' + GI + '" stroke-width=".5" fill="none"/>';
    } else h += '<path d="M34 24.2l1.9 2.6-1.9 2.6-1.9-2.6zM34 70.6l1.9 2.6-1.9 2.6-1.9-2.6z" fill="' + GI + '"/>';
    return h;
  }
  /* a court card: a framed panel, the letter as a monogram under its small crown, two ways up like every court card */
  function court(r, s) {
    var cap = r === 'Q' ? 17 : 19, base = r === 'Q' ? 40.2 : 41.6;
    var half = '<g transform="translate(34 15.4)" fill="' + GI + '">' + CROWN[r] + '</g>' +
      glyph(r, 34.7, base + 0.7, cap, 20, GI2) + glyph(r, 34, base, cap, 20, K);
    return '<rect x="21" y="8" width="26" height="84" rx="2.4" fill="' + K + '" fill-opacity=".055"/>' +
      '<rect x="21" y="8" width="26" height="84" rx="2.4" fill="none" stroke="' + GI + '" stroke-width=".9"/>' +
      '<rect x="22.7" y="9.7" width="22.6" height="80.6" rx="1.3" fill="none" stroke="' + K + '" stroke-opacity=".4" stroke-width=".4"/>' +
      twice(half) +
      '<path d="M24 46.6h20M24 53.4h20" stroke="' + GI + '" stroke-width=".55" fill="none"/>' +
      suit(s, 28.9, 50, 5.6, K) + suit(s, 39.1, 50, 5.6, K, true) + '<path d="M34 48.3l1.3 1.7-1.3 1.7-1.3-1.7z" fill="' + GI + '"/>';
  }
  /* the joker: a seal with its worth, 0, and the word down the corner */
  function joker() {
    var idx = '<path d="' + STAR8 + '" transform="translate(11.5 12.6) scale(.5) translate(-12 -14)" fill="' + K + '"/>', rays = '', i, a, r1;
    'JOKER'.split('').forEach(function (c, j) { idx += glyph(c, 11.5, 27.4 + j * 7, 5.3, 6.6, K); });
    for (i = 0; i < 24; i++) { a = i * Math.PI / 12; r1 = i % 2 ? 18.2 : 20.6; rays += 'M' + f(34 + Math.cos(a) * 15.4) + ' ' + f(50 + Math.sin(a) * 15.4) + 'L' + f(34 + Math.cos(a) * r1) + ' ' + f(50 + Math.sin(a) * r1); }
    return twice(idx) + '<path d="' + rays + '" stroke="' + GI + '" stroke-width="1" stroke-linecap="round" fill="none"/>' +
      '<circle cx="34" cy="50" r="13.6" fill="none" stroke="' + GI + '" stroke-width=".9"/><circle cx="34" cy="50" r="11.8" fill="' + K + '"/>' +
      '<circle cx="34" cy="50" r="10.4" fill="none" stroke="' + GI2 + '" stroke-width=".45"/>' + glyph('0', 34, 55.6, 11.2, 0, PAPER);
  }
  function isJoker(code) { return code.charAt(0) === 'X'; }
  function inner(code) {
    if (isJoker(code)) return joker();
    var r = code.charAt(0), s = code.charAt(1), n = r === 'T' ? 10 : +r;
    return index(r, s) + (r === 'A' ? ace(s) : 'JQK'.indexOf(r) >= 0 ? court(r, s) : pips(n, s));
  }
  function face(code) { return '<svg class="cf" viewBox="0 0 68 100" aria-hidden="true">' + inner(code) + '</svg>'; }
  /* the back: deep red, a fine lattice, a gold frame and a seal; the same either way up */
  function backInner(id) {
    return '<defs><linearGradient id="' + id + 'r" x1="0" y1="0" x2="1" y2="1"><stop offset="0" stop-color="#B8161D"/><stop offset="1" stop-color="#7C0B12"/></linearGradient>' +
      '<pattern id="' + id + 'p" width="4.6" height="4.6" patternUnits="userSpaceOnUse" patternTransform="translate(34 50) rotate(45)"><path d="M0 0h4.6M0 0v4.6" stroke="#F3D99A" stroke-opacity=".5" stroke-width=".42" fill="none"/></pattern>' +
      '<linearGradient id="' + id + 'g" x1="0" y1="0" x2="1" y2="1"><stop offset="0" stop-color="#F6E3A6"/><stop offset=".5" stop-color="#C99A3C"/><stop offset="1" stop-color="#F0D689"/></linearGradient></defs>' +
      '<rect x="3.3" y="3.3" width="61.4" height="93.4" rx="4" fill="url(#' + id + 'r)"/><rect x="3.3" y="3.3" width="61.4" height="93.4" rx="4" fill="url(#' + id + 'p)"/>' +
      '<rect x="6.3" y="6.3" width="55.4" height="87.4" rx="2.2" fill="none" stroke="url(#' + id + 'g)" stroke-width=".9"/><rect x="7.9" y="7.9" width="52.2" height="84.2" rx="1.2" fill="none" stroke="#F3D99A" stroke-opacity=".55" stroke-width=".35"/>' +
      '<ellipse cx="34" cy="50" rx="14.2" ry="20.4" fill="#7C0B12"/><ellipse cx="34" cy="50" rx="14.2" ry="20.4" fill="none" stroke="url(#' + id + 'g)" stroke-width="1"/><ellipse cx="34" cy="50" rx="12.2" ry="18.4" fill="none" stroke="#F3D99A" stroke-opacity=".6" stroke-width=".35"/>' +
      '<path d="' + STAR8 + '" transform="translate(34 50) scale(.56) translate(-12 -14)" fill="url(#' + id + 'g)"/><circle cx="34" cy="50" r="2.1" fill="#7C0B12"/>' +
      '<path d="M34 34.2l1.5 2-1.5 2-1.5-2zM34 61.8l1.5 2-1.5 2-1.5-2zM12.4 10.6l1.6 2.1-1.6 2.1-1.6-2.1zM55.6 10.6l1.6 2.1-1.6 2.1-1.6-2.1zM12.4 85.2l1.6 2.1-1.6 2.1-1.6-2.1zM55.6 85.2l1.6 2.1-1.6 2.1-1.6-2.1z" fill="url(#' + id + 'g)"/>';
  }
  function back() { return '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 68 100">' + backInner('b') + '</svg>'; }
  /* stand-alone files: the card's own body and plain colours. four = the four-colour option */
  var INK = { S: '#15110F', H: '#C4161C', D: '#C4161C', C: '#15110F', X1: '#C4161C', X2: '#15110F' }, INK4 = { D: '#1D4FB8', C: '#0E7A45' };
  function body() {
    return '<defs><linearGradient id="pp" x1="0" y1="0" x2=".2" y2="1"><stop offset="0" stop-color="#FFFDF6"/><stop offset="1" stop-color="#F4EEDD"/></linearGradient>' +
      '<linearGradient id="gilt" x1="0" y1="0" x2="1" y2="1"><stop offset="0" stop-color="#9A7631"/><stop offset=".3" stop-color="#F6E3A6"/><stop offset=".55" stop-color="#C99A3C"/><stop offset=".75" stop-color="#FFF2C4"/><stop offset="1" stop-color="#9A7631"/></linearGradient></defs>' +
      '<rect x=".6" y=".6" width="66.8" height="98.8" rx="6.2" fill="url(#pp)" stroke="url(#gilt)" stroke-width="1.2"/>';
  }
  function file(code, four) {
    var k = isJoker(code) ? INK[code] : ((four && INK4[code.charAt(1)]) || INK[code.charAt(1)]), h;
    if (code === 'back') h = body() + backInner('b');
    else h = body() + inner(code).split(K).join(k).split(GI2).join('#D2AE57').split(GI).join('#A97F2B').split(PAPER).join('#FFFDF6');
    return '<svg xmlns="http://www.w3.org/2000/svg" width="272" height="400" viewBox="0 0 68 100">' + h + '</svg>\n';
  }
  var API = { face: face, back: back, file: file, suit: SUIT, star: STAR8 };
  if (typeof module !== 'undefined' && module.exports) module.exports = API; else root.ClubDeck = API;
})(typeof window !== 'undefined' ? window : this);
