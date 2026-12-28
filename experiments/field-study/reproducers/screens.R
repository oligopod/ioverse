library(antitrust)
# Case 17. Single-product Bertrand FOCs supply conditional, dependent margins.
d <- pancakeSyrup
stopifnot(!anyDuplicated(d$ownerPre))
for (demand in c("logit","ces")) {
  w <- if (demand=="logit") d$shares else d$shares*d$prices
  f <- with(d,calibrate(demand, "bertrand", prices=prices,
    shares=w/sum(w), margins=-1/ownElasticity, ownerPre=ownerPre,labels=product))
  post <- simulate(f,counterfactual(ownership=d$ownerPost))
  print(demand)
  print(cbind(derived=-1/d$ownElasticity, fitted=calcMargins(f)))
  print(100*calcPriceDelta(post))
}
# Case 15. Compare the model's premium to the separate reference series.
library(coordination)
fit <- with(millerCoors,ple(prices=price,shares=share*0.5,margins=1-cost/price,
   ownerPre=brewer,ownerPost=post,coalitionPre=1:3,coalitionPost=1:3,leader="ABI"))
m <- vapply(c(TRUE,FALSE),function(pre)
  calcSupermarkup(fit,preMerger=pre,constrained=TRUE),numeric(1))
paper <- c(1.20,1.73)
print(rbind(fitted=c(m,100*diff(m)/m[1]),published=c(paper,100*diff(paper)/paper[1])))
stopifnot(diff(m)<0,diff(paper)>0)
