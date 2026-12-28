source("experiments/case-replication/check.R")
library(coordination)
d <- millerCoors
stopifnot(identical(d$brewer, c("ABI", "SABMiller", "Molson Coors", "Modelo", "Heineken")),
          identical(d$post, replace(d$brewer, 2:3, "MillerCoors")), sum(d$share) == 1)
fit <- with(d, ple(price, share/2, 1-cost/price, ownerPre = brewer,
                   ownerPost = post, coalitionPre = 1:3, coalitionPost = 1:3, leader = "ABI"))
simple <- lapply(c(TRUE, FALSE), function(pre) calcPriceLeadershipParams(fit, pre = pre))

# Recover probabilities directly from initial conditional volumes and price changes.
# h and k are the within-origin and beer dissimilarities. The outside share is 1/2.
model <- function(h, k, alpha, premium) {
  group <- c(1, 1, 1, 2, 2)
  mass <- c(sum(d$share[1:3]), sum(d$share[4:5]))
  demand <- function(p) {
    w <- d$share / mass[group] * exp((d$price-p) * alpha/h)
    a <- c(sum(w[1:3]), sum(w[4:5]))
    b <- mass * a^(h/k)
    inside <- sum(b)^k
    inside/(1+inside) * (b[group]/sum(b)) * w/a[group]
  }
  stopifnot(max(abs(demand(d$price) - d$share/2)) < 1e-12)
  # Central price perturbations and portfolio profit derivatives.
  jac <- function(p) vapply(seq_along(p), function(i) {
    e <- (seq_along(p) == i) * .0001
    (demand(p+e) - demand(p-e)) / .0002
  }, numeric(5))
  costs <- function(p) p + demand(p) / diag(jac(p))
  response <- function(p, mc, owner, active) {
    foc <- function(x) {
      p[active] <- x
      marginal <- jac(p) * outer(owner, owner, "==")
      (demand(p) + drop(crossprod(marginal, p-mc)))[active]
    }
    root <- nleqslv::nleqslv(p[active], foc, control = list(ftol = 1e-10))
    stopifnot(max(abs(root$fvec)) < 1e-8)
    replace(p, active, root$x)
  }
  # Infer foreign costs at observed prices, domestic costs at punishment prices.
  imports <- costs(d$price)
  invert <- function(m) {
    p <- d$price - m * (group == 1)
    costs(response(p, imports, d$brewer, 4:5))
  }
  if (is.null(premium)) {
    loss <- function(m) sum(((invert(m)-d$cost)/d$price)[1:3]^2)
    premium <- optimize(loss, c(0, 3), tol = 1e-8)$minimum
  }
  mc <- invert(premium)
  game <- function(owner, mc) {
    b <- response(d$price, mc, owner, 1:5)
    firms <- unique(owner[1:3])
    function(m) {
      p <- response(b + (group == 1)*m, mc, owner, 4:5)
      profits <- vapply(firms, function(f) {
        j <- which(owner == f)
        profit <- function(x) sum(((x-mc)*demand(x))[j])
        # Optimize each deviator's prices jointly at fixed rival prices.
        best <- optim(p[j], function(x) -profit(replace(p, j, x)),
                      method = "BFGS", control = list(reltol = 1e-12))
        stopifnot(best$convergence == 0)
        c(cooperate = profit(p), deviate = -best$value, punish = profit(b))
      }, numeric(3))
      gap <- profits[2,] - profits[3,]
      stopifnot(all(gap > 0))
      critical <- (profits[2,] - profits[1,]) / gap
      list(critical = critical, abi = profits[1,1], price = p,
           benchmark = weighted.mean(b, demand(b)))
    }
  }
  pre <- game(d$brewer, mc)
  delta <- max(pre(premium)$critical)
  solve_game <- function(f, label) {
    residual <- function(m) max(f(m)$critical) - delta
    m <- uniroot(residual, c(.2, 2.2), tol = 1e-7)$root
    g <- f(m)
    stopifnot(abs(residual(m)) < 1e-6, residual(m+.001) > 0,
              f(m-.001)$abi < g$abi)
    data.frame(scenario = label, binding = names(which.max(g$critical)),
               delta = delta, benchmark = g$benchmark, premium = m,
               abi_price = g$price[1], abi_cost = mc[1], miller_cost = if (label == "abi_cost") mc[1] else mc[2],
               coors_cost = if (label == "abi_cost") mc[1] else mc[3], baseline_max_cost_error = max(abs(mc-d$cost)), row.names = NULL)
  }
  eff <- replace(mc, 2:3, mc[1])
  out <- rbind(solve_game(pre, "baseline"), solve_game(game(d$post, mc), "merger"),
               solve_game(game(d$post, eff), "abi_cost"))
  stopifnot(abs(out$premium[1] - premium) < 1e-5)
  out
}

x <- 1/(d$price[4:5] * (1-d$share[4:5]/2))
alpha <- 1 / unname(coef(lm(I(1-d$cost[4:5]/d$price[4:5]) ~ 0+x)))
flat <- model(1, 1, alpha, NULL)
nested <- model(1-.751, 1-.586, .102, 1.201)
for (i in 1:2) {
  stopifnot(abs(simple[[i]]$supermarkup-flat$premium[i]) < 1e-5,
            abs(simple[[i]]$prices[1]-flat$abi_price[i]) < 1e-5)
}
stopifnot(all(round(nested$premium, 2) == c(1.20, 1.73, 1.83)),
          all(round(nested$benchmark, 2) == c(8.52, 8.96, 8.65)))
if ("millerCoorsReplication" %in% getNamespaceExports("coordination")) {
  replay <- coordination::millerCoorsReplication("Table 2")$summary
  stopifnot(max(abs(nested$premium-replay$supermarkup)) < 1e-5,
            max(abs(nested$benchmark-replay$bertrand)) < 1e-5,
            identical(nested$binding, replay$binding))
  message("Also verified coordination's Table 2 replay")
} else message("No exported nested replay. Checked Table 4 directly.")
check_case(rbind(data.frame(model = "flat", flat), data.frame(model = "nested", nested)),
           "miller", 1e-5)
