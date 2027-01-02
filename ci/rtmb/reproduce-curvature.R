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
options(warn = 2)
o <- .debt_game("logit", "bertrand")
print(class(o@model))
print(o@model@slopes)
print(calcPrices(o, isMax = TRUE))
N <- 80
i <- 1:(N - 1)
L <- matrix(0, N, N)
L[cbind(i, i + 1)] <- i/sqrt(4 * i^2 - 1)
ev <- eigen(L + t(L), symmetric = TRUE)
points <- (ev$values + 1)/2
weights <- ev$vectors[1, ]^2
deal <- antitrust::simulate(o, ownerPost = c("A", "A", "C"))
u <- c(0, 0.2, 0.4)
M <- 10
mc <- c(3, 3.2, 3.3)
debt <- c(0.1, 0.2, 0.1)
B <- sum(exp(u - calcPrices(o)))
for (pre in c(TRUE, FALSE)) {
  p <- unname(calcPrices(deal, pre, isMax = TRUE))
  model <- financial:::.debt_endpoint(deal, pre)
  firms <- if (pre) model@ownerPre else model@ownerPost
  own <- if (pre)
    1:3 else c(1, 1, 3)
  for (f in unique(own)) {
    ix <- which(own == f)
    D <- sum(debt[ix])
    objective <- function(x) {
      w <- exp(u - x)
      R <- M * sum((x[ix] - mc[ix]) * w[ix])
      z <- R/D - sum(w)
      upper <- z/(B + z)
      U <- upper * points
      sum(upper * weights * 12 * U * (1 - U)^2 * (R/(sum(w) + B * U/(1 - U)) - D))
    }
    T <- MakeTape(objective, p)
    H <- T$jacfun()$jacobian(p)[ix, ix, drop = FALSE]
    calculated <- financial:::.debt_equity_hessian(model, pre, p, as.character(firms[ix[1]]))
    stopifnot(max(abs(calculated - H)) < 1e-6)
    grad <- T$jacobian(p)[ix]
    err <- max(abs(H - numDeriv::hessian(objective, p)[ix, ix, drop = FALSE]))
    cat(pre, f, "gradient", grad, "eigenvalues", eigen(H, symmetric = TRUE)$values, "FD error",
      err, "\n")
    stopifnot(max(abs(grad)) < 1e-06, err < 1e-05, max(eigen(H, symmetric = TRUE)$values) <
      0)
  }
}
