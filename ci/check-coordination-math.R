# Run with Rscript --vanilla. All scenarios use exported package interfaces.
close_to <- function(x, y, tol = 1e-7) {
  stopifnot(length(x) == length(y), all(is.finite(x)), all(is.finite(y)),
            all(abs(x - y) < tol * pmax(1, abs(y))))
}

# A owns two products, only one of which participates directly.
fit <- antitrust::calibrate("logit", "bertrand",
  prices = c(10, 12, 11, 9), shares = c(.25, .20, .18, .17),
  margins = c(.40, .38, .35, .25), ownerPre = c("A", "A", "B", "C"),
  insideSize = 1000)
grim <- function(d) coordination::calcProducerSurplusGrimTrigger(
  fit, coalition = c(1, 3), discount = d)
for (d in list(rep(0, 4), rep(.8, 4), rep(.95, 4), c(.1, .92, .8, NA))) {
  x <- grim(d)
  stopifnot(identical(rownames(x), paste0("Prod", 1:3)))
  for (j in list(1:2, 3L)) {
    # Compute the continuation values recursively from a zero terminal value.
    vc <- vb <- numeric(length(j))
    for (t in seq_len(800)) {
      vc <- x$Coord[j] + d[j] * vc
      vb <- x$Punish[j] + d[j] * vb
    }
    ic <- sum(vc) >= sum(x$Defect[j] + d[j] * vb)
    stopifnot(all(x$IC[j] == ic))
    if (length(unique(d[j])) == 1L) {
      gap <- sum(x$Defect[j] - x$Punish[j])
      stopifnot(gap > 0, ic == (d[j[1]] >= sum(x$Defect[j] - x$Coord[j]) / gap))
    }
  }
}
stopifnot(identical(grim(rep(.8, 4))$IC, c(TRUE, TRUE, FALSE)))

# One multiproduct leader, one coalition partner and a responding outsider.
quality <- c(3, 3, 1, 1)
cost <- c(0, 0, 1.25, 1)
g <- coordination::ple_equilibrium(quality, -1.5, cost, c(1, 1, 2, 3), 1:3, 1, .4)
p <- g$payoffs
threshold <- (p[, "Defect"] - p[, "Coord"]) / (p[, "Defect"] - p[, "Punish"])
close_to(g$critical, threshold)
close_to(g$slackValues, p[, "Coord"] / .6 - p[, "Defect"] - .4 * p[, "Punish"] / .6)
stopifnot(g$supermarkup > 0, all(g$slackValues >= -1e-8))
close_to(g$prices[1:3] - g$bertrand[1:3], rep(g$supermarkup, 3))
for (price in list(g$bertrand, g$prices)) {
  v <- exp(quality - 1.5 * price)
  s <- v / (1 + sum(v))
  for (j in if (identical(price, g$bertrand)) list(1:2, 3L, 4L) else list(4L))
    close_to(price[j] - cost[j], rep(1 / (1.5 * (1 - sum(s[j]))), length(j)))
}

# Recover demand from observations. Check strategic portfolio profits by
# perturbing each price or quantity with all other actions fixed.
price <- c(10, 11, 12, 13)
s <- c(.19, .13, .15, .11)
s0 <- 1 - sum(s)
a <- 1.4
gamma <- 2.5
for (demand in c("logit", "ces")) for (conduct in c("bertrand", "cournot")) {
  logit <- demand == "logit"
  args <- list(prices = price, shares = s, ownerPre = c("A", "A", "B", "C"),
               corePre = "A", demand = demand, conduct = conduct, insideSize = 100)
  if (logit) args$alpha <- a else args$gamma <- gamma
  z <- do.call(coordination::core_fringe, args)
  mc <- z@mcPre
  if (logit) close_to(price[3:4] - mc[3:4], rep(1/a, 2))
  else close_to(1 - mc[3:4]/price[3:4], rep(1/gamma, 2))
  q <- if (logit) s else s/price
  profit <- function(x) {
    if (conduct == "bertrand") {
      u <- if (logit) s * exp(-a * (x-price)) else s * (x/price)^(1-gamma)
      y <- u / (s0 + sum(u))
      if (!logit) y <- y / x
    } else {
      y <- x
      if (logit) x <- price - log((y/q) * s0/(1-sum(y))) / a
      else {
        # Normalize the CES denominator by its baseline. Spending sums to one.
        balance <- function(r) sum(price * (q/(y*r))^(1/gamma) * y) + s0/r - 1
        r <- uniroot(balance, c(.1, 10), tol = 1e-13)$root
        x <- price * (q/(y*r))^(1/gamma)
      }
    }
    sum(((x-mc)*y)[1:2])
  }
  action <- if (conduct == "bertrand") price else q
  for (j in 1:2) {
    dx <- numeric(4)
    dx[j] <- action[j] * 1e-5
    close_to((profit(action + dx) - profit(action - dx))/(2*dx[j]), 0, 1e-6)
  }
}
cat("PASS: Grim Trigger portfolios, leadership incentives and four core-fringe games\n")
