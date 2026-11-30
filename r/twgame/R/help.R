# Function documentation for the Code it docs panel.

# Base tidywater functions a player can look up (no _df / _chain / _once variants).
help_fns <- function() {
  fns <- getNamespaceExports("tidywater")
  fns <- fns[!grepl("_(df|chain|once)$", fns) & !startsWith(fns, ".")]
  fns <- fns[vapply(fns, function(f) is.function(getExportedValue("tidywater", f)), logical(1))]
  sort(fns)
}

# Usage line and help-page text for one function. `text` is NULL when the
# installed package has no help files (the app then links to the online reference).
fn_help <- function(fn) {
  fn <- as.character(fn)[1]
  if (!fn %in% help_fns()) stop(sprintf("'%s' is not a tidywater function.", fn))
  f <- getExportedValue("tidywater", fn)
  usage <- paste(deparse(args(f), width.cutoff = 60L), collapse = "\n")
  usage <- sub("^function ", fn, sub("\\s*NULL$", "", usage))

  text <- tryCatch({
    path <- as.character(utils::help(fn, package = "tidywater", help_type = "text"))
    if (!length(path)) stop("no help")
    get_rd <- get(".getHelpFile", envir = asNamespace("utils"))
    old <- options(useFancyQuotes = FALSE)
    on.exit(options(old), add = TRUE)
    # Narrow, shallow-indented text so it reads on a phone.
    opts <- list(underline_titles = FALSE, width = 60L, sectionIndent = 2L, extraIndent = 2L, minIndent = 6L)
    out <- utils::capture.output(tools::Rd2txt(get_rd(path[1]), out = "", options = opts))
    paste(out, collapse = "\n")
  }, error = function(e) NULL)

  list(fn = fn, usage = usage, text = text, url = help_url(fn))
}
