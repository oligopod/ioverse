suppressPackageStartupMessages({
  library(financial)
  library(RTMB)
})
# Two independent Beta(2,3) draws. Split the integration domain at the break-even curve for
# each owner's debt. The boundary term is zero.
d <- data.frame(marketID = rep(c("b", "a"), 2), productID = rep(c("z", "x"), each = 2), prices = c(7,
  6, 8, 6), mcPre = c(4, 3, 5, 4), ownerPre = rep(c("2", "1"), each = 2), debtPre = c(0.1, 0,
  0.2, 0), meanval = c(0.8, 1, 0.9, 2))
f <- antitrust::specify_model(financial::model_spec("debt"), prices = d$prices, ownerPre = d$ownerPre,
  mcPre = d$mcPre, debtPre = d$debtPre, marketID = d$marketID, productID = d$productID, mktSize = c(a = 2,
    b = 1), parameters = list(alpha = c(b = -0.5, a = -1), meanval = d$meanval, shareOutParm = c(2,
    3)), control.equ = list(tol = 1e-10))
deal <- antitrust::simulate(f, updates = transform(d[c("marketID", "productID")], ownerPost = "merged"))
a <- c(-1, -0.5)
mc <- c(4, 5, 3, 4)
v <- c(2, 0.9, 1, 0.8)
M <- c(2, 1)
p0 <- unname(calcPrices(f))
weight <- function(p) exp(v + a * p)
B <- rowSums(matrix(weight(p0), 2))
N <- 44
k <- 1:(N - 1)
L <- matrix(0, N, N)
L[cbind(k, k + 1)] <- k/sqrt(4 * k^2 - 1)
E <- eigen(L + t(L), symmetric = TRUE)
node <- (1 + E$values)/2
mass <- E$vectors[1, ]^2
for (pre in c(TRUE, FALSE)) {
  p <- unname(calcPrices(deal, pre))
  owner <- if (pre)
    c(1, 1, 2, 2) else rep(1, 4)
  for (o in unique(owner)) {
    ix <- which(owner == o)
    D <- sum(c(0, 0.2, 0, 0.1)[ix])
    A <- function(x, i) M[i] * sum(((x - mc) * weight(x))[intersect(ix, c(i, i + 2))])
    S <- function(x, i) sum(weight(x)[c(i, i + 2)])
    u <- function(i, debt) {
      r <- A(p, i)/pmax(debt, 1e-30) - S(p, i)
      pmax(0, r/(pmax(0, r) + B[i]))
    }
    edges <- sort(unique(c(0, u(1, D - A(p, 2)/S(p, 2)), u(1, D), 1)))
    h <- rep(diff(edges), each = N)
    x <- rep(head(edges, -1), each = N) + node * h
    top <- u(2, D - A(p, 1)/(S(p, 1) + B[1] * x/(1 - x)))
    y <- as.vector(outer(node, top))
    w <- rep(h * mass * dbeta(x, 2, 3) * top, each = N) * mass * dbeta(y, 2, 3)
    z1 <- B[1] * rep(x/(1 - x), each = N)
    z2 <- B[2] * y/(1 - y)
    eq <- function(r) sum(w * (A(r, 1)/(S(r, 1) + z1) + A(r, 2)/(S(r, 2) + z2) - D))
    g <- MakeTape(eq, p)$jacobian(p)[ix]
    print(c(pre = pre, owner = o, g))
    stopifnot(max(abs(g)) < 1e-07)
  }
}
