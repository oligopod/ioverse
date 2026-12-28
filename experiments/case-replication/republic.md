# Republic–Santek in Chattanooga

**Either single-tier sale leaves substantial predicted consumer harm.** The
conclusion holds for five calibrations in [the results](republic.csv).
Disposal prices tell a more complicated story because the mix of routes
changes and some negotiated fees become internal transfers.

[Table 2 and Appendix B of Loudermilk, Sheu and Taragin (2023)](https://www.federalreserve.gov/econres/feds/files/2023005pap.pdf)
give the nine routes and explain how the authors inferred volumes and
margins. The bundled [input rows](https://github.com/oligopod/vertical/blob/f0bf7186323be4863d56f56a83265d1da750d4c6/data-raw/republicSantek.R)
match Table 2. Section 4.2 reports −2.8% disposal, +12% collection and
about $16 million in annual consumer harm. The bundled reconstruction yields
−3.18%, +13.26% and $15.60 million ($26.98 per ton times 578,000 tons).
The exact source of the differences remains unresolved. The model fits
Santek's external disposal margin at $22.83 per ton against a $20 target
with the buyer weight at its 0.99 upper bound. A precise equilibrium
solution can coexist with a material calibration miss.

## What changes hands?

Each sale transfers an entire Santek tier to an independent buyer. The
unsold tier remains with Republic. Technologies, potential trading links
and the original supplier-specific bargaining parameters carry over,
including on the Santek self-supply route when it becomes external.
Facility-level volumes and buyer-specific costs are unavailable. These
hypothetical scenarios cannot measure the actual settlement.

| Final ownership relative to the original market | Disposal | Collection | Consumer harm per initial ton |
|---|---:|---:|---:|
| Full merger | −3.18% | +13.26% | $26.98 |
| Sell collection | +39.84% | +11.79% | $19.60 |
| Sell disposal | −24.47% | +7.86% | $6.53 |
| Sell both to separate buyers | −19.31% | −2.84% | −$7.56 |
| Sell both to one buyer | 0% | 0% | $0 |

Each column of price changes compares the two equilibria's own
volume-weighted averages. Holding original weights fixed raises the full
merger's disposal estimate to **+9.26%**. Restricting that basket to
routes with outside contracts in both states gives **+63.88%**. Thus the
drop in average disposal payments provides little evidence of lower
fees for independent haulers. The single-buyer row restores the original
ownership partition by construction.

## Sensitivities and checks

The main fit assigns all volume to the nine routes and uses the sole
collection margin of $44 per ton. Separately refit with 10% outside share
or a collection margin of $33, $34 or $55, changing one input at a time.
These are stress tests. The endpoints move the margin by 25% and the $34
run brackets a reversal. With separate buyers, average collection prices
rise 0.33% at $33 and fall 0.10% at $34. Consumer welfare improves at both
values. The $55 run misses a disposal margin by $8.53 per ton.

[The script](republic.R) independently fits flat Logit demand and bargaining
using dollar margins, then solves nine collection price equations. For
scale `t = -1/alpha` and firm operating profit per potential ton `H`,
the collection markup is `t + H` for the collector. Dropping route i
redistributes its share proportionally. The collector loses
`t / (1 - s_i)` per lost ton and the supplier loses
`(disposal markup - H_supplier) / (1 - s_i)`. Their ratio (supplier over
collector) equals bargaining odds. Internal disposal markups are zero.
Summing each firm's margins times shares therefore determines its profit
at any trial shares. Equal external margins within each supplier make
the calibration a scalar search after bounding the odds.

The script compares costs, demand scale, both price vectors, shares and
Logit compensating variation against the package. It also removes each
negotiated route in turn at fixed remaining prices to check both parties'
gains directly. These checks establish agreement at a stationary solution.
They leave equilibrium uniqueness and the empirical plausibility of
post-sale bargaining weights open.
