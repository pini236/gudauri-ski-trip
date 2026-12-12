// Promo video renderer: screenshots a template frame by frame and pipes the frames to ffmpeg.
//   node design/promo-video/render.mjs <cut> [games] [--frames 0,3.5,12] [--audio file.mp3] [--blur 3] [--check]
// cuts: a, b, c (index.html: the chat, five questions, one day), d, ds, e (ad.html: the direct ad, its short cut, the first recommendation cut), r (reel.html: the recommendation reel), q (the group chat with the 3D mountain), x (the recommendation narration with the 3D mountain), y (Pini's longer text), n (day.html: a ski day on the two viral sounds), p (pov.html: 09:59 in Gudauri, a TikTok content video timed by GQ='drop=..&bpm=..'), nt (the same as n, laid out for TikTok: nothing under its caption and buttons, and the end card says to search the store, as a new account has no link)
// --frames: stills only (seconds). --audio: a narration file instead of the silent track. --check: the real-pixels check of ad.html.
// Output (not committed): design/promo-video/out/gudi-promo-<cut>[-games].mp4 and -poster.png (the exact first frame).
import { chromium } from 'playwright';
import { spawn } from 'node:child_process';
import { mkdirSync, statSync } from 'node:fs';
import { dirname, join } from 'node:path';
import { fileURLToPath } from 'node:url';

const HERE = dirname(fileURLToPath(import.meta.url)), OUT = join(HERE, 'out');
const [v = 'd', ...rest] = process.argv.slice(2);
const opt = k => { const i = rest.indexOf(k); return i >= 0 ? rest[i + 1] : null; };
const games = rest.includes('games'), check = rest.includes('--check');
const stills = opt('--frames') ? opt('--frames').split(',').map(Number) : null, audio = opt('--audio');
const page0 = 'abc'.includes(v) ? 'index.html' : v === 'r' ? 'reel.html' : v === 'm' ? 'm3d-test.html' : v === 'p' ? 'pov.html' : v === 'n' || v === 'nt' ? 'day.html' : 'qxy'.includes(v) ? 'reel.html' : 'ad.html';
const range = opt('--range') ? opt('--range').split(',').map(Number) : null;   // --range a,b: only these seconds, to <name>-part.mp4 (near lossless, no sound), for patching a finished render; --part k names it <name>-part<k>.mp4 (render-par.sh runs several ranges at once)
const blur = Number(opt('--blur') || 1);   // sub-frames per frame, averaged: real motion blur on fast moves
const lang = opt('--lang') || process.env.GLANG || '';   // en, ru, ka: the day cut in another language (day.html?lang=)
const name = `gudi-promo-${v}${games ? '-games' : ''}${lang ? '-' + lang : ''}`;
mkdirSync(OUT, { recursive: true });

const GL = ['--use-angle=swiftshader', '--enable-unsafe-swiftshader', '--ignore-gpu-blocklist', '--enable-webgl'];   // the 3D shots draw with WebGL in software
const browser = await chromium.launch(process.env.PW_CHROME ? { executablePath: process.env.PW_CHROME, args: GL } : { args: GL });
const page = await browser.newPage({ viewport: check ? { width: 1320, height: 2868 } : { width: 1080, height: 1920 }, deviceScaleFactor: 1 });
page.on('console', m => m.type() === 'error' && !m.text().includes('narration.js') && console.error('page:', m.text()));
page.on('pageerror', e => { console.error('page error:', e.message); process.exitCode = 1; });
await page.goto(`file://${HERE}/${page0}?v=${v}&g=${games ? 1 : 0}${check ? '&flat=1' : ''}${opt('--ratio') ? '&ratio=' + opt('--ratio') : ''}${v === 'nt' ? '&tt=1' : ''}${lang ? '&lang=' + lang : ''}${process.env.GQ ? '&' + process.env.GQ : ''}`);   // GQ: extra query, e.g. GQ='drop=3&bpm=128' for cut p
await page.evaluate(() => window.ready);
const { DUR, FPS } = await page.evaluate(() => ({ DUR: window.DUR, FPS: window.FPS }));
const frame = async t => {
  await page.evaluate(async t => { window.seek(t); await Promise.all([...document.images].filter(i => !i.complete).map(i => i.decode().catch(() => 0))); }, t);
};

if (check) {       // each screen, settled, flat at its real size: compare.py then measures it against the real screenshot
  const settled = await page.evaluate(() => window.SETTLED);
  for (const [shot, t] of Object.entries(settled)) for (const dt of [0, .4, .9]) {
    await frame(t + dt); await page.screenshot({ path: join(OUT, `check-${shot}-${dt}.png`) });
  }
  console.log('check frames written for', Object.keys(settled).join(', '));
} else if (stills) {
  for (const t of stills) { await frame(t); await page.screenshot({ path: join(OUT, `${name}-t${t}.jpg`), type: 'jpeg', quality: 80 }); }
  console.log(name, 'duration', DUR.toFixed(2));
} else {
  await frame(0);
  if (!range) await page.screenshot({ path: join(OUT, `${name}-poster.png`) });
  const i0 = range ? Math.round(range[0] * FPS) * blur : 0, n = (range ? Math.round(range[1] * FPS) : Math.round(DUR * FPS)) * blur, outName = range ? `${name}-part${opt('--part') || ''}` : name, cap = Math.min(6000, Math.floor(12e6 * 8 / DUR / 1000 * 0.93) - 140); // kbit/s for a 12 MB file
  const snd = audio ? ['-i', audio] : ['-f', 'lavfi', '-i', 'anullsrc=r=44100:cl=stereo'];
  const ff = spawn('ffmpeg', ['-y', '-loglevel', 'error', '-f', 'image2pipe', '-framerate', String(FPS * blur), '-c:v', 'mjpeg', '-i', '-', ...snd,
    // the last sub-frame of every group carries the mix; `select` keeps exactly one per frame (the `fps` filter used here before dropped the last frame of every run)
    ...(blur > 1 ? ['-vf', `tmix=frames=${blur},select='eq(mod(n\\,${blur})\\,${blur - 1})',setpts=N/(${FPS}*TB)`, '-r', String(FPS)] : []),
    '-t', (range ? range[1] - range[0] : DUR).toFixed(3), '-c:v', 'libx264', '-profile:v', 'high', '-level', '4.1', '-pix_fmt', 'yuv420p', '-preset', 'slow', '-crf', range ? '8' : '18',
    ...(range ? [] : ['-maxrate', `${cap}k`, '-bufsize', `${cap * 2}k`]), '-g', '60', '-color_primaries', 'bt709', '-color_trc', 'bt709', '-colorspace', 'bt709',
    '-c:a', 'aac', '-b:a', audio ? '128k' : '32k', '-movflags', '+faststart', join(OUT, `${outName}.mp4`)], { stdio: ['pipe', 'inherit', 'inherit'] });
  const done = new Promise(r => ff.on('close', r));
  for (let i = i0; i < n; i++) {
    await frame(i / FPS / blur);
    const buf = await page.screenshot({ type: 'jpeg', quality: 95 });
    if (!ff.stdin.write(buf)) await new Promise(r => ff.stdin.once('drain', r));
  }
  ff.stdin.end();
  await done;
  console.log(outName, DUR.toFixed(2) + ' s', (statSync(join(OUT, `${outName}.mp4`)).size / 1e6).toFixed(2) + ' MB');
}
await browser.close();
