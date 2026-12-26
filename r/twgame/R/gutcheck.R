# "Gut check": drop a pin on a number line. No tidywater syntax needed, just
# instinct for what treatment does. Scored by distance (GeoGuessr style).
# Line ends depend only on what the player is shown, never on the answer.
# Level 1: pH / alkalinity / hardness / TOC / UV254 after a chemical dose, blended alkalinity.
# Level 2: dose to reach a pH or alkalinity, blended pH, two chemicals, chlorine residual, PAC, biofilter.
# Level 3: TTHM, HAA5, bromate, CT, LSI, CCPP, copper, GAC, pH after aeration or in open air.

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
  },

  # ---- More rounds, same levels (keep the builders above unchanged: old challenge links rebuild them) ----

  # Level 1
  hard = function(difficulty) {
    params <- random_water(difficulty)
    w <- make_water(params)
    chems <- list(
      caoh2 = list(label = chem_label("caoh2"), range = c(5, 60), why = "Lime adds calcium, and calcium is hardness."),
      cacl2 = list(label = "Calcium chloride (CaCl2)", range = c(5, 60), why = "Calcium chloride adds calcium, and calcium is hardness."),
      mgoh2 = list(label = "Magnesium hydroxide (Mg(OH)2)", range = c(5, 40), why = "Magnesium counts toward hardness just like calcium."),
      na2co3 = list(label = chem_label("na2co3"), range = c(10, 60), why = "Soda ash adds sodium and carbonate, no calcium or magnesium, so hardness stays put.")
    )
    chem <- pick(names(chems))
    dose <- round(stats::runif(1, chems[[chem]]$range[1], chems[[chem]]$range[2]))
    out <- quiet(do.call(tidywater::chemdose_ph, c(list(w), stats::setNames(list(dose), chem))))
    list(
      prompt = sprintf("You add %s mg/L of %s. Assume nothing settles out. Where does total hardness land?", dose, chems[[chem]]$label),
      water = water_summary(w), unit = "mg/L as CaCO3", min = 0, max = ceiling_to(w@tot_hard + 120, 50), step = 1,
      markers = list(marker(round(w@tot_hard), "start")),
      value = out@tot_hard, full = 3, zero = 50,
      explanation = sprintf("%s Hardness went from %s to %s.", chems[[chem]]$why, fmt_num(w@tot_hard), fmt_num(out@tot_hard)),
      code = paste(water_code(params), sprintf("chemdose_ph(water, %s = %s)@tot_hard", chem, dose), sep = "\n"),
      fn = "chemdose_ph"
    )
  },
  uv = function(difficulty) {
    params <- random_water(difficulty)
    w <- make_water(params)
    chem <- pick(c("alum", "ferricchloride"))
    dose <- random_dose(chem)
    out <- quiet(do.call(tidywater::chemdose_toc, c(list(w), stats::setNames(list(dose), chem))))
    list(
      prompt = sprintf("You coagulate with %s mg/L of %s. Where does UV254 land?", dose, chem_label(chem)),
      water = water_summary(w), unit = "1/cm", min = 0, max = ceiling_to(w@uv254 * 1.1, 0.01), step = 0.001,
      markers = list(marker(round(w@uv254, 3), "start")),
      value = out@uv254, full = 0.03 * w@uv254, zero = 0.3 * w@uv254,
      explanation = sprintf(
        "UV254 dropped %s%% while TOC dropped %s%%. Coagulation targets the aromatic organics that absorb UV, so the two fall together.",
        round(100 * (1 - out@uv254 / w@uv254)), round(100 * (1 - out@toc / w@toc))
      ),
      code = paste(water_code(params), sprintf("chemdose_toc(water, %s = %s)@uv254", chem, dose), sep = "\n"),
      fn = "chemdose_toc"
    )
  },
  blend_alk = function(difficulty) {
    for (i in 1:20) {
      p1 <- random_water(3)
      p2 <- random_water(3)
      if (abs(p1$alk - p2$alk) >= 40) break
    }
    w1 <- make_water(p1)
    w2 <- make_water(p2)
    r <- pick(c(0.1, 0.2, 0.3, 0.4, 0.6, 0.7, 0.8, 0.9))
    b <- quiet(tidywater::blend_waters(list(w1, w2), c(r, 1 - r)))
    list(
      prompt = sprintf(
        "Blend %d%% of water A (alkalinity %s) with %d%% of water B (alkalinity %s). Where does the blend's alkalinity land?",
        round(100 * r), fmt_num(w1@alk), round(100 * (1 - r)), fmt_num(w2@alk)
      ),
      water = NULL, unit = "mg/L as CaCO3", min = 0, max = ceiling_to(max(w1@alk, w2@alk) * 1.1, 50), step = 1,
      markers = list(marker(round(w1@alk), "A"), marker(round(w2@alk), "B")),
      value = b@alk, full = 2, zero = 0.5 * abs(w1@alk - w2@alk),
      explanation = sprintf(
        "Alkalinity blends by mass balance, so the flow-weighted average works: %s x %s + %s x %s = %s. pH doesn't blend this way.",
        r, fmt_num(w1@alk), 1 - r, fmt_num(w2@alk), fmt_num(b@alk)
      ),
      code = paste(water_code(p1, "w1"), water_code(p2, "w2"), sprintf("blend_waters(list(w1, w2), c(%s, %s))@alk", r, 1 - r), sep = "\n"),
      fn = "blend_waters"
    )
  },

  # Level 2
  dose_alk = function(difficulty) {
    params <- random_water(difficulty)
    w <- make_water(params)
    chem <- pick(c("naoh", "caoh2", "na2co3", "nahco3"))
    target <- round(w@alk + stats::runif(1, 15, 70))
    dose <- quiet(tidywater::solvedose_alk(w, target_alk = target, chemical = chem))
    if (!(length(dose) == 1L && is.finite(dose) && dose >= 1)) stop("bad dose")
    list(
      prompt = sprintf(
        "How much %s takes alkalinity from %s to %s mg/L as CaCO3?", chem_label(chem), fmt_num(w@alk), target
      ),
      water = water_summary(w), unit = "mg/L", min = 0, max = 150, step = 0.5,
      value = dose, full = 3, zero = 40,
      explanation = sprintf(
        "It takes %s mg/L. Each mg/L of this chemical adds about %s mg/L as CaCO3 of alkalinity, whatever the starting water.",
        fmt_num(dose), fmt_num((target - w@alk) / dose, 2)
      ),
      code = paste(water_code(params), sprintf('solvedose_alk(water, target_alk = %s, chemical = "%s")', target, chem), sep = "\n"),
      fn = "solvedose_alk"
    )
  },
  two_chem = function(difficulty) {
    params <- random_water(difficulty)
    w <- make_water(params)
    coag <- pick(c("alum", "ferricchloride"))
    base <- pick(c("naoh", "caoh2"))
    d1 <- random_dose(coag)
    d2 <- random_dose(base)
    out <- quiet(do.call(tidywater::chemdose_ph, c(list(w), stats::setNames(list(d1, d2), c(coag, base)))))
    only <- quiet(do.call(tidywater::chemdose_ph, c(list(w), stats::setNames(list(d1), coag))))
    list(
      prompt = sprintf("You add %s mg/L of %s and %s mg/L of %s. Where does the pH land?", d1, chem_label(coag), d2, chem_label(base)),
      water = water_summary(w), unit = "", min = 3, max = 12, step = 0.05,
      markers = list(marker(round(w@ph, 2), "start")),
      value = out@ph, full = 0.1, zero = 1.5,
      explanation = sprintf(
        "The coagulant alone would take pH from %s to %s. The base pushes back, and the two together land at %s.",
        fmt_num(w@ph), fmt_num(only@ph), fmt_num(out@ph)
      ),
      code = paste(water_code(params), sprintf("chemdose_ph(water, %s = %s, %s = %s)@ph", coag, d1, base, d2), sep = "\n"),
      fn = "chemdose_ph"
    )
  },
  pac = function(difficulty) {
    params <- random_water(difficulty)
    w <- make_water(params)
    dose <- pick(c(5, 10, 15, 20, 25, 30))
    time <- pick(c(15, 30, 45, 60)) # the bituminous model stops at 60 min
    out <- quiet(tidywater::pac_toc(w, dose = dose, time = time))
    list(
      prompt = sprintf("You add %s mg/L of powdered activated carbon for %s minutes. Where does DOC land?", dose, time),
      water = water_summary(w), unit = "mg/L", min = 0, max = ceiling_to(w@doc * 1.1, 0.5), step = 0.05,
      markers = list(marker(round(w@doc, 2), "start")),
      value = out@doc, full = 0.03 * w@doc, zero = 0.3 * w@doc,
      explanation = sprintf(
        "PAC removed %s%% of the DOC (%s to %s mg/L). A bigger dose and a longer contact time both help.",
        round(100 * (1 - out@doc / w@doc)), fmt_num(w@doc), fmt_num(out@doc)
      ),
      code = paste(water_code(params), sprintf("pac_toc(water, dose = %s, time = %s)@doc", dose, time), sep = "\n"),
      fn = "pac_toc"
    )
  },
  biofilter = function(difficulty) {
    params <- random_water(difficulty)
    w <- make_water(params)
    ebct <- pick(c(5, 10, 15, 20))
    oz <- pick(c(TRUE, FALSE))
    out <- quiet(tidywater::biofilter_toc(w, ebct = ebct, ozonated = oz))
    list(
      prompt = sprintf(
        "%s water passes through a biofilter with a %s minute empty bed contact time. Where does DOC land?",
        if (oz) "Ozonated" else "Non-ozonated", ebct
      ),
      water = water_summary(w), unit = "mg/L", min = 0, max = ceiling_to(w@doc * 1.1, 0.5), step = 0.05,
      markers = list(marker(round(w@doc, 2), "start")),
      value = out@doc, full = 0.03 * w@doc, zero = 0.3 * w@doc,
      explanation = sprintf(
        "Biofiltration removed %s%% of the DOC. Microbes only take the biodegradable part, which is small. Ozone makes more of it, and warm water and longer contact help.",
        round(100 * (1 - out@doc / w@doc))
      ),
      code = paste(water_code(params), sprintf("biofilter_toc(water, ebct = %s, ozonated = %s)@doc", ebct, oz), sep = "\n"),
      fn = "biofilter_toc"
    )
  },

  # Level 3
  haa = function(difficulty) {
    params <- random_water(difficulty)
    params$br <- round(stats::runif(1, 20, 150))
    w <- make_water(params)
    dose <- pick(c(2, 3, 4, 5))
    time <- pick(c(4, 24, 72, 168))
    out <- quiet(tidywater::chemdose_dbp(w, cl2 = dose, time = time))
    list(
      prompt = sprintf(
        "Raw water with %s ug/L bromide gets %s mg/L of chlorine for %s hours. How much HAA5 forms?", params$br, dose, time
      ),
      water = water_summary(w), unit = "ug/L", min = 0, max = 150, step = 1,
      markers = list(marker(60, "MCL")),
      value = out@haa5, full = 3, zero = 40,
      explanation = sprintf(
        "The model predicts %s ug/L HAA5 (MCL 60). More TOC, chlorine and time push it up. Higher pH favors TTHM over HAA5.", fmt_num(out@haa5)
      ),
      code = paste(water_code(params), sprintf("chemdose_dbp(water, cl2 = %s, time = %s)@haa5", dose, time), sep = "\n"),
      fn = "chemdose_dbp"
    )
  },
  bromate = function(difficulty) {
    params <- random_water(difficulty)
    params$br <- round(stats::runif(1, 20, 150))
    w <- make_water(params)
    dose <- pick(c(1, 1.5, 2, 3))
    time <- pick(c(5, 10, 15))
    out <- quiet(tidywater::ozonate_bromate(w, dose = dose, time = time))
    list(
      prompt = sprintf(
        "Water with %s ug/L bromide gets %s mg/L of ozone for %s minutes. How much bromate forms?", params$br, dose, time
      ),
      water = water_summary(w), unit = "ug/L", min = 0, max = 60, step = 0.5,
      markers = list(marker(10, "MCL")),
      value = out@bro3, full = 1, zero = 15,
      explanation = sprintf(
        "The model predicts %s ug/L bromate (MCL 10). More bromide, ozone and time raise it, and so does higher pH. More DOC competes for the ozone.",
        fmt_num(out@bro3)
      ),
      code = paste(water_code(params), sprintf("ozonate_bromate(water, dose = %s, time = %s)@bro3", dose, time), sep = "\n"),
      fn = "ozonate_bromate"
    )
  },
  ct = function(difficulty) {
    params <- random_water(difficulty)
    w <- make_water(params)
    time <- pick(c(15, 30, 45, 60, 90))
    resid <- pick(c(0.5, 1, 1.5, 2))
    baffle <- pick(c(0.1, 0.3, 0.5, 0.7))
    out <- quiet(tidywater::solvect_chlorine(w, time = time, residual = resid, baffle = baffle))
    list(
      prompt = sprintf(
        "A contact basin holds %s mg/L of free chlorine for %s minutes, with a baffle factor of %s. How many logs of Giardia are inactivated?",
        resid, time, baffle
      ),
      water = water_summary(w), unit = "log", min = 0, max = 4, step = 0.05,
      markers = list(marker(0.5, "0.5-log")),
      value = out$glog_removal, full = 0.05, zero = 0.8,
      explanation = sprintf(
        "CT = %s x %s x %s = %s mg/L-min, which gives %s log. Cold, high-pH water needs far more CT for the same credit.",
        resid, time, baffle, fmt_num(out$ct_actual), fmt_num(out$glog_removal, 2)
      ),
      code = paste(
        water_code(params),
        sprintf("solvect_chlorine(water, time = %s, residual = %s, baffle = %s)$glog_removal", time, resid, baffle), sep = "\n"
      ),
      fn = "solvect_chlorine"
    )
  },
  open_air = function(difficulty) {
    params <- random_water(difficulty)
    w <- make_water(params)
    out <- quiet(tidywater::opensys_ph(w))
    list(
      prompt = "This water sits in an open basin until it is in equilibrium with CO2 in the air. Where does the pH land?",
      water = water_summary(w), unit = "", min = 6, max = 10, step = 0.05,
      markers = list(marker(round(w@ph, 2), "start")),
      value = out@ph, full = 0.05, zero = 0.8,
      explanation = sprintf(
        "pH went from %s to %s. At equilibrium the starting pH drops out: alkalinity and temperature decide, and more alkalinity means a higher final pH.",
        fmt_num(w@ph), fmt_num(out@ph)
      ),
      code = paste(water_code(params), "opensys_ph(water)@ph", sep = "\n"),
      fn = "opensys_ph"
    )
  },
  gac = function(difficulty) {
    params <- random_water(difficulty)
    w <- make_water(params)
    ebct <- pick(c(10, 20))
    bv <- pick(c(3000, 5000, 8000, 10000, 15000))
    out <- quiet(tidywater::gac_toc(w, ebct = ebct, bed_vol = bv))
    list(
      prompt = sprintf(
        "A GAC bed with a %s minute empty bed contact time has treated %s bed volumes. How much DOC is in its effluent now?",
        ebct, format(bv, big.mark = ",", scientific = FALSE)
      ),
      water = water_summary(w), unit = "mg/L", min = 0, max = ceiling_to(w@doc * 1.1, 0.5), step = 0.05,
      markers = list(marker(round(w@doc, 2), "influent")),
      value = out@doc, full = 0.03 * w@doc, zero = 0.4 * w@doc,
      explanation = sprintf(
        "About %s%% of the influent DOC gets through. Fresh carbon removes most of it, then DOC breaks through as adsorption sites fill.",
        round(100 * out@doc / w@doc)
      ),
      code = paste(water_code(params), sprintf("gac_toc(water, ebct = %s, bed_vol = %s)@doc", ebct, bv), sep = "\n"),
      fn = "gac_toc"
    )
  },
  copper = function(difficulty) {
    params <- random_water(difficulty)
    # The Lytle et al. (2018) model covers pH 6.48-8.52 and 0.2-3.1 mg/L orthophosphate.
    params$ph <- min(max(params$ph, 6.5), 8.5)
    params$tot_po4 <- pick(c(0.5, 1, 2, 3))
    w <- make_water(params)
    cu <- quiet(tidywater::dissolve_cu(w))$cu
    list(
      prompt = sprintf("This water carries %s mg/L of orthophosphate (as PO4). How much copper dissolves from the plumbing?", params$tot_po4),
      water = water_summary(w), unit = "mg/L", min = 0, max = 3, step = 0.05,
      markers = list(marker(1.3, "action level")),
      value = cu, full = 0.05, zero = 0.8,
      explanation = sprintf(
        "The model predicts %s mg/L (action level 1.3). Low pH and high dissolved inorganic carbon raise copper; orthophosphate lowers it.", fmt_num(cu)
      ),
      code = paste(water_code(params), "dissolve_cu(water)", sep = "\n"),
      fn = "dissolve_cu"
    )
  },
  ccpp = function(difficulty) {
    params <- random_water(difficulty)
    w <- make_water(params)
    ccpp <- quiet(tidywater::calculate_corrosion(w, index = "ccpp"))$ccpp
    list(
      prompt = "How much calcium carbonate would this water precipitate (positive) or dissolve (negative)? Pin its CCPP.",
      water = c(water_summary(w), list(ca = round(params$ca, 1))), unit = "mg/L as CaCO3", min = -50, max = 50, step = 0.5,
      markers = list(marker(0, "balanced")),
      value = ccpp, full = 1, zero = 18,
      explanation = sprintf(
        "CCPP = %s mg/L as CaCO3. It has the same sign as the LSI, but it is an amount: how much calcium carbonate could come out or go in.",
        fmt_num(ccpp)
      ),
      code = paste(water_code(params), 'calculate_corrosion(water, index = "ccpp")', sep = "\n"),
      fn = "calculate_corrosion"
    )
  }
)
