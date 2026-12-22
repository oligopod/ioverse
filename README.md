# ioverse

[Explore case studies](case-studies.md) · [Install from R-universe](#install-from-r-universe) · [Use the development installer](#install-development-versions) · [Check the models](#how-we-check-the-models)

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

| Package | Research question | Worked example |
| --- | --- | --- |
| [antitrust](https://luciu5.github.io/antitrust/) | How do entry, exit, repositioning or cost changes affect a horizontal merger? | [Compare market scenarios](https://luciu5.github.io/antitrust/articles/Workflow.html) |
| [coordination](https://luciu5.github.io/coordination/) | Does a merger make coordinated pricing easier to sustain? | [Price leadership and coordination](https://luciu5.github.io/coordination/articles/coordination.html) |
| [trade](https://luciu5.github.io/trade/) | How do tariffs, quotas and subsidies change prices and trade flows? | [Who pays a tariff?](https://luciu5.github.io/trade/articles/Reference.html) |
| [vertical](https://luciu5.github.io/vertical/) | How does a divestiture upstream or downstream change a merger’s effects? | [A linked supply chain](https://luciu5.github.io/vertical/articles/linked-supply-chain-merger.html) |
| [financial](https://luciu5.github.io/financial/) | How does pooling liquidity change firms’ exposure to default? | [Debt and default risk](https://luciu5.github.io/financial/articles/debt-default-merger.html) |
| [antitrustBayes](https://luciu5.github.io/antitrustBayes/) | How sensitive are merger predictions to uncertainty about demand and conduct? | [Simulate a bank merger](https://luciu5.github.io/antitrustBayes/articles/pnb-merger.html) |
| [competitiontoolbox](https://luciu5.github.io/competitiontoolbox/) | How can I explore a merger or trade policy interactively and reproduce it in R? | [From the app to R code](https://luciu5.github.io/competitiontoolbox/articles/gui-to-r-merger.html) |

**Try a combined analysis.** Fit a market in `antitrust`, then use `trade` to compare a tariff alone, a merger alone and both together. Comparing the combined outcome with the merger alone isolates the tariff’s effect after consolidation.

The [oligopod organization](https://github.com/oligopod) hosts this shared
installer and the cross-package checks. Its [R-universe](https://oligopod.r-universe.dev/packages)
distributes the packages built from the individual source repositories under
[luciu5](https://github.com/luciu5). Open package-specific issues in those
repositories.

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

[Lean proofs](lean/README.md) verify selected economic identities in exact arithmetic. Numerical tests check their implementation in R. These proofs do not establish convergence of every equilibrium solver.

### Run the checks

Run `Rscript --vanilla tests/test-install-ioverse.R` from the repository root.
The ordinary-use workflow installs all packages from sibling checkouts in a
clean library on Linux and Windows on substantive pushes. Administrative-only
changes such as edits to AGENTS.md skip integration. The Sunday run, manual
runs and ioverse release branches and tags also include macOS.

Before promoting a coordinated release, push all seven reviewed candidate
branches. In **Actions → Ordinary installation and examples → Run workflow**,
enter the release ID without the `release/` prefix. Confirm all three platforms
pass for those candidates before promotion. A blank ID checks default branches.

The workflow runs installed-package examples
and constructs the Shiny app. The [documentation workflow](https://github.com/oligopod/ioverse/blob/main/.ci/DOCUMENTATION.md)
builds review artifacts on demand. Model-specific tests stay in their own repositories.

The installer and checks originated in
[competitiontoolbox](https://github.com/luciu5/competitiontoolbox/tree/2c394cbdaf851fa5109e489004dffebe08b75c11)
under CC0.

### Further reading

- [Economic checks](ci/README.md) cover all 24 attachment orders of the
  four core packages and seven rotations of the complete suite.
- [Coordinated releases](ci/release/README.md) explain how to test revision selection and prepare a manifest.
- Running the R packages does not require Lean.

## Preparing a CRAN release

Keep development versions and GitHub dependency pins during development.
For each release candidate, choose a release version, remove `Remotes` from
the submission source and check that required package versions are available
through CRAN. Submit dependencies first. Build and check the source tarball
with `R CMD check --as-cran` in a clean library before submission.
