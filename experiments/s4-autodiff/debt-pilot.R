# Single-market Bertrand debt pilot. Run with Rscript debt-pilot.R.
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

# Fix the inside index at one at observed prices. The outside weight
# U/(1-U) is held fixed when a firm changes its prices, U ~ Beta(2,3).
game <- function(owners, start, model, base, shares, budget, debt) {
    firms <- unique(owners)
    rows <- match(owners, firms)
    payoff <- function(x) {
        p <- x[1:3]
        cost <- x[4:6]
        w <- model$weights(shares, p, base, x[7])
        total <- sum(w)
        equity <- lapply(firms, function(f) {
            j <- owners == f
            D <- sum(debt[j])
            A <- budget * sum(w[j] * (model$margin(p[j], cost[j])))
            upper <- if (D == 0) 1 else {
                z <- A / D - total
                z / (1 + z)
            }
            u <- upper * nodes
            sum(weights * upper * 12 * u * (1 - u)^2 *
                (A / (total + u / (1 - u)) - D))
        })
        do.call(c, equity)
    }
    check <- function(x) {
        p <- x[1:3]
        w <- model$weights(shares, p, base, x[7])
        stopifnot(all(p > 0), all(x[4:6] > 0), model$valid(x[7]))
        for (f in firms) {
            j <- owners == f
            stopifnot(budget * sum(w[j] * (model$margin(p[j], x[4:6][j]))) >
                      sum(debt[j]) * sum(w))
        }
    }
    check(start)
    gradient <- MakeTape(payoff, start)$jacfun()
    pick <- rows + length(firms) * (0:2)
    function(x, derivative = FALSE) {
        check(x)
        if (derivative) gradient$jacobian(x)[pick, , drop = FALSE]
        else as.vector(gradient(x))[pick]
    }
}

# Demand supplies the normalized weights and conversion to operating profit.
models <- list(
    ces = list(parameters = list(gamma = 4, meanval = c(1, 1.2, 1.3)),
        revenue = TRUE, initial = 3, valid = function(a) a > 1,
        weights = function(s, p, base, a) s * (p / base)^(1 - a),
        margin = function(p, cost) 1 - cost / p),
    logit = list(parameters = list(alpha = -1, meanval = c(0, .2, .4)),
        revenue = FALSE, initial = -.8, valid = function(a) a < 0,
        weights = function(s, p, base, a) s * exp(a * (p - base)),
        margin = function(p, cost) p - cost)
)

pilot <- function(demand, debt) {
    model <- models[[demand]]
    # The package supplies the synthetic observations and comparison values only.
    spec <- financial::model_spec("debt", demand, "bertrand")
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
    make_game <- function(own, x) game(own, x, model, base, shares, budget, debt)

    # Simulation uses supplied parameters and a benchmark for the outside law.
    # No margin observation or fitted slope enters this solve.
    simulate_prices <- function(theta) {
        after <- make_game(merged, c(base, theta))
        solve_system(base, function(p) after(c(p, theta)),
                     function(p) after(c(p, theta), TRUE)[, 1:3])
    }
    reference <- antitrust::simulate(truth, ownerPost = merged)
    benchmark <- calcPrices(reference, FALSE)
    supplied <- simulate_prices(c(3, 3.2, 3.3, model$parameters[[1]]))
    direct_error <- max(abs(supplied - benchmark))
    cat(demand, "debt", sum(debt), "supplied price error", direct_error, "\n")
    stopifnot(direct_error < 1e-6)

    observed <- unname(calcMargins(truth))[1]

    # Three price FOCs and one margin identify three costs and the slope locally.
    initial <- c(base * .65, model$initial)
    before <- make_game(owner, c(base, initial))
    residual <- function(theta) c(before(c(base, theta)), 1 - theta[1] / base[1] - observed)
    jac <- function(theta) rbind(before(c(base, theta), TRUE)[, 4:7],
                                c(-1 / base[1], 0, 0, 0))
    theta <- solve_system(initial, residual, jac)
    rank <- function(A) qr(A, tol = 1e-8)$rank
    ranks <- c(no_margin = rank(jac(theta)[1:3, ]), one_margin = rank(jac(theta)))
    stopifnot(all(ranks == c(3, 4)))

    post <- simulate_prices(theta)
    errors <- c(slope = abs(theta[4] - model$parameters[[1]]), costs = max(abs(theta[1:3] - calcMC(truth))),
                prices = max(abs(post - benchmark)))
    cat(demand, "\n")
    print(ranks)
    print(theta)
    print(post)
    print(errors)
    stopifnot(max(errors) < 1e-6)
}

for (demand in names(models)) {
    pilot(demand, numeric(3))
    pilot(demand, c(.1, .2, .1))
}
