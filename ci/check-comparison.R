# The same products face a merger followed by a mixed tariff and subsidy.
library(antitrust)
fit <- calibrate("logit", "bertrand", prices = c(2, 2.2, 2.5),
                 shares = c(.35, .25, .2), margins = c(.4, .35, .3),
                 ownerPre = LETTERS[1:3], insideSize = 100)
merger <- counterfactual(ownership = c("A", "A", "C"), label = "Merger")
rates <- c(-.05, .20, 0)
path <- simulate(trade::as_trade_fit(fit), add_step(merger, tariff = rates, label = "Policy"))
base <- simulate(fit, merger)
first <- result_at(path, 1)
last <- final_result(path)
equal <- function(x, y) stopifnot(isTRUE(all.equal(as.numeric(x), as.numeric(y), tolerance = 1e-6)))
price <- function(x) calcPrices(x, pre = FALSE)
quantity <- function(x) calcQuantities(x, pre = FALSE)
equal(price(first), price(base))
# The policy starts from the merged market, including its new sales mix.
equal(calcPrices(last, pre = TRUE), price(first))
equal(calcQuantities(last, pre = TRUE), quantity(first))
equal(calcMargins(last, pre = TRUE), calcMargins(first, pre = FALSE))
q <- quantity(last)
p <- price(last)
receipts <- rates * p * q
stopifnot(receipts[1] < 0, receipts[2] > 0, receipts[3] == 0)
detail <- compare(path, from = "Merger", to = "Policy", market = FALSE,
                  outcomes = c("government_revenue", "price", "profit"))
equal(detail$post[detail$outcome == "government_revenue"], receipts)
equal(detail$delta[detail$outcome == "price"], p - price(first))
cost <- calcMC(last, pre = FALSE)
equal(detail$post[detail$outcome == "profit"], ((1 - rates) * p - cost) * q)
levels <- compare(merger = base, policy = path, outcomes = "price")
stopifnot(identical(levels$object, c("merger", "policy")), all(is.na(levels$delta)))
equal(levels$post, c(weighted.mean(price(base), quantity(base)), weighted.mean(p, q)))
cat("Merger, mixed tariff and subsidy, receipts, profits and comparison levels passed.\n")

# Separate importers keep free licenses. Matching the quantities sold
# under a tariff should transfer government receipts to their profits,
# with no change in prices, quantities, costs or consumer welfare.
b <- antitrust::beer
imports <- b$product %in% c("OTHER-LITE", "OTHER-REG")
beer_fit <- with(b, calibrate("logit", "bertrand", prices = prices,
    shares = shares, margins = margins, ownerPre = ownerPre,
    labels = product, insideSize = 100))
tax <- simulate(trade::as_trade_fit(beer_fit), tariffPost = .2 * imports)
accounts <- trade::tariff_accounts(tax)
limits <- ifelse(imports, accounts$q / (100 * b$shares), Inf)
quota <- simulate(trade::as_trade_fit(beer_fit, policy = "quota"), quotaPost = limits)
stopifnot(sum(imports) == 2L, all(limits[imports] < 1))
equal(quota@pricePost, accounts$price)
equal(quantity(quota), accounts$q)
rent <- .2 * imports * accounts$price * accounts$q
expected <- (accounts$price - quota@mcPre) * accounts$q
equal(expected - accounts$producer_profit, rent)
quota_detail <- compare(quota, market = FALSE, outcomes = "profit")
equal(quota_detail$post, expected)
equal(compare(quota, outcomes = "profit")$post, sum(expected))
cat("Free quota licenses transfer matched tariff receipts to producer profits.\n")
