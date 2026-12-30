# Independent finite differences of the underlying objectives and state
# payments. Only published constructors and result readers are used.
library(antitrust)
library(financial)
stopifnot(packageVersion("financial") >= "0.2.0.9017")
cat("financial", as.character(packageVersion("financial")), "antitrust",
    as.character(packageVersion("antitrust")), "\n")
M <- 10
debt <- c(.35,.25,.15)
cost <- c(3,3.2,3.3)
p0 <- c(5,5.3,5.5)
shape <- c(2,3)
a <- 1.2
gamma <- 4
power <- .4

audit <- function(d, game) {
    ces <- d == "ces"
    auction <- game == "auction2nd"
    v <- if (ces) c(1,1.2,1.3) else c(0,.2,.4)
    pars <- if (ces) list(gamma = gamma) else list(alpha = -a)
    pars <- c(pars, list(meanval = v, shareOutParm = shape, referencePrices = p0))
    args <- list(spec = financial::model_spec("debt", d, game), parameters = pars,
                 prices = p0, mcPre = cost, ownerPre = LETTERS[1:3], mktSize = M,
                 debtPre = debt)
    if (game == "bargaining") args$bargpowerPre <- rep(power, 3)
    fit <- do.call(antitrust::specify_model, args)
    fees <- if (auction) c(.18,.15,.12) else numeric(3)
    deal <- simulate(fit, ownerPost = c("A","A","C"),
                     financingPost = if (auction) fees)
    weight <- function(p) if (ces) v * p^(1-gamma) else exp(v-a*p)
    B <- sum(weight(p0))
    avg <- function(fun, upper = 1) {
        if (upper <= 0) return(0)
        integrate(function(u) fun(B*u/(1-u))*dbeta(u,2,3),
                  0, upper, rel.tol = 1e-10, abs.tol = 1e-12, subdivisions = 2000L)$value
    }

    for (pre in c(TRUE, FALSE)) {
        firm <- if (pre) 1:3 else c(1,1,2)
        P <- unname(calcPrices(deal, pre))
        mc <- if (pre) cost else cost + fees
        q <- financial_results(deal)$quantities[[if (pre) "pre" else "post"]]
        if (auction) {
            # Iterate the original state payment identity at 20,000 quantiles.
            # The production CES solver instead bisects an aggregate index.
            n <- 20000L
            u <- qbeta((seq_len(n)-.5)/n,2,3)
            z <- B*u/(1-u)
            price <- matrix(mc, n, 3, byrow = TRUE)
            group <- function(x) t(rowsum(t(x), firm))
            for (j in seq_len(if (ces) 80 else 1)) {
                w <- if (ces) sweep(price^(1-gamma), 2, v, "*") else
                    matrix(weight(mc), n, 3, byrow = TRUE)
                share <- w / (z+rowSums(w))
                S <- group(share)[,firm]
                price <- if (ces) (price+sweep((1-S)^(1/(1-gamma)),2,mc,"*"))/2 else
                    sweep(-log1p(-S)/S/a,2,mc,"+")
            }
            units <- if (ces) M*share/price else M*share
            rent <- group(units*sweep(price,2,mc,"-"))
            default <- colMeans(sweep(rent,2,c(rowsum(debt,firm)),"-") < 0)
            risk <- financial_results(deal)$uncertainty_delta
            actual <- if (pre) risk$default_prob_pre else risk$default_prob_post[c("A","C")]
            err <- max(abs(P-colSums(price*units)/colSums(units)), abs(default-actual))
            stopifnot(err < 6e-5)
            # Changing just the fixed face should leave all payments invariant.
            same <- simulate(deal, debtPost = 2*debt)
            stopifnot(max(abs(calcPrices(same,FALSE)-calcPrices(deal,FALSE))) < 1e-7)
        } else {
            objective <- function(delta, j) {
                own <- which(firm == firm[j])
                D <- sum(debt[own])
                if (game == "cournot") {
                    qty <- q
                    qty[j] <- qty[j]+delta
                    return(avg(function(z) {
                        if (ces) {
                            base <- (v/qty)^(1/gamma)
                            lo <- 0
                            hi <- M/sum(qty*base)
                            for (k in 1:55) {
                                x <- (lo+hi)/2
                                high <- x^gamma*z+x*sum(base*qty) > M
                                lo <- ifelse(high,lo,x)
                                hi <- ifelse(high,x,hi)
                            }
                            revenue <- x*sum(qty[own]*base[own])
                        } else {
                            b <- (v-log(qty/(M-sum(qty))))/a
                            revenue <- sum(qty[own]*b[own])-log(z)*sum(qty[own])/a
                        }
                        pmax(revenue-sum(qty[own]*mc[own])-D,0)
                    }))
                }
                p <- P
                p[j] <- p[j]+delta
                w <- weight(p)
                earn <- function(weights) {
                    margin <- if (ces) 1-mc/p else p-mc
                    index <- if (game == "moncom") sum(weight(P)) else sum(weights)
                    gross <- M*sum(weights[own]*margin[own])
                    cut <- max(0, gross/D-index)
                    avg(function(z) gross/(z+index)-D, cut/(cut+B))
                }
                if (game != "bargaining") return(earn(w))
                if (ces) {
                    # Check the stipulated seller-share rule, not a Nash derivative.
                    T <- function(z) sum(w)/(sum(w)+z)
                    pay <- M*sum(w[own]*(1-mc[own]/p[own]))/sum(w)
                    cut <- max(0,pay/D-1)*sum(w)
                    moment <- function(k) avg(function(z) T(z)^k,cut/(B+cut))
                    eff <- sum(w[own])/sum(w)*moment(2)/moment(1)
                    return(1-mc[j]/p[j]-(1-power)/(gamma-(gamma-1)*eff))
                }
                wo <- w
                wo[j] <- 0
                seller <- earn(w)-earn(wo)
                buyer <- avg(function(z) M*log((z+sum(w))/(z+sum(wo)))/a)
                stopifnot(seller > 0, buyer > 0)
                (1-power)*log(seller)+power*log(buyer)
            }
            h <- 1e-4
            err <- max(abs(vapply(1:3, function(j)
                if (ces && game == "bargaining") objective(0,j) else
                    (objective(h,j)-objective(-h,j))/(2*h), numeric(1))))
            stopifnot(err < 1e-5)
        }
        cat(d, game, if (pre) "before" else "after", format(err, digits=4), "\n")
    }
}
for (d in c("logit","ces"))
    for (game in c("bertrand","moncom","cournot","bargaining","auction2nd")) audit(d,game)

# The CES rule is not generally Nash bargaining with expected log-index
# gains for the buyer. One product, no disagreement equity.
one <- antitrust::specify_model(financial::model_spec("debt","ces","bargaining"),
    parameters=list(meanval=1,gamma=4,referencePrices=5,shareOutParm=shape),
    ownerPre="A", mcPre=3, prices=5, debtPre=.35, mktSize=10, bargpowerPre=.4)
nash <- function(p) {
    T <- function(u) (1-u)/(1-u+(p/5)^3*u)
    net <- function(u) 10*(1-3/p)*T(u)-.35
    if (net(0)<=0) return(-Inf)
    cut <- uniroot(net,c(0,1),tol=1e-12)$root
    seller <- integrate(function(u) dbeta(u,2,3)*net(u),0,cut,rel.tol=1e-10)$value
    buyer <- integrate(function(u) -dbeta(u,2,3)*10*log1p(-T(u))/3,
                       0,1,rel.tol=1e-10)$value
    .6*log(seller)+.4*log(buyer)
}
p <- unname(calcPrices(one))
h <- 1e-5
slope <- (nash(p*exp(h))-nash(p*exp(-h)))/(2*h)
alt <- optimize(nash,c(3.2,8),maximum=TRUE,tol=1e-8)$maximum
stopifnot(abs(p-4.45243)<1e-5, slope>.25, nash(alt)>nash(p))
cat("CES seller-share price",p,"log-price derivative",slope,"alternative price",alt,"\n")
