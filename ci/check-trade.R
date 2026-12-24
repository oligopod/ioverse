# Run against the checked package and the same trade installation as CI.
# Keep this integration check outside the CRAN test suite so trade is optional.
stopifnot(dir.exists("vertical.Rcheck/vertical"))
.libPaths(c("vertical.Rcheck", .libPaths()))
library(vertical)

shares <- c(.15, .20)
markup <- 1 / (1 - shares)
wholesale <- c(1, 1.2) + markup
retail <- wholesale + c(.5, .6) + markup
fit <- as_vertical_trade_fit(calibrate("logit", prices = retail, shares = shares,
  margins = markup / retail, ownerPre = c("D1", "D2"), pricesUp = wholesale,
  marginsUp = markup / wholesale, ownerPreUp = c("U1", "U2"), insideSize = 35))

first <- trade::counterfactual(tariff = list(up = .04),
  costs = list(up = rep(-.01, 2), down = rep(-.02, 2)))
second <- trade::counterfactual(quota = list(down = c(.8, Inf)))
path <- antitrust::simulate(fit, trade::add_step(first, second))
result <- antitrust::final_result(path)
resumed <- antitrust::simulate_steps(fit, antitrust::simulate(fit, first), second@steps)
policy <- vertical_policy_diagnostics(result)
stopifnot(
  identical(result@up@pricePost, resumed$results[[1]]@up@pricePost),
  identical(result@down@pricePost, resumed$results[[1]]@down@pricePost),
  isTRUE(all.equal(unname(policy$up$tariff), rep(.04, 2))),
  isTRUE(all.equal(result@up@mcPost, fit@model@up@mcPre * .99)),
  isTRUE(all.equal(result@down@mcPost, fit@model@down@mcPre * .98)),
  policy$down$shadow_value[1] > 0,
  all(antitrust::checkEquilibrium(result)$status == "pass")
)

# Physical volumes and expenditures imply different shares at unequal
# prices. With outside spending of 20%, the CES own elasticity is -3 + 2s.
spending <- c(.2, .3, .3)
tariff_market <- trade::bertrand_tariff("ces", prices = c(2, 1, 3),
  quantities = c(1, 3, 1), margins = 1 / (3 - 2 * spending),
  owner = 1:3, tariffPost = c(.05, 0, 0))
# Diagnostics normalize over inside products. Also check absolute shares so
# the wrong outside spending cannot disappear in that normalization.
fitted_spending <- antitrust::calcShares(tariff_market, preMerger = TRUE, revenue = TRUE)
stopifnot(
  length(fitted_spending) == length(spending),
  max(abs(fitted_spending - spending)) < 1e-6,
  max(abs(trade::calcDiagnostics(tariff_market)[, "Shares"])) < 1e-6
)
