# MillerCoors

**The common premium falls in the simple Logit example and rises in the published nested model.** A premium is the dollar amount each coalition member adds to its own Bertrand price. The Bertrand prices also change.

| Calibration and ownership | Premium | Share-weighted Bertrand price | Binding brewer |
|---|---:|---:|---|
| Flat, before | $0.949 | $8.726 | ABI |
| Flat, merger | $0.863 | $8.941 | ABI |
| Flat, merger at ABI costs | $0.875 | $8.919 | ABI |
| Nested, before | $1.201 | $8.516 | Molson Coors |
| Nested, merger | $1.728 | $8.961 | MillerCoors |
| Nested, merger at ABI costs | $1.832 | $8.645 | MillerCoors |

The flat calibration uses the two importers' margins to recover price sensitivity and fits the domestic premium to the domestic margin ratios. ABI's constraint already binds before the merger. Afterward ABI has less to lose from reversion to Bertrand pricing. It supports a smaller premium. Its own predicted price falls from $9.11 to $9.05 even as the average Bertrand price rises.

The nested calculation uses the [five brewer observations](https://github.com/oligopod/coordination/blob/c891f463874aa6a95c0e38e962a953b7dbc31fed/data-raw/millerCoors.R) and four rounded Table 2 values from [Mansley et al., section 3.5](https://www.nathanhmiller.org/plemodel.pdf). It takes price sensitivity 0.102, nesting parameters 0.751 and 0.586, and the initial premium of $1.201 as given. Molson Coors initially limits the premium. The joint venture internalizes diversion between its products when considering a deviation. Its constraint binds at a higher premium. The implied common discount factor is 0.21104 versus 0.212 printed. All six nested price and premium entries match Table 4 to the cent.

The comparison changes demand, fitted costs and timing together. It cannot identify the effect of nesting alone. The largest baseline cost discrepancy is $0.386 in flat Logit and $0.020 in the nested replay. Setting both merging products' marginal costs to ABI's lowers both nested costs. In flat Logit it **raises** SABMiller's fitted cost from $3.81 to $4.00.

## Independent calculation

[The script](miller.R) reconstructs choice probabilities from price changes, differentiates them numerically, solves portfolio pricing conditions and optimizes deviations directly. It backs out the discount factor from the tightest baseline constraint and holds it fixed after the merger. The premium solves the binding constraint. We check that a slightly larger premium violates it and that ABI earns less at a slightly smaller one. These are local checks. [The results](miller.csv) use scenario-specific Bertrand shares for the average price.

The script compares the flat premiums and ABI prices with `coordination::ple()` before and after the merger. With current versions of coordination it also checks the Table 2 replay from [`millerCoorsReplication()`](https://oligopod.github.io/coordination/reference/millerCoorsReplication.html). The additional Table 1 refit in the package uses different inputs and does not need to match this conditional calculation exactly.

[Run the millerCoors example](https://oligopod.github.io/coordination/reference/millerCoors.html)
