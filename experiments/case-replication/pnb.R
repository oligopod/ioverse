source("experiments/case-replication/check.R")
library(antitrust)
data("pnb", package = "antitrust")

# If available, reconstruct every row from the original banking panel.
panel <- Sys.getenv("PNB_PANEL")
if (nzchar(panel)) {
  stopifnot(unname(tools::md5sum(panel)) == "1bf51713b85fc3487a022d74aa1ba453")
  src <- new.env()
  load(panel, envir = src)
  event <- subset(src$simdata, event_id == 1 & as.character(year) == "1960")
  ids <- as.character(event$tophold)
  i <- match(pnb$ownerPre, ids)
  stopifnot(length(ids) == 39, !anyDuplicated(ids), !anyNA(i),
            all(event$bank_name[i] == pnb$bank),
            all(event$total_deposits[i] == pnb$quantities),
            all(event$rate_deposits[i] == pnb$prices),
            max(abs(event$selected_margin_level[i] / pnb$prices - pnb$margins)) < 1e-10)
  message("Verified all 39 banks against the banking panel.")
} else message("Using bundled data only. Set PNB_PANEL to check source rows.")

parties <- match(c("298816", "889018"), pnb$ownerPre)
post <- replace(pnb$ownerPre, parties[2], "298816")
r <- pnb$prices
size <- sum(pnb$quantities) # $ million
stopifnot(nrow(pnb) == 39, !anyNA(parties), !anyDuplicated(pnb$ownerPre),
          identical(post, pnb$ownerPost), attr(pnb, "insideSize") == size * 1e6)
near <- function(x, y, tol = 1e-6) {
  stopifnot(length(x) == length(y), all(is.finite(x)), all(abs(x - y) < tol))
}

# For each owner solve log(S_f) + 1/(1-S_f) = log(s0 * W_f)
# where W_f sums exp(intercept + alpha * value) over its offers.
# The unique outside share then clears the market.
rate_game <- function(intercept, v, owner, alpha) {
  w <- exp(intercept + alpha * v)
  total <- tapply(w, owner, sum)
  shares <- function(out) vapply(total, function(a)
    uniroot(function(x) log(x) + 1/(1-x) - log(out*a),
            c(1e-15, 1-1e-12), tol = 1e-13)$root, numeric(1))
  out <- uniroot(function(x) x + sum(shares(x)) - 1, c(1e-6, 1), tol = 1e-13)$root
  S <- unname(shares(out)[owner])
  list(rates = v - 1/(alpha * (1-S)), shares = S * w / total[owner], out = out)
}

scenario <- function(outside, calibration = "all", offer = "two", quantity = FALSE) {
  s <- (1-outside) * pnb$quantities / size
  b <- 1/(1-s)
  factor <- if (quantity) 1 + s/outside else b
  # Project the observed markdown ratios onto the model-implied regressor.
  used <- if (calibration == "parties") parties else seq_along(s)
  x <- (if (calibration == "fixed") b else factor)[used] / r[used]
  alpha <- sum(x*x) / sum(x * pnb$margins[used])
  ratio <- factor / (alpha*r)
  v <- r + factor/alpha
  intercept <- log(s/outside) - alpha*r
  if (quantity) {
    # Independent Logit Cournot stress. Firm odds U_f = S_f / s0 solve
    # U_f * exp(U_f) = sum_j exp(intercept_j + alpha*v_j - 1).
    w <- exp(intercept + alpha*v - 1)
    odds <- vapply(tapply(w, post, sum), function(a)
      uniroot(function(u) u*exp(u) - a, c(0, a), tol = 1e-13)$root, numeric(1))
    out <- 1/(1+sum(odds))
    rates <- v - (1+odds[post])/alpha
    q <- out * exp(intercept + alpha*rates)
    near(1-sum(q), out)
    # Check each quantity against its owner's entire portfolio profit.
    for (j in seq_along(q)) {
      own <- post == post[j]
      profit <- function(scale) {
        y <- replace(q, j, scale * q[j])
        price <- (log(y/(1-sum(y))) - intercept)/alpha
        sum(y[own] * (v[own] - price[own]))
      }
      h <- 1e-4
      near((profit(1+h) - profit(1-h))/(2*h*q[j]), 0)
      stopifnot(max(profit(.99), profit(1.01)) < profit(1))
    }
    after <- rates[parties]
  } else {
    fit <- calibrate("logit", "bertrand", prices = r, shares = s,
      margins = pnb$margins, weights = as.numeric(seq_along(s) %in% used),
      ownerPre = pnb$ownerPre, labels = pnb$bank, output = FALSE,
      insideSize = attr(pnb, "insideSize"))
    near(coef(fit)$alpha, alpha)
    near(calcMargins(fit, level = FALSE), ratio)
    near(calcPrices(fit), r)
    near(calcShares(fit), s)
    near(calcMC(fit), v)
    owner <- post
    labels <- pnb$bank
    combine <- FALSE
    if (offer != "two") {
      a <- intercept[parties]
      merged <- if (offer == "default") max(a) else log(sum(exp(a)))
      combine <- if (offer == "default") TRUE else list(meanval = merged)
      intercept <- c(intercept[-parties], merged)
      v <- c(v[-parties], max(v[parties]))
      owner <- c(owner[-parties], "298816")
      labels <- c(labels[-parties], paste(labels[parties], collapse = " + "))
    }
    answer <- rate_game(intercept, v, owner, alpha)
    deal <- simulate(fit, counterfactual(ownership = post, combine = combine))
    near(calcPrices(deal, pre = FALSE)[labels], answer$rates)
    near(calcShares(deal, pre = FALSE)[labels], answer$shares)
    out <- answer$out
    after <- if (offer == "two") answer$rates[parties] else rep(tail(answer$rates, 1), 2)
  }
  loss <- size/(1-outside) * log(out/outside) / alpha / 100
  if (!quantity) near(CV(deal)/1e8, loss, 1e-5)
  change <- 100 * (after - r[parties])
  data.frame(outside, conduct = if (quantity) "Cournot" else "Bertrand",
             calibration, offer, alpha, ratio_rmse = sqrt(mean((ratio-pnb$margins)^2)),
             pnb_ratio = ratio[parties[1]], girard_ratio = ratio[parties[2]],
             pnb_bp = change[1], girard_bp = change[2], outside_post = out,
             loss_millions = loss, negative_rate = as.integer(any(after < 0)),
             row.names = NULL)
}

results <- do.call(rbind, lapply(c(.10, .25, .46362, .60), function(z)
  rbind(scenario(z), scenario(z, offer = "default"), scenario(z, offer = "pooled"),
        scenario(z, calibration = "parties"), scenario(z, "fixed", quantity = TRUE),
        scenario(z, quantity = TRUE))))
check_case(results, "pnb", tolerance = 1e-5)
