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
    "define_chemical", "solvecost_chem", "solvecost_power", "solvecost_labor", "solvemass_chem",
    "solvemass_solids", "solvecost_solids", "convert_watermg", "plot_ions", "plot_lead"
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
    "chemical", "cost", "cost", "cost", "mass",
    "mass", "cost", "water", "ions", "lead"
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
    "cost", "cost", "cost", "cost", "cost",
    "cost", "cost", "utility", "utility", "corrosion"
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
    "chemical", "number", "number", "number", "number",
    "number", "number", "data frame", "plot", "plot"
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
    3, 3, 3, 3, 3,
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
    "Convert mg/L of chemical to lb/day",
    "Determine solids lb/day",
    "Determine solids handling cost",
    "Convert a water class object to a data frame in mg/L",
    "Create summary plot of ions from water class",
    "Create dissolved lead and DIC contour plot"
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
    "define_waters", "solvedose_coag", "calculate_ccpp", "convert_ph", "aerate_ph",
    "solveresid_cl2", "calculate_ct", "biofilter_doc", "ozonate_toc", "regulate_dbp",
    "dissolve_zn", "solvecost_energy", "solvemass_sludge", "plot_water", "convert_dose"
  ),
  target = c(
    "alkalinity", "dose", "dose", "corrosion", "TOC",
    "DBPs", "CT", "water", "pH", "iron",
    "alkalinity", "alkalinity", "TOC", "dose", "ozone",
    "water", "dose", "corrosion", "units", "pH",
    "chlorine", "CT", "TOC", "TOC", "DBPs",
    "zinc", "cost", "mass", "water", "units"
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
# More scenarios, same levels as above.
scenarios <- add_scenarios("general", 1,
  "Set up a model from a groundwater lab report." = "define_water",
  "Turn pH, temperature, alkalinity and TOC readings into something tidywater can treat." = "define_water",
  "Combine 3 MGD of well water with 7 MGD of river water." = "blend_waters",
  "Find the alkalinity where two treatment trains rejoin." = "blend_waters",
  "Estimate the pH when purchased water mixes with your own supply." = "blend_waters"
)
scenarios <- add_scenarios("general", 2,
  "Make cations equal anions by adding sodium or chloride." = "balance_ions",
  "Convert calcium from mg/L to mg/L as CaCO3." = "convert_units",
  "Convert a chlorine residual from mol/L back to mg/L." = "convert_units",
  "Find the combined water quality of three wells pumping at different rates." = "blend_waters",
  "Start with a water that has 50 ug/L of bromide and known UV254." = "define_water"
)
scenarios <- add_scenarios("general", 3,
  "Overwrite TOC with a new lab value and leave every other slot alone." = "modify_water",
  "Export a water with its ions in mg/L instead of mol/L." = "convert_watermg",
  "Draw a bar chart comparing cations and anions." = "plot_ions",
  "See at a glance whether a water's ions balance, as a plot." = "plot_ions",
  "Find out why a water object can't run a DBP model." = "check_water",
  "Find just the calcium hardness, given calcium in mg/L." = "calculate_hardness",
  "Convert cubic feet per second to MGD." = "convert_flow",
  "Find how far a divalent ion strays from ideal behavior in salty water." = "calculate_activity",
  "Get the carbonate pKa values that apply at 5 degrees C." = "correct_k",
  "Pull DOC out of a data frame column of waters." = "pluck_water"
)
scenarios <- add_scenarios("ph", 1,
  "Predict the pH after overdosing ferric chloride." = "chemdose_ph",
  "What happens to pH when 15 mg/L of CO2 is added?" = "chemdose_ph",
  "Predict the pH after 20 mg/L of lime." = "chemdose_ph",
  "Find the lime dose that brings finished water to pH 9." = "solvedose_ph",
  "How much CO2 brings softened water down to pH 8?" = "solvedose_ph",
  "Find the caustic dose that raises alkalinity by 20 mg/L as CaCO3." = "solvedose_alk",
  "How much lime gets alkalinity up to 50 mg/L as CaCO3?" = "solvedose_alk"
)
scenarios <- add_scenarios("ph", 2,
  "Alum dropped the pH to 6.4. Find the caustic dose that brings it back to 7.8." = "solvedose_ph",
  "Predict pH after dosing alum and caustic at the same point." = "chemdose_ph",
  "Predict alkalinity after sulfuric acid is fed." = "chemdose_ph",
  "Find the bicarbonate dose that restores alkalinity to its raw water value." = "solvedose_alk",
  "A packed tower strips 90% of the CO2 from well water. Predict the pH." = "decarbonate_ph",
  "Find the acid dose that hits a coagulation pH of 6.2." = "solvedose_ph"
)
scenarios <- add_scenarios("ph", 3,
  "Predict the pH of a sample left in an open beaker overnight." = "opensys_ph",
  "Predict pH for a given partial pressure of CO2 in the air." = "opensys_ph",
  "Find pH in an uncovered basin once it stops gaining or losing CO2." = "opensys_ph"
)
scenarios <- add_scenarios("toc", 1,
  "Predict TOC after an alum jar test at 50 mg/L." = "chemdose_toc",
  "Compare TOC removal by alum and by ferric chloride." = "chemdose_toc",
  "Estimate settled water UV254 after coagulation." = "chemdose_toc",
  "Would a bigger coagulant dose lower TOC much further?" = "chemdose_toc"
)
scenarios <- add_scenarios("toc", 2,
  "Estimate DOC leaving a carbon bed after 10,000 bed volumes." = "gac_toc",
  "Predict TOC after a GAC column with a 20 minute empty bed contact time." = "gac_toc",
  "Estimate DOC after 20 mg/L of PAC with 60 minutes of contact." = "pac_toc",
  "Compare wood, lignite and bituminous powdered carbon for DOC removal." = "pac_toc",
  "Estimate how much organic carbon microbes on anthracite media remove." = "biofilter_toc",
  "Raw TOC is 4 mg/L and finished TOC is 2.6 mg/L. Does that comply?" = "regulate_toc",
  "Predict DOC after sweep coagulation with ferric chloride." = "chemdose_toc"
)
scenarios <- add_scenarios("toc", 3,
  "When should GAC be replaced to keep effluent DOC under a target?" = "gacbv_toc",
  "Get GAC effluent DOC across a whole range of bed volumes." = "gacrun_toc",
  "Compare GAC run length for a 10 and a 20 minute EBCT at the same DOC target." = "gacbv_toc",
  "Use a measured ATP concentration to predict DOC removal." = "biofilter_toc",
  "Look up the TOC removal that the Stage 1 rule requires for a raw water." = "regulate_toc"
)
scenarios <- add_scenarios("disinfection", 1,
  "Will a 4 mg/L chlorine dose push TTHM over 80 ug/L?" = "chemdose_dbp",
  "Predict HAA5 after 3 days of water age." = "chemdose_dbp",
  "Compare TTHM in raw and coagulated water at the same chlorine dose." = "chemdose_dbp",
  "How does bromide shift trihalomethane formation?" = "chemdose_dbp"
)
scenarios <- add_scenarios("disinfection", 2,
  "Check Giardia log removal for a clearwell with a 0.7 baffle factor." = "solvect_chlorine",
  "How much CT is required for this pH, temperature and chlorine residual?" = "solvect_chlorine",
  "Estimate free chlorine at the first customer, 6 hours from the plant." = "chemdose_chlordecay",
  "Compare residual loss for chlorine and chloramines over 48 hours." = "chemdose_chlordecay",
  "Will ozonating a high-bromide water exceed 10 ug/L of bromate?" = "ozonate_bromate",
  "Estimate Cryptosporidium log removal in an ozone contactor." = "solvect_o3",
  "Predict chloroform after 24 hours of contact with chlorine." = "chemdose_dbp"
)
scenarios <- add_scenarios("disinfection", 3,
  "Predict monochloramine after adding 4 mg/L of chlorine and 1 mg/L of ammonia." = "chemdose_chloramine",
  "Estimate dichloramine at a high chlorine-to-ammonia ratio." = "chemdose_chloramine",
  "Will any ozone be left at the contactor outlet?" = "solveresid_o3",
  "Find the ozone concentration 4 minutes after a 2 mg/L dose." = "solveresid_o3",
  "Find the background scavenging rate for a UV/peroxide design." = "scavenge_oh",
  "How much chlorine is left after it oxidizes dissolved manganese?" = "chemdose_inorgdemand"
)
scenarios <- add_scenarios("corrosion", 1,
  "Will this water scale the pipes?" = "calculate_corrosion",
  "Check whether raising pH turns the LSI positive." = "calculate_corrosion",
  "Compare the Ryznar Index before and after lime." = "calculate_corrosion",
  "Get several corrosion and scaling indices at once." = "calculate_corrosion"
)
scenarios <- add_scenarios("corrosion", 2,
  "See how orthophosphate changes copper solubility." = "dissolve_cu",
  "Predict copper at the tap from pH, DIC and orthophosphate." = "dissolve_cu",
  "Estimate lead solubility before and after a pH increase." = "dissolve_pb",
  "Judge how aggressive a water is toward asbestos cement pipe." = "calculate_corrosion",
  "Calculate the Larson-Skold Index for mild steel." = "calculate_corrosion"
)
scenarios <- add_scenarios("corrosion", 3,
  "Compare lead solubility using the Xie and Topolska pyromorphite constants." = "dissolve_pb",
  "Draw a contour plot of dissolved lead against pH and DIC." = "plot_lead",
  "Plot where your pH and DIC data sit on a lead solubility map." = "plot_lead"
)
scenarios <- add_scenarios("cost", 3,
  "Estimate the monthly cost of alum at $0.22 per pound." = "solvecost_chem",
  "How many pounds of 49% alum does a 10 MGD plant use each day?" = "solvemass_chem",
  "Estimate the yearly bill for a 50 kW blower that runs 80% of the time." = "solvecost_power",
  "Estimate the daily cost of 1.5 full-time staff." = "solvecost_labor",
  "Record a product's formula, strength and price for later use." = "define_chemical",
  "Estimate the pounds of sludge an alum plant makes each day." = "solvemass_solids",
  "How much dry solids come from coagulation and turbidity removal?" = "solvemass_solids",
  "Estimate the yearly cost of hauling residuals." = "solvecost_solids",
  "Estimate sludge disposal cost at $0.05 per pound." = "solvecost_solids"
)
rm(add_scenarios)

fn_title <- function(fn) fn_catalog$title[match(fn, fn_catalog$fn)]
