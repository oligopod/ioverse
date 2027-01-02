# Independently refine quadrature and vary a firm's products together
# holding competitors fixed. Check all games on both sides of the deal.
verify <- function(foc, x, own) {
    i <- seq_len(95L)
    L <- matrix(0, 96, 96)
    L[cbind(i, i + 1L)] <- i / sqrt(4 * i^2 - 1)
    ev <- eigen(L + t(L), symmetric = TRUE)
    fine <- list(t = (1 + ev$values) / 2, w = ev$vectors[1, ]^2)
    value <- attr(foc, "value")
    H <- foc(x, TRUE)
    largest <- -Inf
    gain <- 0
    change <- max(abs(value(x) - value(x, fine)))
    firms <- unique(own)
    for (k in seq_along(firms)) {
        j <- which(own == firms[k])
        block <- H[j, j, drop = FALSE]
        stopifnot(max(abs(block - t(block))) < 1e-8)
        largest <- max(largest, eigen(block, symmetric = TRUE)$values)
        offsets <- as.matrix(expand.grid(rep(list(c(-.05, -.01, 0, .01, .05)), length(j))))
        equity <- function(delta) {
            z <- x
            z[j] <- x[j] * (1 + delta)
            value(z, fine)[k]
        }
        gain <- max(gain, apply(offsets, 1, equity) - equity(0))
    }
    cat("max own eigenvalue", largest, "gain", gain, "quadrature change", change, "\n")
    stopifnot(largest < 0, gain < 1e-9, change < 1e-8, max(abs(foc(x))) < 1e-9)
}
