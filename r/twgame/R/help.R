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
    rd <- fn_rd(fn)
    if (is.null(rd)) stop("no help")
    old <- options(useFancyQuotes = FALSE)
    on.exit(options(old), add = TRUE)
    # Narrow, shallow-indented text so it reads on a phone.
    opts <- list(underline_titles = FALSE, width = 60L, sectionIndent = 2L, extraIndent = 2L, minIndent = 6L)
    out <- utils::capture.output(tools::Rd2txt(rd, out = "", options = opts))
    paste(out, collapse = "\n")
  }, error = function(e) NULL)

  list(fn = fn, usage = usage, text = text, url = help_url(fn))
}

# ---- Hints from the docs (shown after a wrong answer in learning games) ------

# Parsed Rd help page for a tidywater function, or NULL. Cached: explain_code() looks up many arguments.
rd_cache <- new.env(parent = emptyenv())
fn_rd <- function(fn) {
  if (exists(fn, envir = rd_cache, inherits = FALSE)) return(get(fn, envir = rd_cache))
  rd <- tryCatch({
    path <- as.character(utils::help(fn, package = "tidywater", help_type = "text"))
    if (!length(path)) NULL else get(".getHelpFile", envir = asNamespace("utils"))(path[1])
  }, error = function(e) NULL)
  assign(fn, rd, envir = rd_cache)
  rd
}

rd_tag <- function(x) {
  tag <- attr(x, "Rd_tag")
  if (is.null(tag)) "" else tag
}

rd_text <- function(x) gsub("\\s+", " ", trimws(paste(unlist(x), collapse = "")))

# Shorten to roughly n characters, at a sentence end when possible.
shorten <- function(x, n = 220L) {
  if (nchar(x) <= n) return(x)
  cut <- substr(x, 1L, n)
  end <- max(gregexpr("\\. ", cut)[[1]])
  if (end > 40L) substr(cut, 1L, end) else paste0(trimws(cut), "…")
}

# Help-page title: the catalog's, else the Rd \title.
doc_title <- function(fn) {
  t <- fn_title(fn)
  if (!is.na(t)) return(t)
  rd <- fn_rd(fn)
  if (is.null(rd)) return(NA_character_)
  i <- which(vapply(rd, rd_tag, "") == "\\title")
  if (length(i)) rd_text(rd[[i[1]]]) else NA_character_
}

# Description of one argument from a function's help page, or NULL.
arg_doc <- function(fn, arg) {
  rd <- fn_rd(fn)
  if (is.null(rd)) return(NULL)
  i <- which(vapply(rd, rd_tag, "") == "\\arguments")
  if (!length(i)) return(NULL)
  for (it in rd[[i[1]]]) {
    if (rd_tag(it) != "\\item") next
    if (arg %in% trimws(strsplit(rd_text(it[[1]]), ",")[[1]])) return(shorten(rd_text(it[[2]])))
  }
  NULL
}

# What the docs say about a function name the player picked.
fn_choice_hint <- function(fn) {
  if (!fn %in% getNamespaceExports("tidywater")) {
    return(sprintf("%s() isn't a tidywater function, so there are no docs for it.", fn))
  }
  t <- doc_title(fn)
  if (is.na(t)) sprintf("%s() does something else.", fn) else sprintf("The docs for %s() say: \"%s\". Is that this task?", fn, t)
}

fn_choice_hints <- function(choices, answer) {
  wrong <- setdiff(choices, answer)
  stats::setNames(lapply(wrong, fn_choice_hint), wrong)
}

# Hint for a fill-in-the-blank template (t from blank_templates).
blank_hint <- function(t, choices = NULL) {
  if (t$topic == "fns") {
    if (!is.null(choices)) return(list(text = NULL, choices = fn_choice_hints(choices, t$answer)))
    title <- doc_title(t$answer)
    return(list(text = sprintf("Look for the function whose help page is titled \"%s\".", title), choices = NULL))
  }
  text <- switch(t$topic,
    args = {
      d <- arg_doc(t$fn, t$answer)
      if (!is.null(d)) sprintf("In ?%s, the argument you need is described as: \"%s\"", t$fn, d)
    },
    values = {
      arg <- sub(".*?([A-Za-z0-9_.]+) = ____.*", "\\1", t$snippet)
      d <- arg_doc(t$fn, arg)
      if (!is.null(d)) sprintf("?%s says `%s` is: \"%s\"", t$fn, arg, d)
    },
    slots = {
      d <- arg_doc("define_water", t$answer)
      others <- setdiff(methods::slotNames("water"), t$answer)
      shown <- sort(c(t$answer, pick(others, 7L)))
      paste0(
        if (!is.null(d)) sprintf("?define_water describes this one as: \"%s\". ", d) else "",
        "slotNames(out) lists a water's slots, for example: ", paste(shown, collapse = ", "), "."
      )
    }
  )
  list(text = text, choices = NULL)
}
