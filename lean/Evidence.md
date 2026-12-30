# Checking a reported result

Start with the economic claim in the first column. The notes state the
assumptions and derive the result. The next columns point to a representative
theorem, the relevant package code, an independent numerical check and an
example. The [proof guide](README.md) groups the same 33 economic results
and four statistical derivations. The [audit](Audit.lean) also covers
intermediate lemmas and special cases.

For instance, to check whether joint cost savings restore prices, follow
**Compensating cost reductions** below. The theorem establishes stationarity.
The R example applies the unrounded savings, solves again and checks local
profit curvature. Neither calculation establishes a unique equilibrium.

## antitrust

| Derivation | Lean theorem | Implementation | Check | Example |
|---|---|---|---|---|
| [Multiproduct Bertrand](Demand.md#multiproduct-bertrand) | [`portfolio_markups`](Ioverse/Demand.lean#L73) | [Portfolio markup](https://github.com/oligopod/antitrust/blob/bd9397cafdcda9a10615737699e213ffeaddde50/R/MarginsMethods.R#L65) | [Script](../ci/check-demand-math.R) | [Workflow](https://github.com/oligopod/antitrust/blob/bd9397cafdcda9a10615737699e213ffeaddde50/vignettes/Workflow.Rmd) |
| [Multiproduct Cournot](Markets.md#multiproduct-cournot) | [`cournot_portfolio_deviation`](Ioverse/Cournot.lean#L19) | [Inverse demand](https://github.com/oligopod/antitrust/blob/bd9397cafdcda9a10615737699e213ffeaddde50/R/MarginsMethods.R#L167) | [Script](../ci/check-market-proofs.R) | [Models](https://github.com/oligopod/antitrust/blob/bd9397cafdcda9a10615737699e213ffeaddde50/vignettes/Models.Rmd) |
| [Consumer welfare](Markets.md#welfare-and-changes-in-product-quality) | [`welfare_baseline`](Ioverse/Welfare.lean#L53) | [Starting utility](https://github.com/oligopod/antitrust/blob/bd9397cafdcda9a10615737699e213ffeaddde50/R/CVMethods.R#L156) | [Script](../ci/check-market-proofs.R) | [Workflow](https://github.com/oligopod/antitrust/blob/bd9397cafdcda9a10615737699e213ffeaddde50/vignettes/Workflow.Rmd) |
| [Quantity leadership](README.md#stackelberg-quantity-competition) | [`constrained_adjoint`](Ioverse/Stackelberg.lean#L32) | [Joint response](https://github.com/oligopod/antitrust/blob/bd9397cafdcda9a10615737699e213ffeaddde50/R/QuantitySolver.R#L4) | [Script](../ci/check-stackelberg.R) | [Worked calculation](README.md#why-a-binding-plant-can-still-matter) |
| [Linear Stackelberg](README.md#stackelberg-quantity-competition) | [`linear_followers`](Ioverse/Stackelberg.lean#L82) | [Plant solver](https://github.com/oligopod/antitrust/blob/bd9397cafdcda9a10615737699e213ffeaddde50/R/QuantitySolver.R#L59) | [Script](../ci/check-stackelberg.R) | [Worked calculation](README.md#why-a-binding-plant-can-still-matter) |
| [Second-score auctions](Demand.md#second-score-auctions) | [`second_score_logit`](Ioverse/Auction.lean#L38) | [Logit rent](https://github.com/oligopod/antitrust/blob/bd9397cafdcda9a10615737699e213ffeaddde50/R/MarginsMethods.R#L545) | [Package test](https://github.com/oligopod/antitrust/blob/bd9397cafdcda9a10615737699e213ffeaddde50/tests/testthat/test-auction-price-identities.R) | [Models](https://github.com/oligopod/antitrust/blob/bd9397cafdcda9a10615737699e213ffeaddde50/vignettes/Models.Rmd) |
| [Product removal](Demand.md#product-removal) | [`iia_removal`](Ioverse/Auction.lean#L10) | [Active shares](https://github.com/oligopod/antitrust/blob/bd9397cafdcda9a10615737699e213ffeaddde50/R/OutputMethods.R#L382) | [Script](../ci/check-horizontal-examples.R) | [Worked calculation](Demand.md#product-removal) |
| [Nested Logit substitution](Systems.md#nested-logit) | [`nested_within_response`](Ioverse/Nested.lean#L10) | [Own and cross effects](https://github.com/oligopod/antitrust/blob/bd9397cafdcda9a10615737699e213ffeaddde50/R/ElastMethods.R#L327) | [Script](../ci/check-extra-math.R) | [Linked markets](https://github.com/oligopod/vertical/blob/f0bf7186323be4863d56f56a83265d1da750d4c6/vignettes/linked-supply-chain-merger.Rmd) |
| [Nested Logit calibration](Systems.md#nested-logit) | [`nested_scale_from_elasticity`](Ioverse/Nested.lean#L59) | [Nest parameter](https://github.com/oligopod/antitrust/blob/bd9397cafdcda9a10615737699e213ffeaddde50/R/ParamsMethods.R#L1327) | [Package test](https://github.com/oligopod/antitrust/blob/bd9397cafdcda9a10615737699e213ffeaddde50/tests/testthat/test-nested-logit-calibration.R) | [Models](https://github.com/oligopod/antitrust/blob/bd9397cafdcda9a10615737699e213ffeaddde50/vignettes/Models.Rmd) |
| [AIDS restrictions](Systems.md#budget-share-and-linear-systems) | [`aids_slutsky_symmetry`](Ioverse/Systems.lean#L71) | [General slopes](https://github.com/oligopod/antitrust/blob/bd9397cafdcda9a10615737699e213ffeaddde50/R/ParamsMethods.R#L938) | [Script](../ci/check-horizontal-examples.R) | [Worked calculation](Systems.md#what-does-a-diversion-restriction-change) |
| [PCAIDS calibration](Systems.md#budget-share-and-linear-systems) | [`pcaids_anchor`](Ioverse/Systems.lean#L106) | [Reference elasticity](https://github.com/oligopod/antitrust/blob/bd9397cafdcda9a10615737699e213ffeaddde50/R/ParamsMethods.R#L1034) | [Script](../ci/check-extra-math.R) | [pancakeSyrup](https://github.com/oligopod/antitrust/blob/bd9397cafdcda9a10615737699e213ffeaddde50/man/pancakeSyrup.Rd) |
| [Pricing pressure](Screens.md#pressure-and-compensating-costs) | [`screen_gradient`](Ioverse/Screens.lean#L11) | [Fitted pressure](https://github.com/oligopod/antitrust/blob/bd9397cafdcda9a10615737699e213ffeaddde50/R/UPPMethods.R#L56) | [Package test](https://github.com/oligopod/antitrust/blob/bd9397cafdcda9a10615737699e213ffeaddde50/tests/testthat/test-screening-and-auction-regressions.R#L1-L31) | [jetBlueSpirit](https://github.com/oligopod/antitrust/blob/bd9397cafdcda9a10615737699e213ffeaddde50/man/jetBlueSpirit.Rd) |
| [Compensating cost reductions](Screens.md#pressure-and-compensating-costs) | [`cmcr_system`](Ioverse/Screens.lean#L40) | [Fitted savings](https://github.com/oligopod/antitrust/blob/bd9397cafdcda9a10615737699e213ffeaddde50/R/CMCRMethods.R#L65) | [Script](../ci/check-horizontal-examples.R) | [Workflow](https://github.com/oligopod/antitrust/blob/bd9397cafdcda9a10615737699e213ffeaddde50/vignettes/Workflow.Rmd) |
| [Partial ownership](Screens.md#ownership-and-concentration) | [`mhhi_decomposition`](Ioverse/Screens.lean#L125) | [Control weights](https://github.com/oligopod/antitrust/blob/bd9397cafdcda9a10615737699e213ffeaddde50/R/HHIFunctions.R#L69) | [Script](../ci/check-extra-math.R) | [HHI-Functions](https://github.com/oligopod/antitrust/blob/bd9397cafdcda9a10615737699e213ffeaddde50/man/HHI-Functions.Rd) |

## vertical

| Derivation | Lean theorem | Implementation | Check | Example |
|---|---|---|---|---|
| [Vertical integration](Network.md#what-a-retailer-gains-from-integration) | [`vertical_incentive`](Ioverse/Pricing.lean#L71) | [Retail incentive](https://github.com/oligopod/vertical/blob/f0bf7186323be4863d56f56a83265d1da750d4c6/R/VerticalEquations.R#L82) | [Package test](https://github.com/oligopod/vertical/blob/f0bf7186323be4863d56f56a83265d1da750d4c6/tests/testthat/test-retailer-objective.R#L36-L65) | [divestitures](https://github.com/oligopod/vertical/blob/f0bf7186323be4863d56f56a83265d1da750d4c6/vignettes/divestitures.Rmd) |
| [Bargaining](Demand.md#vertical-bargaining) | [`vertical_stationarity`](Ioverse/Vertical.lean#L67) | [Contract residual](https://github.com/oligopod/vertical/blob/f0bf7186323be4863d56f56a83265d1da750d4c6/R/VerticalEquations.R#L82) | [Package test](https://github.com/oligopod/vertical/blob/f0bf7186323be4863d56f56a83265d1da750d4c6/tests/testthat/test-independent-bargaining.R) | [linked supply chain merger](https://github.com/oligopod/vertical/blob/f0bf7186323be4863d56f56a83265d1da750d4c6/vignettes/linked-supply-chain-merger.Rmd) |
| [Flow responses](Network.md#from-final-sales-to-shipments) | [`network_balance_deviation`](Ioverse/Network.lean#L22) | [Shipment changes](https://github.com/oligopod/vertical/blob/f0bf7186323be4863d56f56a83265d1da750d4c6/R/SupplyChainPricing.R#L354) | [Script](../ci/check-network-math.R) | [Worked calculation](Network.md#rerouting-a-purchase) |
| [Portfolio profits](Network.md#from-invoices-to-a-portfolio-incentive) | [`network_profit_deviation`](Ioverse/Network.lean#L81) | [Firm earnings](https://github.com/oligopod/vertical/blob/f0bf7186323be4863d56f56a83265d1da750d4c6/R/SupplyChainPricing.R#L390) | [Script](../ci/check-network-math.R) | [production network](https://github.com/oligopod/vertical/blob/f0bf7186323be4863d56f56a83265d1da750d4c6/vignettes/production-network.Rmd) |
| [Acyclic production](Network.md#when-recursion-suffices) | [`dag_clearing_iff`](Ioverse/Network.lean#L143) | [Reverse order](https://github.com/oligopod/vertical/blob/f0bf7186323be4863d56f56a83265d1da750d4c6/R/SupplyChainPricing.R#L370) | [Script](../ci/check-network-math.R) | [Worked calculation](Network.md#rerouting-a-purchase) |
| [Circular production](Markets.md#productive-circular-blocks) | [`productive_clearing`](Ioverse/Productivity.lean#L86) | [Block solver](https://github.com/oligopod/vertical/blob/f0bf7186323be4863d56f56a83265d1da750d4c6/R/CircularFlows.R#L28) | [Script](../ci/check-network-examples.R) | [Worked calculation](Markets.md#how-sensitive-is-output-near-the-boundary) |

## coordination

| Derivation | Lean theorem | Implementation | Check | Example |
|---|---|---|---|---|
| [Grim trigger](Coordination.md#grim-trigger-and-price-leadership) | [`grim_critical`](Ioverse/Coordination.lean#L50) | [Discounting](https://github.com/oligopod/coordination/blob/c891f463874aa6a95c0e38e962a953b7dbc31fed/R/GrimTriggerMethods.R#L221) | [Script](../ci/check-coordination-math.R) | [grim trigger](https://github.com/oligopod/coordination/blob/c891f463874aa6a95c0e38e962a953b7dbc31fed/vignettes/grim-trigger.Rmd) |
| [Portfolio incentives](Coordination.md#grim-trigger-and-price-leadership) | [`grim_firm_critical`](Ioverse/Coordination.lean#L77) | [Included products](https://github.com/oligopod/coordination/blob/c891f463874aa6a95c0e38e962a953b7dbc31fed/R/GrimTriggerMethods.R#L150) | [Script](../ci/check-coordination-math.R) | [grim trigger](https://github.com/oligopod/coordination/blob/c891f463874aa6a95c0e38e962a953b7dbc31fed/vignettes/grim-trigger.Rmd) |
| [Price leadership](Coordination.md#grim-trigger-and-price-leadership) | [`leadership_slack`](Ioverse/Coordination.lean#L28) | [Incentive slack](https://github.com/oligopod/coordination/blob/c891f463874aa6a95c0e38e962a953b7dbc31fed/R/LeadershipGame.R#L116) | [Package test](https://github.com/oligopod/coordination/blob/c891f463874aa6a95c0e38e962a953b7dbc31fed/tests/testthat/test-price-leadership-invariants.R) | [price leadership](https://github.com/oligopod/coordination/blob/c891f463874aa6a95c0e38e962a953b7dbc31fed/vignettes/price-leadership.Rmd) |
| [Core and fringe](Coordination.md#price-responses-and-core-fringe-markups) | [`core_ces_cournot`](Ioverse/Coordination.lean#L134) | [Role markups](https://github.com/oligopod/coordination/blob/c891f463874aa6a95c0e38e962a953b7dbc31fed/R/CoreFringe.R#L79-L120) | [Script](../ci/check-coordination-math.R) | [role games](https://github.com/oligopod/coordination/blob/c891f463874aa6a95c0e38e962a953b7dbc31fed/vignettes/role-games.Rmd) |
| [Conduct comparison](Coordination.md#when-is-the-cournot-markup-higher) | [`core_logit_order`](Ioverse/Coordination.lean#L143) | [Common slope](https://github.com/oligopod/coordination/blob/c891f463874aa6a95c0e38e962a953b7dbc31fed/R/CoreFringe.R#L79) | [Script](../ci/check-network-examples.R) | [Worked calculation](Coordination.md#when-is-the-cournot-markup-higher) |

## trade

| Derivation | Lean theorem | Implementation | Check | Example |
|---|---|---|---|---|
| [Tariff accounts](QuotaIndex.md#what-the-seller-retains) | [`tariff_accounting`](Ioverse/Pricing.lean#L111) | [Retained revenue](https://github.com/oligopod/trade/blob/aa37860decd63c4d97e19adcc2151371bbf1c6dd/R/TariffAccounting.R#L3) | [Script](../ci/check-comparison.R) | [Reference](https://github.com/oligopod/trade/blob/aa37860decd63c4d97e19adcc2151371bbf1c6dd/vignettes/Reference.Rmd) |
| [Binding quotas](QuotaIndex.md#the-value-of-one-more-unit) | [`quota_match`](Ioverse/QuotaIndex.lean#L32) | [Binding quantity](https://github.com/oligopod/trade/blob/aa37860decd63c4d97e19adcc2151371bbf1c6dd/R/TradeArchitecture.R#L356) | [Script](../ci/check-extra-math.R) | [quotas](https://github.com/oligopod/trade/blob/aa37860decd63c4d97e19adcc2151371bbf1c6dd/vignettes/quotas.Rmd) |
| [Price indices](QuotaIndex.md#price-indices) | [`paasche_laspeyres`](Ioverse/QuotaIndex.lean#L106) | [Basket weights](https://github.com/oligopod/antitrust/blob/bd9397cafdcda9a10615737699e213ffeaddde50/R/PriceDeltaMethods.R#L70) | [Script](../ci/check-extra-math.R) | [Linked markets](https://github.com/oligopod/vertical/blob/f0bf7186323be4863d56f56a83265d1da750d4c6/vignettes/linked-supply-chain-merger.Rmd) |

## financial

| Derivation | Lean theorem | Implementation | Check | Example |
|---|---|---|---|---|
| [Solvency and shares](Finance.md#how-debt-changes-measured-shares) | [`solvent_share`](Ioverse/Finance.lean#L9) | [Conditional moments](https://github.com/oligopod/financial/blob/599d4ec0e38b3c89995d248920ca59b849ea1797/R/DebtEquilibrium.R#L49) | [Package test](https://github.com/oligopod/financial/blob/599d4ec0e38b3c89995d248920ca59b849ea1797/tests/testthat/test-debt-numerics.R) | [debt default merger](https://github.com/oligopod/financial/blob/599d4ec0e38b3c89995d248920ca59b849ea1797/vignettes/debt-default-merger.Rmd) |
| [Debt selection](Finance.md#how-debt-changes-measured-shares) | [`debt_truncation`](Ioverse/Finance.lean#L122) | [Cutoff](https://github.com/oligopod/financial/blob/599d4ec0e38b3c89995d248920ca59b849ea1797/R/DebtEquilibrium.R#L49) | [Script](../ci/check-inference-examples.R) | [Worked calculation](Finance.md#a-higher-payment-at-fixed-prices-and-after-repricing) |
| [Liquidity pooling](Finance.md#when-pooling-saves-money) | [`expected_pooling_bound`](Ioverse/Finance.lean#L106) | [Funding shortfall](https://github.com/oligopod/financial/blob/599d4ec0e38b3c89995d248920ca59b849ea1797/R/BankRateGame.R#L91) | [Script](../ci/check-finance-math.R) | [bank liquidity merger](https://github.com/oligopod/financial/blob/599d4ec0e38b3c89995d248920ca59b849ea1797/vignettes/bank-liquidity-merger.Rmd) |
| [Bank pricing](Decisions.md#bank-rate-game) | [`bank_interior_spreads`](Ioverse/Decisions.lean#L91) | [Owner gradient](https://github.com/oligopod/financial/blob/599d4ec0e38b3c89995d248920ca59b849ea1797/R/BankRateGame.R#L135) | [Package test](https://github.com/oligopod/financial/blob/599d4ec0e38b3c89995d248920ca59b849ea1797/tests/testthat/test-bank-blocksolve.R) | [bank liquidity merger](https://github.com/oligopod/financial/blob/599d4ec0e38b3c89995d248920ca59b849ea1797/vignettes/bank-liquidity-merger.Rmd) |

## antitrustBayes

| Derivation | Lean theorem | Implementation | Check | Example |
|---|---|---|---|---|
| [Merger decisions](Decisions.md#decisions-and-regret) | [`challenge_bayes_cutoff`](Ioverse/Decisions.lean#L111) | [Loss rule](https://github.com/oligopod/antitrustBayes/blob/f370656510d6305b2fc6fdefb309a99c5bb4e75c/R/decisions.R#L16) | [Script](../ci/check-extra-math.R) | [Worked calculation](Decisions.md#worked-example-from-shares-to-a-decision) |
| [Variance decomposition](Bayes.md#total-scale-and-variance-fraction) | [`bayes_scale_jacobian`](Ioverse/Bayes.lean#L24) | [Stan adjustment](https://github.com/oligopod/antitrustBayes/blob/f370656510d6305b2fc6fdefb309a99c5bb4e75c/inst/stan/logit_supply.stan#L994) | [Script](../ci/check-bayes-math.R) | [Worked calculation](Bayes.md#worked-example-with-two-candidate-slopes) |
| [Share and margin transformations](Bayes.md#relative-shares-and-observed-margins) | [`bayes_ilr_jacobian`](Ioverse/Bayes.lean#L72) | [Response data](https://github.com/oligopod/antitrustBayes/blob/f370656510d6305b2fc6fdefb309a99c5bb4e75c/R/stan_data.R#L30) | [Script](../ci/check-bayes-math.R) | [Worked calculation](Bayes.md#worked-example-with-two-candidate-slopes) |
| [Measurement error](Bayes.md#conditional-gaussian-likelihood) | [`bayes_measurement_conditioning`](Ioverse/Bayes.lean#L36) | [Conditional shift](https://github.com/oligopod/antitrustBayes/blob/f370656510d6305b2fc6fdefb309a99c5bb4e75c/R/latent_quality_simulation.R#L1133) | [Script](../ci/check-bayes-math.R) | [Prior sensitivity](https://github.com/oligopod/antitrustBayes/blob/f370656510d6305b2fc6fdefb309a99c5bb4e75c/doc/validation/measurement_prior_sensitivity_20261215.md) |
| [Centered latent quality](Decisions.md#collapsing-a-quality-block) | [`quality_block_collapse`](Ioverse/Decisions.lean#L53) | [Stan quadratic](https://github.com/oligopod/antitrustBayes/blob/f370656510d6305b2fc6fdefb309a99c5bb4e75c/inst/stan/logit_supply.stan#L239) | [Script](../ci/check-extra-math.R) | [Worked calculation](Decisions.md#worked-example-from-shares-to-a-decision) |

## competitiontoolbox

The interface delegates the economic calculations to the packages above.
Use the [GUI-to-R guide](https://github.com/oligopod/competitiontoolbox/blob/35570dba156ddead2af55a227d7506221b89a74a/vignettes/gui-to-r-merger.Rmd)
to reproduce the selected scenario. The [interaction tests](https://github.com/oligopod/competitiontoolbox/blob/35570dba156ddead2af55a227d7506221b89a74a/tests/testthat/test-app-interactions.R)
replay displayed scripts in clean R sessions. For an exhibit, also compare
the displayed units, selected products and rounded values with the R output.

## Reproduction

Run `bash check.sh` in `lean/` with the [pinned toolchain](lean-toolchain).
Run the linked **script** from the repository root with the relevant
packages installed, for example `Rscript --vanilla ci/check-horizontal-examples.R`.
A **package test** runs inside its own package's test suite. Worked guides
include the R code or point to the corresponding script. The fitted
measurement-error study uses saved results. The other Bayesian checks linked
here use deterministic inputs and require no sampler.

The source links identify specific revisions. For an application, record
the installed revisions, data, assumptions, units, ownership and baseline.
Compare fitted moments with observations and retain convergence diagnostics
for each scenario. The numerical examples check representative inputs.
Their tolerances and conclusions apply to those examples.
