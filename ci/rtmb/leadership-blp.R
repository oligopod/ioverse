suppressPackageStartupMessages({
  library(antitrust)
  library(coordination)
  library(RTMB)
})
source("coordination/tests/testthat/helper-fixtures.R")
o <- fixture_ple_blp(nNodes = 9L)
for (pre in c(TRUE, FALSE)) for (active in list(rep(TRUE, 4), c(TRUE, TRUE, FALSE, TRUE))) {
  g <- coordination:::ple_object_market(o, pre)
  p <- if (pre)
    o@pricePre else o@pricePost
  p <- p * c(1.1, 0.95, 1, 0.98)
  s <- o@slopes
  v <- p[active]
  Q <- function(x) {
    y <- 0
    for (i in seq_along(s$alphas)) {
      w <- exp(s$meanval[active] + s$alphas[i] * x)
      y <- y + s$drawWeights[i] * w/sum(w)
    }
    y
  }
  d <- g$demand(p, active)
  J <- MakeTape(Q, v)$jacobian(v)
  gaps <- c(shares = max(abs(d$share - Q(v))), J = max(abs(d$J - J)))
  print(gaps)
  stopifnot(max(gaps) < 1e-08)
}
