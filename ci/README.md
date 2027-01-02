# Checking the ioverse in R

Does the model return to the original prices when the merging firms cut costs by the amounts the formula prescribes? Start with the horizontal merger check below. It calculates the savings, applies them and solves for prices again. Other checks cover trade, supply chains, financial constraints and model uncertainty.

[Check model conversions](../experiments/conversions/README.md) · [Find a numerical check](#numerical-checks) · [Trace a result to its proof](../lean/Evidence.md) · [Test an installation](#quick-checks) · [Check package compatibility](#local-integration)

Run `Rscript --vanilla ci/check-fitted-operations.R` to check named exits across models and the costs of entrants on resumed paths. Inspect a fitted market with `antitrust::model_capabilities(fit)`, then check a complete scenario with `antitrust::validate_counterfactual(fit, proposal)` before solving. A named logical exit mask identifies the products to keep with TRUE. Unnamed masks follow fitted order.

## Checking a merger and cost savings

Suppose A acquires B. B's marginal cost falls by 10% in a second step.
The three products initially cost 8 to produce and sell for 10 each.

```r
library(antitrust)
ids <- c("A", "B", "C")
fit <- calibrate("logit", "bertrand", prices = rep(10, 3),
                 shares = rep(.2, 3), margins = rep(.2, 3),
                 labels = ids, ownerPre = ids, insideSize = 600)
proposal <- counterfactual(ownership = c(B = "A"), label = "merger")
proposal <- add_step(proposal, costs = c(B = -.10), label = "savings")
model_capabilities(fit)
validate_counterfactual(fit, proposal)
path <- simulate(fit, proposal)
calcPrices(path)
calcMC(market_at(path, "savings"))["B"]
transition_ok(path)
transition_ok(path, "savings")
transition_ok(path, 2, details = TRUE)
checkEquilibrium(path, level = "full")
```

| Question | How to read the result |
| --- | --- |
| Which changes does the fitted model allow? | `model_capabilities()` lists operations and explains conditions. Here a combination requires common ownership. |
| Can these steps be applied in order? | `validate_counterfactual()` checks the proposal against the evolving market before solving. A valid proposal can still fail to converge. |
| What is B's marginal cost after the saving? | `market_at()` extracts the realized state. Here `calcMC()` gives 7.20 for B. |
| Does the realized change match the proposal? | `transition_ok()` checks a step against its predecessor. Omit the step to check the whole path. |
| Are the stored prices consistent with equilibrium? | `checkEquilibrium()` checks the model conditions. For this fit, `"full"` also checks local profit gradients and curvature for each owner's portfolio. These tests cannot establish uniqueness. |

Here the two logical checks return `TRUE` and the details have zero rows.
A recorded 5% saving would imply a cost of 7.60. If the stored cost were
still 7.20, the result would be `FALSE` and the report would show a 0.40
difference for B. If coverage is incomplete and no mismatch is known,
the result is `NA`. Use `isTRUE(transition_ok(path))` when the analysis
should proceed only after a confirmed match.

Read the status on each equilibrium row. Only `pass` confirms a check.
An unavailable check supplies no evidence. A solution can satisfy the
equilibrium conditions under either cost assumption. Use the case
evidence to decide which change to model.

Reuse the merger to ask how much the cost assumption matters.

```r
alternative <- simulate(branch_path(path, "merger"),
                        counterfactual(costs = c(B = -.05)))
calcPrices(alternative)
```

| Product | Initial price | Merger alone | Merger and 5% saving on B | Merger and 10% saving on B |
| --- | ---: | ---: | ---: | ---: |
| A | 10.00 | 10.42 | 10.50 | 10.58 |
| B | 10.00 | 10.42 | 10.10 | 9.78 |
| C | 10.00 | 10.04 | 10.03 | 10.01 |

B's predicted price crosses its original level between the two scenarios.
Evidence about achievable savings determines which scenario is credible.
Use `market_at(path, "merger")` for a standalone baseline. A branch keeps
the earlier steps for inspection. To retain a single intervention, use
`simulate(fit, counterfactual(ownership = c(B = "A")), return_path = TRUE)`.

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
| [check-debt-games.R](check-debt-games.R) | Debt pricing, quantity commitments, bargaining, auction payments and default under Logit and CES |
| [check-horizontal-examples.R](check-horizontal-examples.R) | Removal, budget shares and horizontal merger efficiencies |
| [check-inference-examples.R](check-inference-examples.R) | Debt selection and repricing, and posterior decisions under asymmetric loss |
| [check-input-welfare.R](check-input-welfare.R) | Input welfare and rebasing along a sequence of changes |
| [check-market-proofs.R](check-market-proofs.R) | Welfare baselines, multiproduct Cournot profit gradients and circular production clearing |
| [check-network-examples.R](check-network-examples.R) | Conduct, sourcing and circular input requirements |
| [check-armington.R](check-armington.R) | [Competitive supply and monopolistic competition](../lean/Armington.md), caps, portfolio neutrality, surplus, optimal quotes and tariff responses |
| [check-section232.R](check-section232.R) | [USITC steel and aluminum tariffs](../experiments/case-replication/section232.md), 56 price and quantity changes in 2018–21 |
| [check-network-math.R](check-network-math.R) | Material balance and finite differences for output, shipments and profit gradients in acyclic and circular networks |
| [check-optimality.R](check-optimality.R) | Joint deviations and local optima in portfolio games |
| [check-permutations.R](check-permutations.R) | Counterfactual ordering, intermediate states, fixed Bayesian draws and stale ownership matrices |
| [check-score-distributions.R](check-score-distributions.R) | Score distributions in nested demand models |
| [check-share-volume.R](check-share-volume.R) | Helmert coordinate volumes in share cells |
| [check-stackelberg.R](check-stackelberg.R) | Price response with one, two, four and seven followers and a binding plant |
| [check-vertical-control.R](check-vertical-control.R) | Linked control, bargaining disagreement terms and pass-through |
| [check-market-history.R](check-market-history.R) | Retained counterfactual paths, branch independence, trade promotion timing, global step numbering and transition audits |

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

The [Bayesian path example](bayesian-paths.md) shows how to distinguish the
effect of a cost change after a merger from the combined effect of both
steps. [The check](check-bayes.R) uses supplied draws and requires no sampling.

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

Run `Rscript --vanilla ci/check-market-history.R` with antitrust 1.0.1.9041,
coordination 0.1.1.9012, financial 0.2.0.9024 and trade 0.9.1.9024 or newer to check retained market
history across packages. The worked script starts with an output Logit
Bertrand fit, merges two owners, applies named savings, branches the retained
prefix, and compares trade accounting promotion before and after a later
step. It also exercises standalone market extraction, transition audits,
RDS persistence and independent alternative savings via base `lapply()`.
It checks CES Cournot debt branches and verifies that a misrecorded saving
can fail the transition check while the solved equilibrium still passes.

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

## GitHub Actions

All hub jobs run on Ubuntu. R-universe provides separate distribution and
platform coverage for Windows, macOS, Linux and WebAssembly.

| Workflow | When it runs | What it checks |
| --- | --- | --- |
| [Ordinary installation and examples](https://github.com/oligopod/ioverse/blob/main/.github/workflows/ordinary-use.yml), quick job | Pushes to `main` or pull requests, in both cases affecting `tools/`, `tests/`, `ci/`, `.github/` or `.ci/` | The three quick checks above |
| [Ordinary installation and examples](https://github.com/oligopod/ioverse/blob/main/.github/workflows/ordinary-use.yml), full job | Sundays at 05:17 UTC and manual dispatch | Source cohort installation, boundary and release tooling checks, seven attachment orders, installed-package examples, Shiny app construction and the numerical checks |
| [Modern package integration](https://github.com/oligopod/ioverse/blob/main/.github/workflows/suite.yml) | Pushes to `main` and pull requests changing the Section 232 check, benchmark CSV or workflow, Mondays at 05:43 UTC, manual dispatch and the antitrust caller | All 56 USITC Section 232 comparisons, core economics and 24 attachment orders |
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

### Exploring alternative histories

Start an output Logit Bertrand market with a merger. A named list keeps
each alternative available as an independent analysis.

```r
library(antitrust)
fit <- antitrust::specify("logit", "bertrand", prices = c(2, 2.3, 2.6),
  ownerPre = LETTERS[1:3], labels = letters[1:3], insideSize = 100,
  parameters = list(alpha = -1.5, meanval = c(2.5, 2.3, 2.1)))
deal <- counterfactual(ownership = c(b = "A"), label = "Merger")
history <- simulate(fit, deal, return_path = TRUE)
alternatives <- lapply(c(low = .02, medium = .05, high = .1), function(s)
  simulate(history, counterfactual(costs = c(a = -s, b = -s), label = "Savings")))
compare(alternatives, reference = "final", outcomes = "price", market = FALSE)
policy <- trade::as_trade_fit(alternatives$medium)
played <- simulate(policy, counterfactual(duty = c(a = 0, b = .25, c = 0)))
calcPrices(played)
subset(checkEquilibrium(played, level = "full"), status != "pass")
another <- simulate(branch_path(played, "Merger"), counterfactual(exit = "c"))
standalone <- market_at(played, "Savings")
```

A branch retains the original baseline. A standalone market starts a new
analysis at the selected equilibrium. The two approaches can give identical
final prices and different percentage changes. Use `checkEquilibrium()`
to assess optimality separately from the interventions. Save a path or named
list with `saveRDS()` and restore with `readRDS()` on compatible builds.
Serialized alternatives can contain duplicate copies of their common past.

Run `Rscript --vanilla ci/benchmark-market-history.R` manually on each
cohort for median timings, R object sizes and uncompressed serialization
sizes at 2, 20 and 100 steps. Each batch contains ten alternatives.

## Optional derivative verification

See [the RTMB checks](rtmb/README.md) for independent economic derivatives and the separate open counterexamples.
