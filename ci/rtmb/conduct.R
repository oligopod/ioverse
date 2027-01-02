suppressPackageStartupMessages({
  library(antitrust)
  library(RTMB)
})
p <- c(2, 2.2, 2.5)
s <- c(0.35, 0.25, 0.2)
m <- c(0.4, 0.35, 0.3)
op <- 1:3
oo <- c(1, 1, 3)
err <- function(...) {
  e <- max(abs(c(...)))
  stopifnot(e < 1e-07)
  e
}
for (d in c("logit", "ces")) for (out in c(TRUE, FALSE)) {
  fit <- calibrate(d, "cournot", prices = p, shares = c(0.14, 0.11, 0.15), margins = m, ownerPre = op,
    output = out)
  o <- simulate(fit, counterfactual(ownership = oo))
  a <- o@slopes
  f <- if (d == "logit")
    function(x) {
      w <- exp(a$meanval + a$alpha * (x - o@priceOutside))
      w/(1 + sum(w))
    } else function(x) {
    w <- a$meanval * x^(1 - a$gamma)
    w/(o@priceOutside^(1 - a$gamma) + sum(w))/x
  }
  t1 <- MakeTape(f, p)
  for (pre in c(TRUE, FALSE)) {
    x <- if (pre)
      o@pricePre else o@pricePost
    owner <- if (pre)
      o@ownerPre else o@ownerPost
    mar <- -as.vector((owner * t(solve(t1$jacobian(x)))) %*% t1(x)) * if (out)
      1 else -1
    cat(d, "Cournot output", out, "pre", pre, "inverse demand margin error", err(mar - calcMargins(o,
      pre, level = TRUE)), "\n")
  }
}
o <- cournot(prices = 10, quantities = matrix(c(40, 30, 20, 10), 4), margins = matrix(c(0.4, 0.3,
  0.3, 0.3), 4), mktElast = -1, ownerPre = c("a", "b", "c", "c"), ownerPost = c("a", "a", "c",
  "c"))
for (pre in c(TRUE, FALSE)) {
  q <- as.vector(if (pre)
    o@quantityPre else o@quantityPost)
  owner <- if (pre)
    o@ownerPre else o@ownerPost
  P <- function(z) o@intercepts + o@slopes * sum(z)
  R <- function(z) as.vector(owner %*% (P(z) * z))
  price <- P(q)
  mr <- diag(MakeTape(R, q)$jacobian(q))
  cat("homogeneous Cournot", pre, "market elasticity error", err(elast(o, pre, market = TRUE) -
    price/sum(q)/MakeTape(P, q)$jacobian(q)[1]), "MR implied margin error", err(price - mr -
    as.vector(calcMargins(o, pre, level = TRUE))), "\n")
}
# Local AIDS elasticity at each state under a local log expenditure change.
d <- matrix(c(-1, 0.55, 0.45, 0.5, -1, 0.5, 0.4, 0.6, -1), 3, byrow = TRUE)
o <- aids(shares = c(0.4, 0.35, 0.25), margins = m, prices = p, diversions = d, ownerPre = op, ownerPost = oo,
  mktElast = -1.2, priceStart = rep(0.2, 3))
for (pre in c(TRUE, FALSE)) {
  w <- calcShares(o, pre, revenue = TRUE)
  demand <- function(z) log(w + as.vector(o@slopes %*% z)) + (1 + o@mktElast) * sum(w * z) - z
  cat("AIDS pre", pre, "elasticity error", err(MakeTape(demand, numeric(3))$jacobian(numeric(3)) -
    elast(o, pre)), "\n")
}
o <- bargaining.logit(p, s, c(0.184, 0.149, 0.125), ownerPre = op, ownerPost = oo, bargpowerPre = rep(0.35,
  3), bargpowerPost = c(0.5, 0.5, 0.35), insideSize = 100)
for (pre in c(TRUE, FALSE)) {
  x <- if (pre)
    o@pricePre else o@pricePost
  owner <- if (pre)
    o@ownerPre else o@ownerPost
  b <- if (pre)
    o@bargpowerPre else o@bargpowerPost
  cost <- if (pre)
    o@mcPre else o@mcPost
  a <- o@slopes
  nash <- function(z) {
    w <- exp(a$meanval + a$alpha * z)
    v <- 1 + sum(w)
    sellers <- as.vector(owner %*% ((z - cost) * w))
    sellerGain <- sellers/v - (sellers - (z - cost) * w)/(v - w)
    buyerGain <- (log(v) - log(v - w))/(-a$alpha)
    b * log(buyerGain) + (1 - b) * log(sellerGain)
  }
  cat("Nash Logit pre", pre, "log Nash own price gradients", err(diag(MakeTape(nash, x)$jacobian(x))),
    "\n")
}
s4 <- c(0.15, 0.2, 0.25, 0.2)
owner <- c("A", "A", "B", "C")
q <- ave(s4, owner, FUN = sum)
o <- auction2nd.logit(shares = s4, prices = c(2, 2.1, 2.2, 2.5), margins = log1p(-q)/(-2.5 * q),
  ownerPre = owner, ownerPost = c("A", "A", "A", "C"))
for (pre in c(TRUE, FALSE)) {
  owner <- if (pre)
    o@ownerPre else o@ownerPost
  a <- o@slopes
  surplus <- function(z) {
    w <- exp(a$meanval + a$alpha * z)
    v <- 1 + sum(w)
    (log(v - as.vector(owner %*% w)) - log(v))/a$alpha
  }
  z <- numeric(4)
  shares <- -diag(MakeTape(surplus, z)$jacobian(z))
  cat("auction Logit pre", pre, "envelope error", err(shares - calcShares(o, pre)), "conditional rent error",
    err(surplus(z)/as.vector(owner %*% shares) - calcMargins(o, pre, level = TRUE)), "\n")
}
r0 <- c(0.7, 0.85, 1.1)
fit <- suppressWarnings(specify("logit", "bertrand", prices = p, parameters = list(alpha = -1.2,
  meanval = c(0.3, 0.1, -0.2)), ownerPre = c("A", "A", "B"), insideSize = 100, baseline = "observed",
  revenueRetentionPre = r0))
o <- simulate(fit, ownerPost = c("A", "A", "B"), revenueRetentionPost = c(0.8, 0.9, 1.2))
for (pre in c(TRUE, FALSE)) {
  x <- if (pre)
    o@pricePre else o@pricePost
  profit <- function(z) {
    w <- exp(c(0.3, 0.1, -0.2) - 1.2 * z)
    as.vector(o@ownerPre %*% ((getRetention(o, pre) * z - r0 * o@mcPre) * w/(1 + sum(w))))
  }
  cat("retention Logit pre", pre, "portfolio FOC error", err(diag(MakeTape(profit, x)$jacobian(x))),
    "\n")
}
