# Single-market Bertrand and Cournot debt pilot. Run with Rscript debt-pilot.R.
suppressPackageStartupMessages({
    library(financial)
    library(RTMB)
})
# Gauss-Legendre quadrature on [0,1].
N <- 48L
i <- seq_len(N - 1L)
L <- matrix(0, N, N)
L[cbind(i, i + 1L)] <- i / sqrt(4 * i^2 - 1)
rule <- eigen(L + t(L), symmetric = TRUE)
nodes <- (1 + rule$values) / 2
weights <- rule$vectors[1, ]^2

# Outside odds z = U/(1-U) at the fixed baseline inside index of one.
# Each market returns profit = intercept + loading * factor(z) by product.
# odds(t) inverts the decreasing factor at the firm's break-even value.
bertrand <- function(model, p, cost, a, base, shares, budget) {
    w <- model$weights(shares, p, base, a)
    total <- sum(w)
    list(intercept = 0 * p, loading = budget * w * model$margin(p, cost),
         factor = function(z) 1 / (total + z),
         odds = function(t) 1 / t - total, prices = function() p,
         all_solvent = TRUE)
}

# Quantities are committed before U. For Logit the shock shifts all
# inverse prices by the same amount. For CES it rescales them together.
logit_inverse <- function(q, cost, a, base, s, M) {
    p0 <- base + log(q / ((M - sum(q)) * s)) / a
    list(intercept = q * (p0 - cost), loading = q,
         factor = function(z) log(z) / a,
         odds = function(t) exp(a * t),
         prices = function() p0 + (digamma(2) - digamma(3)) / a,
         all_solvent = FALSE)
}

ces_inverse <- function(q, cost, a, base, s, M) {
    unit <- (s * base^(a - 1) / q)^(1 / a)
    h <- sum(q * unit)
    # Clear the expenditure constraint z*t^a + h*t = M. Twice the
    # harmonic combination of the two upper bounds starts above the root.
    factor <- function(z) {
        t <- 2 / (h / M + (z / M)^(1 / a))
        for (k in 1:12)
            t <- t - (z * t^a + h * t - M) / (a * z * t^(a - 1) + h)
        t
    }
    list(intercept = -q * cost, loading = q * unit, factor = factor,
         odds = function(t) (M - h * t) / t^a,
         prices = function() unit * sum(weights * 12 * nodes * (1 - nodes)^2 *
                                            factor(nodes / (1 - nodes))),
         all_solvent = FALSE)
}

cournot <- function(model, q, cost, a, base, shares, budget) {
    if (!is.function(model$inverse)) stop("Cournot requires inverse demand")
    model$inverse(q, cost, a, base, shares, budget)
}

# A quantity commitment can lose money even with zero debt.
portfolio <- function(state, j, D) {
    fixed <- sum(state$intercept[j]) - D
    exposure <- sum(state$loading[j])
    upper <- if (state$all_solvent && D == 0) 1 else {
        z <- state$odds(-fixed / exposure)
        z / (1 + z)
    }
    list(upper = upper, fixed = fixed, exposure = exposure)
}

game <- function(owners, start, model, base, shares, budget, debt, market) {
    firms <- unique(owners)
    rows <- match(owners, firms)
    state_at <- function(x) market(model, x[1:3], x[4:6], x[7], base, shares, budget)
    value <- function(x, rule = list(t = nodes, w = weights)) {
        state <- state_at(x)
        equity <- lapply(firms, function(f) {
            j <- owners == f
            b <- portfolio(state, j, sum(debt[j]))
            # Square the nodes to resolve the Logit logarithm at zero.
            u <- b$upper * rule$t^2
            mass <- rule$w * 2 * b$upper * rule$t * 12 * u * (1 - u)^2
            sum(mass * (b$fixed + b$exposure * state$factor(u / (1 - u))))
        })
        do.call(c, equity)
    }
    payoff <- function(x) value(x)
    check <- function(x) {
        stopifnot(all(x[1:6] > 0), model$valid(x[7]))
        state <- state_at(x)
        for (f in firms) {
            j <- owners == f
            b <- portfolio(state, j, sum(debt[j]))
            stopifnot(b$exposure > 0, b$upper > 0, b$upper <= 1)
        }
    }
    check(start)
    gradient <- MakeTape(payoff, start)$jacfun()
    pick <- rows + length(firms) * (0:2)
    foc <- function(x, derivative = FALSE) {
        check(x)
        if (derivative) gradient$jacobian(x)[pick, , drop = FALSE]
        else as.vector(gradient(x))[pick]
    }
    attr(foc, "value") <- value
    attr(foc, "state") <- state_at
    foc
}

# Demand supplies the normalized weights and conversion to operating profit.
models <- list(
    ces = list(parameters = list(gamma = 4, meanval = c(1, 1.2, 1.3)),
        inverse = ces_inverse, revenue = TRUE, initial = 3, valid = function(a) a > 1,
        weights = function(s, p, base, a) s * (p / base)^(1 - a),
        margin = function(p, cost) 1 - cost / p),
    logit = list(parameters = list(alpha = -1, meanval = c(0, .2, .4)),
        inverse = logit_inverse, revenue = FALSE, initial = -.8, valid = function(a) a < 0,
        weights = function(s, p, base, a) s * exp(a * (p - base)),
        margin = function(p, cost) p - cost)
)

# Independently refine quadrature and vary a firm's products together
# holding competitors fixed. Check all eight games on both sides of the deal.
verify <- function(foc, x, own) {
    i <- seq_len(95L)
    L <- matrix(0, 96, 96)
    L[cbind(i, i + 1L)] <- i / sqrt(4 * i^2 - 1)
    ev <- eigen(L + t(L), symmetric = TRUE)
    fine <- list(t = (1 + ev$values) / 2, w = ev$vectors[1, ]^2)
    value <- attr(foc, "value")
    H <- foc(x, TRUE)
    largest <- -Inf
    gain <- 0
    change <- max(abs(value(x) - value(x, fine)))
    firms <- unique(own)
    for (k in seq_along(firms)) {
        j <- which(own == firms[k])
        block <- H[j, j, drop = FALSE]
        stopifnot(max(abs(block - t(block))) < 1e-8)
        largest <- max(largest, eigen(block, symmetric = TRUE)$values)
        offsets <- as.matrix(expand.grid(rep(list(c(-.05, -.01, 0, .01, .05)), length(j))))
        equity <- function(delta) {
            z <- x
            z[j] <- x[j] * (1 + delta)
            value(z, fine)[k]
        }
        gain <- max(gain, apply(offsets, 1, equity) - equity(0))
    }
    cat("max own eigenvalue", largest, "gain", gain, "quadrature change", change, "\n")
    stopifnot(largest < 0, gain < 1e-9, change < 1e-8, max(abs(foc(x))) < 1e-9)
}

pilot <- function(demand, debt, conduct) {
    market <- switch(conduct, bertrand = bertrand, cournot = cournot)
    model <- models[[demand]]
    # The package supplies the synthetic observations and comparison values only.
    spec <- financial::model_spec("debt", demand, conduct)
    owner <- LETTERS[1:3]
    merged <- c("A", "A", "C")
    budget <- 10
    truth <- antitrust::specify_model(spec,
        parameters = c(model$parameters, list(shareOutParm = c(2, 3))),
        prices = c(5, 5.3, 5.5), mcPre = c(3, 3.2, 3.3), ownerPre = owner,
        productID = letters[1:3], debtPre = debt, mktSize = budget)
    base <- unname(calcPrices(truth))
    shares <- unname(calcShares(truth, revenue = model$revenue, insideOnly = TRUE))
    solve_system <- function(start, fn, J) {
        fit <- nleqslv::nleqslv(start, fn, jac = J, method = "Newton",
                               control = list(ftol = 1e-11, xtol = 1e-12))
        stopifnot(max(abs(fn(fit$x))) < 1e-9)
        fit$x
    }
    make_game <- function(own, x) game(own, x, model, base, shares, budget, debt, market)

    reference <- antitrust::simulate(truth, ownerPost = merged)
    data <- financial_results(reference)
    benchmark <- calcPrices(reference, FALSE)
    quantity <- conduct == "cournot"
    start <- if (quantity) .6 * budget * shares / (if (model$revenue) base else 1) else base
    simulate_actions <- function(theta, own) {
        after <- make_game(own, c(start, theta))
        solve_system(start, function(p) after(c(p, theta)),
                     function(p) after(c(p, theta), TRUE)[, 1:3])
    }
    known <- c(3, 3.2, 3.3, model$parameters[[1]])
    cat(demand, conduct, "debt", sum(debt), "\n")
    for (stage in c("pre", "post")) {
        own <- if (stage == "pre") owner else merged
        action <- simulate_actions(known, own)
        x <- c(action, known)
        foc <- make_game(own, x)
        verify(foc, x, own)
        state <- attr(foc, "state")(x)
        p <- state$prices()
        err <- max(abs(p - data$prices[[stage]]))
        cat(stage, "prices", format(p), "error", err, "\n")
        stopifnot(err < 1e-6)
        # Realized sales include all states, even when equity is zero.
        q <- if (quantity) action else {
            w <- model$weights(shares, p, base, known[4])
            budget * w * sum(weights * 12 * nodes * (1 - nodes)^2 *
                state$factor(nodes / (1 - nodes))) / (if (model$revenue) p else 1)
        }
        risk <- data$uncertainty_delta[[paste0("default_prob_", stage)]]
        risk_error <- vapply(unique(own), function(f) {
            j <- own == f
            u <- portfolio(state, j, sum(debt[j]))$upper
            abs(pbeta(u, 2, 3, lower.tail = FALSE) - risk[[f]])
        }, numeric(1))
        qe <- max(abs(q - data$quantities[[stage]]))
        cat("quantities", format(q), "error", qe, "risk error", max(risk_error), "\n")
        stopifnot(qe < 1e-6, max(risk_error) < 1e-6)
    }

    # Inverse calibration uses observed decisions and the first margin.
    decision <- if (quantity) data$quantities$pre else base
    observed <- unname(calcMargins(truth))[1]

    # Three FOCs and one margin identify three costs and the slope locally.
    initial <- c(base * .65, model$initial)
    before <- make_game(owner, c(decision, initial))
    residual <- function(theta) c(before(c(decision, theta)), 1 - theta[1] / base[1] - observed)
    jac <- function(theta) rbind(before(c(decision, theta), TRUE)[, 4:7],
                                c(-1 / base[1], 0, 0, 0))
    theta <- solve_system(initial, residual, jac)
    rank <- function(A) qr(A, tol = 1e-8)$rank
    ranks <- c(no_margin = rank(jac(theta)[1:3, ]), one_margin = rank(jac(theta)))
    stopifnot(all(ranks == c(3, 4)))

    y <- simulate_actions(theta, merged)
    calibrated <- make_game(merged, c(y, theta))
    post <- attr(calibrated, "state")(c(y, theta))$prices()
    errors <- c(slope = abs(theta[4] - model$parameters[[1]]), costs = max(abs(theta[1:3] - calcMC(truth))),
                prices = max(abs(post - benchmark)))
    cat("calibration errors", errors, "\n")
    stopifnot(max(errors) < 1e-6)
}

for (conduct in c("bertrand", "cournot")) for (demand in names(models)) {
    pilot(demand, numeric(3), conduct)
    pilot(demand, c(.1, .2, .1), conduct)
}
