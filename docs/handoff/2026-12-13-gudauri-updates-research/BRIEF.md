# Gudauri 2026/27: what is new on the mountain and what are we missing (research brief)

Date: 13.12.2026. Owner: the manager session (`session_01SJ69hvPgsv988fpVSzFq8z`). Researcher: one strong session (Opus). Pini asked for it in his own words: "I received updates that there is a lot new at the Gudauri ski resort, including new runs. Send a strong session on a research trip across the web and every place that should hold information about any change related to the Gudauri ski resort, and find new, updated things that we are missing."

Read first: `CLAUDE.md` (the rules, especially "Accuracy rules") and `docs/STATUS.md`. Everything you write is English. You do not talk to Pini; you report to the manager.

## The job

Find every change at and around the Gudauri ski resort (Gudauri and Kobi zones, New Gudauri where the group stays) that happened since our data was built (29.9.2026) or is announced for the 2026/27 season, and say what our site, apps and docs are missing because of it. "Everything" means:

1. **Lifts:** new lifts, replaced or renamed lifts, new capacity, moved stations, lifts removed, opening dates, the opening date of the season.
2. **Runs:** new runs, changed or extended runs, colour changes, new connections, new beginner areas, snow parks, night skiing and lit runs, snowmaking, closed or renamed runs, new ski ways. Verify the claim "there are new runs" first: which ones, where, who says so.
3. **The operator (MTA, Mountain Trails Agency) and the ski pass:** new pass system or app, price changes for 2026/27 (we have the 15.11.2026 price list in `research/practical-info.md`), rules (helmets, off-piste, ski school, resident versus foreigner pricing), new official map version, opening hours.
4. **Mountain services:** new restaurants, huts, toilets, rental and ski school points, medical and rescue posts, webcams, new buildings in New Gudauri.
5. **Getting there and staying:** road conditions and works on the Tbilisi to Gudauri road (Jvari Pass, Kazbegi), transfers, new hotels or closures, anything that changed for visitors from Israel (flights Tel Aviv to Tbilisi are in our trip data; do not look up anything personal).
6. **Safety and conditions:** avalanche information sources, snow reports, what the start of the season looks like (snow depth, which lifts opened), incidents that changed rules.
7. **Things that exist for skiers in Gudauri that we have not thought of** (apps, live data sources, communities, tools). Keep it short and ranked.

## Where to look (all of it, not only the obvious)

- The operator and resort: `mta.ski` (all pages, news, prices, resort page, map page), `gudauri.com`, `gudauri.info`, the resort's and operator's public social pages and Telegram channels where readable without an account.
- Georgian, Russian and English news and travel press (Georgian news agencies, tourism board pages, Russian ski forums and skipass sites, ski portals such as skiresort.info and similar), search in all three languages and in Hebrew. Local names in Georgian script and in Russian transliteration often carry the news first.
- YouTube (titles and descriptions only, no need to watch): new run names, POV videos of 2026 runs, drone videos of new lifts.
- OpenStreetMap: changes in the Gudauri area since 29.9.2026 (new or edited ski ways, lifts, buildings) through `api.openstreetmap.org` and Overpass. This is how new runs show up as geometry; see `research/missing-runs/README.md` for how we did it before.
- Reddit, forums, travel blogs, ski-trip reports of the 2026/27 season, Israeli groups' public pages if readable.
- What the lift status page says (`https://mta.ski/en/resorts/gudauri-kobi`): it already lists 21 lifts and 41 trails against our 16 lifts and 34 pistes. Details in `docs/handoff/2026-12-12-lift-status-source/REPORT.md`. Known gaps from that report: four MTA trails we do not have (`New Goodaura 3`, `Kobi 2`, `Kobi 3`, `Tatra 3`), no lift asset for Khada, two assets named `No Name`, `n1` twice, `Beginners Ski Area`, eight `Ski Way` trails. Find out what these really are.

Our current data to compare against: `site/data/runs-and-lifts.json` (34 pistes, 16 lifts; some pistes are unnamed `u...` ids), `research/lifts.md`, `research/runs.md`, `research/sources.md`, `research/missing-runs/`, `research/mta-map-compare.md`, `research/practical-info.md`, `research/places.md`.

If a host is blocked by the environment's network (a 403 or `CONNECT` failure from the proxy), do not try to get around it. Write the host in the report ("blocked hosts") so the manager can ask Pini to allow it.

## Rules (they bind you)

- **Read-only on the product.** Do not edit `site/`, `app/`, `server/`, `i18n/`, `tools/` data or any data file. You write only under `docs/handoff/2026-12-13-gudauri-updates-research/`. Deciding what enters the map or the app is Pini's and the manager's job.
- **Accuracy rules of the project apply to your findings:** never invent a line or a fact; a run enters our map only from OSM, GPS recordings or a measurement; the official MTA map is a protected illustration, so you may use it only to read a run's name, colour, start and end, and you do not copy, trace or store it in the repo.
- **Do not post, message, register, sign in, buy or spend anything.** Public pages only. No personal data, no friends' names, no emails in anything you write.
- **Honesty about certainty.** Every finding carries one of: `confirmed` (an official source, or two independent sources), `single source` (name it), `rumour` (say where it came from). Give the date of the source. A claim you could not verify is listed as unverified, not dropped and not softened.
- Branch `claude/gudauri-updates-research`, docs only, push the branch; the manager merges. No pull request. Commit messages in English.

## Output

One file: `docs/handoff/2026-12-13-gudauri-updates-research/REPORT.md`. Commit and push it early (after the first real findings) and keep updating it, so work is not lost if you stop.

1. **Top of the file (at most 15 lines):** the ten most important findings, ranked by "what changes for a skier who lands on 10.1.2027", each one line.
2. **Findings table:** `topic | what changed | source link | source date | certainty | what we have today | what is missing | suggested action (site data, app, content, nothing) and owner`.
3. **New or changed runs and lifts section:** every candidate with name, zone, colour, start and end, how we could place it (an OSM way, a GPS recording, nothing yet), and the open question. No coordinates you did not take from a source.
4. **Things we are missing that are not data** (features, sources, services), ranked.
5. **Blocked hosts, dead ends and what you could not check.**

When you finish, send the manager a message of at most ten lines and the path of the report. Stop at about 200K tokens of context or when the findings stop growing, whichever comes first, and say which it was.
