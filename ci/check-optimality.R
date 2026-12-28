# Test joint deviations against profit reconstructed from the calibration inputs.
library(antitrust)
near <- function(x, y, tol = 1e-5)
  stopifnot(length(x) == length(y), all(is.finite(x)), all(abs(x-y) < tol))

for (ces in c(FALSE, TRUE)) {
  p <- c(2, 2.5, 3)
  s <- if (ces) c(.4, .35, .25) else c(.3, .25, .2)
  m <- if (ces) 1/(3-2*s) else 1/(2*(1-s)*p)
  cost <- p * (1-m)
  fit <- calibrate(if (ces) "ces" else "logit", "bertrand", prices = p,
    shares = s, margins = m, ownerPre = LETTERS[1:3], insideSize = 100)
  game <- simulate(fit, counterfactual(ownership = c("A", "A", "C")))
  prices <- as.numeric(game@pricePost)
  weights <- function(r) if (ces) s*(r/p)^(-2) else s*exp(-2*(r-p))
  margin <- function(r) if (ces) 1-cost/r else r-cost
  w <- weights(prices)
  B <- 1-sum(s)+w[3]
  near(w/(B+sum(w[1:2])), calcShares(game, pre = FALSE, revenue = ces))
  profit <- function(x) {
    r <- c(x, prices[3])
    v <- weights(r)[1:2]
    sum(v*margin(r)[1:2])/(B+sum(v))
  }
  x <- prices[1:2]
  V <- profit(x)
  near(margin(prices)[1:2]-V, rep(if (ces) (1-V)/3 else .5, 2))
  opt <- optim(log(p[1:2]), function(z) -profit(exp(z)), method = "BFGS",
               control = list(reltol = 1e-13))
  stopifnot(opt$convergence == 0)
  near(exp(opt$par), x, 1e-4)
  for (u in c(.5, .95, 1.2, 3)) for (v in c(.6, .9, 1.1, 2)) {
    y <- x*c(u,v)
    r <- c(y, prices[3])
    gap <- (w*(margin(prices)-V)-weights(r)*(margin(r)-V))[1:2]
    stopifnot(all(gap > 0), profit(y) < V)
    near(sum(gap), (V-profit(y))*(B+sum(weights(r)[1:2])))
  }
  message(if (ces) "CES" else "Logit", " best response ", paste(round(x, 6), collapse = ", "),
          ", normalized profit ", round(V, 6))
}

# P = (10,8) - Q. Reallocate a single capacity across both markets.
q <- matrix(rep(c(8/3, 2), each = 2), 2)
p <- c(14/3, 4)
g <- suppressWarnings(cournot(p, q, margins = matrix(rep(1-2/p, each = 2), 2),
    cost = rep("constant", 2), ownerPre = 1:2, ownerPost = 1:2,
    capacitiesPost = c(2, Inf)))
x <- g@quantityPost[1, ]
intercepts <- c(10, 8) - g@quantityPost[2, ]
net <- function(y) sum((intercepts - y - 2)*y)
near(x, c(4/3, 2/3))
near(intercepts - 2*x - 2, c(2, 2))
for (i in 0:20) for (j in 0:(20-i)) {
  y <- c(i,j)/10
  near(net(x)-net(y), sum((x-y)^2) + 2*(2-sum(y)))
  stopifnot(net(y) <= net(x))
}

# P = 14-Q. Both followers remain interior throughout 0 <= L <= 4.
fit <- calibrate("linear", "stackelberg", prices = 4, quantities = matrix(c(6,2,2)),
    margins = matrix(.5,3,1), cost = rep("constant", 3), ownerPre = LETTERS[1:3],
    isLeaderPre = matrix(c(TRUE,FALSE,FALSE)))
game <- simulate(fit, counterfactual(capacity = c(4,Inf,Inf)))
near(game@quantityPost, c(4, 8/3, 8/3))
leader <- function(L) (14 - L - 2*(12-L)/3 - 2)*L
y <- seq(0,4,length.out = 101)
near(leader(4)-leader(y), (4-y)^2/3 + (4/3)*(4-y))
stopifnot(all(leader(y) <= leader(4)))
message("Cournot reallocation and Stackelberg capacity deviations passed")

# Historical local optimum vs. the best of both capacity regimes. Compare
# with a direct maximization on either side of the follower threshold.
fit <- calibrate("linear", "stackelberg", prices = 5, quantities = matrix(c(6,3)),
    margins = matrix(.6,2,1), cost = rep("constant",2), ownerPre = LETTERS[1:2],
    isLeaderPre = matrix(c(TRUE,FALSE)))
game <- simulate(fit, counterfactual(capacity = c(7,3.25)))
profit <- function(L) (12-L-pmin(3.25,(12-L)/2))*L
branches <- lapply(list(c(0,5.5), c(5.5,7)), function(bounds)
  optimize(profit, bounds, maximum = TRUE, tol = 1e-9))
near(vapply(branches, function(b) b$objective, numeric(1)), c(19.140625,18))
if (packageVersion("antitrust") >= "1.0.1.9022") {
  near(game@quantityPost, c(branches[[1]]$maximum, 3.25))
  stopifnot(all(checkEquilibrium(game)$status == "pass"))
  game@quantityPost[] <- c(6,3)
  game@pricePost[] <- 5
  checks <- subset(checkEquilibrium(game), stage == "post")
  stopifnot(identical(checks$check[checks$status == "fail"], "leader_deviation"))
} else {
  near(game@quantityPost, c(branches[[2]]$maximum, 3))
  message("Historical solver reproduced the local optimum")
}
