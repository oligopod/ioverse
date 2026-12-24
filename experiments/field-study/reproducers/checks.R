library(antitrust)
# Independent units, ownership and identifying restrictions. Use frozen inputs.
d <- longDistance
stopifnot(d$product[1]=="ATT",d$product[2]=="MCI")
p <- d$prices
s <- d$shares/sum(d$shares)
pbar <- sum(s*p)
h <- d$margins[1]*p[1]
# With s0 the outside share, the two Bertrand restrictions give
# h |alpha| (1 - (1-s0)s_ATT) = 1, and |alpha| pbar s0 = 0.7.
s0 <- .7*h*(1-s[1])/(pbar - .7*h*s[1])
alphaAbs <- .7/(pbar*s0)
mci <- 1/(alphaAbs*p[2]*(1-s[2]*(1-s0)))
# Cournot requires h |alpha| = 1 + (1-s0) s_ATT / s0.
floorElast <- pbar*s[1]/h
stopifnot(floorElast > .7, abs(mci-.2573363)<1e-5)
print(c(outside=s0,slopeMagnitude=alphaAbs,MCI_margin=mci,Cournot_elasticity_floor=floorElast))
f <- with(d,calibrate("logit","bertrand",variant="alm",prices=prices,shares=shares,
             margins=ifelse(product=="ATT",margins,NA_real_),mktElast=-.7,ownerPre=ownerPre,labels=product))
keep <- respecify(f,conduct="cournot",variant="standard")
refit <- with(d,calibrate("logit","cournot",variant="alm",prices=prices,shares=shares,
             margins=ifelse(product=="ATT",margins,NA_real_),mktElast=-.7,ownerPre=ownerPre,labels=product))
for (m in list(f,keep,refit)) {
  x <- simulate(m,counterfactual(ownership=d$ownerPost))
  print(c(margin_MCI=calcMargins(m)[2],100*calcPriceDelta(x)[1:2]))
}
stopifnot(abs(calcMargins(keep)[2]-(1+s[2]*(1-s0)/s0)/(alphaAbs*p[2]))<1e-5)
# Normalization by only the merging parties erases the competitor.
a <- anthemCigna
gain <- function(s,theta) {
 total <- sum(s)
 before <- -log1p(-total*(1-(1-s/total)^theta))
 100*((-log1p(-total))/sum(before)-1)
}
theta <- c(flat=1,nested=attr(a,"theta"))
bad <- sapply(theta,function(t)gain(a$shares[1:2]/sum(a$shares[1:2]),t))
good <- sapply(theta,function(t)gain(a$shares[1:2]/sum(a$shares),t))
print(rbind(merging_only=bad,whole_market=good))
stopifnot(all(is.infinite(bad)),all(is.finite(good)))
# Price effects must use the same units and reference brand on both sides.
for(d in list(motorOil,pancakeSyrup)){
 isOil <- "Pennzoil" %in% d$product
 k <- if(isOil)"Pennzoil" else "LogCabin"
 j <- match(k,d$product)
 z <- d$shares*d$prices
 m <- with(d,calibrate("pcaids","bertrand",prices=prices,shares=z/sum(z),
     ownerPre=ownerPre,labels=product,knownElast=ownElasticity[j],knownElastIndex=j,mktElast=-1))
 x <- simulate(m,counterfactual(ownership=d$ownerPost))
 l <- 100*log1p(calcPriceDelta(x))
 print(data.frame(product=d$product,benchmark=100*d$effect,prediction=l-l[d$product=="Private"]))
}
# Restore unchanged firms in an HHI level, even when their deltas cancel.
with(krogerAlbertsons,print(data.frame(market,postHHI,deltaHHI,remedyHHI,remedyDelta)))
print(with(taxSoftware,c(pre=HHI(shares,ownerPre),post=HHI(shares,ownerPost))))
print(c(pre=sum(c(32,28,23,17)^2),post=sum(c(60,23,17)^2),delta=2*32*28))
