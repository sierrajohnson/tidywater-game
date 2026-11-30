# "Gut check": drop a pin on a number line. No tidywater syntax needed, just
# instinct for what treatment does. Scored by distance (GeoGuessr style).
# Line ends depend only on what the player is shown, never on the answer.
# Level 1: pH / alkalinity / TOC after a chemical dose.
# Level 2: dose to reach a pH, blended pH, chlorine residual.
# Level 3: TTHM formation, LSI, pH after aeration.

round_gut_check <- function(topic, difficulty) {
  build <- gut_builders[[topic]]
  r <- NULL
  for (attempt in 1:30) {
    r <- tryCatch(build(difficulty), error = function(e) NULL)
    if (!is.null(r) && is.finite(r$value) && r$value >= r$min && r$value <= r$max) break
    r <- NULL
  }
  if (is.null(r)) stop(sprintf("Could not generate a gut_check '%s' round.", topic))

  list(
    prompt = r$prompt,
    water = r$water,
    input = list(
      type = "line", unit = r$unit, min = r$min, max = r$max, step = r$step,
      markers = r$markers %||% list()
    ),
    answer = list(
      value = round(round(r$value / r$step) * r$step, 4),
      unit = r$unit,
      tolerance = tolerance(FALSE, r$full, r$zero, curve = "exp")
    ),
    explanation = r$explanation,
    code = r$code,
    reference = list(fn = r$fn, url = help_url(r$fn))
  )
}

`%||%` <- function(a, b) if (is.null(a)) b else a

marker <- function(value, label) list(value = value, label = label)

gut_builders <- list(
  ph = function(difficulty) {
    params <- random_water(difficulty)
    w <- make_water(params)
    chem <- pick(names(chem_info))
    dose <- random_dose(chem)
    out <- quiet(do.call(tidywater::chemdose_ph, c(list(w), stats::setNames(list(dose), chem))))
    list(
      prompt = sprintf("You add %s mg/L of %s. Where does the pH land?", dose, chem_label(chem)),
      water = water_summary(w), unit = "", min = 3, max = 12, step = 0.05,
      markers = list(marker(round(w@ph, 2), "start")),
      value = out@ph, full = 0.1, zero = 1.5,
      explanation = sprintf("%s pH went from %s to %s.", chem_info[[chem]]$why, fmt_num(w@ph), fmt_num(out@ph)),
      code = paste(water_code(params), sprintf("chemdose_ph(water, %s = %s)@ph", chem, dose), sep = "\n"),
      fn = "chemdose_ph"
    )
  },
  alk = function(difficulty) {
    params <- random_water(difficulty)
    w <- make_water(params)
    chem <- pick(names(chem_info))
    dose <- random_dose(chem)
    out <- quiet(do.call(tidywater::chemdose_ph, c(list(w), stats::setNames(list(dose), chem))))
    list(
      prompt = sprintf("You add %s mg/L of %s. Where does alkalinity land?", dose, chem_label(chem)),
      water = water_summary(w), unit = "mg/L as CaCO3", min = 0, max = ceiling_to(w@alk + 80, 50), step = 1,
      markers = list(marker(round(w@alk), "start")),
      value = out@alk, full = 3, zero = max(30, 0.4 * w@alk),
      explanation = sprintf("%s Alkalinity went from %s to %s.", chem_info[[chem]]$why, fmt_num(w@alk), fmt_num(out@alk)),
      code = paste(water_code(params), sprintf("chemdose_ph(water, %s = %s)@alk", chem, dose), sep = "\n"),
      fn = "chemdose_ph"
    )
  },
  toc = function(difficulty) {
    params <- random_water(difficulty)
    w <- make_water(params)
    chem <- pick(c("alum", "ferricchloride"))
    dose <- random_dose(chem)
    out <- quiet(do.call(tidywater::chemdose_toc, c(list(w), stats::setNames(list(dose), chem))))
    list(
      prompt = sprintf("You coagulate with %s mg/L of %s. Where does TOC land?", dose, chem_label(chem)),
      water = water_summary(w), unit = "mg/L", min = 0, max = ceiling_to(w@toc * 1.1, 0.5), step = 0.05,
      markers = list(marker(round(w@toc, 2), "start")),
      value = out@toc, full = 0.03 * w@toc, zero = 0.2 * w@toc,
      explanation = sprintf(
        "Coagulation removed %s%% of the TOC (%s to %s mg/L). It mostly takes the larger, UV-absorbing organics; SUVA (UV254/DOC) is a hint.",
        round(100 * (1 - out@toc / w@toc)), fmt_num(w@toc), fmt_num(out@toc)
      ),
      code = paste(water_code(params), sprintf("chemdose_toc(water, %s = %s)@toc", chem, dose), sep = "\n"),
      fn = "chemdose_toc"
    )
  },
  dose = function(difficulty) {
    params <- random_water(difficulty)
    w <- make_water(params)
    up <- w@ph < 8.5 && stats::runif(1) < 0.6
    bounds <- c(naoh = 80, caoh2 = 80, na2co3 = 200, h2so4 = 100, co2 = 100)
    if (up) {
      chem <- pick(c("naoh", "caoh2", "na2co3"))
      target <- round(min(w@ph + stats::runif(1, 0.4, 1.5), 10.5), 1)
    } else {
      chem <- pick(c("h2so4", "co2"))
      target <- round(max(w@ph - stats::runif(1, 0.4, 1.5), 6.0), 1)
    }
    dose <- quiet(tidywater::solvedose_ph(w, target_ph = target, chemical = chem))
    if (!(length(dose) == 1L && is.finite(dose) && dose >= 1)) stop("bad dose")
    bound <- unname(bounds[chem])
    list(
      prompt = sprintf("How much %s takes this water from pH %s to pH %s?", chem_label(chem), fmt_num(w@ph), target),
      water = water_summary(w), unit = "mg/L", min = 0, max = bound, step = 0.5,
      value = dose, full = 0.03 * bound, zero = 0.35 * bound,
      explanation = sprintf(
        "%s It takes %s mg/L here. More alkalinity means more buffering, so bigger doses for the same pH change.",
        chem_info[[chem]]$why, fmt_num(dose)
      ),
      code = paste(water_code(params), sprintf('solvedose_ph(water, target_ph = %s, chemical = "%s")', target, chem), sep = "\n"),
      fn = "solvedose_ph"
    )
  },
  blend = function(difficulty) {
    for (i in 1:20) {
      p1 <- random_water(3)
      p2 <- random_water(3)
      if (abs(p1$ph - p2$ph) >= 0.6) break
    }
    w1 <- make_water(p1)
    w2 <- make_water(p2)
    r <- pick(c(0.2, 0.3, 0.4, 0.6, 0.7, 0.8))
    b <- quiet(tidywater::blend_waters(list(w1, w2), c(r, 1 - r)))
    naive <- r * w1@ph + (1 - r) * w2@ph
    list(
      prompt = sprintf(
        "Blend %d%% of water A (pH %s, alkalinity %s) with %d%% of water B (pH %s, alkalinity %s). Where does the blend pH land?",
        round(100 * r), fmt_num(w1@ph), fmt_num(w1@alk), round(100 * (1 - r)), fmt_num(w2@ph), fmt_num(w2@alk)
      ),
      water = NULL, unit = "", min = 5, max = 10, step = 0.05,
      markers = list(marker(round(w1@ph, 2), "A"), marker(round(w2@ph, 2), "B")),
      value = b@ph, full = 0.05, zero = 0.8,
      explanation = sprintf(
        "pH is a log scale, so blends don't average it. The flow-weighted average would be %s; the model says %s. Carbonate chemistry and alkalinity set where it lands.",
        fmt_num(naive), fmt_num(b@ph)
      ),
      code = paste(water_code(p1, "w1"), water_code(p2, "w2"), sprintf("blend_waters(list(w1, w2), c(%s, %s))@ph", r, 1 - r), sep = "\n"),
      fn = "blend_waters"
    )
  },
  chlorine = function(difficulty) {
    params <- random_water(difficulty)
    w <- make_water(params)
    dose <- pick(c(2, 2.5, 3, 4, 5))
    time <- pick(c(1, 4, 8, 12, 24, 48))
    trt <- pick(c("raw", "coag"))
    out <- quiet(tidywater::chemdose_chlordecay(w, cl2_dose = dose, time = time, treatment = trt))
    resid <- tidywater::convert_units(out@free_chlorine, "cl2", "M", "mg/L")
    list(
      prompt = sprintf(
        "You dose %s mg/L of chlorine into %s water. How much free chlorine is left after %s hour%s?",
        dose, if (trt == "raw") "raw" else "coagulated", time, if (time == 1) "" else "s"
      ),
      water = water_summary(w), unit = "mg/L", min = 0, max = dose, step = 0.05,
      markers = list(marker(dose, "dose")),
      value = resid, full = 0.1, zero = 1.2,
      explanation = sprintf(
        "%s mg/L remains. Chlorine decays fastest at first, and faster with more TOC; coagulated water holds a residual longer.",
        fmt_num(resid)
      ),
      code = paste(
        water_code(params),
        sprintf('out <- chemdose_chlordecay(water, cl2_dose = %s, time = %s, treatment = "%s")', dose, time, trt),
        'convert_units(out@free_chlorine, "cl2", "M", "mg/L")', sep = "\n"
      ),
      fn = "chemdose_chlordecay"
    )
  },
  dbp = function(difficulty) {
    params <- random_water(difficulty)
    params$br <- round(stats::runif(1, 20, 150))
    w <- make_water(params)
    dose <- pick(c(2, 3, 4, 5))
    time <- pick(c(4, 24, 72, 168))
    out <- quiet(tidywater::chemdose_dbp(w, cl2 = dose, time = time))
    list(
      prompt = sprintf(
        "Raw water with %s ug/L bromide gets %s mg/L of chlorine for %s hours. How much TTHM forms?",
        params$br, dose, time
      ),
      water = water_summary(w), unit = "ug/L", min = 0, max = 250, step = 1,
      markers = list(marker(80, "MCL")),
      value = out@tthm, full = 4, zero = 60,
      explanation = sprintf(
        "The model predicts %s ug/L TTHM (MCL 80). More TOC, chlorine, time, temperature and bromide all push it up.",
        fmt_num(out@tthm)
      ),
      code = paste(water_code(params), sprintf("chemdose_dbp(water, cl2 = %s, time = %s)@tthm", dose, time), sep = "\n"),
      fn = "chemdose_dbp"
    )
  },
  lsi = function(difficulty) {
    params <- random_water(difficulty)
    w <- make_water(params)
    lsi <- quiet(tidywater::calculate_corrosion(w, index = "langelier"))$langelier
    list(
      prompt = "What is the Langelier Saturation Index (LSI) of this water?",
      water = c(water_summary(w), list(ca = round(params$ca, 1))), unit = "", min = -3, max = 3, step = 0.05,
      markers = list(marker(0, "saturated")),
      value = lsi, full = 0.1, zero = 1.2,
      explanation = sprintf(
        "LSI = %s. Positive tends to deposit calcium carbonate, negative tends to dissolve it. Higher pH, calcium, alkalinity and temperature all raise it.",
        fmt_num(lsi, 2)
      ),
      code = paste(water_code(params), 'calculate_corrosion(water, index = "langelier")', sep = "\n"),
      fn = "calculate_corrosion"
    )
  },
  decarb = function(difficulty) {
    params <- random_water(difficulty)
    w <- make_water(params)
    frac <- pick(c(0.3, 0.5, 0.7, 0.9))
    out <- quiet(tidywater::decarbonate_ph(w, co2_removed = frac))
    list(
      prompt = sprintf("An aerator strips %d%% of the dissolved CO2. Where does the pH land?", round(100 * frac)),
      water = water_summary(w), unit = "", min = 5, max = 10, step = 0.05,
      markers = list(marker(round(w@ph, 2), "start")),
      value = out@ph, full = 0.05, zero = 0.7,
      explanation = sprintf(
        "Removing CO2 removes acid without touching alkalinity, so pH rises: %s to %s. Low-pH water has more CO2 to lose, so it rises more.",
        fmt_num(w@ph), fmt_num(out@ph)
      ),
      code = paste(water_code(params), sprintf("decarbonate_ph(water, co2_removed = %s)@ph", frac), sep = "\n"),
      fn = "decarbonate_ph"
    )
  }
)
