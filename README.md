# ioverse

The seven ioverse R packages support structural counterfactual analysis in
industrial organization. Install them individually or together.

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

## Check the ecosystem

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
and constructs the Shiny app. The [documentation workflow](.ci/DOCUMENTATION.md)
builds review artifacts on demand. Model-specific tests stay in their own repositories.

The installer and checks originated in
[competitiontoolbox](https://github.com/luciu5/competitiontoolbox/tree/2c394cbdaf851fa5109e489004dffebe08b75c11)
under CC0.

## Verification

- [Economic checks](ci/README.md) cover all 24 attachment orders of the
  four core packages and seven rotations of the complete suite.
- [Coordinated releases](ci/release/README.md) explains how to test revision selection and prepare a manifest.
- [Lean proofs](lean/README.md) document the assumptions behind selected algebraic results. R installation does not require Lean.

## Preparing a CRAN release

Keep development versions and GitHub dependency pins during development.
For each release candidate, choose a release version, remove `Remotes` from
the submission source and check that required package versions are available
through CRAN. Submit dependencies first. Build and check the source tarball
with `R CMD check --as-cran` in a clean library before submission.
