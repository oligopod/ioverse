# Common dissimilarity parameter, fixed nest membership, singleton outside good.
setClass("ADNestedLogit", contains = "ADLogit", slots = c(nest = "character"),
    validity = function(object) {
        if (!length(object@nest) || anyNA(object@nest) || any(!nzchar(object@nest)))
            return("Supply a nest for each product")
        TRUE
    })

setMethod("demandKernel", "ADNestedLogit", function(object) {
    group <- outer(object@nest, object@nest, "==") * 1
    totals <- function(v) as.vector(group %*% v)
    kernel <- callNextMethod()
    kernel$size <- length(object@nest)
    kernel$parameters <- c("alpha", "lambda")
    kernel$valid <- function(a) a[1] < 0 && a[2] > 0 && a[2] <= 1
    kernel$weights <- function(s, p, base, a) {
        w <- s * exp(a[1] * (p - base) / a[2])
        w * (totals(w) / totals(s))^(a[2] - 1)
    }
    kernel$inverse <- function(q, cost, a, base, s, M) {
        within <- log((q / totals(q)) / (s / totals(s)))
        between <- log(totals(q) / ((M - sum(q)) * totals(s)))
        p0 <- base + (between + a[2] * within) / a[1]
        shifted_prices(q, cost, p0, a[1])
    }
    kernel
})
