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
