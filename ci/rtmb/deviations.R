observed <- 0L
suppressPackageStartupMessages({
  library(antitrust)
  library(coordination)
  library(RTMB)
})
source("coordination/tests/testthat/helper-fixtures.R")
o <- fixture_bertrand(ownerPre = c("A", "A", "B", "C"), ownerPost = c("A", "A", "B", "B"))
capture <- function(fn, fit) {
  e <- environment(fn)
  if (!exists("collusive", e, inherits = FALSE))
    return()
  observed <<- observed + 1L
  ee <- list2env(list(fn = fn, fit = fit), parent = e)
  with(ee, {
    k <- j
    v <- deviating0 <- collusive
    v[k] <- fit$par * scale
    s <- object@slopes
    outside <- object@priceOutside
    M <- object@mktSize
    loss2 <- function(x) {
      p <- v + as.vector(diag(length(v))[, k, drop = FALSE] %*% (x * scale - v[k]))
      w <- exp(s$meanval + s$alpha * (p - outside))
      -sum(retention[k] * (p[k] - cost[k]) * M * w[k])/((1 + sum(w)) * magnitude)
    }
    t <- MakeTape(loss2, fit$par)
    H <- t$jacfun()$jacobian(fit$par)
    res <- c(value = abs(fn(fit$par) - loss2(fit$par)), grad = max(abs(t$jacobian(fit$par))),
      minEig = min(eigen(H, symmetric = TRUE)$values), hErr = max(abs(H - fit$hessian)))
    print(res)
    stopifnot(res[1] < 1e-08, res[2] < 1e-04, res[3] > 0, res[4] < 0.001)
  })
}
trace("optim", where = asNamespace("stats"), exit = quote(capture(fn, returnValue())), print = FALSE)
for (pre in c(TRUE, FALSE)) for (h in c(FALSE, TRUE)) {
  print(c(pre, h))
  print(calcProducerSurplusGrimTrigger(o, c(1, 3), rep(0.8, 4), pre, isCollusion = h))
}
untrace("optim", where = asNamespace("stats"))

stopifnot(observed == 8L)
