library(vertical)
combine=function(x) ifelse(x=='Santek','Republic',x)
for(method in c('bertrand','2nd')) for(full in c(TRUE,FALSE)){
 print(list(method=method,full=full))
 try({
 mod=with(republicSantek,vertical.barg(supplyDown=method, sharesDown=volume/sum(volume), pricesDown=collectionPrice,
   marginsDown=collectionMargin/collectionPrice, ownerPreDown=collection,ownerPostDown=combine(collection),
   pricesUp=disposalPrice,ownerPreUp=disposal,ownerPostUp=if(full)combine(disposal) else disposal, constrain='wholesaler',
   marginsUp=ifelse(disposal==collection,NA,disposalMargin/disposalPrice)))
 calc=function(base) {
  s=calcShares(mod,preMerger=base)
  sapply(calcPrices(mod,preMerger=base),function(p) sum(s*p)/sum(s))
 }
 print(100*(calc(FALSE)/calc(TRUE)-1))
 print(checkEquilibrium(mod))
 })
}
