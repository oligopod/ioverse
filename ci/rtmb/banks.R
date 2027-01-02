suppressPackageStartupMessages(library(RTMB))
source("financial/R/BankRateGame.R")
set.seed(1021)
rows <- data.frame(bank = c(1, 2, 3, 4, 1, 2, 4, 3, 4), market = c(1, 1, 1, 1, 2, 2, 2, 3, 3))
m <- rows$market
rows$aL <- c(0.2, 0.25, 0.3, 0.25, 0.25, 0.3, 0.45, 0.35, 0.65)
rows$aD <- c(0.23, 0.32, 0.24, 0.21, 0.24, 0.33, 0.43, 0.53, 0.47)
rows$alphaL <- -c(16, 22, 12)[m]
rows$alphaD <- c(22, 12, 17)[m]
rows$NL <- c(100, 80, 120)[m]
rows$ND <- c(105, 75, 110)[m]
rows$muL <- c(0.25, 0.43, 0.29)[m]
rows$muD <- c(0.19, 0.4, 0.23)[m]
rows$phiL <- 11
rows$phiD <- 8
rows$rL <- 0.08 + 0.002 * rows$bank
rows$rD <- 0.025 + 0.001 * rows$bank
rows$unitL <- 0.04
rows$unitD <- 0.055
banks <- data.frame(bank = 1:4, assets = c(120, 100, 110, 140), pressure = c(5, 4, 3.5, 6), buffer = c(4,
  5, 4, 6), kappa = c(0.9, 1.1, 0.7, 1))
history <- lapply(c(L = 1, D = 2), function(j) matrix(runif(36, 0.01, 0.99), 3, 12, dimnames = list(as.character(1:3),
  NULL)))
res <- list()
audit <- function(game, owner, treasury, id) {
  n <- length(game$instrument_bank)
  rows <- game$rows
  banks <- game$banks
  m <- rows$m
  x <- game$base_rates + seq(-0.003, 0.004, len = 2 * n)
  game$residual <- seq(-0.002, 0.002, len = 2 * n)
  ref <- evaluate_rates(game, x, owner, treasury)
  targets <- rep(owner[match(game$instrument_bank, banks$bank)], 2)
  M <- outer(1:max(m), m, "==") * 1
  X <- outer(rows$i, seq_len(n), "==") * 1
  os <- unique(owner)
  f <- function(x) {
    side <- function(k) {
      s <- game$sides[[k]]
      i <- seq_len(n) + (k - 1) * n
      delta <- as.vector(X %*% (x[i] - game$base_rates[i]))
      w <- s$a * exp(s$alpha * delta)
      d <- as.vector(M %*% w)
      I <- 1/(1 + exp(-s$law$log_odds) * d^(-s$rho))
      v <- s$N * w/d[m]
      avg <- as.vector((I * s$law$weight) %*% rep(1, ncol(I)))
      q <- v * avg[m]
      mar <- (3 - 2 * k) * (s$rate + delta - s$unit - as.vector(X %*% game$residual[i]))
      list(q = q, v = v, I = I, weight = s$law$weight, margin = mar)
    }
    L <- side(1)
    D <- side(2)
    cost <- function(t) {
      bt <- banks[treasury == t, ]
      member <- rows$bank %in% bt$bank
      j <- sort(unique(m[member]))
      W <- M[j, member, drop = FALSE]
      draw <- function(s) as.vector(W %*% s$v[member]) * s$I[j, , drop = FALSE]
      l <- draw(L)
      d <- draw(D)
      base <- sum(bt$pressure - bt$buffer - bt$QL + bt$QD)
      scale <- sum(bt$kappa * bt$assets)/sum(bt$assets)^2
      loss <- function(x) ((x + abs(x))/2)^2
      if (game$history) {
        gap <- base + as.vector(rep(1, length(j)) %*% (l - d))
        return(scale * sum(loss(gap))/(2 * length(gap)))
      }
      lw <- L$weight[j, , drop = FALSE]
      dw <- D$weight[j, , drop = FALSE]
      if (game$options$hybrid && length(j) == 1) {
        z <- rep(1, ncol(l))
        gap <- base + t(l) %*% t(z) - z %*% d
        return(scale * sum(loss(gap) * (t(lw) %*% dw))/2)
      }
      u <- rep(1, ncol(l))
      a <- as.vector((l * lw) %*% u)
      b <- as.vector((d * dw) %*% u)
      mu <- base + sum(a - b)
      v <- sum(lw * (l - a)^2 + dw * (d - b)^2)
      sd <- sqrt(v)
      z <- mu/sd
      scale * ((v + mu^2) * pnorm(z) + mu * sd * dnorm(z))/2
    }
    P <- C <- numeric(0)
    for (o in os) {
      h <- rows$bank %in% banks$bank[owner == o]
      gross <- sum((L$q * L$margin + D$q * D$margin)[h])
      cst <- 0
      for (t in unique(treasury[owner == o])) cst <- cst + cost(t)
      P <- c(P, gross - cst)
      C <- c(C, cst)
    }
    c(P, C, as.vector(t(X) %*% L$q), as.vector(t(X) %*% D$q))
  }
  T <- MakeTape(f, x)
  J <- T$jacobian(x)
  y <- T(x)
  row <- match(targets, os)
  ii <- seq_along(x)
  diff <- function(a, b) max(abs(as.numeric(a) - as.numeric(b)))
  res[[id]] <<- data.frame(id, profit = diff(y[seq_along(os)], ref$profit), volume = diff(tail(y,
    2 * n), ref$volume), gradient = diff(J[cbind(row, ii)], ref$gradient), cost_gradient = diff(J[cbind(row +
    length(os), ii)], ref$cost_gradient), diagQ = diff(J[cbind(ii + 2 * length(os), ii)], ref$diagQ))
}
for (county in c(FALSE, TRUE)) for (mode in c("normal", "hybrid", "joint")) for (rho in c(0, 0.77)) {
  act <- rows$bank != 4 & !(county & m == 2 & rows$bank == 1)
  opts <- list(K = 7, hybrid = mode == "hybrid", rhoL = rho, rhoD = 0.8 * rho)
  g <- make_rate_game(rows, banks, act, county, opts, if (mode == "joint")
    history else NULL)
  for (case in c("independent", "separate", "pooled")) {
    owner <- if (case == "independent")
      1:3 else c(1, 1, 3)
    treasury <- if (case == "pooled")
      owner else 1:3
    audit(g, owner, treasury, paste(county, mode, rho, case, sep = "_"))
  }
}
df <- do.call(rbind, res)
print(nrow(df))
print(sapply(df[-1], max))
stopifnot(max(df[-1]) < 1e-08)
