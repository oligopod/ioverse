# Check the debt share formula by integrating inside participation directly.
pre_owner <- letters[1:3]
post_owner <- c("a", "a", "c")
debt <- rep(.5, 3)
fit <- financial::logit.debt(rep(10, 3), c(.3, .3, .4), rep(.5, 3),
  pre_owner, post_owner, debtPre = debt, density = "beta")
shape <- fit@shareOutParm
base_prices <- antitrust::calcPrices(fit, TRUE)
base_inside <- antitrust::calcShares(fit, TRUE, insideOnly = TRUE)
for (pre in c(TRUE, FALSE)) {
  owner <- if (pre) pre_owner else post_owner
  inside <- antitrust::calcShares(fit, pre, insideOnly = TRUE)
  prices <- antitrust::calcPrices(fit, pre)
  # Hold outside utility fixed. The odds of participating scale by rho.
  rho <- sum(base_inside * exp(fit@slopes$alpha * (prices - base_prices)))
  debt <- if (pre) fit@debtPre else fit@debtPost
  profit <- fit@mktSize * inside * (prices - antitrust::calcMC(fit, pre))
  adjusted <- antitrust::calcShares(fit, pre)
  for (firm in unique(owner)) {
    i <- owner == firm
    floor_share <- sum(debt[i]) / sum(profit[i])
    stopifnot(floor_share > 0, floor_share < 1)
    # Integrate over baseline participation t, which has a Beta(b,a) law.
    # Convert the current solvency cutoff back to the baseline scale.
    tilted <- function(lower) {
      limit <- lower / (rho + (1 - rho) * lower)
      moment <- function(power) integrate(function(t) {
        current <- rho * t / (1 - t + rho * t)
        current^power * dbeta(t, shape[2], shape[1])
      }, limit, 1, rel.tol = 1e-10)$value
      moment(2) / moment(1)
    }
    expected <- tilted(floor_share)
    stopifnot(max(abs(adjusted[i] - inside[i] * expected)) < 1e-8,
              expected >= tilted(.9 * floor_share) - 1e-10)
  }
}

# Hold shocks and rates fixed. Both portfolios face the same county shocks.
cost <- function(loans, deposits, assets, pressure, k = .04) {
  financial::calc_portfolio_liquidity(
    market_size_L = rep(100, length(loans)), market_size_D = rep(100, length(loans)),
    s_cond_L = loans / 100, s_cond_D = deposits / 100,
    outside_mu_L = .25, outside_mu_D = .4, phi_out_L = 8, phi_out_D = 10,
    liquid_assets = 0, liquidity_pressure = pressure, assets = assets, kappa = k,
    market_id = rep(1L, length(loans)), K = 48L)$expected_liq_penalty
}
a <- cost(40, 25, 100, 4)
b <- cost(20, 35, 80, 1)
pool <- cost(c(40, 20), c(25, 35), 180, 5)
stopifnot(pool < a + b, abs(cost(80, 50, 200, 8) - 2 * a) < 1e-10)
# Independent continuous-shock reference for the change in costs.
saving <- function(l) vapply(l, function(u) {
  integrate(function(v) {
    x <- 4 + 40 * (u - .75) - 25 * (v - .6)
    y <- 1 + 20 * (u - .75) - 35 * (v - .6)
    loss <- function(z, assets) .04 * pmax(z, 0)^2 / (2 * assets)
    (loss(x, 100) + loss(y, 80) - loss(x + y, 180)) * dbeta(v, 6, 4)
  }, 0, 1, abs.tol = 1e-9)$value * dbeta(u, 6, 2)
}, numeric(1))
reference <- integrate(saving, 0, 1, abs.tol = 1e-8)$value
stopifnot(abs(a + b - pool - reference) < 1e-6)
# Unequal curvature can reverse the bound even for deterministic gaps.
stopifnot(cost(0, 0, 200, 10, .055) >
            cost(0, 0, 100, 10, .01) + cost(0, 0, 100, 0, .10))
cat("PASS: solvent shares and fixed-rate pooling under common curvature\n")
