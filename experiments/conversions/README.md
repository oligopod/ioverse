# What survives a change of model?

The [direction table](directions.csv) records 265 calls to `respecify()`.
Filter by package, source and destination. The last two columns give the
additional inputs supplied and the result on a small market. Reversing a
direction is a separate test.

| Package | What was tested | Result |
| --- | --- | --- |
| antitrust 1.0.1.9033 | All 142 ordered pairs accepted by `model_transition()` | 116 preserved fitted prices and quantities, 24 changed product quantities, 2 rejected the target intercepts |
| trade 0.9.1.9018 | 33 callable tariff transitions | All preserved fitted prices, quantities and baseline tariffs |
| financial 0.2.0.9018 | All 90 directed changes among ten debt games | All solved and passed the equilibrium check on the selected single-market draw |

Run `Rscript --vanilla audit.R` in this directory to regenerate the CSV.
The script prints warnings separately. A successful call on one market
does not guarantee that every market is feasible or that its margins fit.
For example, the six-product tariff fixture includes negative implied
costs for some conduct assumptions. It tests preservation of purchases.

## When can the comparison mislead?

**Logit auction and second-score bargaining.** All 24 quantity changes
involve one of these two models. Aggregate units and prices agree, but
purchases move across products. For example, the following change in
conduct takes product 3 from about 41% to 49% of purchases.

```r
library(antitrust)
f <- synthetic_market("logit", "bertrand", seed = 13)
g <- respecify(f, conduct = "auction2nd")
rbind(before = calcQuantities(f@model), after = calcQuantities(g@model))
```

Check the fitted shares before interpreting a comparison as a change in
conduct alone. A Logit auction stores values at the observed prices.
Ordinary Logit demand applies the price coefficient to a separate value
index. In addition, the stored shares on some synthetic models are equal
placeholders. Use `calcShares()` to inspect fitted shares. The audit
leaves the antitrust conventions unchanged.

**Log-linear targets.** Converting flat Logit or CES Bertrand to
log-linear demand can fail even when the local demand equation has a
solution. The constructor rejects negative intercepts. For the two
rejected rows, compute the intercepts and verify the baseline directly.

```r
for (d in c("logit", "ces")) {
    f <- antitrust::synthetic_market(d, "bertrand", seed = 13)
    p <- f@model@pricePre
    q <- antitrust::calcQuantities(f@model)
    E <- antitrust::elast(f@model)
    a <- as.numeric(log(q) - E %*% log(p))
    stopifnot(any(a < 0), max(abs(exp(a + E %*% log(p)) - q)) < 1e-12)
}
```

**Armington.** Four directions connect Armington to CES monopolistic
competition and Bertrand. They use fixed spending, no outside good,
substitution above one and full ownership groups. Supply elasticities
are required on the way into Armington. The other direction derives
costs from the new pricing assumption. The [baseline proof](../../lean/Ioverse/Moncom.lean)
and [numerical check](../../ci/check-armington.R) explain why fitted
purchases agree even when policy predictions differ.

**Tariff games.** Ten former registry entries started from games
created only through promotion. Those objects already rejected
`respecify()`. Change the source model first where possible. Adding
policy to a fit is distinct from switching conduct. The
[trade regression tests](https://github.com/oligopod/trade/blob/66fee48929a4ee35d15307314b3eb2f73c7bd06a/tests/testthat/test-conversion-markets.R)
also test the Section 232 round trip and missing market size.

**Debt games.** Changing conduct keeps the underlying cost and debt
inputs and solves for a new equilibrium. A demand change requires the
destination's parameters and market size. Prices can move. The table
uses seed 8. With seed 71 the CES auction to Logit Bertrand and Logit
bargaining calls reject zero solvent probability.

## Other ways to carry a fitted market across packages

These functions serve different purposes and are outside the 265
within-package calls.

| From | Destination | Public operation and limit |
| --- | --- | --- |
| antitrust | trade | `as_trade_fit()` adds policy to compatible models. The promotion tests cover 20 matching tariff specifications and the Logit Bertrand quota route. |
| coordination | trade | `as_trade_fit()` accepts Logit and CES Stackelberg and core-fringe games under the accounting route. |
| vertical | vertical with trade policy | `as_vertical_trade_fit()` accepts linked pairs and eligible two-tier networks. Start from zero tariffs and unconstrained quotas. |
| antitrustBayes | antitrust | `as_antitrust_fit()` carries a supplied draw to its matching model. Custom behavior can remain in the Bayesian class. |
| competitiontoolbox | underlying packages | The application uses model constructors and exposes no separate pairwise conversion API. |

See [the audit issue](https://github.com/oligopod/ioverse/issues/36)
for checks and follow-up findings.
