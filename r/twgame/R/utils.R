# Small helpers shared by the round generators.

quiet <- function(expr) suppressWarnings(suppressMessages(expr))

help_url <- function(fn) {
  sprintf("https://brownandcaldwell-public.github.io/tidywater/reference/%s.html", fn)
}

# R code snippet that reproduces a water, shown in the app's "show the R code" toggle.
water_code <- function(params) {
  vals <- vapply(params, function(v) format(v), character(1))
  sprintf("water <- define_water(%s)", paste(names(params), vals, sep = " = ", collapse = ", "))
}

fmt_num <- function(x, digits = 3) format(signif(x, digits))

# Random dose within a chemical's range, rounded to a "nice" value.
random_dose <- function(chem) {
  r <- chem_info[[chem]]$range
  round(stats::runif(1, r[1], r[2]))
}
