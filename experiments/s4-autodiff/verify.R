# Independently refine quadrature and vary a firm's products together
# holding competitors fixed. Check all games on both sides of the deal.
verify <- function(foc, x, own) {
    fine <- refined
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
        steps <- c(-.05, -.01, 0, .01, .05)
        offsets <- if (length(j) <= 3L) {
            as.matrix(expand.grid(rep(list(steps), length(j))))
        } else {
            # Bound work for large owners. Try each product and the whole portfolio.
            directions <- rbind(diag(length(j)), rep(1, length(j)))
            do.call(rbind, lapply(steps, function(d) d * directions))
        }
        equity <- function(delta) {
            z <- x
            z[j] <- x[j] * (1 + delta)
            value(z, fine)[k]
        }
        gain <- max(gain, apply(offsets, 1, equity) - equity(0))
    }
    stopifnot(largest < 0, gain < 1e-9, change < 1e-8, max(abs(foc(x))) < 1e-9)
    invisible(c(curvature = largest, gain = gain, quadrature = change))
}
