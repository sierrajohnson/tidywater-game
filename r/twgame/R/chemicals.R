# Chemicals used in rounds. Names match tidywater dose arguments.
# range = dose range (mg/L) for random doses in "call_it" rounds.

chem_info <- list(
  alum = list(
    label = "Alum", kind = "coagulant", range = c(10, 60),
    why = "Alum is an acidic coagulant: it consumes alkalinity, so pH drops."
  ),
  ferricchloride = list(
    label = "Ferric chloride", kind = "coagulant", range = c(10, 60),
    why = "Ferric chloride is an acidic coagulant: it consumes alkalinity, so pH drops."
  ),
  naoh = list(
    label = "Caustic soda (NaOH)", kind = "base", range = c(2, 25),
    why = "Caustic soda adds hydroxide, raising pH and alkalinity."
  ),
  caoh2 = list(
    label = "Lime (Ca(OH)2)", kind = "base", range = c(5, 30),
    why = "Lime adds hydroxide and calcium, raising pH and alkalinity."
  ),
  na2co3 = list(
    label = "Soda ash (Na2CO3)", kind = "base", range = c(5, 40),
    why = "Soda ash adds carbonate, raising alkalinity and pH."
  ),
  nahco3 = list(
    label = "Sodium bicarbonate (NaHCO3)", kind = "buffer", range = c(10, 60),
    why = "Sodium bicarbonate adds alkalinity with only a small pH change."
  ),
  h2so4 = list(
    label = "Sulfuric acid (H2SO4)", kind = "acid", range = c(5, 30),
    why = "Sulfuric acid consumes alkalinity, lowering pH."
  ),
  co2 = list(
    label = "Carbon dioxide (CO2)", kind = "acid", range = c(5, 30),
    why = "CO2 forms carbonic acid, lowering pH without changing alkalinity."
  )
)

chem_label <- function(chem) chem_info[[chem]]$label
