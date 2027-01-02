# Common dissimilarity parameter, fixed nest membership, singleton outside good.
setClass("ADNestedLogit", contains = "ADLogit", slots = c(nest = "character"),
    validity = function(object) {
        if (!length(object@nest) || anyNA(object@nest) || any(!nzchar(object@nest)))
            return("Supply a nest for each product")
        TRUE
    })

setMethod("demandSize", "ADNestedLogit", function(object) length(object@nest))
setMethod("parameterNamesAD", "ADNestedLogit", function(object) c(callNextMethod(), "lambda"))
setMethod("parameterDomain", "ADNestedLogit", function(object)
    function(a) a[1] < 0 && a[2] > 0 && a[2] <= 1)
nestTotals <- function(object) {
    group <- outer(object@nest, object@nest, "==") * 1
    function(v) as.vector(group %*% v)
}
setMethod("demandWeights", "ADNestedLogit", function(object) {
    totals <- nestTotals(object)
    function(s, p, base, a, available = rep(1, length(s))) {
        w <- available * s * exp(a[1] * (p - base) / a[2])
        empty <- totals(available) == 0
        w * ((totals(w) + empty) / totals(s))^(a[2] - 1)
    }
})
setMethod("inverseDemand", "ADNestedLogit", function(object) {
    totals <- nestTotals(object)
    function(q, cost, a, base, s, M) {
        within <- log((q / totals(q)) / (s / totals(s)))
        between <- log(totals(q) / ((M - sum(q)) * totals(s)))
        p0 <- base + (between + a[2] * within) / a[1]
        shifted_prices(q, cost, p0, a[1])
    }
})
