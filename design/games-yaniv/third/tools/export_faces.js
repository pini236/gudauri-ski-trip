#!/usr/bin/env node
/* Writes the Midnight deck as stand-alone SVG files (no font: every letter and number is an outline):
   third/faces/<code>.svg for the 54 faces (AS .. KC, X1, X2), back.svg, and the four-colour diamonds and clubs in third/faces/four/.
   The drawings are the prototype's own (prototype-third/src/deck-night.js + courts-night.js).
   node design/games-yaniv/third/tools/export_faces.js */
const fs = require('fs'), path = require('path'); const D = require('../../prototype-third/src/deck-night.js');
const out = path.join(__dirname, '..', 'faces'); fs.mkdirSync(path.join(out, 'four'), { recursive: true });
let n = 0, m = 0; const codes = [];
'SHDC'.split('').forEach(s => 'A23456789TJQK'.split('').forEach(r => codes.push(r + s))); codes.push('X1', 'X2');
codes.forEach(c => {
  const f = D.file(c, { id: 'm' + c + '_' }); if (/<text|font-family/.test(f)) throw new Error(c + ' depends on a font');
  fs.writeFileSync(path.join(out, c + '.svg'), f); n++;
  if ('DC'.indexOf(c.charAt(1)) >= 0 && c.charAt(0) !== 'X') { fs.writeFileSync(path.join(out, 'four', c + '.svg'), D.file(c, { id: 'm4' + c + '_', four: true })); m++; }
});
fs.writeFileSync(path.join(out, 'back.svg'), D.file('back', { id: 'mbk_' }));
console.log(n, 'faces, 1 back,', m, 'four-colour faces in', out);
