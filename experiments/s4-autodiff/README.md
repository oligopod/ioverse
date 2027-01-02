# Can we build the ioverse from economic primitives?

Start with simulation. A contributor should be able to define a new demand system once and run it with every compatible supply model. A new conduct model should work with every demand system that supplies its required operations. The practical test is whether adding a row or column requires editing any existing cell.

This branch is a feasibility study. The existing packages remain the reference implementations. The first experiment uses plain R functions to isolate the economics before deciding how many S4 classes we need.

## First experiment — one market, three products, two firms after merger

Run [debt-pilot.R](debt-pilot.R) from this directory with Rscript. The reference run used financial 0.2.0.9025, antitrust 1.0.1.9043, RTMB 3.0 and nleqslv. See the [financial reference fixture](https://github.com/oligopod/financial/blob/9d4a32f10a9dce07383aa7b768eb897ca5cfd035/tests/testthat/test-debt-games.R).

The experiment holds Bertrand conduct fixed. A demand definition supplies the change in inside weights at new prices and the conversion from a share to operating profit. Logit uses potential customers and dollar markups. CES uses expenditure and proportional margins. Both use the same outside-share law at baseline, ownership aggregation, limited liability, integration, first-order conditions and Newton solver.

At benchmark prices the inside weights sum to one. For each draw U from Beta(2,3), outside weight U/(1−U) stays fixed through price changes. Each firm receives the positive part of total operating profit less its debt. Integrate over solvent states, moving the integration endpoint with prices, costs and demand parameters. RTMB differentiates the vector of firm payoffs. Select the derivative of each owner's payoff with respect to each price it controls. Differentiate those conditions again for the solver.

| Demand | Total debt | Maximum absolute postmerger price error with supplied costs and slope | After calibration |
|---|---:|---:|---:|
| CES | 0 | 2.37e−10 | 2.37e−10 |
| CES | 0.4 | 2.50e−10 | 2.33e−10 |
| Logit | 0 | 4.16e−8 | 4.20e−8 |
| Logit | 0.4 | 4.16e−8 | 4.20e−8 |

The reference package supplies baseline prices and conditional shares as well as comparison values. Simulation runs before the script reads any margin. The script checks stationarity and numerical agreement. It does not establish uniqueness, global optimality or independence from the reference baseline. The zero-debt case still has random participation.
## Second experiment — switch the decision to quantity

Run the same script to reproduce all eight cases. Firm A acquires B and C remains independent. Debt by product is either zero or (0.1, 0.2, 0.1). The experiment uses the reference baseline expected prices and conditional inside shares to normalize demand. The supplied-parameter solver starts quantities from a 60% participation guess, without reading financial's equilibrium quantities, margins or postmerger solution as inputs. The separate inverse calibration exercise uses baseline quantities and one margin.

Maximum absolute differences from financial 0.2.0.9025 across both periods and all products or active owners follow. The final column uses recovered parameters and compares postmerger prices only.

| Cournot demand | Debt | Expected price | Quantity | Default probability | Calibrated price |
|---|---:|---:|---:|---:|---:|
| Logit | 0 | 1.60e−11 | 1.76e−11 | 2.41e−12 | 2.04e−11 |
| Logit | 0.4 | 1.49e−10 | 1.69e−10 | 2.55e−11 | 1.95e−10 |
| CES | 0 | 4.13e−10 | 6.74e−11 | 5.73e−12 | 3.95e−10 |
| CES | 0.4 | 6.62e−11 | 7.71e−13 | 2.37e−13 | 7.98e−11 |

The maximum Cournot slope and cost recovery errors were 1.31e−10 and 8.44e−11 respectively. These observations are synthetic and internally consistent. Rank three without a margin describes the three selected stationarity equations alone. Additional price or volume moments could carry information.

### What carried over

Against the [original pilot](https://github.com/oligopod/ioverse/blob/2a3b8e1ffbdbb63eefb3f8cd6612c51227d20d03/experiments/s4-autodiff/debt-pilot.R), 69 of 116 code lines survived verbatim. The revised script contains 211 code lines including expanded checks. Count ordered matching lines with Python difflib.SequenceMatcher, autojunk disabled, dropping blanks, full-line comments and trailing whitespace. This measures literal reuse, not maintenance effort.

* **Unchanged** — quadrature rule construction, the original forward demand and markup functions, owner-to-gradient indexing, RTMB differentiation, Newton solver, observed-margin condition and numerical rank check.
* **Generalized once** — the original equity integrand assumed fixed prices. Now each market returns product operating profit in the form A + B g(z) for outside odds z, with a common decreasing factor g. The shared code sums A and B within an owner, subtracts debt once, inverts g at break-even and integrates positive equity. The same calculation handles all eight games. Squaring the quadrature nodes improves precision near zero.
* **New economics** — under Cournot, firms commit quantities before the shock. Logit inverse prices shift together with log outside odds. CES prices equal a product-specific unit value times a common multiplier t. At each draw solve z t^γ + h t = M, where h is quantity times unit value summed over goods and M is the budget. RTMB differentiates through the clearing iterations. Even at zero debt the firm commits costs and can default. The all-solvent shortcut only applies to the positive-margin price fixtures.

Each stage checks owner Hessians and a grid of unilateral deviations of ±1% and ±5%, including joint moves of the merged firm's products. No tested move increased equity. For Cournot the largest own Hessian eigenvalue was −0.568 and the largest change in equity on doubling the integration nodes from 48 to 96 was 2.78e−12 or less. The grid and curvature checks use the same objective. The separate comparison with financial checks that objective against the package's analytical equations.

The experiment covers a single common shock, monotone operating profit, interior choices and three products. A single scalar break-even point may fail with multiple markets, heterogeneous shocks or nonmonotone payoffs. The CES clearing routine uses twelve Newton iterations on this fixture. A production version needs explicit convergence checks and handling of infeasible solver trials. A demand system with only forward demand still needs an inverse or an implicit clearing rule to support Cournot.

## Calibration is a separate question

Reuse the equilibrium conditions F(p, θ) in either direction. For simulation, hold θ fixed and solve for p. For calibration, hold observed p fixed, recover relative demand weights from conditional shares for each candidate slope, then solve for θ. The benchmark normalization eliminates the demand intercepts from the search.

In the pilot θ contains three costs and one slope. Three price conditions have Jacobian rank three. Add the first product's observed proportional margin, 1 − c₁/p₁, and rank rises to four in all four examples. The recovered costs agree within 1.2e−8. This is local identification with known debt, scale and outside law. Unknown participation, additional nest parameters or unobserved constraints can require other data.

Keep three separate operations in the design.

1. Report realized margins from solved prices and known costs.
2. Infer costs at observed prices. Use the linear ownership-weighted demand Jacobian solve where valid. Under limited liability a cost change moves solvency, so allow a joint nonlinear solve.
3. Estimate structural parameters from observed moments. Declare the unknowns, normalizations, observed cells, moment units, weighting and bounds. Use exact equations for exactly identified data and constrained weighted minimum distance for noisy or surplus moments. Preserve each existing estimator's weighting when comparing results. Report rank, conditioning, multiple starts, residuals and infeasible observations. Never silently resolve underidentification by using starting values.

A simulation combination can ship with supplied parameters even when no calibration is identified. Track these capabilities separately.

## Proposed S4 design

Keep the public lifecycle and fitted objects readable. Experiment with a small internal S4 game containing independent components. Dispatch once to construct each component's numerical functions. Keep candidate vectors outside numeric S4 slots because RTMB's advector fails their validity checks.

| Component | Economic responsibility |
|---|---|
| Demand | Provide quantities or spending at prices and shocks. Advertise inverse demand or a clearing equation, outside option, units and welfare primitives where available. |
| Conduct | Specify decisions, who controls them, deviations and timing. Bertrand controls prices. Cournot controls quantities. |
| Finance and policy | Transform state-dependent flows into objectives. Specify the order of taxes, retention, debt pooling and limited liability. |
| Feasibility | Declare capacity, quotas, market clearing and other constraints. Supply regime and boundary rules. |
| Equilibrium | Assemble owner gradients, clearing and complementarity equations. Differentiate smooth pieces, solve, then independently verify deviations. |
| Observations | Map the game to data, fitted moments, diagnostics and reported outcomes. |

Start with internal constructors and a compatibility check. Avoid one subclass per permutation. Keep the model registry as the source of supported combinations and explicit reasons for exclusions. For example, Cournot needs an inverse or clearing operation. A bargaining game needs disagreement payoffs. Leadership requires follower responses. AD cannot infer those choices.

## Implementation sequence and decision points

1. **Change conduct (completed for the pilot).** The eight cells share a solver and equity calculation. The experiment required two inverse-demand adapters and a more general state-dependent profit interface.
2. **Add the S4 boundary.** In a short-lived antitrust branch, prototype component dispatch and a solver for supplied parameters. Put financial adapters in financial. Verify that adding a third demand or a second financing rule only changes its own component, registration and tests. Compare the number of handwritten derivatives, methods, files touched and independent economic assumptions with the current implementation.
3. **Stress calibration.** Add missing, noisy and redundant margins, unknown outside share, a second market sharing debt and an intentionally unidentified example. Compare recovered parameters and predictions separately. Test a fixed outside-utility benchmark and a change in units. Distinguish an unsupported estimator from a failed equilibrium.
4. **Reconstruct the current catalog in parallel.** Inventory supportedModels(), legacy classes and conversions in both directions. Maintain one row per current model and columns for specification, calibration, simulation, welfare, diagnostics, comparison, sequential changes, saved fits and conversions. Mark each as reproduced, intentionally unsupported with reason, or unresolved. Require a fixture and independent economic check for each claim.
5. **Test hard cases before replacement.** Cover input rates, nests and fixed BLP draws in antitrust, quotas and tariffs in trade, follower responses and deviations in coordination, clearing and bargaining in vertical, and auctions, shared default and bank liquidity in financial. Verify the existing antitrustBayes and competitiontoolbox consumers. Preserve the independent [RTMB checks](../../ci/rtmb/README.md), including feasible portfolio deviations and moving default boundaries.
6. **Decide whether to migrate.** Require numerical parity or a documented economic correction, independent review, saved-object compatibility and a rollback path for each family. Compare full fitting and simulation runs with current code, including construction, memory, repeated solves, large portfolios and parallel workers. Measure marginal implementation effort by independently adding a previously withheld combination. Keep analytical shortcuts only where the evidence justifies their maintenance cost.

### Numerical safeguards

Reuse a recorded function only while all captured data and control paths remain valid. Pass varying prices, costs and slopes as differentiable inputs. Rebuild after changes in product sets, ownership, captured parameters, integration rules or regimes. Do not serialize live tapes or share them across workers. Test cold and reused evaluations separately.

For the next pilot require maximum absolute price and quantity error below 1e−6 in fixture units, scaled stationarity residuals below 1e−7 and no profitable tested unilateral deviation beyond numerical tolerance. Check own-action curvature and refine quadrature independently. Use feasible one-sided or joint deviations at constraints. Record failures, branch switches and competing roots. A binding product can affect every sibling's condition. Its observed sales alone do not identify its cost.

### Scope of the decision

The two experiments support trying the S4 boundary next. Test whether a third demand system can reuse both forms of conduct without adding model-specific logic to the equity calculation. Keep the original packages as the reference until the broader checks pass.
