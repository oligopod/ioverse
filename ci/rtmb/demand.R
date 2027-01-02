suppressPackageStartupMessages({
  library(antitrust)
  library(RTMB)
})
p <- c(2, 2.2, 2.5)
s <- c(0.35, 0.25, 0.2)
m <- c(0.4, 0.35, 0.3)
d <- matrix(c(-1, 0.55, 0.45, 0.5, -1, 0.5, 0.4, 0.6, -1), 3, byrow = TRUE)
op <- 1:3
oo <- c(1, 1, 3)
fits <- list(logit = logit(p, s, m, ownerPre = op, ownerPost = oo, insideSize = 100), ces = ces(p,
  s, 1/(3 * (1 - s) + s), ownerPre = op, ownerPost = oo, insideSize = 100, priceOutside = 1.2),
  cesNested = suppressWarnings(ces.nests(p, s, m, ownerPre = op, ownerPost = oo, nests = c(1,
    1, 2), parmsStart = c(2, 4), insideSize = 100, priceOutside = 1.2)), linear = linear(p,
    c(30, 22, 16), m, d, ownerPre = op, ownerPost = oo, symmetry = FALSE), loglin = loglinear(p,
    c(30, 22, 16), m, d, ownerPre = op, ownerPost = oo), blp = specify("blp", "bertrand", prices = p,
    ownerPre = op, insideSize = 100, parameters = list(alpha = -1.5, sigma = 0.2, draws = c(-1,
      1), drawWeights = c(0.25, 0.75), meanval = c(0.2, 0.1, -0.1)))@model)
fits$blpNested <- fits$blp
fits$blpNested@slopes$sigmaNest <- 0.7
fits$logitNested <- suppressWarnings(logit.nests(p, s, m, ownerPre = op, ownerPost = oo, nests = c(1,
  1, 2), parmsStart = c(-1.5, 0.8), insideSize = 100))
fits$cesInput <- suppressWarnings(ces(p, s, m, output = FALSE, ownerPre = op, ownerPost = oo, insideSize = 100))
fits$logitInput <- logit(p, s, m, output = FALSE, ownerPre = op, ownerPost = oo, insideSize = 100)
fits$blpTiny <- suppressWarnings(specify("blp", "bertrand", prices = p, ownerPre = op, insideSize = 100,
  parameters = list(alpha = -1.5, sigma = 0.2, draws = c(-1, 1), drawWeights = c(0.25, 0.75),
    meanval = c(0.2, 0.1, -26)))@model)
prim <- function(o) {
  a <- o@slopes
  cls <- class(o)[1]
  if (cls == "Linear")
    return(function(x) as.vector(a %*% x) + o@intercepts)
  if (cls == "LogLin")
    return(function(x) exp(as.vector(a %*% log(x)) + o@intercepts))
  u <- a$meanval
  p0 <- o@priceOutside
  if (cls == "LogitBLP")
    return(function(x) {
      g <- a$sigmaNest
      ans <- 0
      for (i in seq_along(a$alphas)) {
        w <- exp((u + a$alphas[i] * (x - p0))/g)
        ans <- ans + a$drawWeights[i] * w/sum(w) * sum(w)^g/(1 + sum(w)^g)
      }
      ans
    })
  if (cls == "Logit")
    return(function(x) {
      w <- exp(u + a$alpha * (x - p0))
      w/(1 + sum(w))
    })
  if (cls == "CES")
    return(function(x) {
      w <- u * x^(1 - a$gamma)
      w/(p0^(1 - a$gamma) + sum(w))/x
    })
  h <- as.integer(o@nests)
  Z <- diag(length(a$sigma))[h, , drop = FALSE]
  g <- a$sigma
  if (cls == "LogitNests")
    return(function(x) {
      w <- exp((u + a$alpha * x)/g[h])
      S <- as.vector(t(Z) %*% w)
      v <- S^g
      w/S[h] * v[h]/(exp(a$alpha * p0) + sum(v))
    })
  if (cls == "CESNests")
    return(function(x) {
      w <- u * x^(1 - g[h])
      S <- as.vector(t(Z) %*% w)
      v <- S^((1 - a$gamma)/(1 - g))
      w/S[h] * v[h]/(p0^(1 - a$gamma) + sum(v))/x
    })
  stop(cls)
}
pf <- function(o, f, x, own, k, cost) {
  tape <- MakeTape(function(z) as.vector(own %*% ((z - cost) * k * f(z))), x)
  diag(tape$jacobian(x)) * if (o@output)
    1 else -1
}
out <- list()
for (n in names(fits)) {
  o <- fits[[n]]
  f <- prim(o)
  tp <- MakeTape(f, p)
  for (pre in c(TRUE, FALSE)) {
    x <- if (pre)
      o@pricePre else o@pricePost
    own <- if (pre)
      o@ownerPre else o@ownerPost
    cost <- if (pre)
      o@mcPre else o@mcPost
    k <- getRetention(o, pre)
    q <- tp(x)
    J <- tp$jacobian(x)
    E <- J * outer(1/q, x)
    el <- elast(o, pre)
    lev <- if (is(o, "CES"))
      calcShares(o, pre, revenue = TRUE)/x else if (is(o, "Logit"))
      calcShares(o, pre) else calcQuantities(o, pre)
    market <- if (is(o, "Logit"))
      sum(J %*% x)/sum(q) else sum(J) * weighted.mean(x, q)/sum(q)
    mcAD <- solve(own * t(J), -q)
    margin <- calcMargins(o, pre, level = TRUE)
    up <- if (pre && any(o@ownerPost != o@ownerPre)) {
      affected <- rowSums(abs(o@ownerPre - o@ownerPost)) > 0
      scale <- calcShares(o, TRUE, revenue = FALSE)[1]/q[1]
      ad <- (pf(o, f, x, o@ownerPost, getRetention(o, FALSE), o@mcPost) - pf(o, f, x, o@ownerPre,
        k, cost)) * scale
      max(abs(ad[affected] - upp(o)))
    } else NA_real_
    out[[paste(n, pre)]] <- c(level = max(abs(lev - q)), E = max(abs(E - el)), marketAD = market,
      marketR = unname(elast(o, pre, market = TRUE)), margin = max(abs(margin - (if (o@output) mcAD else -mcAD))),
      upp = up, partial = if (is(o, "LogitBLP")) max(abs(J - elast(o, pre, partial = TRUE))) else NA_real_)
    row <- out[[paste(n, pre)]]
    stopifnot(all(is.finite(row[c("level", "E", "marketAD", "marketR", "margin")])))
    if (pre && any(o@ownerPost != o@ownerPre)) stopifnot(is.finite(up))
    if (is(o, "LogitBLP")) stopifnot(is.finite(row["partial"]))
    if (n == "blpTiny" && pre)
      print(c(share = q[3], adE = E[3, 3], packageE = el[3, 3], adMC = x[3] - mcAD[3], packageMC = cost[3]))
  }
}
tab <- do.call(rbind, out)
print(tab, digits = 8)
fit <- specify("blp", "bertrand", prices = p, ownerPre = op, insideSize = 100, parameters = list(alpha = -1.5,
  sigma = 0.2, draws = c(-1, 1), drawWeights = c(0.25, 0.75), meanval = c(0.2, 0.1, -0.1)))
a <- simulate(fit, counterfactual(exit = 2:3))
stopifnot(abs(elast(a, FALSE)[1, 1] - elast(a, FALSE, market = TRUE)) < 1e-09)
stopifnot(max(abs(tab[, "marketAD"] - tab[, "marketR"])) < 1e-08, max(tab[, c("level", "E", "margin",
  "upp", "partial")], na.rm = TRUE) < 1e-08)
