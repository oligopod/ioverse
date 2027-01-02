suppressPackageStartupMessages({
  library(antitrust)
  library(coordination)
  library(RTMB)
})
out <- list()
for (outside in c(FALSE, TRUE)) for (alpha in c(-1.4, 1.6)) for (active in list(rep(TRUE, 6), c(TRUE,
  FALSE, TRUE, TRUE, TRUE, FALSE))) {
  u <- c(1, 2, 1.5, 0.4, 0.8, 0.9)
  p <- seq(1, 3, len = 6)
  own <- c("A", "B", "A", "C", "D", "B")
  d <- coordination:::ple_logit(u, alpha, outside)
  game <- coordination:::ple_market(d, p, own, which(own %in% c("A", "B")), "A", active, -sign(alpha),
    p)
  S <- function(x) {
    z <- exp(u[active] + alpha * x)
    z/(as.numeric(outside) + sum(z))
  }
  v <- p[active]
  J <- MakeTape(S, v)$jacobian(v)
  markup <- coordination:::ple_markup(game, p, which(active))
  cost <- v - markup
  O <- outer(own[active], own[active], "==") * 1
  F <- MakeTape(function(x) as.vector(O %*% ((-sign(alpha)) * (x - cost) * S(x))), v)
  out[[length(out) + 1]] <- data.frame(outside, alpha, products = length(v), demand_J = max(abs(J -
    d(p, active)$J)), FOC = max(abs(diag(F$jacobian(v)))))
}
df <- do.call(rbind, out)
print(df)
stopifnot(max(df$demand_J, df$FOC) < 1e-10)
