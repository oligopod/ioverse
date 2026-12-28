# Cross-check the linked-control, disagreement and local-response identities.
library(vertical)
near <- function(a, b, tol = 1e-6) {
  stopifnot(identical(dim(a), dim(b)), length(a) == length(b),
            all(is.finite(a)), all(is.finite(b)), max(abs(a - b)) < tol)
}

# The four links have one internal sale, one external purchase, one
# external supply contract and one unrelated sale after integration.
s0 <- .8 * c(.163, .088, .749 * c(.4, .6))
seller <- rep(c("A", "B"), 2)
buyer <- rep(c("X", "Y"), each = 2)
post <- rep(c("A", "Y"), each = 2)
markup <- 500 / (1 - ave(s0, buyer, FUN = sum))
four <- function(chain, objective) {
  fit <- calibrate("logit", prices = rep(3000, 4), shares = s0,
    margins = markup / 3000, ownerPre = buyer, pricesUp = rep(1500, 4),
    marginsUp = rep(.3, 4), ownerPreUp = seller, constrain = "wholesaler",
    chain_level = chain, retailer_objective = objective)
  simulate(fit, counterfactual(ownership = list(down = post)))
}
retail <- four("retailer", "consolidated")
before <- vertical:::.vertical_market(retail, TRUE)
after <- vertical:::.vertical_market(retail, FALSE)
owners <- function(x) outer(c("A", "B", "X", "Y"), x, "==") * 1
for (pre in c(TRUE, FALSE)) {
  control <- owners(if (pre) buyer else post)
  market <- if (pre) before else after
  near(market$od, crossprod(control))
  near(market$v, crossprod(control, owners(seller)))
}

# Compute derivatives directly from independent Logit profits, starting
# from observed shares. Recover the package gradient from its scaled FOC.
p0 <- rep(3000, 4)
w0 <- rep(1500, 4)
mass <- function(p) s0 * exp(-(p - p0) / 500)
demand <- function(p) mass(p) / (1 - sum(s0) + sum(mass(p)))
gradient <- function(m, w) {
  vertical:::.vertical_foc(m, c(w, p0))$down * s0 * (1 - s0) / 500
}
derivative <- function(d, w) {
  profit <- function(p, firm) {
    sum(demand(p) * ((seller == firm) * (w - before$cu) +
                      (d == firm) * (p - w - before$cd)))
  }
  vapply(1:4, function(i) {
    h <- .01 * diag(4)[, i]
    (profit(p0 + h, d[i]) - profit(p0 - h, d[i])) / .02
  }, numeric(1))
}
near(before$cu, after$cu)
near(before$cd, after$cd)
near(gradient(before, w0), derivative(buyer, w0))
delta <- gradient(after, w0) - gradient(before, w0)
near(delta, derivative(post, w0) - derivative(buyer, w0))
near(gradient(after, w0 + c(100, 0, 0, 0)), gradient(after, w0))
shift <- gradient(after, w0 + c(0, 0, 100, 0)) - gradient(after, w0)
near(shift[1:2], 100 * s0[1:2] * s0[3] / 500)
stopifnot(delta[1] < 0, delta[2] > 0, all(shift[1:2] > 0))
# Weight two investors' profits directly. Distinct financial rights and
# control make a swapped cross-product or a second denominator detectable.
control <- c(.7, .3)
down <- rbind(c(.6, .1, .2, .3), c(.4, .9, .8, .7))
up <- rbind(c(.2, .8, .7, .4), c(.8, .2, .3, .6))
own <- sum(control * down[, 1])
portfolio <- function(p) {
  profits <- up %*% ((w0 - before$cu) * demand(p)) +
    down %*% ((p - w0 - before$cd) * demand(p))
  sum(control * profits) / own
}
slope <- s0[1] * (s0 - c(1, 0, 0, 0)) / 500
predicted <- s0[1] + sum(slope * (drop(control %*% up) * (w0 - before$cu) +
  drop(control %*% down) * (p0 - w0 - before$cd))) / own
step <- c(.01, 0, 0, 0)
near(predicted, (portfolio(p0 + step) - portfolio(p0 - step)) / .02)

# Full bargaining. Remove the focal product from the choice set, retaining
# the outside option, and value every surviving link at fixed prices.
full <- four("full", "divisional")
p <- full@down@pricePost
w <- full@up@pricePost
cu <- full@up@mcPost
cd <- full@down@mcPost
power <- full@up@bargpowerPost
s <- demand(p)
near(s, calcShares(full, pre = FALSE))
near(w[1], cu[1])
for (i in which(post != seller)) {
  wt <- mass(p)
  wt[i] <- 0
  without <- wt / (1 - sum(s0) + sum(wt))
  recaptured <- function(firm) {
    margins <- (seller == firm) * (w - cu) + (post == firm) * (p - w - cd)
    sum((without - s)[-i] * margins[-i]) / s[i]
  }
  A <- recaptured(seller[i])
  B <- recaptured(post[i])
  l <- power[i]
  net <- p[i] - cu[i] - cd[i] - A - B
  gains <- c(w[i] - cu[i] - A, p[i] - w[i] - cd[i] - B)
  stopifnot(0 < l, l < 1, net > 0, all(gains > 0))
  near(gains, c(1 - l, l) * net, 1e-4)
  near(w[i], l * (cu[i] + A) + (1 - l) * (p[i] - cd[i] - B), 1e-4)
  stopifnot(abs(l * A - (1 - l) * B) > 1)
  # Higher seller recapture can leave a formal root with negative gains.
  A <- A + net + 1
  trial <- l * (cu[i] + A) + (1 - l) * (p[i] - cd[i] - B)
  bad <- c(trial - cu[i] - A, p[i] - trial - cd[i] - B)
  near(l * bad[1], (1 - l) * bad[2])
  stopifnot(all(bad < 0))
}

# Two isolated bargaining pairs interact through retail substitution.
s <- c(.15, .2)
power <- c(.4, .65)
u <- c(1, 1.2)
d <- c(.5, .6)
md <- 1 / (1 - s)
mu <- (1 - power) / power * md
w <- u + mu
p <- w + d + md
fit <- calibrate("logit", prices = p, shares = s, margins = md / p,
  ownerPre = c("D1", "D2"), pricesUp = w, marginsUp = mu / w,
  ownerPreUp = c("U1", "U2"), insideSize = 35, constrain = "pair")
prices <- function(shock) {
  # The positive half-step intentionally raises marginal cost.
  x <- withCallingHandlers(
    simulate(fit, counterfactual(costs = list(up = shock, down = c(0, 0)))),
    warning = function(w) {
      if (any(shock > 0) && grepl("positive values of 'mcDelta' imply an INCREASE",
                                 conditionMessage(w), fixed = TRUE))
        invokeRestart("muffleWarning")
    }
  )
  near(x@up@bargpowerPost, power)
  near(x@up@mcPost, u * (1 + shock))
  c(x@down@pricePost, x@up@pricePost)
}
h <- 1e-4
observed <- vapply(1:2, function(i) {
  shock <- diag(2)[, i] * h
  (prices(shock) - prices(-shock)) / (2 * h * u[i])
}, numeric(4))
a <- (1 - s) * (power * (1 - s) + s)
cross <- prod(s)
rhs <- (1 - s)^2 * power
determinant <- prod(a) - cross^2
stopifnot(determinant > 0)
dp <- matrix(c(a[2], cross, cross, a[1]), 2) %*% diag(rhs) / determinant
dw <- diag(power) + diag(1 - power) %*% dp
near(observed, rbind(dp, dw), 1e-5)
message("Vertical control, disagreement and pass-through checks passed")
