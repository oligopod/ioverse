# Confirm that the shared collector averages paired prices over supplied draws.
# Each draw has a different price slope. No CmdStan installation is required.
library(antitrustBayes)
market <- bayes_market(
  prices = c(3, 3.2, 3.1), quantities = c(20, 15, 10), margins = rep(.2, 3),
  group = c("a", "b", "c"), labels = c("A", "B", "C"),
  market_side = "output", outside_price = 1, insideSize = 45
)
params <- bayes_params(alpha = c(1.5, 2, 2.5), s0 = .2, supply_model = 1L)
fit <- bayes_specify(params, market)
merger <- antitrust::counterfactual(ownership = c("a", "a", "c"))
sim <- antitrust::simulate(fit, merger, n_draws = 3L, mc.cores = 1L, seed = 42L)
prices <- antitrust::compare(merger = sim, outcomes = "price", market = FALSE)
before <- sim@price_pre[[1L]]
after <- sim@price_post[[1L]]
stopifnot(
  identical(prices$entity_id, market$labels),
  all(prices$n_requested == 3L), all(prices$n_valid == 3L),
  diff(range(after[, 1])) > 1e-5,
  isTRUE(all.equal(prices$post, unname(colMeans(after)))),
  isTRUE(all.equal(prices$delta, unname(colMeans(after - before))))
)
