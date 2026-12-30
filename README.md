# ioverse package guide

[Oligopod home](https://oligopod.github.io/) · [Case studies](case-studies.md) · [Install from R-universe](#install-from-r-universe) · [Model checks](#how-we-check-the-models)

The ioverse brings together seven R packages for industrial organization.
Use them to compare prices, quantities, profits and welfare across market scenarios.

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

[Lean proofs](lean/README.md) verify selected economic identities.
[Numerical checks](ci/README.md) test their implementation in R.
[Independent case replications](experiments/case-replication/README.md) show how changing assumptions affects the estimates.
