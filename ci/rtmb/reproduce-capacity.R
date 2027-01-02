suppressPackageStartupMessages({
  library(antitrust)
  library(RTMB)
})
# Uniform-retention example from test-capacity-margins.R
x <- c(2, 2.2, 2.5, 2.3)
s <- c(0.25, 0.2, 0.15, 0.1)
u <- x + log(s/(1 - sum(s)))
r0 <- rep(1, 4)
r <- rep(1, 4)
k <- c(15, Inf, 22, Inf)
fit <- suppressWarnings(specify("logit_cap", "bertrand", prices = x, parameters = list(alpha = -1,
  meanval = u, mktSize = 100), insideSize = 70, capacities = c(25, 25, 20, 15), margins = c(0.7,
  NA, NA, NA), ownerPre = letters[1:4], revenueRetentionPre = r0))
o <- simulate(fit, c("a", "a", "c", "d"), capacitiesPost = k, mcDelta = rep(0, 4), revenueRetentionPost = r)
p <- o@pricePost
cst <- o@mcPost * r
Q <- function(z) {
  w <- exp(u - z)
  100 * w/(1 + sum(w))
}
profits <- function(z) as.vector(o@ownerPost %*% ((r * z - cst) * Q(z)))
g <- diag(MakeTape(profits, p)$jacobian(p))
D <- MakeTape(Q, p)$jacobian(p)
lambda <- g[1]/D[1, 1]
print(p)
print(Q(p))
print(g)
print(g[2] - lambda * D[1, 2])
print(checkEquilibrium(o))
stopifnot(abs(Q(p)[1] - 15) < 1e-6, lambda > 0, abs(g[2] - lambda * D[1, 2]) < 1e-6,
          max(abs(g[3:4])) < 1e-6, !any(checkEquilibrium(o)$status == "fail"))
# Set the first seller price to fill capacity exactly given sibling price.
for (h in c(0, -0.01, -0.05, 0.01, 0.05)) {
  z <- p
  z[2] <- z[2] + h
  z[1] <- u[1] - log(15/85 * (1 + sum(exp(u[-1] - z[-1]))))
  stopifnot(abs(Q(z)[1] - 15) < 1e-8, profits(z)[1] <= profits(p)[1] + 1e-6)
  print(c(h = h, q = Q(z), profit = profits(z)[1], gain = profits(z)[1] - profits(p)[1]))
}
