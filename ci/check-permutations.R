# Exercise each position for entry, exit and policy shocks. A common final
# price alone cannot detect a lost intermediate shock or a rewritten baseline.
library(antitrust)
orders <- function(x) {
    if (length(x) == 1L) return(list(x))
    unlist(lapply(x, function(i)
        lapply(orders(setdiff(x, i)), function(rest) c(i, rest))), recursive = FALSE)
}
same <- function(x, y, tol = 1e-6) {
    stopifnot(identical(is.na(as.numeric(x)), is.na(as.numeric(y))),
              all(abs(x - y) <= tol | (is.na(x) & is.na(y))))
}
proposal <- function(order, actions) {
    steps <- lapply(order, function(k) do.call(counterfactual, c(actions[[k]], label = k)))
    Reduce(add_step, steps)
}
p <- c(2, 2.2, 2.5)
labels <- LETTERS[1:3]
share <- c(.30, .25, .25)
value <- log(share / .20) + p - 1
cost <- p - 1 / (1 - share)
fit <- specify("logit", "bertrand", labels = labels, prices = p, ownerPre = labels,
    parameters = list(alpha = -1, meanval = value), insideSize = 80,
    priceOutside = 1, output = TRUE, baseline = "observed")
events <- list(E = list(entry = entrant("D", meanval = value[1], cost = 1.2, priceStart = 2)),
               M = list(ownership = c(B = "A")), X = list(exit = "C"),
               Q = list(quality = c(A = .08)), K = list(costs = c(B = -.04)))
tau <- tariff_rate(.18)
policy <- function(entered) list(tariff = c(A = tau, B = 0, C = 0, if (entered) c(D = 0)))
# Directly recompute demand, physical costs, government receipts and the
# multiproduct Bertrand gradient under unequal seller retention.
check_stage <- function(result, done) {
    a <- trade::tariff_accounts(result)
    ids <- c(labels, if ("E" %in% done) "D")
    stopifnot(identical(as.character(a$product), ids))
    keep <- !(ids == "C" & "X" %in% done)
    if (any(!keep)) stopifnot(a$q[!keep] == 0, is.na(a$price[!keep]))
    a <- a[keep, ]
    owners <- ids
    if ("M" %in% done) owners[2] <- "A"
    stopifnot(identical(as.character(a$firm), owners[keep]))
    v <- c(value, value[1])
    if ("Q" %in% done) v[1] <- v[1] + log1p(.08)
    mc <- c(cost, 1.2)
    if ("K" %in% done) mc[2] <- .96 * mc[2]
    mc <- mc[seq_along(ids)][keep]
    same(a$physical_cost, mc)
    u <- exp(v[seq_along(ids)][keep] - a$price + 1)
    s <- u / (1 + sum(u))
    tax <- tau * (a$product == "A") * ("T" %in% done)
    same(a$q, 100 * s)
    same(a$government_revenue, 100 * s * a$price * tax)
    margin <- (1 - tax) * a$price - mc
    gradient <- 1 - tax - margin + outer(a$firm, a$firm, "==") %*% (s * margin)
    stopifnot(max(abs(gradient)) < 1e-6)
    log1p(sum(u))
}
check_tariffs <- function(core, actions_base, demand) {
    game <- trade::as_trade_fit(core)
    for (shock in c("Q", "K")) {
        keys <- c("E", "M", "X", "T", shock)
        actions <- c(actions_base, list(T = policy(TRUE)))
        joint <- do.call(counterfactual, do.call(c, unname(actions[keys])))
        target <- trade::tariff_accounts(simulate(game, joint))
        for (order in orders(keys)) {
            actions$T <- policy(match("E", order) < match("T", order))
            path <- simulate(game, proposal(order, actions))
            if (demand == "logit") {
                inclusive <- log(1 / .2)
                for (j in seq_along(order)) {
                    step <- result_at(path, j)
                    next_value <- check_stage(step, order[seq_len(j)])
                    same(CV(step), 100 * (inclusive - next_value), 1e-5)
                    inclusive <- next_value
                }
            }
            actual <- trade::tariff_accounts(final_result(path))
            stopifnot(identical(actual$product, target$product))
            same(actual$price, target$price)
            same(actual$physical_cost, target$physical_cost)
            same(actual$government_revenue, target$government_revenue)
            # CES converts expenditure to units, amplifying small solver differences.
            same(actual$q, target$q, if (demand == "ces") 1e-5 else 1e-6)
        }
        message("120 ", demand, " tariff paths passed with ", if (shock == "Q") "quality" else "costs")
    }
}
check_tariffs(fit, events, "logit")

# With one fixed draw the Bayesian adapter should reproduce every solved
# stage, including the labels and inactive-product mask. No estimation.
check_draw <- function(core, params, margins, actions) {
    market <- antitrustBayes::bayes_market(p, 100 * share, margins, labels,
        outside_price = 1, market_side = "output", insideSize = 80, labels = labels)
    bayes <- antitrustBayes::bayes_specify(params, market)
    joint <- do.call(counterfactual, do.call(c, unname(actions)))
    target <- simulate(core, joint)
    for (order in orders(names(actions))) {
        cf <- proposal(order, actions)
        direct <- simulate(core, cf)
        draws <- simulate(bayes, cf, mc.cores = 1L)
        stopifnot(draws@n_valid == 1L)
        for (j in seq_along(order)) {
            x <- result_at(direct, j)
            y <- result_at(draws@sims[[1]][[1]], j)
            for (get_value in list(calcPrices, calcShares, calcQuantities)) {
                a <- get_value(x, FALSE)
                b <- get_value(y, FALSE)
                stopifnot(identical(names(a), names(b)))
                same(a, b)
                if (j == length(order)) same(a, get_value(target, FALSE))
            }
        }
    }
    message("120 fixed-parameter Bayesian ", params$demand_model, " paths passed")
}
check_draw(fit, antitrustBayes::bayes_params(alpha = 1, s0 = .2, supply_model = 1L),
           (p - cost) / p, events)

# Bayes takes physical quantities. The CES core takes expenditure, including
# the outside good at price one when computing revenue shares and margins.
gamma <- 4
revenue <- p * share
inside <- sum(revenue)
ces_value <- share / .2 * p^gamma
ces <- specify("ces", "bertrand", labels = labels, prices = p, ownerPre = labels,
    parameters = list(gamma = gamma, meanval = ces_value, alpha = .2 / inside),
    insideSize = 100 * inside, priceOutside = 1, output = TRUE, baseline = "observed")
ces_events <- events
ces_events$E <- list(entry = entrant("D", meanval = ces_value[1], cost = 1.2, priceStart = 2))
check_tariffs(ces, ces_events, "ces")
check_draw(ces, antitrustBayes::bayes_params(gamma = gamma, s0 = .2, supply_model = 1L),
           1 / (gamma - (gamma - 1) * revenue / (inside + .2)), ces_events)

# Every operation targets D. It must enter first and exit last. The two
# conflicting transfers make this a test of order, not just commutativity.
dependent <- list(E = events$E, M = list(ownership = c(D = "A")),
                  S = list(ownership = c(D = "B")), Q = list(quality = c(D = .1)),
                  X = list(exit = "D"))
for (order in orders(names(dependent))) {
    cf <- proposal(order, dependent)
    if (order[1] == "E" && order[5] == "X") {
        path <- simulate(fit, cf)
        same(calcPrices(path)[1:3, 6], p)
        stopifnot(is.na(calcPrices(path)[4, 6]))
        owner <- if (match("M", order) > match("S", order)) 1L else 2L
        stopifnot(result_at(path, 4)@ownerPost[4, owner] == 1)
    } else {
        err <- tryCatch(simulate(fit, cf), error = identity)
        stopifnot(inherits(err, "error"),
                  grepl("not active|unknown product|must match fitted", conditionMessage(err)))
    }
}
message("6 valid and 114 invalid entrant histories handled correctly")

# The toolbox exports full ownership matrices. A matrix constructed before
# entry becomes stale if the merger follows entry, even if another good exits.
owners <- c(1, 2, 3, 3)
alm <- calibrate_model(model_spec("logit", "bertrand", variant = "alm"),
    prices = rep(10, 4), shares = c(.4, .3, .2, .1), margins = rep(.25, 4),
    ownerPre = 1 * outer(owners, owners, "=="), mktElast = -1,
    insideSize = 100, labels = paste0("Prod", 1:4))
matrix_actions <- list(
    M = list(ownership = 1 * outer(c(1, 1, 3, 3), c(1, 1, 3, 3), "==")),
    E = list(entry = entrant("Prod5", meanval = 5.4, cost = 7, priceStart = 10)),
    Q = list(quality = c(Prod1 = .08)), K = list(costs = c(Prod2 = -.04)),
    X = list(exit = "Prod4"))
for (keys in list(names(matrix_actions), setdiff(names(matrix_actions), "E"))) {
    target <- NULL
    for (order in orders(keys)) {
        current <- matrix_actions
        if ("E" %in% order && match("E", order) < match("M", order)) {
            bad <- tryCatch(simulate(alm, proposal(order, current)), error = identity)
            stopifnot(inherits(bad, "error"), grepl("5 x 5.*4 x 4", conditionMessage(bad)))
            firms <- c(1, 1, 3, 3, 4)
            current$M <- list(ownership = 1 * outer(firms, firms, "=="))
        }
        path <- simulate(alm, proposal(order, current))
        prices <- calcPrices(path)[, length(order) + 1L]
        stopifnot(is.na(prices[4]), all(is.finite(prices[-4])))
        if (is.null(target)) target <- prices
        same(prices, target)
    }
}
message("144 full-matrix paths passed and 60 stale matrices rejected")
