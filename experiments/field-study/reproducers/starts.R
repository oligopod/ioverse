library(vertical)
d=republicSantek
x=with(d,list(sharesDown=volume/sum(volume), pricesDown=collectionPrice,marginsDown=collectionMargin/collectionPrice, ownerPreDown=collection,pricesUp=disposalPrice,ownerPreUp=disposal,constrain='wholesaler',marginsUp=ifelse(disposal==collection,NA,disposalMargin/disposalPrice)))
down=ifelse(d$collection=="Santek","Republic",d$collection)
y=x
names(y)[1:4]=c("shares","prices","margins","ownerPre")
report=function(mod){
 calc=function(base) {
  s=calcShares(mod,preMerger=base)
  sapply(calcPrices(mod,preMerger=base),function(p) sum(s*p)/sum(s))
 }
 print(100*(calc(FALSE)/calc(TRUE)-1))
 print(calcPrices(mod,preMerger=FALSE)$up)
}
for(inside in 578){
 x$insideSize=y$insideSize=inside
 print(inside)
 direct=do.call(vertical.barg,c(x,list(ownerPostDown=down,ownerPostUp=d$disposal)))
 fit=do.call(calibrate,c(y,list(demand="logit")))
 report(direct)
 for(own in list(list(down=down),list(down=down,up=d$disposal))){
  result=simulate(fit,counterfactual(ownership=lapply(own,setNames,paste0("Prod",seq_len(nrow(d))))))
  report(result)
 }
 print(all.equal(getParms(direct),getParms(result)))
 print(all.equal(calcMC(direct,FALSE),calcMC(result,FALSE)))
 print(all.equal(ownership_table(direct),ownership_table(result)))
 print(direct@ownerDownLambdaPost);print(result@ownerDownLambdaPost)
 print(direct@ownerUpLambdaPost);print(result@ownerUpLambdaPost)
 print(table(checkEquilibrium(direct)$status))
 print(table(checkEquilibrium(result)$status))
 p=calcPrices(result,preMerger=FALSE)
 q=calcPrices(direct,preMerger=FALSE)
 report(do.call(vertical.barg,c(x,list(ownerPostDown=down,ownerPostUp=d$disposal,priceStartUp=p$up,priceStartDown=p$down))))
 report(simulate(fit, ownerPost=list(down=down,up=d$disposal),priceStart=q))

}
