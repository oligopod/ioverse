# Experimental single-market games. S4 dispatch finishes before tracing.
suppressPackageStartupMessages(library(RTMB))
source("primitives.R")
source("verify.R")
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
    owners = "character", claim = "ADClaim"), prototype = list(claim = new("ADLimited")))
setClass("ADGame", slots = c(demand = "ADDemand", supply = "ADSupply", base = "numeric",
    shares = "numeric", budget = "numeric", shock = "ADShock"),
    prototype = list(shock = new("ADBeta")), validity = function(object) {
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

# Outside odds z = U/(1-U) at the fixed baseline inside index of one.
# Each market returns profit = intercept + loading * factor(z) by product.
# odds(t) inverts the decreasing factor at the firm's break-even value.
bertrand <- function(model, p, cost, a, base, shares, budget) {
    w <- model$weights(shares, p, base, a)
    priceState(w, p, cost, a, budget, model)
}
priceState <- function(w, p, cost, a, budget, model) {
    total <- sum(w)
    list(intercept = 0 * p, loading = budget * w * model$margin(p, cost),
         factor = function(z) 1 / (total + z),
         odds = function(t) 1 / t - total, prices = function(law, rule) p,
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
         prices = function(law, rule) p0 + law$meanLogOdds / a,
         all_solvent = FALSE)
}

ces_inverse <- function(q, cost, a, base, s, M) {
    unit <- (s * base^(a - 1) / q)^(1 / a)
    h <- sum(q * unit)
    # Power mean upper bound avoids starting twice as high as a steep root.
    factor <- function(z) {
        t <- (2 / ((h / M)^a + z / M))^(1 / a)
        for (k in 1:12)
            t <- t - (z * t^a + h * t - M) / (a * z * t^(a - 1) + h)
        if (!inherits(t, "advector") &&
            !isTRUE(all(is.finite(t) & t > 0 & abs((z * t^a + h * t) / M - 1) < 1e-10)))
            stop("CES budget did not clear")
        t
    }
    list(intercept = -q * cost, loading = q * unit, factor = factor,
         odds = function(t) (M - h * t) / t^a,
         prices = function(law, rule) unit * integrateShock(law, rule, factor),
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
    upper <- if (state$all_solvent) {
        # In disagreement there may be no solvent states.
        exposure <- (exposure + abs(exposure)) / 2
        if (D == 0) 1 else {
            gap <- exposure - D / state$factor(0)
            surplus <- (gap + abs(gap)) / 2
            surplus / (D + surplus)
        }
    } else {
        z <- state$odds(-fixed / exposure)
        z <- (z + abs(z)) / 2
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

setMethod("objectiveRule", "ADConduct", function(object) {
    function(g, state_at, debt, par_ix) {
        owners <- g@supply@owners
        law <- shockLaw(g@shock)
        claim <- claimValue(g@supply@claim)
        firms <- unique(owners)
        value <- function(x, rule = standard) {
            state <- state_at(x)
            do.call(c, lapply(firms, function(f) {
                j <- owners == f
                claim(state, j, sum(debt[j]), law, rule)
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
    validate_claim <- claimCheck(g@supply@claim)
    check <- function(x) {
        stopifnot(length(x) == n + length(keys), all(is.finite(x)),
                  all(x[seq_len(2*n)] > 0), model$valid(x[par_ix]))
        state <- state_at(x)
        if (!is.null(objective$check)) objective$check(x)
        for (f in firms) {
            j <- owners == f
            b <- portfolio(state, j, sum(debt[j]))
            validate_claim(b)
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
    attr(foc, "bilateral") <- objective$bilateral
    attr(foc, "rows") <- objective$rows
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
    law <- shockLaw(g@shock)
    # Normalize price residuals by physical volume. Differentiate the
    # normalization too, but retain raw objective curvature for verification.
    volume <- function(y) {
        w <- model$weights(g@shares, y, g@base, theta[-ix])
        g@budget * w * integrateShock(law, standard, function(z) 1 / (sum(w) + z)) /
            (if (model$revenue) y else 1)
    }
    scale <- if (quantity || !is.null(attr(foc, "bilateral"))) NULL else MakeTape(volume, start)
    fn <- function(y) {
        r <- foc(c(y, theta))
        if (is.null(scale)) r else r / scale(y)
    }
    J <- function(y) {
        H <- foc(c(y, theta), TRUE)[, ix, drop = FALSE]
        if (is.null(scale)) H else (H - fn(y) * scale$jacobian(y)) / as.vector(scale(y))
    }
    attempts <- list(start, start * .85, start * 1.15)
    errors <- character()
    for (guess in attempts) {
        candidate <- tryCatch({
            y <- solve_system(guess, fn, J)
            report <- verify(foc, c(y, theta), attr(foc, "rows"))
            list(action = y, report = report)
        }, error = function(e) conditionMessage(e))
        if (is.list(candidate)) break
        errors <- c(errors, candidate)
    }
    if (!is.list(candidate)) stop("No verified solution: ", paste(unique(errors), collapse = " / "))
    action <- candidate$action
    x <- c(action, theta)
    state <- attr(foc, "state")(x)
    p <- state$prices(law, standard)
    q <- if (quantity) action else volume(p)
    stopifnot(all(is.finite(p)), all(is.finite(q)), all(q > 0),
              max(abs(p - state$prices(law, refined))) < 1e-7)
    debt <- debtAmounts(g@supply@finance, length(ix))
    risk <- vapply(unique(g@supply@owners), function(f) {
        j <- g@supply@owners == f
        u <- portfolio(state, j, sum(debt[j]))$upper
        law$tail(u)
    }, numeric(1))
    list(action = action, prices = p, quantities = q, risk = risk, x = x, foc = foc,
         verification = c(candidate$report, scaled = max(abs(fn(action)))))
}

# Condition on observed decisions, baseline inside shares and outside law.
# Only columns named in free are estimated. Other entries stay fixed.
calibration <- function(g, action, initial, free, margins, observed_prices = NULL) {
    keys <- schema(g)
    n <- length(g@supply@owners)
    stopifnot(length(action) == n, length(margins) == n, all(free %in% keys),
              !anyDuplicated(free), length(free) > 0)
    theta <- ordered_parameters(g, initial)
    cols <- match(free, keys)
    obs <- which(!is.na(margins))
    if (!decisionKernel(g@supply@conduct)$quantity) {
        if (!is.null(observed_prices) && !isTRUE(all.equal(as.numeric(action), as.numeric(observed_prices))))
            stop("Observed prices must equal the price decisions")
        observed_prices <- action
    }
    if (length(obs) && (length(observed_prices) != n ||
        any(!is.finite(observed_prices[obs]) | observed_prices[obs] <= 0)))
        stop("Supply observed prices for each measured margin")
    denom <- rep(1, n)
    denom[obs] <- observed_prices[obs]
    foc <- compile_game(g, c(action, theta))
    unpack <- function(z) {
        if (!is.null(names(z))) {
            stopifnot(!anyDuplicated(names(z)), all(free %in% names(z)))
            z <- z[free]
        }
        stopifnot(length(z) == length(cols))
        replace(theta, cols, unname(z))
    }
    fn <- function(z) {
        t <- unpack(z)
        c(foc(c(action, t)), 1 - t[obs] / denom[obs] - margins[obs])
    }
    extra <- diag(-1 / denom, n, length(keys))[obs, , drop = FALSE]
    jac <- function(z) rbind(foc(c(action, unpack(z)), TRUE)[, n + seq_along(keys),
        drop = FALSE], extra)[, cols, drop = FALSE]
    rank_at <- function(z) qr(jac(z), tol = 1e-8)$rank
    diagnostics <- function(z) {
        A <- jac(z)
        rank <- rank_at(z)
        full <- rank == length(cols)
        cond <- if (full) kappa(A, exact = TRUE) else Inf
        sensitivity <- NULL
        if (full && nrow(A) == length(cols) && length(obs)) {
            sensitivity <- solve(A, diag(nrow(A))[, n + seq_along(obs), drop = FALSE]) * 1e-4
            dimnames(sensitivity) <- list(free, paste0("margin", obs))
        }
        list(rank = rank, condition = cond, weak = cond > 1e4,
             change_per_bp = sensitivity, residual = max(abs(fn(z))))
    }
    fit <- function() {
        if (n + length(obs) != length(cols)) stop("Require square moment system")
        z <- solve_system(theta[cols], fn, jac)
        if (rank_at(z) != length(cols)) stop("Singular calibration")
        if (diagnostics(z)$weak) warning("Ill-conditioned calibration. Inspect diagnostics and perturb observations.")
        verify(foc, c(action, unpack(z)), attr(foc, "rows"))
        setNames(unpack(z), keys)
    }
    list(fit = fit, diagnostics = diagnostics, jacobian = jac, rank = rank_at, residual = fn)
}
