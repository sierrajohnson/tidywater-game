# Stats tab: summarize the player's answer history.
# history: data.frame (or NULL / empty list) with columns mode, topic, points (0-100).

summarize_progress <- function(history = NULL) {
  if (is.null(history) || NROW(history) == 0L) return(list())
  h <- as.data.frame(history, stringsAsFactors = FALSE)
  keys <- unique(h[c("mode", "topic")])
  lapply(seq_len(nrow(keys)), function(i) {
    s <- h[h$mode == keys$mode[i] & h$topic == keys$topic[i], , drop = FALSE]
    list(
      mode = keys$mode[i],
      topic = keys$topic[i],
      n = nrow(s),
      mean_points = round(mean(s$points), 1),
      pct_correct = round(100 * mean(s$points >= 80))
    )
  })
}
