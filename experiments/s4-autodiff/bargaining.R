# Each product is a bilateral negotiation. The seller owns its portfolio.
setClass("ADNash", contains = "ADBertrand", slots = c(buyer = "numeric"),
    prototype = list(buyer = .5), validity = function(object) {
        b <- object@buyer
        if (!length(b) || any(!is.finite(b)) || any(b < 0 | b >= 1))
            return("Buyer power must be in [0,1)")
        TRUE
    })

setMethod("objectiveRule", "ADNash", function(object) {
    function(g, state_at, debt, par_ix) {
        owners <- g@supply@owners
        n <- length(owners)
        ix <- seq_len(n)
        stopifnot(length(object@buyer) %in% c(1L, n))
        beta <- rep_len(object@buyer, n)
        model <- demandKernel(g@demand)
        surplus <- buyerSurplus(g@demand)
        gains <- function(x, rule) {
            p <- x[ix]
            a <- x[par_ix]
            state <- state_at(x)
            w <- function(keep) model$weights(g@shares, p, g@base, a, keep)
            total <- sum(w(rep(1, n)))
            u <- rule$t^2
            z <- u / (1 - u)
            mass <- 24 * rule$w * rule$t * u * (1 - u)^2
            lapply(ix, function(i) {
                j <- owners == owners[i]
                D <- sum(debt[j])
                alt <- w(as.numeric(ix != i))
                buyer <- sum(mass * (surplus(total + z, a, g@budget) -
                                     surplus(sum(alt) + z, a, g@budget)))
                seller <- expectedEquity(state, j, D, rule)
                if (sum(j) > 1) {
                    # Reallocate demand while retaining the entire debt obligation.
                    sibling <- j & ix != i
                    A <- g@budget * sum((alt * model$margin(p, x[n + ix]))[sibling])
                    A <- (A + abs(A)) / 2
                    gap <- A - D * sum(alt)
                    positive <- (gap + abs(gap)) / 2
                    upper <- if (D == 0) 1 else positive / (D + positive)
                    v <- upper * u
                    seller <- seller - sum(24 * rule$w * rule$t * upper * v * (1 - v)^2 *
                        (A / (sum(alt) + v / (1 - v)) - D))
                }
                list(buyer = buyer, seller = seller)
            })
        }
        standard <- list(t = nodes, w = weights)
        value <- function(x, rule = standard) {
            b <- gains(x, rule)
            do.call(c, lapply(ix, function(i)
                beta[i] * log(b[[i]]$buyer) + (1 - beta[i]) * log(b[[i]]$seller)))
        }
        check <- function(x) stopifnot(all(unlist(gains(x, standard)) > 0))
        list(rows = ix, value = value, check = check)
    }
})
