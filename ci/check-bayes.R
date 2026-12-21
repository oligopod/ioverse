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

# Each step in compare() uses the original market as its default reference.
# The stored terminal pre-price instead belongs to the preceding step.
chain <- antitrust::add_step(merger, antitrust::counterfactual(costs = c(C = -.05)))
for (draws in list(params, bayes_params(gamma = c(3, 4, 5), s0 = .2, supply_model = 1L))) {
  result <- antitrust::simulate(bayes_specify(draws, market), chain,
                                n_draws = 3L, mc.cores = 1L, seed = 42L)
  table <- antitrust::compare(chain = result, outcomes = "price", market = FALSE)
  expected <- c(colMeans(result@price_pre[[1L]]), colMeans(result@price_post[[1L]]))
  stopifnot(
    identical(table$entity_id, rep(market$labels, 2L)),
    all(table$step == rep(1:2, each = 3L)), all(table$reference_step == 0),
    all(table$n_requested == 3L), all(table$n_valid == 3L),
    isTRUE(all.equal(table$post, unname(expected))),
    isTRUE(all.equal(table$delta, unname(expected) - rep(market$prices, 2L)))
  )
}
