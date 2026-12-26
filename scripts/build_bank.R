# Build the offline question bank shipped with the app.
# Run from the repo root:  Rscript scripts/build_bank.R [rounds_per_combo]
# Output: app/public/bank/bank.json (generated but committed so CI needs no R; rerun when r/twgame changes)

args <- commandArgs(trailingOnly = TRUE)
n <- if (length(args)) as.integer(args[1]) else 20L

suppressMessages(pkgload::load_all("r/twgame", quiet = TRUE))

rounds <- list()
seen <- character()
seed <- 1L
for (mode in round_mode_names) {
  for (difficulty in 1:3) {
    for (topic in mode_topics(mode, difficulty)) {
      # Fixed pools: draw more often so (nearly) every question makes it into the bank; repeats are skipped below.
      draws <- if (mode %in% c("which_function", "fill_blank", "mystery")) 5L * n else n
      for (i in seq_len(draws)) {
        r <- new_round(mode, topic, difficulty, seed = seed)
        seed <- seed + 1L
        # Multiple-choice modes draw from a fixed pool; skip exact repeats.
        key <- paste(mode, difficulty, r$prompt, r$answer$value)
        if (key %in% seen) next
        seen <- c(seen, key)
        rounds[[length(rounds) + 1L]] <- r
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
