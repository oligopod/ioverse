# The native kernel is built from an unchanged copy under a temp directory.
suppressPackageStartupMessages(library(RTMB))
for (f in c("VerticalDemand", "VerticalEquations", "SupplyChainSourcing", "MarketClearing", "CircularSlopes",
  "CircularFlows")) source(paste0("vertical/R/", f, ".R"))
set.seed(27183)
checks <- list()
check <- function(tag, x, y) {
  stopifnot(length(x) == length(y), all(is.finite(x)), all(is.finite(y)))
  delta <- max(abs(as.numeric(x) - as.numeric(y)))
  rel <- max(abs(as.numeric(x) - as.numeric(y))/pmax(1, abs(as.numeric(y))))
  checks[[length(checks) + 1L]] <<- data.frame(tag = tag, n = length(x), error = delta, relative = rel)
  if (rel > 1e-08)
    stop(tag, " ", delta, " ", rel)
}
demand <- function(nested, outside) {
  n <- 6
  group <- if (nested)
    c(2, 3, 1, 1, 2, 2) else rep(1, n)
  scales <- if (nested)
    c(`1` = 0.8, `2` = 0.52, `3` = 1) else c(`1` = 1)
  labels <- as.character(group)
  sig <- unname(scales[labels])
  nest <- if (nested)
    .vertical_nests(labels, scales)
  alpha <- runif(1, -1.5, -0.4)
  meanval <- runif(n, -1, 3)
  p0 <- 0.35
  p <- runif(n, 2, 4)
  w <- runif(n, 0.5, 1)
  primitive <- function(price, keep = rep(1, n)) {
    u <- meanval + alpha * (price - p0)
    e <- exp(u/sig) * keep
    group_sum <- as.vector((outer(sort(unique(group)), group, "==") * 1) %*% e)
    mass <- group_sum^as.numeric(scales)
    (e/group_sum[group]) * mass[group]/(sum(mass) + as.numeric(outside))
  }
  retailer <- c(1, 2, 3, 1, 3, 4)
  supplier <- c(5, 1, 3, 3, 5, 2)
  od <- outer(retailer, retailer, "==") * 1
  v <- outer(retailer, supplier, "==") * 1
  ru <- runif(n, 0.6, 1.1)
  rd <- runif(n, 0.6, 1.1)
  cu <- runif(n, 0.1, 0.4)
  cd <- runif(n, 0.25, 0.6)
  rent <- list(up = runif(n, 0, 0.2), down = runif(n, 0, 0.2))
  market <- list(n = n, alpha = alpha, meanval = meanval, outside_price = p0, outside = outside,
    nest = nest, rd = rd, ru = ru, od = od, v = v, a = diag(n), b = diag(n), active = rep(TRUE,
      n), cu = cu, cd = cd)
  profit <- function(price) {
    s <- primitive(price)
    as.vector(od %*% (s * (rd * price - w - cd - rent$down)) + v %*% (s * (ru * w - cu - rent$up)))
  }
  s <- .vertical_shares(market, p)
  test <- .vertical_demand_terms(s, alpha, nest)
  J <- MakeTape(primitive, p)$jacobian(p)
  tag <- if (nested)
    "nested" else "plain"
  check(paste(tag, "shares"), s, primitive(p))
  check(paste(tag, "Jacobian"), test$jacobian, J)
  check(paste(tag, "retail profit"), .vertical_foc(market, c(w, p), rent)$down * abs(diag(J)),
    diag(MakeTape(profit, p)$jacobian(p)))
  for (i in seq_len(n)) {
    keep <- rep(1, n)
    keep[i] <- 0
    s2 <- primitive(p, keep)
    s2[i] <- 0
    check(paste(tag, "link loss"), test$diversion[i, ], s2 - s)
  }
}
for (i in 1:10) for (nest in c(T, F)) for (out in c(T, F)) demand(nest, out)

sourcing <- function(model, n) {
  a <- runif(1, 0.2, 2)
  k <- runif(1, 1.3, 3)
  cat <- list(model = model, requirement = a, elasticity = k, K = 10)
  outside <- sample.int(n, 1)
  e <- data.frame(weight = runif(n, 0.5, 1.5)/n, meanval = runif(n, -0.5, 0.5), conduct = ifelse(seq_len(n) ==
    outside, "outside", "cournot"))
  d <- runif(n, 1, 2)
  cost <- if (model == "ces")
    function(price) a * sum(e$weight * price^(1 - k))^(1/(1 - k)) else function(price) a * (10 - log(sum(exp(e$meanval - k * price)))/k)
  src <- .sc_source(cat, e, d)
  F <- MakeTape(cost, d)
  check(paste(model, "first sourcing"), src$h, F$jacobian(d))
  H <- F$jacfun()$jacobian(d)
  check(paste(model, "second sourcing"), src$jacobian, H)
  Y <- runif(1, 1, 5)
  inv <- .sc_inverse(cat, e, Y, src$h[-outside] * Y/a, d[outside])
  check(paste(model, "inverse levels"), inv$d, d)
  check(paste(model, "inverse slopes"), inv$jacobian, solve(H[-outside, -outside, drop = FALSE] *
    Y/a))
}
for (i in 1:10) for (n in c(2, 3, 7)) for (model in c("logit", "ces")) sourcing(model, n)
report <- function() {
  tbl <- do.call(rbind, checks)
  print(merge(aggregate(n ~ tag, tbl, sum), aggregate(cbind(error, relative) ~ tag, tbl, max)))
  cat(nrow(tbl), " checks,", sum(tbl$n), " elements\n")
}
source("vertical/R/MarketBertrand.R")
source("vertical/R/MarketAuction.R")
for (i in seq_len(10)) for (outside in c(TRUE, FALSE)) {
  owner <- c(1, 2, 1, 3, 3)
  delta <- runif(5, -1, 2)
  size <- 17
  a <- 1.1
  price <- runif(5, 0.5, 2)
  if (i%%2 == 0)
    delta[c(1, 3)] <- delta[c(1, 3)] + 5
  # Conditional winner payment from difference of inclusive values.
  auction <- function(cost) {
    w <- exp(delta - a * cost)
    total <- sum(w) + as.numeric(outside)
    lost <- as.vector((outer(owner, owner, "==") * 1) %*% w)
    c(size * w/total, cost + (log(total) - log(total - lost)) * total/(a * lost))
  }
  result <- .market_auction(price, delta, a, size, owner, outside)
  check("auction slopes", rbind(result$dq, result$dp), MakeTape(auction, price)$jacobian(price))
  group <- c(1, 2, 1, 3, 3)
  sigma <- c(0.45, 0.7, 0.86)
  if (outside) {
    q <- function(p) {
      mass <- exp((delta - a * p)/sigma[group])
      total <- as.vector((outer(1:3, group, "==") * 1) %*% mass)
      size * mass * total[group]^(sigma[group] - 1)/(1 + sum(total^sigma))
    }
    pj <- .sc_inverse_final(q(price), list(nest = group, sigma = sigma[group], delta = delta),
      list(size = size, demand = "logit_nests", alpha = a), TRUE)
    check("nested final inverse", pj, solve(MakeTape(q, price)$jacobian(price)))
  }
}
report()

# Simultaneous three-product network. Each product sources both other products.  Compare dense
# RTMB clearing and profit derivatives with production sparse kernels.
load_native <- function() {
  base <- tempfile()
  dir.create(base)
  stopifnot(file.copy("vertical/src/network.c", base))
  old <- setwd(base)
  on.exit(setwd(old))
  so <- paste0("vertical", .Platform$dynlib.ext)
  stopifnot(system2(file.path(R.home("bin"), "R"), c("CMD", "SHLIB", "-o", so, "network.c"), stdout = FALSE) ==
    0)
  getDLLRegisteredRoutines(dyn.load(so))$.Call
}
kernels <- load_native()
C_add_entries <- kernels$add_entries
C_add_sales <- kernels$add_sales
network <- function(model) {
  i <- c(2L, 3L, 1L, 3L, 1L, 2L)
  j <- rep(1:3, each = 2)
  controls <- 4:9
  alpha <- 1.1
  delta <- runif(3, 1, 2)
  base <- runif(3, 0.1, 0.3)
  z <- runif(9, 1, 2)
  gross <- runif(6, 1, 1.25)
  duty <- runif(6, 0.01, 0.08)
  a <- runif(3, 0.1, 0.25)
  k <- 2
  e <- data.frame(weight = runif(6, 0.35, 0.55), meanval = runif(6, -0.3, 0.3))
  # Primitive allocations, costs and profits, no production helper calls.
  acct <- function(z) {
    p <- z[1:3]
    w <- z[controls]
    d <- w * gross + duty
    big <- exp(delta - alpha * p)
    y <- big/(1 + sum(big))
    sums <- outer(1:3, j, "==") * 1
    if (model == "ces") {
      P <- as.vector(sums %*% (e$weight * d^(1 - k)))^(1/(1 - k))
      h <- a[j] * e$weight * (P[j]/d)^k
    } else {
      ww <- exp(e$meanval - k * d)
      norm <- as.vector(sums %*% ww)
      P <- 3 - log(norm)/k
      h <- a[j] * ww/norm[j]
    }
    seller <- outer(1:3, i, "==") * 1
    H <- seller %*% (h * t(sums))
    q <- as.vector(solve(diag(3) - H, y))
    x <- q[j] * h
    pi <- p * y + as.vector(seller %*% (w * x)) - (base + a * P) * q
    c(q, x, pi)
  }
  jac <- MakeTape(acct, z)$jacobian(z)
  price <- z[1:3]
  w <- z[controls]
  d <- w * gross + duty
  t <- .vertical_demand_terms(.vertical_shares(list(meanval = delta, alpha = -alpha, outside_price = 0,
    outside = T), price), -alpha)
  y <- t$shares
  dy <- cbind(t$jacobian, matrix(0, 3, 6))
  dp <- matrix(0, 3, 9)  # Bertrand direct price enters via volume
  dh <- matrix(0, 6, 9)
  h <- numeric(6)
  unit <- base
  for (b in 1:3) {
    r <- which(j == b)
    src <- .sc_source(list(model = model, elasticity = k, requirement = a[b], K = 3), e[r, ],
      d[r])
    dh[r, controls[r]] <- src$jacobian %*% diag(gross[r])
    h[r] <- src$h
    unit[b] <- base[b] + a[b] * src$P
  }
  blocks <- list(products = letters[1:3], edges = letters[4:9], input = i, output = j, parts = list(list(inside = 1:6,
    outside = integer(), products = 1:3, market = 1:3, label = "all", i = i, j = j, uniform = NA_real_)))
  clear <- .sc_clear(blocks, h, y, dh, dy, TRUE)
  hcols <- lapply(j, function(b) controls[j == b])
  layout <- list(used = 1:6, input = i, output = j, index = controls, variable = 1:6, live = rep(TRUE,
    3), retail = 1:3, hcols = hcols, product_map = lapply(1:3, function(b) list(seller = c(b,
    controls[i == b]), buyer = controls[j == b])))
  local <- lapply(1:6, function(x) dh[x, hcols[[x]]])
  v <- .sc_circular_slopes(blocks, clear, layout, h, local, dy, dp, price, unit, w, gross, y,
    TRUE)
  check(paste(model, "clearing"), rbind(clear$dq, clear$dx), jac[1:9, ])
  check(paste(model, "circular flows"), rbind(v$dq, v$dx), jac[1:9, ])
  check(paste(model, "seller"), v$volume + v$seller, jac[cbind(9 + c(1:3, i), 1:9)])
  check(paste(model, "buyer"), v$buyer[controls], jac[cbind(9 + j, controls)])
}
for (i in 1:8) for (m in c("ces", "logit")) network(m)
report()
