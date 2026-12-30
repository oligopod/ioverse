# From the ioverse root, run Rscript --vanilla ci/check-armington.R.
# Independent market equations for lean/Ioverse/{Armington,Moncom}.lean.
library(trade)
near <- function(x, y, tol = 2e-7) {
  stopifnot(length(x) == length(y), all(is.finite(c(x, y))),
            all(abs(x - y) <= tol * pmax(1, abs(y))))
}

# Solve all buyer prices together. Compute expenditure shares directly
# and use the minimum of the net price gap and unused capacity in levels.
p0 <- c(3, 5, 7)
q0 <- c(13, 19, 11)
net0 <- c(3, 4, 7)
share <- p0*q0 / sum(p0*q0)
ids <- c("home", "east", "west")
duty <- c(.12, .04, .15)
market <- function(s, d, e, quota, capacity) {
  fit <- armington(p0, q0, s, e, d, tariffPre = c(0, .2, 0), labels = ids)
  policy <- counterfactual(duty = duty, quota = quota, capacity = capacity)
  r <- simulate(fit, policy)
  limit <- pmin(q0*quota, capacity)
  demand <- function(p) {
    w <- share*(p/p0)^(1-s)
    index <- if (s == 1) prod((p/p0)^share) else sum(w)^(1/(1-s))
    sum(p0*q0) * index^(1+d) * (w/sum(w)) / p
  }
  marginal <- function(q) net0 * (q/q0)^(1/e)
  residual <- function(z) {
    p <- exp(z)
    q <- demand(p)
    pmin(p/(1+duty) - marginal(q), limit-q)
  }
  p <- calcPrices(r, FALSE)
  q <- calcQuantities(r, FALSE)
  for (start in list(p0, p0*c(.83, 1.1, 1.3), p0*c(1.27, .95, .73))) {
    root <- nleqslv::nleqslv(log(start), residual, method = "Newton",
                             control = list(ftol = 1e-11, maxit = 150))
    near(root$fvec, numeric(3), 1e-8)
    near(p, exp(root$x))
    near(q, demand(exp(root$x)))
  }
  net <- p/(1+duty)
  rent <- net - marginal(q)
  slack <- limit - q
  stopifnot(all(slack >= -1e-7), all(rent >= -1e-7),
            all(abs(rent) < 1e-7 | abs(slack) < 1e-7))
  near(calcMargins(r, FALSE, level = TRUE), rent)
  # Integrate marginal costs, including rent on the binding sources.
  cost <- vapply(1:3, function(i)
    integrate(function(t) net0[i]*(t/q0[i])^(1/e[i]), 0, q[i],
              rel.tol = 1e-10)$value, numeric(1))
  near(calcProducerSurplus(r, FALSE), net*q - cost)
  # Force a fresh solve with a simultaneous merger and policy change.
  merged <- simulate(fit, combine_counterfactuals(policy,
    counterfactual(ownership = c(east = "home", west = "home"))))
  stopifnot(all(tariff_accounts(merged)$firm == "home"))
  near(calcPrices(merged, FALSE), p)
  near(calcQuantities(merged, FALSE), q)
  near(calcProducerSurplus(merged, FALSE), net*q - cost)
  rent
}

unlimited <- rep(Inf, 3)
for (s in c(.7, 1, 2.6)) {
  near(market(s, -1.4, c(1.3, 4, 2), unlimited, unlimited), numeric(3))
  rents <- market(s, -1, c(1.3, 4, Inf), c(Inf, .7, Inf), c(Inf, Inf, 7))
  stopifnot(abs(rents[1]) < 1e-7, all(rents[2:3] > .01))
  market(s, 0, c(1.3, 4, 2), c(Inf, .8, Inf), unlimited)
  # Elastic demand still pins down the index when all sources bind.
  stopifnot(all(market(s, -1, c(1.3, 4, Inf), unlimited, .5*q0) > .01))
}
# At fixed demand, exact saturation leaves the scale of prices free.
# Both p0 and 2*p0 clear the quantities and yield nonnegative rents.
fixed <- armington(p0, q0, 2, c(1, 2, 3), 0)
for (k in c(1, 2)) {
  p <- k*p0
  P <- sum(share*(p/p0)^(-1))^(-1)
  near(q0*((p/p0)/P)^(-2), q0)
  stopifnot(all(p >= p0))
}
msg <- tryCatch(simulate(fixed, counterfactual(capacity = q0)), error = conditionMessage)
stopifnot(is.character(msg), grepl("cannot uniquely clear", msg, fixed = TRUE))
message("Armington passed 12 markets from 3 starts, merger neutrality and the all-capped boundary.")

# Compare vertical pricing equations with direct maximization of
# perceived profits at fixed buyer activity, including a specific duty.
for (kind in c("ces", "logit")) for (tau in c(0, .23)) for (b in c(0, .31)) {
  markets <- data.frame(id = c("raw", "sale"), size = c(NA, 90),
    alpha = c(NA, 2.7), demand = c(NA, "ces"), supply = "moncom", outside = FALSE)
  products <- data.frame(id = c("a", "b"), market = markets$id,
    owner = c("A", "B"), price = c(NA, 4), delta = c(NA, 0), cost = c(1.2, .45))
  input <- data.frame(product = "b", category = "material", model = kind, elasticity = 3.4)
  edge <- data.frame(id = "ab", input = "a", output = "b", category = "material",
                     price = 1.7, tariff = tau, duty = b)
  if (kind == "ces") edge$weight <- 1 else edge$meanval <- 0
  chain <- vertical::supply_chain(markets, products, input, edge)
  state <- vertical::chain_state(vertical::specify_model(chain))
  delivered <- function(w) w/(1-tau) + b
  profit <- function(w) {
    volume <- if (kind == "ces") delivered(w)^(-3.4) else exp(-3.4*delivered(w))
    (w-1.2)*volume
  }
  w <- optimize(profit, c(.1, 12), maximum = TRUE, tol = 1e-10)$maximum
  cost <- .45 + delivered(w)
  retail <- optimize(function(p) (p-cost)*p^(-2.7), c(.1, 25),
                     maximum = TRUE, tol = 1e-10)$maximum
  near(state$prices, c(retail, w))
}
message("Vertical passed 8 direct profit maximizations for Logit and CES inputs.")

# Neither package price predictions nor package-calibrated weights enter
# the expenditure allocation below. Hold physical costs fixed in each model.
for (i in seq_len(nrow(section232))) {
  x <- section232[i, ]
  p <- c(1, 1+x$duty, 1)
  q <- c(x$domestic, x$imports*x$covered, x$imports*(1-x$covered))
  s <- x$substitution
  tau <- 1 - 1/p
  flat <- armington(p, q, s, unlimited, tariffPre = tau)
  mono <- calibrate("ces", "moncom", prices = p, quantities = q,
                    margins = rep(1/s, 3), tariffPre = tau)
  for (rate in list(numeric(3), c(0, .1, 0), c(.025, .19, .08), p-1)) {
    expected <- 1+rate
    weights <- p*q*(expected/p)^(1-s)
    volume <- sum(p*q) * weights/sum(weights) / expected
    for (model in list(flat, mono)) {
      r <- simulate(model, counterfactual(duty = rate))
      near(calcPrices(r, FALSE), expected)
      near(calcQuantities(r, FALSE), volume)
    }
  }
}
message("Flat Armington and CES moncom passed 8 Section 232 tariff comparisons.")

# For arm_ces_purchases, use the original data to construct expenditure
# weights. Check the target quantities independently of its reporting code.
for (conduct in c("moncom", "bertrand")) {
  p <- c(2.1, 1.7, 3.5, 2.5)
  q <- c(30, 11, 35, 16)
  s <- 2.8
  e <- c(2, 3, Inf, 5)
  tau <- c(.1, .08, 0, .22)
  firms <- c("a", "a", "b", "c")
  a <- armington(p, q, s, e, tariffPre = tau, owner = firms)
  f <- respecify(a, conduct = conduct)
  v <- f@model@slopes$meanval
  near(v/v[1], (q/q[1]) * (p/p[1])^s)
  B <- sum(p*q)
  units <- function(price) {
    w <- v * price^(1-s)
    B * w / (sum(w) * price)
  }
  near(units(p), q)
  mc <- (1-tau)*calcMC(f)
  if (conduct == "bertrand") {
    for (j in seq_along(p)) {
      profit <- function(delta) {
        z <- p
        z[j] <- z[j] + delta
        sum(((1-tau)*z - mc) * units(z) * (firms == firms[j]))
      }
      near((profit(1e-5) - profit(-1e-5)) / 2e-5, 0)
    }
  } else {
    near(mc, (1-tau)*p*(1-1/s))
  }
  back <- respecify(f, conduct = "armington", supplyElasticity = e)
  near(calcPrices(back, producer = TRUE), p*(1-tau))
  near(calcQuantities(back), q)
  step <- counterfactual(duty = c(.05, 0, .2, .12))
  near(calcQuantities(simulate(a, step), FALSE),
       calcQuantities(simulate(back, step), FALSE))
}
message("Armington passed all four CES conversions and supply checks.")
