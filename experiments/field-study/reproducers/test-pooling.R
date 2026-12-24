# Permanent regression criterion for an internal route that becomes negotiated.
# A successful solve alone misses a retained internal bargaining weight.
local({
  d <- vertical::republicSantek
  post <- ifelse(d$collection == "Santek", "Republic", d$collection)
  fit <- with(d, vertical::calibrate(
    demand = "logit", prices = collectionPrice, shares = volume / sum(volume),
    margins = collectionMargin / collectionPrice, ownerPre = collection,
    pricesUp = disposalPrice, ownerPreUp = disposal, constrain = "wholesaler",
    marginsUp = ifelse(disposal == collection, NA, disposalMargin / disposalPrice)))
  scenario <- antitrust::simulate(fit, ownerPost = list(down = post, up = d$disposal))
  route <- which(d$disposal == "Santek" & d$collection == "Santek")
  other <- which(d$disposal == "Santek" & d$collection != "Santek")
  lambda <- diag(scenario@ownerDownLambdaPost)
  stopifnot(length(route) > 0 && length(other) > 0)
  print(c(newly_external=lambda[route], existing=lambda[other[1]]))
  if (!all(abs(lambda[route]-lambda[other[1]]) < 1e-8))
    stop("Previously internal route does not use the supplier's pooled weight.")
})
