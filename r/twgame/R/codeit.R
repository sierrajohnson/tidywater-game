# "Code it": the player writes tidywater code; webR runs it and check_code()
# explains what differs from the model solution. Scoring stays in the app
# (it compares the returned value with answer$value + tolerance).
# Level 1: one call, starter code given. Level 2: blank editor.
# Level 3: multi-step tasks (solve a dose then apply it, blend then dose).

code_starter_blank <- "# `%s` %s already defined. Make the last line your answer.\n"

round_code_it <- function(topic, difficulty) {
  t <- NULL
  for (attempt in 1:30) {
    t <- tryCatch(code_builders[[topic]](difficulty), error = function(e) NULL)
    if (!is.null(t) && length(t$value) == 1L && is.finite(t$value)) break
    t <- NULL
  }
  if (is.null(t)) stop(sprintf("Could not generate a code_it '%s' round.", topic))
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

# A task on one starting water; the answer comes from running the solution.
code_one_water <- function(params, prompt, solution, unit, explanation, fn,
                           starter = NULL, tol = tolerance(TRUE, 0.002, 0.03)) {
  setup <- water_code(params)
  list(
    prompt = prompt, water = water_summary(make_water(params)), setup = setup, objects = "water",
    starter = starter, solution = solution, value = eval_code(setup, solution), unit = unit,
    tol = tol, explanation = explanation, fn = fn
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
  },

  # ---- More tasks, same levels ----
  # Levels 1 and 2 (starter code only shows at level 1)
  hard = function(difficulty) {
    dose <- random_dose("caoh2")
    code_one_water(
      random_water(difficulty),
      prompt = sprintf("Use tidywater to find the total hardness (mg/L as CaCO3) after adding %s mg/L of %s.", dose, chem_label("caoh2")),
      starter = "out <- chemdose_ph(water, )\nout@tot_hard",
      solution = sprintf("out <- chemdose_ph(water, caoh2 = %s)\nout@tot_hard", dose), unit = "mg/L as CaCO3",
      explanation = "Lime adds calcium. chemdose_ph() updates every ion, so total hardness is in @tot_hard.", fn = "chemdose_ph"
    )
  },
  uv = function(difficulty) {
    chem <- pick(c("alum", "ferricchloride"))
    dose <- random_dose(chem)
    code_one_water(
      random_water(difficulty),
      prompt = sprintf("Use tidywater to find UV254 (1/cm) after coagulating with %s mg/L of %s.", dose, chem_label(chem)),
      starter = "out <- chemdose_toc(water, )\nout@uv254",
      solution = sprintf("out <- chemdose_toc(water, %s = %s)\nout@uv254", chem, dose), unit = "1/cm",
      explanation = "chemdose_toc() updates TOC, DOC and UV254 together. Read UV254 with @uv254.", fn = "chemdose_toc"
    )
  },
  aerate = function(difficulty) {
    frac <- pick(c(0.3, 0.4, 0.5, 0.6, 0.7, 0.8, 0.9))
    code_one_water(
      random_water(difficulty),
      prompt = sprintf("An aerator strips %d%% of the CO2. Use tidywater to find the pH.", round(100 * frac)),
      starter = "out <- decarbonate_ph(water, )\nout@ph",
      solution = sprintf("out <- decarbonate_ph(water, co2_removed = %s)\nout@ph", frac), unit = "",
      tol = tolerance(FALSE, 0.005, 0.05),
      explanation = "decarbonate_ph() takes the fraction of CO2 removed, from 0 to 1, as `co2_removed`.", fn = "decarbonate_ph"
    )
  },
  lsi = function(difficulty) {
    code_one_water(
      random_water(difficulty),
      prompt = "Use tidywater to find the Langelier Saturation Index of this water.",
      starter = "out <- calculate_corrosion(water, )\nout$langelier",
      solution = 'out <- calculate_corrosion(water, index = "langelier")\nout$langelier', unit = "",
      tol = tolerance(FALSE, 0.005, 0.05),
      explanation = "calculate_corrosion() returns a data frame with one column per index, so use $ instead of @.", fn = "calculate_corrosion"
    )
  },

  # Level 2
  dose_alk = function(difficulty) {
    params <- random_water(difficulty)
    chem <- pick(c("naoh", "caoh2", "na2co3", "nahco3"))
    target <- round(params$alk + stats::runif(1, 15, 60))
    code_one_water(
      params,
      prompt = sprintf("Use tidywater to find the dose of %s (mg/L) that brings alkalinity to %s mg/L as CaCO3.", chem_label(chem), target),
      solution = sprintf('solvedose_alk(water, target_alk = %s, chemical = "%s")', target, chem), unit = "mg/L",
      explanation = "solvedose_alk() works like solvedose_ph(), with `target_alk` as the goal. It returns the dose as a number.", fn = "solvedose_alk"
    )
  },
  dbp = function(difficulty) {
    params <- random_water(difficulty)
    params$br <- round(stats::runif(1, 20, 150))
    what <- pick(c("tthm", "haa5"))
    dose <- pick(c(2, 3, 4, 5))
    time <- pick(c(4, 24, 48, 72))
    code_one_water(
      params,
      prompt = sprintf("Use tidywater to find %s (ug/L) %s hours after adding %s mg/L of chlorine to this raw water.", toupper(what), time, dose),
      solution = sprintf("out <- chemdose_dbp(water, cl2 = %s, time = %s)\nout@%s", dose, time, what), unit = "ug/L",
      explanation = sprintf("chemdose_dbp() takes the chlorine dose as `cl2` and time in hours. The result is a water: read it with @%s.", what),
      fn = "chemdose_dbp"
    )
  },
  ct = function(difficulty) {
    time <- pick(c(15, 30, 45, 60))
    resid <- pick(c(0.5, 1, 1.5, 2))
    baffle <- pick(c(0.3, 0.5, 0.7))
    code_one_water(
      random_water(difficulty),
      prompt = sprintf(
        "Chlorine contact basin: %s minutes, %s mg/L residual, baffle factor %s. Use tidywater to find the Giardia log removal.", time, resid, baffle
      ),
      solution = sprintf("out <- solvect_chlorine(water, time = %s, residual = %s, baffle = %s)\nout$glog_removal", time, resid, baffle),
      unit = "log",
      explanation = "solvect_chlorine() returns a data frame: ct_required, ct_actual, glog_removal and vlog_removal. Use $ to pull a column.",
      fn = "solvect_chlorine"
    )
  },
  pac = function(difficulty) {
    dose <- pick(c(10, 15, 20, 25, 30))
    time <- pick(c(15, 30, 45, 60)) # the bituminous model stops at 60 min
    code_one_water(
      random_water(difficulty),
      prompt = sprintf("Use tidywater to find DOC (mg/L) after %s mg/L of powdered activated carbon and %s minutes of contact.", dose, time),
      solution = sprintf("out <- pac_toc(water, dose = %s, time = %s)\nout@doc", dose, time), unit = "mg/L",
      explanation = "pac_toc() takes `dose` in mg/L and `time` in minutes, and returns a water.", fn = "pac_toc"
    )
  },

  # Level 3
  residual = function(difficulty) {
    params <- random_water(difficulty)
    dose <- pick(c(3, 4, 5, 6))
    time <- pick(c(1, 2, 4, 8))
    task <- code_one_water(
      params,
      prompt = sprintf(
        "Dose %s mg/L of chlorine into this raw water and let it decay for %s hour%s. How much free chlorine is left, in mg/L? (tidywater stores it in mol/L.)",
        dose, time, if (time == 1) "" else "s"
      ),
      solution = sprintf(
        'out <- chemdose_chlordecay(water, cl2_dose = %s, time = %s)\nconvert_units(out@free_chlorine, "cl2", "M", "mg/L")', dose, time
      ),
      unit = "mg/L",
      explanation = "The free_chlorine slot is in mol/L, so convert_units() turns it back into mg/L as Cl2.", fn = "chemdose_chlordecay"
    )
    if (task$value < 0.1) stop("no residual left")
    task
  },
  coag_dbp = function(difficulty) {
    params <- random_water(difficulty)
    params$br <- round(stats::runif(1, 20, 150))
    alum <- random_dose("alum")
    cl2 <- pick(c(2, 3, 4))
    time <- pick(c(24, 48, 72))
    code_one_water(
      params,
      prompt = sprintf(
        'Coagulate with %s mg/L of alum, then add %s mg/L of chlorine for %s hours. What is TTHM (ug/L)? Only model TOC removal for the alum, and use the "coag" treatment option for DBPs.',
        alum, cl2, time
      ),
      solution = sprintf(
        'coag <- chemdose_toc(water, alum = %s)\nout <- chemdose_dbp(coag, cl2 = %s, time = %s, treatment = "coag")\nout@tthm', alum, cl2, time
      ),
      unit = "ug/L",
      explanation = 'Remove the precursors first, then chlorinate. treatment = "coag" picks the DBP equations fitted to coagulated water.',
      fn = "chemdose_dbp"
    )
  },
  restore = function(difficulty) {
    params <- random_water(difficulty)
    dose <- random_dose("ferricchloride")
    code_one_water(
      params,
      prompt = sprintf(
        "Add %s mg/L of ferric chloride, then find the caustic soda dose (mg/L) that brings the pH back to %s.", dose, params$ph
      ),
      solution = sprintf(
        'out <- chemdose_ph(water, ferricchloride = %s)\nsolvedose_ph(out, target_ph = %s, chemical = "naoh")', dose, params$ph
      ),
      unit = "mg/L",
      explanation = "Dose the coagulant first, then solve for caustic using the coagulated water, not the original one.", fn = "solvedose_ph"
    )
  },
  comply = function(difficulty) {
    params <- random_water(difficulty)
    dose <- random_dose("alum")
    code_one_water(
      params,
      prompt = sprintf(
        "Coagulate with %s mg/L of alum, then use the Stage 1 DBP Rule function to report the percent TOC removal.", dose
      ),
      solution = sprintf(
        "out <- chemdose_toc(water, alum = %s)\nreg <- regulate_toc(raw_water = water, treated_water = out)\nreg$toc_removal_percent", dose
      ),
      unit = "%", tol = tolerance(FALSE, 0.2, 2),
      explanation = "regulate_toc() accepts whole waters as `raw_water` and `treated_water`, and also reports the removal the rule requires.",
      fn = "regulate_toc"
    )
  },
  chem_cost = function(difficulty) {
    for (i in 1:20) {
      params <- random_water(difficulty)
      if (params$ph < 8.3) break
    }
    target <- round(min(params$ph + stats::runif(1, 0.4, 1.2), 9.5), 1)
    flow <- pick(c(2, 5, 10, 20))
    cost <- pick(c(0.2, 0.3, 0.4))
    code_one_water(
      params,
      prompt = sprintf(
        "Find the caustic soda dose that raises pH to %s, then its cost per year for a %s MGD plant paying $%.2f per pound (100%% strength).",
        target, flow, cost
      ),
      solution = sprintf(
        'dose <- solvedose_ph(water, target_ph = %s, chemical = "naoh")\nsolvecost_chem(dose = dose, flow = %s, cost = %s, time = "year")',
        target, flow, cost
      ),
      unit = "$/year",
      explanation = 'solvedose_ph() gives mg/L, and solvecost_chem() turns that into dollars. It reports per day unless you set time = "year".',
      fn = "solvecost_chem"
    )
  },
  aerate_dose = function(difficulty) {
    for (i in 1:20) {
      params <- random_water(difficulty)
      if (params$ph < 7.6) break
    }
    frac <- pick(c(0.3, 0.5, 0.7))
    solution <- sprintf(
      'out <- decarbonate_ph(water, co2_removed = %s)\nsolvedose_ph(out, target_ph = 9, chemical = "naoh")', frac
    )
    code_one_water(
      params,
      prompt = sprintf("Strip %d%% of the CO2, then find the caustic soda dose (mg/L) still needed to reach pH 9.", round(100 * frac)),
      solution = solution, unit = "mg/L",
      explanation = "Aeration raises pH for free, so the caustic dose is smaller than it would be for the raw water.", fn = "decarbonate_ph"
    )
  },
  blend_lsi = function(difficulty) {
    p1 <- random_water(difficulty)
    p2 <- random_water(difficulty)
    r <- pick(c(0.3, 0.4, 0.6, 0.7))
    setup <- paste(water_code(p1, "w1"), water_code(p2, "w2"), sep = "\n")
    solution <- sprintf(
      'blend <- blend_waters(list(w1, w2), c(%s, %s))\nout <- calculate_corrosion(blend, index = "langelier")\nout$langelier', r, 1 - r
    )
    list(
      prompt = sprintf("Blend %d%% of w1 with %d%% of w2. What is the Langelier Saturation Index of the blend?", round(100 * r), round(100 * (1 - r))),
      water = NULL, setup = setup, objects = "w1`, `w2",
      solution = solution, value = eval_code(setup, solution), unit = "",
      tol = tolerance(FALSE, 0.005, 0.05),
      explanation = "Blend first, then index the blended water. LSI can't be averaged because pH can't.",
      fn = "calculate_corrosion"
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
