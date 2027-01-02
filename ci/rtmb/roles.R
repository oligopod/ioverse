suppressPackageStartupMessages({
  library(antitrust)
  library(coordination)
  library(RTMB)
})
stopifnot(packageVersion("coordination") >= "0.1.1.9012", packageVersion("antitrust") >= "1.0.1.9042")
results <- list()
check <- function(id, test, x, y) {
  stopifnot(length(x) == length(y), length(x) > 0, isTRUE(all(is.finite(c(x, y)))))
  e <- max(abs(as.numeric(x) - as.numeric(y)))
  results[[length(results) + 1]] <<- data.frame(id, test, n = length(x), err = e, scaled = e/max(1,
    abs(c(x, y))))
  if (e > 1e-07)
    cat("Investigate", id, test, e, "\n")
}
audit <- function(o, pre, id, off = FALSE) {
  core <- is(o, "CoreFringeLogit") || is(o, "CoreFringeCES")
  ces <- is(o, "CES")
  b <- o@conduct == "bertrand"
  sub <- if (pre)
    rep(TRUE, length(o@shares)) else o@subset
  ix <- which(sub)
  n <- length(ix)
  if (off) {
    delta <- seq(0.95, 1.05, length.out = length(sub))
    if (pre)
      o@pricePre <- o@pricePre * delta else o@pricePost <- o@pricePost * delta
  }
  p <- as.numeric(if (pre) o@pricePre[ix] else o@pricePost[ix])
  own <- if (pre)
    o@firmOwnerPre[ix] else o@firmOwnerPost[ix]
  mc <- as.numeric(if (pre) o@mcPre[ix] else o@mcPost[ix])
  r <- as.numeric(getRetention(o, pre)[ix])
  sign <- if (o@output)
    1 else -1
  u <- as.numeric(o@slopes$meanval[ix])
  E <- o@mktSize
  outside <- o@priceOutside
  if (ces)
    g <- as.numeric(o@slopes$gamma) else a <- as.numeric(o@slopes$alpha)
  Q <- if (ces)
    function(v) {
      w <- u * v^(1 - g)
      E * w/(sum(w) + outside^(1 - g))/v
    } else function(v) {
    w <- exp(u + a * (v - outside))
    E * w/(1 + sum(w))
  }
  q <- Q(p)
  J <- MakeTape(Q, p)$jacobian(p)
  K <- solve(J)
  d <- coordination:::.coord_retained_demand(o, if (pre)
    o@pricePre else o@pricePost, sub)
  check(id, "quantities", d$q, q)
  check(id, "demand_J", d$J, J)
  check(id, "log_demand_J", d$normalized, J/q)
  if (!b)
    check(id, "inverse_K", d$K, K)
  # Two fixed-Jacobian inverse steps starting at exact p leave O(||dq||^3) error, so RTMB sees
  # exact first and second local inverse derivatives.
  inverse <- function(x) {
    v <- p + as.vector(K %*% (x - q))
    v + as.vector(K %*% (x - Q(v)))
  }
  act <- if (b)
    p else q
  O <- outer(own, own, "==") * 1
  profit <- function(x) {
    v <- if (b)
      x else inverse(x)
    y <- if (b)
      Q(x) else x
    as.vector(O %*% (sign * r * (v - mc) * y))
  }
  tape <- MakeTape(profit, act)
  G <- tape$jacobian(act)
  raw <- diag(G)
  if (core) {
    ic <- own %in% (if (pre)
      o@corePre else o@corePost)
    check(id, "core_FOC_zero", raw[ic], rep(0, sum(ic)))
    # Price-taking wrt aggregate demand denominator.
    fringe <- function(x) {
      if (b) {
        v <- x
        y <- if (ces)
          q * (x/p)^(-g) else q * exp(a * (x - p))
      } else {
        y <- x
        v <- if (ces)
          p * (x/q)^(-1/g) else p + log(x/q)/a
      }
      sign * r * (v - mc) * y
    }
    check(id, "fringe_FOC_zero", diag(MakeTape(fringe, act)$jacobian(act))[!ic], rep(0, sum(!ic)))
    return()
  }
  li <- which(own %in% (if (pre)
    o@leadersPre else o@leadersPost))
  fi <- setdiff(seq_len(n), li)
  raw0 <- if (ces)
    coordination:::.ces_raw_foc(o, act, pre, sub) else coordination:::.sk_raw_foc(o, act, pre, sub)
  check(id, "raw_FOC", raw0, raw)
  if (ces) {
    direct <- coordination:::.ces_direct_gradients(o, pre, sub)$values
    for (f in names(direct)) check(id, "CES_direct", direct[[f]], G[match(f, own), ])
  }
  if (off && !coordination:::.coord_mixed_retention(o, pre, sub))
    return()
  H <- tape$jacfun()$jacobian(act)[seq_len(n) + (seq_len(n) - 1) * n, , drop = FALSE]
  R <- -solve(H[fi, fi, drop = FALSE], H[fi, li, drop = FALSE])
  check(id, "response", stackelberg_response(o, pre), R)
  reduced <- raw[li] + rowSums(G[li, fi, drop = FALSE] * t(R))
  red0 <- if (ces)
    coordination:::.ces_reduced_leader_foc(o, pre, sub) else coordination:::.sk_reduced_leader_foc(o, pre, sub)
  check(id, "leader_FOC", red0, reduced)
  if (!off)
    check(id, "equilibrium_zero", c(raw[fi], reduced), numeric(n))
}
failed <- character()
for (kind in c("stack", "core")) for (d in c("logit", "ces")) for (k in c("bertrand", "cournot")) for (mode in c("plain",
  "mixed", "input")) {
  if (mode == "input" && d == "ces")
    next
  id <- paste(kind, d, k, mode, sep = "_")
  cat(id, "\n")
  tryCatch({
    args <- list(prices = c(3.5, 3.2, 3.8, 3.6, 4.2, 3.55, 4), shares = c(0.08, 0.11, 0.09,
      0.06, 0.1, 0.08, 0.07), ownerPre = c("A", "B", "A", "C", "B", "D", "E"), ownerPost = c("A",
      "B", "A", "C", "B", "C", "E"), demand = d, conduct = k, insideSize = 3.5, mcDelta = c(0.02,
      -0.04, 0.06, -0.02, 0.03, 0.01, -0.04), priceOutside = if (d == "logit") 0.35 else 1.12,
      output = mode != "input", revenueRetentionPre = if (mode == "mixed") c(0.88, 0.75, 0.95,
        1, 0.83, 0.67, 0.97) else rep(1, 7))
    if (d == "ces")
      args$gamma <- 3.25 else args$alpha <- 1.3
    if (kind == "stack") {
      args$leadersPre <- args$leadersPost <- c("A", "D")[1]
      o <- do.call(stackelberg, args)
    } else {
      args$corePre <- args$corePost <- c("A", "B")
      o <- do.call(core_fringe, args)
    }
    for (pre in c(TRUE, FALSE)) for (off in (if (kind == "stack")
      c(FALSE, TRUE) else FALSE)) audit(o, pre, paste(id, pre, off, sep = "_"), off)
  }, error = function(e) {
    failed <<- c(failed, id)
    print(e)
  })
}
df <- do.call(rbind, results)
print(aggregate(cbind(err, scaled) ~ test, df, max))
print(aggregate(n ~ test, df, sum))
print(failed)
stopifnot(!length(failed), max(df$scaled) < 1e-07)
