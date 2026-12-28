Run `ci/economics.R` and `ci/attachments.R` with Rscript from any directory, with
`antitrust`, `coordination`, `trade` and `vertical`
installed in dependency order in a fresh library on R_LIBS. Keep this suite
outside the CRAN tests so the base package has no expansion dependencies.

For a before/after check, run `Rscript --vanilla ci/economics.R /tmp/base.rds`
with an unused filename against the original packages. Repeat with the same
file and the candidate library. It compares the full recorded outputs at
tolerance 1e-7. Omit the filename for standalone checks.
Run `Rscript --vanilla ci/attachments.R` against the candidates. Use
`--baseline` only when testing older packages with distinct proposal wrappers.
It skips the new re-export checks. Each attachment order runs in a new process.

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
Run [check-trade.R](check-trade.R) from the directory containing vertical.Rcheck
after checking vertical with trade available. It originated in
[vertical](https://github.com/oligopod/vertical/tree/7b09c27/ci).
Each retains its original package license.

The verify-dependency action checks the source revision, declared version constraint,
loaded version and requested exports. Supply paths from the workspace root and the
full resolved commit SHA. Install the source into an isolated library first.
Version equality alone cannot establish the origin of a prebuilt binary.

Run each of these with `Rscript --vanilla` in a fresh process after installing the packages.

| Script | Independent check |
| --- | --- |
| check-comparison.R | Merger followed by a subsidy and tariff, product profits, receipts and scenario levels |
| check-permutations.R | Tariff, entry, merger, exit, quality and cost orderings, stage-by-stage Logit and CES parity with fixed Bayesian draws and joint shocks, invalid histories and ownership matrix dimensions |
| check-bank.R | Separate loan and deposit volumes and rate indices |
| check-bayes.R | Logit and CES draw matching, entry and exit, staged versus joint prices, and cumulative changes |
| check-stackelberg.R | Price response with one, two, four and seven followers and a binding plant |
| [check-network-math.R](check-network-math.R) | Material balance and finite differences for output, shipments and profit gradients in acyclic and circular networks |
| [check-market-proofs.R](check-market-proofs.R) | Welfare baselines, multiproduct Cournot profit gradients and circular production clearing |

The full [ordinary-use workflow](../.github/workflows/ordinary-use.yml) runs
these numerical checks after installing the packages. Use a scheduled or
manual run on `main` to see their output. The quick push check covers the
installer and dependency verification. The [Lean workflow](../.github/workflows/lean.yml)
checks the proofs separately.

Run `Rscript --vanilla tests/test-boundaries.R ..` from the repository root to
check package dependency direction, private API calls and GUI placement.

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

## Package workflow timings

Run `python3 ci/action_timings.py --package vertical --limit 20 > /tmp/vertical-runs.csv`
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
three rendered guides before considering wider use. Compare typical and slow
runs, failures, cancellations and time to publication. Keep the pilot confined
to vertical until the timings support expansion. To revert the pilot, restore
`ubuntu-latest` on its build job and keep the 25-minute build timeout.

## Running hub checks and CI schedules

Run `Rscript --vanilla tests/test-install-ioverse.R` from the repository root.
Routine changes run one Linux R-release job. Package jobs use the published
dependencies that satisfy each `DESCRIPTION` and run the fast tests. The hub
checks its installer and dependency verifier. R-universe covers Windows,
macOS, Linux, and WebAssembly. The Sunday and manual integration runs install
all seven packages from sibling checkouts on Linux.

Use [coordinated publication](release/README.md) for breaking changes.
For a candidate integration run, enter the release ID without the
`release/` prefix in **Actions → Ordinary installation and examples**;
a blank ID checks the default branches. The workflow runs installed-package
examples and constructs the Shiny app. The
[documentation workflow](../.ci/DOCUMENTATION.md) builds review artifacts on
demand. Model-specific tests stay in their own repositories.

## Preparing a CRAN release

Keep development versions and GitHub dependency pins during development.
For each release candidate, choose a release version, remove `Remotes` from
the submission source, and check that required package versions are available
through CRAN. Submit dependencies first. Build and check the source tarball
with `R CMD check --as-cran` in a clean library before submission.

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
