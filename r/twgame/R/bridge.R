# The only entry point the app calls in webR.
# JSON string in, JSON string out, so the JS side never handles R objects.

js_callable <- c("new_round", "summarize_progress", "check_code", "help_fns", "fn_help", "explain_code")

js_call <- function(fn, args_json = "{}") {
  if (!fn %in% js_callable) stop(sprintf("'%s' is not callable from the app.", fn))
  args <- jsonlite::fromJSON(args_json, simplifyVector = TRUE)
  out <- do.call(fn, as.list(args))
  as.character(jsonlite::toJSON(out, auto_unbox = TRUE, null = "null", na = "null", digits = NA))
}
