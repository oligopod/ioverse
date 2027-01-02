# One scalar outside share. The law supplies both integration and reporting.
setClass("ADShock", contains = "VIRTUAL")
setClass("ADBeta", contains = "ADShock", slots = c(shape = "numeric"),
    prototype = list(shape = c(2, 3)), validity = function(object) {
        s <- object@shape
        if (length(s) != 2 || any(!is.finite(s)) || min(s) < 2)
            return("Use two finite beta shapes >= 2 in this quadrature pilot")
        TRUE
    })
setGeneric("shockLaw", function(object) standardGeneric("shockLaw"))
setMethod("shockLaw", "ADBeta", function(object) {
    validObject(object)
    a <- object@shape[1]
    b <- object@shape[2]
    list(meanLogOdds = digamma(a) - digamma(b),
         tail = function(u) pbeta(u, a, b, lower.tail = FALSE),
         mass = function(u) u^(a - 1) * (1 - u)^(b - 1) / beta(a, b))
})

quadrature <- function(n) {
    i <- seq_len(n - 1L)
    L <- matrix(0, n, n)
    L[cbind(i, i + 1L)] <- i / sqrt(4 * i^2 - 1)
    ev <- eigen(L + t(L), symmetric = TRUE)
    list(t = (1 + ev$values) / 2, w = ev$vectors[1, ]^2)
}
standard <- quadrature(48)
refined <- quadrature(96)
integrateShock <- function(law, rule, fun, upper = 1) {
    u <- upper * rule$t^2
    sum(rule$w * 2 * upper * rule$t * law$mass(u) * fun(u / (1 - u)))
}

# Repayment terms and the claim being maximized are separate choices.
setClass("ADClaim", contains = "VIRTUAL")
setClass("ADLimited", contains = "ADClaim")
setClass("ADFullRecourse", contains = "ADClaim")
setGeneric("claimValue", function(object) standardGeneric("claimValue"))
setMethod("claimValue", "ADLimited", function(object) {
    function(state, j, D, law, rule) {
        b <- portfolio(state, j, D)
        integrateShock(law, rule, function(z)
            b$fixed + b$exposure * state$factor(z), b$upper)
    }
})
setMethod("claimValue", "ADFullRecourse", function(object) {
    function(state, j, D, law, rule) {
        sum(state$intercept[j]) - D +
            sum(state$loading[j]) * integrateShock(law, rule, state$factor)
    }
})

# A flat, always-insolvent equity objective cannot identify a best response.
# A full-recourse firm still internalizes operating profit in those states.
setGeneric("claimCheck", function(object) standardGeneric("claimCheck"))
setMethod("claimCheck", "ADLimited", function(object) function(b)
    stopifnot(b$exposure > 0, b$upper > 0, b$upper <= 1))
setMethod("claimCheck", "ADFullRecourse", function(object) function(b)
    stopifnot(is.finite(b$exposure), b$upper >= 0, b$upper <= 1))
