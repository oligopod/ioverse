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
