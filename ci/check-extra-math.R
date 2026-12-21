# Nested Logit, linear demand and proportional budget-share systems.
local({
  near <- function(a, b, tol = 1e-7)
    stopifnot(length(a) == length(b), all(is.finite(a)), max(abs(a - b)) < tol)
  nest <- c("a", "b", "a", "b")
  scales <- c(a = .45, b = .8)
  sigma <- scales[nest]
  p <- c(2, 2.1, 2.3, 2.5)
  alpha <- -1.6
  s <- c(.17, .2, .15, .25)
  group <- ave(s, nest, FUN = sum)
  r <- s / group
  s0 <- 1 - sum(s)
  delta <- log(group/s0) + sigma * log(r) - alpha * (p - .5)
  demand <- function(price, drop = integer()) {
    w <- exp((delta + alpha * (price - .5)) / sigma)
    w[drop] <- 0
    mass <- tapply(w, nest, sum)
    w / mass[nest] * mass[nest]^sigma / (1 + sum(mass^scales))
  }
  near(demand(p), s)
  J <- vapply(1:4, function(j) {
    h <- diag(4)[,j] * 1e-5
    (demand(p+h) - demand(p-h)) / 2e-5
  }, numeric(4))
  E <- J * outer(1/s, p)
  recovered <- alpha*p*(1-r)/(diag(E) - alpha*p*(r-s))
  near(recovered, sigma)
  # Compare the public demand model with an independent finite difference.
  fit <- antitrust::logit.nests(prices = p, shares = s, margins = -1/diag(E),
    nests = nest, ownerPre = LETTERS[1:4], ownerPost = c("A","A","C","D"),
    priceOutside = .5, constraint = FALSE, parmsStart = c(alpha, unname(scales)),
    control.slopes = list(factr = 10, ndeps = rep(1e-6, 7), maxit = 1000))
  near(antitrust::elast(fit), E, 1e-4)
  near(antitrust::diversion(fit, revenue = FALSE), -t(J)/diag(J), 1e-4)
  # The vertical bargaining calculation uses finite removal of a link.
  terms <- vertical:::.vertical_demand_terms(s, alpha, vertical:::.vertical_nests(nest, scales))
  near(terms$jacobian, J)
  near(terms$diversion, t(vapply(1:4, function(j) demand(p, j) - s, numeric(4))))

  w <- c(.2, .3, .5)
  pc <- antitrust::pcaids(w, -3, mktElast = -1, prices = 1:3,
    ownerPre = LETTERS[1:3], ownerPost = c("A","A","C"), priceStart = rep(0,3))
  B <- pc@slopes
  near(colSums(B), rep(0,3))
  near(rowSums(B), rep(0,3))
  near(B, t(B))
  near(antitrust::elast(pc)[1,1], -3, 2e-4)
  near(antitrust::calcMargins(pc)[1], 1/3, 2e-4)
  D <- outer(1/(1-w), w)
  diag(D) <- -1
  near(antitrust::diversion(pc, revenue = TRUE), D)
  lin <- antitrust::linear(c(2.9,3.4,2.2), c(650,998,1801), c(.435,.417,.370),
    ownerPre = LETTERS[1:3], ownerPost = c("A","A","C"))
  p0 <- antitrust::calcPrices(lin)
  q0 <- antitrust::calcQuantities(lin)
  near(antitrust::elast(lin), lin@slopes * outer(1/q0, p0))
  near(antitrust::calcQuantities(lin, FALSE) - q0,
       drop(lin@slopes %*% (antitrust::calcPrices(lin, FALSE) - p0)))
})

cat("Nested Logit, PCAIDS, and linear demand checks passed.\n")


# Single-product firms. Explicitly eliminate the two compensating savings
# instead of inverting the package's ownership-weighted matrix.
local({
  p <- c(50, 45)
  m <- c(.30, .40)
  d <- matrix(c(-1, .35, .20, -1), 2, byrow = TRUE)
  g <- c(d[1,2], d[2,1]) * rev(p * m)
  upp <- antitrust::upp.bertrand(p, m, d, c("A", "B"))
  cut <- (g + c(d[1,2], d[2,1]) * rev(g)) / (1 - d[1,2] * d[2,1])
  cmcr <- antitrust::cmcr.bertrand(p, m, d, c("A", "B"), rel = "price")
  stopifnot(max(abs(upp * p / 100 - g)) < 1e-10,
            max(abs(cmcr * p / 100 - cut)) < 1e-10,
            max(abs(g + drop(d %*% cut))) < 1e-10)

  # Asymmetry matters. Reconstruct HHI using the transposed cross-product
  # and row normalization, then split ownership and share movements.
  control <- matrix(c(1, .25, 0, 0, .75, 0, 0, 0, 1), 3, byrow = TRUE)
  stake <- matrix(c(.90, .60, 0, .10, .40, 0, 0, 0, 1), 3, byrow = TRUE)
  raw <- crossprod(stake, control)
  w <- sweep(raw, 1, diag(raw), "/")
  s <- c(.5, .3, .2)
  t <- c(.4, .35, .25)
  quad <- function(x, a, y) drop(crossprod(x, a %*% y))
  change <- quad(s, w - diag(3), s) + quad(t - s, w, t) + quad(s, w, t - s)
  observed <- antitrust::HHI(t, stake, control) - antitrust::HHI(s)
  stopifnot(abs(observed - 10000 * change) < 1e-8)
})

cat("Price pressure, cost reductions, and ownership checks passed.\n")

# Independent checks for Lean's fixed-basket and quota identities.
local({
  b <- antitrust::beer
  imported <- b$product %in% c("OTHER-LITE", "OTHER-REG")
  fit <- with(b, antitrust::calibrate("logit", "bertrand", prices = prices,
    shares = shares, margins = margins, ownerPre = ownerPre,
    labels = product, insideSize = 100))
  taxed <- antitrust::simulate(trade::as_trade_fit(fit),
    tariffPost = trade::tariff_rate(.25) * imported)
  pre <- trade::tariff_accounts(taxed, preMerger = TRUE)
  post <- trade::tariff_accounts(taxed)
  # These independent single-product importers face separate limits.
  limit <- ifelse(imported, post$q / pre$q, Inf)
  quota <- antitrust::simulate(trade::as_trade_fit(fit, policy = "quota"), quotaPost = limit)
  price <- antitrust::calcPrices(quota, FALSE)
  quantity <- antitrust::calcQuantities(quota, FALSE)
  eq <- antitrust::checkEquilibrium(quota)
  capacity <- eq$status[eq$check %in% c("capacity", "complementarity")]
  stopifnot(length(capacity) > 0L, all(capacity == "pass"),
            max(abs(quantity - post$q)) < 1e-5, max(abs(price - post$price)) < 1e-7)
  # Local d profit/d quantity with competitors' prices fixed. Differentiate
  # unconstrained Logit demand at each binding price by a central difference.
  for (j in which(imported)) {
    units <- function(dp) {
      factor <- exp(coef(fit)$alpha * dp)
      100 * quantity[j] * factor / (100 + quantity[j] * (factor - 1))
    }
    dq <- (units(1e-6) - units(-1e-6)) / 2e-6
    value <- price[j] - post$physical_cost[j] + quantity[j] / dq
    stopifnot(value > 0, abs(value - .25 * post$physical_cost[j]) < 1e-7,
              abs(post$tau[j] * price[j] - value - .25 * post$physical_unit_profit[j]) < 1e-7)
  }
  for (idx in c("paasche", "laspeyres")) {
    q <- if (idx == "paasche") post$q else pre$q
    net <- function(x) x$net_revenue / x$q
    tax <- function(x) x$government_revenue / x$q
    change <- post$price - pre$price
    level <- antitrust::calcPriceDelta(taxed, market = TRUE, index = idx, levels = TRUE)
    prop <- antitrust::calcPriceDelta(taxed, market = TRUE, index = idx)
    stopifnot(abs(level - weighted.mean(change, q)) < 1e-9,
              abs(prop - weighted.mean(change / pre$price, pre$price * q)) < 1e-9,
              abs(sum(q * change) - sum(q * (net(post) - net(pre) + tax(post) - tax(pre)))) < 1e-9)
  }
  cat("Matched quotas, shadow values, and fixed-basket price indices passed.\n")
})

# Fixed inputs only. No Stan compilation or sampling.
local({
  for (fp in c(1, 3)) for (fn in c(1, 3)) for (k in 0:4) {
    y <- as.numeric(seq_len(4) <= k)
    act <- antitrustBayes::merger_decision(y, 0, fp, fn)
    r <- antitrustBayes::decision_regret(rep(act$challenge, 4), y, 0, fp, fn)
    stopifnot(act$probability_cutoff == fp/(fp+fn),
              act$challenge == ((4-k)*fp < k*fn),
              all(r$oracle_loss == 0), sum(r$regret) == min((4-k)*fp, k*fn))
  }

  # Centered group effects. Compare the Stan sufficient statistics with
  # the dense marginal covariance and posterior conditional mean.
  for (name in c("logit_supply", "ces_supply", "logit_stackelberg", "ces_stackelberg")) {
    file <- system.file("stan", paste0(name, ".stan"), package = "antitrustBayes",
                        mustWork = TRUE)
    code <- gsub("[[:space:]]+", "", paste(readLines(file, warn = FALSE), collapse = ""))
    stopifnot(grepl("q=q0+square(tau)*square(b)/den;", code, fixed = TRUE),
              grepl("logdet_v+log(den/G)+q", code, fixed = TRUE))
  }
  group <- c(1, 2, 1, 3, 3, 1)
  Z <- diag(3)[group, ]
  y <- c(.2, -.6, .1, .8, -.3, .4)
  v <- c(.03, .15, .12, .31, .07, .20)
  a <- drop(crossprod(Z, 1/v))
  csum <- drop(crossprod(Z, y/v))
  within <- sum((y - (csum/a)[group])^2/v)
  for (s in c(0, .2, 1, 4)) {
    w <- 1/(1 + s^2*a)
    b <- sum(csum*w)/sum(w)
    Q <- within + sum(csum^2/a*w) + s^2*b^2*sum(w)
    C <- s^2*(diag(3)-1/3)
    V <- diag(v) + Z %*% C %*% t(Z)
    residual <- solve(V, y)
    stopifnot(abs(sum(y*residual) - Q) < 1e-9,
              max(abs(C %*% t(Z) %*% residual - s^2*w*(csum-b))) < 1e-9,
              abs(as.numeric(determinant(V)$modulus) -
                  (sum(log(v)) - sum(log(w)) + log(mean(w)))) < 1e-9)
  }

  # A pooled treasury with two participation states in each of two markets.
  # Perturb state volumes in the direction u*I + v*I^2 on either side.
  bank <- data.frame(pressure = c(4, 6), buffer = c(3, 5), QL = c(9, 8),
                     QD = c(8, 9), assets = c(60, 80), kappa = c(.3, .1))
  side <- function(x) list(I = x, weight = x*0+.5, m1 = rowMeans(x),
                           var = rowMeans((x-rowMeans(x))^2), cov12 = rep(0, 2))
  L <- side(rbind(c(.2, .7), c(.4, .85)))
  D <- side(rbind(c(.6, .2), c(.7, .5)))
  cl <- c(9, 8)
  cd <- c(8, 9)
  sc <- asNamespace("financial")$treasury_scores(cl, cd, L, D, 1:2, bank, FALSE, TRUE)
  gap <- 2 + colSums(cl*L$I - cd*D$I)
  scale <- weighted.mean(bank$kappa, bank$assets)/sum(bank$assets)
  for (p in c("L", "D")) {
    x <- if (p == "L") L$I else D$I
    direction <- .34*x - .12*x^2
    signed <- if (p == "L") direction else -direction
    cost <- function(t) scale*mean(pmax(gap + t*colSums(signed), 0)^2)/2
    numerical <- (cost(1e-5)-cost(-1e-5))/2e-5
    stopifnot(abs(sc$cost - cost(0)) < 1e-10,
              abs(sum(sc[[p]] %*% c(.34, -.12)) - numerical) < 1e-8)
  }
  cat("PASS: centered quality, asymmetric decision loss and pooled treasury gradients\n")
})
