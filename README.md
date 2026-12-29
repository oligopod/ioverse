# ioverse package guide

[Oligopod home](https://oligopod.github.io/) · [Merger case studies](case-studies.md) · [Install from R-universe](#install-from-r-universe) · [Economic proofs in Lean](lean/README.md) · [Model checks](#how-we-check-the-models)

<img class="standard-oil" align="right" width="310" src="assets/standard-oil.jpg" alt="Standard Oil as an octopus reaching across industries and government buildings">

**Oligopod** brings together seven R packages for counterfactual analysis in industrial organization. Together they form the **ioverse**.

Would entry offset a merger’s effect on prices? Who bears a tariff after two suppliers merge? How much does the answer depend on whether firms compete in prices or quantities?

Start with an observed market, change one assumption at a time, and compare prices, quantities, profits and consumer welfare with the original market or the previous scenario.

<br clear="right">

<sub>Illustration · Udo J. Keppler, <a href="https://www.loc.gov/item/2001695241/"><em>Next!</em></a>, Puck, 1904. Library of Congress.</sub>

[![Installation and examples](https://github.com/oligopod/ioverse/actions/workflows/ordinary-use.yml/badge.svg?branch=main)](https://github.com/oligopod/ioverse/actions/workflows/ordinary-use.yml)
[![Lean economic identities](https://github.com/oligopod/ioverse/actions/workflows/lean.yml/badge.svg?branch=main)](https://github.com/oligopod/ioverse/actions/workflows/lean.yml)
[Package builds](https://oligopod.r-universe.dev/builds) · [Published versions](https://oligopod.r-universe.dev/packages)

## Choose a package

Start with [antitrust’s R walkthrough](https://oligopod.github.io/antitrust/articles/Workflow.html)
to fit a market and simulate a merger or another change. For a graphical
workflow, start with [competitiontoolbox’s app guide](https://oligopod.github.io/competitiontoolbox/articles/gui-to-r-merger.html).

| Package | Research question | Worked example |
| --- | --- | --- |
| [antitrust](https://oligopod.github.io/antitrust/) | How do entry, exit, repositioning or cost changes affect a horizontal merger? | [Compare market scenarios](https://oligopod.github.io/antitrust/articles/Workflow.html) |
| [coordination](https://oligopod.github.io/coordination/) | Does a merger make coordinated pricing easier to sustain? | [Price leadership and coordination](https://oligopod.github.io/coordination/articles/coordination.html) |
| [trade](https://oligopod.github.io/trade/) | How do tariffs, quotas and subsidies change prices and trade flows? | [Who pays a tariff?](https://oligopod.github.io/trade/articles/Reference.html) |
| [vertical](https://oligopod.github.io/vertical/) | How does a divestiture upstream or downstream change a merger’s effects? | [A linked supply chain](https://oligopod.github.io/vertical/articles/linked-supply-chain-merger.html) |
| [financial](https://oligopod.github.io/financial/) | How does pooling liquidity change firms’ exposure to default? | [Debt and default risk](https://oligopod.github.io/financial/articles/debt-default-merger.html) |
| [antitrustBayes](https://oligopod.github.io/antitrustBayes/) | How sensitive are merger predictions to uncertainty about demand and conduct? | [Simulate a bank merger](https://oligopod.github.io/antitrustBayes/articles/pnb-merger.html) |
| [competitiontoolbox](https://oligopod.github.io/competitiontoolbox/) | How can I explore a merger or trade policy interactively and reproduce it in R? | [From the app to R code](https://oligopod.github.io/competitiontoolbox/articles/gui-to-r-merger.html) |

**Try a combined analysis.** Fit a market in `antitrust`, then use `trade` to compare a tariff alone, a merger alone and both together. Comparing the combined outcome with the merger alone isolates the tariff’s effect after consolidation.

### Package dependencies

These are the direct dependencies within ioverse declared in each package’s
`DESCRIPTION`. R resolves dependencies of those packages recursively.

| Package | Requires | Suggests |
| --- | --- | --- |
| antitrust | — | — |
| coordination | antitrust | — |
| trade | antitrust, coordination | — |
| vertical | antitrust | coordination |
| financial | antitrust | — |
| antitrustBayes | antitrust, coordination | trade |
| competitiontoolbox | antitrust, trade, vertical | — |

[Oligopod](https://github.com/oligopod) hosts all seven source repositories.
[R-universe](https://oligopod.r-universe.dev/packages) builds and distributes the packages.
Report bugs in the affected package's repository. For problems involving several
packages or the installer, open an [ioverse issue](https://github.com/oligopod/ioverse/issues).

## Install from R-universe

Choose packages from the [build dashboard](https://oligopod.r-universe.dev/packages).
For the graphical interface and its modeling dependencies, run

```r
repos <- c(oligopod = "https://oligopod.r-universe.dev",
           Stan = "https://stan-dev.r-universe.dev",
           CRAN = "https://cloud.r-project.org")
install.packages("competitiontoolbox", repos = repos)
```

For all seven, use the same repositories in a fresh R session.

```r
install.packages(c("antitrust", "coordination", "trade", "vertical",
                   "financial", "antitrustBayes", "competitiontoolbox"), repos = repos)
```

CmdStanR is an R dependency of antitrustBayes. Compiling or sampling Stan models
also requires a separate CmdStan installation and C++ toolchain.

## Install development versions

The [installer](tools/install_ioverse.R) checks compatibility before updating
packages. Use it when working from GitHub or from local checkouts.

```r
source("https://raw.githubusercontent.com/oligopod/ioverse/main/tools/install_ioverse.R")
ioverse_install_plan()                  # preview versions and actions
install_ioverse()                       # all seven
# install_ioverse("vertical")           # one package and its dependencies
```

See the [installation guide](tools/README.md) for library selection, local builds
and options for machines without Pandoc. The original functions
`install_iovrse()` and `iovrse_install_plan()` remain available.

## How we check the models

[Cross-package tests](ci/README.md) check that packages work together. We also vary the order of counterfactuals and check intermediate outcomes so a correct final price cannot hide a missed policy change.

[Lean proofs](lean/README.md) verify selected economic identities in exact arithmetic. Numerical tests check their implementation in R. These proofs do not establish convergence of every equilibrium solver. Running the R packages does not require Lean.
Use the [verification guide](lean/Evidence.md) to trace a result to its
derivation, proof, implementation, numerical check and worked example.

### Further reading and maintainer workflows

- [Six independent case checks](experiments/case-replication/README.md) reproduce
  merger estimates and show which assumptions change their magnitude or sign.
- The [40-session merger field study](experiments/field-study/report.md)
  examines how AI analysts answered questions about 20 cases using the
  December 2026 package versions. Its [replication guide](experiments/field-study/README.md)
  explains how to recalculate the scores from the public tables.
- [Economic checks, CI workflows, and CRAN release steps](ci/README.md) cover
  running local checks, the 24 core attachment orders, seven full-suite
  rotations, scheduled integration jobs, and CRAN release preparation.
- [Coordinated releases](ci/release/README.md) explain how to test revision selection and prepare a manifest for breaking changes.
- [Documentation review builds](https://github.com/oligopod/ioverse/blob/main/.ci/DOCUMENTATION.md) explain how to render local review artifacts on demand.

The installer and checks originated in
[competitiontoolbox](https://github.com/oligopod/competitiontoolbox/tree/2c394cbdaf851fa5109e489004dffebe08b75c11)
under CC0.
