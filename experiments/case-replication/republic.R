source("experiments/case-replication/check.R")
library(vertical)
data("republicSantek", package = "vertical")
d <- republicSantek
u <- d$disposal
v <- d$collection
p <- d$collectionPrice
w <- d$disposalPrice
external <- u != v
stopifnot(!anyDuplicated(data.frame(u, v)), sum(d$volume) == 578)
close_enough <- function(x, y) {
  stopifnot(length(x) == length(y), max(abs(x - y)) < 1e-5)
}

# Solve for each owner's operating profit per potential ton. With flat Logit
# every collection markup equals t plus its owner's profit. External disposal
# markups equal the supplier's profit plus its fitted bargaining odds times t.
profits <- function(s, up, down, t, premium, observed = FALSE) {
  owners <- union(up, down)
  h <- vapply(owners, function(owner) {
    retail <- down == owner
    negotiated <- up == owner & !retail
    own <- sum(s[retail])
    extra <- if (observed) 0 else sum(s[negotiated])
    (own * t + sum(s[negotiated] * premium[negotiated])) / (1 - own - extra)
  }, numeric(1))
  list(up = unname(h[up]), down = unname(h[down]))
}

run <- function(outside, margin) {
  s <- (1 - outside) * d$volume / sum(d$volume)
  targets <- d$collectionMargin
  targets[!is.na(targets)] <- margin

  # Independent one-dimensional fit. Within each supplier, observed external
  # margins are identical, so the unconstrained premium is common too.
  objective <- function(t, return_premium = FALSE) {
    h <- profits(s, u, v, t, d$disposalMargin, observed = TRUE)
    raw <- d$disposalMargin - h$up
    for (owner in unique(u[external])) {
      values <- unique(raw[u == owner & external])
      stopifnot(length(values) == 1)
      raw[u == owner] <- values
    }
    premium <- pmax(t / 99, pmin(99 * t, raw))
    if (return_premium) return(premium)
    errors <- (raw - premium) * s / (1 - s)
    sum(errors[external]^2) + sum((targets - t - h$down)^2, na.rm = TRUE)
  }
  t <- optimize(objective, c(1, 100), tol = 1e-10)$minimum
  premium <- objective(t, TRUE)
  implied <- function(shares, up, down) {
    h <- profits(shares, up, down, t, premium)
    list(up = ifelse(up == down, 0, premium + h$up), down = t + h$down)
  }
  m <- implied(s, u, v)
  cu <- w - m$up
  cd <- p - w - m$down
  fit <- vertical::calibrate("logit", shares = s, prices = p, insideSize = 1,
    margins = targets / p,
    ownerPre = v, pricesUp = w, ownerPreUp = u, constrain = "wholesaler",
    marginsUp = ifelse(external, d$disposalMargin / w, NA_real_))
  close_enough(calcMC(fit)$up, cu)
  close_enough(calcMC(fit)$down, cd)
  close_enough(-1 / fit@parameters$down$alpha, t)

  # Reassign whole Santek tiers. A common independent buyer restores
  # the original ownership partition. Separate buyers break integration.
  scenario <- function(name, buyer_up, buyer_down) {
    up <- ifelse(u == "Santek", buyer_up, u)
    down <- ifelse(v == "Santek", buyer_down, v)
    mass <- function(price) s * exp((p - price) / t)
    shares <- function(price) mass(price) / (outside + sum(mass(price)))
    residual <- function(price) {
      marks <- implied(shares(price), up, down)
      price - cu - cd - marks$up - marks$down
    }
    root <- nleqslv::nleqslv(p, residual, method = "Newton", control = list(ftol = 1e-10))
    stopifnot(max(abs(root$fvec)) < 1e-7)
    price <- root$x
    q <- shares(price)
    fee <- cu + implied(q, up, down)$up
    deal <- vertical::simulate(fit, vertical::counterfactual(
      ownership = list(up = up, down = down)))
    close_enough(calcShares(deal, FALSE), q)
    close_enough(calcPrices(deal, FALSE)$down, price)
    close_enough(calcPrices(deal, FALSE)$up, fee)
    harm <- -t * log(outside + sum(mass(price))) / (1 - outside)
    close_enough(CV(deal), harm)

    # Withdraw each external link and redistribute its demand. Both parties
    # lose profit, in the calibrated ratio, counting both tiers of each firm.
    for (i in which(up != down)) {
      lost <- q - replace(q, i, 0) / (1 - q[i])
      gain <- function(owner) sum(lost * ((up == owner) * (fee - cu) +
        (down == owner) * (price - fee - cd)))
      seller <- gain(up[i])
      buyer <- gain(down[i])
      stopifnot(seller > 0, buyer > 0)
      close_enough(seller / buyer, premium[i] / t)
    }
    pct <- function(a, b, weights = q) {
      100 * (weighted.mean(b, weights) / weighted.mean(a, s) - 1)
    }
    continuing <- external & up != down
    data.frame(outside, margin, scenario = name, disposal_pct = pct(w, fee),
      collection_pct = pct(p, price), disposal_fixed_pct = pct(w, fee, s),
      collection_fixed_pct = pct(p, price, s),
      continuing_fee_pct = 100 * (sum((s * fee)[continuing]) / sum((s * w)[continuing]) - 1),
      harm_per_initial_ton = harm,
      santek_weight = t / (t + premium[which(u == "Santek")[1]]),
      max_disposal_margin_gap = max(abs(m$up - d$disposalMargin)))
  }
  rbind(scenario("merger", "Republic", "Republic"),
        scenario("sell_collection", "Republic", "Buyer"),
        scenario("sell_disposal", "Buyer", "Republic"),
        scenario("sell_both_separately", "Buyer", "Other"),
        scenario("sell_both_together", "Buyer", "Buyer"))
}
results <- rbind(run(0, 44), run(0.1, 44), run(0, 33), run(0, 34), run(0, 55))
check_case(results, "republic", tolerance = 1e-5)

# The May 2022 script uses normalized reported shares and imputed Bertrand
# collection prices. Recover the equilibrium independently of the old S4 API.
historical <- function(bundled = FALSE, bound = 1) {
  supplier <- c("Republic", rep(c("Santek", "WasteConn"), each = 4))
  collector <- c("Republic", "Republic", "Santek", "WM-ADS", "Regional",
                 "Republic", "WasteConn", "WM-ADS", "Regional")
  stopifnot(all(u == supplier), all(v == collector))
  mass <- c(284, 59, 376, 53, 53, 33, 83, 30, 30)
  s <- mass / sum(mass)
  tons <- sum(c(164728, 34008, 217727, 30492, 30492, 19289, 47786, 17294, 17294))
  cd <- c(93.02, 93.02, 73.77, 148.12, 148.12, 93.02, 62.61, 148.12, 148.12)
  price <- c(96, rep(36.41, 4), rep(25, 4))
  w0 <- ifelse(external, price, .44 * price)
  t <- 44.09 * (1 - sum(s[v == "Republic"]))
  # A negative unconstrained premium sets the buyer weight to its upper
  # bound of one. Recover the other supplier's odds from its external margin.
  target <- ifelse(external, .56 * price, 0)
  if (bundled) {
    s <- d$volume / sum(d$volume)
    tons <- sum(d$volume) * 1000
    t <- 44 * (1 - sum(s[v == "Republic"]))
    w0 <- w
    target <- d$disposalMargin
  }
  h <- profits(s, u, v, t, target, observed = TRUE)
  premium <- pmax(target - h$up, t*(1/bound-1))
  if (!bundled) stopifnot(premium[2] == 0, abs(t/(t+premium[6]) - .731731) < 2e-6)
  markups <- function(q, up, down) {
    h <- profits(q, up, down, t, premium)
    list(up = ifelse(up == down, 0, premium + h$up), down = t + h$down)
  }
  m <- markups(s, u, v)
  cu <- w0 - m$up
  p0 <- cd + w0 + m$down
  merged <- function(x) ifelse(x == "Santek", "Republic", x)
  solve_prices <- function(initial) {
    volume <- function(p) s * exp((initial - p)/t)
    q <- function(p) volume(p)/sum(volume(p))
    # Hold fitted margins fixed when substituting a different baseline price.
    residual <- function(p) {
      z <- markups(q(p), merged(u), merged(v))
      p - initial - (z$up - m$up) - (z$down - m$down)
    }
    post <- nleqslv::nleqslv(initial, residual, control = list(ftol = 1e-10))
    stopifnot(max(abs(post$fvec)) < 1e-7)
    p1 <- post$x
    q1 <- q(p1)
    z <- markups(q1, merged(u), merged(v))
    benefit <- function(x, y) tons * sum(q1*y-s*x) / 1e6
    c(disposal = 100*(sum(q1*(cu+z$up))/sum(s*w0)-1),
      collection = 100*(sum(q1*p1)/sum(s*initial)-1),
      harm = -t * log(sum(volume(p1))) * tons / 1e6,
      upstream = benefit(m$up, z$up), downstream = benefit(m$down, z$down))
  }
  if (bundled) return(solve_prices(p))
  ans <- rbind(bertrand = solve_prices(p0), printed_prices = solve_prices(p))
  print(ans)
  ans
}
archive <- historical()
# Compare with the archived simulation run before rounding. Its numerical
# optimizer differs slightly from the direct inversion above.
stopifnot(max(abs(archive[1, ] - c(-2.771589, 12.46004, 15.597700, 1.437056, 11.693100))) < 1e-4,
          max(abs(archive[1, -2] - archive[2, -2])) < 1e-6,
          abs(archive[2, "collection"] - 13.26367) < 1e-4)
benefits <- archive[1, c("upstream", "downstream")]
# The old summary prints components separately, e.g. 1437056 and 1.2e+07.
stopifnot(round(sum(benefits), 2) == 13.13,
          round(benefits[1] + signif(benefits[2], 2), 1) == 13.4)

# Move to the other Table 2 inputs, then apply the .99 bound at fixed
# demand scale. The last step to results[1, ] is joint refitting.
bridge <- rbind(rounded = historical(TRUE), capped = historical(TRUE, .99))
stopifnot(max(abs(bridge[, "disposal"] - c(-2.964499, -3.175633))) < 1e-5,
          max(abs(bridge[, "collection"] - c(13.277108, 13.259168))) < 1e-5,
          max(abs(bridge[, "harm"] - c(15.604135, 15.598410))) < 1e-5)
print(bridge)
