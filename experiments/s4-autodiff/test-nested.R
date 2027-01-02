source("s4-engine.R")
source("verify.R")
source("nested-logit.R")
# Separate oracle for a game absent from financial. Construct mean utilities
# from conditional shares and integrate positive profits by adaptive quadrature.
oracle <- function(g, theta, fit) {
    s <- g@shares
    nests <- g@demand@nest
    groups <- split(seq_along(s), nests)
    a <- unname(theta["alpha"])
    l <- unname(theta["lambda"])
    delta <- numeric(length(s))
    for (j in groups)
        delta[j] <- log(sum(s[j])) + l * log(s[j] / sum(s[j])) - a * g@base[j]
    M <- g@budget
    cour <- is(g@supply@conduct, "ADCournot")
    debt <- if (is(g@supply@finance, "ADDebt")) g@supply@finance@amount else numeric(length(s))
    outside <- function(x, j) {
        if (cour) {
            p <- numeric(length(x))
            for (k in groups)
                p[k] <- (log(sum(x[k]) / (M - sum(x))) +
                         l * log(x[k] / sum(x[k])) - delta[k]) / a
            return(function(y) sum(x[j] * (p[j] - theta[j])) + sum(x[j]) * y / a)
        }
        r <- exp((delta + a * x) / l)
        iv <- vapply(groups, function(k) sum(r[k])^l, numeric(1))
        revenue <- 0
        for (k in groups) {
            keep <- intersect(k, j)
            revenue <- revenue + sum((x[keep] - theta[keep]) * r[keep]) *
                sum(r[k])^(l - 1)
        }
        function(y) M * revenue / (sum(iv) + exp(y))
    }
    errors <- numeric()
    for (f in unique(g@supply@owners)) {
        j <- which(g@supply@owners == f)
        equity <- function(x) {
            profit <- outside(x, j)
            net <- function(y) profit(y) - sum(debt[j])
            cut <- if (net(30) > 0) 30 else uniroot(net, c(-30, 30), tol = 1e-12)$root
            integrate(function(y) net(y) * 12 * plogis(y)^2 * plogis(-y)^3,
                      -30, cut, rel.tol = 1e-11, abs.tol = 1e-12)$value
        }
        errors <- c(errors, numDeriv::grad(equity, fit$action)[j])
    }
    cat("independent gradient", max(abs(errors)), "\n")
    stopifnot(max(abs(errors)) < 1e-7)
}

d <- new("ADNestedLogit", nest = c("x", "x", "y"))
run <- function(conduct, debt) {
    cat(conduct, debt, "\n")
    g <- new("ADGame", demand = d, supply = new("ADSupply", conduct = new(conduct),
        finance = if (debt) new("ADDebt", amount = c(.1, .2, .1)) else new("ADNoDebt"),
        owners = LETTERS[1:3]), shares = c(.24, .43, .33),
        base = c(5, 5.3, 5.5), budget = 10)
    cour <- is(g@supply@conduct, "ADCournot")
    # Normalize the inside index at the baseline expected prices.
    action <- if (cour) g@shares * g@budget * plogis(digamma(3) - digamma(2)) else g@base
    init <- c(cost1 = 3.5, cost2 = 3.6, cost3 = 3.7, alpha = -1, lambda = .65)
    costs <- names(init)[1:3]
    missing <- rep(NA_real_, 3)
    truth <- calibration(g, action, init, costs, missing)$fit()
    post <- g
    post@supply@owners <- c("A", "A", "C")
    for (market in list(g, post)) {
        fit <- play(market, truth)
        verify(fit$foc, fit$x, market@supply@owners)
        if (identical(market, g)) stopifnot(max(abs(fit$action - action)) < 1e-8)
        oracle(market, truth, fit)
        # At lambda = 1 nested demand must collapse to ordinary Logit.
        plain <- market
        plain@demand <- new("ADLogit")
        flat <- play(plain, truth[1:4])
        limit <- play(market, replace(truth, 5, 1))
        for (field in c("prices", "quantities", "risk"))
            stopifnot(max(abs(flat[[field]] - limit[[field]])) < 1e-8)
        print(c(fit$prices, fit$quantities, fit$risk))
    }
    observed <- 1 - truth[1:3] / g@base
    observed[2] <- NA
    cal <- function(start, margins = observed, free = schema(g))
        calibration(g, action, start, free, margins, observed_prices = g@base)
    one <- replace(observed, 3, NA)
    stopifnot(cal(init, missing)$rank(truth) == 3,
              cal(init, one)$rank(truth) == 4, cal(init)$rank(truth) == 5)
    fixed <- cal(replace(init, 4, -.9), one, c(costs, "alpha"))$fit()
    stopifnot(max(abs(fixed - truth)) < 1e-7)
    for (start in list(c(-.9, .55), c(-1.1, .75), c(-1.05, .6))) {
        recovered <- cal(replace(init, 4:5, start))$fit()
        stopifnot(max(abs(recovered - truth)) < 1e-7)
    }
    perturbed <- cal(init, observed + c(.001, 0, 0))$fit()
    cat("parameter changes after +0.1 pp on product 1", perturbed[4:5] - truth[4:5], "\n")
}
for (conduct in c("ADBertrand", "ADCournot")) for (debt in c(FALSE, TRUE))
    run(conduct, debt)
