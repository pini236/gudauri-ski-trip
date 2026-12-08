/* A whole card (100 x 147) in one of the three lines, as SVG: paper, the approved corner index (../corners.js, not moved),
   the panel, the figure's upper half and the same half turned over (the joker is one way up).
   node card.js [preview.html]  writes out/<line>-<card>.svg for the canvas, and a preview page when a path is given. */
'use strict';
const fs = require('fs'), path = require('path');
const C = require('../corners.js');
const OLD = require('../render.js');
const DIRS = { a: require('./a.js'), b: require('./b.js'), c: require('./c.js') };
const PAPER = '#FBF5E6', INK = '#1A1B25';
const mix = (a, b, t) => { const p = h => [1, 3, 5].map(i => parseInt(h.slice(i, i + 2), 16)); const x = p(a), y = p(b); return '#' + x.map((v, i) => Math.round(v * (1 - t) + y[i] * t).toString(16).padStart(2, '0')).join(''); };
function roles(code) {
  const joker = code[0] === 'X', suit = joker ? '#B8770B' : OLD.SUITC[code[1]];
  return {
    suit, ink: INK, paper: PAPER, white: '#FFFFFF', gold: '#E8B54A', gold2: '#B8770B', ochre: '#E2A22E', red: '#E2472F', blue: '#2456C9',
    skin: '#F7DCC0', skin2: '#E3B48E', rose: '#F2A28C', lens: '#FFC27A', night: '#0F1A49', hair: '#7A4A1E',
    tint: mix(PAPER, suit, .22), panel: mix(PAPER, suit, .07), sky: mix(PAPER, suit, .15), ridge: mix(PAPER, suit, .36),
    shade: suit === INK ? mix(INK, PAPER, .22) : mix(suit, INK, .32)
  };
}
let uid = 0;
function paint(list, R, defs) {
  return list.map(l => {
    let clip = '';
    if (l.clip) { const id = 'k' + (uid++); defs.push(`<clipPath id="${id}"><path d="${l.clip}"/></clipPath>`); clip = ` clip-path="url(#${id})"`; }
    return `<path d="${l.d}" fill="${l.fill ? R[l.fill] : 'none'}"${l.stroke ? ` stroke="${R[l.stroke]}" stroke-width="${l.sw}" stroke-linejoin="round" stroke-linecap="round"` : ''}${l.op ? ` opacity="${l.op}"` : ''}${clip}/>`;
  }).join('');
}
function card(dir, code) {
  const D = DIRS[dir], joker = code[0] === 'X';
  const R = D.roles(roles(code), code), defs = [], p = D.panel(joker, code);
  const pc = 'p' + (uid++), hc = 'h' + (uid++);
  defs.push(`<clipPath id="${pc}"><path d="${p.clip}"/></clipPath>`, `<clipPath id="${hc}"><rect x="0" y="0" width="100" height="73.5"/></clipPath>`);
  const corner = C.corner(code).map(l => `<path d="${l.d}" fill="${R[l.role]}"/>`).join('');
  let g = `<rect x=".5" y=".5" width="99" height="146" rx="11" fill="${PAPER}" stroke="#E6DABB"/>` + corner + `<g transform="rotate(180 50 73.5)">${corner}</g>`;
  g += paint(p.bg, R, defs);
  if (joker) g += `<g clip-path="url(#${pc})">${paint(D.X(), R, defs)}</g>`;
  else {
    const half = `<g clip-path="url(#${hc})">${paint(D[code[0]](code[1]).concat(p.sash), R, defs)}</g>`;
    g += `<g clip-path="url(#${pc})">${half}<g transform="rotate(180 50 73.5)">${half}</g></g>`;
  }
  g += paint(p.fg, R, defs);
  return `<svg viewBox="0 0 100 147" xmlns="http://www.w3.org/2000/svg"><defs>${defs.join('')}</defs>${g}</svg>`;
}
const FOUR = ['KS', 'QH', 'JD', 'X1'], NUMS = ['3D', '7C', '9H', 'AS', '5H', 'TC'];
module.exports = { card, FOUR, NUMS };
if (require.main === module) {
  const out = path.join(__dirname, 'out'); fs.mkdirSync(out, { recursive: true });
  const bytes = {};
  for (const d of Object.keys(DIRS)) for (const c of FOUR) { const s = card(d, c); bytes[d + '-' + c] = s.length; fs.writeFileSync(path.join(out, `${d}-${c}.svg`), s); }
  for (const c of NUMS) fs.writeFileSync(path.join(out, `n-${c}.svg`), OLD.face(c));
  console.log(JSON.stringify(bytes));
  if (process.argv[2]) {
    const only = process.argv[3] ? process.argv[3].split(',') : Object.keys(DIRS);
    const row = (d, w) => FOUR.map(c => `<div style="width:${w}px">${card(d, c)}</div>`).join('');
    fs.writeFileSync(process.argv[2], `<html><body style="margin:0;background:#1A2A6C;padding:16px;width:1240px">` + only.map(d => `<div style="display:flex;gap:14px;margin-bottom:14px;align-items:flex-end">${row(d, 230)}<div style="display:flex;gap:6px;flex-wrap:wrap;width:160px">${row(d, 68)}</div></div>`).join('') + '</body></html>');
  }
}
/* path data of one figure as the app would carry it (the half, once): bytes */
module.exports.cost = () => { const o = {}; for (const d of Object.keys(DIRS)) { o[d] = {}; for (const c of FOUR) o[d][c] = (c[0] === 'X' ? DIRS[d].X() : DIRS[d][c[0]](c[1])).reduce((n, l) => n + l.d.length + (l.clip ? l.clip.length : 0), 0); } return o; };
