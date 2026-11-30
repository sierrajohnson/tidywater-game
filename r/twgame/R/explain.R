# "Explain the code" and "Explain the chemistry" for a round's R code.
# explain_code(code) finds every tidywater call in the code and returns
#   calls:     one per call, with only the arguments the code uses and what the docs say about each
#   chemistry: one per function, from fn_chemistry (chemistry.R), plus notes on any chemicals dosed
# For "?fn" (Which function? / Mystery rounds) it shows the function's required arguments.

tidywater_calls <- function(expr) {
  out <- list()
  walk <- function(e) {
    if (!is.call(e)) return()
    head <- e[[1]]
    if (identical(head, as.name("?")) && is.name(e[[2]])) {
      out[[length(out) + 1L]] <<- list(fn = as.character(e[[2]]), call = NULL)
      return()
    }
    fn <- if (is.name(head)) as.character(head) else if (is.call(head) && identical(head[[1]], as.name("::"))) as.character(head[[3]]) else ""
    if (fn %in% getNamespaceExports("tidywater")) out[[length(out) + 1L]] <<- list(fn = fn, call = e)
    for (a in as.list(e)[-1]) if (!missing(a)) walk(a)
  }
  for (e in expr) walk(e)
  out
}

explain_args <- function(fn, call) {
  f <- getExportedValue("tidywater", fn)
  if (is.null(call)) {
    # "?fn": the arguments without defaults are the ones you must supply.
    fm <- formals(f)
    req <- names(fm)[vapply(fm, function(x) is.name(x) && !nzchar(as.character(x)), logical(1))]
    req <- setdiff(req, "...")
    return(lapply(req, function(a) list(name = a, value = NULL, doc = arg_doc(fn, a))))
  }
  matched <- tryCatch(match.call(f, call), error = function(e) call)
  args <- as.list(matched)[-1]
  if (is.null(names(args))) names(args) <- rep("", length(args))
  lapply(seq_along(args), function(i) {
    name <- names(args)[i]
    value <- paste(deparse(args[[i]], width.cutoff = 60L), collapse = " ")
    list(name = if (nzchar(name)) name else NULL, value = value, doc = if (nzchar(name)) arg_doc(fn, name) else NULL)
  })
}

# Chemicals dosed in a call: dose arguments named after a chemical, or chemical = "name".
dosed_chemicals <- function(call) {
  if (is.null(call)) return(character())
  args <- as.list(call)[-1]
  nms <- names(args)
  if (is.null(nms)) return(character())
  chems <- intersect(nms, names(chem_info))
  if ("chemical" %in% nms && is.character(args[["chemical"]])) chems <- c(chems, args[["chemical"]])
  unique(intersect(chems, names(chem_info)))
}

explain_code <- function(code) {
  code <- paste(as.character(code), collapse = "\n")
  expr <- tryCatch(parse(text = code), error = function(e) expression())
  found <- tidywater_calls(expr)

  calls <- lapply(found, function(x) {
    list(
      fn = x$fn,
      title = doc_title(x$fn),
      url = help_url(x$fn),
      setup = x$fn == "define_water",
      args = explain_args(x$fn, x$call)
    )
  })

  fns <- unique(vapply(found, `[[`, "", "fn"))
  # Main steps first, the starting water last.
  fns <- c(setdiff(fns, "define_water"), intersect(fns, "define_water"))
  chemistry <- lapply(fns, function(fn) {
    note <- fn_chemistry[[fn]]
    chems <- unique(unlist(lapply(Filter(function(x) x$fn == fn, found), function(x) dosed_chemicals(x$call))))
    list(
      fn = fn,
      title = doc_title(fn),
      text = if (is.null(note)) NULL else note$text,
      refs = if (is.null(note)) NULL else note$refs,
      chemicals = lapply(chems, function(ch) list(name = chem_label(ch), why = chem_info[[ch]]$why))
    )
  })
  list(calls = calls, chemistry = chemistry)
}
