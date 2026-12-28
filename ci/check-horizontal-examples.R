# From the ioverse root run Rscript --vanilla ci/check-horizontal-examples.R
library(antitrust)

near <- function(observed, expected, tolerance = 1e-8) {
  stopifnot(length(observed) > 0L, length(observed) == length(expected),
            all(is.finite(c(observed, expected))),
            max(abs(observed - expected)) < tolerance)
}

# Reuse the observed market in antitrust's Workflow guide.
p <- c(2, 2.2, 2.5)
s <- c(.35, .25, .20)
fit <- calibrate("logit", "bertrand", prices = p, shares = s,
                 margins = c(.40, .35, .30), ownerPre = LETTERS[1:3],
                 labels = paste0("Prod", 1:3), insideSize = 100)

# Remove A and C together at the original prices. A new price equilibrium
# would mix substitution from removal with substitution from repricing.
fixed <- fit@model
fixed@pricePost <- fixed@pricePre
fixed@subset <- c(FALSE, TRUE, FALSE)
before <- calcShares(fixed, pre = TRUE, revenue = FALSE)
after <- calcShares(fixed, pre = FALSE, revenue = FALSE)
near(before, s)
near(after, c(0, 5/9, 0))
lost <- sum(before[!fixed@subset])
gains <- c(B = unname(after[2] - before[2]), outside = sum(before) - sum(after))
near(gains / lost, c(5/9, 4/9))
near(sum(gains), lost)
# vertical computes each link loss as a change in shares. Recompute on the
# remaining market before each loss. With prices fixed either order agrees.
for (removals in list(c(1L, 3L), c(3L, 1L))) {
  current <- before
  for (j in removals) {
    change <- vertical:::.vertical_demand_terms(current, coef(fit)$alpha)$diversion
    current <- current + change[j, ]
  }
  near(current, after)
}
print(data.frame(share_gain = gains, fraction_of_lost_sales = gains / lost))

# A symmetric budget-share system with non-proportional diversion.
# Industry elasticity -1 leaves nominal expenditure constant.
w <- c(.40, .35, .25)
B <- matrix(c(-.40, .23, .17,
               .23,-.44, .21,
               .17, .21,-.38), 3, 3)
D <- -t(B) / diag(B)
own <- diag(B) / w - 1
general <- aids(shares = w, margins = -1 / own, prices = p, diversions = D,
                ownerPre = LETTERS[1:3], ownerPost = c("A", "A", "C"),
                mktElast = -1, priceStart = numeric(3))
proportional <- pcaids(shares = w, knownElast = own[1], mktElast = -1,
                      prices = p, ownerPre = LETTERS[1:3],
                      ownerPost = c("A", "A", "C"), priceStart = numeric(3))

# Test the restrictions on fitted slopes and actual public share responses.
# Set price changes directly in copies to compare a common log-price shift.
for (model in list(general, proportional)) {
  slope <- model@slopes
  near(elast(model, market = TRUE), -1, 1e-4)
  near(elast(model)[1, 1], -2, 1e-4)
  near(colSums(slope), numeric(3))
  near(rowSums(slope), numeric(3))
  near(slope, t(slope))
  # Common unit expenditure elasticity. Weight each compensated row by w_i.
  compensated <- w * (elast(model) + matrix(w, 3, 3, byrow = TRUE))
  near(compensated, t(compensated))
  shares_at <- function(log_change) {
    model@priceDelta <- expm1(log_change)
    calcShares(model, pre = FALSE, revenue = TRUE)
  }
  change <- c(.04, -.01, .03)
  near(shares_at(change), w + drop(slope %*% change))
  near(sum(shares_at(change)), 1)
  near(shares_at(change + log(1.2)), shares_at(change))
}
near(general@slopes, B, 1e-4)
near(diversion(general, revenue = TRUE), D)
near(diversion(proportional, revenue = TRUE)[1, 2], w[2] / (1 - w[1]))
# Keep column sums at zero while moving one percentage point of slope
# between two rows. Adding-up alone cannot detect this failure.
broken <- general@slopes
broken[1:2, 3] <- broken[1:2, 3] + c(.01, -.01)
near(colSums(broken), numeric(3))
stopifnot(max(abs(rowSums(broken))) > .009, max(abs(broken - t(broken))) > .009)
print(c(AIDS = unname(diversion(general)[1, 2]),
        PCAIDS = unname(diversion(proportional)[1, 2])))

# Check cost-relative CMCR for A buying B. Use fitted costs throughout.
deal <- c(Prod2 = "A")
merged <- simulate(fit, counterfactual(ownership = deal))
cuts <- cmcr(merged, rel = "cost")
stopifnot(setequal(names(cuts), c("Prod1", "Prod2")))
cost <- calcMC(merged, pre = TRUE)
# At unchanged shares the merged firm requires one common dollar markup.
markup <- -1 / (coef(fit)$alpha * (1 - sum(s[1:2])))
expected_cost <- c(p[1:2] - markup, cost[3])
near(cuts[c("Prod1", "Prod2")], 100 * (1 - expected_cost[1:2] / cost[1:2]), 1e-5)
restored <- simulate(fit, counterfactual(ownership = deal, costs = -cuts / 100))
near(calcMC(restored, pre = FALSE), expected_cost, 1e-6)
near(calcPrices(restored, pre = FALSE), p, 1e-6)
checks <- checkEquilibrium(restored, level = "full")
post <- checks[checks$stage == "post", ]
stopifnot(all(c("stationarity", "profit_gradient", "curvature") %in% post$check),
          sum(post$check == "curvature") == 2L,
          all(post$status == "pass"))
print(cuts)
print(post)
