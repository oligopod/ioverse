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

The reference package supplies baseline prices and conditional shares as well as comparison values. Simulation runs before the script reads any margin. The script checks stationarity and numerical agreement. It does not establish uniqueness, global optimality or independence from the reference baseline. The zero-debt case still has random participation. All four cases use the same price game. They leave the interchangeability of conduct models open.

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

1. **Next experiment — change conduct.** Keep the two demands, ownership, Beta law and financing fixed. Add Cournot with supplied parameters in the same one-market fixture. Specify when quantities are chosen relative to the shock. Use inverse Logit and CES budget clearing, accounting for the clearing price response in derivatives. Compare quantities, prices, default probabilities and owner deviations for all eight demand × conduct × debt cells against financial. Reject an invalid combination before solving. Record every place where the shared engine needed a demand-specific branch.
2. **Add the S4 boundary.** In a short-lived antitrust branch, prototype component dispatch and a solver for supplied parameters. Put financial adapters in financial. Verify that adding a third demand or a second financing rule only changes its own component, registration and tests. Compare the number of handwritten derivatives, methods, files touched and independent economic assumptions with the current implementation.
3. **Stress calibration.** Add missing, noisy and redundant margins, unknown outside share, a second market sharing debt and an intentionally unidentified example. Compare recovered parameters and predictions separately. Test a fixed outside-utility benchmark and a change in units. Distinguish an unsupported estimator from a failed equilibrium.
4. **Reconstruct the current catalog in parallel.** Inventory supportedModels(), legacy classes and conversions in both directions. Maintain one row per current model and columns for specification, calibration, simulation, welfare, diagnostics, comparison, sequential changes, saved fits and conversions. Mark each as reproduced, intentionally unsupported with reason, or unresolved. Require a fixture and independent economic check for each claim.
5. **Test hard cases before replacement.** Cover input rates, nests and fixed BLP draws in antitrust, quotas and tariffs in trade, follower responses and deviations in coordination, clearing and bargaining in vertical, and auctions, shared default and bank liquidity in financial. Verify the existing antitrustBayes and competitiontoolbox consumers. Preserve the independent [RTMB checks](../../ci/rtmb/README.md), including feasible portfolio deviations and moving default boundaries.
6. **Decide whether to migrate.** Require numerical parity or a documented economic correction, independent review, saved-object compatibility and a rollback path for each family. Compare full fitting and simulation runs with current code, including construction, memory, repeated solves, large portfolios and parallel workers. Measure marginal implementation effort by independently adding a previously withheld combination. Keep analytical shortcuts only where the evidence justifies their maintenance cost.

### Numerical safeguards

Reuse a recorded function only while all captured data and control paths remain valid. Pass varying prices, costs and slopes as differentiable inputs. Rebuild after changes in product sets, ownership, captured parameters, integration rules or regimes. Do not serialize live tapes or share them across workers. Test cold and reused evaluations separately.

For the next pilot require maximum absolute price and quantity error below 1e−6 in fixture units, scaled stationarity residuals below 1e−7 and no profitable tested unilateral deviation beyond numerical tolerance. Check own-action curvature and refine quadrature independently. Use feasible one-sided or joint deviations at constraints. Record failures, branch switches and competing roots. A binding product can affect every sibling's condition. Its observed sales alone do not identify its cost.

### Scope of the decision

Only the first experiment has run. The first decision is whether the same engine can change the strategic variable without rewriting demand or finance. A successful result justifies the S4 prototype. A failed result should identify the smallest additional economic primitive required before broadening the design.
