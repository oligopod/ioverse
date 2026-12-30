# Republic–Santek in Chattanooga

**Would selling only collection routes or only disposal facilities protect customers?** All five [model calibrations](republic.csv) predict that customers would still lose under either remedy.
Disposal prices tell a more complicated story because the mix of routes
changes and some negotiated fees become internal transfers.

[Table 2 and Appendix B of Loudermilk, Sheu and Taragin (2023)](https://www.federalreserve.gov/econres/feds/files/2023005pap.pdf)
give the nine routes and explain how the authors inferred volumes and
margins. The bundled [input rows](https://github.com/oligopod/vertical/blob/f0bf7186323be4863d56f56a83265d1da750d4c6/data-raw/republicSantek.R)
match Table 2. Section 4.2 reports −2.8% disposal, +12% collection and
about $16 million in annual consumer harm. The bundled reconstruction yields
−3.18%, +13.26% and $15.60 million ($26.98 per ton times 578,000 tons).
The bundled model fits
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

## Why the figures differ

The [May 2022 analysis](https://github.com/luciu5/beyond/blob/96b135c58c9f01aa91dcc8de0987917f3e4f1b5b/code/TrashSims.R) and [archived inputs](https://github.com/luciu5/beyond/blob/567d38e2191d63703ecde3e8345004c70fb1b35f/trash/paired_data_4_22.csv)
recover the three rounded headline figures. The independent calculation
at the end of [republic.R](republic.R) uses the nine active routes,
normalizes the reported share column, and scales welfare by 579,110 tons.
It infers demand from Republic's $44.09 collection margin and sets the
buyer weight against Santek to 1 at the boundary. The unconstrained
implied weight exceeds 1. The corresponding Waste Connections buyer
weight is 0.73173. The earlier analysis retains different internal
and external Santek disposal costs.

| Calculation | Disposal | Collection | Annual consumer harm |
|---|---:|---:|---:|
| Historical Bertrand specification | −2.772% | +12.460% | $15.598m |
| Substitute only Table 2 collection prices | −2.772% | +13.264% | $15.598m |
| Use all Table 2 inputs, allow a buyer weight of 1 | −2.964% | +13.277% | $15.604m |
| Cap the buyer weight at 0.99, holding demand scale fixed | −3.176% | +13.259% | $15.598m |
| Recalibrate jointly from bundled Table 2 inputs | −3.176% | +13.257% | $15.596m |

The [November table code](https://github.com/luciu5/beyond/blob/567d38e2191d63703ecde3e8345004c70fb1b35f/code/TrashSims.R#L383-L405)
prints the second-score collection price column. The [merger call](https://github.com/luciu5/beyond/blob/567d38e2191d63703ecde3e8345004c70fb1b35f/code/TrashSims.R#L289-L304)
uses the Bertrand column. For example, Table 2 reports $134 for
Santek self-supply, against about $140 in the earlier Bertrand run.
The second row changes the initial retail price vector, adjusting costs
and utility intercepts to preserve initial margins and shares. This
leaves the equilibrium dollar changes intact but changes the percentage
denominator and the effect of the changing sales mix. It explains about
0.80 percentage points of the collection gap. For disposal, changing to the other Table 2 inputs accounts for −0.193
percentage points and imposing the 0.99 bound for another −0.211.
The final joint refit moves the disposal estimate by less than 0.001
percentage point. This decomposition depends on the order of the changes.

We replayed the May full-merger calculation with [antitrust 0.99.26](https://github.com/oligopod/antitrust/tree/681a1794e996a411cd71b1f41fdb5b6943c07e48)
and checked the unrounded output against the independent solution.
This demonstrates a reproducible specification. The exact software vintage used for publication remains unknown.
The later script also resets Santek's internal disposal cost to its
external cost and uses volume shares. Its joint optimizer reported
abnormal termination on replay. We exclude that run from the benchmarks.

**Producer surplus warrants a qualification.** The replay gives
$1.437m upstream and $11.693m downstream, totaling $13.130m. The old
[summary](https://github.com/oligopod/antitrust/blob/681a1794e996a411cd71b1f41fdb5b6943c07e48/R/SummaryMethods.R#L320-L341)
displays the downstream component as $12m. Adding those displayed
components gives approximately $13.4m, as in the paper. This is a
possible rounding explanation. We have no record of how the authors
formed the reported sum. The unrounded replay implies $2.468m net harm.

[Run the republicSantek example](https://oligopod.github.io/vertical/reference/republicSantek.html)
