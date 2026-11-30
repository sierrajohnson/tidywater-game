# Project rules: tidywater game

Read `PLAN.md` first: it holds decisions, the round contract, and the phase checklist. Tick items there as they're done.

## Layout
- `r/twgame/` — R package that generates rounds (source of truth for game content).
- `scripts/build_bank.R` — writes `app/public/bank/bank.json` (generated, but committed so the web deploy doesn't need R; regenerate and commit after changing `r/twgame`).
- `app/` — Vite + React + TypeScript app. `npm run copy-r` copies `r/twgame/R/*.R` into `app/public/r/` (generated, gitignored).

## Rules
- Use only base tidywater functions. Never `_df` or `_chain` variants.
- No Brown and Caldwell or openWTP branding.
- Round shape is a contract: change `r/twgame/R/rounds.R`, `app/src/types.ts` and the R tests together.
- Only `app/src/r/webr.ts` talks to webR, and only through `js_call()`. New R entry points must be added to `js_callable` in `r/twgame/R/bridge.R`.
- Scoring stays in `app/src/game/score.ts`; R returns the answer and tolerance.
- R code must work when `source()`d in webR: no roxygen-only behavior, no compiled code, call tidywater with `tidywater::` and keep `library(tidywater)` attached (lazy data lookup needs it).
- After changing `r/twgame`, rerun the tests and regenerate the bank.
- Ask before adding npm or R dependencies.

## Commands
- R tests: `& "C:\Program Files\R\R-4.6.2\bin\Rscript.exe" -e "devtools::test('r/twgame')"`
- Bank: `& "C:\Program Files\R\R-4.6.2\bin\Rscript.exe" scripts/build_bank.R 20` (from repo root)
- App: `cd app; npm install; npm run dev` / `npm run typecheck` / `npm test` / `npm run build`
- Rscript and Node are not on PATH by default on this machine; use the full R path above.
