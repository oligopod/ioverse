# Why does the simpler tariff model get aluminum right?

In 2018 the United States imposed duties of 25% on covered steel and 10% on covered aluminum. A three-source model predicts almost exactly the U.S. International Trade Commission’s increase in domestic aluminum production, yet less than half its increase for steel. Two assumptions offset each other for aluminum.

## Follow the change in domestic production

Each row changes one feature of the previous calculation. The tariffs apply separately. All effects are percentages relative to removing the duty on the metal in question.

| Model or change | Steel | Aluminum |
|---|---:|---:|
| National totals, upward-sloping supply and fixed metal spending | 1.01 | 4.69 |
| Use the notebooks’ substitution elasticities (1.493 and 6.046) | 1.02 | 4.69 |
| Treat covered import values as including the duty | 0.84 | 4.36 |
| Use only shipments to the 33 modeled industries | 0.69 | 3.43 |
| Give each industry its own fixed metal budget | 0.68 | 3.36 |
| Hold downstream output fixed instead of the metal budget | 2.71 | 4.78 |
| Let downstream output respond to costs | 2.17 | 4.50 |
| USITC estimate | 2.17 | 4.50 |

**Purchase weights.** Covered imports account for 14.0% of initial steel spending in the simpler calculation and 9.4% in the industry data. The corresponding aluminum shares are 16.0% and 11.1%. The smaller weights reduce both predictions.

**Spending.** A manufacturer needs a fixed amount of each metal composite per unit of output. It can spend more when metal prices rise. Competition from imported finished goods limits how much of the additional cost it can pass on without losing sales. Total spending rises 2.15% for steel and 1.58% for aluminum in the industry calculation.

Aluminum buyers switch sources more readily. Even with fixed budgets, that substitution alone delivers three quarters of the modeled aluminum output gain. For steel it delivers only a third. The larger import weights in the simpler model nearly offset the spending restriction for aluminum.

## Check the published estimates

The [calculation in vertical](https://oligopod.github.io/vertical/articles/section232-industries.html) solves for six competitive producer prices using the [USITC model release](https://www.usitc.gov/data/index.htm). The annual notebooks give shipment values, final demand and elasticities. None of the published changes enter the fit. In the separate comparisons the other metal’s duty stays unchanged. With the same observed buyer shares, its unchanged tariff factor cancels from the price ratios.

The industry inputs come from [`trade::section232Industries`](https://oligopod.github.io/trade/reference/section232Industries.html). The [check](../../ci/check-section232.R) compares seven outcomes per metal and year with [Tables F.9 and F.10](https://www.usitc.gov/publications/332/pub5405.pdf#page=300). Over 2018–21, 55 of 56 round to the published two decimals. Covered steel imports in 2018 fall 23.674993% versus the published 23.68%. The tolerance is 0.005 percentage points except for that observation (0.00501). The published [reference table](section232.csv) is separate from the model inputs.

From the ioverse root with `vertical` 0.3.1.9038 or later and `trade` 0.9.1.9013 or later, run the following command.

```sh
Rscript --vanilla ci/check-section232.R
```

The [simpler example](https://oligopod.github.io/trade/articles/section232-supply.html) and the alternative monopolistic competition model in `vertical` illustrate sensitivity to assumptions. The 56 comparisons test the reconstruction of the Commission’s model. They do not establish which assumptions best describe actual firms.
