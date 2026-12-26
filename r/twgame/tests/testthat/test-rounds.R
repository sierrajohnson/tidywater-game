round_fields <- c(
  "id", "mode", "topic", "difficulty", "seed", "prompt", "water",
  "input", "answer", "explanation", "code", "reference", "hint"
)

test_that("learning rounds carry a docs hint for a second try", {
  for (d in 1:3) {
    for (topic in mode_topics("fill_blank", d)) {
      for (seed in 1:4) {
        r <- new_round("fill_blank", topic, d, seed = seed)
        has_text <- !is.null(r$hint$text) && nzchar(r$hint$text)
        wrong <- setdiff(r$input$choices, r$answer$value)
        has_choices <- length(wrong) > 0 && setequal(names(r$hint$choices), wrong)
        expect_true(has_text || has_choices, info = r$id)
        # Arg/value docs may use the word itself or list the allowed values; a function title must not name it.
        if (has_text && topic == "fns") expect_false(grepl(r$answer$value, r$hint$text, fixed = TRUE), info = r$id)
      }
    }
    r <- new_round("which_function", difficulty = d, seed = 3)
    expect_setequal(names(r$hint$choices), setdiff(r$input$choices, r$answer$value))
  }
  expect_null(new_round("gut_check", "ph", 1, seed = 1)$hint)
  expect_match(fn_choice_hint("coagulate_toc"), "isn't a tidywater function")
  expect_match(arg_doc("solvedose_ph", "target_ph"), "final pH")
})

test_that("every mode/level/topic generates a complete round", {
  for (mode in round_mode_names) {
    for (difficulty in 1:3) {
      topics <- mode_topics(mode, difficulty)
      expect_true(length(topics) > 0, info = paste(mode, difficulty))
      for (topic in topics) {
        for (seed in 1:3) {
          r <- new_round(mode, topic, difficulty, seed = seed)
          expect_named(r, round_fields, ignore.order = TRUE)
          expect_true(nzchar(r$prompt), info = r$id)
          type <- r$input$type
          if (type == "line") {
            expect_true(is.finite(r$answer$value), info = r$id)
            expect_true(r$answer$value >= r$input$min && r$answer$value <= r$input$max, info = r$id)
            expect_equal(r$answer$tolerance$curve, "exp")
          } else if (type == "code") {
            expect_true(is.finite(r$answer$value), info = r$id)
            expect_true(nzchar(r$input$setup) && nzchar(r$input$starter), info = r$id)
          } else if (type == "choice") {
            expect_true(r$answer$value %in% r$input$choices, info = r$id)
            expect_equal(anyDuplicated(r$input$choices), 0L, info = r$id)
          } else if (type == "text") {
            expect_true(grepl("____", r$input$snippet, fixed = TRUE), info = r$id)
          } else if (type == "mystery") {
            fns <- vapply(r$input$catalog, `[[`, "", "fn")
            expect_true(r$answer$value %in% fns, info = r$id)
          } else {
            fail(paste("unknown input type", type))
          }
        }
      }
    }
  }
})

test_that("levels use different content", {
  for (mode in c("gut_check", "code_it")) {
    expect_length(intersect(mode_topics(mode, 1), mode_topics(mode, 3)), 0)
  }
  ans <- function(d) unique(vapply(1:40, function(s) new_round("which_function", difficulty = d, seed = s)$answer$value, ""))
  # A few everyday functions come back at level 3 with an unusual task (e.g. CCPP), but rarely.
  expect_lt(length(intersect(ans(1), ans(3))), 0.25 * length(ans(3)))
})

test_that("same seed gives the same round", {
  expect_identical(new_round("gut_check", "ph", 1, seed = 7), new_round("gut_check", "ph", 1, seed = 7))
  expect_identical(new_round("which_function", seed = 99), new_round("which_function", seed = 99))
})

test_that("catalog, scenarios and decoys are consistent", {
  exported <- getNamespaceExports("tidywater")
  expect_true(all(fn_catalog$fn %in% exported))
  expect_false(any(grepl("_(df|chain|once)$", fn_catalog$fn)))
  expect_true(all(scenarios$answer %in% fn_catalog$fn))
  expect_false(any(fake_fns$fn %in% exported))
  expect_equal(anyDuplicated(scenarios$prompt), 0L)
  for (d in 1:3) expect_true(any(fn_catalog$level == d))
})

test_that("level 2 which_function decoys are look-alikes; level 3 can include fakes", {
  r <- new_round("which_function", "ph", 2, seed = 1)
  ans <- fn_catalog[fn_catalog$fn == r$answer$value, ]
  others <- fn_catalog[fn_catalog$fn %in% setdiff(r$input$choices, r$answer$value), ]
  expect_true(any(others$family == ans$family | others$target == ans$target))
  fakes <- unlist(lapply(1:30, function(s) {
    x <- new_round("which_function", difficulty = 3, seed = s)
    intersect(x$input$choices, fake_fns$fn)
  }))
  expect_true(length(fakes) > 0)
})

test_that("fill-in-the-blank snippets run once filled", {
  env <- new.env(parent = globalenv())
  env$water <- suppressWarnings(tidywater::define_water(
    ph = 7.5, temp = 20, alk = 80, tot_hard = 100, ca = 30, mg = 8, na = 20, k = 5,
    cl = 30, so4 = 40, toc = 3, doc = 2.7, uv254 = 0.08, br = 50
  ))
  env$w1 <- env$water
  env$w2 <- suppressWarnings(tidywater::define_water(ph = 8.2, temp = 15, alk = 150, tot_hard = 150, toc = 2, doc = 1.8, uv254 = 0.05))
  for (t in blank_templates) {
    code <- sub("____", t$answer, t$snippet, fixed = TRUE)
    expect_no_error(quiet(eval(parse(text = code), envir = new.env(parent = env))), message = code)
    expect_false(t$answer %in% c(t$far, t$near), info = code)
    expect_gt(length(explain_code(code)$calls), 0)
  }
})

test_that("no argument decoy is a shortened answer, which R would accept", {
  for (t in Filter(function(t) t$topic == "args" && t$level < 3, blank_templates)) {
    decoys <- if (t$level == 1) t$far else t$near
    args <- names(formals(getExportedValue("tidywater", t$fn)))
    expect_false(t$answer %in% args[pmatch(decoys, args)], info = t$prompt)
  }
})

test_that("every fill-in-the-blank template has a hint and enough decoys", {
  keys <- vapply(blank_templates, function(t) paste(t$prompt, t$snippet), "")
  expect_equal(anyDuplicated(keys), 0L)
  for (t in blank_templates) {
    decoys <- list(t$far, t$near, character())[[t$level]]
    expect_length(decoys, c(2, 3, 0)[t$level])
    h <- blank_hint(t, if (t$level < 3) c(t$answer, decoys))
    expect_true(!is.null(h$text) || !is.null(h$choices), info = t$snippet)
  }
})

test_that("each level has a deep enough question pool", {
  for (d in 1:3) {
    expect_gte(sum(scenarios$level == d), 40)
    expect_gte(sum(vapply(blank_templates, function(t) t$level == d, logical(1))), 25)
    expect_gte(length(mode_topics("gut_check", d)), 6)
    expect_gte(length(mode_topics("code_it", d)), 7)
  }
})

test_that("mystery catalog n_args come from tidywater", {
  r <- new_round("mystery", difficulty = 1, seed = 2)
  entry <- Filter(function(x) x$fn == "solvedose_ph", r$input$catalog)[[1]]
  expect_equal(entry$n_args, length(formals(tidywater::solvedose_ph)))
  expect_null(r$input$clue)
  expect_gt(length(r$input$catalog), sum(fn_catalog$level == 1))
})

test_that("fn_help returns usage and help text for base functions only", {
  expect_true("chemdose_ph" %in% help_fns())
  expect_false(any(grepl("_(df|chain|once)$", help_fns())))
  h <- fn_help("chemdose_ph")
  expect_match(h$usage, "^chemdose_ph\\(water")
  expect_match(h$text, "water", fixed = TRUE)
  expect_match(h$url, "chemdose_ph")
  expect_error(fn_help("system"), "not a tidywater function")
  out <- jsonlite::fromJSON(js_call("fn_help", '{"fn":"define_water"}'))
  expect_equal(out$fn, "define_water")
})

test_that("check_code accepts the solution and explains mistakes", {
  for (d in 1:3) {
    for (topic in mode_topics("code_it", d)) {
      r <- new_round("code_it", topic, d, seed = 5)
      res <- check_code(r$input$setup, r$code, r$code)
      expect_true(res$ran, info = r$id)
      expect_equal(res$value, r$answer$value, tolerance = 1e-3, info = r$id)
      expect_length(res$feedback, 0)
    }
  }

  r <- new_round("code_it", "ph", 1, seed = 3)
  chem <- sub(".*chemdose_ph\\(water, ([a-z0-9]+) = .*", "\\1", r$code)
  wrong_dose <- check_code(r$input$setup, r$code, sprintf("out <- chemdose_ph(water, %s = 1)\nout@ph", chem))
  expect_match(unlist(wrong_dose$feedback), "`.+` is 1 but the task needs", all = FALSE)

  wrong_fn <- check_code(r$input$setup, r$code, sprintf("out <- chemdose_toc(water, %s = 1)\nout@toc", chem))
  expect_match(unlist(wrong_fn$feedback), "needs chemdose_ph\\(\\); you used chemdose_toc\\(\\)", all = FALSE)

  water_out <- check_code(r$input$setup, r$code, sub("\nout@ph", "\nout", r$code, fixed = TRUE))
  expect_null(water_out$value)
  expect_match(unlist(water_out$feedback), "whole water object", all = FALSE)

  bad <- check_code(r$input$setup, r$code, "chemdose_ph(water,")
  expect_false(bad$ran)
  err <- check_code(r$input$setup, r$code, "stop('boom')")
  expect_match(unlist(err$feedback), "boom", all = FALSE)
})

test_that("js_call round-trips JSON and blocks other functions", {
  out <- jsonlite::fromJSON(js_call("new_round", '{"mode":"gut_check","topic":"alk","seed":3}'))
  expect_equal(out$mode, "gut_check")
  expect_equal(out$topic, "alk")
  expect_error(js_call("system", '{"command":"echo"}'), "not callable")
  r <- new_round("code_it", "toc", 1, seed = 4)
  res <- jsonlite::fromJSON(js_call("check_code", jsonlite::toJSON(
    list(setup = r$input$setup, solution = r$code, code = r$code), auto_unbox = TRUE
  )))
  expect_true(res$ran)
})

test_that("summarize_progress groups by mode and topic", {
  h <- data.frame(mode = c("gut_check", "gut_check", "mystery"), topic = c("ph", "ph", "function"), points = c(100, 50, 90))
  s <- summarize_progress(h)
  expect_length(s, 2)
  expect_equal(s[[1]]$n, 2)
  expect_equal(s[[1]]$pct_correct, 50)
  expect_length(summarize_progress(list()), 0)
  expect_equal(js_call("summarize_progress", '{"history":[]}'), "[]")
})

test_that("explain_code covers every round's code with used arguments and chemistry", {
  expect_true(all(fn_catalog$fn %in% names(fn_chemistry)))
  for (mode in round_mode_names) {
    for (d in 1:3) {
      for (topic in mode_topics(mode, d)) {
        r <- new_round(mode, topic, d, seed = 2)
        e <- explain_code(r$code)
        expect_true(length(e$calls) > 0, info = r$id)
        expect_true(all(vapply(e$chemistry, function(x) !is.null(x$text), logical(1))), info = r$id)
      }
    }
  }
  e <- explain_code("out <- chemdose_ph(water, alum = 30)\nout@ph")
  expect_equal(vapply(e$calls[[1]]$args, `[[`, "", "name"), c("water", "alum"))
  expect_match(e$calls[[1]]$args[[2]]$doc, "alum", ignore.case = TRUE)
  expect_equal(e$chemistry[[1]]$chemicals[[1]]$name, "Alum")
  ch <- explain_code("?chemdose_chloramine")$chemistry[[1]]
  expect_match(ch$refs, "Vikesland")
  w <- explain_code('water <- define_water(ph = 7, alk = 50)\nsolvedose_ph(water, target_ph = 8, chemical = "naoh")')
  expect_true(w$calls[[1]]$setup)
  expect_equal(w$chemistry[[2]]$fn, "define_water") # starting water explained last
  expect_equal(w$chemistry[[1]]$chemicals[[1]]$name, "Caustic soda (NaOH)")
  expect_length(explain_code("1 +")$calls, 0)
  out <- jsonlite::fromJSON(js_call("explain_code", '{"code":"chemdose_ph(water, naoh = 5)"}'), simplifyVector = FALSE)
  expect_equal(out$calls[[1]]$fn, "chemdose_ph")
})
