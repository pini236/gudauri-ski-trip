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
