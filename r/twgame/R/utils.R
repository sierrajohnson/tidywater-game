# Small helpers shared by the round generators.

quiet <- function(expr) suppressWarnings(suppressMessages(expr))

help_url <- function(fn) {
  sprintf("https://brownandcaldwell-public.github.io/tidywater/reference/%s.html", fn)
}

# R code snippet that reproduces a water, shown in the app's "show the R code" toggle.
water_code <- function(params, name = "water") {
  vals <- vapply(params, function(v) format(v), character(1))
  sprintf("%s <- define_water(%s)", name, paste(names(params), vals, sep = " = ", collapse = ", "))
}

fmt_num <- function(x, digits = 3) format(signif(x, digits))

# One random element (safe for length-1 vectors, unlike sample()).
pick <- function(x, n = 1L) x[sample.int(length(x), n)]

# Random dose within a chemical's range, rounded to a "nice" value.
random_dose <- function(chem) {
  r <- chem_info[[chem]]$range
  round(stats::runif(1, r[1], r[2]))
}

# Scoring hints for the app. curve = "linear" (100 at full, 0 at zero) or
# "exp" (number line: 100 at full, decays smoothly, ~5 points at zero, never quite 0).
tolerance <- function(relative, full, zero, curve = "linear") {
  list(relative = relative, full = full, zero = zero, curve = curve)
}

# Round a number down/up to a "nice" step for number-line ends.
floor_to <- function(x, step) floor(x / step) * step
ceiling_to <- function(x, step) ceiling(x / step) * step
