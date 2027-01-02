# Can we build the ioverse from economic primitives?

Start with simulation. A contributor should be able to define a new demand system once and run it with every compatible supply model. A new conduct model should work with every demand system that supplies its required operations. The practical test is whether adding a row or column requires editing any existing cell.

This branch is a feasibility study. The existing packages remain the reference implementations. The first experiment uses plain R functions to isolate the economics before deciding how many S4 classes we need.

## Current result — three demands, three conduct models and two debt regimes

[The engine](s4-engine.R) composes an ADDemand with an ADSupply. The latter owns the conduct rule, financing and portfolio assignments. ADGame holds the two objects and shared market information. All 18 combinations ran before and after a merger. The 18 reference games use one market, interior solutions, limited liability and one Beta(2,3) outside share at the benchmark. Zero debt retains limited liability. No production package has changed.

Run from this directory with financial, antitrust, numDeriv, nleqslv and RTMB installed.

```sh
Rscript --vanilla debt-pilot.R
Rscript --vanilla test-nested.R
Rscript --vanilla test-bargaining.R
Rscript --vanilla test-hardening.R
```

## Independent review and regression checks

The [hardening tests](test-hardening.R) cover four failures or limitations found in review. Both the main run and a separate reviewer exercised the 18 configurations and the asymmetric bargaining case. The checks establish local numerical agreement on these examples. They cannot rule out multiple equilibria.

| Case | Original result | Verified result |
|---|---|---|
| Two-product Logit, benchmark (4, 3), inside shares (0.1, 0.9) | Price 32.956 passed on a vanishing gradient. Moving to 4 gained 2.255. | Prices (2.340045, 2.908289) match separate numerical best responses within 1.5e−8. |
| Benchmark price 3, observed price about 2.5763 | Costs 1.164 and slope −1.123 | Costs 1 and slope −1 recovered. |
| CES with elasticity 20, budget 10 | Expenditure 42.915 | Absolute clearing error 1.8e−15. |
| Four products in two nearly symmetric nests | Full rank despite extreme sensitivity | Condition number about 20,802 triggers a warning. Exact symmetry has rank 5 of 6 and the fit is rejected. |

### Equilibrium acceptance

For owner price decisions the solver divides each gradient by its expected sales and differentiates the normalization. Quantity decisions and bilateral log Nash objectives retain their own units. The solver tries the original start, then 85% and 115% if needed. It stops at the first verified solution. The returned `verification` reports the solver residual, the largest own curvature eigenvalue, the largest tested profit gain and the change in objective on doubling quadrature nodes.

The solver checks raw gradients, own curvature and feasible local deviations before returning, including the correct bilateral decision unit in bargaining. For portfolios of up to three products it tries combinations of ±1%, ±5% and zero. For larger portfolios it checks individual changes and common proportional moves. Tests that cannot be evaluated can fail the solve. CES inverse demand uses a power-based upper bound and checks numerical expenditure against budget. A feasible initial state is still required. Retry does not implement a general constrained optimizer.

### Calibration and sensitivity

The benchmark `g@base` normalizes demand. Supply observed price decisions as `action` in pricing games. For Cournot, pass observed quantities as `action` and also supply `observed_prices` for measured margins. Only the named free parameters change. For example, in a two-product Logit price game with one margin:

```r
cal <- calibration(g, action = p, initial = theta, free = names(theta),
                   margins = c(m1, NA))
estimate <- cal$fit()
cal$diagnostics(estimate)
```

The diagnostic reports numerical rank, the raw Jacobian condition number, maximum absolute residual and the first-order change in free parameters for a one-basis-point increase in each measured margin. The 10,000 warning threshold is an experimental screening convention. Units matter. The local derivative does not bound the effect of a finite change. In the near-symmetric fixture the fitted first product's merger price increase is 4.50%, 8.59% or 15.21% when the first margin moves by −1, 0 or +1 basis point. All three fits have full rank. Use re-estimation to evaluate consequential perturbations.

### Independent financing and uncertainty

[Primitives](primitives.R) separates the debt amount from the objective and the outside-share distribution. The default claim maximizes expected positive equity. Full recourse maximizes expected operating profits less the entire payment, even in insolvent states. Risk remains the probability of insufficient operating profit. The same claim values agreement and disagreement. For example, after constructing the game below:

```r
g@shock <- new("ADBeta", shape = c(3, 4))
g@supply@claim <- new("ADFullRecourse")
```

The shock law supplies integration weights, log-odds expectation and tail probability. The current Beta implementation supports shapes at least two. An independent test under Beta(3,4) verified that fixed payments of 0, 0.2 and 100 leave full-recourse choices unchanged for Logit and CES under each conduct rule. This prototype still assumes one common scalar shock and monotone state profits.

## How the components work together

```r
source("s4-engine.R")
source("nested-logit.R")
source("bargaining.R")

d <- new("ADNestedLogit", nest = c("x", "x", "y"))
s <- new("ADSupply", owners = c("A", "A", "C"),
         conduct = new("ADNash", buyer = .5),
         finance = new("ADDebt", amount = c(.1, .2, .1)))
p0 <- c(3.626556, 3.851863, 3.936138)
w <- exp(c(0, .2, .4) - p0)
g <- new("ADGame", demand = d, supply = s, budget = 10,
         base = p0, shares = w / sum(w))
theta <- c(cost1 = 3, cost2 = 3.2, cost3 = 3.3, alpha = -1, lambda = .65)
play(g, theta)$prices
g@supply@conduct <- new("ADCournot")
play(g, theta)$prices
```

Demand dispatches parameterNamesAD, parameterDomain, demandSize, usesRevenue, demandWeights, inverseDemand, unitMargin and buyerSurplus separately. Nested Logit inherits Logit's surplus and units. It adds group structure and overrides the two demand directions. The ordinary R helper demandKernel collects the resolved methods before tracing.

Supply dispatches decisionKernel, objectiveRule and debtAmounts. ADNash inherits Bertrand's price decision and changes the objective. Each price belongs to its bilateral negotiation, even when the same seller negotiates several products. The rule supplies one objective row per price. The other games use one per owner. RTMB differentiates the selected objectives, and the common solver takes the appropriate rows of their derivatives. Specifying the strategic variable, surplus definition, disagreement outcome and decision maker remains essential.

### How much code did bargaining require?

Count nonblank, noncomment R lines. Tests and documentation are separate.

| Step | Additional lines |
|---|---:|
| Split S4 generics and supply object, extract objective dispatch, support buyer utility and product removal | 41 net |
| [Nash method and class](bargaining.R) after that refactor | 56 |
| Total implementation growth from the 12-game version | 97 net |
| [Additional validation](test-bargaining.R) | 112 |

The engine and nested demand grew from 215 + 25 lines at [the original S4 commit](https://github.com/oligopod/ioverse/commit/c988cfa981afb6bd6d339bf694fcd9b5f3643fe0) to 250 + 31 at [the separate-generics commit](https://github.com/oligopod/ioverse/commit/4c8a240a2cadb2da2e882db80272d093b0e54300). The six bargaining cells then used one new file with no changes to the demand definitions, calibration or solver. The 41 lines are net growth in shared code. Several earlier lines were rewritten.

### Nash-in-Nash experiment

Each negotiation maximizes the weighted log of the seller's expected equity gain and the buyer's expected surplus gain. The disagreement removes only the negotiated product. Rivals' prices and the seller's entire debt stay fixed, and surviving products recapture demand. Nested demand recomputes the affected inclusive value. Each outcome integrates equity over its own solvent region. Buyer surplus covers all states. CES uses the expected gain in log indirect utility scaled by expenditure. This choice matters.

The fixture follows the financial three-product example. A acquires B, debt is zero or (0.1, 0.2, 0.1), costs are (3, 3.2, 3.3), and buyer power is one half. Nested Logit uses the Logit reference benchmark and shares, with the first two products in one nest and lambda = 0.65. Each percentage compares the model's own equilibrium before and after the merger. The benchmark fixes the outside law, so it need not equal that model's equilibrium.

| Demand | Debt | Product 1 | Product 2 | Rival |
|---|---:|---:|---:|---:|
| Logit | 0 | 5.08% | 4.82% | 0.29% |
| Logit | 0.4 | 4.44% | 3.52% | 0.21% |
| Nested Logit | 0 | 10.35% | 9.78% | 0.57% |
| Nested Logit | 0.4 | 9.67% | 8.45% | 0.45% |
| CES | 0 | 5.46% | 5.51% | 0.26% |
| CES | 0.4 | 3.32% | 0.58% | 0.04% |

Logit matches financial within 4.1e−13 on prices, quantities and default probabilities. Nested demand collapses to the Logit reference at lambda = 1. The [financial CES convention](https://github.com/oligopod/financial/blob/9d4a32f10a9dce07383aa7b768eb897ca5cfd035/man/debt-games.Rd) scales the solvent Bertrand margin by the seller's bargaining share. Its predicted increases for products 1 and 2 are 3.98% and 4.02% without debt, 4.10% and 3.98% with debt. These are different economic specifications. Any migration must preserve the scaled rule as a distinct option.

A separate check reconstructs utilities and cash flows, finds default boundaries numerically, integrates over log outside odds and finite-differences each negotiation. Maximum absolute own derivative was below 2.1e−11, including an additional nested merger across groups with unequal power. Each bilateral objective had negative local curvature, and tested price deviations raised no objective. The calibration check recovers the three costs at fixed demand parameters and bargaining powers. Joint identification of bargaining powers and demand parameters remains open. These are local checks for positive gains, with no global uniqueness claim. The earlier failed start with benchmark (5, 5.3, 5.5) and shares (.24, .43, .33) now passes with retries.

## Earlier experiments

The following sections describe the previous iterations. The scripts now use the separate generics and supply object.

### Cost of the third demand system

The [eight-case S4 baseline](https://github.com/oligopod/ioverse/commit/c50e2d6a2bcadcc1e3962abf7212a4bc505e92dd) was committed before adding nested demand. Counting nonblank, noncomment R lines gives the following breakdown.

| Change | Lines |
|---|---:|
| Shared S4 engine including Logit and CES | 215 |
| Original comparison fixtures and common numerical checks | 78 |
| [Nested Logit](nested-logit.R) alone | 25 |
| Changes to existing files to enable the four new games | 0 |
| [Nested fixtures and independent checks](test-nested.R) | 94 |

The new class inherits the Logit margin convention and reuses the shock translation of inverse prices. Its single method declares alpha and lambda, validates them and supplies forward weights and inverse prices. Nest membership is fixed. All nests share one dissimilarity parameter. This is a favorable test of inheritance. A demand model with a different shock structure may require substantially more work.

### What RTMB knows

The S4 game composes demand, conduct, financing, ownership and benchmark data. Dispatch occurs before recording derivatives. The demand method declares parameter names. The engine prepends a cost per product and places the actions before these parameters on the tape. RTMB differentiates firm equity with respect to those inputs. Ownership selects the relevant action derivatives. The solver can then use action columns for simulation or named parameter columns for calibration.

In the nested fixture, the schema is `cost1, cost2, cost3, alpha, lambda`. A supplied value is fixed unless its name is in `free`. For example, with an initialized game g, observed action vector a and named starting values theta, these two calls estimate different models from the same objective.

```r
costs <- c("cost1", "cost2", "cost3")
calibration(g, a, theta, c(costs, "alpha"), c(m1, NA, NA))$fit()
calibration(g, a, theta, schema(g), c(m1, NA, m3))$fit()
```

The first call holds lambda fixed. The second estimates it too. The prototype solves square systems only. Conditional shares normalize the intercepts, the outside distribution and debt are supplied, and Cournot calibration observes quantities as well as benchmark prices. Margins are proportions of benchmark prices.

### Nested validation

Products 1 and 2 share a nest and merge. Product 3 is a singleton. The premerger prices are (5, 5.3, 5.5), conditional shares (0.24, 0.43, 0.33), market size 10, alpha −1 and lambda 0.65. Debt is either zero or (0.1, 0.2, 0.1). For each game solve for baseline costs conditional on the specified slopes, then hold those costs fixed through the merger. The costs can differ across games, so differences between rows do not isolate a causal debt effect.

| Game | Total debt | Postmerger expected prices | Change in fitted lambda after adding 0.1 percentage point to margin 1 |
|---|---:|---|---:|
| Bertrand | 0 | 5.68782, 5.72780, 5.57596 | +0.004632 |
| Bertrand | 0.4 | 5.68783, 5.72781, 5.57596 | +0.004632 |
| Cournot | 0 | 5.83605, 5.51703, 5.50000 | +0.004373 |
| Cournot | 0.4 | 5.86763, 5.51602, 5.50135 | +0.004036 |

In every game, the local ranks with zero, one and two observed margins were 3, 4 and 5 for five unknowns. The margins on products 1 and 3 recovered all five values within 1e−7 from three starting pairs. With lambda fixed, one margin sufficed. The singleton margin anchors alpha in this fixture. Rank and recovery here do not establish global identification or robustness to alternative data designs.

Financial lacks a direct nested comparator. The tests independently reconstruct utilities, integrate solvent profits using adaptive quadrature over log outside odds and differentiate numerically. The largest absolute own gradient across eight pre/post states was 3.0e−10. At lambda = 1 the prices, quantities and default probabilities agreed with ordinary Logit within 1e−8. Own Hessians were negative definite. No tested deviation improved equity. These checks are local.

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

The experiment covers a single common shock, monotone operating profit, interior choices and three products. A single scalar break-even point may fail with multiple markets, heterogeneous shocks or nonmonotone payoffs. The CES routine checks clearing after twelve Newton iterations. A demand system with only forward demand still needs an inverse or an implicit clearing rule to support Cournot.

## Calibration is a separate question

Reuse the equilibrium conditions F(p, θ) in either direction. For simulation, hold θ fixed and solve for p. For calibration, hold observed p fixed, recover relative demand weights from conditional shares for each candidate slope, then solve for θ. The benchmark normalization eliminates the demand intercepts from the search.

In the pilot θ contains three costs and one slope. Three price conditions have Jacobian rank three. Add the first product's observed proportional margin, 1 − c₁/p₁, and rank rises to four in all four examples. The recovered costs agree within 1.2e−8. This is local identification with known debt, scale and outside law. Unknown participation, additional nest parameters or unobserved constraints can require other data.

Keep three separate operations in the design.

1. Report realized margins from solved prices and known costs.
2. Infer costs at observed prices. Use the linear ownership-weighted demand Jacobian solve where valid. Under limited liability a cost change moves solvency, so allow a joint nonlinear solve.
3. Estimate structural parameters from observed moments. Declare the unknowns, normalizations, observed cells, moment units, weighting and bounds. Use exact equations for exactly identified data and constrained weighted minimum distance for noisy or surplus moments. Preserve each existing estimator's weighting when comparing results. Report rank, conditioning, multiple starts, residuals and infeasible observations. Never silently resolve underidentification by using starting values.

A simulation combination can ship with supplied parameters even when no calibration is identified. Track these capabilities separately.

## Target S4 design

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
2. **Promote the experimental S4 boundary if warranted.** In a short-lived antitrust branch, prototype component dispatch and a solver for supplied parameters. Put financial adapters in financial. Verify that adding a third demand or a second financing rule only changes its own component, registration and tests. Compare the number of handwritten derivatives, methods, files touched and independent economic assumptions with the current implementation.
3. **Stress calibration.** Add missing, noisy and redundant margins, unknown outside share, a second market sharing debt and an intentionally unidentified example. Compare recovered parameters and predictions separately. Test a fixed outside-utility benchmark and a change in units. Distinguish an unsupported estimator from a failed equilibrium.
4. **Reconstruct the current catalog in parallel.** Inventory supportedModels(), legacy classes and conversions in both directions. Maintain one row per current model and columns for specification, calibration, simulation, welfare, diagnostics, comparison, sequential changes, saved fits and conversions. Mark each as reproduced, intentionally unsupported with reason, or unresolved. Require a fixture and independent economic check for each claim.
5. **Test hard cases before replacement.** Cover input rates, nests and fixed BLP draws in antitrust, quotas and tariffs in trade, follower responses and deviations in coordination, clearing and bargaining in vertical, and auctions, shared default and bank liquidity in financial. Verify the existing antitrustBayes and competitiontoolbox consumers. Preserve the independent [RTMB checks](../../ci/rtmb/README.md), including feasible portfolio deviations and moving default boundaries.
6. **Decide whether to migrate.** Require numerical parity or a documented economic correction, independent review, saved-object compatibility and a rollback path for each family. Compare full fitting and simulation runs with current code, including construction, memory, repeated solves, large portfolios and parallel workers. Measure marginal implementation effort by independently adding a previously withheld combination. Keep analytical shortcuts only where the evidence justifies their maintenance cost.

### Numerical safeguards

Reuse a recorded function only while all captured data and control paths remain valid. Pass varying prices, costs and slopes as differentiable inputs. Rebuild after changes in product sets, ownership, captured parameters, integration rules or regimes. Do not serialize live tapes or share them across workers. Test cold and reused evaluations separately.

For the next pilot require maximum absolute price and quantity error below 1e−6 in fixture units, scaled stationarity residuals below 1e−7 and no profitable tested unilateral deviation beyond numerical tolerance. Check own-action curvature and refine quadrature independently. Use feasible one-sided or joint deviations at constraints. Record failures, branch switches and competing roots. A binding product can affect every sibling's condition. Its observed sales alone do not identify its cost.

### Scope of the decision

The S4 experiment establishes reuse for a demand system that shares Logit's shock structure. The next test should change that structure or introduce a constraint before moving code into production packages.
