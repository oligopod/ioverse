# Cross-check lean/Ioverse/Stackelberg.lean against the public equilibrium solver.
# P = 14 - Q and all pre-change unit costs are 2. A change in the leader's
# cost shifts its output without changing any follower's cost schedule.
library(antitrust)
for (n in c(1L, 2L, 4L, 7L)) {
  q <- c(6, rep(6 / (n + 1), n))
  p <- 14 - sum(q)
  fit <- calibrate("linear", "stackelberg", prices = p, quantities = matrix(q),
                   margins = matrix(1 - 2 / p, n + 1L, 1L),
                   cost = rep("constant", n + 1L), ownerPre = LETTERS[seq_along(q)],
                   isLeaderPre = matrix(seq_along(q) == 1L))
  game <- simulate(fit, counterfactual(costs = c(-.05, rep(0, n))))
  response <- function(result, free) {
    delta <- result@quantityPost[1] - result@quantityPre[1]
    stopifnot(abs(delta) > .01, all(result@quantityPost > 0),
              abs((result@pricePost - result@pricePre) / delta + 1 / (free + 1)) < 1e-5,
              all(checkEquilibrium(result)$status == "pass"))
  }
  response(game, n)
  # Compare two equilibria with the same binding capacity. Free followers
  # now absorb a different proportion of the leader's output change.
  if (n > 1L) {
    cap <- rep(Inf, n + 1L)
    cap[2] <- q[2] / 2
    path <- simulate(fit, add_step(counterfactual(capacity = cap), costs = c(-.05, rep(0, n))))
    bound <- final_result(path)
    stopifnot(abs(bound@quantityPost[2] - cap[2]) < 1e-6, abs(bound@quantityPre[2] - cap[2]) < 1e-6)
    response(bound, n - 1L)
  }
}
cat("Follower response slopes passed for interior and capacity-constrained equilibria.\n")

# A follower uses a single plant for two goods. A change in the leader's
# output in market 1 reallocates capacity and affects the price in market 2.
# Optimize the follower's profit directly on its capacity line. Compare the
# change in leader revenue with the solver's constrained adjoint.
local({
  intercept <- c(14, 16)
  slope <- c(-1, -2)
  capacity <- 3
  leader <- c(3, 1.5)
  response <- function(L) {
    allocation <- function(x) c(x, capacity - x)
    profit <- function(x) {
      q <- allocation(x)
      sum(q * (intercept + slope * (L + q) - 2))
    }
    best <- optimize(profit, c(0, capacity), maximum = TRUE, tol = 1e-10)
    q <- allocation(best$maximum)
    price <- intercept + slope * (L + q)
    marginal <- price + slope * q - 2
    stopifnot(all(q > 0), min(marginal) > 0, abs(diff(marginal)) < 1e-5)
    list(q = q, price = price, revenue = sum(L * price))
  }
  base <- response(leader)
  quantities <- rbind(leader, base$q)
  leaders <- matrix(c(TRUE, FALSE), 2, 2)
  mr <- antitrust:::.plant_mr(quantities, base$price, slope, c(0, 0),
    diag(2), leaders, matrix(TRUE, 2, 2), c(FALSE, TRUE), c(0, 0))
  # The follower's profit is quadratic. A centered difference is exact
  # within this regime up to numerical error in the scalar maximization.
  for (k in 1:2) {
    h <- .05
    up <- response(leader + h * diag(2)[, k])
    down <- response(leader - h * diag(2)[, k])
    numerical <- (up$revenue - down$revenue) / (2 * h)
    stopifnot(abs(numerical - mr[1, k]) < 1e-5,
              abs(mr[1, k] - c(19/3, 22/3)[k]) < 1e-5)
  }
  cat("With shared capacity, marginal revenues are 19/3 and 22/3.\n")
})
