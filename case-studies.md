---
title: Merger case studies
---

# Merger case studies

[Oligopod home](./) · [Install the packages](./#install-from-r-universe)

Start with a question, then open a dataset for its inputs, sources and runnable R example. The 14 datasets cover completed deals, proposed acquisitions and hypothetical mergers. Each entry identifies what you can check against the evidence.

[Observed prices](#observed-prices) · [Entry and conduct](#entry-and-conduct) · [Bidding](#bidding) · [Capacity and debt](#capacity-and-debt) · [Policy experiments](#policy-experiments) · [Limited data](#limited-data)

To try a case in R, load its package and run the help-page example. For instance, compare mobile prices when DISH enters only after the merger with prices when it would have entered anyway.

```r
library(antitrust)
example(mobileWireless)
```

## Observed prices

### Motor oil and pancake syrup

Pennzoil acquired Quaker State. In a separate transaction, Aurora Foods bought Log Cabin after it already owned Mrs. Butterworth. Both deals let you compare a model's predictions with retail price changes relative to store brands.

- [Motor oil · motorOil](https://luciu5.github.io/antitrust/reference/motorOil.html) has seven brands or categories, prices per quart, shares and a matrix of demand elasticities.
- [Pancake syrup · pancakeSyrup](https://luciu5.github.io/antitrust/reference/pancakeSyrup.html) has the same inputs for five brands or categories, with prices per pint.

Use one own-price elasticity to calibrate demand. Check the remaining elasticities separately from the two merging brands' price changes. [Weinberg and Hosken](https://www.ftc.gov/sites/default/files/documents/public_events/first-annual-microeconomics-conference/mweinberg.pdf) report both benchmarks.

### Evanston Northwestern and Highland Park

Hospital systems negotiate rates with insurers. Did rates increase after two Chicago-area providers combined? [evanston](https://luciu5.github.io/antitrust/reference/evanston.html) pairs local market shares with six estimates of the system's price change under different adjustments for patient mix. [Haas-Wilson and Garmon](https://www.ftc.gov/sites/default/files/documents/reports/two-hospital-mergers-chicago%E2%80%99s-north-shore-retrospective-study/wp294_0.pdf) explain the comparison group. The shares alone cannot identify bargaining power.

## Entry and conduct

### T-Mobile and Sprint

How much of the change in mobile prices reflects DISH entry? [mobileWireless](https://luciu5.github.io/antitrust/reference/mobileWireless.html) includes carrier connections, revenue per user and accounting margin proxies. Compare the two entry scenarios in [Caradonna, Miller and Sheu](https://www.ftc.gov/system/files/documents/public_events/1588356/millercaradonnasheu_updated.pdf). Their results are simulation benchmarks.

### Philadelphia National Bank and Girard Trust

Banks pay depositors for funds. A decline in the interest rate therefore hurts depositors. [pnb](https://luciu5.github.io/antitrust/reference/pnb.html) contains the rates, deposits, markdowns and ownership of 39 Philadelphia banks in 1960.

Use **antitrustBayes** to [compare conduct assumptions using PNB](https://luciu5.github.io/antitrustBayes/articles/pnb-merger.html), then see [how adding other years and cities changes the evidence](https://luciu5.github.io/antitrustBayes/articles/information-sets.html). The first exercise runs without CmdStan.

### AT&T and MCI

What would a merger of the two largest US long-distance carriers have done to calling rates? [longDistance](https://luciu5.github.io/antitrust/reference/longDistance.html) provides prices, quantities and two reconstructed margins. Check predictions against [Froeb and coauthors, Figure 2](https://www.justice.gov/ru/media/990566/dl?inline=), which revisits Werden and Froeb's hypothetical transaction.

For an interactive version, follow the [competitiontoolbox walkthrough](https://luciu5.github.io/competitiontoolbox/articles/gui-to-r-merger.html). Replace its four example rows with the six carriers, select Bertrand and logit, set market elasticity to −0.7 and use the AT&T margin. Leave the other margins blank to check how well the model recovers MCI's.

## Bidding

### Anthem and Cigna

Large employers ask insurers to bid for their business. When one merger partner wins, how often was the other the runner-up? [anthemCigna](https://luciu5.github.io/antitrust/reference/anthemCigna.html) uses win shares and win-loss evidence to compare flat and nested auction models. [Froeb, Mares, Tschantz and Taragin](https://www.accessecon.com/Pubs/EB/2018/Volume38/EB-18-V38-I4-P209.pdf) report the resulting change in joint profit.

### Bazaarvoice and PowerReviews

Retailers choose a supplier to collect and display customer reviews. [procurement](https://luciu5.github.io/antitrust/reference/procurement.html) gives four bidding options, conditional payments, win shares and one cost. Compare that setup with the three options in [Panhans and Taragin, Table 1](https://www.ftc.gov/system/files/ftc_gov/pdf/working_paper_348.pdf). The four-option example shows how to spot an implausible negative cost.

### US Sugar and Imperial Sugar

How does the geographic market affect the likelihood that the two suppliers compete for the same orders? [refinedSugar](https://luciu5.github.io/antitrust/reference/refinedSugar.html) reports shipment shares under two market definitions from [Rothman's trial exhibit](https://www.justice.gov/atr/media/1259126/dl). The bidding exercise assumes a payment and a markup because the case record withholds firm margins.

## Capacity and debt

### Bunge and Viterra

A canola processor earns a margin by crushing seed into oil and meal. [canola](https://luciu5.github.io/antitrust/reference/canola.html) uses plant capacity to compare the merger under two expansion plans. Check the predicted crush margin against [Gray, Nolan and Slade, Tables 7 and 8](https://apas.ca/pub/2024/Documents/2024/preliminary-assessment-bv-merger---usask---final-report-for-release.pdf).

### Eldorado and Caesars

Could proceeds from table games help a casino meet its debt payments when slot revenue falls? Open [casinos in financial](https://luciu5.github.io/financial/reference/casinos.html) for property ownership, payments, wager shares, win rates and the reported simulation results. Run `library(financial)` and `example(casinos)` to aggregate the estimates from [Taragin, Wallace and Watkins](https://www.federalreserve.gov/econres/feds/files/2025080pap.pdf). Seven margins are missing. The page explains why the published tables alone do not reproduce every aggregate.

## Policy experiments

### Bud and Old Style

What happens to the same six beer categories when a brewer acquires a rival or imports become more expensive? [beer](https://luciu5.github.io/antitrust/reference/beer.html) includes prices, volume shares, revenue shares and model-derived margins from [Epstein and Rubinfeld](https://www.law.berkeley.edu/archive/files/Epstein-Rubinfeld_effects_mergers04.pdf). The acquisition is hypothetical. In **trade**, compare [tariffs](https://luciu5.github.io/trade/articles/Reference.html) with [quotas](https://luciu5.github.io/trade/articles/quotas.html). The policy exercises assign import origins as a modeling assumption.

## Limited data

### H&R Block and TaxACT

The proposed acquisition would have combined two competitors of TurboTax. [taxSoftware](https://luciu5.github.io/antitrust/reference/taxSoftware.html) pairs filing shares with two sets of simulated price increases from the [court opinion](https://www.justice.gov/atr/case-document/file/498141/dl). Compare diversion based on market shares with diversion based on IRS switching data. [Majure and Scott Morton](https://ideas.repec.org/a/kap/revind/v41y2012i4p321-331.html) discuss the challenge.

### Post and TreeHouse Foods

Grocery retailers choose manufacturers to supply store-brand cereal. Which supplier shares are consistent with the FTC's public allegations? [cerealBounds](https://luciu5.github.io/antitrust/reference/cerealBounds.html) screens hypothetical shares against two lower bounds on concentration. The individual shares remain confidential. [Sweeting and coauthors](https://www.ftc.gov/system/files/documents/reports/economics-ftc-fertilizer-consumer-complaints-private-label-cereal/economics-ftc-fertilizer-consumer-complaints-private-label-cereal.pdf) discuss how the agency compared bidding and pricing models.

## More worked examples

Explore [coordination incentives](https://luciu5.github.io/coordination/articles/coordination.html) or [vertical divestitures](https://luciu5.github.io/vertical/articles/divestitures.html) with stylized markets. These tutorials illustrate the models without assigning invented inputs to actual transactions.

[Back to the guide](#merger-case-studies) · [All seven packages](./#choose-a-package)
