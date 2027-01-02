# Economic derivative checks

These developer checks use RTMB to differentiate demand, profits and other economic objectives independently of the formulas in the packages. RTMB is optional. The ordinary package installers and test suites do not load it.

## Run

Check out antitrust, coordination, vertical, financial and ioverse under one parent directory. Install the packages from those revisions in a clean library. Use antitrust 1.0.1.9042 or later. Install RTMB and numDeriv in the same library. The production network check uses R's C build tools to compile a temporary copy of the vertical network kernel. Run from the ioverse root.

```sh
Rscript --vanilla ci/rtmb/run.R
```

The runner prints package versions and locations. Each script runs in a fresh process with the shared parent directory as its working directory. Make sure the installed packages match the source checkouts. Some checks use unexported methods, source files or test fixtures. A failed assertion stops the runner. The examples assume positive shares and interior solutions unless a constraint is explicitly tested.

| Scripts | Comparison |
| --- | --- |
| demand, conduct | Product and market elasticities, BLP shares, implied margins, pricing pressure, Cournot, AIDS, Nash bargaining, second-score auction and retention |
| roles, leadership, leadership-blp, deviations | Leader responses, core and fringe incentives, demand slopes and grim-trigger deviations |
| production, bargaining | Sourcing, inverse demand, circular flows, disagreement payoffs, product removal, one-sided changes at quotas |
| banks | Profit, volume and treasury gradients across ownership, participation, rate-setting and pooling choices |
| debt, debt-two, auction-debt | Equity and bargaining stationarity, two-market default and auction cutoff sensitivities |

The debt checks integrate solvent states independently. For first derivatives the boundary contribution vanishes because equity equals zero at default. Curvature requires accounting for the moving boundary. The first-order checks establish stationarity on the tested cases only. The auction check compares RTMB derivatives with numerical changes in the package's risk calculations. Solver and quadrature tolerances are distinct from algebraic derivative tolerances.

## Open discrepancies

Run these diagnostics from the shared parent directory. They print counterexamples separately from the passing suite. Inspect the economic results even if the process exits successfully.

```sh
Rscript --vanilla ioverse/ci/rtmb/reproduce-capacity.R
Rscript --vanilla ioverse/ci/rtmb/reproduce-curvature.R
```

- A multiproduct Logit owner can raise profit by changing two prices together while maintaining one binding capacity. Check the gradient along the feasible boundary and the reported profit gain.
- The optional LogitDebt maximum check warns at a local maximum. Compare the actual solvent-equity Hessian, including the moving boundary, with the warning based on the price residual.

When each defect is corrected, add a regression in the owning package and move the corresponding economic test into the passing suite.
