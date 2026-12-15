// Renders the season flight (season-flight.html).
//   node design/promo-video/flight-render.mjs sheet [--step .5] [--s .25]     a contact sheet of the 3D flight (fast, low quality)
//   node design/promo-video/flight-render.mjs stills 1.5,8,12 [--s 1]         full quality 3D stills
//   node design/promo-video/flight-render.mjs 3d [--from 0 --to 26] [--part i/n]   the 3D frames -> out/flight/fNNNNN.jpg (slow: software GL)
//   node design/promo-video/flight-render.mjs tiles                            the two camera tiles -> out/flight/tile-*.jpg
//   node design/promo-video/flight-render.mjs final he|en [--from a --to b]    captions over the frames -> out/gudi-new-season-flight-<L>.mp4 and stills
//   node design/promo-video/flight-render.mjs text he|en                       captions on black -> out/flight-text-<L>.mp4 (for the stability tracker)
import { chromium } from 'playwright';
import http from 'node:http'; import { spawn, execFileSync } from 'node:child_process';
import { readFile } from 'node:fs/promises'; import { mkdirSync, existsSync, statSync, writeFileSync } from 'node:fs';
import { join, dirname, extname } from 'node:path'; import { fileURLToPath } from 'node:url';
const HERE = dirname(fileURLToPath(import.meta.url)), ROOT = join(HERE, '../..'), OUT = join(HERE, 'out'), FR = join(OUT, 'flight');
mkdirSync(FR, { recursive: true });
const [cmd = 'sheet', ...rest] = process.argv.slice(2); const opt = (k, d) => { const i = rest.indexOf(k); return i >= 0 ? rest[i + 1] : d; };
const MIME = { '.html': 'text/html', '.js': 'text/javascript', '.css': 'text/css', '.json': 'application/json', '.png': 'image/png', '.jpg': 'image/jpeg', '.ttf': 'font/ttf', '.webp': 'image/webp' };
const srv = http.createServer(async (q, s) => { let b; const p = join(ROOT, decodeURIComponent(q.url.split('?')[0])); try { b = await readFile(p); } catch (e) { s.writeHead(404); s.end(); return; } s.writeHead(200, { 'content-type': MIME[extname(p)] || 'application/octet-stream' }); s.end(b); }).listen(0);
const base = `http://localhost:${srv.address().port}/design/promo-video/season-flight.html`;
const browser = await chromium.launch({ executablePath: process.env.PW_CHROME || '/opt/pw-browsers/chromium', args: ['--use-gl=angle', '--use-angle=swiftshader', '--enable-unsafe-swiftshader', '--ignore-gpu-blocklist'] });
const open = async q => { const page = await browser.newPage({ viewport: { width: 1080, height: 1920 }, deviceScaleFactor: 1 });
  page.on('console', m => { const x = m.text(); if (!/GPU stall|404/.test(x)) console.log('page:', x.slice(0, 1500)); }); page.on('pageerror', e => { console.log('PAGE ERROR', e.message.slice(0, 3000)); process.exitCode = 1; });
  await page.goto(base + '?' + q); await page.evaluate(() => window.ready); return page; };
const FPS = 30, DUR = 26, N = DUR * FPS, fname = n => join(FR, `f${String(n).padStart(5, '0')}.jpg`);
if (cmd === 'sheet') {
  const s = opt('--s', '.25'), step = Number(opt('--step', '.5')), mode = opt('--mode', '3d'), L = opt('--L', 'he'), page = await open(`mode=${mode}&s=${s}&q=0&L=${L}`), files = [];
  const from = Number(opt('--from', 0)), to = Number(opt('--to', DUR));
  for (let t = from; t < to - 1e-6; t += step) { await page.evaluate(t => window.seek(t), t); const f = join(OUT, `sheet-${files.length}.jpg`); await page.screenshot({ path: f, type: 'jpeg', quality: 88 }); files.push(f); }
  const cols = Number(opt('--cols', 9)), w = Number(opt('--w', 216));
  execFileSync('ffmpeg', ['-y', '-loglevel', 'error', ...files.flatMap(f => ['-i', f]), '-filter_complex', files.map((_, i) => `[${i}]scale=${w}:-1[s${i}]`).join(';') + ';' + files.map((_, i) => `[s${i}]`).join('') + `xstack=inputs=${files.length}:layout=${files.map((_, i) => `${(i % cols) * w}_${Math.floor(i / cols) * Math.round(w * 16 / 9)}`).join('|')}:fill=black`, '-q:v', '3', join(OUT, opt('--o', 'sheet.jpg'))]);
  console.log('sheet', files.length, 'frames');
} else if (cmd === 'stills') {
  const page = await open(`mode=${opt('--mode', '3d')}&s=${opt('--s', '1')}&L=${opt('--L', 'he')}`);
  for (const t of rest[0].split(',').map(Number)) { const t0 = Date.now(); await page.evaluate(t => window.seek(t), t); await page.screenshot({ path: join(OUT, `flight-t${t}.jpg`), type: 'jpeg', quality: 92 }); console.log('t', t, Date.now() - t0, 'ms'); }
} else if (cmd === 'tiles') {
  const page = await open('mode=3d&s=.6');
  for (const id of ['soliko', 'kudebi']) { await page.evaluate(id => window.view(id, 'sunrise'), id); await page.screenshot({ path: join(FR, `tile-${id}.jpg`), type: 'jpeg', quality: 93, timeout: 240000 }); }
} else if (cmd === 'view') {   // view '<json {cam,tgt,fov}>' <env> <name> [--s .5]: one free view with the front lines drawn (for composing a shot)
  const page = await open('mode=3d&s=' + opt('--s', '.5')); await page.evaluate(([v, e]) => window.view(v, e), [JSON.parse(rest[0]), rest[1]]); await page.screenshot({ path: join(OUT, `view-${rest[2]}.jpg`), type: 'jpeg', quality: 90 });
} else if (cmd === '3d') {
  const [pi, pn] = opt('--part', '0/1').split('/').map(Number), a = Math.round(Number(opt('--from', 0)) * FPS), b = Math.round(Number(opt('--to', DUR)) * FPS);
  const page = await open('mode=3d&s=' + opt('--s', '1')); const t0 = Date.now(); let done = 0;
  for (let n = a; n < b; n++) { if (n % pn !== pi || (existsSync(fname(n)) && !rest.includes('--force'))) continue;
    await page.evaluate(t => window.seek(t), n / FPS); await page.screenshot({ path: fname(n), type: 'jpeg', quality: 97 }); done++;
    if (done % 20 === 0) console.log(`part ${pi}: ${done} frames, ${((Date.now() - t0) / done / 1000).toFixed(1)} s/frame`); }
  console.log('part', pi, 'done', done);
} else if (cmd === 'final' || cmd === 'text') {
  const L = rest[0] || 'he', from = Number(opt('--from', 0)), to = Number(opt('--to', DUR)), page = await open(`mode=${cmd}&L=${L}`), name = cmd === 'text' ? `flight-text-${L}` : `gudi-new-season-flight-${L}`;
  if (rest.includes('--stills')) { for (const t of opt('--stills').split(',').map(Number)) { await page.evaluate(t => window.seek(t), t); await page.screenshot({ path: join(OUT, `${name}-t${t}.jpg`), type: 'jpeg', quality: 93 }); } }
  else {
    const dur = to - from, cap = Math.min(7000, Math.floor(Number(opt('--mb', 10.6)) * 8e6 / dur / 1000) - 40), out = join(OUT, `${name}${from || to < DUR ? '-part' : ''}.mp4`);
    for (const pass of cmd === 'text' ? [0] : [1, 2]) {
      const ff = spawn('ffmpeg', ['-y', '-loglevel', 'error', '-f', 'image2pipe', '-framerate', String(FPS), '-c:v', 'mjpeg', '-i', '-', '-f', 'lavfi', '-i', 'anullsrc=r=44100:cl=stereo', '-t', dur.toFixed(3),
        '-c:v', 'libx264', '-profile:v', 'high', '-level', '4.1', '-pix_fmt', 'yuv420p', '-preset', 'slower', ...(pass ? ['-b:v', `${cap}k`, '-maxrate', `${Math.round(cap * 1.6)}k`, '-bufsize', `${cap * 2}k`, '-pass', String(pass), '-passlogfile', join(OUT, 'ff2pass')] : ['-crf', '14']),
        '-g', '60', '-color_primaries', 'bt709', '-color_trc', 'bt709', '-colorspace', 'bt709', '-c:a', 'aac', '-b:a', '32k', '-movflags', '+faststart', ...(pass === 1 ? ['-f', 'mp4', '/dev/null'] : [out])], { stdio: ['pipe', 'inherit', 'inherit'] });
      const done = new Promise(r => ff.on('close', r));
      for (let n = Math.round(from * FPS); n < Math.round(to * FPS); n++) { await page.evaluate(t => window.seek(t), n / FPS); const buf = await page.screenshot({ type: 'jpeg', quality: 97 }); if (n === 0 && pass !== 1) writeFileSync(join(OUT, `${name}-1080x1920.jpg`), await page.screenshot({ type: 'jpeg', quality: 93 })); if (!ff.stdin.write(buf)) await new Promise(r => ff.stdin.once('drain', r)); }
      ff.stdin.end(); await done;
    }
    console.log(name, dur.toFixed(2) + ' s', (statSync(out).size / 1e6).toFixed(2) + ' MB');
  }
}
await browser.close(); srv.close();
