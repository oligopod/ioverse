# Differentiate the package's actual Helmert transform in free share
# coordinates, omitting one share per cell. No Stan fit is needed.
basis <- getFromNamespace(".relative_share_basis", "antitrustBayes")
check <- function(cell, mass) {
  H <- basis(cell)
  groups <- split(seq_along(cell), cell)
  x <- mass / ave(mass, cell, FUN = sum)
  d <- length(x)-length(groups)
  stopifnot(ncol(H) == d)
  if (d == 0) {
    stopifnot(all(x == 1))
    return(invisible(NULL))
  }
  z <- function(y) drop(crossprod(H, log(y)))
  stopifnot(max(abs(crossprod(H)-diag(d))) < 1e-12,
            max(abs(z(x)-z(mass))) < 1e-12)
  expected <- -sum(log(x)) - sum(log(lengths(groups)))/2
  for (reverse in c(FALSE, TRUE)) {
    cols <- lapply(groups, function(ii) {
      if (reverse) ii <- rev(ii)
      lapply(ii[-1], function(i) {
        e <- numeric(length(x))
        h <- min(x[c(i, ii[1])])*1e-4
        e[c(i, ii[1])] <- c(h,-h)
        (z(x+e)-z(x-e))/(2*h)
      })
    })
    J <- do.call(cbind, do.call(c, cols))
    actual <- as.numeric(determinant(J, logarithm = TRUE)$modulus)
    stopifnot(is.finite(actual), abs(actual-expected) < 1e-6)
  }
  # Evaluate both triangular diagonal products separately.
  logratio <- 0
  for (ii in groups) {
    M <- 1
    for (j in rev(seq_along(ii)[-1])) {
      u <- 1-x[ii[j]]/M
      logratio <- logratio + log(sqrt((j-1)/j)/(u*(1-u))) - log(M)
      M <- M*u
    }
    stopifnot(abs(M-x[ii[1]]) < 1e-12)
  }
  stopifnot(abs(logratio-expected) < 1e-10)
}
for (n in 1:9) check(rep(1,n), seq_len(n)^2)
cell <- c(3,1,1,2,3,1,1,3)
mass <- c(.03,1,.2,.8,3,.5,.7,.3)
check(cell, mass)
check(rev(cell), rev(mass))
message("Helmert volumes passed for singletons, cells of sizes 2 to 9 and interleaved cells")
