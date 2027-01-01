# Manual timings. Run in separate R processes against each installed cohort.
suppressPackageStartupMessages({library(antitrust); library(trade)})
fit <- antitrust::specify("logit", "bertrand", prices = c(2, 2.3, 2.6),
  ownerPre = LETTERS[1:3], labels = letters[1:3], insideSize = 100,
  parameters = list(alpha = -1.5, meanval = c(2.5, 2.3, 2.1)))
game <- as_trade_fit(fit)
change <- counterfactual(costs = c(b = -.001))
tracked <- "market_at" %in% getNamespaceExports("antitrust")
time_ms <- function(f, times = 10L) {
  f()
  median(replicate(5L, {
    start <- proc.time()[["elapsed"]]
    for (i in seq_len(times)) f()
    (proc.time()[["elapsed"]] - start) * 1000 / times
  }))
}
bench <- function(object, family) {
  ordinary <- time_ms(function() simulate(object, change), 40L)
  recording <- if (tracked) time_ms(function() simulate(object, change, return_path = TRUE), 40L) else NA
  do.call(rbind, lapply(c(2L, 20L, 100L), function(n) {
    plan <- change
    for (i in seq_len(n - 1L)) plan <- add_step(plan, step = change)
    history <- simulate(object, plan)
    append <- function() simulate(history, change)
    batch <- function() lapply(setNames(seq_len(10), letters[1:10]), function(i)
      simulate(history, counterfactual(costs = c(a = -i / 100))))
    paths <- batch()
    data.frame(package = family, steps = n, ordinary_ms = ordinary, recording_ms = recording,
       append_ms = time_ms(append, 5L),
       batch10_ms = time_ms(batch, 1L),
       compare10_ms = time_ms(function() compare(paths, market = FALSE, outcomes = "price"), 1L),
       object_bytes = as.numeric(object.size(history)),
       serialized_bytes = length(serialize(history, NULL)),
       batch_bytes = length(serialize(paths, NULL)))
  }))
}
write.csv(rbind(bench(fit, "antitrust"), bench(game, "trade")), row.names = FALSE)
