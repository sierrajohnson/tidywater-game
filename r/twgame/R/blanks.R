# "Fill in the blank": complete a line of tidywater code.
# Level 1: pick from 3 (decoys clearly wrong). Level 2: pick from 4 near-misses
# (the classic typos: target_ph vs ph_target, cl2 vs cl2_dose). Level 3: type it.
# Every snippet must run once the blank is filled (tested): `water`, `w1`, `w2`
# exist, and `water` has bromide.

blank <- function(level, topic, prompt, snippet, answer, far, near, explain, fn) {
  list(level = level, topic = topic, prompt = prompt, snippet = snippet, answer = answer,
       far = far, near = near, explain = explain, fn = fn)
}

blank_templates <- list(
  # ---- Level 1 ----
  blank(1, "args", "Set alkalinity to 80 mg/L as CaCO3.",
    "water <- define_water(ph = 7.5, temp = 20, ____ = 80)", "alk",
    c("toc", "na"), c("alkalinity", "tot_alk", "alk_caco3"),
    "define_water() takes alkalinity as `alk`, in mg/L as CaCO3.", "define_water"),
  blank(1, "args", "Set total hardness to 120 mg/L as CaCO3.",
    "water <- define_water(ph = 7.2, alk = 60, ____ = 120)", "tot_hard",
    c("so4", "temp"), c("hardness", "tot_hardness", "th"),
    "Total hardness is `tot_hard`. If you leave it out but give `ca`, tidywater estimates it.", "define_water"),
  blank(1, "args", "Find the caustic soda dose that reaches pH 8.5.",
    'solvedose_ph(water, ____ = 8.5, chemical = "naoh")', "target_ph",
    c("alum", "time"), c("ph_target", "ph", "target"),
    "solvedose_ph() takes the goal as `target_ph`.", "solvedose_ph"),
  blank(1, "fns", "Predict the pH after 30 mg/L of alum.",
    "out <- ____(water, alum = 30)\nout@ph", "chemdose_ph",
    c("define_water", "dissolve_cu"), c("chemdose_toc", "solvedose_ph", "chemdose_alk"),
    "chemdose_ph() adds a chemical and recalculates pH and ions. (chemdose_alk() doesn't exist.)", "chemdose_ph"),
  blank(1, "fns", "Predict TOC after coagulating with 25 mg/L of ferric chloride.",
    "out <- ____(water, ferricchloride = 25)\nout@toc", "chemdose_toc",
    c("blend_waters", "calculate_corrosion"), c("chemdose_ph", "coagulate_toc", "pac_toc"),
    "chemdose_toc() models TOC removal by coagulation. (coagulate_toc() doesn't exist.)", "chemdose_toc"),
  blank(1, "fns", "Blend two waters 50/50.",
    "mix <- ____(list(w1, w2), c(0.5, 0.5))", "blend_waters",
    c("define_water", "dissolve_pb"), c("blend_water", "mix_waters", "combine_waters"),
    "blend_waters() is plural: it takes a list of waters and their flow ratios.", "blend_waters"),
  blank(1, "slots", "Pull out the new pH.",
    "out <- chemdose_ph(water, naoh = 10)\nout@____", "ph",
    c("toc", "temp"), c("pH", "ph_out", "PH"),
    "Water slots are lower case: `@ph`. R is case-sensitive, so `@pH` fails.", "chemdose_ph"),
  blank(1, "slots", "Get the water's alkalinity.",
    "water@____", "alk",
    c("na", "doc"), c("alkalinity", "Alk", "alk_caco3"),
    "The `alk` slot holds alkalinity in mg/L as CaCO3.", "define_water"),

  # ---- Level 2 ----
  blank(2, "args", "Find the soda ash dose that reaches 100 mg/L as CaCO3 alkalinity.",
    'solvedose_alk(water, ____ = 100, chemical = "na2co3")', "target_alk",
    c("dose", "temp"), c("target_ph", "alk_target", "target"),
    "solvedose_alk() mirrors solvedose_ph(): the goal is `target_alk`.", "solvedose_alk"),
  blank(2, "args", "Blend at a 60/40 flow split.",
    "blend_waters(list(w1, w2), ____ = c(0.6, 0.4))", "ratios",
    c("time", "dose"), c("ratio", "fractions", "weights"),
    "The flow split is `ratios` (plural), one per water, summing to 1.", "blend_waters"),
  blank(2, "args", "Dose 3 mg/L of chlorine and let it decay for 8 hours.",
    "chemdose_chlordecay(water, ____ = 3, time = 8)", "cl2_dose",
    c("alk", "ebct"), c("cl2", "chlorine", "dose"),
    "chemdose_chlordecay() calls it `cl2_dose`; chemdose_dbp() calls the same thing `cl2`. Easy to mix up.", "chemdose_chlordecay"),
  blank(2, "args", "Dose 3 mg/L of chlorine and predict DBPs after 24 hours.",
    "chemdose_dbp(water, ____ = 3, time = 24)", "cl2",
    c("toc", "baffle"), c("cl2_dose", "chlorine", "free_cl"),
    "chemdose_dbp() takes the chlorine dose as `cl2` (chemdose_chlordecay() uses `cl2_dose`).", "chemdose_dbp"),
  blank(2, "args", "Strip half the CO2 in an aerator.",
    "decarbonate_ph(water, ____ = 0.5)", "co2_removed",
    c("temp", "dose"), c("co2", "co2_removal", "fraction"),
    "decarbonate_ph() takes the fraction of CO2 removed as `co2_removed` (0 to 1).", "decarbonate_ph"),
  blank(2, "args", "Add 20 mg/L of ferric chloride.",
    "chemdose_ph(water, ____ = 20)", "ferricchloride",
    c("naoh", "co2"), c("ferric_chloride", "fecl3", "ferric"),
    "Chemical arguments are lower case with no separators: `ferricchloride`.", "chemdose_ph"),
  blank(2, "args", "Add 15 mg/L of lime.",
    "chemdose_ph(water, ____ = 15)", "caoh2",
    c("hcl", "alum"), c("lime", "cao", "ca_oh_2"),
    "Lime is `caoh2`, the formula Ca(OH)2 without punctuation.", "chemdose_ph"),
  blank(2, "values", "Raise pH with caustic soda.",
    "solvedose_ph(water, target_ph = 8.5, chemical = ____)", '"naoh"',
    c('"alum"', '"cl2"'), c('"NaOH"', '"caustic"', '"sodium_hydroxide"'),
    'Chemical names are lower-case formulas as strings: "naoh".', "solvedose_ph"),
  blank(2, "values", "Lower pH with sulfuric acid.",
    "solvedose_ph(water, target_ph = 6.5, chemical = ____)", '"h2so4"',
    c('"naoh"', '"nahco3"'), c('"H2SO4"', '"sulfuric"', '"so4"'),
    'Sulfuric acid is "h2so4": lower case, no charges.', "solvedose_ph"),
  blank(2, "values", "Use the alum coefficient set for TOC removal.",
    "chemdose_toc(water, alum = 30, coeff = ____)", '"Alum"',
    c('"Ozone"', '"GAC"'), c('"alum"', '"Al"', '"General"'),
    'coeff names are capitalized: "Alum", "Ferric", "General Alum"...', "chemdose_toc"),
  blank(2, "fns", "Find the bicarbonate dose that reaches 80 mg/L as CaCO3 alkalinity.",
    '____(water, target_alk = 80, chemical = "nahco3")', "solvedose_alk",
    c("dissolve_cu", "define_water"), c("solvedose_ph", "chemdose_alk", "chemdose_ph"),
    "solve* functions find a dose; chemdose* functions apply one.", "solvedose_alk"),
  blank(2, "fns", "Predict the free chlorine left after 24 hours.",
    "out <- ____(water, cl2_dose = 3, time = 24)\nout@free_chlorine", "chemdose_chlordecay",
    c("balance_ions", "pac_toc"), c("chemdose_dbp", "chemdose_chloramine", "solvect_chlorine"),
    "chemdose_chlordecay() models the chlorine residual over time.", "chemdose_chlordecay"),
  blank(2, "fns", "Predict pH after an aerator strips 60% of the CO2.",
    "out <- ____(water, co2_removed = 0.6)\nout@ph", "decarbonate_ph",
    c("gac_toc", "dissolve_pb"), c("decarbonate_alk", "opensys_ph", "chemdose_ph"),
    "decarbonate_ph() removes a fraction of CO2. (decarbonate_alk() doesn't exist.)", "decarbonate_ph"),

  # ---- Level 3 (typed) ----
  blank(3, "args", "Use a baffling factor of 0.5.",
    "solvect_chlorine(water, time = 30, residual = 1, ____ = 0.5)", "baffle",
    character(), character(), "The baffling factor is `baffle`.", "solvect_chlorine"),
  blank(3, "args", "Give the PAC 30 minutes of contact time.",
    "pac_toc(water, dose = 15, ____ = 30)", "time",
    character(), character(), "pac_toc() takes contact time as `time` (minutes).", "pac_toc"),
  blank(3, "args", "Predict GAC effluent TOC after 5,000 bed volumes.",
    "gac_toc(water, ebct = 10, ____ = 5000)", "bed_vol",
    character(), character(), "gac_toc() needs `bed_vol`; for the full curve use gacrun_toc().", "gac_toc"),
  blank(3, "args", "Apply a 2 mg/L ozone dose.",
    "ozonate_bromate(water, ____ = 2, time = 8)", "dose",
    character(), character(), "ozonate_bromate() calls the ozone dose plain `dose`.", "ozonate_bromate"),
  blank(3, "values", "Calculate only the Langelier Saturation Index.",
    "calculate_corrosion(water, index = ____)", '"langelier"',
    character(), character(), 'The index is "langelier", not "lsi".', "calculate_corrosion"),
  blank(3, "values", "Convert 30 mg/L of alum to molar.",
    'convert_units(30, "alum", startunit = "mg/L", endunit = ____)', '"M"',
    character(), character(), 'Molar is "M" (mol/L); "mM" is millimolar.', "convert_units"),
  blank(3, "fns", "Calculate chlorine CT and log inactivation.",
    "____(water, time = 30, residual = 1, baffle = 0.5)", "solvect_chlorine",
    character(), character(), "solvect_chlorine() returns CT required, actual and log inactivation.", "solvect_chlorine"),
  blank(3, "fns", "Predict bromate from ozonation.",
    "out <- ____(water, dose = 2, time = 8)\nout@bro3", "ozonate_bromate",
    character(), character(), "ozonate_bromate() fills the `bro3` slot.", "ozonate_bromate"),
  blank(3, "fns", "Check Stage 1 DBP Rule TOC removal compliance.",
    "____(alk_raw = 60, toc_raw = 4, toc_finished = 2.6)", "regulate_toc",
    character(), character(), "regulate_toc() compares removal to the Stage 1 DBP Rule table.", "regulate_toc"),
  blank(3, "slots", "Get total trihalomethanes.",
    "out <- chemdose_dbp(water, cl2 = 3, time = 24)\nout@____", "tthm",
    character(), character(), "TTHM is in the `tthm` slot (ug/L).", "chemdose_dbp"),
  blank(3, "slots", "Get total hardness after lime.",
    "out <- chemdose_ph(water, caoh2 = 20)\nout@____", "tot_hard",
    character(), character(), "Total hardness is `tot_hard` (mg/L as CaCO3).", "chemdose_ph"),
  blank(3, "slots", "Get the free chlorine residual.",
    "out <- chemdose_chlordecay(water, cl2_dose = 3, time = 8)\nout@____", "free_chlorine",
    character(), character(), "Free chlorine is the `free_chlorine` slot, stored in mol/L.", "chemdose_chlordecay")
)
rm(blank)

round_fill_blank <- function(topic, difficulty) {
  pool <- Filter(function(t) t$level == difficulty && t$topic == topic, blank_templates)
  t <- pool[[sample.int(length(pool), 1L)]]
  input <- if (difficulty == 1L) {
    list(type = "choice", choices = sample(c(t$answer, t$far)), snippet = t$snippet)
  } else if (difficulty == 2L) {
    list(type = "choice", choices = sample(c(t$answer, t$near)), snippet = t$snippet)
  } else {
    list(type = "text", snippet = t$snippet)
  }
  list(
    prompt = t$prompt,
    water = NULL,
    input = input,
    answer = list(value = t$answer),
    explanation = t$explain,
    code = sub("____", t$answer, t$snippet, fixed = TRUE),
    reference = list(fn = t$fn, url = help_url(t$fn)),
    hint = blank_hint(t, input$choices)
  )
}
