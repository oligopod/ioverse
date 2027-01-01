# ioverse package guide

[Oligopod home](https://oligopod.github.io/) · [Case studies](case-studies.md) · [Install from R-universe](#install-from-r-universe) · [Model checks](#how-we-check-the-models)

The ioverse is a collection of seven open-source R packages for studying how firms compete. Start with a market as it is today, change who owns a product or what it costs to supply, and compare prices, sales, profits and consumer welfare.

## Run a first merger simulation

**If firm A buys firm B, how much would B have to cut costs to keep its price from rising?** The [three-firm tutorial](https://oligopod.github.io/antitrust/articles/Workflow.html) works through this question in `antitrust`.

1. Fit the starting market with `calibrate()` using prices, market shares, margins, ownership and market size.
2. Change ownership with `counterfactual()` and solve for new prices with `simulate()`. In this example, B’s price rises **15.6%**.
3. Reduce B’s marginal cost and solve again. A **30.3%** saving restores B’s original price, but A’s price still rises **16.5%**. Consumers as a group are still worse off.

Prefer to use the app? Run `competitiontoolbox::ct_shiny()` after installation and follow the [interactive merger example](https://oligopod.github.io/competitiontoolbox/articles/gui-to-r-merger.html).

## Choose a package

| Package | Research question | Worked example |
| --- | --- | --- |
| [antitrust](https://oligopod.github.io/antitrust/) | How do entry, exit, repositioning or cost changes affect a horizontal merger? | [Compare market scenarios](https://oligopod.github.io/antitrust/articles/Workflow.html) |
| [coordination](https://oligopod.github.io/coordination/) | Does a merger make coordinated pricing easier to sustain? | [Price leadership and coordination](https://oligopod.github.io/coordination/articles/coordination.html) |
| [trade](https://oligopod.github.io/trade/) | How do tariffs, quotas and subsidies change prices and trade flows? | [Who pays a tariff?](https://oligopod.github.io/trade/articles/Reference.html) |
| [vertical](https://oligopod.github.io/vertical/) | How does a divestiture upstream or downstream change a merger’s effects? | [A linked supply chain](https://oligopod.github.io/vertical/articles/linked-supply-chain-merger.html) |
| [financial](https://oligopod.github.io/financial/) | How do debt payments affect prices after a merger? | [Debt and default risk](https://oligopod.github.io/financial/articles/debt-default-merger.html) |
| [antitrustBayes](https://oligopod.github.io/antitrustBayes/) | How sensitive are merger predictions to uncertainty about demand and conduct? | [Simulate a bank merger](https://oligopod.github.io/antitrustBayes/articles/pnb-merger.html) |
| [competitiontoolbox](https://oligopod.github.io/competitiontoolbox/) | How can I explore a merger or trade policy interactively and reproduce it in R? | [From the app to R code](https://oligopod.github.io/competitiontoolbox/articles/gui-to-r-merger.html) |

## Explore a case study

Start with [Pennzoil and Quaker State](https://oligopod.github.io/antitrust/reference/motorOil.html). The [worked example](https://oligopod.github.io/antitrust/reference/motorOil.html#details) shows why two estimates of buyer price sensitivity give different predictions under the same model of price competition. Compare both predictions with the study’s estimates for Quaker State and a rival, Castrol. For a merger remedy, try [Republic and Santek](https://oligopod.github.io/vertical/reference/republicSantek.html). Would selling collection routes alone protect customers if the merged firm kept the landfills?

[Browse all case studies](case-studies.md)

## Install from R-universe

Run this in a fresh R session to install all seven packages. For a smaller installation, keep only the names you want in `packages`. R installs their required dependencies.

```r
packages <- c("antitrust", "coordination", "trade", "vertical",
              "financial", "antitrustBayes", "competitiontoolbox")
install.packages(packages, repos = c(
  oligopod = "https://oligopod.r-universe.dev",
  Stan = "https://stan-dev.r-universe.dev",
  CRAN = "https://cloud.r-project.org"
))
```

Fitting Stan models with `antitrustBayes` also requires CmdStan and a C++ toolchain.

## How we check the models

- **Does the formula follow from the assumptions?** [Lean proofs](lean/README.md) verify selected economic results. For example, we check the conditions under which cost savings remove the incentive to change prices after a merger.
- **How much do savings affect prices?** [Work through a merger](ci/README.md#checking-a-merger-and-cost-savings) and compare two cost assumptions. Use the same post-merger market as the starting point for both scenarios.
- **Does the code recover the result?** [Numerical checks](ci/README.md#numerical-checks) apply the calculated savings and solve the market again. The [evidence guide](lean/Evidence.md) connects each result to its proof, implementation and tests.
- **Which assumptions matter in practice?** [Independent case replications](experiments/case-replication/README.md) reconstruct selected estimates and vary the inputs. If [PNB and Girard](experiments/case-replication/pnb.md) keep both deposit accounts after merging, estimated annual depositor losses are $2.8 million. One account at PNB’s existing quality raises losses to $11.9 million. One account good enough to attract both accounts’ combined deposits at the same interest rate reduces losses to $2.4 million.

[AI guide to package documentation, examples and checks](https://oligopod.github.io/ioverse/llms.txt)
