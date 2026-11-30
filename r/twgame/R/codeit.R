# "Code it": the player writes tidywater code; webR runs it and check_code()
# explains what differs from the model solution. Scoring stays in the app
# (it compares the returned value with answer$value + tolerance).
# Level 1: one call, starter code given. Level 2: blank editor.
# Level 3: multi-step tasks (solve a dose then apply it, blend then dose).

code_starter_blank <- "# `%s` %s already defined. Make the last line your answer.\n"

round_code_it <- function(topic, difficulty) {
  t <- code_builders[[topic]](difficulty)
  starter <- if (difficulty == 1L && !is.null(t$starter)) t$starter else
    sprintf(code_starter_blank, t$objects, if (grepl(",", t$objects)) "are" else "is")
  list(
    prompt = t$prompt,
    water = t$water,
    input = list(type = "code", setup = t$setup, starter = starter, unit = t$unit),
    answer = list(value = signif(t$value, 4), unit = t$unit, tolerance = t$tol),
    explanation = t$explanation,
    code = t$solution,
    reference = list(fn = t$fn, url = help_url(t$fn))
  )
}

# Evaluate a solution in a fresh environment built from setup; returns the last value.
eval_code <- function(setup, code) {
  env <- new.env(parent = globalenv())
  for (e in parse(text = setup)) quiet(eval(e, env))
  value <- NULL
  for (e in parse(text = code)) value <- quiet(eval(e, env))
  value
}

code_single <- function(difficulty, slot) {
  params <- random_water(difficulty)
  w <- make_water(params)
  # CO2 leaves alkalinity unchanged, which would let `water@alk` pass without any tidywater call.
  chem <- pick(if (slot == "alk") setdiff(names(chem_info), "co2") else names(chem_info))
  dose <- random_dose(chem)
  solution <- sprintf("out <- chemdose_ph(water, %s = %s)\nout@%s", chem, dose, slot)
  setup <- water_code(params)
  what <- c(ph = "pH", alk = "alkalinity (mg/L as CaCO3)")[[slot]]
  list(
    prompt = sprintf("Use tidywater to find the %s after adding %s mg/L of %s.", what, dose, chem_label(chem)),
    water = water_summary(w), setup = setup, objects = "water",
    starter = sprintf("out <- chemdose_ph(water, )\nout@%s", slot),
    solution = solution, value = eval_code(setup, solution),
    unit = if (slot == "ph") "" else "mg/L as CaCO3",
    tol = if (slot == "ph") tolerance(FALSE, 0.005, 0.05) else tolerance(TRUE, 0.002, 0.03),
    explanation = sprintf("chemdose_ph() takes the dose as an argument named after the chemical (`%s`), and the result is a water: read it with @%s.", chem, slot),
    fn = "chemdose_ph"
  )
}

code_builders <- list(
  ph = function(difficulty) code_single(difficulty, "ph"),
  alk = function(difficulty) code_single(difficulty, "alk"),
  toc = function(difficulty) {
    params <- random_water(difficulty)
    w <- make_water(params)
    chem <- pick(c("alum", "ferricchloride"))
    dose <- random_dose(chem)
    setup <- water_code(params)
    solution <- sprintf("out <- chemdose_toc(water, %s = %s)\nout@toc", chem, dose)
    list(
      prompt = sprintf("Use tidywater to find the TOC after coagulating with %s mg/L of %s.", dose, chem_label(chem)),
      water = water_summary(w), setup = setup, objects = "water",
      starter = "out <- chemdose_toc(water, )\nout@toc",
      solution = solution, value = eval_code(setup, solution), unit = "mg/L",
      tol = tolerance(TRUE, 0.002, 0.03),
      explanation = "chemdose_toc() predicts TOC removal by coagulation; its result is a water with an updated @toc.",
      fn = "chemdose_toc"
    )
  },
  dose = function(difficulty) {
    for (i in 1:20) {
      params <- random_water(difficulty)
      w <- make_water(params)
      if (w@ph < 8.3) break
    }
    chem <- pick(c("naoh", "caoh2", "na2co3"))
    target <- round(min(w@ph + stats::runif(1, 0.4, 1.2), 9.5), 1)
    setup <- water_code(params)
    solution <- sprintf('solvedose_ph(water, target_ph = %s, chemical = "%s")', target, chem)
    list(
      prompt = sprintf("Use tidywater to find the dose of %s (mg/L) that brings this water to pH %s.", chem_label(chem), target),
      water = water_summary(w), setup = setup, objects = "water",
      solution = solution, value = eval_code(setup, solution), unit = "mg/L",
      tol = tolerance(TRUE, 0.002, 0.03),
      explanation = sprintf('solvedose_ph() returns the dose directly (a number). The chemical goes in as a string: chemical = "%s".', chem),
      fn = "solvedose_ph"
    )
  },
  blend = function(difficulty) {
    p1 <- random_water(difficulty)
    p2 <- random_water(difficulty)
    r <- pick(c(0.3, 0.4, 0.6, 0.7))
    setup <- paste(water_code(p1, "w1"), water_code(p2, "w2"), sep = "\n")
    solution <- sprintf("blend <- blend_waters(list(w1, w2), c(%s, %s))\nblend@ph", r, 1 - r)
    list(
      prompt = sprintf("Blend %d%% of w1 with %d%% of w2. What is the pH of the blend?", round(100 * r), round(100 * (1 - r))),
      water = NULL, setup = setup, objects = "w1`, `w2",
      solution = solution, value = eval_code(setup, solution), unit = "",
      tol = tolerance(FALSE, 0.005, 0.05),
      explanation = "blend_waters() takes a list of waters and a vector of flow ratios that sum to 1.",
      fn = "blend_waters"
    )
  },
  adjust = function(difficulty) {
    for (i in 1:20) {
      params <- random_water(difficulty)
      w <- make_water(params)
      if (w@ph < 8.3) break
    }
    target <- round(min(w@ph + stats::runif(1, 0.4, 1.2), 9.5), 1)
    setup <- water_code(params)
    solution <- sprintf(
      'dose <- solvedose_ph(water, target_ph = %s, chemical = "naoh")\nout <- chemdose_ph(water, naoh = dose)\nout@alk',
      target
    )
    list(
      prompt = sprintf("Find the caustic soda dose that raises pH to %s, apply it, and report the alkalinity afterward (mg/L as CaCO3).", target),
      water = water_summary(w), setup = setup, objects = "water",
      solution = solution, value = eval_code(setup, solution), unit = "mg/L as CaCO3",
      tol = tolerance(TRUE, 0.002, 0.03),
      explanation = "Two steps: solvedose_ph() finds the dose, chemdose_ph() applies it. Caustic adds alkalinity as it raises pH.",
      fn = "solvedose_ph"
    )
  },
  coag = function(difficulty) {
    params <- random_water(difficulty)
    w <- make_water(params)
    dose <- random_dose("ferricchloride")
    setup <- water_code(params)
    solution <- sprintf(
      "out <- chemdose_toc(water, ferricchloride = %s)\n100 * (water@toc - out@toc) / water@toc", dose
    )
    list(
      prompt = sprintf("Coagulate with %s mg/L of ferric chloride. What percent of the TOC is removed?", dose),
      water = water_summary(w), setup = setup, objects = "water",
      solution = solution, value = eval_code(setup, solution), unit = "%",
      tol = tolerance(FALSE, 0.2, 2),
      explanation = "chemdose_toc() gives the coagulated water; percent removal is 100 * (before - after) / before.",
      fn = "chemdose_toc"
    )
  },
  blend_dose = function(difficulty) {
    p1 <- random_water(difficulty)
    p2 <- random_water(difficulty)
    r <- pick(c(0.3, 0.4, 0.6, 0.7))
    dose <- random_dose("naoh")
    setup <- paste(water_code(p1, "w1"), water_code(p2, "w2"), sep = "\n")
    solution <- sprintf(
      "blend <- blend_waters(list(w1, w2), c(%s, %s))\nout <- chemdose_ph(blend, naoh = %s)\nout@ph", r, 1 - r, dose
    )
    list(
      prompt = sprintf("Blend %d%% of w1 with %d%% of w2, then add %s mg/L of caustic soda. What is the final pH?",
        round(100 * r), round(100 * (1 - r)), dose),
      water = NULL, setup = setup, objects = "w1`, `w2",
      solution = solution, value = eval_code(setup, solution), unit = "",
      tol = tolerance(FALSE, 0.005, 0.05),
      explanation = "Blend first, then dose the blended water: chemdose_ph(blend, naoh = ...).",
      fn = "blend_waters"
    )
  }
)

# ---- Grading -----------------------------------------------------------------

#' Run the player's code and explain how it differs from the solution.
#' Returns list(ran, value, feedback). value is a single number or NULL.
check_code <- function(setup, solution, code) {
  base <- new.env(parent = globalenv())
  for (e in parse(text = setup)) quiet(eval(e, base))
  sol_env <- new.env(parent = base)
  sol_exprs <- parse(text = solution, keep.source = FALSE)
  for (e in sol_exprs) quiet(eval(e, sol_env))

  user_exprs <- tryCatch(parse(text = code, keep.source = FALSE), error = function(e) e)
  if (inherits(user_exprs, "error")) {
    msg <- sub("^<text>:", "line ", conditionMessage(user_exprs))
    return(list(ran = FALSE, value = NULL, feedback = list(sprintf("R couldn't read your code: %s", msg))))
  }
  if (length(user_exprs) == 0L) {
    return(list(ran = FALSE, value = NULL, feedback = list("Write some code first.")))
  }

  user_env <- new.env(parent = base)
  setTimeLimit(elapsed = 10, transient = TRUE)
  on.exit(setTimeLimit(elapsed = Inf), add = TRUE)
  res <- tryCatch({
    v <- NULL
    for (e in user_exprs) v <- quiet(eval(e, user_env))
    list(value = v)
  }, error = function(e) list(error = conditionMessage(e)))
  setTimeLimit(elapsed = Inf)

  feedback <- call_feedback(sol_exprs, user_exprs, sol_env, user_env)
  if (!is.null(res$error)) {
    msg <- gsub("\\s+", " ", gsub("\033\\[[0-9;]*m", "", res$error))
    return(list(ran = FALSE, value = NULL, feedback = as.list(c(sprintf("Your code stopped with an error: %s", msg), feedback))))
  }

  v <- res$value
  value <- NULL
  if (methods::is(v, "water")) {
    feedback <- c("Your last line returns a whole water object. Pull the number out with @, e.g. `out@ph`.", feedback)
  } else if (is.numeric(v) && length(v) == 1L && is.finite(v)) {
    value <- unname(as.numeric(v))
  } else {
    feedback <- c("Make the last line a single number.", feedback)
  }
  list(ran = TRUE, value = value, feedback = as.list(unique(feedback)))
}

tw_fn_name <- function(e) {
  f <- e[[1]]
  if (is.name(f)) return(as.character(f))
  if (is.call(f) && identical(f[[1]], as.name("::")) && identical(f[[2]], as.name("tidywater"))) {
    return(as.character(f[[3]]))
  }
  NA_character_
}

# All calls to tidywater functions (in order) and all @slot reads.
code_parts <- function(exprs) {
  exports <- getNamespaceExports("tidywater")
  calls <- list()
  slots <- character()
  walk <- function(e) {
    if (!is.call(e)) return(invisible())
    if (identical(e[[1]], as.name("@")) && is.name(e[[3]])) slots <<- c(slots, as.character(e[[3]]))
    nm <- tw_fn_name(e)
    if (!is.na(nm) && nm %in% exports) calls[[length(calls) + 1L]] <<- e
    parts <- as.list(e)
    for (i in seq_along(parts)) if (is.call(parts[[i]])) walk(parts[[i]])
  }
  for (e in exprs) walk(e)
  list(calls = calls, slots = unique(slots))
}

normalize_call <- function(e) {
  nm <- tw_fn_name(e)
  tryCatch(match.call(getExportedValue("tidywater", nm), e), error = function(err) e)
}

show_value <- function(x) {
  if (is.character(x)) return(sprintf('"%s"', x))
  paste(format(x), collapse = ", ")
}

call_feedback <- function(sol_exprs, user_exprs, sol_env, user_env) {
  sol <- code_parts(sol_exprs)
  usr <- code_parts(user_exprs)
  usr_names <- vapply(usr$calls, tw_fn_name, "")
  out <- character()

  for (sc in sol$calls) {
    f <- tw_fn_name(sc)
    hits <- which(usr_names == f)
    if (!length(hits)) {
      others <- setdiff(unique(usr_names), c(f, "define_water", vapply(sol$calls, tw_fn_name, "")))
      out <- c(out, if (length(others)) {
        sprintf("This task needs %s(); you used %s.", f, paste0(others, "()", collapse = " and "))
      } else {
        sprintf("Your code never calls %s().", f)
      })
      next
    }
    s <- as.list(normalize_call(sc))[-1]
    u <- as.list(normalize_call(usr$calls[[hits[1]]]))[-1]
    s_names <- names(s) %||% rep("", length(s))
    u_names <- names(u) %||% rep("", length(u))
    defaults <- formals(getExportedValue("tidywater", f))

    for (a in s_names[nzchar(s_names)]) {
      if (!a %in% u_names) {
        out <- c(out, sprintf("%s() is missing `%s = %s`.", f, a, paste(deparse(s[[a]]), collapse = "")))
        next
      }
      sv <- tryCatch(eval(s[[a]], sol_env), error = function(e) NULL)
      uv <- tryCatch(eval(u[[a]], user_env), error = function(e) NULL)
      if (is.atomic(sv) && is.atomic(uv) && !is.null(sv) && !is.null(uv) && !isTRUE(all.equal(sv, uv, tolerance = 1e-3))) {
        out <- c(out, sprintf("In %s(), `%s` is %s but the task needs %s.", f, a, show_value(uv), show_value(sv)))
      }
    }
    for (a in setdiff(u_names[nzchar(u_names)], s_names)) {
      uv <- tryCatch(eval(u[[a]], user_env), error = function(e) NULL)
      dv <- tryCatch(eval(defaults[[a]]), error = function(e) NULL)
      if (!(is.atomic(uv) && is.atomic(dv) && length(dv) >= 1 && isTRUE(all.equal(uv, dv[1])))) {
        out <- c(out, sprintf("%s() has an extra argument `%s`; the task doesn't use it.", f, a))
      }
    }
    if (any(!nzchar(u_names) & seq_along(u) > 1)) {
      out <- c(out, sprintf("Name the arguments after `water` in %s(), e.g. `naoh = 10`.", f))
    }
  }
  missing_slots <- setdiff(sol$slots, usr$slots)
  if (length(missing_slots)) {
    out <- c(out, sprintf("The answer comes from %s.", paste0("@", missing_slots, collapse = " and ")))
  }
  unique(out)
}
