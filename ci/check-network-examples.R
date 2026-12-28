# Run from the repository root. See lean/Coordination.md and lean/Network.md.
near <- function(x, y, tol = 1e-8) {
  stopifnot(length(x) > 0, length(x) == length(y), all(is.finite(c(x, y))),
            max(abs(x - y)) < tol)
}

# Dollar margins at observed prices, with and without a common price slope.
local({
  p <- c(10, 10, 10, 10)
  s <- c(.04, .06, .25, .25)
  owner <- c("A", "A", "B", "C")
  margins <- function(conduct, alpha, firms = owner, observed = rep(NA_real_, 4)) {
    game <- coordination::core_fringe(prices = p, shares = s, ownerPre = firms,
      corePre = unique(firms), demand = "logit", conduct = conduct,
      alpha = alpha, margins = observed, insideSize = 100)
    p - game@mcPre
  }
  b <- margins("bertrand", 1)
  c1 <- margins("cournot", 1)
  near(b, c(10/9, 10/9, 4/3, 4/3))
  near(c1, c(5/4, 5/4, 13/8, 13/8))
  stopifnot(all(c1 > b))

  # With every inside product held by A, S = 1 - s0 and both markups equal 1/s0.
  for (conduct in c("bertrand", "cournot"))
    near(margins(conduct, 1, rep("A", 4)), rep(2.5, 4))

  # Use only B's observed margin of 4/3 dollars to refit each slope.
  observed <- c(NA, NA, (4/3) / p[3], NA)
  b2 <- margins("bertrand", NULL, observed = observed)
  c2 <- margins("cournot", NULL, observed = observed)
  near(b2, b)
  near(c2, c(40/39, 40/39, 4/3, 4/3))
  stopifnot(c2[1] < b2[1])
  print(data.frame(slope = c("common", "fit to B"), Bertrand_A = c(b[1], b2[1]),
                   Cournot_A = c(c1[1], c2[1])))
})

# One unit of store sales requires .20 mill output and .10 direct ore.
# The mill uses .50 ore per unit. Shift .05 ore per sale through the mill.
local({
  blocks <- list(products = c("ore", "mill", "store"),
    edges = c("ore_mill", "mill_store", "ore_store"),
    input = c(1L, 2L, 1L), output = c(2L, 3L, 3L),
    parts = list(list(products = 3L, outside = 2:3),
                 list(products = 2L, outside = 1L),
                 list(products = 1L, outside = integer())))
  y <- c(0, 0, 10)
  h <- c(.5, .2, .1)
  dh <- c(0, .1, -.05)
  solve_flows <- function(t) vertical:::.sc_clear(blocks, h + t * dh, y,
    dh = matrix(dh), dy = matrix(0, 3, 1))
  base <- solve_flows(0)
  after <- solve_flows(1)
  near(base$q, c(2, 2, 10))
  near(after$q, c(2, 3, 10))
  near(base$x, c(1, 2, 1))
  near(after$x, c(1.5, 3, .5))
  near(base$dq[, 1], after$q - base$q)
  near(base$dx[, 1], after$x - base$x)
  print(cbind(original = base$x, rerouted = after$x, change = base$dx[, 1]))
})

# Two sectors each require a units of the other per unit produced.
# Solve q1 = 1 + a*q2 and q2 = a*q1 by substitution, then check the solver.
local({
  blocks <- list(products = c("one", "two"), edges = c("one_two", "two_one"),
    input = 1:2, output = 2:1,
    parts = list(list(products = 1:2, i = 1:2, j = 2:1, inside = 1:2,
                      outside = integer(), label = "pair", uniform = NA_real_)))
  check <- function(a) {
    result <- vertical:::.sc_clear(blocks, rep(a, 2), c(1, 0),
      dh = matrix(1, 2, 1), dy = matrix(0, 2, 1))
    near(result$q, c(1, a) / (1 - a^2))
    near(result$dq[, 1], c(2*a, 1 + a^2) / (1 - a^2)^2)
    near(result$diagnostics$margin, 1 - a)
    near(result$diagnostics$amplification, 1 / (1 - a))
    data.frame(requirement = a, margin = result$diagnostics$margin,
               total_output = sum(result$q), slope = sum(result$dq))
  }
  print(do.call(rbind, lapply(c(.5, .9, .99), check)))
})
