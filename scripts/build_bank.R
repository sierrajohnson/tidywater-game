# Build the offline question bank shipped with the app.
# Run from the repo root:  Rscript scripts/build_bank.R [rounds_per_combo]
# Output: app/public/bank/bank.json (generated, gitignored; rerun when r/twgame changes)

args <- commandArgs(trailingOnly = TRUE)
n <- if (length(args)) as.integer(args[1]) else 20L

suppressMessages(pkgload::load_all("r/twgame", quiet = TRUE))

rounds <- list()
seed <- 1L
for (mode in names(round_modes)) {
  for (topic in round_modes[[mode]]) {
    for (difficulty in 1:3) {
      for (i in seq_len(n)) {
        rounds[[length(rounds) + 1L]] <- new_round(mode, topic, difficulty, seed = seed)
        seed <- seed + 1L
      }
    }
  }
}

bank <- list(
  generated = format(Sys.time(), "%Y-%m-%dT%H:%M:%S%z"),
  tidywater = as.character(utils::packageVersion("tidywater")),
  twgame = as.character(utils::packageVersion("twgame")),
  rounds = rounds
)

dir.create("app/public/bank", recursive = TRUE, showWarnings = FALSE)
jsonlite::write_json(bank, "app/public/bank/bank.json", auto_unbox = TRUE, null = "null", na = "null", digits = NA)
message(sprintf("Wrote %d rounds to app/public/bank/bank.json", length(rounds)))
