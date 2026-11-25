# tidywater game

A learning game for drinking-water chemistry. Each round asks you to pick a tidywater function, estimate the result of a chemical dose, or find the dose that hits a target. tidywater computes the answers, running in the app through [webR](https://docs.r-wasm.org/webr/latest/).

Inspired by ThinkR's Rlinguo. Status and roadmap: [PLAN.md](PLAN.md).

## Quick start

```powershell
# R side (from repo root)
& "C:\Program Files\R\R-4.6.2\bin\Rscript.exe" -e "devtools::test('r/twgame')"
& "C:\Program Files\R\R-4.6.2\bin\Rscript.exe" scripts/build_bank.R 20

# App (needs Node LTS)
cd app
npm install
npm run dev
```

Answers come from tidywater models, which vary in accuracy and applicability. For learning only.
