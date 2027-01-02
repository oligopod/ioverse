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
        claim <- claimValue(g@supply@claim)
        law <- shockLaw(g@shock)
        model <- demandKernel(g@demand)
        surplus <- buyerSurplus(g@demand)
        gains <- function(x, rule) {
            p <- x[ix]
            a <- x[par_ix]
            state <- state_at(x)
            w <- function(keep) model$weights(g@shares, p, g@base, a, keep)
            total <- sum(w(rep(1, n)))
            lapply(ix, function(i) {
                j <- owners == owners[i]
                D <- sum(debt[j])
                alt <- w(as.numeric(ix != i))
                buyer <- integrateShock(law, rule, function(z)
                    surplus(total + z, a, g@budget) - surplus(sum(alt) + z, a, g@budget))
                seller <- claim(state, j, D, law, rule)
                # With no products left, the firm still owes D under full recourse.
                absent <- priceState(alt, p, x[n + ix], a, g@budget, model)
                seller <- seller - claim(absent, j, D, law, rule)
                list(buyer = buyer, seller = seller)
            })
        }
        value <- function(x, rule = standard) {
            b <- gains(x, rule)
            do.call(c, lapply(ix, function(i)
                beta[i] * log(b[[i]]$buyer) + (1 - beta[i]) * log(b[[i]]$seller)))
        }
        check <- function(x) stopifnot(all(unlist(gains(x, standard)) > 0))
        list(bilateral = TRUE, rows = ix, value = value, check = check)
    }
})
