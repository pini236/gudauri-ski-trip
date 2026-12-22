// The walkthrough film, frame by frame from real screens: node film.mjs scenes.json out.mp4 [fps]
// Serve the repository root first (python3 -m http.server 4180 at the root).
import { createRequire } from 'module'; import { spawn } from 'child_process'; import fs from 'fs';
const { chromium } = createRequire(process.env.PW || import.meta.url)('playwright');
const [scenes, out, fps = 30, still] = process.argv.slice(2); const list = JSON.parse(fs.readFileSync(scenes)); const N = 4;
const b = await chromium.launch(process.env.CHROME ? { executablePath: process.env.CHROME } : {}); const pages = await Promise.all([...Array(N)].map(async () => { const p = await b.newPage({ viewport: { width: 1080, height: 1920 } }); await p.goto('http://127.0.0.1:4180/design/enamel/film/film.html'); p.T = await p.evaluate(l => setup(l), list); return p; }));
const T = pages[0].T;
if (still) { for (const t of still.split(',')) { await pages[0].evaluate(t => frame(t), +t); await pages[0].screenshot({ path: `${out}-${t}.png` }); } await b.close(); process.exit(); }
const total = Math.round(T * fps), dir = fs.mkdtempSync('/tmp/film-');
await Promise.all(pages.map(async (p, k) => { for (let i = k; i < total; i += N) { await p.evaluate(t => frame(t), i / fps); await p.screenshot({ path: `${dir}/${String(i).padStart(5, '0')}.jpg`, type: 'jpeg', quality: 92 }); } }));
await b.close();
await new Promise(r => spawn('ffmpeg', ['-y', '-loglevel', 'error', '-framerate', String(fps), '-i', `${dir}/%05d.jpg`, '-c:v', 'libx264', '-preset', 'medium', '-crf', '20', '-pix_fmt', 'yuv420p', '-movflags', '+faststart', out], { stdio: 'inherit' }).on('close', r));
fs.rmSync(dir, { recursive: true }); console.log(out, T.toFixed(1) + 's', total + ' frames');
