#!/usr/bin/env node
/* Writes the card-room deck as stand-alone SVG files: casino/faces/<code>.svg for the 54 faces (AS .. KC, X1, X2), back.svg,
   and the four-colour diamonds and clubs in casino/faces/four/. The drawings are the prototype's own (prototype-casino/src/deck-club.js).
   node design/games-yaniv/casino/tools/export_faces.js */
const fs = require('fs'), path = require('path'); const D = require('../../prototype-casino/src/deck-club.js');
const out = path.join(__dirname, '..', 'faces'); fs.mkdirSync(path.join(out, 'four'), { recursive: true });
let n = 0; const codes = [];
'SHDC'.split('').forEach(s => 'A23456789TJQK'.split('').forEach(r => codes.push(r + s))); codes.push('X1', 'X2');
codes.forEach(c => { fs.writeFileSync(path.join(out, c + '.svg'), D.file(c)); n++; if ('DC'.indexOf(c.charAt(1)) >= 0 && c.charAt(0) !== 'X') fs.writeFileSync(path.join(out, 'four', c + '.svg'), D.file(c, true)); });
fs.writeFileSync(path.join(out, 'back.svg'), D.file('back'));
console.log(n, 'faces, 1 back, 26 four-colour faces in', out);
