# Run from the repository root with antitrust and vertical installed.
library(antitrust)
near <- function(x, y, tol = 1e-7) {
  stopifnot(length(x) > 0, length(x) == length(y), all(is.finite(c(x, y))),
            max(abs(x - y)) < tol)
}

# Reproduce the quality-only counterfactual using its price equivalent.
# Keep a copy of the original state to detect a contaminated baseline.
for (demand in c("logit_nests", "ces_nests")) {
  pars <- if (demand == "ces_nests")
    list(gamma = 2, alpha = .6, meanval = c(2, 2, 3, 4), sigma = c(3, 4)) else
    list(alpha = -1, meanval = c(2, 3, 4, 5), sigma = c(.6, .7))
  fit <- specify(demand, "bertrand", prices = c(4, 5, 6, 7), ownerPre = LETTERS[1:4],
                 labels = LETTERS[1:4], insideSize = 100, parameters = pars,
                 nests = c("N1", "N1", "N2", "N2"))
  improved <- simulate(fit, counterfactual(quality = c(A = .1)))
  improved@pricePost <- improved@pricePre
  price <- fit@model
  price@pricePost <- price@pricePre
  s <- price@slopes
  price@pricePost[1] <- if (demand == "ces_nests")
    price@pricePre[1] * 1.1^(1 / (1 - s$sigma[1])) else
    price@pricePre[1] + s$sigma[1] * log1p(.1) / s$alpha
  near(CV(improved), CV(price))
  stopifnot(CV(improved) < 0)
  # Split the price-equivalent path at the intermediate price vector.
  step <- price
  step@pricePost[2] <- step@pricePost[2] * 1.05
  both <- CV(step)
  step@pricePre <- price@pricePost
  scale <- if (demand == "ces_nests") 1 + CV(price) / price@mktSize else 1
  near(both, CV(price) + scale * CV(step))
  attr(improved, "antitrust_meanval_pre") <- improved@slopes$meanval
  near(CV(improved), 0)
}

# Heterogeneous price slopes require a different equivalent price per draw.
blp <- specify("blp", "bertrand", prices = c(2, 2.2, 2.5), ownerPre = 1:3,
  insideSize = 100, parameters = list(alpha = -1.5, sigma = .2, draws = c(-1, 1),
    drawWeights = c(.25, .75), meanval = c(.2, .1, -.1)))@model
blp@slopes$sigmaNest <- .7
blp@pricePost <- blp@pricePre
before <- blp@slopes$meanval
attr(blp, "antitrust_meanval_pre") <- before
blp@slopes$meanval[1] <- before[1] + .7 * log1p(.1)
expected <- vapply(blp@slopes$alphas, function(a) {
  inclusive <- function(p) log1p(sum(exp((before + a * (p - blp@priceOutside)) / .7))^.7)
  p <- blp@pricePre
  (inclusive(p + c(.7 * log1p(.1) / a, 0, 0)) - inclusive(p)) / a
}, numeric(1))
near(CV(blp), blp@mktSize * sum(c(.25, .75) * expected))
blp@slopes$meanval <- before
attr(blp, "antitrust_subset_pre") <- c(TRUE, TRUE, FALSE)
blp@subset <- rep(TRUE, 3)
gain <- CV(blp)
stopifnot(gain < 0)
attr(blp, "antitrust_subset_pre") <- rep(TRUE, 3)
blp@subset <- c(TRUE, TRUE, FALSE)
near(CV(blp), -gain)
message("Welfare checks passed")

# Recover the inverse Jacobian from finite differences of direct demand.
# CES quantities are in units of a fixed expenditure budget of one.
p <- c(4, 5, 6)
shares <- c(.15, .20, .25)
exposure <- c(.35, .35, .25)
for (family in c("logit", "ces")) {
  logit <- family == "logit"
  margins <- if (logit) (1 + exposure / .4) / (1.6 * p) else
    1 / 3 + 2 * exposure / (3 * (.6 + 3 * .4))
  fit <- calibrate(family, "cournot", prices = p, shares = shares,
                   margins = margins, ownerPre = c("A", "A", "B"), insideSize = 100)
  obj <- fit@model
  s <- as.numeric(calcShares(fit, revenue = !logit))
  slope <- if (logit) obj@slopes$alpha else 1 - obj@slopes$gamma
  demand <- function(price) {
    w <- s * if (logit) exp(slope * (price - p)) else (price / p)^slope
    share <- w / (1 - sum(s) + sum(w))
    if (logit) share else share / price
  }
  q <- demand(p)
  J <- apply(diag(3) * 1e-5, 2, function(d) (demand(p + d) - demand(p - d)) / 2e-5)
  K <- solve(J)
  b <- if (logit) -slope else 1 - slope
  c0 <- -slope
  v <- c(.3, -.4, .2)
  u <- -(v + c0 * sum(s * v) / (b - c0 * sum(s))) / b
  near(drop(K %*% (q * v)), if (logit) u else p * u)
  # Asymmetric ownership detects reversal of the stake matrix.
  obj@ownerPre[1, 3] <- .3
  near(calcMargins(obj, level = TRUE), drop(-(obj@ownerPre * t(K)) %*% q))
}
# A nonsymmetric affine inverse system distinguishes price rows from
# quantity columns, unlike the symmetric Logit and CES Jacobians above.
K <- matrix(c(-3, -.4, -.2, -2), 2)
a <- c(1, .6)
q <- c(2, 3)
m <- c(1, 2)
portfolio <- function(t) {
  move <- c(t, 0)
  sum(a * (q + move) * (m + drop(K %*% move)))
}
slope <- (portfolio(1e-5) - portfolio(-1e-5)) / 2e-5
near(slope, m[1] + sum(K[, 1] * a * q))
stopifnot(abs(slope - m[1] - sum(K[1, ] * a * q)) > .1)
message("Cournot checks passed")

# Compare vertical's pointwise certificate with a dense solve. The first
# row sum exceeds one, so a unit-weight contraction test would reject it.
clear <- function(H, y) {
  ix <- which(H != 0, arr.ind = TRUE)
  b <- list(products = seq_along(y), i = ix[, 1], j = ix[, 2],
            inside = seq_len(nrow(ix)), label = "trial", uniform = NA_real_)
  vertical:::.sc_block_system(b, H[ix], y)
}
H <- matrix(c(.1, 1.2, .2, .1), 2, byrow = TRUE)
for (M in list(H, t(H), matrix(.999, 1))) {
  B <- diag(nrow(M)) - M
  r <- solve(B, rep(1, nrow(M)))
  stopifnot(all(r > 0), all(M %*% r < r))
  for (k in seq_len(nrow(M))) {
    y <- diag(nrow(M))[, k]
    out <- clear(M, y)
    near(out$q, solve(B, y))
    stopifnot(all(out$q >= 0), out$diagnostics$margin > 0)
  }
}
for (h in c(1, 1.01)) {
  err <- tryCatch(clear(matrix(h, 1), 1), error = identity)
  stopifnot(inherits(err, "error"), grepl("Nonproductive", conditionMessage(err)))
}
message("Circular clearing checks passed")
