round_fields <- c(
  "id", "mode", "topic", "difficulty", "seed", "prompt", "water",
  "input", "answer", "explanation", "code", "reference"
)

test_that("every mode/topic/difficulty generates a complete round", {
  for (mode in names(round_modes)) {
    for (topic in round_modes[[mode]]) {
      for (difficulty in 1:3) {
        r <- new_round(mode, topic, difficulty, seed = 42)
        expect_named(r, round_fields, ignore.order = TRUE)
        expect_true(nzchar(r$prompt))
        if (r$input$type == "number") {
          expect_true(is.finite(r$answer$value), info = r$id)
          expect_true(r$answer$value >= r$input$min && r$answer$value <= r$input$max, info = r$id)
        } else {
          expect_true(r$answer$value %in% r$input$choices, info = r$id)
          expect_equal(anyDuplicated(r$input$choices), 0L, info = r$id)
        }
      }
    }
  }
})

test_that("same seed gives the same round", {
  expect_identical(new_round("call_it", "ph", 2, seed = 7), new_round("call_it", "ph", 2, seed = 7))
  expect_identical(new_round("hit_target", seed = 99), new_round("hit_target", seed = 99))
})

test_that("scenario answers are real tidywater functions, not _df/_chain", {
  exported <- getNamespaceExports("tidywater")
  expect_true(all(scenarios$answer %in% exported))
  expect_false(any(grepl("_(df|chain)$", scenarios$answer)))
})

test_that("hit_target pH answer reaches the target", {
  for (seed in 1:10) {
    r <- new_round("hit_target", "ph", 1, seed = seed)
    set.seed(seed)
    # Rebuild the water from the round's own code and dose it with the answer.
    env <- new.env()
    eval(parse(text = strsplit(r$code, "\n")[[1]][1]), envir = env)
    target <- as.numeric(sub(".*pH ([0-9.]+)\\?$", "\\1", r$prompt))
    chem <- sub('.*chemical = "([a-z0-9]+)".*', "\\1", r$code)
    w <- suppressWarnings(do.call(
      tidywater::chemdose_ph,
      c(list(env$water), stats::setNames(list(r$answer$value), chem))
    ))
    expect_equal(w@ph, target, tolerance = 0.1, info = r$id)
  }
})

test_that("js_call round-trips JSON and blocks other functions", {
  out <- jsonlite::fromJSON(js_call("new_round", '{"mode":"call_it","topic":"alk","seed":3}'))
  expect_equal(out$mode, "call_it")
  expect_equal(out$topic, "alk")
  expect_error(js_call("system", '{"command":"echo"}'), "not callable")
})

test_that("summarize_progress groups by mode and topic", {
  h <- data.frame(mode = c("call_it", "call_it", "hit_target"), topic = c("ph", "ph", "alk"), points = c(100, 50, 90))
  s <- summarize_progress(h)
  expect_length(s, 2)
  expect_equal(s[[1]]$n, 2)
  expect_equal(s[[1]]$pct_correct, 50)
  expect_length(summarize_progress(list()), 0)
  expect_equal(js_call("summarize_progress", '{"history":[]}'), "[]")
})
