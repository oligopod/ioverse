suppressPackageStartupMessages({
  library(financial)
  library(RTMB)
})
# Three banks, two of which merge in the post-merger experiment.
.debt_game <- function(d, co, ...) {
  pars <- if (d == "ces") list(gamma = 4, meanval = c(1, 1.2, 1.3)) else
    list(alpha = -1, meanval = c(0, .2, .4))
  antitrust::specify_model(financial::model_spec("debt", d, co),
    parameters = c(pars, list(shareOutParm = c(2, 3))),
    prices = c(5, 5.3, 5.5), mcPre = c(3, 3.2, 3.3), ownerPre = LETTERS[1:3],
    productID = letters[1:3], debtPre = c(.1, .2, .1), mktSize = 10, ...)
}
for (d in c("logit", "ces")) {
  ces <- d == "ces"
  o <- .debt_game(d, "auction2nd", financingPre = c(0.1, 0.2, 0.3))
  p <- unname(calcPrices(o))
  cost <- unname(calcMC(o))
  m <- o@model
  w <- if (ces)
    function(x) c(1, 1.2, 1.3) * x^(-3) else function(x) exp(c(0, 0.2, 0.4) - x)
  R <- sum(w(if (ces) p else cost))
  for (f in list(1:3, c(1, 1, 2), rep(1, 3))) {
    D <- rowsum(c(0.1, 0.2, 0.1), f)[, 1]
    W <- rowsum(w(cost), f)[, 1]
    state <- function(a) financial:::.auction_state(m, TRUE, p, f, a, cost)
    risk <- state(D)$risk
    for (j in seq_along(D)) {
      # Invert rents to get the implied outside utility, then differentiate.
      s0 <- if (ces)
        uniroot(function(s) 10 * s * (1 - (1 - s)^(1/3)) - D[j], c(0, 1), tol = 1e-13)$root else 1 - exp(-D[j]/10)
      F <- function(s) {
        B <- W[j] * (1 - s)/s
        Z <- if (ces)
          B * (1 - sum(W/(B + W))) else W[j]/s - sum(W)
        U <- Z/(Z + R)
        debt <- if (ces)
          10 * s * (1 - (1 - s)^(1/3)) else -10 * log(1 - s)
        c(debt, U, (1 - U)^3 * (1 + 3 * U))
      }
      ad <- MakeTape(F, s0)$jacobian(s0)
      h <- numeric(length(D))
      h[j] <- 1e-05
      fd <- (state(D + h)$risk[, j] - state(D - h)$risk[, j])/2e-05
      err <- max(abs(fd - ad[2:3]/ad[1]))
      value <- max(abs(risk[, j] - F(s0)[2:3]))
      print(c(d, length(D), j, value, err))
      stopifnot(value < 1e-07, err < 1e-06)
    }
  }
}
