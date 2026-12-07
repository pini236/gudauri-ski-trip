import { test, expect, Page } from '@playwright/test';
import { readFileSync } from 'node:fs';
import { listenCsp } from './csp-listen';

// Round 28: /app, the short link to the app. WhatsApp reads only the first 300KB of a page for its preview, so the
// preview tags must be there (on the Google Play page they come after about 1MB), and in Hebrew in the page itself.
const APPLE_BASE = 'https://apps.apple.com/app/gudi-gudauri-ski-map/id6825506333';
const APPLE = APPLE_BASE + '?ct=share&mt=8';
const REF = 'utm_source%3Dshare%26utm_medium%3Dapp_link%26utm_campaign%3Dlaunch-2026';
const IPHONE = 'Mozilla/5.0 (iPhone; CPU iPhone OS 18_0 like Mac OS X) AppleWebKit/605.1.15 (KHTML, like Gecko) Version/18.0 Mobile/15E148 Safari/604.1';
const ANDROID = 'Mozilla/5.0 (Linux; Android 14; Pixel 8) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/130.0 Mobile Safari/537.36';
const PLAY = 'https://play.google.com/store/apps/details?id=io.github.pini236.skiapp';

test('הקישור הקצר: תגיות התצוגה בתחילת הדף', () => {
  const html = readFileSync('site/app.html', 'utf8');
  expect(Buffer.byteLength(html)).toBeLessThan(300_000);
  const head = html.slice(0, html.indexOf('</head>'));
  expect(head).toContain('<meta property="og:title" content="Gudi: אפליקציית הסקי של גודאורי">');
  // round 41: its own share image (design/round41, Pini 2.12.2026) and Pini's description, also for X/Twitter
  expect(head).toContain('<meta property="og:image" content="https://gudauri-ski-trip.vercel.app/og-app.jpg?v=1">');
  expect(head).toContain('<meta name="twitter:image" content="https://gudauri-ski-trip.vercel.app/og-app.jpg?v=1">');
  expect(head).toMatch(/<meta property="og:description" content="[^"]*ויש אפילו משחקים\.">/);
  expect(head.indexOf('<script')).toBeGreaterThan(head.indexOf('og:image:alt'));
  const jpg = readFileSync('site/og-app.jpg');
  expect(jpg.length).toBeLessThan(300 * 1024);
  expect(jpg.readUInt16BE(0)).toBe(0xffd8);
  expect(head).toContain('<meta property="og:url" content="https://gudauri-ski-trip.vercel.app/app">');
  expect(head).toContain('<meta name="robots" content="noindex">');
  // a redirect page: not in the sitemap
  expect(readFileSync('site/sitemap.xml', 'utf8')).not.toContain('/app<');
});

function watch(page: Page) {
  const errors: string[] = [];
  page.on('pageerror', e => errors.push(e.message));
  listenCsp(page);
  page.on('console', m => { if (m.type() === 'error' && !/Failed to load resource/.test(m.text())) errors.push(m.text()); });
  return errors;
}

test('הקישור הקצר: באנדרואיד עובר לגוגל פליי, עם מקור השיתוף', async ({ browser }) => {
  const ctx = await browser.newContext({ userAgent: ANDROID, locale: 'he-IL' });
  const page = await ctx.newPage();
  const errors = watch(page);
  await page.route('https://play.google.com/**', r => r.fulfill({ contentType: 'text/html', body: '<!doctype html><title>play</title>' }));
  await page.goto('/app?s=whatsapp');
  await page.waitForURL(u => u.href.startsWith(PLAY));
  const u = new URL(page.url());
  expect(u.searchParams.get('id')).toBe('io.github.pini236.skiapp');
  expect(u.searchParams.get('referrer')).toBe('utm_source=whatsapp&utm_medium=app_link&utm_campaign=launch-2026');
  await page.goBack().catch(() => {});
  expect(errors).toEqual([]);
  await ctx.close();
});

test('הקישור הקצר: מקור ברירת המחדל, ושום תו זר במקור', async ({ browser }) => {
  const ctx = await browser.newContext({ userAgent: ANDROID });
  const page = await ctx.newPage();
  await page.route('https://play.google.com/**', r => r.fulfill({ contentType: 'text/html', body: '<!doctype html><title>play</title>' }));
  await page.goto('/app?s=A%26b%3Dc');
  await page.waitForURL(u => u.href.startsWith(PLAY));
  expect(new URL(page.url()).searchParams.get('referrer')).toBe('utm_source=abc&utm_medium=app_link&utm_campaign=launch-2026');
  await page.goto('/app');
  await page.waitForURL(u => u.href.startsWith(PLAY));
  expect(new URL(page.url()).searchParams.get('referrer')).toBe('utm_source=share&utm_medium=app_link&utm_campaign=launch-2026');
  await ctx.close();
});

test('הקישור הקצר: באייפון עובר ישר ל-App Store (סבב 37)', async ({ browser }, info) => {
  const ctx = await browser.newContext({
    viewport: { width: 390, height: 844 }, isMobile: true, hasTouch: true, locale: 'he-IL',
    colorScheme: info.project.name.endsWith('dark') ? 'dark' : 'light', userAgent: IPHONE,
  });
  const page = await ctx.newPage();
  const errors = watch(page);
  let play = false;
  await page.route('https://play.google.com/**', r => { play = true; return r.abort(); });
  await page.route('https://apps.apple.com/**', r => r.fulfill({ contentType: 'text/html', body: '<!doctype html><title>apple</title>' }));
  await page.goto('/app');
  await page.waitForURL(u => u.href === APPLE);
  expect(play).toBe(false);
  expect(errors).toEqual([]);
  await ctx.close();
});

test('הקישור הקצר: במחשב נשארים בדף עם שני תגים, בלי מעבר אוטומטי (סבב 37)', async ({ page }, info) => {
  const errors = watch(page);
  let left = false;
  await page.route(/play\.google\.com|apps\.apple\.com/, r => { left = true; return r.abort(); });
  await page.goto('/app');
  await expect(page.locator('#alBadge')).toBeVisible();
  await expect(page.locator('#alBadge')).toHaveAttribute('href', `${PLAY}&referrer=${REF}`);
  await expect(page.locator('#alBadgeIos')).toBeVisible();
  await expect(page.locator('#alBadgeIos')).toHaveAttribute('href', APPLE);
  await expect(page.locator('#alGoing')).toBeHidden();
  await expect(page.locator('#alSite')).toBeVisible();
  expect(await page.evaluate(() => document.documentElement.scrollWidth <= window.innerWidth)).toBeTruthy();
  await page.screenshot({ path: `test-results/applink-desktop-${info.project.name}.png` });
  await page.waitForTimeout(500);
  expect(left).toBe(false);
  expect(errors).toEqual([]);
});

test('הקישור הקצר: בלי סקריפטים, שני התגים והאתר', async ({ browser }) => {
  const ctx = await browser.newContext({ javaScriptEnabled: false, locale: 'he-IL' });
  const page = await ctx.newPage();
  await page.goto('/app');
  await expect(page.locator('#alBadge')).toBeVisible();
  await expect(page.locator('#alBadge')).toHaveAttribute('href', `${PLAY}&referrer=${REF}`);
  await expect(page.locator('#alBadgeIos')).toBeVisible();
  await expect(page.locator('#alBadgeIos')).toHaveAttribute('href', APPLE);
  await expect(page.locator('#alSite')).toBeVisible();
  await expect(page.locator('#alGoing')).toBeHidden();
  await ctx.close();
});

test('הקישור הקצר: באנגלית, אייפד מועבר ל-App Store', async ({ browser }) => {
  const ctx = await browser.newContext({ locale: 'en-US', userAgent: 'Mozilla/5.0 (iPad; CPU OS 18_0 like Mac OS X) AppleWebKit/605.1.15 (KHTML, like Gecko) Version/18.0 Mobile/15E148 Safari/604.1' });
  const page = await ctx.newPage();
  const errors = watch(page);
  await page.route('https://apps.apple.com/**', r => r.fulfill({ contentType: 'text/html', body: '<!doctype html><title>apple</title>' }));
  await page.goto('/app');
  await page.waitForURL(u => u.href === APPLE);
  expect(errors).toEqual([]);
  await ctx.close();
});

test('הקישור הקצר: שפות והתג, באנגלית במחשב', async ({ browser }) => {
  const ctx = await browser.newContext({ locale: 'en-US' });
  const page = await ctx.newPage();
  const errors = watch(page);
  await page.goto('/app');
  await expect(page).toHaveTitle('Gudi: Gudauri Ski Map');
  await expect(page.locator('#alBadgeIos img')).toHaveAttribute('alt', 'Download on the App Store');
  expect(await page.evaluate(() => document.documentElement.dir)).toBe('ltr');
  expect(errors).toEqual([]);
  await ctx.close();
});

// promo launch stage 1 (6.12.2026): one beacon per view, no library, nothing when off or internal
type Beacon = { api_key: string; batch: { event: string; distinct_id: string; properties: Record<string, any> }[] };
async function beaconPage(browser: any, ua: string, opts: { init?: string; fail?: boolean; url?: string } = {}) {
  const ctx = await browser.newContext({ userAgent: ua, locale: 'he-IL' });
  const page = await ctx.newPage();
  const beacons: Beacon[] = [];
  await page.addInitScript(`window.GUD_APPLINK_TEST=1;${opts.init || ''}`);
  await page.route('https://eu.i.posthog.com/**', (r: any) => {
    beacons.push(JSON.parse(r.request().postData() || '{}'));
    return opts.fail ? r.abort() : r.fulfill({ status: 200, body: '{}' });
  });
  await page.route('https://play.google.com/**', (r: any) => r.fulfill({ contentType: 'text/html', body: '<!doctype html><title>play</title>' }));
  await page.route('https://apps.apple.com/**', (r: any) => r.fulfill({ contentType: 'text/html', body: '<!doctype html><title>apple</title>' }));
  await page.goto(opts.url || '/app?s=Group_1');
  return { ctx, page, beacons };
}

test('מדידה: אנדרואיד שולח משלוח אחד, עם השדות הנכונים, ועובר לחנות', async ({ browser }) => {
  const { ctx, page, beacons } = await beaconPage(browser, ANDROID);
  await page.waitForURL(u => u.href.startsWith(PLAY));
  await page.waitForTimeout(300);
  expect(beacons.length).toBe(1);
  const [view, dl] = beacons[0].batch;
  expect(view.event).toBe('app_link_view');
  expect(view.properties).toMatchObject({ link_source: 'group_1', platform_guess: 'android', lang: 'he', $process_person_profile: false });
  expect(dl.event).toBe('app_download');
  expect(dl.properties).toMatchObject({ store: 'play', link_source: 'group_1', trigger: 'redirect' });
  expect(new URL(page.url()).searchParams.get('referrer')).toBe('utm_source=group_1&utm_medium=app_link&utm_campaign=launch-2026');
  await ctx.close();
});

test('מדידה: אייפון, ct הוא אותו מקור', async ({ browser }) => {
  const { ctx, page, beacons } = await beaconPage(browser, IPHONE);
  await page.waitForURL(u => u.href.startsWith(APPLE_BASE));
  expect(page.url()).toBe(APPLE_BASE + '?ct=group_1&mt=8');
  expect(beacons.length).toBe(1);
  expect(beacons[0].batch[0].properties.platform_guess).toBe('ios');
  expect(beacons[0].batch[1].properties).toMatchObject({ store: 'appstore', trigger: 'redirect' });
  await ctx.close();
});

test('מדידה: מחשב שולח צפייה, ולחיצה על התג שולחת הורדה', async ({ browser }) => {
  const { ctx, page, beacons } = await beaconPage(browser, 'Mozilla/5.0 (X11; Linux x86_64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/130.0 Safari/537.36');
  await page.waitForTimeout(300);
  expect(beacons.length).toBe(1);
  expect(beacons[0].batch.length).toBe(1);
  expect(beacons[0].batch[0].properties.platform_guess).toBe('desktop');
  await page.locator('#alBadge').click();
  await page.waitForURL(u => u.href.startsWith(PLAY));
  await page.waitForTimeout(300);
  const last = beacons[beacons.length - 1].batch[0];
  expect(last.properties).toMatchObject({ store: 'play', trigger: 'badge', link_source: 'group_1' });
  await ctx.close();
});

test('מדידה: מתג הסטטיסטיקה כבוי או דפדפן פנימי, לא נשלח דבר', async ({ browser }) => {
  for (const init of [
    `localStorage.setItem('gud-prefs', JSON.stringify({analytics:false}));`,
    `localStorage.setItem('gud-internal', '1');`,
  ]) {
    const { ctx, page, beacons } = await beaconPage(browser, ANDROID, { init });
    await page.waitForURL(u => u.href.startsWith(PLAY));
    await page.waitForTimeout(300);
    expect(beacons.length).toBe(0);
    await ctx.close();
  }
});

test('מדידה: כשהמשלוח נכשל עדיין עוברים לחנות', async ({ browser }) => {
  const { ctx, page } = await beaconPage(browser, ANDROID, { fail: true });
  await page.waitForURL(u => u.href.startsWith(PLAY));
  await ctx.close();
});

test('מדידה: סורק קישורים לא נספר, ואין ספרייה בדף', async ({ browser }) => {
  const { ctx, beacons } = await beaconPage(browser, 'facebookexternalhit/1.1 (+http://www.facebook.com/externalhit_uatext.php)');
  await new Promise(r => setTimeout(r, 400));
  expect(beacons.length).toBe(0);
  await ctx.close();
  const html = readFileSync('site/app.html', 'utf8');
  expect(html).not.toMatch(/posthog|telemetry\.js/);
});

test('מדידה: טלגרם באנדרואיד (דפדפן פנימי) נספר, TelegramBot לא; אותו מזהה לצפייה ולהורדה', async ({ browser }) => {
  const tg = await beaconPage(browser, ANDROID + ' Telegram-Android/10.0');
  await tg.page.waitForURL(u => u.href.startsWith(PLAY));
  await tg.page.waitForTimeout(300);
  expect(tg.beacons.length).toBe(1);
  const [view, dl] = tg.beacons[0].batch;
  expect(view.distinct_id).toBe(dl.distinct_id);
  expect(view.distinct_id).toMatch(/^al-/);
  expect(view.properties.is_internal).toBe(true); // test traffic
  await tg.ctx.close();
  const bot = await beaconPage(browser, 'TelegramBot (like TwitterBot)');
  await new Promise(r => setTimeout(r, 400));
  expect(bot.beacons.length).toBe(0);
  await bot.ctx.close();
});
