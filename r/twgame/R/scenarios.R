# tidywater function catalog, "Which function?" scenarios, and decoy names.
# Only base (non-_df, non-_chain, non-_once) functions.

# One row per function. Used for distractors (which_function) and attribute
# tiles (mystery). title = help-page title. level: 1 common, 2 regular, 3 obscure.
# returns: what the function gives back (checked by hand against tidywater 0.11.0).
fn_catalog <- data.frame(
  fn = c(
    "define_water", "blend_waters", "balance_ions", "modify_water",
    "chemdose_ph", "chemdose_toc", "solvedose_ph", "solvedose_alk", "decarbonate_ph", "opensys_ph",
    "chemdose_chlordecay", "chemdose_dbp", "chemdose_chloramine", "chemdose_inorgdemand",
    "solvect_chlorine", "solvect_o3", "solveresid_o3", "ozonate_bromate", "scavenge_oh",
    "gac_toc", "gacbv_toc", "gacrun_toc", "pac_toc", "biofilter_toc", "regulate_toc",
    "calculate_corrosion", "dissolve_pb", "dissolve_cu",
    "calculate_hardness", "calculate_activity", "correct_k",
    "convert_units", "convert_flow", "convert_water", "pluck_water", "summarize_wq", "check_water",
    "define_chemical", "solvecost_chem", "solvecost_power", "solvecost_labor", "solvemass_chem"
  ),
  target = c(
    "water", "water", "ions", "water",
    "pH", "TOC", "dose", "dose", "pH", "pH",
    "chlorine", "DBPs", "chloramine", "chlorine",
    "CT", "CT", "ozone", "bromate", "OH radical",
    "TOC", "bed volumes", "TOC", "TOC", "TOC", "TOC",
    "corrosion", "lead", "copper",
    "hardness", "activity", "constants",
    "units", "flow", "water", "water", "water", "water",
    "chemical", "cost", "cost", "cost", "mass"
  ),
  process = c(
    "setup", "blending", "setup", "setup",
    "chemical addition", "coagulation", "chemical addition", "chemical addition", "aeration", "aeration",
    "disinfection", "disinfection", "disinfection", "oxidation",
    "disinfection", "ozonation", "ozonation", "ozonation", "ozonation",
    "adsorption", "adsorption", "adsorption", "adsorption", "biofiltration", "compliance",
    "corrosion", "corrosion", "corrosion",
    "chemistry", "chemistry", "chemistry",
    "utility", "utility", "utility", "utility", "utility", "utility",
    "cost", "cost", "cost", "cost", "cost"
  ),
  returns = c(
    "water", "water", "water", "water",
    "water", "water", "number", "number", "water", "water",
    "water", "water", "water", "water",
    "data frame", "data frame", "number", "water", "number",
    "water", "data frame", "data frame", "water", "water", "data frame",
    "data frame", "data frame", "data frame",
    "number", "number", "data frame",
    "number", "number", "data frame", "data frame", "table", "list",
    "chemical", "number", "number", "number", "number"
  ),
  level = c(
    1, 1, 2, 3,
    1, 1, 1, 1, 2, 3,
    2, 1, 3, 3,
    2, 2, 3, 2, 3,
    2, 3, 3, 2, 2, 2,
    1, 2, 2,
    3, 3, 3,
    2, 3, 3, 3, 3, 3,
    3, 3, 3, 3, 3
  ),
  title = c(
    "Create a water class object given water quality parameters",
    "Determine blended water quality from multiple waters based on mass balance and acid/base equilibrium",
    "Add an ion to balance overall charge in a water",
    "Modify slots in a water class object",
    "Calculate new pH and ion balance after chemical addition",
    "Determine TOC removal from coagulation",
    "Calculate a desired chemical dose for a target pH",
    "Calculate a desired chemical dose for a target alkalinity",
    "Apply decarbonation to a water",
    "Calculate pH for water in an open system",
    "Calculate chlorine decay",
    "Calculate DBP formation",
    "Calculate chlorine and chloramine concentrations with the breakpoint chlorination approach",
    "Inorganic oxidant demand",
    "Determine disinfection credit from chlorine",
    "Determine disinfection credit from ozone",
    "Determine ozone decay",
    "Calculate bromate formation",
    "OH radical scavenging function",
    "Calculate TOC concentration in GAC system",
    "Calculate maximum bed volumes to stay below target DOC",
    "Calculate TOC concentration in GAC system (breakthrough curve)",
    "Calculate DOC concentration in PAC system",
    "Determine TOC removal from biofiltration",
    "Determine if TOC removal meets Stage 1 DBP Rule requirements",
    "Calculate six corrosion and scaling indices (AI, RI, LSI, LI, CSMR, CCPP)",
    "Simulate contributions of various lead solids to total soluble lead",
    "Calculate dissolved copper concentration",
    "Calculate hardness from calcium and magnesium",
    "Calculate activity coefficients",
    "Correct acid dissociation constants",
    "Calculate unit conversions for common compounds",
    "Convert flow rate",
    "Convert a water class object to a data frame",
    "Pluck out a single parameter from a water class object",
    "Create summary table from water class",
    "Check a water object for common issues and applicable models",
    "Create a chemical class object given a chemical's parameters",
    "Determine chemical cost",
    "Determine power cost",
    "Determine labor cost",
    "Convert mg/L of chemical to lb/day"
  ),
  stringsAsFactors = FALSE
)
fn_catalog$family <- sub("_.*$", "", fn_catalog$fn)

# Plausible-looking names that are NOT tidywater functions (level 3 decoys).
# target lets them pass as siblings of real functions.
fake_fns <- data.frame(
  fn = c(
    "chemdose_alk", "solvedose_toc", "solvedose_cl2", "calculate_lsi", "coagulate_toc",
    "chlorinate_dbp", "solvect_cl2", "blend_water", "ozonate_ph", "dissolve_fe",
    "calculate_alk", "decarbonate_alk", "gac_doc", "pac_dose", "chemdose_o3",
    "define_waters", "solvedose_coag", "calculate_ccpp", "convert_ph", "aerate_ph"
  ),
  target = c(
    "alkalinity", "dose", "dose", "corrosion", "TOC",
    "DBPs", "CT", "water", "pH", "iron",
    "alkalinity", "alkalinity", "TOC", "dose", "ozone",
    "water", "dose", "corrosion", "units", "pH"
  ),
  stringsAsFactors = FALSE
)
fake_fns$family <- sub("_.*$", "", fake_fns$fn)

# "Which function?" prompts. level = the hardest difficulty it suits (1 = everyday task).
scenarios <- data.frame(
  topic = character(), prompt = character(), answer = character(), level = integer(),
  stringsAsFactors = FALSE
)
add_scenarios <- function(topic, level, ...) {
  x <- c(...)
  rbind(scenarios, data.frame(
    topic = topic, prompt = names(x), answer = unname(x), level = as.integer(level),
    stringsAsFactors = FALSE
  ))
}
scenarios <- add_scenarios("general", 1,
  "Create a water object from lab results." = "define_water",
  "Start a model from a raw water sample's pH, alkalinity and hardness." = "define_water",
  "Mix two source waters at a 60/40 flow split." = "blend_waters",
  "Predict water quality where a well and a river supply combine." = "blend_waters"
)
scenarios <- add_scenarios("general", 2,
  "Add an ion so the water is charge-balanced." = "balance_ions",
  "Your lab results don't balance; fill in the missing cation or anion." = "balance_ions",
  "Convert 30 mg/L of alum to mol/L." = "convert_units",
  "Express a caustic dose in meq/L instead of mg/L." = "convert_units"
)
scenarios <- add_scenarios("general", 3,
  "Change the sodium in an existing water object without redefining it." = "modify_water",
  "Turn a water object into a data frame to export its slots." = "convert_water",
  "Pull one parameter, such as pH, out of a water object." = "pluck_water",
  "Print a formatted table of a water's general quality parameters." = "summarize_wq",
  "List which models a water object has enough data to run." = "check_water",
  "Calculate total hardness from calcium and magnesium alone." = "calculate_hardness",
  "Convert a plant flow from MGD to gallons per minute." = "convert_flow",
  "Get activity coefficients for a given ionic strength." = "calculate_activity",
  "Adjust acid dissociation constants for water temperature." = "correct_k"
)
scenarios <- add_scenarios("ph", 1,
  "Predict the pH after adding 30 mg/L of alum." = "chemdose_ph",
  "Predict the pH after a 10 mg/L caustic soda dose." = "chemdose_ph",
  "Predict alkalinity after adding soda ash." = "chemdose_ph",
  "Find the caustic dose that raises pH to 8.5." = "solvedose_ph",
  "How much sulfuric acid lowers pH to 6.5?" = "solvedose_ph",
  "Find the soda ash dose that raises alkalinity to 100 mg/L as CaCO3." = "solvedose_alk",
  "How much sodium bicarbonate gets alkalinity to 60 mg/L as CaCO3?" = "solvedose_alk"
)
scenarios <- add_scenarios("ph", 2,
  "Predict the pH after CO2 is stripped by aeration." = "decarbonate_ph",
  "Estimate the pH rise across a cascade aerator that removes half the CO2." = "decarbonate_ph",
  "Predict how lime changes pH and calcium together." = "chemdose_ph"
)
scenarios <- add_scenarios("ph", 3,
  "Find pH when the water equilibrates with CO2 in the air." = "opensys_ph",
  "Estimate pH in a reservoir open to the atmosphere." = "opensys_ph"
)
scenarios <- add_scenarios("toc", 1,
  "Predict TOC after coagulation with ferric chloride." = "chemdose_toc",
  "Estimate how much DOC 40 mg/L of alum removes." = "chemdose_toc"
)
scenarios <- add_scenarios("toc", 2,
  "Estimate TOC leaving a GAC contactor." = "gac_toc",
  "Estimate TOC removal across a biologically active filter." = "biofilter_toc",
  "Estimate DOC after a powdered activated carbon dose." = "pac_toc",
  "Check whether TOC removal meets the Stage 1 DBP Rule." = "regulate_toc",
  "Is 35% TOC removal enough for compliance at this alkalinity?" = "regulate_toc"
)
scenarios <- add_scenarios("toc", 3,
  "How many bed volumes can GAC treat before DOC exceeds 2 mg/L?" = "gacbv_toc",
  "Plot a GAC breakthrough curve for TOC." = "gacrun_toc",
  "Estimate DOC removal after ozone ahead of a biofilter." = "biofilter_toc"
)
scenarios <- add_scenarios("disinfection", 1,
  "Predict TTHM and HAA5 formation after chlorination." = "chemdose_dbp",
  "Estimate DBPs at the far end of the distribution system." = "chemdose_dbp"
)
scenarios <- add_scenarios("disinfection", 2,
  "Calculate CT and log inactivation in a chlorine contact basin." = "solvect_chlorine",
  "Predict the chlorine residual left after 24 hours." = "chemdose_chlordecay",
  "How fast does a 3 mg/L chlorine dose decay in coagulated water?" = "chemdose_chlordecay",
  "Estimate bromate formed during ozonation." = "ozonate_bromate",
  "Calculate disinfection credit from an ozone contactor." = "solvect_o3"
)
scenarios <- add_scenarios("disinfection", 3,
  "Find free and combined chlorine after adding ammonia (breakpoint curve)." = "chemdose_chloramine",
  "Predict the ozone residual after 10 minutes." = "solveresid_o3",
  "Estimate how much OH radical exposure is lost to scavengers." = "scavenge_oh",
  "Estimate chlorine demand from iron and manganese." = "chemdose_inorgdemand"
)
scenarios <- add_scenarios("corrosion", 1,
  "Calculate the Langelier Saturation Index." = "calculate_corrosion",
  "Is this water likely to deposit or dissolve calcium carbonate?" = "calculate_corrosion"
)
scenarios <- add_scenarios("corrosion", 2,
  "Estimate dissolved lead from lead solids in pipes." = "dissolve_pb",
  "Estimate dissolved copper in household plumbing." = "dissolve_cu",
  "Calculate the chloride-to-sulfate mass ratio (CSMR)." = "calculate_corrosion"
)
scenarios <- add_scenarios("corrosion", 3,
  "Calculate the calcium carbonate precipitation potential (CCPP)." = "calculate_corrosion",
  "Find which lead solid controls solubility at this pH." = "dissolve_pb"
)
scenarios <- add_scenarios("cost", 3,
  "Estimate the yearly cost of a caustic feed." = "solvecost_chem",
  "Convert a 20 mg/L ferric dose to pounds per day." = "solvemass_chem",
  "Estimate pumping electricity cost." = "solvecost_power",
  "Estimate the cost of two operators." = "solvecost_labor",
  "Create a chemical object with its strength and cost." = "define_chemical"
)
rm(add_scenarios)

fn_title <- function(fn) fn_catalog$title[match(fn, fn_catalog$fn)]
