suppressPackageStartupMessages({
  library(financial)
  library(RTMB)
})
# Independent scalar objective, fixed benchmark outside utility, Gauss-Legendre nodes split at
# the current default boundary. The equity integrand vanishes there.
N <- 48
v <- 1:(N - 1)
L <- matrix(0, N, N)
L[cbind(v, v + 1)] <- v/sqrt(4 * v^2 - 1)
E <- eigen(L + t(L), symmetric = TRUE)
test <- function(d, co, debt, shape) {
  ces <- d == "ces"
  cour <- co == "cournot"
  barg <- co == "bargaining"
  M <- 10
  mc <- c(3, 3.2, 3.3)
  v <- if (ces)
    c(1, 1.2, 1.3) else c(0, 0.2, 0.4)
  par <- if (ces)
    list(gamma = 4, meanval = v) else list(alpha = -1, meanval = v)
  f <- do.call(antitrust::specify_model, c(list(financial::model_spec("debt", d, co), parameters = c(par,
    list(shareOutParm = shape)), prices = c(5, 5.3, 5.5), mcPre = mc, ownerPre = LETTERS[1:3],
    productID = letters[1:3], debtPre = debt, mktSize = M), if (d == "logit" && co == "bertrand") list(control.equ = list(tol = 1e-10))))
  deal <- antitrust::simulate(f, ownerPost = c("A", "A", "C"))
  w <- function(p) if (ces)
    v * p^(-3) else exp(v - p)
  B <- sum(w(calcPrices(f)))
  for (pre in c(TRUE, FALSE)) {
    p <- unname(calcPrices(deal, pre))
    x <- if (cour)
      unname(financial_results(deal)$quantities[[if (pre)
        "pre" else "post"]]) else p
    owner <- if (pre)
      1:3 else c(1, 1, 3)
    for (j in 1:3) {
      ix <- which(owner == owner[j])
      D <- sum(debt[ix])
      # Integrate against U. Use log odds for Cournot to handle endpoint logarithms.
      draw <- function(a, z) {
        if (!cour) {
          r <- w(a)
          return(M * sum(r[ix] * (1 - mc[ix]/a[ix]) * (if (ces) 1 else a[ix]))/(z + sum(r)) -
          D)
        }
        if (!ces)
          return(sum(a[ix] * (v[ix] - log(a[ix]/(M - sum(a))) - mc[ix])) - log(z) * sum(a[ix]) -
          D)
        unit <- (v/a)^0.25
        h <- sum(a * unit)
        t <- (M/z)^0.25
        for (k in 1:18) t <- t - (t^4 * z + t * h - M)/(4 * t^3 * z + h)
        t * sum(unit[ix] * a[ix]) - sum(mc[ix] * a[ix]) - D
      }
      cutoff <- if (D == 0 && !cour)
        35 else uniroot(function(y) draw(x, B * exp(y)), c(-35, 35), tol = 1e-13)$root
      panel <- function(lo, hi) {
        edges <- seq(lo, hi, len = 13)
        y <- as.vector(outer(E$values + 1, diff(edges)/2) + rep(edges[-13], each = N))
        u <- plogis(y)
        list(z = B * exp(y), weights = (hi - lo)/12 * E$vectors[1, ]^2 * dbeta(u, shape[1],
          shape[2]) * u * (1 - u))
      }
      nodes <- panel(-35, cutoff)
      full <- panel(-35, 35)
      eq <- function(a) sum(nodes$weights * draw(a, nodes$z))
      objective <- eq
      if (barg) {
        without <- w(x)
        without[j] <- 0
        other <- function(y) {
          z <- B * exp(y)
          pmax(M * sum(without[ix] * (x[ix] - mc[ix]))/(z + sum(without)) - D, 0) * dbeta(plogis(y),
          shape[1], shape[2]) * plogis(y) * plogis(-y)
        }
        disagreement <- integrate(other, -35, 35, rel.tol = 1e-11, abs.tol = 1e-12)$value
        objective <- function(a) {
          buyer <- M * sum(full$weights * log((full$z + sum(w(a)))/(full$z + sum(without))))
          (eq(a) - disagreement) * buyer
        }
      }
      t <- MakeTape(objective, x)
      g <- t$jacobian(x)[j]
      cat(d, co, sum(debt), pre, j, format(g, digits = 9), "\n")
      stopifnot(is.finite(g), abs(g) < 1e-07)
    }
  }
}
for (d in c("logit", "ces")) for (co in c("bertrand", "cournot", "bargaining")) {
  if (d == "ces" && co == "bargaining")
    next
  test(d, co, c(0.1, 0.2, 0.1), c(2, 3))
  test(d, co, c(0.3, 0.25, 0.15), c(3, 4))
}
