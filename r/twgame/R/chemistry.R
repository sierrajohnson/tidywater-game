# "Explain the chemistry": what each tidywater function does behind the scenes.
# Written from tidywater's own help pages (description, details, source sections);
# `refs` lists the sources those pages cite. Needs a water-chemistry review (PLAN.md, Phase 2).

chem_note <- function(text, refs = NULL) list(text = text, refs = refs)

fn_chemistry <- list(
  define_water = chem_note(
    "Builds the starting water. Every input is converted to mol/L, alkalinity and pH are used to split the carbonate system into CO2 (H2CO3), bicarbonate and carbonate, and ionic strength is worked out from the ions (or from TDS or conductivity) so later steps can correct equilibrium constants for activity. Calcium defaults to 65% of total hardness and DOC to 95% of TOC when they aren't given.",
    "Crittenden et al. (2012); Snoeyink & Jenkins (1980); Lewis & Randall (1921)"
  ),
  blend_waters = chem_note(
    "Mixes waters by mass balance: each ion and the total carbonate are weighted by the flow ratios. pH is not averaged. It is recalculated from the blended ions and carbonate system, so it reflects acid/base equilibrium in the mix."
  ),
  balance_ions = chem_note(
    "Checks the charge balance of the water and adds sodium (or another cation you choose) or chloride (or sulfate) to make cations and anions match. Purely arithmetic, so check the result looks reasonable."
  ),
  modify_water = chem_note(
    "Overwrites selected slots, converting your units to the ones tidywater stores. It does not re-run any speciation, so pH-dependent slots must be changed through define_water() instead."
  ),
  chemdose_ph = chem_note(
    "Each dose (mg/L as chemical, not as product) is converted to mol/L and added to the water's ion inventory: acids add H+ and their anion, bases add OH- and their cation, and metal coagulants like alum and ferric hydrolyse and consume alkalinity. tidywater then solves (with uniroot) for the pH at which the water is electrically neutral, accounting for the existing alkalinity and carbonate system. New alkalinity and carbonate species follow from that pH."
  ),
  chemdose_toc = chem_note(
    "Uses the Edwards (1997) model. DOC is split into a sorbable (humic-like) fraction and a non-sorbable fraction based on SUVA (UV254 / DOC). The sorbable part adsorbs onto the metal hydroxide floc following a Langmuir-type isotherm whose capacity depends on coagulation pH and the metal dose. All particulate TOC is assumed removed, so TOC = DOC afterwards, and UV254 is re-estimated with an EPA regression. The model uses the water's current pH as the coagulation pH and does not change pH or alkalinity itself, so normally you run chemdose_ph() with the same dose first.",
    "Edwards (1997); U.S. EPA (2001) eq. 5-80; Wilder & Korak (2025) for reuse waters"
  ),
  solvedose_ph = chem_note(
    "No new chemistry: it repeatedly calls chemdose_ph() with trial doses and uses uniroot to find the dose whose pH matches your target."
  ),
  solvedose_alk = chem_note(
    "No new chemistry: it repeatedly calls chemdose_ph() with trial doses and uses uniroot to find the dose whose alkalinity matches your target."
  ),
  decarbonate_ph = chem_note(
    "Aeration strips dissolved CO2. tidywater reads the existing CO2 from the water's H2CO3 slot, removes the fraction you give, and re-solves pH with chemdose_ph(). Removing CO2 takes away carbonic acid without changing alkalinity, so pH rises."
  ),
  opensys_ph = chem_note(
    "Puts the water in equilibrium with atmospheric CO2: Henry's law gives the dissolved CO2 for the partial pressure, and tidywater finds the CO2 dose (positive or negative) that brings H2CO3 to that level, then re-solves pH and carbonate species."
  ),
  chemdose_chlordecay = chem_note(
    "Uses the empirical chlorine and chloramine decay equations from the U.S. EPA Water Treatment Plant Model. Residual after a contact time is predicted from the dose, time, TOC and UV254, with separate coefficients for raw and coagulated water. The result is stored in mol/L as free or combined chlorine. The WTP Model's correction for unit-process residuals (eq. 5-118) is not applied automatically.",
    "U.S. EPA (2001)"
  ),
  chemdose_dbp = chem_note(
    "Uses the U.S. EPA Water Treatment Plant Model's empirical DBP equations: regressions that predict TTHM and HAA5 from TOC, UV254, chlorine dose, bromide, temperature, pH and reaction time. Raw and treated (coagulated) waters use different equations. More bromide shifts formation toward brominated species.",
    "U.S. EPA (2001) eqs. 5-131, 5-134 (raw), 5-139, 5-142 (treated)"
  ),
  chemdose_chloramine = chem_note(
    "Adapted from the U.S. EPA Chlorine Breakpoint Curve Simulator. It solves the reaction kinetics between free chlorine, ammonia, monochloramine, dichloramine and trichloramine over time, using the rate scheme of Jafvert & Valentine (1992) as extended by Vikesland et al. (2001). Rate constants depend on pH, temperature and the carbonate system, which is why the water needs pH, temperature and alkalinity. The chlorine-to-ammonia ratio decides whether you form monochloramine or go past breakpoint to free chlorine.",
    "Jafvert & Valentine (1992); Vikesland et al. (2001); U.S. EPA Chlorine Breakpoint Curve Simulator"
  ),
  chemdose_inorgdemand = chem_note(
    "Subtracts the stoichiometric chlorine demand of manganese, iron and ammonia from the chlorine dose. Those species are assumed fully oxidized (ammonia all the way to nitrogen gas), so their slots are set to 0. For proper breakpoint chemistry use chemdose_chloramine()."
  ),
  solvect_chlorine = chem_note(
    "Actual CT is residual x contact time x baffle factor. Required CT for 0.5-log Giardia comes from the Smith et al. (1995) regression on pH, temperature and residual, the basis of EPA's CT tables. Giardia log removal comes from rearranging the same CT equations.",
    "Smith et al. (1995); U.S. EPA (1991, 2020)"
  ),
  solvect_o3 = chem_note(
    "Ozone decays roughly first-order (residual = dose x exp(kd x time)). Actual CT is the integral of that curve, skipping the first 30 seconds of instantaneous demand. Log removals for Giardia, virus and Cryptosporidium follow EPA's ozone CT equations.",
    "U.S. EPA (2020) eqs. 4-4 to 4-7; WTP Model (2002)"
  ),
  solveresid_o3 = chem_note(
    "Predicts ozone residual over time with the U.S. EPA Water Treatment Plant Model's empirical ozone decay equation.",
    "U.S. EPA (2001) eq. 5-128"
  ),
  ozonate_bromate = chem_note(
    "Ozone oxidizes bromide to bromate. tidywater predicts bromate with one of several published empirical models, which use bromide, ozone dose, contact time, pH, DOC or UV254, alkalinity and (optionally) ammonia, which suppresses bromate formation.",
    "Ozekin (1994); Sohn et al. (2004); Song et al. (1996); Galey et al. (1997); Siddiqui et al. (1994)"
  ),
  scavenge_oh = chem_note(
    "The background hydroxyl radical scavenging rate is the sum of each constituent's rate constant times its concentration: DOC, bicarbonate, carbonate, nitrite, nitrate and hydrogen peroxide, with literature rate constants.",
    "Wang et al. (2019); Buxton et al. (1988); Larson & Zepp (1988)"
  ),
  gac_toc = chem_note(
    "Predicts DOC leaving a GAC bed from a breakthrough model: either Zachman & Summers (2010) or the logistic curve in the EPA WTP Model. GAC influent is assumed coagulated and filtered, so TOC = DOC. UV254 follows from a linear relationship with DOC.",
    "Zachman & Summers (2010); U.S. EPA (2001) eqs. 5-93, 5-94"
  ),
  gacbv_toc = chem_note(
    "Inverts a GAC breakthrough model (Zachman & Summers 2010 or the EPA WTP Model) to find how many bed volumes the filter can treat before effluent DOC reaches your target.",
    "Zachman & Summers (2010); U.S. EPA (2001)"
  ),
  gacrun_toc = chem_note(
    "Returns a GAC breakthrough curve: normalized effluent DOC (effluent / influent) against bed volumes, from Zachman & Summers (2010) or the EPA WTP Model. Both were fitted to bench-scale bituminous GAC data at 10 or 20 minute EBCT.",
    "Zachman & Summers (2010); U.S. EPA (2001)"
  ),
  pac_toc = chem_note(
    "Predicts DOC after powdered activated carbon with Cho's (2007) multiple linear regression on PAC dose, contact time, starting DOC and carbon type. PAC is assumed removed with all particulate TOC, so TOC = DOC.",
    "Cho (2007)"
  ),
  biofilter_toc = chem_note(
    "Biofilters remove the biodegradable part of DOC. The Terry & Summers (2018) model uses a biodegradable fraction (higher after ozone), EBCT and temperature. Reuse waters use Peterson & Summers (2021), and Terry et al. (2024) adds measured ATP as a measure of active biomass.",
    "Terry & Summers (2018); Peterson & Summers (2021); Terry et al. (2024)"
  ),
  regulate_toc = chem_note(
    "Applies the Stage 1 Disinfectants/Disinfection Byproducts Rule removal matrix: the required percent TOC removal depends on raw water TOC and alkalinity (more TOC and less alkalinity mean more removal is required), then compares your actual removal."
  ),
  calculate_corrosion = chem_note(
    "Computes corrosion and scaling indices from pH, calcium, alkalinity, temperature, chloride and sulfate. LSI is pH minus the pH at calcium carbonate saturation, using empirical calcite solubility. Positive means scale-forming, negative means aggressive. CCPP is the mass of CaCO3 that would precipitate (or dissolve) to reach equilibrium.",
    "Langelier (1936); Plummer & Busenberg (1982); Merrill & Sanks (1977-78); Trussell (1998); Ryznar (1944); Larson & Skold (1958)"
  ),
  dissolve_pb = chem_note(
    "Ported from EPA's TELSS lead solubility model. It computes the solubility of candidate lead solids (carbonates, hydroxides, phosphates and others) for the water. The least soluble solid controls the scale, and dissolved lead is summed over all lead complexes.",
    "Wahman et al. (2021); U.S. EPA TELSS"
  ),
  dissolve_cu = chem_note(
    "Empirical model from bench-scale copper solubility tests: dissolved copper as a function of pH, DIC and orthophosphate. DIC is calculated from pH and alkalinity.",
    "Lytle et al. (2018)"
  ),
  calculate_hardness = chem_note(
    "Converts calcium and magnesium to mg/L as CaCO3 by their equivalent weights (about 2.5 x Ca + 4.1 x Mg) and adds them."
  ),
  calculate_activity = chem_note(
    "Activity coefficients from the Davies equation: ions behave as if less concentrated as ionic strength rises, and more so for higher charges.",
    "Davies (1967); Crittenden et al. (2012) eq. 5-43"
  ),
  correct_k = chem_note(
    "Corrects the acid dissociation constants (carbonate, phosphate, ammonia and others) for the water's temperature and ionic strength, so pH calculations use conditions in this water rather than 25 C pure water."
  ),
  convert_units = chem_note(
    "Unit bookkeeping. 'As CaCO3' is an equivalents basis (1 eq = 50 g as CaCO3), 'as N' or 'as P' counts atoms, and 'as Cl2' counts oxidizing capacity."
  ),
  convert_flow = chem_note("Unit bookkeeping for flow rates. No chemistry."),
  convert_water = chem_note("Turns a water object into a data frame of its slots. No chemistry."),
  pluck_water = chem_note("Pulls selected slots out of water objects into columns. No chemistry."),
  summarize_wq = chem_note("Formats a summary table of water quality. No chemistry."),
  check_water = chem_note("Heuristic checks for common data problems and which tidywater models apply. No chemistry."),
  define_chemical = chem_note("Stores a chemical's formula, strength, hydration and cost for cost and mass calculations."),
  solvecost_chem = chem_note("Cost arithmetic: dose x flow -> mass of product per day -> dollars. No chemistry."),
  solvecost_power = chem_note("Cost arithmetic for power use. No chemistry."),
  solvecost_labor = chem_note("Cost arithmetic for labor. No chemistry."),
  solvemass_chem = chem_note("Mass arithmetic: mg/L x MGD x 8.34, adjusted for chemical strength, gives lb/day of product."),
  solvemass_solids = chem_note(
    "A mass balance on what settles out: metal hydroxide from alum or ferric, plus turbidity converted to suspended solids (1.5 mg/L per NTU by default), TOC, softening precipitates and polymer. The total in mg/L times flow gives dry solids in lb/day."
  ),
  solvecost_solids = chem_note(
    "Same solids mass balance as solvemass_solids(), multiplied by a disposal cost per pound."
  ),
  convert_watermg = chem_note(
    "Bookkeeping, no chemistry: puts a water's slots in a data frame and converts ions from mol/L to mg/L (bromide and manganese to ug/L)."
  ),
  plot_ions = chem_note(
    "Plots a water's cations and anions side by side. A real water is electrically neutral, so the two totals should match; a gap points to missing or wrong lab data."
  ),
  plot_lead = chem_note(
    "Maps dissolved lead over a range of pH and dissolved inorganic carbon at one temperature and TDS, with your data on top, so you can see which way to move pH or DIC to lower lead solubility."
  )
)
