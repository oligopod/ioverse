# Run inside experiments/conversions with the versions in README.md.
# The audit records differences, including rejected calls. It does not
# assert that changing conduct implies identical prices in a debt game.
library(antitrust)

fixtures <- function(spec) {
    d <- spec$demand
    if (d == "aids") {
        return(calibrate(d, "bertrand", prices = rep(10, 4),
            shares = c(.4, .3, .2, .1), margins = c(.25, .25, NA, NA),
            ownerPre = c("A", "B", "C", "C"), mktElast = -1, insideSize = 100))
    }
    if (d %in% c("logit_nests", "ces_nests")) {
        parameters <- if (d == "ces_nests") {
            list(gamma = 2, shareInside = 1, meanval = c(1, .6, .8, .5),
                 sigma = c(3, 4))
        } else {
            list(alpha = -2, meanval = c(0, -.1, .2, .05), sigma = c(.7, .8))
        }
        return(specify(d, "bertrand", prices = c(1.8, 2, 2.2, 2.5),
            shares = rep(.25, 4), ownerPre = LETTERS[1:4], parameters = parameters,
            nests = rep(c("N1", "N2"), each = 2), insideSize = 100))
    }
    if (d %in% c("linear", "loglin")) {
        return(synthetic_market(d, spec$conduct, seed = 13,
            parameters = list(slopes = matrix(.1, 4, 4) - 2.1 * diag(4))))
    }
    if (spec$variant == "alm") d <- paste0(d, "ALM")
    fit <- synthetic_market(d, spec$conduct, seed = 13)
    if (spec$variant == "alm") fit <- update(fit, insideSize = 100)
    fit
}

check_market <- function(p, q, p1, q1) {
    stopifnot(length(p) > 0, length(p) == length(q),
              length(p) == length(p1), length(q) == length(q1),
              all(is.finite(c(p, q, p1, q1))))
    close <- function(a, b) {
        isTRUE(all.equal(as.numeric(a), as.numeric(b), tolerance = 1e-6))
    }
    if (!close(p, p1)) return("prices changed")
    if (!close(q, q1)) return("quantities changed")
    "preserved"
}

check_antitrust <- function(fit, to, transition) {
    inputs <- list(alpha = -.04, gamma = 3, nests = rep(c("N1", "N2"), each = 2),
        sigma = if (to$demand == "ces_nests") c(4, 5) else c(.7, .8),
        bargpowerPre = rep(.5, 4))
    args <- c(list(object = fit, demand = to$demand, conduct = to$conduct,
                   variant = to$variant), inputs[transition$required_arguments])
    target <- do.call(respecify, args)
    stopifnot(target@spec$id == to$id, validObject(target@model))
    check_market(fit@model@pricePre, calcQuantities(fit@model),
                 target@model@pricePre, calcQuantities(target@model))
}

# Retain warnings separately from errors so a warning cannot hide a mismatch.
record <- function(package, from, to, inputs, call) {
    notes <- character()
    result <- tryCatch(withCallingHandlers(call, warning = function(w) {
        notes <<- c(notes, conditionMessage(w))
        invokeRestart("muffleWarning")
    }), error = function(e) paste("rejected", conditionMessage(e)))
    if (length(notes)) message(package, " ", from, " -> ", to, " ", paste(unique(notes), collapse = " / "))
    data.frame(package, from, to, inputs = paste(inputs, collapse = "+"), result)
}

specs <- supportedModels()
models <- lapply(seq_len(nrow(specs)), function(i) {
    with(specs[i, ], model_spec(demand, conduct, variant))
})
rows <- list()
for (from in models) {
    fit <- NULL
    for (to in models) {
        if (from$id == to$id) next
        tr <- tryCatch(model_transition(from, to), error = function(e) NULL)
        if (is.null(tr)) next
        if (is.null(fit)) fit <- fixtures(from)
        stopifnot(fit@spec$id == from$id)
        rows[[length(rows) + 1L]] <- record("antitrust", from$id, to$id,
            tr$required_arguments, check_antitrust(fit, to, tr))
    }
}

check_debt <- function(args) {
    target <- do.call(respecify, args)
    stopifnot(validObject(target@model), target@spec$demand == args$demand,
              target@spec$conduct == args$conduct, all(is.finite(calcPrices(target))),
              all(checkEquilibrium(target)$status == "pass"))
    "solved"
}
debt <- financial::synthetic_market("all", "all", seed = 8)
for (i in names(debt)) for (j in setdiff(names(debt), i)) {
    f <- debt[[i]]
    t <- debt[[j]]
    stopifnot(paste(f@spec$demand, f@spec$conduct, sep = "::") == i,
              paste(t@spec$demand, t@spec$conduct, sep = "::") == j)
    args <- list(object = f, demand = t@spec$demand, conduct = t@spec$conduct)
    if (f@spec$demand != t@spec$demand) {
        args$parameters <- coef(t)
        args$mktSize <- t@model@mktSize
    }
    rows[[length(rows) + 1L]] <- record("financial", i, j,
        setdiff(names(args), c("object", "demand", "conduct")), check_debt(args))
}

# Mirror the tariff fixtures in trade/tests/testthat/test-conversion-markets.R.
trade_fit <- function(id) {
    from <- strsplit(id, "::", fixed = TRUE)[[1]]
    p <- c(.0441, .0328, .0409, .0396, .0387, .0497)
    q <- c(6.6, 17.2, 25.3, 18.7, 9.9, 22.3)
    args <- list(demand = from[1], conduct = from[2], prices = p, quantities = q,
        owner = c("A", "B", "C", "C", "D", "E"), tariffPre = c(0, 0, 0, 0, .1, .1),
        margins = c(.3830, .5515, .5421, .5557, .4453, .3769))
    if (length(from) == 3L) {
        args$variant <- from[3]
        args$mktElast <- -2
    }
    if (from[2] == "moncom") args$owner <- NULL
    if (from[2] == "bargaining") {
        # Both inputs are quantity shares. CES converts them to revenue
        # shares within the modeled products. Only Logit has an outside good here.
        args$shares <- q / sum(q)
        if (from[1] == "logit") args$shares <- .8 * args$shares
        args$insideSize <- if (from[1] == "ces") sum(p * q) else sum(q)
        args$quantities <- NULL
        args$bargpowerPre <- rep(.6, 6)
    }
    do.call(trade::calibrate, args)
}

check_tariff <- function(tr) {
    if ("ces::armington" %in% c(tr$from, tr$to)) {
        # Use a fixed-spending market without an outside good. The
        # six-product Bertrand calibration below estimates an outside share.
        e <- c(2.5, 15, 15)
        base <- trade::armington(c(1, 1.25, 1), c(120, 19, 23), 1.49, e,
                                 tariffPre = c(0, .2, 0))
        if (tr$from == "ces::armington") {
            f <- base
            g <- respecify(f, conduct = sub("ces::", "", tr$to))
        } else {
            f <- respecify(base, conduct = sub("ces::", "", tr$from))
            g <- respecify(f, conduct = "armington", supplyElasticity = e)
        }
        tariff <- function(x) {
            if (x@spec$conduct == "armington") unname(x@model@pre$tariff)
            else unname(x@model@tariffPre)
        }
        stopifnot(f@spec$id == tr$from, g@spec$id == tr$to,
                  identical(tariff(f), tariff(g)))
        return(check_market(calcPrices(f), calcQuantities(f), calcPrices(g), calcQuantities(g)))
    }
    f <- trade_fit(tr$from)
    stopifnot(f@spec$id == tr$from)
    to <- strsplit(tr$to, "::", fixed = TRUE)[[1]]
    inputs <- list(alpha = -25, gamma = 2.5, bargpowerPre = rep(.6, 6))
    args <- c(list(object = f, demand = to[1], conduct = to[2], variant = "standard"),
              inputs[tr$required_arguments])
    g <- do.call(respecify, args)
    stopifnot(g@spec$id == tr$to, identical(f@model@tariffPre, g@model@tariffPre))
    check_market(calcPrices(f), calcQuantities(f), calcPrices(g), calcQuantities(g))
}
for (tr in getFromNamespace(".trade_transition_registry", "trade")()) {
    rows[[length(rows) + 1L]] <- record("trade", tr$from, tr$to,
        tr$required_arguments, check_tariff(tr))
}
results <- do.call(rbind, rows)
stopifnot(!anyDuplicated(results[c("package", "from", "to")]))
print(table(results$package, results$result))
write.csv(results, "directions.csv", row.names = FALSE)
