# Run at repository root with antitrust installed.
library(antitrust)
near <- function(x, y, tol = 1e-7) {
  stopifnot(length(x) > 0L, length(x) == length(y),
            identical(dim(x), dim(y)), all(is.finite(c(x, y))),
            max(abs(x - y)) < tol)
}
jacobian <- function(f, p, h = 1e-5) {
  apply(h * diag(length(p)), 2L, function(d) (f(p + d) - f(p - d)) / (2 * h))
}

# Physical shares, including the outside option, remain defined through zero.
r <- c(.2, .1, .3)
s <- c(.405, .315, .18)
a <- .8
fit <- specify("logit", "bertrand", prices = r, ownerPre = c("A", "B", "C"),
  output = FALSE, priceOutside = 1, insideSize = 90, baseline = "observed",
  parameters = list(alpha = a, meanval = log(s / .1) - a * (r - 1)))
merged <- simulate(fit, counterfactual(ownership = c("A", "A", "C")))
rate <- calcPrices(merged, pre = FALSE)
stopifnot(all(rate[1:2] < 0), rate[3] > 0)
mass <- 90 / sum(s)
near(merged@mktSize, mass)
raw <- function(p) s * exp(a * (p - r))
scale_at <- function(p) .1 + sum(raw(p))
supply <- function(p) raw(p) / scale_at(p)
near(CV(merged), -mass * log(scale_at(rate)) / a)
stopifnot(CV(merged) > 0)
# Check value recovery, stationarity, and the exact affine change in profit.
value <- r + 1 / (a * (1 - s))
for (p in list(rate, c(0, -1, .5))) {
  obj <- merged
  obj@pricePost <- p
  q <- supply(p)
  J <- jacobian(supply, p)
  w <- obj@ownerPost
  markdown <- calcMargins(obj, pre = FALSE, level = TRUE)
  near(calcShares(obj, pre = FALSE, revenue = FALSE), q)
  near(markdown, 1 / (a * (1 - drop(w %*% q))))
  near(drop((w * t(J)) %*% markdown), q)
  if (identical(p, rate)) near(markdown + p, value, 1e-5)
  for (j in seq_along(p)) {
    profit <- function(t) {
      m <- value - p
      m[j] <- m[j] - t
      sum(w[j, ] * m * (q + t * J[, j]))
    }
    t <- -.15
    linear <- sum(w[j, ] * (value - p) * J[, j]) - q[j]
    near(profit(t) - profit(0), t * linear - t^2 * J[j, j])
  }
}
message(sprintf("Input rates %s, supplier compensation %.6f",
                paste(round(rate, 6), collapse = ", "), CV(merged)))

# The same three solved changes for both output models. Price movements
# come from simulate(), while the reference values use the primitives below.
changes <- add_step(add_step(counterfactual(ownership = c("A", "A", "C")),
                             costs = c(Prod2 = -.2)), costs = c(Prod3 = -.1))
p0 <- c(2, 2.2, 2.5)
w <- c(.25, .75)
alpha <- c(-1.7, -1.3)
v <- c(.2, .1, -.1)
fit <- specify("blp", "bertrand", prices = p0, ownerPre = 1:3, insideSize = 100,
  parameters = list(alpha = -1.5, sigma = .2, draws = c(-1, 1),
                    drawWeights = w, meanval = v))
weights <- function(p) exp(v + outer(p, alpha))
denom <- function(p) 1 + colSums(weights(p))
shares <- function(p) drop(sweep(weights(p), 2, denom(p), "/") %*% w)
M <- 100 / sum(shares(p0))
near(fit@model@mktSize, M)
path <- simulate(fit, changes)
prices <- calcPrices(path)
near(prices[, 1], p0)
for (i in 1:3) {
  p <- prices[, i]
  leg <- result_at(path, i)
  near(calcShares(leg, pre = TRUE), shares(p))
  near(elast(leg, pre = TRUE, partial = TRUE), jacobian(shares, p))
}
delta <- function(p) log(denom(p)) - log(denom(p0))
endpoint <- function(p) M * sum(w * delta(p) / alpha)
near(CV(path), diff(apply(prices, 2, endpoint)))
last <- prices[, 4]
near(sum(CV(path)), endpoint(last))
common <- sum(w * alpha)
shortcut <- M * sum(w * delta(last)) / common
near(sum(CV(path)) - shortcut, M * sum(w * delta(last) * (1 / alpha - 1 / common)))
stopifnot(abs(shortcut - endpoint(last)) > 1e-3)
message(sprintf("BLP path %.6f, mean-slope shortcut %.6f", sum(CV(path)), shortcut))

# The package reports step amounts at its own expenditure. Rebase each
# before adding. Unit cost at gamma = 2 includes the outside good at 1.
p0 <- c(4, 5, 6)
fit <- specify("ces", "bertrand", prices = p0, ownerPre = 1:3, insideSize = 100,
  parameters = list(gamma = 2, alpha = .6, meanval = c(2, 2, 3)))
path <- simulate(fit, changes)
prices <- calcPrices(path)
near(prices[, 1], p0)
index <- apply(prices, 2, function(p) 1 / (1 + sum(c(2, 2, 3) / p)))
budget <- vapply(path@results, function(leg) leg@mktSize, numeric(1))
near(budget, rep(160, 3))
steps <- CV(path)
near(steps, budget * (index[2:4] / index[1:3] - 1))
required <- budget[1] * cumprod(1 + steps / budget)
near(required, budget[1] * index[2:4] / index[1])
rebased <- required[3] - budget[1]
near(rebased, sum(steps * index[1:3] / index[1]))
stopifnot(abs(rebased - sum(steps)) > 1e-3)
message(sprintf("CES rebased %.6f, raw sum %.6f", rebased, sum(steps)))
