# Starting waters: a row of tidywater::water_df, jittered so rounds vary.
# Higher difficulty = wider spread = less familiar waters.

water_spread <- c(0.1, 0.25, 0.4)

#' Random water parameters (a plain list, safe to send to JS)
random_water <- function(difficulty = 1L) {
  df <- tidywater::water_df
  base <- df[sample.int(nrow(df), 1L), , drop = FALSE]
  spread <- water_spread[difficulty]
  jit <- function(x) signif(x * stats::runif(1, 1 - spread, 1 + spread), 3)

  toc <- jit(base$toc)
  ph <- base$ph + stats::runif(1, -1, 1) * spread * 3
  list(
    ph = round(min(max(ph, 6.0), 9.0), 1),
    temp = round(base$temp),
    alk = jit(base$alk),
    ca = jit(base$ca),
    mg = jit(base$mg),
    na = jit(base$na),
    k = jit(base$k),
    cl = jit(base$cl),
    so4 = jit(base$so4),
    tot_po4 = base$tot_po4,
    toc = toc,
    doc = signif(toc * base$doc / base$toc, 3),
    uv254 = jit(base$uv254)
  )
}

make_water <- function(params) quiet(do.call(tidywater::define_water, params))

# Fields shown on the round card.
water_summary <- function(w) {
  list(
    ph = round(w@ph, 2),
    temp = round(w@temp, 1),
    alk = round(w@alk, 1),
    tot_hard = round(w@tot_hard, 1),
    toc = round(w@toc, 2),
    doc = round(w@doc, 2),
    uv254 = round(w@uv254, 3)
  )
}
