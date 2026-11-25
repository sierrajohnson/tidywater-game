# Round generation. Every round is a plain list (JSON-safe) with:
#   id, mode, topic, difficulty, seed, prompt, water, input, answer,
#   explanation, code, reference
# The app scores answers in TypeScript using answer$value + answer$tolerance
# (or answer$value as the correct choice), so bank rounds play without webR.

round_modes <- list(
  which_function = c("general", "ph", "toc", "disinfection", "corrosion"),
  call_it = c("ph", "alk", "toc"),
  hit_target = c("ph", "alk")
)

#' Generate one round
new_round <- function(mode = "call_it", topic = NULL, difficulty = 1L, seed = NULL) {
  mode <- match.arg(mode, names(round_modes))
  difficulty <- as.integer(difficulty)
  stopifnot(difficulty %in% 1:3)
  if (is.null(seed)) seed <- sample.int(.Machine$integer.max, 1L)
  seed <- as.integer(seed)
  set.seed(seed)

  topics <- round_modes[[mode]]
  if (is.null(topic)) topic <- sample(topics, 1L)
  if (!topic %in% topics) stop(sprintf("Topic '%s' is not available for mode '%s'.", topic, mode))

  body <- switch(mode,
    which_function = round_which_function(topic, difficulty),
    call_it = round_call_it(topic, difficulty),
    hit_target = round_hit_target(topic, difficulty)
  )
  c(
    list(
      id = sprintf("%s-%s-%d-%d", mode, topic, difficulty, seed),
      mode = mode, topic = topic, difficulty = difficulty, seed = seed
    ),
    body
  )
}

tolerance <- function(relative, full, zero) list(relative = relative, full = full, zero = zero)

# ---- Which function? ---------------------------------------------------------

round_which_function <- function(topic, difficulty) {
  pool <- scenarios[scenarios$topic == topic, ]
  s <- pool[sample.int(nrow(pool), 1L), ]
  others <- setdiff(unique(scenarios$answer), s$answer)
  # Easy: distractors from other topics. Harder: same topic where possible.
  same <- setdiff(pool$answer, s$answer)
  candidates <- if (difficulty == 1L) setdiff(others, same) else c(same, setdiff(others, same))
  n_choices <- c(3L, 3L, 4L)[difficulty]
  distractors <- if (difficulty == 1L) {
    sample(candidates, n_choices - 1L)
  } else {
    head(c(sample(same), sample(setdiff(others, same))), n_choices - 1L)
  }
  list(
    prompt = s$prompt,
    water = NULL,
    input = list(type = "choice", choices = sample(c(s$answer, distractors))),
    answer = list(value = s$answer),
    explanation = sprintf("%s(): %s.", s$answer, s$title),
    code = sprintf("?%s", s$answer),
    reference = list(fn = s$answer, url = help_url(s$answer))
  )
}

# ---- Call it: estimate the result of a dose ----------------------------------

round_call_it <- function(topic, difficulty) {
  for (attempt in 1:20) {
    params <- random_water(difficulty)
    w <- make_water(params)

    if (topic == "toc") {
      chem <- sample(c("alum", "ferricchloride"), 1L)
      dose <- random_dose(chem)
      out <- quiet(do.call(tidywater::chemdose_toc, c(list(w), stats::setNames(list(dose), chem))))
      fn <- "chemdose_toc"
      value <- out@toc
      before <- w@toc
      what <- "TOC (mg/L)"
      input <- list(type = "number", unit = "mg/L", min = 0, max = 20, step = 0.1)
      tol <- tolerance(TRUE, 0.1, 0.35)
      why <- "Coagulation removes part of the organic carbon, mostly the larger, UV-absorbing fraction."
    } else {
      chem <- sample(names(chem_info), 1L)
      dose <- random_dose(chem)
      out <- quiet(do.call(tidywater::chemdose_ph, c(list(w), stats::setNames(list(dose), chem))))
      fn <- "chemdose_ph"
      why <- chem_info[[chem]]$why
      if (topic == "ph") {
        value <- out@ph
        before <- w@ph
        what <- "pH"
        input <- list(type = "number", unit = "", min = 2, max = 12, step = 0.1)
        tol <- tolerance(FALSE, 0.2, 0.8)
      } else {
        value <- out@alk
        before <- w@alk
        what <- "alkalinity (mg/L as CaCO3)"
        input <- list(type = "number", unit = "mg/L as CaCO3", min = 0, max = 500, step = 1)
        tol <- tolerance(TRUE, 0.1, 0.4)
      }
    }
    if (is.finite(value) && (topic == "ph" || value > 0)) break
  }
  if (!is.finite(value)) stop("Could not generate a valid call_it round.")

  list(
    prompt = sprintf(
      "You add %s mg/L of %s to this water. What is the %s afterward?",
      dose, chem_label(chem), what
    ),
    water = water_summary(w),
    input = input,
    answer = list(value = signif(value, 3), unit = input$unit, tolerance = tol),
    explanation = sprintf("%s Here %s went from %s to %s.", why, what, fmt_num(before), fmt_num(value)),
    code = paste(water_code(params), sprintf("%s(water, %s = %s)", fn, chem, dose), sep = "\n"),
    reference = list(fn = fn, url = help_url(fn))
  )
}

# ---- Hit the target: find the dose -------------------------------------------

round_hit_target <- function(topic, difficulty) {
  for (attempt in 1:20) {
    params <- random_water(difficulty)
    w <- make_water(params)

    if (topic == "ph") {
      fn <- "solvedose_ph"
      up <- w@ph < 8.5 && stats::runif(1) < 0.6
      if (up) {
        chem <- sample(c("naoh", "caoh2", "na2co3"), 1L)
        target <- round(min(w@ph + stats::runif(1, 0.5, 1.5), 10.5), 1)
      } else {
        chem <- sample(c("h2so4", "co2"), 1L)
        target <- round(max(w@ph - stats::runif(1, 0.5, 1.5), 6.0), 1)
      }
      dose <- quiet(tidywater::solvedose_ph(w, target_ph = target, chemical = chem))
      goal <- sprintf("pH %s", target)
      call <- sprintf('solvedose_ph(water, target_ph = %s, chemical = "%s")', target, chem)
    } else {
      fn <- "solvedose_alk"
      chem <- sample(c("na2co3", "nahco3", "naoh"), 1L)
      target <- round(w@alk + stats::runif(1, 15, 60))
      dose <- quiet(tidywater::solvedose_alk(w, target_alk = target, chemical = chem))
      goal <- sprintf("alkalinity %s mg/L as CaCO3", target)
      call <- sprintf('solvedose_alk(water, target_alk = %s, chemical = "%s")', target, chem)
    }
    if (length(dose) == 1L && is.finite(dose) && dose >= 1) break
  }
  if (!is.finite(dose) || dose < 1) stop("Could not generate a valid hit_target round.")

  list(
    prompt = sprintf("What dose of %s brings this water to %s?", chem_label(chem), goal),
    water = water_summary(w),
    input = list(type = "number", unit = "mg/L", min = 0, max = 300, step = 0.5),
    answer = list(value = round(dose, 1), unit = "mg/L", tolerance = tolerance(TRUE, 0.1, 0.5)),
    explanation = sprintf("%s %s() gives %s mg/L.", chem_info[[chem]]$why, fn, round(dose, 1)),
    code = paste(water_code(params), call, sep = "\n"),
    reference = list(fn = fn, url = help_url(fn))
  )
}
