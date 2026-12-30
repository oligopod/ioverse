---
title: Case studies
---

# Case studies

[Oligopod home](https://oligopod.github.io/) · [Package guide](./) · [Install](./#install-from-r-universe)

Select a **target** or **market** in the first column for the data, sources and a worked example. You can read the results without installing R.

- [Historical deals](#historical-mergers-and-acquisitions) compare model predictions with evidence from actual proposals, including deals that never closed.
- [Hypothetical deals](#hypothetical-mergers-and-ownership-changes) ask how competition would change under different ownership.
- [Trade and supply networks](#trade-and-supply-networks) show who bears the cost of a tariff or a more expensive input.

**Try JetBlue and Spirit first.** Why might the merged airline raise Spirit’s fares? Some passengers would switch to JetBlue, so the company would keep their business.

1. Open [Spirit](https://oligopod.github.io/antitrust/reference/jetBlueSpirit.html) and find **Examples**. To reproduce the table in R, run `library(antitrust)` and then the example code.
2. Read the Spirit row. Using Boston–Orlando margins on Boston–Las Vegas gives **35.19%** gross upward pricing pressure, compared with the plaintiffs’ **28.60%**. This index measures the incentive to raise fares. It cannot tell us how much fares would rise.
3. Follow the [independent check](experiments/case-replication/jetblue.md). Holding margins fixed in dollars instead of as a share of fares brings the estimate down to **31.34%**. Both estimates exceed the plaintiffs’ figure.

Select a column heading to sort a table. Where available, **check** links show how the estimate changes under other assumptions.

## Historical mergers and acquisitions

| Target | Acquirer | Industry | Agency | Year | Package |
|:---|:---|:---|:---|:---|:---|
| [Viterra](https://oligopod.github.io/antitrust/reference/canola.html) | Bunge | Canola crushing | Competition Bureau (Canada) | 2025 | antitrust |
| [Mattress Firm](https://oligopod.github.io/vertical/reference/tempurSealy.html) | Tempur Sealy | Mattresses | FTC | 2025 | vertical · [check](https://github.com/oligopod/ioverse/blob/main/experiments/case-replication/tempur.md) |
| [Spirit](https://oligopod.github.io/antitrust/reference/jetBlueSpirit.html) | JetBlue | Airlines | DOJ | 2024 | antitrust · [check](https://github.com/oligopod/ioverse/blob/main/experiments/case-replication/jetblue.md) |
| [Albertsons](https://oligopod.github.io/antitrust/reference/krogerAlbertsons.html) | Kroger | Groceries | FTC | 2024 | antitrust |
| [JUUL](https://oligopod.github.io/antitrust/reference/altriaJuul.html) | Altria (35% stake) | E-cigarettes | FTC | 2023 | antitrust |
| [Imperial Sugar](https://oligopod.github.io/antitrust/reference/refinedSugar.html) | US Sugar | Refined sugar | DOJ | 2023 | antitrust |
| [Santek](https://oligopod.github.io/vertical/reference/republicSantek.html) | Republic | Waste services | DOJ | 2021 | vertical · [check](https://github.com/oligopod/ioverse/blob/main/experiments/case-replication/republic.md) |
| [Caesars](https://oligopod.github.io/financial/reference/casinos.html) | Eldorado | Casinos | FTC | 2020 | financial |
| [TreeHouse](https://oligopod.github.io/antitrust/reference/cerealBounds.html) | Post | Private-label cereal | FTC | 2020 | antitrust |
| [Sprint](https://oligopod.github.io/antitrust/reference/mobileWireless.html) | T-Mobile | Wireless | DOJ | 2020 | antitrust |
| [Cigna](https://oligopod.github.io/antitrust/reference/anthemCigna.html) | Anthem | Health insurance | DOJ | 2017 | antitrust · [check](https://github.com/oligopod/ioverse/blob/main/experiments/case-replication/anthem.md) |
| [PowerReviews](https://oligopod.github.io/antitrust/reference/procurement.html) | Bazaarvoice | Online product reviews | DOJ | 2014 | antitrust |
| [TaxACT](https://oligopod.github.io/antitrust/reference/taxSoftware.html) | H&R Block | Tax preparation software | DOJ | 2011 | antitrust |
| [Coca-Cola Enterprises’ North American operations](https://oligopod.github.io/vertical/reference/softDrinks.html) | Coca-Cola | Soft drinks | FTC | 2010 | vertical |
| [Pepsi Bottling Group and PepsiAmericas](https://oligopod.github.io/vertical/reference/softDrinks.html) | PepsiCo | Soft drinks | FTC | 2010 | vertical |
| [Anheuser-Busch](https://oligopod.github.io/antitrust/reference/inBev.html) | InBev | Beer | DOJ | 2009 | antitrust |
| [Highland Park](https://oligopod.github.io/antitrust/reference/evanston.html) | Evanston Northwestern | Hospitals | FTC | 2008 | antitrust |
| [Molson Coors](https://oligopod.github.io/coordination/reference/millerCoors.html) | SABMiller (joint venture) | Beer | DOJ | 2008 | coordination · [check](https://github.com/oligopod/ioverse/blob/main/experiments/case-replication/miller.md) |
| [Triton (North Rochelle)](https://oligopod.github.io/antitrust/reference/archCoal.html) | Arch Coal | Coal | FTC | 2005 | antitrust |
| [Quaker State](https://oligopod.github.io/antitrust/reference/motorOil.html) | Pennzoil | Motor oil | — | 1998* | antitrust |
| [Log Cabin](https://oligopod.github.io/antitrust/reference/pancakeSyrup.html) | Aurora Foods | Pancake syrup | — | 1997* | antitrust |
| [Girard Trust](https://oligopod.github.io/antitrust/reference/pnb.html) | Philadelphia National Bank | Banking | DOJ | 1963 | antitrust, [antitrustBayes](https://oligopod.github.io/antitrustBayes/articles/pnb-merger.html) · [check](https://github.com/oligopod/ioverse/blob/main/experiments/case-replication/pnb.md) |

**Year** records the final decision or order, including the InBev judgment and the Arch Coal closing letter. An asterisk marks the closing year when no public enforcement action was identified.

**Agency** identifies the lead reviewer. Canada’s Competition Bureau reviewed Bunge–Viterra and the Canadian government approved it with conditions. DOJ closed its investigation of the MillerCoors joint venture without a challenge.

## Hypothetical mergers and ownership changes

| Market | Counterfactual | Data basis | Package |
|:---|:---|:---|:---|
| [Long-distance calls](https://oligopod.github.io/antitrust/reference/longDistance.html) | AT&T acquires MCI | Historical market data | antitrust |
| [Beer](https://oligopod.github.io/antitrust/reference/beer.html) | Budweiser acquires Old Style | Supermarket scanner data | antitrust, [trade](https://oligopod.github.io/trade/articles/Reference.html) |
| [Cable television](https://oligopod.github.io/vertical/reference/cableTV.html) | A cable operator buys a regional sports network | Published market averages and illustrative contracts | vertical |
| [Labor and product markets](https://oligopod.github.io/vertical/reference/laborNetworks.html) | Two employers merge under five market configurations | Hospital and manufacturing benchmarks | vertical |
| [Beef packing](https://oligopod.github.io/vertical/reference/spatialBeef.html) | Each plant bidding for cattle in Morrill County, Nebraska, operates independently | Plant locations and cattle sales | vertical |

## Trade and supply networks

| Market | Question | Package |
|:---|:---|:---|
| [Steel and aluminum](https://oligopod.github.io/trade/reference/section232.html) | Who bears the cost of the 2018 U.S. Section 232 tariffs? | trade |
| [Coal-fired electricity](https://oligopod.github.io/vertical/reference/coalPower.html) | Which power plant’s coal bill rises more when a shared supplier raises its price? | vertical |
| [Tennessee Valley Authority grid](https://oligopod.github.io/vertical/reference/tvaGrid.html) | How does pumping efficiency at a storage plant affect coal use across the grid? | vertical |
| [Paper manufacturing](https://oligopod.github.io/vertical/reference/paperEnergy.html) | How much of a gas price increase reaches a paper mill through its electricity bill? | vertical |

<script src="./assets/case-studies.js"></script>
