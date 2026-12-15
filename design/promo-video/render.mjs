// Promo video renderer: screenshots a template frame by frame and pipes the frames to ffmpeg.
//   node design/promo-video/render.mjs <cut> [games] [--frames 0,3.5,12] [--audio file.mp3] [--blur 3] [--check]
// cuts: a, b, c (index.html: the chat, five questions, one day), d, ds, e (ad.html: the direct ad, its short cut, the first recommendation cut), r (reel.html: the recommendation reel),
//       n, ne (new-season.html: the share video "new this season", Hebrew and English); --still45 writes its 1080x1350 still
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
const NS = v === 'n' || v === 'ne', still45 = rest.includes('--still45');
const page0 = NS ? 'new-season.html' : 'abc'.includes(v) ? 'index.html' : v === 'r' ? 'reel.html' : 'ad.html';
const blur = Number(opt('--blur') || 1);   // sub-frames per frame, averaged: real motion blur on fast moves
const name = NS ? `gudi-new-season-${v === 'ne' ? 'en' : 'he'}` : `gudi-promo-${v}${games ? '-games' : ''}`;
mkdirSync(OUT, { recursive: true });

const browser = await chromium.launch(process.env.PW_CHROME ? { executablePath: process.env.PW_CHROME } : {});
const page = await browser.newPage({ viewport: check ? { width: 1320, height: 2868 } : { width: 1080, height: still45 ? 1350 : 1920 }, deviceScaleFactor: 1 });
page.on('console', m => m.type() === 'error' && !m.text().includes('narration.js') && console.error('page:', m.text()));
page.on('pageerror', e => { console.error('page error:', e.message); process.exitCode = 1; });
await page.goto(`file://${HERE}/${page0}?v=${v}&g=${games ? 1 : 0}${check ? '&flat=1' : ''}${NS ? `&L=${v === 'ne' ? 'en' : 'he'}` : ''}${still45 ? '&fmt=45' : ''}`);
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
} else if (still45) {
  await frame(0); await page.screenshot({ path: join(OUT, `${name}-1080x1350.png`) });
  console.log(name, '1080x1350 still written');
} else if (stills) {
  for (const t of stills) { await frame(t); await page.screenshot({ path: join(OUT, `${name}-t${t}.jpg`), type: 'jpeg', quality: 80 }); }
  console.log(name, 'duration', DUR.toFixed(2));
} else {
  await frame(0);
  await page.screenshot({ path: join(OUT, `${name}-poster.png`) });
  const n = Math.round(DUR * FPS) * blur, cap = Math.min(6000, Math.floor(12e6 * 8 / DUR / 1000 * 0.93) - 140); // kbit/s for a 12 MB file
  const snd = audio ? ['-i', audio] : ['-f', 'lavfi', '-i', 'anullsrc=r=44100:cl=stereo'];
  const ff = spawn('ffmpeg', ['-y', '-loglevel', 'error', '-f', 'image2pipe', '-framerate', String(FPS * blur), '-c:v', 'mjpeg', '-i', '-', ...snd,
    ...(blur > 1 ? ['-vf', `tmix=frames=${blur},fps=${FPS}:start_time=${((blur - 1) / (FPS * blur)).toFixed(5)}`] : []),
    '-t', DUR.toFixed(3), '-c:v', 'libx264', '-profile:v', 'high', '-level', '4.1', '-pix_fmt', 'yuv420p', '-preset', 'slow', '-crf', '18',
    '-maxrate', `${cap}k`, '-bufsize', `${cap * 2}k`, '-g', '60', '-color_primaries', 'bt709', '-color_trc', 'bt709', '-colorspace', 'bt709',
    '-c:a', 'aac', '-b:a', audio ? '128k' : '32k', '-movflags', '+faststart', join(OUT, `${name}.mp4`)], { stdio: ['pipe', 'inherit', 'inherit'] });
  const done = new Promise(r => ff.on('close', r));
  for (let i = 0; i < n; i++) {
    await frame(i / FPS / blur);
    const buf = await page.screenshot({ type: 'jpeg', quality: 95 });
    if (!ff.stdin.write(buf)) await new Promise(r => ff.stdin.once('drain', r));
  }
  ff.stdin.end();
  await done;
  console.log(name, DUR.toFixed(2) + ' s', (statSync(join(OUT, `${name}.mp4`)).size / 1e6).toFixed(2) + ' MB');
}
await browser.close();
