# Independent checks of merger and tariff examples

Which conclusions survive a change in the assumptions? Each exhibit starts from public or bundled inputs, recomputes a result and varies an assumption or a measurement choice. The ranges describe the specified scenarios. They carry no statistical coverage guarantee.

| Case | What survives the comparison? | What needs more evidence? |
|---|---|---|
| [Republic–Santek](republic.md) | Selling just one Santek tier leaves modeled consumer harm in all five calibrations. | Which contracts and facilities move, and whether buyer bargaining terms change. Even the sign of average disposal price changes depends on weighting. |
| [Philadelphia National Bank](pnb.md) | Depositors lose an estimated $2.82 million a year if the merged bank keeps both accounts. | Would one account match PNB’s quality ($11.86 million loss) or improve enough to preserve both accounts’ combined demand at a common rate ($2.40 million loss)? |
| [Tempur Sealy](tempur.md) | The wholesale price of the TS product at the competing retailer rises throughout the negotiated grid. | The retail sign depends on within-store substitution and bargaining weights. |
| [MillerCoors](miller.md) | The published nested calibration reproduces the reported increase in the common premium to the cent. | The simple Logit example gives a decrease. The binding firm and fitted costs differ. |
| [JetBlue–Spirit](jetblue.md) | More passengers would switch from Spirit to JetBlue than in reverse under proportional switching. Spirit also charged less. Both factors magnify its pricing pressure. | Passenger shares alone cannot establish how many travelers would switch airlines. |
| [Anthem–Cigna](anthem.md) | The published profit gains of roughly 13% and 46% both reproduce. | The competing diversion targets cannot both be fit under the stated assumptions. The printed dollar calibration needs reconciliation. |
| [Section 232 tariffs](section232.md) | Using the Commission’s industry purchases and downstream demand recovers the 2018 steel output gain of 2.17%. | The simpler model’s close aluminum prediction reflects two offsetting assumptions. |

## Reproduce the tariff comparison

With `vertical` 0.3.1.9038 or later and `trade` 0.9.1.9013 or later, run
`Rscript --vanilla ci/check-section232.R` from the ioverse root.
The [56 published changes](section232.csv) are independent benchmarks.
The check reads them without rewriting them.

## Reproduce the merger exhibits

From the ioverse root, use an R library with the packages below and their dependencies. Each case runs separately, offline. The scripts use only the bundled observations by default. The optional source check in [pnb.md](pnb.md) requires the original banking panel.

```sh
set -e
for case_name in republic pnb tempur miller jetblue anthem
do
  Rscript --vanilla "experiments/case-replication/$case_name.R"
done
```

Each script checks economic identities before comparing its table to the corresponding CSV. The [comparison](check.R) rejects missing and nonfinite values, checks row and column order and applies absolute tolerances in the displayed units. The tolerances are 1e−7 for the airline and auction screens and 1e−5 for the other four tables. See the scripts for separate solver and source checks. To intentionally replace a reference table, pass `--write` to that case script and review the diff. Ordinary verification writes nothing.

## Reference inputs

| Package | Version | Source revision |
|---|---|---|
| antitrust | 1.0.1.9022 | [0d5f7745](https://github.com/oligopod/antitrust/tree/0d5f77454258299b0b39655f3b94c00be1514b2b) |
| vertical | 0.3.1.9034 | [f0bf7186](https://github.com/oligopod/vertical/tree/f0bf7186323be4863d56f56a83265d1da750d4c6) |
| coordination | 0.1.1.9007 | [c891f463](https://github.com/oligopod/coordination/tree/c891f463874aa6a95c0e38e962a953b7dbc31fed) |

The reference run used R 4.5.0 and nleqslv 3.3.7. The local test builds used the R sources and six datasets at the listed revisions. The vertical test build omitted the unavailable igraph dependency. These examples do not use network routines. We also compared the nested MillerCoors results to the [coordination implementation](https://github.com/oligopod/coordination/tree/70cf8c59f2cb1fe4e74bda04d2b5332984449114). The optional comparison runs automatically when that function is exported.

The earlier [field study](../field-study/report.md) assessed analysts working from documentation. This exercise examines the calculations themselves. Agreement between implementations supports the arithmetic conditional on the inputs. It cannot establish that the assumed contracts, outside options, conduct or calibrations describe the transaction.
