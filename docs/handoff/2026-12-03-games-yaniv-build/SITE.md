# Yaniv on the site (stage 1)

Branch `claude/yaniv-site`. Area: a page of its own under `site/` (like the other games), `site/js/` and `site/css/` for it, `tests/` for its Playwright flow, `i18n/strings.json` (`yaniv.*`), `docs/PARITY.md`. Read `COMMON.md` here, then the Site part of `HANDOFF.md`.

- Vanilla JS as the rest of the site; loaded only when the page is opened; every text through `i18n/strings.json` and `T('key')`; cards as DOM elements moved by `transform`, one `<canvas>` for particles, WebAudio buffers for sound, no haptics, no libraries. The content-security policy in `site/vercel.json` needs nothing new (fonts are self-hosted).
- The stamps as images (SVG or PNG at 3x), not the prototype's live filter.
- Tests: the fixtures (a node test that loads `tools/fixtures/yaniv-*.json` against your engine port), one Playwright flow (deal, throw, take, call, next round) in the phone-light mode, no screenshots of animated states. Quick local run: `npm run test:quick -- tests/<file>.spec.ts`. Zero console errors.
- Registration: the manager registers your row in STATUS before you start; do not enter `site/` files outside this page (the buildings session holds `buildings3d.js` and `buildings.json`).
- Effort per HANDOFF: 10 to 11 builder-days. The site is the cheapest client; it is also the place where the engine port is first proven against the fixtures.
