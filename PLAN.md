# tidywater game — build plan

A small learning game in the style of ThinkR's Rlinguo, built on tidywater. You answer short water-chemistry rounds; tidywater computes every answer, running on the phone through webR (R compiled to WebAssembly). Works offline once the app is installed. Not an openWTP or Brown and Caldwell product: no company branding.

Claude builds the code. The person running the sessions handles installs, accounts and device testing (see "Needs a person").

## Decisions

| Decision | Choice | Why |
|---|---|---|
| App type | Learning game, not a calculator | Lower stakes; answers framed as "what the model says" |
| tidywater functions | Base functions only, never `_df` or `_chain` | Keeps rounds simple; one water in, one result out |
| R side | `r/twgame`, a small R package | Testable on desktop with testthat; the same files are `source()`d in webR |
| Web side | Vite + React + TypeScript in `app/` | Standard tooling, easy to wrap with Capacitor |
| Mobile wrapper | Capacitor (Phase 4) | Wraps the web build as-is; webR runs in the app's web view |
| JS ↔ R | One function, `twgame::js_call(fn, args_json)`, JSON in and out, allowlisted functions | Narrow, testable boundary; app never handles R objects |
| Scoring | TypeScript (`app/src/game/score.ts`) | Bank rounds are playable before webR finishes loading |
| Instant start | Prebuilt question bank (`scripts/build_bank.R` → `app/public/bank/bank.json`) plus live rounds once webR is ready | webR + tidywater dependencies take several seconds to load |
| Storage | `localStorage` behind a `HistoryStore` interface; Capacitor SQLite in Phase 4 | Swap without touching callers |
| Stats | Summarized in R (`summarize_progress`) | Same pattern as Rlinguo; shows R doing real work |
| Games | Learn: Function practice (Which function? + Fill in the blank mixed), Code it. Fun: Gut check, Mystery function. 5 rounds per game (Mystery: 1), total out of 100 × rounds | Learning games teach; fun games are for challenges |
| Levels | Learn games track your level (1–3) per game in localStorage (`game/levels.ts`): average ≥70 pts/round moves up, <30 moves down. Fun games: player picks Easy/Hard (tiers map to R levels in `GAMES` in `types.ts`) | Duolingo-style progression without a server |
| Playing friends | Fun games only. Challenge links: round ids + every player's points (and number-line pins) in the URL fragment (`game/challenge.ts`, wire v2 = game + tier; v1 links still read) | No server on GitHub Pages; round ids are `mode-topic-level-seed`, so rounds missing from the bank are rebuilt in R. Eventual goal: live online rooms (needs a backend; reuse the `Challenge` shape) |
| Grading player code | Own `check_code()` in `codeit.R` (compare tidywater calls/args/slots with the solution), not gradethis | gradethis (wasm build exists on rstudio.r-universe.dev) imports learnr → shiny, rmarkdown, knitr: too heavy for webR startup |

## Architecture

```
r/twgame/R/*.R  ──(desktop R)──▶ scripts/build_bank.R ──▶ app/public/bank/bank.json
       │
       └─(npm run copy-r)──▶ app/public/r/*.R ──(fetched, source()d in webR)

app/src/
  App.tsx            screen state; bank first, live rounds when R is ready
  r/webr.ts          ONLY module that touches webR: startR(), callR(fn, args)
  game/bank.ts       load + pick bank rounds (rotates topics within a game)
  game/score.ts      points from answer + tolerance; mystery tiles
  game/challenge.ts  challenge links (encode/decode, round id parsing)
  game/levels.ts     learn-game level tracking
  game/report.ts     "Report a bug" → prefilled GitHub issue with the current question
  game/practice.ts   "What I know" report: skills from history, judged on recent tries
  components/Explain "Explain the code" / "Explain the chemistry" panels (explain_code() in R)
  game/storage.ts    HistoryStore (localStorage now)
  components/        Home, Play, Summary, Stats, WaterTable, NumberLine, Mystery, CodeEditor, DocsPanel, GamePreview, PracticeReport
  types.ts           Round / ProgressRow shapes; must match r/twgame/R/rounds.R
```

### Round contract (R list → JSON → `Round` in `types.ts`)
`id, mode, topic, difficulty, seed, prompt, water, input, answer, explanation, code, reference, hint`
- `hint`: `{text, choices}` from the docs (`help.R`: argument descriptions, help-page titles, `slotNames()`), or null. Learning games show it after a wrong first answer and allow one more try at half points (`RETRY_FACTOR` in `score.ts`). Which function? / fill-blank function rounds give a hint per wrong choice
- `input`: `choice {choices, snippet?}` · `text {snippet}` · `number {unit, min, max, step}` · `line {unit, min, max, step, markers}` · `code {setup, starter, unit}` · `mystery {max_guesses, catalog}`
- `answer`: `{value}` for choice/text/mystery; `{value, unit, tolerance: {relative, full, zero, curve}}` for line/number/code (`curve`: "linear" or "exp")
- Code rounds: `code` is the solution; `check_code(setup, solution, code)` returns `{ran, value, feedback}` and the app scores `value`.
- Change both `rounds.R` and `types.ts` together, plus the R tests.

## Game content

Levels use different content, not just wider water spreads.

| Mode | Level 1 | Level 2 | Level 3 | R file |
|---|---|---|---|---|
| Gut check (number line, distance scoring) | pH / alkalinity / hardness / TOC / UV254 after a dose, blend alkalinity | dose for a target pH or alkalinity, blend pH, coagulant + base, chlorine residual, PAC, biofilter | TTHM, HAA5, bromate, Giardia CT, LSI, CCPP, copper, GAC, pH after aeration or in open air | `gutcheck.R` |
| Which function? | everyday tasks, unrelated decoys (3) | look-alike decoys: same verb or target (4) | obscure functions + fake names (4) | `rounds.R`, `scenarios.R` |
| Fill in the blank | pick from 3 | pick from near-misses (`cl2` vs `cl2_dose`) | type it | `blanks.R` |
| Mystery function (Wordle style, no clue; tiles: verb, works on, returns, args) | common function among common + regular | regular function among common + regular | obscure function among all | `rounds.R` |
| Code it (needs R) | starter code given | blank editor | multi-step (solve then dose, blend then dose, coagulate then chlorinate, dose then cost) | `codeit.R` |

App tiers: Gut check Easy = level 1, Hard = levels 2–3; Mystery Easy = levels 1–2, Hard = level 3. Function practice deals Which function? and Fill in the blank alternately at the player's level. Code it has a docs panel (`fn_help()` / `help_fns()` in `help.R`, from tidywater's installed help pages in webR).

`fn_catalog` in `scenarios.R` lists every base function with verb, target, process, return type and level; it drives Which function? decoys and Mystery tiles.

## Phases

### Phase 0 — Skeleton ✅
- [x] R package `twgame` with round generators, progress summary, JSON bridge
- [x] testthat suite (all modes/topics/levels, seeds, target reached, bridge allowlist)
- [x] Question bank script (600 rounds, ~420 KB)
- [x] Web app skeleton: screens, webR bridge, bank, scoring, storage
- [x] Web app compiled and run (Phase 1)

### Phase 1 — Run it in a browser
- [x] Install Node LTS (person); `cd app; npm install; npm run dev` (Node 26.13.1; dev server config in `.claude/launch.json`)
- [x] Fix any TypeScript or Vite errors (`npm run typecheck`): none; `npm run build` passes (JS 216 KB, 68 KB gzip)
- [x] Confirm webR 0.6.1 runs R 4.6 and installs tidywater's wasm build from r-universe: R 4.6.0, tidywater 0.11.0 installs and attaches
- [x] Confirm `evalRString(code, { env })` passes the JSON args as expected: all modes, `summarize_progress`, and the allowlist rejection work
- [x] Measure (2026-11-25, desktop, packages likely browser-cached): R ready ~16.5 s after page load (init ~2 s, install ~5–13 s, attach ~1.6 s); live round 3–170 ms; installed R library ~120 MB incl. base R (largest: stringi 36, ggplot2 12, translations 9 MB). True cold download size not yet measured (worker requests aren't visible to the page)
- [x] Fixed: numeric answers with decimals were blocked by the input's `step` (form now `noValidate`)
- [x] Add a vitest test for `score.ts`: `npm test` (vitest 2.1.9, matches Vite 5)
- [ ] npm audit: 6 dev-only findings in Vite 5 / Vitest 2 (dev server, Vitest UI, tinypool); fixes need Vite 8 + Vitest 5 (major upgrade). Nothing ships to players
- [x] No feedback between pressing Play and a live round appearing: buttons now show "Building round…"

### Phase 1b — Browser version (live)
- [x] Public repo: https://github.com/sierrajohnson/tidywater-game
- [x] GitHub Pages via Actions (`.github/workflows/pages.yml`: test, build, deploy on push to `main`): https://sierrajohnson.github.io/tidywater-game/
- [x] Question bank committed (`app/public/bank/bank.json`) so CI doesn't need R; regenerate and commit after changing `r/twgame`
- [x] Verified live 2026-11-30: bank loads, R ready ~17 s after page load, live round plays
- [ ] Actions warn that checkout/setup-node/configure-pages v4–v5 target Node 20 (deprecated); bump action versions when convenient
- Needs internet: webR comes from webr.r-wasm.org and tidywater from r-universe on each visit (Phase 3 removes this)

### Phase 1c — Modes rework (2026-11-30)
- [x] Replaced "Call it" / "Hit the target" with Gut check (number line), Fill in the blank, Code it; added Mystery function
- [x] Distinct content per level for every mode; ~60 Which function? scenarios (was 20)
- [x] 5-round games with a summary; topics rotate within a game
- [x] Challenge links with friends' scores and pins; rebuilt in R when a round isn't in the bank
- [x] `check_code()` grading with hints (missing/extra/wrong arguments, wrong function, missing `@slot`); 3 tries, later tries worth less
- [x] Verified in the browser: every mode, challenge round-trip, Code it in webR, phone width
- [x] Fill in the blank had only 8–12 templates per level: now 28–36 (Phase 1g)
- [ ] Live online rooms (needs a backend; build on "Later: shared challenge scores")
- [ ] `setTimeLimit()` guard on player code is untested in webR; an infinite loop may hang the R worker

### Phase 1d — Learn vs fun (2026-11-30)
- [x] Home split into Learn (level meter) and Just for fun (Easy/Hard, challenges), with icons
- [x] Learn games track level per game; summary shows level up/down
- [x] Which function? + Fill in the blank combined as Function practice
- [x] Mystery: 1 round, no clue
- [x] Code it docs panel (help pages from webR's tidywater; verified in browser)
- [x] "Report a bug" link on Home and every question (prefilled GitHub issue: round id, prompt, choices/snippet, answers)
- [ ] Shared challenge leaderboards: deferred, see "Later: shared challenge scores"

### Phase 1e — Keep learning (2026-11-30)
- [x] Game icons are small drawings of each game screen (`GamePreview.tsx`), not emojis
- [x] Learning games: "Continue: next 5 rounds" on Home; summary offers "Keep going" and a "What I know" report (know / practice, with docs links)
- [x] Wrong first answer in a learning game: hint from the docs, one more try for half points; Code it opens the docs on the needed function after a failed try
- [x] History records the round's function (`fn`) so the report can group by skill
- [x] "Practice my weak spots" (Home and the report): up to 5 bank rounds for the skills in the practice list, weakest first, at the player's level when possible; doesn't change the level (`weakSpotRounds` in `practice.ts`)
- [x] Mystery tiles: dropped "Process" (too close to "Works on"); columns are Verb, Works on, Returns, Args

### Phase 1f — Explain (2026-11-30)
- [x] After answering: "Explain the code" (each tidywater call in the model code, only the arguments it uses, with their help-page descriptions; `define_water()` collapsed) and "Explain the chemistry" (what each function does behind the scenes, the models and sources it uses, and notes on chemicals dosed)
- [x] `explain_code()` in `r/twgame/R/explain.R` (on demand in webR, added to `js_callable`); chemistry notes in `fn_chemistry` (`chemistry.R`), written from tidywater's help pages (description, details, source)
- [ ] Water-chemistry review of every `fn_chemistry` note (see Phase 2)
- [ ] Explanations need R loaded; bank rounds answered before R is ready show the buttons disabled until it is

### Phase 1g — More questions (2026-12-25)
- [x] Which function?: 62 → 152 scenarios. Fill in the blank: 33 → 99 templates (option values now at level 1, `@slots` at level 2)
- [x] Gut check: 9 → 23 topics. Code it: 11 → 28 topic/level combinations (`code_one_water()` helper for single-water tasks)
- [x] Mystery: 5 more functions (`solvemass_solids`, `solvecost_solids`, `convert_watermg`, `plot_ions`, `plot_lead`), so every base tidywater function is in the catalog
- [x] `build_bank.R` draws fixed-pool modes 5x as often so the bank covers nearly every question
- Existing gut-check builders are unchanged so old challenge links rebuild the same rounds. Mystery Hard links shared before this change may rebuild a different function
- [x] Fewer repeats: the app picks each live round's seed (`randomSeed()`), because R's own seeds chained, so everyone who finished the same challenge got the same next rounds. Bank rounds already dealt are remembered on the device (`twgame.seen.v1`)
- [x] Replaced four older level 2 decoys (`ratio`, `cl2`, `target`, `co2`) that R accepted through partial argument matching; a test now guards against shortened answers as decoys

### Later: shared challenge scores (not started)
Today each link carries the scores of whoever passed it on; a friend only sees scores in the link they opened. A shared pool needs a place every player reads and writes. Keep the site on GitHub Pages and use a hosted database the browser calls directly.

| Option | Notes |
|---|---|
| **Supabase (preferred)** | Postgres + REST API; free tier is plenty. `@supabase/supabase-js` (~50 KB) or plain `fetch` (no new dependency). Row-level security fits "anyone can add, nobody can edit" |
| Firebase Firestore | Also free at this scale; heavier client, Google project to manage |
| Cloudflare Worker + D1 | Own function code; allows server-side re-scoring (anti-cheat) |

Design (Supabase):
- [ ] Tables: `challenges (id, game, tier, round_ids, created_at)`, `scores (challenge_id, name, points[], guesses[], created_at)`
- [ ] Row-level security: public read and insert only, no update/delete; checks for name ≤ 24 chars and 0–100 points per round
- [ ] `game/leaderboard.ts` next to `challenge.ts`: Share creates the challenge if new, inserts your score, copies a short link (`#c=<id>`); opening a link loads rounds + all scores; Summary shows the full board (optionally live)
- [ ] Fallback: database unreachable → today's self-contained link; old links keep working; the game still plays offline
- [ ] Person: create the Supabase project; put the public project URL and anon key in build env vars (`VITE_…`); the key is public by design, RLS protects the data. Optional cleanup of old challenges
- [ ] Ask before adding `@supabase/supabase-js` (or use `fetch`)

Trade-offs: scores are computed in the browser, so they can be faked (fine among friends; re-scoring needs the Worker option). Names would be stored by a third party and visible to anyone with the link, so the Phase 5 privacy statement must say so. Effort ~1 day.

### Phase 2 — Content and feel
- [ ] Review every explanation string, `fn_chemistry` note (`chemistry.R`) and tolerance with a water-chemistry eye (gut-check `zero` distances especially)
- [ ] Confirm dose units/basis shown to players match tidywater's (e.g. alum and ferric product basis)
- [x] More "Which function?" scenarios; avoid duplicate prompts (Phase 1g)
- [ ] Topic picker (not just random topic per mode)
- [ ] Streaks / simple progress feedback on Home
- [ ] v2 rounds (base functions only): CT pass/fail with `solvect_chlorine`; LSI sign with `calculate_corrosion`; residual after decay with `chemdose_chlordecay` (check the chosen inputs give non-zero residuals)

### Phase 3 — Offline and startup
- [ ] Serve webR's own files from the app (copy `webr` dist into `public/webr`, set `baseUrl`)
- [ ] Bundle jsonlite + tidywater + dependencies as a filesystem image (`rwasm::make_vfs_library`, then mount in `startR`); needs the `rwasm` R package (ask before installing)
- [ ] Loading indicator while R starts; bank rounds meanwhile
- [ ] Check total app size; trim if dependencies (ggplot2 etc.) make it too large

### Phase 4 — Mobile app
- [ ] Add Capacitor (`@capacitor/core`, `@capacitor/cli`, `@capacitor/android`, `@capacitor/ios`)
- [ ] Swap `localHistory` for a Capacitor SQLite `HistoryStore`
- [ ] Android build and run on a real device (Android Studio + JDK on Windows)
- [ ] iOS build (needs macOS + Xcode, or a macOS CI runner)
- [ ] App name, icon, splash screen

### Phase 5 — Release
- [ ] Store accounts (Google Play $25 once; Apple Developer $99/yr)
- [ ] Store listing; privacy statement (no data leaves the device)
- [ ] In-app disclaimer (already on Home) and link to tidywater on CRAN

## Needs a person
- Install Node LTS (Phase 1); later Android Studio + JDK (Phase 4)
- Approve new dependencies (vitest, rwasm, Capacitor plugins)
- A Mac or macOS CI for iOS builds
- Store accounts, signing keys, final app name

## Risks
- **Load time/size:** tidywater imports ggplot2, dplyr, tidyr, deSolve. Measure in Phase 1 before investing in polish.
- **R version match:** r-universe builds tidywater wasm for one R version; webR must match. Pin both.
- **tidywater must be attached:** `tidywater::define_water()` fails with "object 'discons' not found" unless `library(tidywater)` has run (internal lazy-data lookup). The app attaches it; worth fixing in tidywater.

## Validation commands
- R: `Rscript -e "devtools::test('r/twgame')"` (R 4.6.2: `C:\Program Files\R\R-4.6.2\bin\Rscript.exe`)
- Bank: `Rscript scripts/build_bank.R 20` from the repo root
- App: `cd app; npm run typecheck; npm run build`
