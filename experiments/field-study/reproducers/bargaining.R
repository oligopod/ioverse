library(vertical)
d <- republicSantek
post <- ifelse(d$collection=="Santek","Republic",d$collection)
z <- with(d,list(pricesUp=disposalPrice,marginsUp=ifelse(disposal==collection,NA,disposalMargin/disposalPrice),
                 ownerPreUp=disposal,constrain="wholesaler"))
x <- with(d,list(prices=collectionPrice,shares=volume/sum(volume),margins=collectionMargin/collectionPrice,ownerPre=collection))
f <- do.call(calibrate,c(list(demand="logit"),x,z))
a <- simulate(f,ownerPost=list(down=post,up=d$disposal))
names(x) <- paste0(names(x),"Down")
b <- do.call(vertical.barg,c(x,z,list(ownerPostDown=post,ownerPostUp=d$disposal)))
stopifnot(isTRUE(all.equal(getParms(a),getParms(b))),
          isTRUE(all.equal(ownership_table(a),ownership_table(b))),
          isTRUE(all.equal(calcMC(a,FALSE),calcMC(b,FALSE))))
result <- function(m){
  avg <- function(pre) sapply(calcPrices(m,pre),weighted.mean,w=calcShares(m,pre))
  c(100*(avg(FALSE)/avg(TRUE)-1),route2=m@ownerDownLambdaPost[2,2],route3=m@ownerDownLambdaPost[3,3],
    stationarityPasses=sum(checkEquilibrium(m)$status=="pass"))
}
print(rbind(simulate=result(a),direct=result(b)))

# Check the published pooling rule on contracts for the same wholesaler.
print(d[,c("collection","disposal")])
stopifnot(d$disposal[2]==d$disposal[3], d$collection[3]==d$disposal[3],
          all(post[c(2,3)]!=d$disposal[c(2,3)]))
stopifnot(abs(result(b)[3]-result(b)[4]) < 1e-8)
if(abs(result(a)[3]-result(a)[4])>1e-8)
  message("Pooling discrepancy reproduced for the newly external contract")
