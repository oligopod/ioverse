source("s4-engine.R")
source("nested-logit.R")
source("bargaining.R")
market <- function(base, s, demand = new("ADLogit")) {
    new("ADGame", demand = demand, supply = new("ADSupply",
        conduct = new("ADBertrand"), owners = LETTERS[seq_along(s)],
        finance = new("ADNoDebt")), base = base, shares = s, budget = 10)
}
fails <- function(expr) inherits(try(force(expr), silent = TRUE), "try-error")

# The tiny derivative at a nearly zero quantity is not a best response.
g <- market(c(4, 3), c(.1, .9))
theta <- c(cost1 = 1, cost2 = 1, alpha = -1)
o <- play(g, theta)
stopifnot(max(abs(o$prices - c(2.340045, 2.908289))) < 1e-6,
          fails(verify(o$foc, c(32.956016, 3.401232, theta), 1:2)))
for (j in 1:2) {
    profit <- function(p) {
        w <- g@shares * exp(g@base - replace(o$prices, j, p))
        integrate(function(u) 10 * w[j] * (p - 1) * dbeta(u, 2, 3) /
            (sum(w) + u / (1 - u)), 0, 1)$value
    }
    best <- optimize(profit, c(1, 40), maximum = TRUE, tol = 1e-10)
    stopifnot(abs(best$maximum - o$prices[j]) < 1e-6)
}
print(o$verification)

# Price observations differ from the outside normalization.
g <- market(c(3, 3), c(.5, .5))
p <- play(g, theta)$prices
m <- c(1 - 1 / p[1], NA)
fit <- calibration(g, p, theta, names(theta), m)$fit()
stopifnot(max(abs(fit - theta)) < 1e-8,
          fails(calibration(g, p, theta, names(theta), m, g@base)))
partial <- calibration(g, p, theta, c("cost2", "alpha"), c(NA_real_, NA_real_))
stopifnot(partial$diagnostics(rev(partial$fit()))$residual < 1e-9)
g@supply@conduct <- new("ADCournot")
q <- play(g, theta)
stopifnot(fails(calibration(g, q$action, theta, names(theta), m)))
m[1] <- 1 - 1 / q$prices[1]
stopifnot(max(abs(calibration(g, q$action, theta, names(theta), m,
    observed_prices = q$prices)$fit() - theta)) < 1e-8)

# High elasticity used to imply expenditure of 42.915 against a budget of 10.
for (a in c(1.1, 4, 20, 50)) {
    z <- c(1e-5, 1, 1e5)
    t <- ces_inverse(.1, 1, a, 1, 1, 10)$factor(z)
    stopifnot(max(abs(z*t^a + .1*10^(1/a)*t - 10)) < 1e-8)
}

# Symmetry removes rank. Near symmetry restores rank but leaves a weak direction.
for (e in c(0, .001)) {
    g <- market(rep(5, 4), c(.25 + e, .25 - e, .25, .25),
                new("ADNestedLogit", nest = c("x", "x", "y", "y")))
    init <- setNames(c(rep(4, 4), -1, .65), schema(g))
    truth <- calibration(g, g@base, init, schema(g)[1:4], rep(NA_real_, 4))$fit()
    obs <- c(1 - truth[1]/5, NA, 1 - truth[3]/5, NA)
    cal <- function(delta) calibration(g, g@base, truth, schema(g),
        obs + c(delta, 0, 0, 0))
    d <- cal(0)$diagnostics(truth)
    stopifnot(d$weak)
    if (!e) {
        stopifnot(d$rank == 5, fails(cal(0)$fit()))
    } else {
        stopifnot(d$rank == 6, d$condition > 2e4)
        deal <- g
        deal@supply@owners <- c("A", "A", "C", "D")
        warned <- FALSE
        estimate <- function(delta) withCallingHandlers(cal(delta)$fit(),
            warning = function(w) {
                if (grepl("Ill-conditioned", conditionMessage(w))) {
                    warned <<- TRUE
                    invokeRestart("muffleWarning")
                }
            })
        effect <- vapply(c(-1e-4, 0, 1e-4), function(delta)
            100 * (play(deal, estimate(delta))$prices[1]/5 - 1), numeric(1))
        print(effect)
        stopifnot(warned, max(abs(effect - c(4.498, 8.592, 15.213))) < .001)
        fd <- (estimate(1e-7) - estimate(-1e-7)) * 500
        stopifnot(max(abs(fd - d$change_per_bp[, 1])) < 1e-5)
    }
}

# Change the law and the claimant separately. With full recourse a fixed
# payment subtracts a constant from profits and cannot change best responses.
g <- market(c(3, 3), c(.5, .5))
g@shock <- new("ADBeta", shape = c(3, 4))
alt <- play(g, theta)
stopifnot(max(abs(alt$prices - p)) > 1e-4)
g@supply@claim <- new("ADFullRecourse")
g@supply@finance <- new("ADDebt", amount = c(1, 1.2))
full <- play(g, theta)
stopifnot(max(abs(alt$prices - full$prices)) < 1e-8)
g@supply@claim <- new("ADLimited")
stopifnot(max(abs(play(g, theta)$prices - full$prices)) > 1e-6)
g@supply@claim <- new("ADFullRecourse")
for (conduct in list(new("ADBertrand"), new("ADNash"))) {
    g@supply@conduct <- conduct
    g@supply@finance <- new("ADNoDebt")
    zero <- play(g, theta)
    g@supply@finance <- new("ADDebt", amount = c(100, 100))
    high <- play(g, theta)
    stopifnot(all(high$risk == 1), max(abs(high$prices - zero$prices)) < 1e-8)
}

# The original Newton start left the positive-gain region for this merger.
g <- market(c(5, 5.3, 5.5), c(.24, .43, .33),
            new("ADNestedLogit", nest = c("x", "x", "y")))
g@supply <- new("ADSupply", owners = c("A", "A", "C"), conduct = new("ADNash"),
                finance = new("ADDebt", amount = c(.1, .2, .1)))
out <- play(g, c(cost1 = 3, cost2 = 3.2, cost3 = 3.3, alpha = -1, lambda = .65))
stopifnot(out$verification["gain"] < 1e-9, out$verification["curvature"] < 0)
cat("Hardening regressions passed\n")
