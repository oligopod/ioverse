# Experimental single-market games. S4 dispatch finishes before tracing.
suppressPackageStartupMessages(library(RTMB))
setClass("ADDemand", contains = "VIRTUAL")
setClass("ADLogit", contains = "ADDemand")
setClass("ADCES", contains = "ADDemand")
setClass("ADConduct", contains = "VIRTUAL")
setClass("ADBertrand", contains = "ADConduct")
setClass("ADCournot", contains = "ADConduct")
setClass("ADFinance", contains = "VIRTUAL")
setClass("ADNoDebt", contains = "ADFinance")
setClass("ADDebt", contains = "ADFinance", slots = c(amount = "numeric"))
setClass("ADSupply", slots = c(conduct = "ADConduct", finance = "ADFinance",
    owners = "character"))
setClass("ADGame", slots = c(demand = "ADDemand", supply = "ADSupply", base = "numeric",
    shares = "numeric", budget = "numeric"), validity = function(object) {
    n <- length(object@base)
    if (!n || length(object@supply@owners) != n || length(object@shares) != n ||
        length(object@budget) != 1L || anyNA(object@supply@owners) || any(!nzchar(object@supply@owners)) ||
        any(!is.finite(c(object@base, object@shares, object@budget))) ||
        min(object@base, object@shares, object@budget) <= 0 ||
        abs(sum(object@shares) - 1) > 1e-8) return("Invalid market or product alignment")
    TRUE
})
# Each method returns a primitive or a function of plain numerical inputs.
setGeneric("parameterNamesAD", function(object) standardGeneric("parameterNamesAD"))
setGeneric("parameterDomain", function(object) standardGeneric("parameterDomain"))
setGeneric("usesRevenue", function(object) standardGeneric("usesRevenue"))
setGeneric("demandWeights", function(object) standardGeneric("demandWeights"))
setGeneric("unitMargin", function(object) standardGeneric("unitMargin"))
setGeneric("inverseDemand", function(object) standardGeneric("inverseDemand"))
setGeneric("objectiveRule", function(object) standardGeneric("objectiveRule"))
setGeneric("buyerSurplus", function(object) standardGeneric("buyerSurplus"))
setGeneric("demandSize", function(object) standardGeneric("demandSize"))
setMethod("demandSize", "ADDemand", function(object) NULL)
setMethod("inverseDemand", "ADDemand", function(object) NULL)
setGeneric("decisionKernel", function(object) standardGeneric("decisionKernel"))
setGeneric("debtAmounts", function(object, n) standardGeneric("debtAmounts"))
setMethod("debtAmounts", "ADNoDebt", function(object, n) numeric(n))
setMethod("debtAmounts", "ADDebt", function(object, n) {
    d <- object@amount
    stopifnot(length(d) == n, all(is.finite(d)), all(d >= 0))
    d
})
setMethod("decisionKernel", "ADBertrand", function(object)
    list(market = bertrand, quantity = FALSE))
setMethod("decisionKernel", "ADCournot", function(object)
    list(market = cournot, quantity = TRUE))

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
    shifted_prices(q, cost, p0, a)
}

shifted_prices <- function(q, cost, p0, a) {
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


setMethod("parameterNamesAD", "ADLogit", function(object) "alpha")
setMethod("parameterDomain", "ADLogit", function(object) function(a) a < 0)
setMethod("usesRevenue", "ADLogit", function(object) FALSE)
setMethod("demandWeights", "ADLogit", function(object)
    function(s, p, base, a, available = 1) available * s * exp(a * (p - base)))
setMethod("unitMargin", "ADLogit", function(object) function(p, cost) p - cost)
setMethod("inverseDemand", "ADLogit", function(object) logit_inverse)
setMethod("parameterNamesAD", "ADCES", function(object) "gamma")
setMethod("parameterDomain", "ADCES", function(object) function(a) a > 1)
setMethod("usesRevenue", "ADCES", function(object) TRUE)
setMethod("demandWeights", "ADCES", function(object)
    function(s, p, base, a, available = 1) available * s * (p / base)^(1 - a))
setMethod("unitMargin", "ADCES", function(object) function(p, cost) 1 - cost / p)
setMethod("inverseDemand", "ADCES", function(object) ces_inverse)

# Indirect utility differences use the same outside draw in both choice sets.
setMethod("buyerSurplus", "ADLogit", function(object)
    function(index, a, M) -M * log(index) / a[1])
setMethod("buyerSurplus", "ADCES", function(object)
    function(index, a, M) M * log(index) / (a[1] - 1))

# Resolve methods once. Only plain functions run on the AD tape.
demandKernel <- function(d) list(parameters = parameterNamesAD(d),
    valid = parameterDomain(d), revenue = usesRevenue(d), size = demandSize(d),
    weights = demandWeights(d), margin = unitMargin(d), inverse = inverseDemand(d))

# Share state integration across objectives. Debt remains due in disagreement.
expectedEquity <- function(state, j, D, rule) {
    b <- portfolio(state, j, D)
    u <- b$upper * rule$t^2
    mass <- rule$w * 2 * b$upper * rule$t * 12 * u * (1 - u)^2
    sum(mass * (b$fixed + b$exposure * state$factor(u / (1 - u))))
}

setMethod("objectiveRule", "ADConduct", function(object) {
    function(g, state_at, debt, par_ix) {
        owners <- g@supply@owners
        firms <- unique(owners)
        value <- function(x, rule = list(t = nodes, w = weights)) {
            state <- state_at(x)
            do.call(c, lapply(firms, function(f) {
                j <- owners == f
                expectedEquity(state, j, sum(debt[j]), rule)
            }))
        }
        list(rows = match(owners, firms), value = value)
    }
})

# The single source of truth for tape columns and calibration names.
schema <- function(g) {
    validObject(g)
    m <- demandKernel(g@demand)
    n <- length(g@supply@owners)
    if (!is.null(m$size)) stopifnot(m$size == n)
    keys <- c(paste0("cost", seq_len(n)), m$parameters)
    stopifnot(!anyDuplicated(keys))
    keys
}

compile_game <- function(g, start) {
    keys <- schema(g)
    model <- demandKernel(g@demand)
    market <- decisionKernel(g@supply@conduct)$market
    owners <- g@supply@owners
    n <- length(owners)
    debt <- debtAmounts(g@supply@finance, n)
    ix <- seq_len(n)
    par_ix <- 2*n + seq_along(model$parameters)
    state_at <- function(x) market(model, x[ix], x[n + ix], x[par_ix],
                                   g@base, g@shares, g@budget)
    firms <- unique(owners)
    objective <- objectiveRule(g@supply@conduct)(g, state_at, debt, par_ix)
    value <- objective$value
    payoff <- function(x) value(x)
    check <- function(x) {
        stopifnot(length(x) == n + length(keys), all(is.finite(x)),
                  all(x[seq_len(2*n)] > 0), model$valid(x[par_ix]))
        state <- state_at(x)
        if (!is.null(objective$check)) objective$check(x)
        for (f in firms) {
            j <- owners == f
            b <- portfolio(state, j, sum(debt[j]))
            stopifnot(b$exposure > 0, b$upper > 0, b$upper <= 1)
        }
    }
    check(start)
    gradient <- MakeTape(payoff, start)$jacfun()
    pick <- objective$rows + max(objective$rows) * (ix - 1L)
    foc <- function(x, derivative = FALSE) {
        check(x)
        if (derivative) gradient$jacobian(x)[pick, , drop = FALSE]
        else as.vector(gradient(x))[pick]
    }
    attr(foc, "value") <- value
    attr(foc, "state") <- state_at
    foc
}


solve_system <- function(start, fn, J) {
    fit <- nleqslv::nleqslv(start, fn, jac = J, method = "Newton",
                            control = list(ftol = 1e-11, xtol = 1e-12))
    stopifnot(max(abs(fn(fit$x))) < 1e-9)
    fit$x
}

ordered_parameters <- function(g, theta) {
    keys <- schema(g)
    stopifnot(!anyDuplicated(names(theta)), setequal(keys, names(theta)))
    unname(theta[keys])
}

play <- function(g, theta) {
    model <- demandKernel(g@demand)
    quantity <- decisionKernel(g@supply@conduct)$quantity
    theta <- ordered_parameters(g, theta)
    start <- if (quantity) .6 * g@budget * g@shares /
        (if (model$revenue) g@base else 1) else g@base
    ix <- seq_along(start)
    foc <- compile_game(g, c(start, theta))
    action <- solve_system(start, function(y) foc(c(y, theta)),
                           function(y) foc(c(y, theta), TRUE)[, ix, drop = FALSE])
    x <- c(action, theta)
    state <- attr(foc, "state")(x)
    p <- state$prices()
    q <- if (quantity) action else {
        w <- model$weights(g@shares, p, g@base, theta[-ix])
        g@budget * w * sum(weights * 12 * nodes * (1 - nodes)^2 *
            state$factor(nodes / (1 - nodes))) / (if (model$revenue) p else 1)
    }
    debt <- debtAmounts(g@supply@finance, length(ix))
    risk <- vapply(unique(g@supply@owners), function(f) {
        j <- g@supply@owners == f
        u <- portfolio(state, j, sum(debt[j]))$upper
        pbeta(u, 2, 3, lower.tail = FALSE)
    }, numeric(1))
    list(action = action, prices = p, quantities = q, risk = risk, x = x, foc = foc)
}

# Condition on observed decisions, baseline inside shares and outside law.
# Only columns named in free are estimated. Other entries stay fixed.
calibration <- function(g, action, initial, free, margins) {
    keys <- schema(g)
    n <- length(g@supply@owners)
    stopifnot(length(action) == n, length(margins) == n, all(free %in% keys),
              !anyDuplicated(free), length(free) > 0)
    theta <- ordered_parameters(g, initial)
    cols <- match(free, keys)
    obs <- which(!is.na(margins))
    foc <- compile_game(g, c(action, theta))
    unpack <- function(z) replace(theta, cols, z)
    fn <- function(z) {
        t <- unpack(z)
        c(foc(c(action, t)), 1 - t[obs] / g@base[obs] - margins[obs])
    }
    extra <- diag(-1 / g@base, n, length(keys))[obs, , drop = FALSE]
    jac <- function(z) rbind(foc(c(action, unpack(z)), TRUE)[, n + seq_along(keys),
        drop = FALSE], extra)[, cols, drop = FALSE]
    rank_at <- function(z) qr(jac(z), tol = 1e-8)$rank
    fit <- function() {
        if (n + length(obs) != length(cols)) stop("Require square moment system")
        z <- solve_system(theta[cols], fn, jac)
        if (rank_at(z) != length(cols)) stop("Singular calibration")
        setNames(unpack(z), keys)
    }
    list(fit = fit, jacobian = jac, rank = rank_at, residual = fn)
}
