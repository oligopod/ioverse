suppressPackageStartupMessages({
  library(antitrust)
  library(vertical)
  library(RTMB)
})
set.seed(103)
err <- function(label, x, y, tol = 1e-08) {
  stopifnot(length(x) == length(y))
  error <- max(abs(as.numeric(x) - as.numeric(y)))
  cat(label, length(x), format(error, digits = 6), "\n")
  stopifnot(error < tol)
}
s <- c(0.15, 0.2)
cu <- c(1, 1.2)
cd <- c(0.5, 0.6)
m <- 1/(1 - s)
w <- cu + m
p <- w + cd + m
fit <- vertical::calibrate("logit", "vertical_bargaining", prices = p, shares = s, margins = m/p,
  ownerPre = c("D1", "D2"), pricesUp = w, marginsUp = m/w, ownerPreUp = c("U1", "U2"), insideSize = 35,
  priceOutside = 0)
prom <- as_vertical_trade_fit(fit)
delta <- log(s/(1 - sum(s))) + p
for (tier in c("up", "down")) {
  solveq <- function(q) {
    quotas <- list(up = c(Inf, Inf), down = c(Inf, Inf))
    quotas[[tier]][1] <- q
    obj <- simulate(prom, counterfactual(quota = quotas))
    c(obj@up@pricePost, obj@down@pricePost, vertical_policy_diagnostics(obj)[[tier]]$shadow_value[1])
  }
  eq <- function(x) {
    e <- exp(delta - x[3:4])
    share <- e/(1 + sum(e))
    mu <- x[1:2] - cu - c(x[5], 0) * (tier == "up")
    md <- x[3:4] - x[1:2] - cd - c(x[5], 0) * (tier == "down")
    c(mu - md, 1 - md * (1 - share), share[1] - x[6] * s[1])
  }
  h <- 1e-04
  for (q in c(0.8, 1)) {
    x <- solveq(q)
    err(paste(tier, q, "KKT"), eq(c(x, q)), rep(0, 5), 1e-06)
    j <- MakeTape(eq, c(x, q))$jacobian(c(x, q))
    left <- -solve(j[, 1:5], j[, 6])
    for (d in c(-1, 1)) {
      expected <- if (q == 1 && d == 1)
        rep(0, 5) else left
      measured <- (-3 * x + 4 * solveq(q + d * h) - solveq(q + 2 * d * h))/(2 * d * h)
      err(paste(tier, q, "direction", d), measured, expected, 2e-05)
    }
  }
}
# A and C supply the same input to auction bidder B. B also supplies A.  After a lost
# agreement the bidder still has a source and stays active.
circular_bidder <- function(a = 0.5, b = 0.5, deal = "AB") {
  m <- data.frame(id = c("supply", "award"), size = c(NA, 1), alpha = c(NA, 1), supply = c(NA,
    "auction2nd"))
  p <- data.frame(id = LETTERS[1:3], owner = LETTERS[1:3], market = c("supply", "award", "supply"),
    cost = c(0.1, 0.5, 0.2), delta = c(NA, 2, NA))
  g <- data.frame(product = c("B", "A"), category = "raw", model = "logit", requirement = c(a,
    b), K = c(log(2), 0), elasticity = 1)
  e <- data.frame(id = c("AB", "CB", "BA"), input = c("A", "C", "B"), output = c("B", "B", "A"),
    category = "raw", meanval = 0, price = c(1, 1, 0.5))
  e$conduct <- ifelse(e$id == deal, "bargain", "outside")
  e$power <- ifelse(e$id == deal, 0.5, NA_real_)
  supply_chain(m, p, g, e, circular = TRUE)
}
for (a in c(0.35, 0.5, 0.75)) {
  b <- 0.5
  game <- vertical:::.sc_game(circular_bidder(a, b), screen = TRUE)
  for (z in c(0.8, 1, 1.15)) {
    state <- game$evaluate(z)
    r <- state$bargaining
    unit <- function(x) 0.5 + a * (log(2) - log(exp(-x) + exp(-1)))
    award <- function(x) 1/(1 + exp(x - 2))
    pay <- function(x) x - log(1 - award(x))/award(x)
    u0 <- 0.5 + a * (log(2) + 1)
    u <- unit(z)
    q0 <- award(u0)
    p <- pay(u)
    q <- award(u)
    fallback <- function(x) q0 * (pay(unit(x)) - u0)
    gains <- function(x) {
      h <- a/(1 + exp(x - 1))
      qb <- q/(1 - b * h)
      qa <- h * qb
      s <- (x - 0.1 - 0.5 * b) * qa
      t <- p * q + 0.5 * b * qa - unit(x) * qb - q0 * (p - u0)
      c(s, t)
    }
    err("fallback", c(r$supplier_fallback, r$buyer_fallback), c(0, fallback(z)))
    err("gains", c(r$supplier_gain, r$buyer_gain), gains(z))
    err("frozen bargaining slopes", c(r$supplier_derivative, r$buyer_derivative), MakeTape(gains,
      z)$jacobian(z))
    f <- function(x) game$evaluate(x)$bargaining$buyer_fallback
    err("outside equilibrium-map derivative", (f(z + 1e-05) - f(z - 1e-05))/2e-05, MakeTape(fallback,
      z)$jacobian(z))
    if (all(gains(z) > 0)) {
      nas <- function(x) 0.5 * sum(log(gains(x)))
      err("Log Nash", r$residual * state$flows["AB"] * sum(gains(z))/prod(gains(z)), MakeTape(nas,
        z)$jacobian(z))
    }
  }
}
