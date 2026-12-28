source("experiments/case-replication/check.R")
d <- antitrust::jetBlueSpirit
carriers <- c("JetBlue", "Spirit")
route <- function(x, key) {
  z <- x[x$route == key, ]
  stopifnot(nrow(z) == 2, setequal(z$carrier, carriers))
  z[match(carriers, z$carrier), ]
}
# Off-diagonal entries map the other carrier's dollar margin to a GUPPI.
pressure <- function(z, shares) {
  s <- z[[shares]]
  stopifnot(all(s > 0), sum(s) < 1, all(z$fare > 0))
  a <- matrix(rep(s, each = 2), 2) / ((1 - s) * z$fare)
  diag(a) <- 0
  a
}
estimate <- function(x, train, test, shares, basis) {
  a <- route(x, train)
  b <- route(x, test)
  margin <- solve(pressure(a, shares), a$guppi)
  if (basis == "fraction") margin <- margin * b$fare / a$fare
  stopifnot(all(margin > 0 & margin < b$fare))
  prediction <- drop(pressure(b, shares) %*% margin)
  # Independently delete each option, normalize all remaining traffic,
  # then value incremental passengers at the other airline's margin.
  s <- b[[shares]]
  traffic <- c(s, 1 - sum(s))
  for (i in 1:2) {
    j <- 3 - i
    diverted <- traffic[j] / sum(traffic[-i]) - traffic[j]
    stopifnot(abs(diverted * margin[j] / (s[i] * b$fare[i]) - prediction[i]) < 1e-12)
  }
  data.frame(train, test, shares, basis, carrier = carriers,
             own_training_margin_pct = 100 * solve(pressure(a, shares), a$guppi) / a$fare,
             predicted_pct = 100 * prediction, reported_pct = 100 * b$guppi,
             error_pp = 100 * (prediction - b$guppi),
             required_diversion_multiplier = b$guppi / prediction)
}
run <- function(x) {
  routes <- c("BOS-MCO", "BOS-LAS")
  out <- list()
  for (i in 1:2) for (shares in c("shares", "fareQuarterShare"))
    for (basis in c("fraction", "dollars"))
      out[[length(out) + 1]] <- estimate(x, routes[i], routes[3-i], shares, basis)
  do.call(rbind, out)
}
results <- run(d)
stopifnot(identical(run(d[c(4, 1, 3, 2), ]), results),
          all(abs(results$reported_pct[c(1, 2, 9, 10)] - c(2.4, 28.6, 3.1, 26.3)) < 1e-10))
check_case(results, "jetblue", 1e-7)
