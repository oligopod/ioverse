# Run from the ioverse root with the pinned antitrust package installed.
suppressPackageStartupMessages(library(antitrust))

check_scores <- function(sigma, held) {
  s <- c(.07, .11, .10, .25, .27)
  g <- c(1, 1, 1, 2, 2)
  a <- 2.5
  p <- c(2, 2.1, 2.2, 2.3, 2.4)
  i <- seq_along(s)
  outside <- 1 - sum(s)
  S <- as.numeric(tapply(s, g, sum))
  delta <- log(S[g] / outside) + sigma * log(s / S[g])
  # Evaluate the multivariate nested extreme-value CDF on its diagonal.
  # Empty nests contribute zero. Integrate without using log-complements.
  cdf <- function(x, keep) {
    exponent <- exp(-a * x)
    for (nest in unique(g[keep])) {
      bids <- delta[keep & g == nest]
      exponent <- exponent + rowSums(exp(outer(-a * x, bids, "+") / sigma))^sigma
    }
    exp(-exponent)
  }
  gap <- function(remove) {
    integrate(function(x) cdf(x, !remove) - cdf(x, i > 0), -Inf, Inf,
              abs.tol = 1e-12, rel.tol = 1e-10)$value
  }
  margins <- vapply(i, function(j) gap(i == j), numeric(1)) / s
  firm <- i %in% held
  owner <- replace(i, firm, held[1])
  fit <- if (sigma == 1) {
    auction2nd.logit(prices = p, shares = s, margins = margins,
                     ownerPre = i, ownerPost = owner)
  } else {
    auction2nd.logit.nests(prices = p, shares = s, margins = margins,
      nests = g, ownerPre = i, ownerPost = owner, parmsStart = c(-1, .35))
  }
  close <- function(x, y, tol = 1e-5) {
    stopifnot(length(x) == length(y), max(abs(x - y)) < tol)
  }
  close(fit@slopes$alpha, -a)
  if (sigma != 1) close(fit@slopes$sigma, rep(sigma, 2))
  close(calcShares(fit, FALSE), s)

  # Remove the entire portfolio at the same scores and check every survivor.
  win <- sum(s[firm])
  u <- as.numeric(tapply(s * !firm, g, sum)) / S
  k <- u^sigma
  r <- outside + sum(S * k)
  exit <- fit
  exit@subset <- !firm
  observed <- calcShares(exit, FALSE)[!firm]
  j <- g[!firm]
  gain <- s[!firm] * (k[j] - r * u[j]) / (r * u[j])
  close(observed - s[!firm], gain)
  close(1 - sum(observed), outside / r)
  close(sum(gain) + outside / r - outside, win, 1e-12)

  rent <- gap(firm)
  close(rent, -log(r) / a, 1e-10)
  close(sum(calcMargins(fit, FALSE, exAnte = TRUE)[firm]), rent)
  # A separate calculation conditions on which bid wins. A completely
  # controlled nest has B_g = exp(-a*y/sigma), so simplify its numerator
  # before integrating to avoid a zero times infinity in the far tail.
  by_bid <- vapply(g[firm], function(nest) {
    survival <- function(y) {
      h <- exp(-a * y / sigma)
      B <- outer(h, 1 - u) + rep(u, each = length(y))
      numerator <- if (u[nest] == 0) exp(-a * y) else h * B[, nest]^(sigma - 1)
      numerator / (outside + drop(B^sigma %*% S))
    }
    integrate(survival, 0, Inf, rel.tol = 1e-10)$value
  }, numeric(1))
  close(sum(s[firm] * by_bid), rent, 1e-10)
  # The historical version allocated total rent uniformly. Both versions
  # must recover the portfolio total from the independent CDF integral.
  conditional <- if (packageVersion("antitrust") >= "1.0.1.9022") by_bid else
    rep(rent / win, sum(firm))
  close(calcMargins(fit, FALSE)[firm], conditional)
  close(calcPrices(fit, FALSE)[firm], (p - margins)[firm] + conditional)
  if (sigma == 1) close(by_bid, rep(rent / win, sum(firm)), 1e-10)
  else stopifnot(diff(range(by_bid)) > .01)
  cat("Bid-specific conditional rents", paste(round(by_bid, 6), collapse = ", "), "\n")
  outlay <- sum(s[firm] * (p - margins)[firm]) + rent
  close(sum(calcPrices(fit, FALSE, exAnte = TRUE)[firm]), outlay)
  change <- rent - sum(s[firm] * margins[firm])
  close(calcPriceDelta(fit, levels = TRUE, exAnte = TRUE, market = TRUE), change)
  cat(sprintf("sigma %.2f, bids %s, win %.4f, r %.8f, gap %.8f, margin %.8f, outlay %.8f, change %.8f\n",
              sigma, paste(held, collapse = ","), win, r, rent, rent / win, outlay, change))
}
check_scores(1, c(1, 2, 4))
check_scores(.65, c(1, 2, 4))
check_scores(.65, c(1, 2, 3, 4))

# CES is a log-score pricing restriction at the solved prices. Use unequal
# post-merger prices so that expenditure shares differ from quantity shares.
check_ces <- function() {
  s <- c(.2, .25, .35)
  fit <- auction2nd.ces(rep(1, 3), s, 1 - sqrt(1 - s),
                        ownerPre = 1:3, ownerPost = c(1, 1, 3))
  p <- calcPrices(fit, FALSE)
  power <- 2
  mass <- c((s / (1 - sum(s))) / p^power, 1)
  stopifnot(abs(fit@slopes$gamma - 3) < 1e-5,
            max(abs(calcShares(fit, FALSE, revenue = TRUE) - mass[1:3] / sum(mass))) < 1e-5)
  # Product of independent log Frechet CDFs, including the outside option.
  cdf <- function(x, w) apply(exp(-outer(exp(-power * x), w)), 1, prod)
  for (held in list(1:2, 3)) {
    gap <- integrate(function(x) cdf(x, mass[-held]) - cdf(x, mass),
                     -Inf, Inf, abs.tol = 1e-12, rel.tol = 1e-10)$value
    stopifnot(max(abs(log(p[held] / fit@mcPost[held]) - gap)) < 1e-5,
              max(abs(calcMargins(fit, FALSE)[held] - (1 - exp(-gap)))) < 1e-5)
    cat(sprintf("CES bids %s, log premium %.8f, margin %.8f\n",
                paste(held, collapse = ","), gap, 1 - exp(-gap)))
  }
}
check_ces()
