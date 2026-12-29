# From the ioverse root: Rscript --vanilla ci/check-inference-examples.R
# Two deterministic examples. No Stan compilation, posterior sampling or network.
near <- function(x, y, tol = 1e-8) {
  stopifnot(length(x) > 0, length(x) == length(y), all(is.finite(c(x, y))),
            max(abs(as.numeric(x) - as.numeric(y))) < tol)
}

# Selection versus repricing. Product A's owner takes on additional debt.
# Baseline participation is uniform. Repricing changes its distribution.
local({
  fit <- antitrust::calibrate_model(financial::model_spec("debt"),
    prices = rep(10, 3), shares = c(.3, .3, .4), margins = c(.5, NA, NA),
    productID = c("A", "B", "C"), ownerPre = c("1", "2", "3"),
    debtPre = rep(.5, 3), density = "uniform", mktSize = 1)
  changed <- antitrust::simulate(fit, debtPost = c(B = .5, C = .5, A = .6))
  m <- changed@model
  i <- match("A", m@productID)
  near(c(m@debtPre[i], m@debtPost[i]), c(.5, .6))
  # Restore all baseline prices in a copy to isolate selection.
  fixed <- m
  fixed@pricePost <- m@pricePre
  near(m@mcPre, m@mcPost)
  measure <- function(model, pre) {
    p <- if (pre) model@pricePre[i] else model@pricePost[i]
    debt <- if (pre) model@debtPre[i] else model@debtPost[i]
    inside <- antitrust::calcShares(model, pre, insideOnly = TRUE)[i]
    adjusted <- antitrust::calcShares(model, pre)[i]
    a <- debt / ((p - model@mcPre[i]) * inside)
    stopifnot(a > 0, a < 1)
    if (pre || identical(model@pricePost, model@pricePre)) {
      expected <- (2 / 3) * (1 - a^3) / (1 - a^2)
    } else {
      # With fixed outside utility, the inside odds scale by rho.
      # Differentiate the inverse map to get the repriced density.
      base <- antitrust::calcShares(model, TRUE, insideOnly = TRUE)
      delta <- model@pricePost - model@pricePre
      rho <- sum(base * exp(model@slopes$alpha * delta))
      density <- function(x) rho / (rho + (1 - rho) * x)^2
      moment <- function(k) integrate(function(x) x^k * density(x),
                                      a, 1, rel.tol = 1e-10)$value
      expected <- moment(2) / moment(1)
    }
    near(adjusted, inside * expected)
    c(price = unname(p), conditional = unname(inside), adjusted = unname(adjusted))
  }
  out <- rbind(original = measure(m, TRUE), fixed = measure(fixed, FALSE),
               repriced = measure(m, FALSE))
  near(out[1, 1:2], out[2, 1:2])
  near(out[1:2, 3], c(13 / 60, 39 / 175))
  stopifnot(out[2, 3] > out[3, 3], out[3, 3] > out[1, 3], out[3, 1] > out[1, 1])
  print(out)
})

# In a pilot market, two Logit slopes explain three observed inside shares.
# A separate merger market inherits the slope. No costs or margins enter
# the pilot likelihood. Equal prior odds yield exact posterior odds of 2:1.
local({
  ab <- asNamespace("antitrustBayes")
  price <- c(3, 3.2, 3.1)
  alpha <- c(1.5, 2.5)
  shares <- exp(c(.1, -.1, 0))
  shares <- shares / sum(shares)
  margins <- c(.2, .3, .4)
  cell <- rep(1L, 3)
  H <- ab$.relative_share_basis(cell)
  prepare <- function(prep, units, observed = rep(TRUE, 3)) {
    d <- prep(prices = price, quantities = shares * units, margins = margins,
              market = cell, year = cell, group = 1:3, supply_model = 1L,
              market_side = "output", use_cutoff = FALSE, use_rho = TRUE,
              use_hmt = FALSE, margin_observed = observed, priors = list())
    near(d$margin_idx, which(observed))
    log_inverse <- d$log_marginNormInv[d$margin_idx]
    near(log_inverse, -log(margins[observed]))
    near(d$log_shareIn, log(shares))
    list(x = drop(crossprod(H, as.numeric(d$log_shareIn))),
         margin_jacobian = exp(sum(log_inverse)))
  }
  full <- prepare(ab$prepare_stan_data, 100)
  partial <- prepare(ab$prepare_stan_data, 100, c(TRUE, TRUE, FALSE))
  x <- full$x
  near(x, prepare(ab$prepare_ces_stan_data, 1000)$x)
  near(x, partial$x)
  near(x, c(.2 / sqrt(2), 0))
  # Common normalization cancels only for the same observed coordinates.
  log_j <- -log(sqrt(3) * prod(shares))
  near(full$margin_jacobian / partial$margin_jacobian, 2.5)

  total <- sqrt(.02 / log(2))
  score <- function(a, f) {
    noise <- total * sqrt(f)
    quality <- total * sqrt(1 - f)
    # Differentiate (log s, q) in (T, logit f) at this pilot's scales.
    jac <- rbind(c(1 / total, (1 - f) / 2), c(quality / total, -quality * f / 2))
    near(abs(det(jac)), quality / (2 * total))
    residual <- log(shares) + a * price
    fit <- ab$.relative_share_gaussian(residual, noise^2, 1:3, cell, cell,
                                        quality, return_moments = TRUE)
    # Equal observation variances give scalar shrinkage on both contrasts.
    expected <- (1 - f) * (residual - mean(residual))
    near(fit$conditional_mean, expected)
    z <- x + a * drop(crossprod(H, price))
    near(fit$log_density, sum(dnorm(z, sd = total, log = TRUE)))
    c(log_density = fit$log_density, quality_A = fit$conditional_mean[1])
  }
  low <- vapply(alpha, score, numeric(2), f = .25)
  high <- vapply(alpha, score, numeric(2), f = .75)
  near(low[1, ], high[1, ])
  near(low[2, ], 3 * high[2, ])
  near(exp(low[1, 1] - low[1, 2]), 2)

  # Use the same slope IDs for the likelihood and the price forecasts.
  market <- antitrustBayes::bayes_market(
    prices = price, quantities = c(20, 15, 10), margins = rep(.2, 3),
    group = c("a", "b", "c"), labels = c("A", "B", "C"),
    market_side = "output", outside_price = 1, insideSize = 45)
  fit <- antitrustBayes::bayes_specify(
    antitrustBayes::bayes_params(alpha = alpha, s0 = .2, supply_model = 1L), market)
  merger <- antitrust::counterfactual(ownership = c("a", "a", "c"))
  sim <- antitrust::simulate(fit, merger, n_draws = 2L, mc.cores = 1L, seed = 42L)
  ids <- antitrustBayes::simulation_diagnostics(sim)$draws
  stopifnot(all(ids$success), identical(sort(as.integer(ids$draw)), 1:2))
  row <- ids$row[match(1:2, ids$draw)]
  pre <- sim@price_pre[[1]][row, "A"]
  post <- sim@price_post[[1]][row, "A"]
  effect <- 100 * (post / pre - 1)
  # Recover marginal costs from premerger Logit first-order conditions
  # and independently check the joint A-B markup at the new prices.
  s <- .8 * c(20, 15, 10) / 45
  for (k in seq_along(alpha)) {
    near(sim@price_pre[[1]][row[k], c("A", "B", "C")], price)
    mc <- price - 1 / (alpha[k] * (1 - s))
    p <- sim@price_post[[1]][row[k], c("A", "B", "C")]
    mass <- s * exp(-alpha[k] * (p - price))
    q <- mass / (.2 + sum(mass))
    portfolio <- c(rep(sum(q[1:2]), 2), q[3])
    near(p - mc, 1 / (alpha[k] * (1 - portfolio)), 1e-5)
  }
  near(effect, c(10.06121, 6.03673), 1e-3)
  print(data.frame(alpha, quality_low_noise = low[2, ], quality_high_noise = high[2, ],
                   price_change_pct = effect))

  # Replication represents exact discrete probabilities, without resampling.
  for (prior in list(c(1, 1), c(1, 3))) {
    weight <- prior * exp(low[1, ] + log_j)
    count <- prior * c(2, 1)
    near(weight / sum(weight), count / sum(count))
    draws <- rep(effect, count)
    decision <- antitrustBayes::merger_decision(draws, threshold = 8)
    near(decision$probability_harm, count[1] / sum(count))
    stopifnot(decision$challenge == (count[1] > count[2]))
    tie <- antitrustBayes::merger_decision(draws, 8, count[1], count[2])
    stopifnot(!tie$challenge)
    regret <- antitrustBayes::decision_regret(rep(decision$challenge, length(draws)),
                                              draws, threshold = 8)
    near(sum(regret$regret), min(count))
    cat(sprintf("Prior %.0f:%.0f, mean increase %.3f%%, P(>8%%) %.3f, challenge %s\n",
                prior[1], prior[2], mean(draws), decision$probability_harm,
                decision$challenge))
  }
})
