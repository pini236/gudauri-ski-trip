// Promo video renderer: screenshots the template frame by frame and pipes the frames to ffmpeg.
//   node design/promo-video/render.mjs <a|b|c|d> [games] [short] [--frames 0,3.5,12]   (frames: stills only, seconds)
// Output (not committed): design/promo-video/out/gudi-promo-<cut>.mp4 and -poster.png (the exact first frame).
import { chromium } from 'playwright';
import { spawn } from 'node:child_process';
import { mkdirSync, statSync } from 'node:fs';
import { dirname, join } from 'node:path';
import { fileURLToPath } from 'node:url';

const HERE = dirname(fileURLToPath(import.meta.url)), OUT = join(HERE, 'out');
const [v = 'a', ...rest] = process.argv.slice(2);
const games = rest.includes('games'), short = rest.includes('short'), fi = rest.indexOf('--frames');
const stills = fi >= 0 ? rest[fi + 1].split(',').map(Number) : null;
const name = `gudi-promo-${v}${short ? '-short' : ''}${games ? '-games' : ''}`;
mkdirSync(OUT, { recursive: true });

const browser = await chromium.launch(process.env.PW_CHROME ? { executablePath: process.env.PW_CHROME } : {});
const page = await browser.newPage({ viewport: { width: 1080, height: 1920 }, deviceScaleFactor: 1 });
page.on('console', m => m.type() === 'error' && console.error('page:', m.text()));
page.on('pageerror', e => { console.error('page error:', e.message); process.exitCode = 1; });
await page.goto(`file://${HERE}/index.html?v=${v}&g=${games ? 1 : 0}&s=${short ? 1 : 0}`);
await page.evaluate(() => window.ready);
const { DUR, FPS } = await page.evaluate(() => ({ DUR: window.DUR, FPS: window.FPS }));
const frame = async t => {
  await page.evaluate(async t => { window.seek(t); await Promise.all([...document.images].filter(i => !i.complete).map(i => i.decode().catch(() => 0))); }, t);
};

if (stills) {
  for (const t of stills) { await frame(t); await page.screenshot({ path: join(OUT, `${name}-t${t}.jpg`), type: 'jpeg', quality: 80 }); }
  console.log(name, 'duration', DUR.toFixed(2));
} else {
  await frame(0);
  await page.screenshot({ path: join(OUT, `${name}-poster.png`) });
  const n = Math.round(DUR * FPS), cap = Math.floor(12e6 * 8 / DUR / 1000 * 0.93) - 40; // kbit/s for a 12 MB file
  const ff = spawn('ffmpeg', ['-y', '-loglevel', 'error', '-f', 'image2pipe', '-framerate', String(FPS), '-c:v', 'mjpeg', '-i', '-',
    '-f', 'lavfi', '-i', 'anullsrc=r=44100:cl=stereo', '-shortest',
    '-c:v', 'libx264', '-profile:v', 'high', '-level', '4.1', '-pix_fmt', 'yuv420p', '-preset', 'slow', '-crf', '18',
    '-maxrate', `${Math.min(cap, 6000)}k`, '-bufsize', `${Math.min(cap, 6000) * 2}k`, '-g', '60',
    '-color_primaries', 'bt709', '-color_trc', 'bt709', '-colorspace', 'bt709',
    '-c:a', 'aac', '-b:a', '32k', '-movflags', '+faststart', join(OUT, `${name}.mp4`)], { stdio: ['pipe', 'inherit', 'inherit'] });
  const done = new Promise(r => ff.on('close', r));
  for (let i = 0; i < n; i++) {
    await frame(i / FPS);
    const buf = await page.screenshot({ type: 'jpeg', quality: 95 });
    if (!ff.stdin.write(buf)) await new Promise(r => ff.stdin.once('drain', r));
  }
  ff.stdin.end();
  await done;
  console.log(name, DUR.toFixed(2) + ' s', (statSync(join(OUT, `${name}.mp4`)).size / 1e6).toFixed(2) + ' MB');
}
await browser.close();
