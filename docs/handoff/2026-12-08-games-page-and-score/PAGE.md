# Session 1: the games page with seven games (design)

Read `COMMON.md` first.

**Task:** arrange the games page so that it looks good with **seven games**: the **five existing ones** (the descent, fresh snow, merge, the school and the snowball game; unchanged and not redrawn) plus **Yaniv** and **אליאס**.
Today (`docs/PARITY.md`, section 28; Android `redesign/LiveGames.kt`, iPhone `Games/GamesScreen.swift`, boards GA1 and GA2 in `design/handoff/`): a veiled mountain behind, the first card is the game last played with a continue button, the other four in a two-column grid (five games today) with "my best", a back circle, "works offline", one column from large text.

**What to design (a canvas board per item, phone first 390 x 844, Hebrew right to left, light and dark where the app has both):**
1. The page with seven games: where the two new ones go, how a grid of six reads next to the last-played card, the last-played card, large text, empty and first-launch states.
2. **A tile for Yaniv and one for אליאס.** Each tile is a small taste of its own game's look (Yaniv: the red deck with the stamp; אליאס: a word card with the stamp, see their design languages), inside the app's page look. One status line under each (`משחק באמצע`, last result, or nothing). No explanatory lines.
3. How each opens: Yaniv has two entries (against the lifts; real cards and we keep score), so show the entry sheet or screen. אליאס has two modes (pass the phone, on the forehead).
4. **Languages:** אליאס is Hebrew only at launch and hidden in en, ru and ka (the same mechanism that hides Gudauri-only features on other resorts); show the page in English with six games.
5. The site's version of the page (today the old list `#gamesPage`): one board, so it can follow.
6. Which platform differences matter (Compose, SwiftUI, browser) and what is cheap.

**Deliverables:** a canvas (Design artifact type; the existing games canvas pattern is in `design/games-redesign/README.md`), `design/games-page/README.md`, the list of lines in `docs/PARITY.md` section 28 and the games handoffs to change, and at most four questions for Pini, each with a recommendation. Folder `design/games-page/`, branch `claude/games-page-six`, handoff notes in this folder.

## Pini's addition on the אליאס tile (8.12.2026)

Pini wants the אליאס tile on the games page to show **the real game**: the Hebrew boxed game the group knows (it is red), with **a light layer of snow over the picture** (the app's snow on signs and cards, `site/js/snow.js` and `design/README.md`; red with snow can look beautiful).

**Do this, with one rule:**
1. Search the web for pictures of the real Hebrew game (the box, the cards) and look at them as a **reference**: its red, its shapes, its look. Put the **links** in `design/games-page/README.md`. **Do not copy or commit any photo or art of the boxed game into the repo** (copyright and trademark; `docs/handoff/2026-12-03-games-evening-design/COMMON.md` already says never copy the boxed game's look, art, logo or word lists).
2. Design **two versions of the tile** on the canvas, so Pini can choose with his eyes: **(A)** our own drawing of a red game box or red word card in that spirit, with snow over it (shippable); **(B)** a mock using the real product photo with snow over it, **marked clearly "not shippable until legal clears the picture and the name"**, only to show the look. Do not publish B outside the private canvas.
3. In the README, say in two lines why B is a legal gate: a product photo is protected, the name `אליאס` is already a legal gate (decision 95), Apple (guideline on third-party intellectual property) and Google reject listings and app art that use another company's trademark or art. Recommend A. Pini decides.

## Update 8.12.2026 (Pini, after the first look): the real picture is the tile's background

Pini: he did not see the real picture (version B was an empty slot); he wants the picture to **be the whole background of the tile**, edge to edge, with the snow over it, not a framed placeholder with another background around it. **On the legal side Pini says there is no problem (his word; the repo has no legal check of it).**
So: drop the A and B split. The אליאס tile is **the real red game's picture, full bleed, cropped to the tile (three crops, as the other tiles), a light layer of snow over it, the name stamp and the status line on top** (a veil or a gradient only where the text needs it, so the text stays readable). Keep the drawn red tile (A) only as a fallback if the picture cannot be used. The picture: the red original by "הקובייה משחקים" (Hakubia), e.g. the product pages https://www.bug.co.il/אליאס-הקוביה-6416739551999 and https://www.zap.co.il/compmodels.aspx?modelid=996035 (both were blocked in the session's network; the manager asked Pini to allow the hosts, and will tell you). Until the picture is fetched, build the tile with a stand-in of the same size and mark it. Do not commit the picture into the repo until the manager says; keep it in the private canvas.
