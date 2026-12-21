Run both scripts with Rscript from any directory, with all four modern packages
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

The economics and attachment scripts came from [antitrust](https://github.com/luciu5/antitrust/tree/63a9861/ci).
Run [check-trade.R](check-trade.R) from the directory containing vertical.Rcheck
after checking vertical with trade available. It originated in
[vertical](https://github.com/luciu5/vertical/tree/7b09c27/ci).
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
| check-bayes.R | Logit and CES draw counts, paired price changes and cumulative comparisons after a merger and cost change |
| check-stackelberg.R | Price response with one, two, four and seven followers and a binding plant |

Run `Rscript --vanilla tests/test-boundaries.R ..` from the repository root to
check package dependency direction, private API calls and GUI placement.
