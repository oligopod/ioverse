# JetBlue–Spirit

**Spirit's screen is larger in both markets across all four transfer assumptions. The magnitude travels less well.** Calibrate one margin for each airline on Boston–Orlando and transfer them to Boston–Las Vegas. The plaintiffs report Las Vegas GUPPIs of 2.4% for JetBlue and 28.6% for Spirit.

| Shares used on both routes | Margin held fixed | JetBlue | Spirit |
|---|---|---:|---:|
| Trial period | Fraction of fare | 2.05% | 35.19% |
| Trial period | Dollars | 2.53% | 31.34% |
| Fare quarter | Fraction of fare | 1.96% | 33.45% |
| Fare quarter | Dollars | 2.42% | 29.79% |

At trial shares the Orlando screens imply margins of 30.67% for JetBlue and 20.80% for Spirit under proportional diversion. Transferring those fractions overshoots Spirit's Las Vegas screen by **6.59 percentage points**. Holding the margins fixed, reconciling both Las Vegas screens would require 17% more diversion from JetBlue and 19% less diversion from Spirit than the proportional rule implies. A common multiplier on both diversions cannot do that.

[The script](jetblue.R) also reverses the exercise. Las Vegas margin fractions at trial shares predict 21.38% for Spirit in Orlando versus 26.3% reported. With only two routes, the smaller misses under dollar margins and quarterly shares offer little basis for choosing a preferred specification.

## Inputs and interpretation

[Plaintiffs' closing slides 11–12](https://www.justice.gov/d9/2024-01/419663.pdf#page=11) give passenger shares for 2021 Q3 through 2022 Q2 and the screens. The [data script](https://github.com/oligopod/antitrust/blob/0d5f77454258299b0b39655f3b94c00be1514b2b/data-raw/additional-markets.R) transcribes [DOT Table 1a](https://data.transportation.gov/d/tfrh-tu9e) records 202221072113204BOSMCO and 202211072112889BOSLAS. These quarterly airport-pair fares may include connections. The replication uses the bundled fares and quarterly shares. We checked the slides directly but could not independently retrieve the DOT rows.

Divide the rival's passenger share by one minus the focal carrier's share, retaining the traffic on other airlines. Multiply by the rival's dollar margin and divide by the focal fare. The script checks that calculation by removing the focal option and reallocating all its passengers. It also checks that reordering records leaves the exhibit unchanged. In [the results](jetblue.csv), `required_diversion_multiplier` is required diversion divided by assumed diversion. Values above one are possible. The screens alone identify neither margins nor diversion separately and do not predict equilibrium fare increases.
