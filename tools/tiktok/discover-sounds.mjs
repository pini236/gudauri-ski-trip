// Reads public TikTok topic pages (www.tiktok.com/discover/<slug>) and, for the most liked videos on each, the sound, plays, likes, shares and date.
//   node tools/tiktok/discover-sounds.mjs <top N per page> <slug> [<slug> ...]      (needs www.tiktok.com in the network allowlist; no login)
// A slug that TikTok has no page for falls back to a generic feed and is reported as "no page". Read only; nothing is posted.
import { chromium } from 'playwright';
import { writeFileSync } from 'node:fs';
const slugs = process.argv.slice(3), TOP = +process.argv[2];
const b = await chromium.launch({ executablePath: process.env.PW_CHROME || '/opt/pw-browsers/chromium' });
const ctx = await b.newContext({ locale: 'en-US', userAgent: 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/131.0 Safari/537.36', viewport:{width:1280,height:3000} });
await ctx.route('**/*', r => { const t = r.request().resourceType(); return (t==='image'||t==='media'||t==='font') ? r.abort() : r.continue(); });
const num = s => { const m = /^([\d.]+)([KM]?)/.exec(s.trim()); return m ? parseFloat(m[1]) * (m[2]==='M'?1e6:m[2]==='K'?1e3:1) : 0; };
const pool = async (items, n, f) => { let i = 0; await Promise.all([...Array(n)].map(async () => { while (i < items.length) await f(items[i++]); })); };
const pages = {};
await pool(slugs, 4, async s => { const p = await ctx.newPage();
  try { await p.goto('https://www.tiktok.com/discover/'+s, { waitUntil: 'domcontentloaded', timeout: 60000 }); await p.waitForTimeout(6000);
    const o = await p.evaluate(() => ({ title: document.title, vids: [...document.querySelectorAll('a[href*="/video/"]')].map(a => ({ href: a.href.split('?')[0], t: (a.closest('div[class*="Item"],div[class*="Card"],li,article')||a.parentElement).innerText.replace(/\s+/g,' ').slice(0,300) })) }));
    if (!/^Explore|Make Your Day/.test(o.title) || s==='ski-trend-sound'||s==='skiing-sounds') pages[s] = o; else console.log('no page:', s);
  } catch (e) { console.log('ERR', s); } await p.close(); });
const all = new Map();
for (const [s, o] of Object.entries(pages)) { const seen = new Set(); const v = o.vids.filter(x => !seen.has(x.href) && seen.add(x.href)).map(x => ({ ...x, likes: num(x.t), slug: s })).sort((a, b) => b.likes - a.likes).slice(0, TOP); for (const x of v) if (!all.has(x.href)) all.set(x.href, x); }
const list = [...all.values()];
await pool(list, 5, async v => { const p = await ctx.newPage();
  try { await p.goto(v.href, { waitUntil: 'domcontentloaded', timeout: 45000 }); await p.waitForTimeout(3000);
    Object.assign(v, await p.evaluate(() => { try { const o = JSON.parse(document.querySelector('#__UNIVERSAL_DATA_FOR_REHYDRATION__').textContent)['__DEFAULT_SCOPE__']['webapp.video-detail'].itemInfo.itemStruct; return { sound: o.music.title, by: o.music.authorName, orig: !!o.music.original, plays: +o.stats.playCount, lk: +o.stats.diggCount, sh: +o.stats.shareCount, date: new Date(o.createTime*1000).toISOString().slice(0,10), desc: o.desc.slice(0,160), dur: o.video.duration }; } catch (e) { return {}; } }));
  } catch (e) {} await p.close(); });
writeFileSync('vids-'+Date.now()+'.json', JSON.stringify(list, null, 1));
for (const s of Object.keys(pages)) { console.log('#####', s); for (const v of list.filter(x => x.slug === s)) console.log(` ${v.date||'?'} | ${v.plays||'?'} plays ${v.lk||v.likes} likes ${v.sh||''} sh | ${v.dur||''}s | SOUND: ${v.sound||'?'} — ${v.by||''}${v.orig?' [orig]':''} | ${(v.desc||v.t).replace(/\s+/g,' ').slice(0,110)}`); }
await b.close();
