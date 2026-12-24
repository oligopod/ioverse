library(antitrust)
for(d in list(pancakeSyrup,motorOil)) {
 print(d$product)
 print(sum(d$shares))
 for(i in seq_len(nrow(d))) try({
   with(d,{
    if(length(product)==5) {
     f<-calibrate("logit","cournot",prices=prices,shares=shares,margins=-diag(solve(attr(d,"elasticities"))),ownerPre=ownerPre,labels=product,normIndex=i)
    } else {
     g<-calibrate("logit","bertrand",prices=prices,shares=shares,margins=ifelse(product=="Pennzoil",-1/ownElasticity,NA),ownerPre=ownerPre,labels=product,normIndex=i)
     f<-respecify(g,conduct="cournot")
    }
    cf<-simulate(f,counterfactual(ownership=ownerPost))
    xx<-100*log1p(calcPriceDelta(cf))
    print(c(ref=product[i],round((xx-xx[product=="Private"])[product%in%c("LogCabin","MrsButterworth","Pennzoil","Quaker")],3)))
   })
 })
}
