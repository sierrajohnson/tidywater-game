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

## Architecture

```
r/twgame/R/*.R  ──(desktop R)──▶ scripts/build_bank.R ──▶ app/public/bank/bank.json
       │
       └─(npm run copy-r)──▶ app/public/r/*.R ──(fetched, source()d in webR)

app/src/
  App.tsx            screen state; bank first, live rounds when R is ready
  r/webr.ts          ONLY module that touches webR: startR(), callR(fn, args)
  game/bank.ts       load + pick bank rounds
  game/score.ts      points from answer + tolerance
  game/storage.ts    HistoryStore (localStorage now)
  components/        Home, Play, Stats, WaterTable
  types.ts           Round / ProgressRow shapes; must match r/twgame/R/rounds.R
```

### Round contract (R list → JSON → `Round` in `types.ts`)
`id, mode, topic, difficulty, seed, prompt, water, input, answer, explanation, code, reference`
- `input`: `{type: "choice", choices}` or `{type: "number", unit, min, max, step}`
- `answer`: `{value}` for choice; `{value, unit, tolerance: {relative, full, zero}}` for numbers
- Change both `rounds.R` and `types.ts` together, plus the R tests.

## Game content (MVP)

| Mode | Topics | tidywater |
|---|---|---|
| Which function? | general, ph, toc, disinfection, corrosion | function names + help titles (`scenarios.R`) |
| Call it | ph, alk, toc | `define_water`, `chemdose_ph`, `chemdose_toc` |
| Hit the target | ph, alk | `solvedose_ph`, `solvedose_alk` |

Levels 1–3 widen the spread of starting waters (jittered rows of `tidywater::water_df`) and, for "Which function?", use same-topic distractors and four choices.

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

### Phase 2 — Content and feel
- [ ] Review every explanation string and tolerance with a water-chemistry eye (e.g. CO2 "Call it · alk" says alkalinity doesn't change, but the model moved 94.4 → 94.5)
- [ ] Confirm dose units/basis shown to players match tidywater's (e.g. alum and ferric product basis)
- [ ] More "Which function?" scenarios; avoid duplicate prompts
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
