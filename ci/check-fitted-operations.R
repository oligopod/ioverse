# A common policy should remove the same competitor in each fitted market.
# Compare independent encodings and a resumed path, not just status flags.
library(antitrust)
ids <- LETTERS[1:3]
p <- c(2, 2.2, 2.5)
s <- c(.30, .25, .25)
mc <- p - 1/(1-s)
base <- specify("logit", "bertrand", labels = ids, prices = p, ownerPre = ids,
    parameters = list(alpha = -1, meanval = log(s/.20) + p - 1),
    insideSize = 80, priceOutside = 1, output = TRUE, baseline = "observed")
published <- function(object, operation) {
    x <- model_capabilities(object)
    stopifnot(identical(names(x), c("operation", "status", "reason")),
              !anyDuplicated(x$operation), operation %in% x$operation,
              all(x$status %in% c("supported","conditional","unavailable")),
              all(nzchar(x$reason[x$status != "supported"])))
    x$status[x$operation == operation]
}
check_exit <- function(fit, labels, outcome) {
    i <- length(labels)
    mask <- rev(setNames(seq_along(labels) != i, labels))
    named <- counterfactual(exit = mask)
    ok <- validate_counterfactual(fit, named)
    stopifnot(published(fit, "exit") != "unavailable",
              identical(ok, named) || (is(fit, "DebtFit") && isTRUE(ok)))
    bad <- mask
    names(bad)[1] <- names(bad)[2]
    err <- tryCatch(validate_counterfactual(fit, counterfactual(exit = bad)), error = identity)
    stopifnot(inherits(err, "error"))
    actual <- outcome(simulate(fit, named))
    reference <- outcome(simulate(fit, counterfactual(exit = labels[i])))
    stopifnot(length(actual) > 0, any(is.finite(actual)),
              isTRUE(all.equal(actual, reference, tolerance = 1e-7)))
    message(class(fit)[1], " matched exit of ", labels[i])
}
price <- function(x) calcPrices(x, pre = FALSE)
check_exit(base, ids, price)
policy <- trade::as_trade_fit(base)
check_exit(policy, ids, function(x) trade::tariff_accounts(x)$q)
arm <- trade::armington(p, s * 100, 2.5, 3, labels = ids)
check_exit(arm, ids, price)
stopifnot(published(base, "tariff") == "unavailable",
          published(policy, "tariff") == "supported",
          published(trade::armington(p, s * 100, 1, 3), "exit") == "unavailable")
role <- coordination::stackelberg(prices = 10:13, shares = c(.2,.18,.16,.14),
    ownerPre = LETTERS[1:4], demand = "logit", alpha = 1.7, insideSize = 100,
    leadersPre = "A")
check_exit(role, role@labels, price)
debt <- financial::synthetic_market("all","all", seed = 71)[[1]]
check_exit(debt, debt@model@labels, function(x) financial::financial_results(x)$quantities$post)
w <- .8 * c(.163, .088, .749 * c(.4, .6))
buyer <- rep(c("X", "Y"), each = 2)
linked <- vertical::calibrate("logit", prices = rep(3000, 4), shares = w,
    margins = 500 / (1 - ave(w, buyer, FUN = sum)) / 3000, ownerPre = buyer,
    pricesUp = rep(1500, 4), marginsUp = rep(.3, 4), ownerPreUp = rep(c("A", "B"), 2),
    constrain = "wholesaler")
check_exit(linked, linked@model@down@labels, function(x) x@down@pricePost)
market <- antitrustBayes::bayes_market(p, 100*s, (p-mc)/p, ids,
    outside_price = 1, market_side = "output", insideSize = 80, labels = ids)
bayes <- antitrustBayes::bayes_specify(
    antitrustBayes::bayes_params(alpha = 1, s0 = .2, supply_model = 1L), market)
check_exit(bayes, ids, function(x) {
    stopifnot(x@n_valid == 1L)
    x@price_post[[1]]
})

# With zero duties, promotion must preserve the physical cost of each
# surviving product. D enters at 1.5 and receives two successive cost cuts.
first <- counterfactual(entry = entrant("D", meanval = .2, cost = 1.5),
                        costs = c(D = -.1), exit = c(D = TRUE, C = FALSE, B = TRUE, A = TRUE))
history <- add_step(first, quality = c(D = .08))
last <- counterfactual(ownership = c(D = "A"), costs = c(D = -.2))
for (fit in list(base, policy)) {
    path <- simulate(fit, history)
    resumed <- simulate(path, last)
    full <- simulate(fit, add_step(history, last))
    extract <- if (is(fit, "AntitrustFit")) function(x) x@mcPost else
        function(x) trade::tariff_accounts(x)$physical_cost
    for (x in list(full, resumed)) {
        observed <- vapply(x@results, function(y) extract(y)[[4]], numeric(1))
        stopifnot(max(abs(observed - c(1.35, 1.35, 1.08))) < 1e-7)
    }
    stopifnot(isTRUE(all.equal(calcPrices(full), calcPrices(resumed), tolerance = 1e-7)))
}
message("Fitted operations and resumed histories passed")
