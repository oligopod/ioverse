---
title: Merger case studies
---

# Merger case studies

[Oligopod home](https://oligopod.github.io/) · [Install the packages](./#install-from-r-universe)

Choose a target to see the data, sources and an R example. Select a column
heading to sort. Where a **check** is available, follow it to see which
assumptions change the answer.

Before comparing two estimates, ask whose price changed, what it changed
from and whether the result covers one product or the whole market. Check
the units and which sales count toward an average. The
[comparison checklist](#before-comparing-estimates) gives more detail.

## Cases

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
| [Anheuser-Busch](https://oligopod.github.io/antitrust/reference/inBev.html) | InBev | Beer | DOJ | 2009 | antitrust |
| [Highland Park](https://oligopod.github.io/antitrust/reference/evanston.html) | Evanston Northwestern | Hospitals | FTC | 2008 | antitrust |
| [Molson Coors](https://oligopod.github.io/coordination/reference/millerCoors.html)² | SABMiller | Beer | DOJ | 2008 | coordination · [check](https://github.com/oligopod/ioverse/blob/main/experiments/case-replication/miller.md) |
| [Triton (North Rochelle)](https://oligopod.github.io/antitrust/reference/archCoal.html) | Arch Coal | Coal | FTC | 2005 | antitrust |
| [Quaker State](https://oligopod.github.io/antitrust/reference/motorOil.html) | Pennzoil | Motor oil | — | 1998¹ | antitrust |
| [Log Cabin](https://oligopod.github.io/antitrust/reference/pancakeSyrup.html) | Aurora Foods | Pancake syrup | — | 1997¹ | antitrust |
| [Girard Trust](https://oligopod.github.io/antitrust/reference/pnb.html) | Philadelphia National Bank | Banking | DOJ | 1963 | antitrust, [antitrustBayes](https://oligopod.github.io/antitrustBayes/articles/pnb-merger.html) · [check](https://github.com/oligopod/ioverse/blob/main/experiments/case-replication/pnb.md) |
| [MCI](https://oligopod.github.io/antitrust/reference/longDistance.html)† | AT&T | Long-distance calls | — | — | antitrust |
| [Old Style](https://oligopod.github.io/antitrust/reference/beer.html)† | Budweiser | Beer | — | — | antitrust, [trade](https://oligopod.github.io/trade/articles/Reference.html) |

† Hypothetical merger.

¹ Only the closing year is available. No public enforcement action was identified.

² SABMiller and Molson Coors formed a joint venture. DOJ closed its investigation without challenging the deal.

The InBev year records the final judgment after the 2008 settlement. The Arch Coal year records the FTC closing letter after the 2004 injunction ruling.

Agency identifies the lead antitrust authority. Canada’s Competition Bureau reviewed Bunge–Viterra, and the Canadian government approved it with conditions. Year refers to the final decision or order unless marked otherwise.

## Tariff case study

The [2018 U.S. steel and aluminum tariffs](https://oligopod.github.io/trade/reference/section232.html) example compares domestic prices and covered import quantities with estimates from the U.S. International Trade Commission.

## Networks and buyer power

These examples in `vertical` range from historical transactions and
observed supply relationships to illustrative markets. Each page identifies
the data and assumptions behind the experiment.

- [Coca-Cola and PepsiCo bottler acquisitions](https://oligopod.github.io/vertical/reference/softDrinks.html) — How does buying a bottler affect the prices of its owner’s brands and Dr Pepper?
- [Nebraska cattle procurement](https://oligopod.github.io/vertical/reference/spatialBeef.html) — How does common ownership of packing plants affect their bids for cattle in Morrill County?
- [Coal deliveries to two power plants](https://oligopod.github.io/vertical/reference/coalPower.html) — Which plant’s coal bill rises more when a shared supplier raises its price?
- [Tennessee Valley Authority grid](https://oligopod.github.io/vertical/reference/tvaGrid.html) — How does pumping efficiency at a storage plant affect coal requirements for a fixed volume of electricity deliveries?
- [Gas and electricity in paper production](https://oligopod.github.io/vertical/reference/paperEnergy.html) — How much of a gas price increase reaches a paper mill through its electricity bill?
- [Cable and satellite television](https://oligopod.github.io/vertical/reference/cableTV.html) — What happens if a satellite distributor loses a carriage agreement in a representative market with illustrative contracts?
- [Labor and product markets](https://oligopod.github.io/vertical/reference/laborNetworks.html) — In five illustrative networks, how does competition for workers interact with competition for customers?

## Simulated mergers

The [competitiontoolbox walkthrough](https://oligopod.github.io/competitiontoolbox/articles/gui-to-r-merger.html)
compares a merger with and without cost savings. For distributions of
price effects across simulated markets, see the [screening statistics](https://oligopod.github.io/competitiontoolbox/reference/indicboxdata.html).

## Before comparing estimates

1. Write down the ownership change, products available at each date, baseline,
   outcome, units and weighting rule. Keep unchanged firms in market totals.
   For an auction, removing unsuccessful alternatives from the denominator
   can force a portfolio's win probability to one and make profit infinite.
2. Screen each plausible demand and conduct combination using the model's
   documented inputs. Distinguish missing data from a failed calibration,
   and calibration from a failed counterfactual. Explain exclusions and
   report a useful bound when the available information supports only a bound.
3. Label assumptions and independent evidence. A single-product Bertrand
   margin inferred from an own elasticity is a conditional input. Reusing that
   elasticity to check the fitted margin gives no independent validation.
   In linked markets check negotiated supplier margins separately from
   observed retail margins. A bargaining weight at its bound is admissible.
   Inspect the fitted margins and gains from agreement as well.
4. Hold demand fixed with a supported `respecify()` transition when comparing
   conduct alone. A fresh `calibrate()` estimates demand again. Check both
   specifications against the original targets and flag negative costs,
   convergence warnings and sensitivity to the reference product in markets
   without an outside good.
5. Generate the client table from named, finite results. Separate published
   values, calculations from rounded data and fitted estimates. Compare the
   same scenarios using common units. A proportional change `d` is
   `100 * d` percent or `100 * log1p(d)` log points. For relative log prices
   subtract the reference product's log change before multiplying by 100.
   Distinguish currency changes from percentages, win probabilities from
   expenditure shares, and payments conditional on winning from expected
   transfers. Verify a key comparison independently.

<script src="./assets/case-studies.js"></script>
