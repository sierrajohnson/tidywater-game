# Round generation. Every round is a plain list (JSON-safe) with:
#   id, mode, topic, difficulty, seed, prompt, water, input, answer,
#   explanation, code, reference, hint
# The app scores answers in TypeScript using answer$value + answer$tolerance
# (or answer$value as the correct choice/text/function), so bank rounds play without webR.
# Keep in sync with app/src/types.ts.

round_mode_names <- c("which_function", "fill_blank", "gut_check", "code_it", "mystery")

# Topics a mode offers at a difficulty. Levels use different topics on purpose,
# so level 2 and 3 are new material, not the same question with a wider spread.
mode_topics <- function(mode, difficulty) {
  switch(mode,
    which_function = unique(scenarios$topic[scenarios$level == difficulty]),
    fill_blank = unique(vapply(Filter(function(t) t$level == difficulty, blank_templates), `[[`, "", "topic")),
    gut_check = list(
      c("ph", "alk", "toc", "hard", "uv", "blend_alk"),
      c("dose", "blend", "chlorine", "dose_alk", "two_chem", "pac", "biofilter"),
      c("dbp", "lsi", "decarb", "haa", "bromate", "ct", "open_air", "gac", "copper", "ccpp")
    )[[difficulty]],
    code_it = list(
      c("ph", "alk", "toc", "hard", "uv", "aerate", "lsi"),
      c("ph", "alk", "toc", "dose", "blend", "dose_alk", "aerate", "lsi", "dbp", "ct", "pac"),
      c("adjust", "coag", "blend_dose", "residual", "coag_dbp", "restore", "comply", "chem_cost", "aerate_dose", "blend_lsi")
    )[[difficulty]],
    mystery = "function"
  )
}

#' Generate one round
new_round <- function(mode = "gut_check", topic = NULL, difficulty = 1L, seed = NULL) {
  mode <- match.arg(mode, round_mode_names)
  difficulty <- as.integer(difficulty)
  stopifnot(difficulty %in% 1:3)
  if (is.null(seed)) seed <- sample.int(.Machine$integer.max, 1L)
  seed <- as.integer(seed)
  set.seed(seed)

  topics <- mode_topics(mode, difficulty)
  if (is.null(topic)) topic <- pick(topics)
  if (!topic %in% topics) {
    stop(sprintf("Topic '%s' is not available for mode '%s' at level %d.", topic, mode, difficulty))
  }

  body <- switch(mode,
    which_function = round_which_function(topic, difficulty),
    fill_blank = round_fill_blank(topic, difficulty),
    gut_check = round_gut_check(topic, difficulty),
    code_it = round_code_it(topic, difficulty),
    mystery = round_mystery(difficulty)
  )
  # hint: {text, choices} from the docs, for a second try in learning games; NULL when none.
  if (is.null(body$hint)) body["hint"] <- list(NULL)
  c(
    list(
      id = sprintf("%s-%s-%d-%d", mode, topic, difficulty, seed),
      mode = mode, topic = topic, difficulty = difficulty, seed = seed
    ),
    body
  )
}

# ---- Which function? ---------------------------------------------------------
# Level 1: everyday tasks; decoys are obviously unrelated functions (3 choices).
# Level 2: decoys are look-alikes: same verb (chemdose_*) or same target (*_ph) (4 choices).
# Level 3: obscure functions, plus made-up names that look real (4 choices).

round_which_function <- function(topic, difficulty) {
  pool <- scenarios[scenarios$topic == topic & scenarios$level == difficulty, ]
  s <- pool[sample.int(nrow(pool), 1L), ]
  ans <- fn_catalog[fn_catalog$fn == s$answer, ]
  real <- fn_catalog[fn_catalog$fn != s$answer, ]
  sibling <- real$family == ans$family | real$target == ans$target |
    (real$process == ans$process & real$process != "utility")

  fakes <- character()
  if (difficulty == 1L) {
    unrelated <- real$fn[!sibling & real$level <= 2 & real$process != ans$process]
    distractors <- pick(unrelated, 2L)
  } else if (difficulty == 2L) {
    sibs <- real$fn[sibling]
    distractors <- head(c(pick(sibs, min(3L, length(sibs))), pick(real$fn[!sibling], 3L)), 3L)
  } else {
    fake_sib <- fake_fns$fn[fake_fns$family == ans$family | fake_fns$target == ans$target]
    fake_pool <- if (length(fake_sib)) fake_sib else fake_fns$fn
    n_fake <- pick(1:2)
    fakes <- pick(fake_pool, min(n_fake, length(fake_pool)))
    sibs <- real$fn[sibling]
    distractors <- head(c(fakes, pick(sibs, min(3L, length(sibs))), pick(real$fn[!sibling], 3L)), 3L)
  }

  explain <- sprintf("%s(): %s.", s$answer, ans$title)
  if (length(fakes)) {
    explain <- paste(explain, sprintf(
      "Watch out: %s %s not real tidywater function%s.",
      paste0(fakes, "()", collapse = " and "), if (length(fakes) > 1) "are" else "is",
      if (length(fakes) > 1) "s" else ""
    ))
  }
  choices <- sample(c(s$answer, distractors))
  list(
    prompt = s$prompt,
    water = NULL,
    input = list(type = "choice", choices = choices),
    answer = list(value = s$answer),
    explanation = explain,
    code = sprintf("?%s", s$answer),
    reference = list(fn = s$answer, url = help_url(s$answer)),
    hint = list(text = NULL, choices = fn_choice_hints(choices, s$answer))
  )
}

# ---- Mystery function (Wordle style) -----------------------------------------
# Guess the hidden function in 6 tries. Each guess shows how its attributes
# compare (verb, what it works on, returns, number of arguments).
# No clue at any level (a clue made it too easy).
# Level 1: a common function hidden among common + regular functions.
# Level 2: a regular function among common + regular functions.
# Level 3: an obscure function among every function.
# The app's Easy tier plays levels 1-2, Hard plays level 3.

mystery_max_guesses <- 6L

mystery_catalog <- function(max_level) {
  cat_ <- fn_catalog[fn_catalog$level <= max_level, ]
  n_args <- vapply(cat_$fn, function(f) length(formals(getExportedValue("tidywater", f))), integer(1))
  lapply(seq_len(nrow(cat_)), function(i) {
    list(
      fn = cat_$fn[i], family = cat_$family[i], target = cat_$target[i],
      returns = cat_$returns[i], n_args = unname(n_args[i])
    )
  })
}

round_mystery <- function(difficulty) {
  pool <- fn_catalog$fn[fn_catalog$level == difficulty]
  answer <- pick(pool)
  list(
    prompt = "Find the mystery tidywater function in 6 guesses.",
    water = NULL,
    input = list(
      type = "mystery",
      max_guesses = mystery_max_guesses,
      catalog = mystery_catalog(max(2L, difficulty))
    ),
    answer = list(value = answer),
    explanation = sprintf("%s(): %s.", answer, fn_title(answer)),
    code = sprintf("?%s", answer),
    reference = list(fn = answer, url = help_url(answer))
  )
}
