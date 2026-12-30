# Comparing Bayesian counterfactual paths

Run `Rscript --vanilla ci/check-bayes.R` with antitrust and antitrustBayes
installed. The script uses supplied draws and needs no sampling.

Build the complete proposal with `add_step()` and simulate it from the
original fit. To extend a path, append to the proposal and rerun it from
that fit. A `BayesSim` stores results and cannot serve as the next fit.

```r
library(antitrustBayes)
market <- bayes_market(
  prices = c(3, 3.2, 3.1), quantities = c(20, 15, 10), margins = rep(.2, 3),
  group = c("a", "b", "c"), labels = c("A", "B", "C"),
  market_side = "output", outside_price = 1, insideSize = 45
)
fit <- bayes_specify(bayes_params(alpha = c(1.5, 2, 2.5), s0 = .2,
                                  supply_model = 1L), market)
merger <- antitrust::counterfactual(ownership = c("a", "a", "c"))
path <- antitrust::add_step(merger, antitrust::counterfactual(costs = c(C = -.05)))
result <- antitrust::simulate(fit, path, n_draws = 3L, mc.cores = 1L, seed = 42L)
ids <- simulation_diagnostics(result)$draws
one <- subset(ids, unit == "unit_1" & draw == 1L)
stopifnot(nrow(one) == 1L, one$success)
solved <- result@sims[[one$unit]][[one$row]]
antitrust::result_at(solved, 1L)
last <- antitrust::result_at(solved, 2L)
antitrust::calcPrices(last, FALSE) - antitrust::calcPrices(last, TRUE)
antitrust::compare(chain = result, outcomes = "price", market = FALSE)
```

The subtraction isolates the cost change for one draw, holding the merger
in place. By default, the second step’s `delta` in `compare()` averages
the combined merger and cost change relative to the original market.
The terminal `price_pre` and `price_post` matrices instead bracket only
the last step.

Even with the same seed, separate runs can store the same draws in different
orders. For these distinct supplied draws, use `row` to retrieve prices
within each run, then join runs by `unit` and `draw`. Check that both runs
have the same keys and product labels before comparing prices. The
[regression test](check-bayes.R) reverses one ordering and checks that the
exited product C has a missing price and entrant D has a finite price.

[Back to the numerical checks](README.md#numerical-checks)
