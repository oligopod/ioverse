source("experiments/case-replication/check.R")
library(vertical)
data("tempurSealy", package = "vertical")

# Order throughout: TS at MF, rival at MF, TS at Other, rival at Other.
stopifnot(isTRUE(all.equal(unname(tempurSealy$shares), c(.163, .088, .749))))
supplier <- rep(c("TS", "Rival"), 2)
store <- rep(c("MF", "Other"), each = 2)
post <- c("TS", "TS", "Other", "Other")
group <- c(1, 1, 2, 2)
total <- function(x) c(sum(x[1:2]), sum(x[3:4]))

# Standalone equilibrium in two common retail markups and, when negotiated,
# three external transfers. No fitted coefficients or package prices as inputs.
rebuild <- function(mix, sigma, pool, regime) {
  s <- .8 * c(.163, .088, .749 * mix, .749 * (1 - mix))
  S <- total(s)
  demand <- function(p, remove = integer()) {
    mass <- s / S[group] * exp((3000 - p) / (500 * sigma))
    mass[remove] <- 0
    inclusive <- S * total(mass)^sigma
    mass / total(mass)[group] * inclusive[group] / (.2 + sum(inclusive))
  }
  # Profit lost if one contract disappears while the other prices stay put.
  losses <- function(p) {
    q <- demand(p)
    t(vapply(1:4, function(i) q - demand(p, i), numeric(4)))
  }
  m <- 500 / (1 - S)
  cd <- 1500 - m[group]
  d <- losses(rep(3000, 4))
  seller <- d * outer(supplier, supplier, "==")
  buyer <- drop((d * outer(store, store, "==")) %*% m[group])
  target <- 450 * rowSums(seller)
  id <- if (pool == "wholesaler") supplier else 1:4
  odds <- ave(target * buyer, id, FUN = sum) / ave(buyer^2, id, FUN = sum)
  mu <- solve(seller, odds * buyer)
  cu <- 1500 - mu

  negotiated <- regime == "negotiated"
  equations <- function(x, solution = FALSE) {
    w <- if (negotiated) c(cu[1], x[3:5]) else rep(1500, 4)
    p <- cd + w + x[group]
    if (regime == "consolidated") p[1] <- p[1] - mu[1]
    q <- demand(p)
    # MF internalizes upstream profit on TS sales through Other.
    retail <- x[1:2] * (1 - total(q)) - c(500 + q[3] * (w[3] - cu[3]), 500)
    state <- list(w = w, p = p, q = q, cu = cu, cd = cd)
    if (!negotiated) return(if (solution) state else retail)
    change <- losses(p)
    gain <- function(firm) {
      profit <- (w - cu) * (supplier == firm) + (p - w - cd) * (post == firm)
      drop(change %*% profit)
    }
    gains <- vapply(2:4, function(i)
      c(gain(supplier[i])[i], gain(post[i])[i]), numeric(2))
    if (solution) {
      stopifnot(all(gains > 0))
      return(state)
    }
    c(retail, (gains[1, ] - odds[2:4] * gains[2, ]) / q[2:4])
  }
  start <- c(m, if (negotiated) rep(1500, 3))
  fit <- nleqslv::nleqslv(start, equations, method = "Newton")
  stopifnot(max(abs(fit$fvec)) < 1e-6)
  equations(fit$x, TRUE)
}

scenario <- function(mix, sigma, pool = "wholesaler", regime = "negotiated") {
  ref <- rebuild(mix, sigma, pool, regime)
  a <- unname(tempurSealy$shares)
  s <- .8 * c(a[1:2], a[3] * c(mix, 1 - mix))
  extra <- if (sigma == 1) list(demand = "logit") else
    list(demand = "logit_nests", nests = store, sigma = sigma)
  if (regime != "negotiated")
    extra <- c(extra, list(chain_level = "retailer", retailer_objective = regime))
  base <- do.call(vertical::calibrate, c(extra, list(
    shares = s, prices = rep(3000, 4), pricesUp = rep(1500, 4),
    margins = 500 / (1 - ave(s, store, FUN = sum)) / 3000, marginsUp = rep(.3, 4),
    ownerPre = store, ownerPreUp = supplier, constrain = pool,
    labels = paste(supplier, store, sep = "."))))
  fit <- withCallingHandlers(
    vertical::simulate(base, vertical::counterfactual(ownership = list(down = post))),
    warning = function(w) {
      if (regime == "divisional" && grepl("Divisional pricing.*TS.MF", conditionMessage(w)))
        invokeRestart("muffleWarning")
    })
  costs <- calcMC(fit)
  before <- calcPrices(fit, TRUE)
  after <- calcPrices(fit, FALSE)
  stopifnot(all(checkEquilibrium(fit)$status == "pass"),
            max(abs(calcShares(fit, TRUE) - s), abs(calcShares(fit, FALSE) - ref$q)) < 1e-7,
            max(abs(costs$up - ref$cu), abs(costs$down - ref$cd),
                abs(before$up - 1500), abs(before$down - 3000),
                abs(after$up - ref$w), abs(after$down - ref$p)) < .001)
  data.frame(mix, sigma, pool, regime,
             wholesale_pct = 100 * (ref$w[3] / 1500 - 1),
             retail_pct = 100 * (ref$p[3] / 3000 - 1),
             retail_margin_change_usd = (ref$p[3] - 3000) - (ref$w[3] - 1500),
             max_supplier_margin_miss_usd = max(abs(ref$cu - 1050)))
}

# Locate a zero, then compare the independently solved result and package on
# both sides. An interior root in this bracket does not establish uniqueness.
sweep_mix <- function(mix, pool) {
  effect <- function(sigma) rebuild(mix, sigma, pool, "negotiated")$p[3] - 3000
  root <- uniroot(effect, c(.4, 1), tol = 1e-8)$root
  grid <- sort(c(.4, .58, .65, 1, root - .001, root, root + .001))
  out <- do.call(rbind, lapply(grid, function(z) scenario(mix, z, pool)))
  stopifnot(all(out$wholesale_pct > 0), out$retail_pct[grid == root - .001] < 0,
            abs(out$retail_pct[grid == root]) < 1e-5, out$retail_pct[grid == root + .001] > 0)
  out
}
results <- rbind(sweep_mix(.25, "wholesaler"), sweep_mix(.40, "wholesaler"),
                 sweep_mix(.55, "wholesaler"), sweep_mix(.40, "pair"),
                 scenario(.40, 1, regime = "divisional"),
                 scenario(.40, 1, regime = "consolidated"))
check_case(results, "tempur", tolerance = 1e-5)
