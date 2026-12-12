/* A proposal, stills only: how the first deck ("ink on cloth and paper", prototype/, untouched) could be lifted inside its own language.
   Same paper, same inks, same index; what changes is the print: a stitched inner rule and the cloth's four-petal mark in two corners,
   a pip cut like a wood block (hatching on its shaded side, a faint second impression), the cloth's medallion on the ace,
   court figures cut as a woodcut in the suit's ink (the Midnight figures, thresholded into ink, hatching and paper),
   a jester moon on the joker, and a back printed with the cloth's own pattern, border and medallion.
   The court and joker cuts are made by a filter here; in the product an illustrator cuts them as flat two-tone vectors.
   lift(code) / liftBack() return one SVG card, 68 x 100. The index uses Rubik (the language's UI face), as the first deck does. */
(function (root) {
  var D = root.NightDeck || require('../../prototype-third/src/deck-night.js');
  var INK = { S: '#1A1B25', H: '#D63A2B', D: '#2456C9', C: '#17824F', X: '#B8770B' }, PAPER = '#FBF5E6', PAPER2 = '#EFE5CC', CREAM = '#F7EFD9';
  var SUITP = {
    S: 'M12 2C9 6.5 3.5 9.5 3.5 14a4.2 4.2 0 0 0 7.3 2.8L9.5 21h5l-1.3-4.2A4.2 4.2 0 0 0 20.5 14C20.5 9.5 15 6.5 12 2z',
    H: 'M12 21C7 16.5 2.5 13 2.5 8.2A4.7 4.7 0 0 1 12 6a4.7 4.7 0 0 1 9.5 2.2C21.5 13 17 16.5 12 21z',
    D: 'M12 2l7.5 10L12 22 4.5 12z',
    C: 'M12 2.5a4.3 4.3 0 0 0-3.6 6.7A4.3 4.3 0 1 0 10.6 16L9.5 21h5l-1.1-5a4.3 4.3 0 1 0 2.2-6.8A4.3 4.3 0 0 0 12 2.5z' };
  var n = 0;
  function hex(c) { return [1, 3, 5].map(function (i) { return parseInt(c.substr(i, 2), 16) / 255; }); }
  function petal(x, y, k, col, op) {          // the cloth's four-petal mark
    return '<g fill="' + col + '" fill-opacity="' + op + '" transform="translate(' + x + ' ' + y + ') scale(' + k + ')"><ellipse cx="0" cy="-7.5" rx="2.6" ry="6"/><ellipse cx="0" cy="7.5" rx="2.6" ry="6"/><ellipse cx="-7.5" cy="0" rx="6" ry="2.6"/><ellipse cx="7.5" cy="0" rx="6" ry="2.6"/><circle r="1.8"/></g>';
  }
  function paperDefs(id) {
    return '<linearGradient id="' + id + 'pp" x1="0" y1="0" x2=".35" y2="1"><stop offset="0" stop-color="' + PAPER + '"/><stop offset="1" stop-color="' + PAPER2 + '"/></linearGradient>' +
      '<filter id="' + id + 'gr" x="0" y="0" width="100%" height="100%"><feTurbulence type="fractalNoise" baseFrequency="1.6" numOctaves="2" seed="' + (3 + n % 7) + '"/><feColorMatrix values="0 0 0 0 .1  0 0 0 0 .08  0 0 0 0 .05  0 0 0 -1.6 .95"/><feComposite in2="SourceGraphic" operator="in"/></filter>' +
      '<filter id="' + id + 'pr" x="-5%" y="-5%" width="110%" height="110%"><feTurbulence type="fractalNoise" baseFrequency=".9" numOctaves="2" seed="' + (5 + n % 5) + '" result="t"/><feDisplacementMap in="SourceGraphic" in2="t" scale=".55" xChannelSelector="R" yChannelSelector="G"/></filter>';
  }
  function paperBase(id) {
    return '<rect width="68" height="100" rx="8" fill="url(#' + id + 'pp)"/><rect width="68" height="100" rx="8" fill="#000" filter="url(#' + id + 'gr)" opacity=".28"/>';
  }
  function frame(id, ink) {                   // a solid hairline and the cloth's stitched line inside it
    return '<g filter="url(#' + id + 'pr)"><rect x="3" y="3" width="62" height="94" rx="5.5" fill="none" stroke="' + ink + '" stroke-opacity=".42" stroke-width=".7"/>' +
      '<rect x="5" y="5" width="58" height="90" rx="4" fill="none" stroke="' + ink + '" stroke-opacity=".38" stroke-width=".6" stroke-dasharray=".4 1.8" stroke-linecap="round"/></g>';
  }
  function index(r, s, ink, small) {
    var t = r === 'T' ? '10' : r;
    return small ? '<text x="4.2" y="19.5" font-family="Rubik,system-ui,sans-serif" font-weight="800" font-size="19" letter-spacing="' + (r === 'T' ? -1.6 : -.6) + '" fill="' + ink + '">' + t + '</text>' +
        '<path transform="translate(5.2 23) scale(.5)" d="' + SUITP[s] + '" fill="' + ink + '"/>'
      : '<text x="' + (r === 'T' ? 5 : 7) + '" y="25.5" font-family="Rubik,system-ui,sans-serif" font-weight="800" font-size="27" letter-spacing="' + (r === 'T' ? -2.5 : -1) + '" fill="' + ink + '">' + t + '</text>' +
        '<path transform="translate(8 32) scale(.708)" d="' + SUITP[s] + '" fill="' + ink + '"/>';
  }
  /* a pip cut like a wood block: the ink, hatching in paper on its lower right, and a faint second impression */
  function pip(id, s, ink, x, y, k) {
    var c = id + 'pc' + (n++), h = '';
    for (var i = -8; i < 30; i += 1.55) h += 'M' + (i) + ' 26L' + (i + 14) + ' 4';
    return '<clipPath id="' + c + '"><path d="' + SUITP[s] + '"/></clipPath><clipPath id="' + c + 'h"><path d="M24 7L24 24L7 24Z"/></clipPath>' +
      '<g transform="translate(' + x + ' ' + y + ') scale(' + k + ')"><path d="' + SUITP[s] + '" fill="' + ink + '" opacity=".16" transform="translate(.5 .35)"/>' +
      '<g filter="url(#' + id + 'pr)"><path d="' + SUITP[s] + '" fill="' + ink + '"/>' +
      '<g clip-path="url(#' + c + ')"><g clip-path="url(#' + c + 'h)"><path d="' + h + '" stroke="' + PAPER + '" stroke-width=".42" fill="none" opacity=".9"/></g></g>' +
      '<path d="' + SUITP[s] + '" fill="none" stroke="' + PAPER + '" stroke-width=".38" stroke-opacity=".75" transform="translate(12 12) scale(.8) translate(-12 -12)"/></g></g>';
  }
  function medal(ink, cx, cy, R) {           // the cloth's medallion, printed on the ace
    var g = '<g fill="none" stroke="' + ink + '" stroke-opacity=".32"><circle cx="' + cx + '" cy="' + cy + '" r="' + R + '" stroke-width=".7"/><circle cx="' + cx + '" cy="' + cy + '" r="' + (R * .94) + '" stroke-width=".55" stroke-dasharray=".35 1.6" stroke-linecap="round"/><circle cx="' + cx + '" cy="' + cy + '" r="' + (R * .74) + '" stroke-width=".6"/></g><g fill="' + ink + '" fill-opacity=".2">';
    for (var a = 0; a < 360; a += 15) g += '<ellipse cx="' + cx + '" cy="' + (cy - R * .84) + '" rx="' + (R * .035) + '" ry="' + (R * .08) + '" transform="rotate(' + a + ' ' + cx + ' ' + cy + ')"/>';
    return g + '</g>';
  }
  /* the court and joker cut: the Midnight figure, read as light and dark: dark prints in ink, the middle tones as hatching, light stays paper */
  function cut(id, code, ink, x, y, w, h, t1, t2) {
    var lv = function (lo, hi) { var t = []; for (var i = 0; i < 50; i++) t.push(i >= lo * 50 && i < hi * 50 ? 1 : 0); return t.join(' '); };
    var fig = D.face(code, { id: id + 'f' }).replace('<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 68 100" class="nf">', '').replace(/<\/svg>$/, '');
    var g = function (fid, tbl) { return '<filter id="' + id + fid + '" x="0" y="0" width="100%" height="100%" color-interpolation-filters="sRGB"><feColorMatrix values=".3 .59 .11 0 0 .3 .59 .11 0 0 .3 .59 .11 0 0 0 0 0 0 1"/><feComponentTransfer><feFuncR type="discrete" tableValues="' + tbl + '"/><feFuncG type="discrete" tableValues="' + tbl + '"/><feFuncB type="discrete" tableValues="' + tbl + '"/></feComponentTransfer></filter>'; };
    var hp = '<pattern id="' + id + 'hp" width="1.5" height="1.5" patternUnits="userSpaceOnUse" patternTransform="rotate(-38)"><rect width="1.5" height=".62" fill="' + ink + '"/></pattern>';
    var vb = '<svg x="' + x + '" y="' + y + '" width="' + w + '" height="' + h + '" viewBox="14 7.5 40 85" preserveAspectRatio="xMidYMid slice">';
    return g('dk', lv(0, t1 || .4)) + g('md', lv(t1 || .4, t2 || .64)) + hp +
      '<mask id="' + id + 'mk" maskUnits="userSpaceOnUse" x="0" y="0" width="68" height="100">' + vb + '<g filter="url(#' + id + 'dk)">' + fig + '</g></svg></mask>' +
      '<mask id="' + id + 'mm" maskUnits="userSpaceOnUse" x="0" y="0" width="68" height="100">' + vb + '<g filter="url(#' + id + 'md)">' + fig + '</g></svg></mask>' +
      '<g filter="url(#' + id + 'pr)"><rect x="' + x + '" y="' + y + '" width="' + w + '" height="' + h + '" fill="url(#' + id + 'hp)" mask="url(#' + id + 'mm)"/>' +
      '<rect x="' + x + '" y="' + y + '" width="' + w + '" height="' + h + '" fill="' + ink + '" mask="url(#' + id + 'mk)"/></g>' +
      '<rect x="' + x + '" y="' + y + '" width="' + w + '" height="' + h + '" rx="1.2" fill="none" stroke="' + ink + '" stroke-width=".8"/>';
  }
  function lift(code) {
    var id = 'L' + code + (n++) + '_', r = code.charAt(0), s = code.charAt(1), joker = r === 'X', ink = INK[joker ? 'X' : s];
    var o = '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 68 100"><defs>' + paperDefs(id) + '</defs>' + paperBase(id) + frame(id, ink);
    if (joker) {
      o += cut(id, code, ink, 19, 7, 43, 86, .28, .54) + '<text x="5.6" y="20" font-family="Rubik,system-ui,sans-serif" font-weight="800" font-size="16" fill="' + ink + '">0</text>' + petal(10.6, 30, .42, ink, .6);
    } else if ('JQK'.indexOf(r) >= 0) {
      o += cut(id, code, ink, 21, 7, 41, 86) + index(r, s, ink, true) + petal(11.5, 87.5, .42, ink, .5);
    } else if (r === 'A') {
      o += medal(ink, 37.5, 58, 22) + index(r, s, ink) + pip(id, s, ink, 16.5, 37, 1.75) + petal(57.5, 11.5, .42, ink, .5);
    } else {
      o += index(r, s, ink) + pip(id, s, ink, 24, 55, 1.54) + petal(57.5, 11.5, .42, ink, .5) + petal(10.5, 88.5, .42, ink, .5);
    }
    return o + '</svg>';
  }
  /* the back: the cloth's own print on red; its border band, and the medallion with an eight-point rosette cut in it */
  function liftBack() {
    var id = 'LB' + (n++) + '_', z = '';
    for (var x = 9.5; x < 58.6; x += 3.2) z += (z ? 'L' : 'M') + x.toFixed(2) + ' ' + (Math.round((x - 9.5) / 3.2) % 2 ? 7.2 : 9.6);
    var rose = ''; for (var a = 0; a < 360; a += 45) rose += '<path d="M34 50L35.8 43.4L34 36.6L32.2 43.4Z" transform="rotate(' + a + ' 34 50)"/>';
    var gouge = ''; for (var b = 22.5; b < 360; b += 45) gouge += '<path d="M34 46.2L34 39.4" transform="rotate(' + b + ' 34 50)"/>';
    return '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 68 100"><defs>' + paperDefs(id) +
      '<linearGradient id="' + id + 'rd" x1="0" y1="0" x2=".4" y2="1"><stop offset="0" stop-color="#E2472F"/><stop offset="1" stop-color="#B32C1B"/></linearGradient>' +
      '<pattern id="' + id + 'pt" width="10.4" height="10.4" patternUnits="userSpaceOnUse" x="3.4" y="3.2">' + petal(5.2, 5.2, .2, CREAM, .5) + '<circle r=".5" fill="' + CREAM + '" fill-opacity=".5"/><circle cx="10.4" r=".5" fill="' + CREAM + '" fill-opacity=".5"/><circle cy="10.4" r=".5" fill="' + CREAM + '" fill-opacity=".5"/><circle cx="10.4" cy="10.4" r=".5" fill="' + CREAM + '" fill-opacity=".5"/></pattern>' +
      '<clipPath id="' + id + 'in"><rect x="12" y="12" width="44" height="76" rx="1.5"/></clipPath></defs>' +
      '<rect width="68" height="100" rx="8" fill="' + PAPER + '"/><rect x="3.2" y="3.2" width="61.6" height="93.6" rx="5" fill="url(#' + id + 'rd)"/>' +
      '<rect width="68" height="100" rx="8" fill="#000" filter="url(#' + id + 'gr)" opacity=".35"/>' +
      '<g transform="translate(.35 .25)" opacity=".16" fill="none" stroke="' + CREAM + '" stroke-width=".7"><rect x="12" y="12" width="44" height="76" rx="1.5"/><circle cx="34" cy="50" r="13"/></g>' +
      '<g filter="url(#' + id + 'pr)"><rect x="12" y="12" width="44" height="76" fill="url(#' + id + 'pt)" clip-path="url(#' + id + 'in)"/>' +
      '<g fill="none" stroke="' + CREAM + '" stroke-width=".7" stroke-opacity=".9"><rect x="6" y="6" width="56" height="88" rx="2.6"/><rect x="12" y="12" width="44" height="76" rx="1.5"/>' +
      '<path d="' + z + '" stroke-linejoin="round"/><path d="' + z + '" transform="rotate(180 34 50)" stroke-linejoin="round"/></g>' +
      '<g fill="' + CREAM + '" fill-opacity=".85"><circle cx="9.5" cy="50" r=".9"/><circle cx="58.5" cy="50" r=".9"/>' + [26, 74].map(function (y) { return '<circle cx="9.1" cy="' + y + '" r=".7"/><circle cx="58.9" cy="' + y + '" r=".7"/>'; }).join('') + '</g>' +
      '<circle cx="34" cy="50" r="15.6" fill="#C73520"/><circle cx="34" cy="50" r="15.6" fill="none" stroke="' + CREAM + '" stroke-width=".9"/>' +
      '<circle cx="34" cy="50" r="14.2" fill="none" stroke="' + CREAM + '" stroke-width=".55" stroke-dasharray=".35 1.5" stroke-linecap="round"/>' +
      medal(CREAM, 34, 50, 12.4).replace(/stroke-opacity=".32"/, 'stroke-opacity=".8"').replace(/fill-opacity=".2"/, 'fill-opacity=".8"') +
      '<g fill="' + CREAM + '">' + rose + '</g><g stroke="#C73520" stroke-width=".45" stroke-linecap="round">' + gouge + '</g><circle cx="34" cy="50" r="2.1" fill="#C73520" stroke="' + CREAM + '" stroke-width=".6"/></g></svg>';
  }
  var API = { lift: lift, liftBack: liftBack };
  if (typeof module === 'object' && module.exports) module.exports = API; else root.ClothLift = API;
})(typeof self !== 'undefined' ? self : this);
