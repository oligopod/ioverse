# Compare the portfolio identities with solved games, before and after a merger.
library(antitrust)
near <- function(a, b, tol = 1e-5)
  stopifnot(length(a) == length(b), all(is.finite(a)), all(abs(a - b) < tol))
for (ces in c(FALSE, TRUE)) for (auction in c(FALSE, TRUE)) {
  price <- c(2, 2.5, 3)
  shares <- if (ces) c(.4,.35,.25) else c(.3,.25,.2)
  # Set gamma = 3 and alpha = -2, so all three calibration targets agree.
  margin <- if (ces) {
    if (auction) 1 - sqrt(1-shares) else 1/(3-2*shares)
  } else {
    if (auction) -log1p(-shares)/(2*shares*price) else 1/(2*(1-shares)*price)
  }
  fit <- calibrate(if (ces) "ces" else "logit", if (auction) "auction2nd" else "bertrand",
        prices = price, shares = shares,
        margins = margin, ownerPre = LETTERS[1:3], insideSize = 100)
  x <- simulate(fit, counterfactual(ownership = c("A","A","C")))
  for (before in c(TRUE,FALSE)) {
    s <- calcShares(x, preMerger = before, revenue = ces)
    S <- if (before) s else c(rep(sum(s[1:2]), 2), s[3])
    m <- calcMargins(x, preMerger = before, level = !ces)
    if (ces) {
      g <- x@slopes$gamma
      if (auction) near((1-g)*(-log1p(-m)), log1p(-S))
      else near(m * (g - (g-1)*S), rep(1,3))
    } else {
      a <- x@slopes$alpha
      ratios <- diversion(x, preMerger = before, revenue = FALSE)
      for (j in 1:3) near(ratios[j,-j], s[-j]/(1-s[j]))
      if (auction) near(a*m*S, log1p(-S))
      else near(-a*m*(1-S), rep(1,3))
    }
  }
}
# Two independent bargaining pairs with unequal bargaining weights.
s <- c(.15,.2)
power <- c(.4,.65)
u <- c(1,1.2)
d <- c(.5,.6)
md <- 1/(1-s)
mu <- (1-power)/power*md
w <- u+mu
p <- w+d+md
v <- vertical::calibrate("logit", prices=p, shares=s, margins=md/p,
     ownerPre=c("D1","D2"), pricesUp=w, marginsUp=mu/w,
     ownerPreUp=c("U1","U2"), insideSize=35, constrain="pair")
result <- simulate(v, counterfactual(costs=list(up=c(-.1,0),down=c(0,-.05))))
near(result@up@bargpowerPost, power)
near(result@up@pricePost, power*u*c(.9,1) + (1-power)*(result@down@pricePost-d*c(1,.95)))
cat("Logit and CES portfolio pricing, auction rents and vertical bargaining passed.\n")
