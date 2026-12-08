/* Draws a card face from art.js as SVG (the stills page, and the reference for CardArt.kt). */
'use strict';
const A = require('./art.js');
const { f } = A;
const SUITC = { S: '#1A1B25', H: '#D63A2B', D: '#2456C9', C: '#17824F' };
const mix = (a, b, t) => { const p = h => [1, 3, 5].map(i => parseInt(h.slice(i, i + 2), 16)); const x = p(a), y = p(b); return '#' + x.map((v, i) => Math.round(v * (1 - t) + y[i] * t).toString(16).padStart(2, '0')).join(''); };
const PAPER = '#FBF5E6';
function roles(s) {
  const suit = SUITC[s] || '#B8770B';
  return { suit, tint: mix(PAPER, suit, .22), panel: mix(PAPER, suit, .07), ink: '#1A1B25', paper: PAPER, gold: '#E8B54A', gold2: '#B8770B', skin: '#F7E0C6', red: '#E2472F', blue: '#2456C9', tint2: '#F4A890' };
}
function layers(list, R) {
  return list.map(l => `<path d="${l.d}" fill="${l.fill ? R[l.fill] : 'none'}"${l.stroke ? ` stroke="${R[l.stroke]}" stroke-width="${l.sw}" stroke-linejoin="round" stroke-linecap="round"` : ''}/>`).join('');
}
const rk = c => c[0] === 'T' ? '10' : c[0];
function index(c, R, s) {
  const t = rk(c), ten = t === '10';
  let g = `<text x="${ten ? 13.4 : 12.6}" y="${ten ? 26.5 : 28}" text-anchor="middle" font-family="Rubik" font-weight="900" font-size="${ten ? 21 : 27}" letter-spacing="${ten ? -1.2 : 0}" fill="${R.suit}">${t}</text>`;
  g += `<path d="${A.pipD(s, 12.6, 38.4, 11)}" fill="${R.suit}"/>`;
  return g + `<g transform="rotate(180 50 73.5)">${g}</g>`;
}
let uid = 0;
function face(c) {
  const s = c[1], R = roles(c[0] === 'X' ? (c[1] === '2' ? 'D' : 'H') : s);
  let g = `<rect x=".5" y=".5" width="99" height="146" rx="11" fill="${PAPER}" stroke="#E6DABB"/>`;
  g += `<rect x="3.5" y="3.5" width="93" height="140" rx="8.5" fill="none" stroke="rgba(26,27,37,.16)" stroke-width=".8"/>`;
  if (c[0] === 'X') {
    const Rj = Object.assign({}, R, { suit: '#B8770B' });
    const jx = `<text x="12.6" y="27" text-anchor="middle" font-family="Rubik" font-weight="900" font-size="25" fill="${Rj.gold2}">0</text>` +
      'JOKER'.split('').map((ch, i) => `<text x="12.6" y="${38 + i * 7.4}" text-anchor="middle" font-family="Rubik" font-weight="800" font-size="7.4" fill="${R.red}">${ch}</text>`).join('');
    const id = 'jc' + (uid++);
    g += `<clipPath id="${id}"><rect x="23" y="8" width="54" height="131" rx="2"/></clipPath>`;
    g += `<rect x="23" y="8" width="54" height="131" rx="2" fill="${mix(PAPER, '#E8B54A', .16)}"/>`;
    g += `<g clip-path="url(#${id})">${layers(A.jester(c[1]), R)}</g>`;
    g += `<rect x="23" y="8" width="54" height="131" rx="2" fill="none" stroke="${Rj.gold2}" stroke-width="1.2"/>`;
    return svg(g + jx + `<g transform="rotate(180 50 73.5)">${jx}</g>`);
  }
  g += index(c, R, s);
  if ('JQK'.includes(c[0])) {
    const id = 'cc' + (uid++);
    g += `<clipPath id="${id}"><rect x="23" y="8" width="54" height="65.5"/></clipPath>`;
    g += `<rect x="23" y="8" width="54" height="131" rx="2" fill="${R.panel}"/>`;
    g += `<g clip-path="url(#${id}b)" stroke="${R.suit}" stroke-opacity=".13" stroke-width=".45">${A.lattice()}</g>`;
    g += `<clipPath id="${id}b"><rect x="23" y="8" width="54" height="131" rx="2"/></clipPath>`;
    const half = `<g clip-path="url(#${id})">${layers(A.COURTS[c[0]](s), R)}</g>`;
    g += half + `<g transform="rotate(180 50 73.5)">${half}</g>`;
    g += `<rect x="23" y="8" width="54" height="131" rx="2" fill="none" stroke="${R.suit}" stroke-width="1.3"/>`;
  } else if (c[0] === 'A') {
    g += `<circle cx="50" cy="73.5" r="25" fill="none" stroke="${R.suit}" stroke-width=".8"/><circle cx="50" cy="73.5" r="22.6" fill="none" stroke="${R.suit}" stroke-width=".4" stroke-dasharray="1 1.6"/>`;
    g += `<path d="${A.pipD(s, 50, 73.5, 34)}" fill="${R.suit}"/>`;
  } else {
    const n = +rk(c), h = A.pipSize(n);
    for (const [x, y] of A.pipRows(n)) g += `<path d="${A.pipD(s, x, y, h, y > 73.6)}" fill="${R.suit}"/>`;
  }
  return svg(g);
}
const svg = g => `<svg viewBox="0 0 100 147" xmlns="http://www.w3.org/2000/svg">${g}</svg>`;
module.exports = { face, roles, SUITC };
if (require.main === module) {
  const codes = process.argv.slice(2);
  const w = 260;
  const html = `<html><head><link href="https://fonts.googleapis.com/css2?family=Rubik:wght@800;900&display=swap" rel="stylesheet"></head><body style="margin:0;background:#1A2A6C;display:flex;flex-wrap:wrap;gap:14px;padding:14px">` + codes.map(c => `<div style="width:${w}px">${face(c)}</div>`).join('') + '</body></html>';
  require('fs').writeFileSync('/tmp/claude-0/s/772225651044/scratchpad/ref/faces.html', html);
}
/* a hand as on a 360 dp phone: five 68 dp cards overlapping, at 2x */
module.exports.hand = codes => `<div style="display:flex;padding:8px 8px 8px 30px">${codes.map((c, i) => `<div style="width:136px;margin-left:-40px;transform:rotate(${(i - 2) * 5}deg);transform-origin:50% 120%">${module.exports.face(c)}</div>`).join('')}</div>`;
