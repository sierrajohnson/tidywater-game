# "Which function?" scenarios. Only base (non-_df, non-_chain) functions.
# title = the function's help-page title, shown after answering.

scenarios <- data.frame(
  topic = c(
    "general", "general", "general",
    "ph", "ph", "ph", "ph",
    "toc", "toc", "toc", "toc", "toc",
    "disinfection", "disinfection", "disinfection", "disinfection", "disinfection",
    "corrosion", "corrosion", "corrosion"
  ),
  prompt = c(
    "Create a water object from lab results.",
    "Mix two source waters at a 60/40 flow split.",
    "Add an ion so the water is charge-balanced.",
    "Predict the pH after adding 30 mg/L of alum.",
    "Find the caustic dose that raises pH to 8.5.",
    "Find the soda ash dose that raises alkalinity to 100 mg/L as CaCO3.",
    "Predict the pH after CO2 is stripped by aeration.",
    "Predict TOC after coagulation with ferric chloride.",
    "Estimate TOC leaving a GAC contactor.",
    "Estimate TOC removal across a biologically active filter.",
    "Estimate DOC after a powdered activated carbon dose.",
    "Check whether TOC removal meets the Stage 1 DBP Rule.",
    "Calculate CT and log inactivation in a chlorine contact basin.",
    "Predict the chlorine residual left after 24 hours.",
    "Predict TTHM and HAA5 formation after chlorination.",
    "Estimate bromate formed during ozonation.",
    "Calculate disinfection credit from an ozone contactor.",
    "Calculate the Langelier Saturation Index.",
    "Estimate dissolved lead from lead solids in pipes.",
    "Estimate dissolved copper in household plumbing."
  ),
  answer = c(
    "define_water", "blend_waters", "balance_ions",
    "chemdose_ph", "solvedose_ph", "solvedose_alk", "decarbonate_ph",
    "chemdose_toc", "gac_toc", "biofilter_toc", "pac_toc", "regulate_toc",
    "solvect_chlorine", "chemdose_chlordecay", "chemdose_dbp", "ozonate_bromate", "solvect_o3",
    "calculate_corrosion", "dissolve_pb", "dissolve_cu"
  ),
  title = c(
    "Create a water class object given water quality parameters",
    "Determine blended water quality from multiple waters based on mass balance and acid/base equilibrium",
    "Add an ion to balance overall charge in a water",
    "Calculate new pH and ion balance after chemical addition",
    "Calculate a desired chemical dose for a target pH",
    "Calculate a desired chemical dose for a target alkalinity",
    "Apply decarbonation to a water",
    "Determine TOC removal from coagulation",
    "Calculate TOC Concentration in GAC system",
    "Determine TOC removal from biofiltration",
    "Calculate DOC Concentration in PAC system",
    "Determine if TOC removal meets Stage 1 DBP Rule requirements",
    "Determine disinfection credit from chlorine",
    "Calculate chlorine decay",
    "Calculate DBP formation",
    "Calculate bromate formation",
    "Determine disinfection credit from ozone",
    "Calculate six corrosion and scaling indices (AI, RI, LSI, LI, CSMR, CCPP)",
    "Simulate contributions of various lead solids to total soluble lead",
    "Calculate Dissolved Copper Concentration"
  ),
  stringsAsFactors = FALSE
)
