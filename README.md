# ioverse

Install the seven oligopod R packages and check that they work together.
This repository provides shared development tools. Each package can be installed separately.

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

## Check the ecosystem

Run `Rscript --vanilla tests/test-install-ioverse.R` from the repository root.
The ordinary-use workflow installs all packages from sibling checkouts in a
clean library on Windows, macOS and Linux. It runs installed-package examples
and constructs the Shiny app. The [documentation workflow](.ci/DOCUMENTATION.md)
builds review artifacts on demand. Model-specific tests stay in their own repositories.

The installer and checks originated in
[competitiontoolbox](https://github.com/luciu5/competitiontoolbox/tree/2c394cbdaf851fa5109e489004dffebe08b75c11)
under CC0.

## Verification

- [Economic checks](ci/README.md) cover four modeling packages and all 24 attachment orders.
- [Coordinated releases](ci/release/README.md) explains how to test revision selection and prepare a manifest.
- [Lean proofs](lean/README.md) document the assumptions behind selected algebraic results. R installation does not require Lean.
