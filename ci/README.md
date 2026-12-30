# Checking the ioverse in R

Does the model return to the original prices when the merging firms cut costs by the amounts the formula prescribes? Start with the horizontal merger check below. It calculates the savings, applies them and solves for prices again. Other checks cover trade, supply chains, financial constraints and model uncertainty.

[Find a numerical check](#numerical-checks) · [Trace a result to its proof](../lean/Evidence.md) · [Test an installation](#quick-checks) · [Check package compatibility](#local-integration)

## Worked checks for economic assumptions

Run these from the repository root with the installed packages. Each reports
its results and stops if the economic comparison fails. The
[verification guide](../lean/Evidence.md) pairs the checks with the applicable
equations, assumptions and package sources.

```sh
Rscript --vanilla ci/check-horizontal-examples.R
Rscript --vanilla ci/check-stackelberg.R
Rscript --vanilla ci/check-network-examples.R
Rscript --vanilla ci/check-inference-examples.R
```

The horizontal example holds prices fixed for removal, compares two
budget-share systems and solves a merger again with joint cost savings.
The plant example differentiates revenue after reallocating a follower's
capacity. The network examples vary conduct, sourcing and circular input
requirements. The last script separates selection from repricing and carries
a two-point posterior through a decision under asymmetric losses.

## Numerical checks

Run the scripts with `Rscript --vanilla ci/check-<name>.R` in fresh R processes
after installing the relevant packages. The ordinary-use workflow calls each
script in this table after installing the full cohort.

| Script | Independent check |
| --- | --- |
| [check-bank.R](check-bank.R) | Separate loan and deposit volumes and rate indices |
| [check-bayes-math.R](check-bayes-math.R) | Likelihood coordinate Jacobians and joint Gaussian calculations |
| [check-bayes.R](check-bayes.R) | Draw matching, entry and exit, staged versus joint prices, and cumulative changes |
| [check-comparison.R](check-comparison.R) | Scenario comparisons, product profits, tariff receipts and matched quota rents |
| [check-coordination-math.R](check-coordination-math.R) | Grim trigger portfolios, leadership incentives and core-fringe games |
| [check-demand-math.R](check-demand-math.R) | Logit and CES portfolio pricing, auction rents and vertical bargaining |
| [check-extra-math.R](check-extra-math.R) | Nested Logit, linear demand, budget shares and additional welfare and decision identities |
| [check-finance-math.R](check-finance-math.R) | Solvent shares, debt repricing and fixed-rate pooling |
| [check-horizontal-examples.R](check-horizontal-examples.R) | Removal, budget shares and horizontal merger efficiencies |
| [check-inference-examples.R](check-inference-examples.R) | Debt selection and repricing, and posterior decisions under asymmetric loss |
| [check-input-welfare.R](check-input-welfare.R) | Input welfare and rebasing along a sequence of changes |
| [check-market-proofs.R](check-market-proofs.R) | Welfare baselines, multiproduct Cournot profit gradients and circular production clearing |
| [check-network-examples.R](check-network-examples.R) | Conduct, sourcing and circular input requirements |
| [check-network-math.R](check-network-math.R) | Material balance and finite differences for output, shipments and profit gradients in acyclic and circular networks |
| [check-optimality.R](check-optimality.R) | Joint deviations and local optima in portfolio games |
| [check-permutations.R](check-permutations.R) | Counterfactual ordering, intermediate states, fixed Bayesian draws and stale ownership matrices |
| [check-score-distributions.R](check-score-distributions.R) | Score distributions in nested demand models |
| [check-share-volume.R](check-share-volume.R) | Helmert coordinate volumes in share cells |
| [check-stackelberg.R](check-stackelberg.R) | Price response with one, two, four and seven followers and a binding plant |
| [check-vertical-control.R](check-vertical-control.R) | Linked control, bargaining disagreement terms and pass-through |

The [Lean guide](../lean/README.md) groups results by package. Its
[verification guide](../lean/Evidence.md) links checks to the relevant
equations, assumptions and package sources.

The [vertical R CMD check workflow](https://github.com/oligopod/vertical/blob/main/.github/workflows/R-CMD-check.yaml)
also runs [check-trade.R](check-trade.R) to test interoperability between
vertical and trade.
To run it locally, call it by path from the directory containing
`vertical.Rcheck` after checking vertical with trade installed. The script
came from [vertical](https://github.com/oligopod/vertical/tree/7b09c27/ci)
and retains its original package license.

### Comparing Bayesian counterfactual paths

Run `Rscript --vanilla ci/check-bayes.R` with antitrust and antitrustBayes
installed. The script uses supplied draws and needs no sampling.

Build the complete proposal with `add_step()` and simulate it from the
original fit. To extend a path, append to the proposal and rerun it from
that fit. A `BayesSim` stores results and cannot serve as the next fit.

```r
library(antitrustBayes)
market <- bayes_market(
  prices = c(3, 3.2, 3.1), quantities = c(20, 15, 10), margins = rep(.2, 3),
  group = c("a", "b", "c"), labels = c("A", "B", "C"),
  market_side = "output", outside_price = 1, insideSize = 45
)
fit <- bayes_specify(bayes_params(alpha = c(1.5, 2, 2.5), s0 = .2,
                                  supply_model = 1L), market)
merger <- antitrust::counterfactual(ownership = c("a", "a", "c"))
path <- antitrust::add_step(merger, antitrust::counterfactual(costs = c(C = -.05)))
result <- antitrust::simulate(fit, path, n_draws = 3L, mc.cores = 1L, seed = 42L)
ids <- simulation_diagnostics(result)$draws
one <- subset(ids, unit == "unit_1" & draw == 1L)
stopifnot(nrow(one) == 1L, one$success)
solved <- result@sims[[one$unit]][[one$row]]
antitrust::result_at(solved, 1L)
last <- antitrust::result_at(solved, 2L)
antitrust::calcPrices(last, FALSE) - antitrust::calcPrices(last, TRUE)
antitrust::compare(chain = result, outcomes = "price", market = FALSE)
```

The subtraction isolates the cost change for one draw, holding the merger
in place. By default, the second step’s `delta` in `compare()` averages
the combined merger and cost change relative to the original market.
The terminal `price_pre` and `price_post` matrices instead bracket only
the last step.

Even with the same seed, separate runs can store the same draws in different
orders. For these distinct supplied draws, use `row` to retrieve prices
within each run, then join runs by `unit` and `draw`. Check that both runs
have the same keys and product labels before comparing prices. The
[regression test](check-bayes.R) reverses one ordering and checks that the
exited product C has a missing price and entrant D has a finite price.

## Quick checks

```sh
Rscript --vanilla tests/test-verifier.R
Rscript --vanilla tests/test-install-ioverse.R
Rscript --vanilla tests/test-install-local.R
```

These exercise the dependency action, installer planning and an offline
installation. The dependency action checks the source revision, declared
version constraint, loaded version and requested exports. Supply paths from
the workspace root and the full resolved commit SHA. Install the source into
an isolated library first to establish the provenance of the loaded build.

## Local integration

Install `antitrust`, `coordination`, `trade` and `vertical` in dependency
order in a fresh library on `R_LIBS`. See the [local installer guide](../tools/README.md#local-development-and-ci)
for building sibling checkouts into a designated library. When the seven
package source checkouts are siblings of ioverse, run the metadata and
dependency boundary checks.

```sh
Rscript --vanilla tests/test-cohort.R ..
Rscript --vanilla tests/test-boundaries.R ..
```

Run `Rscript --vanilla ci/economics.R` and
`Rscript --vanilla ci/attachments.R` for the core integration checks.

To compare two cohorts, run `Rscript --vanilla ci/economics.R baseline.rds`
against the original library with an unused output filename. Repeat with the
same file and the candidate library to compare the recorded outputs at
tolerance 1e-7. Use `ci/attachments.R --baseline` with older packages that use
distinct proposal wrappers. This mode omits the shared re-export assertions.
Each attachment order runs in a new process.

The core check covers all 24 permutations of antitrust, coordination, trade
and vertical. With all seven packages installed, also run
`Rscript --vanilla ci/attachments.R --all`. The Linux ordinary-use job runs
these seven rotations. Each package is requested first and last once and
each pair in both orders. Since financial depends on antitrust, R can attach
antitrust before its explicit turn. The check uses the resulting search path
for masked names and verifies shared comparison functions across packages.

The standalone economics run requires model-specific checks at every expected
stage, tests default and explicit promotion routes, and compares selected
leadership and PCAIDS results to numerical benchmarks. The standard tariff
route reports effective costs. The accounting route reports physical costs.
Only the latter is the default for the Logit Bertrand fixture.

The economics and attachment scripts came from [antitrust](https://github.com/oligopod/antitrust/tree/63a9861/ci).
The scripts retain their original package license.

## Package workflow timings

Run `python3 ci/action_timings.py --package vertical --limit 20 > vertical-runs.csv`
with an authenticated GitHub CLI. Omit `--package vertical` to include all seven
packages. This reads existing runs without starting jobs or changing Pages.

The limit applies to completed default-branch push runs per package before
filtering for R tests and package documentation. Each row shows the latest
attempt. For first attempts, elapsed seconds include queueing. Reruns use the
attempt start and omit work from earlier attempts. For a revision pushed
once, sum job seconds for that package and revision only if all rows are
first attempts and the sample includes every matching run. A skipped or
missing step has a blank duration. Check the result and deployment columns
before comparing successful runs.

The vertical documentation build uses Ubuntu 24.04 for the pilot. Compare its setup and
build durations with the earlier ubuntu-latest runs. Review cache restores in
the linked logs and compare cold and warm runs separately. Check the installed
R release, Pandoc, system dependencies, package version requirements and the
seven rendered guides before considering wider use. Compare typical and slow
runs, failures, cancellations and time to publication. Keep the pilot confined
to vertical until the timings support expansion. To revert the pilot, restore
`ubuntu-latest` on its build job and keep the 25-minute build timeout.

## GitHub Actions

All hub jobs run on Ubuntu. R-universe provides separate distribution and
platform coverage for Windows, macOS, Linux and WebAssembly.

| Workflow | When it runs | What it checks |
| --- | --- | --- |
| [Ordinary installation and examples](https://github.com/oligopod/ioverse/blob/main/.github/workflows/ordinary-use.yml), quick job | Pushes to `main` or pull requests, in both cases affecting `tools/`, `tests/`, `ci/`, `.github/` or `.ci/` | The three quick checks above |
| [Ordinary installation and examples](https://github.com/oligopod/ioverse/blob/main/.github/workflows/ordinary-use.yml), full job | Sundays at 05:17 UTC and manual dispatch | Source cohort installation, boundary and release tooling checks, seven attachment orders, installed-package examples, Shiny app construction and the numerical checks |
| [Modern package integration](https://github.com/oligopod/ioverse/blob/main/.github/workflows/suite.yml) | Mondays at 05:43 UTC and manual dispatch, including the separate antitrust caller | Core economics and 24 attachment orders |
| [Package tests](https://github.com/oligopod/ioverse/blob/main/.github/workflows/fast.yml) | Called by the seven package repositories on matching pushes to their default branches, matching pull requests and manual dispatch | Fast regressions for the calling package with the job’s declared dependencies |
| [Lean economic identities](https://github.com/oligopod/ioverse/blob/main/.github/workflows/lean.yml) | Pushes and pull requests touching `lean/` or its workflow, and manual dispatch | Lean build, theorem coverage and axiom checks |
| [Documentation review artifacts](https://github.com/oligopod/ioverse/blob/main/.ci/DOCUMENTATION.md) | Manual dispatch | Package site and vignette builds |

The full ordinary-use workflow also accepts a reusable call with
`tools_sha`. To test a coordinated candidate from the hub, open
**Actions → Ordinary installation and examples** and enter the
[coordinated release ID](release/README.md) without the `release/` prefix.
A blank ID checks default branches. Package-specific regressions live in
their respective repositories.

## Preparing a CRAN release

Keep development versions and GitHub dependency pins during development.
For each release candidate, choose a release version, remove `Remotes` from
the submission source, and check that required package versions are available
through CRAN. Submit dependencies first. Build and check the source tarball
with `R CMD check --as-cran` in a clean library before submission.
