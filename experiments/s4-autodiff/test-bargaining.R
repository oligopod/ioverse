suppressPackageStartupMessages(library(financial))
source("s4-engine.R")
source("nested-logit.R")
source("bargaining.R")
source("verify.R")
# Independent evaluation from utilities and product-level cash flows.
# Integrate on log outside odds, splitting at a numerically located default point.
reference_gain <- function(g, theta, p, i, power) {
    s <- g@shares
    M <- g@budget
    cost <- unname(theta[1:3])
    own <- g@supply@owners == g@supply@owners[i]
    D <- if (is(g@supply@finance, "ADDebt")) sum(g@supply@finance@amount[own]) else 0
    ces <- is(g@demand, "ADCES")
    groups <- if (is(g@demand, "ADNestedLogit")) g@demand@nest else letters[1:3]
    lambda <- if ("lambda" %in% names(theta)) theta[["lambda"]] else 1
    state <- function(keep) {
        w <- numeric(3)
        if (ces) {
            w[keep] <- s[keep] * (p[keep] / g@base[keep])^(1 - theta[["gamma"]])
        } else for (nest in unique(groups)) {
            members <- which(groups == nest)
            j <- intersect(members, keep)
            if (!length(j)) next
            S <- sum(s[members])
            delta <- log(S) + lambda * log(s[j] / S) - theta[["alpha"]] * g@base[j]
            r <- exp((delta + theta[["alpha"]] * p[j]) / lambda)
            w[j] <- r / sum(r) * sum(r)^lambda
        }
        scale <- if (ces) M / (theta[["gamma"]] - 1) else -M / theta[["alpha"]]
        net <- function(y) {
            sales <- vapply(which(own), function(j) M * w[j] / (sum(w) + exp(y)) /
                (if (ces) p[j] else 1) * (p[j] - cost[j]), numeric(length(y)))
            if (length(y) == 1) sum(sales) - D else rowSums(sales) - D
        }
        cut <- if (net(-30) <= 0) -30 else if (net(30) > 0) 30 else
            uniroot(net, c(-30, 30), tol = 1e-13)$root
        list(seller = if (cut == -30) 0 else average(net, cut),
             buyer = average(function(y) scale * log(sum(w) + exp(y)), 30))
    }
    average <- function(fn, end) integrate(function(y)
        fn(y) * 12 * plogis(y)^2 * plogis(-y)^3, -30, end,
        abs.tol = 1e-12, rel.tol = 1e-11)$value
    yes <- state(1:3)
    no <- state((1:3)[-i])
    power[i] * log(yes$buyer - no$buyer) + (1 - power[i]) * log(yes$seller - no$seller)
}

validate <- function(g, theta, fit) {
    power <- rep_len(g@supply@conduct@buyer, 3)
    p <- fit$prices
    value <- attr(fit$foc, "value")(fit$x)
    gradient <- vapply(1:3, function(i) {
        f <- function(price) reference_gain(g, theta, replace(p, i, price), i, power)
        stopifnot(abs(f(p[i]) - value[i]) < 1e-8)
        numDeriv::grad(f, p[i])
    }, numeric(1))
    cat("independent gradient", max(abs(gradient)), "\n")
    stopifnot(max(abs(gradient)) < 1e-7)
}

run <- function(kind, leveraged, power = .5, merged = c('A', 'A', 'C')) {
    cat(kind, leveraged, "\n")
    demand <- switch(kind, ces = new("ADCES"), logit = new("ADLogit"),
                     nested = new("ADNestedLogit", nest = c("x", "x", "y")))
    owner <- LETTERS[1:3]
    debt <- if (leveraged) c(.1, .2, .1) else numeric(3)
    cost <- c(3, 3.2, 3.3)
    supply <- new("ADSupply", conduct = new("ADNash", buyer = power),
        finance = if (leveraged) new("ADDebt", amount = debt) else new("ADNoDebt"),
        owners = owner)
    ces <- kind == "ces"
    ref <- antitrust::specify_model(financial::model_spec("debt",
        if (ces) "ces" else "logit", "bargaining"),
        parameters = c(if (ces) list(gamma = 4, meanval = c(1, 1.2, 1.3))
            else list(alpha = -1, meanval = c(0, .2, .4)), list(shareOutParm = c(2, 3))),
        prices = c(5, 5.3, 5.5), mcPre = cost, ownerPre = owner, productID = letters[1:3],
        debtPre = debt, mktSize = 10, bargpowerPre = rep_len(power, 3))
    data <- financial_results(antitrust::simulate(ref, ownerPost = merged))
    g <- new("ADGame", demand = demand, supply = supply, budget = 10,
        base = unname(calcPrices(ref)), shares = unname(calcShares(ref, revenue = ces,
            insideOnly = TRUE)))
    theta <- setNames(c(cost, switch(kind, ces = 4, logit = -1, nested = c(-1, .65))), schema(g))
    for (stage in c("pre", "post")) {
        if (stage == "post") g@supply@owners <- merged
        fit <- play(g, theta)
        verify(fit$foc, fit$x, 1:3)
        validate(g, theta, fit)
        cat(stage, "prices", fit$prices, "\n")
        if (kind == "logit") {
            risk <- data$uncertainty_delta[[paste0("default_prob_", stage)]]
            errors <- c(price = max(abs(fit$prices - data$prices[[stage]])),
                        quantity = max(abs(fit$quantities - data$quantities[[stage]])),
                        risk = max(abs(fit$risk - risk[names(fit$risk)])))
            print(errors)
            stopifnot(max(errors) < 1e-6)
        }
        if (stage == "pre") baseline <- fit$prices else {
            cat("merger percent", 100 * (fit$prices / baseline - 1), "\n")
            if (ces) cat("scaled margin merger percent",
                         100 * (data$prices$post / data$prices$pre - 1), "\n")
        }
        if (kind == "nested") {
            limit <- play(g, replace(theta, 5, 1))
            stopifnot(max(abs(limit$prices - data$prices[[stage]])) < 1e-6)
        }
        if (stage == "pre") {
            # Invert the three FOCs conditional on the benchmark and slopes.
            cal <- calibration(g, fit$action, replace(theta, 1:3, cost * .99),
                               names(theta)[1:3], rep(NA_real_, 3))
            stopifnot(max(abs(cal$fit() - theta)) < 1e-7)
        }
    }
}
for (kind in c("logit", "ces", "nested")) for (leveraged in c(FALSE, TRUE))
    run(kind, leveraged)
# Distinguish buyer from seller powers and remove a singleton nest in disagreement.
run("nested", TRUE, c(.45, .55, .4), c("A", "B", "A"))
