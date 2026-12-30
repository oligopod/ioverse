# Checking a reported result

Start with the economic claim in the first column. The notes state the
assumptions and derive the result. The next columns point to a representative
theorem, the relevant package code, an independent numerical check and an
example. The [proof guide](README.md) groups the same 43 economic results
and four statistical derivations. The [audit](Audit.lean) also covers
intermediate lemmas and special cases. Package examples open the current
documentation. Links to implementation code identify the revision checked.

For instance, to check whether joint cost savings restore prices, follow
**Compensating cost reductions** below. The theorem establishes stationarity.
The R example applies the unrounded savings, solves again and checks local
profit curvature. Neither calculation establishes a unique equilibrium.

## antitrust

| Derivation | Lean theorem | Implementation | Check | Example |
|---|---|---|---|---|
| [Multiproduct Bertrand](Demand.md#multiproduct-bertrand) | [`portfolio_markups`](Ioverse/Demand.lean#L73) | [Portfolio markup](https://github.com/oligopod/antitrust/blob/bd9397cafdcda9a10615737699e213ffeaddde50/R/MarginsMethods.R#L65) | [Script](../ci/check-demand-math.R) | [Workflow](https://oligopod.github.io/antitrust/articles/Workflow.html) |
| [Multiproduct Cournot](Markets.md#multiproduct-cournot) | [`cournot_portfolio_deviation`](Ioverse/Cournot.lean#L19) | [Inverse demand](https://github.com/oligopod/antitrust/blob/bd9397cafdcda9a10615737699e213ffeaddde50/R/MarginsMethods.R#L167) | [Script](../ci/check-market-proofs.R) | [Models](https://oligopod.github.io/antitrust/articles/Models.html) |
| [Consumer welfare](Markets.md#welfare-and-changes-in-product-quality) | [`welfare_baseline`](Ioverse/Welfare.lean#L53) | [Starting utility](https://github.com/oligopod/antitrust/blob/bd9397cafdcda9a10615737699e213ffeaddde50/R/CVMethods.R#L156) | [Script](../ci/check-market-proofs.R) | [Workflow](https://oligopod.github.io/antitrust/articles/Workflow.html) |
| [Quantity leadership](Stackelberg.md) | [`constrained_adjoint`](Ioverse/Stackelberg.lean#L32) | [Joint response](https://github.com/oligopod/antitrust/blob/bd9397cafdcda9a10615737699e213ffeaddde50/R/QuantitySolver.R#L4) | [Script](../ci/check-stackelberg.R) | [Worked calculation](Stackelberg.md#why-a-binding-plant-can-still-matter) |
| [Linear Stackelberg](Stackelberg.md) | [`linear_followers`](Ioverse/Stackelberg.lean#L82) | [Plant solver](https://github.com/oligopod/antitrust/blob/bd9397cafdcda9a10615737699e213ffeaddde50/R/QuantitySolver.R#L59) | [Script](../ci/check-stackelberg.R) | [Worked calculation](Stackelberg.md#why-a-binding-plant-can-still-matter) |
| [Second-score auctions](Demand.md#second-score-auctions) | [`second_score_logit`](Ioverse/Auction.lean#L38) | [Logit rent](https://github.com/oligopod/antitrust/blob/bd9397cafdcda9a10615737699e213ffeaddde50/R/MarginsMethods.R#L545) | [Package test](https://github.com/oligopod/antitrust/blob/bd9397cafdcda9a10615737699e213ffeaddde50/tests/testthat/test-auction-price-identities.R) | [Models](https://oligopod.github.io/antitrust/articles/Models.html) |
| [Product removal](Demand.md#product-removal) | [`iia_removal`](Ioverse/Auction.lean#L10) | [Active shares](https://github.com/oligopod/antitrust/blob/bd9397cafdcda9a10615737699e213ffeaddde50/R/OutputMethods.R#L382) | [Script](../ci/check-horizontal-examples.R) | [Worked calculation](Demand.md#product-removal) |
| [Nested Logit substitution](Systems.md#nested-logit) | [`nested_within_response`](Ioverse/Nested.lean#L10) | [Own and cross effects](https://github.com/oligopod/antitrust/blob/bd9397cafdcda9a10615737699e213ffeaddde50/R/ElastMethods.R#L327) | [Script](../ci/check-extra-math.R) | [Linked markets](https://oligopod.github.io/vertical/articles/linked-supply-chain-merger.html) |
| [Nested Logit calibration](Systems.md#nested-logit) | [`nested_scale_from_elasticity`](Ioverse/Nested.lean#L59) | [Nest parameter](https://github.com/oligopod/antitrust/blob/bd9397cafdcda9a10615737699e213ffeaddde50/R/ParamsMethods.R#L1327) | [Package test](https://github.com/oligopod/antitrust/blob/bd9397cafdcda9a10615737699e213ffeaddde50/tests/testthat/test-nested-logit-calibration.R) | [Models](https://oligopod.github.io/antitrust/articles/Models.html) |
| [AIDS restrictions](Systems.md#budget-share-and-linear-systems) | [`aids_slutsky_symmetry`](Ioverse/Systems.lean#L71) | [General slopes](https://github.com/oligopod/antitrust/blob/bd9397cafdcda9a10615737699e213ffeaddde50/R/ParamsMethods.R#L938) | [Script](../ci/check-horizontal-examples.R) | [Worked calculation](Systems.md#what-does-a-diversion-restriction-change) |
| [PCAIDS calibration](Systems.md#budget-share-and-linear-systems) | [`pcaids_anchor`](Ioverse/Systems.lean#L106) | [Reference elasticity](https://github.com/oligopod/antitrust/blob/bd9397cafdcda9a10615737699e213ffeaddde50/R/ParamsMethods.R#L1034) | [Script](../ci/check-extra-math.R) | [pancakeSyrup](https://oligopod.github.io/antitrust/reference/pancakeSyrup.html) |
| [Pricing pressure](Screens.md#pressure-and-compensating-costs) | [`screen_gradient`](Ioverse/Screens.lean#L11) | [Fitted pressure](https://github.com/oligopod/antitrust/blob/bd9397cafdcda9a10615737699e213ffeaddde50/R/UPPMethods.R#L56) | [Package test](https://github.com/oligopod/antitrust/blob/bd9397cafdcda9a10615737699e213ffeaddde50/tests/testthat/test-screening-and-auction-regressions.R#L1-L31) | [jetBlueSpirit](https://oligopod.github.io/antitrust/reference/jetBlueSpirit.html) |
| [Compensating cost reductions](Screens.md#pressure-and-compensating-costs) | [`cmcr_system`](Ioverse/Screens.lean#L40) | [Fitted savings](https://github.com/oligopod/antitrust/blob/bd9397cafdcda9a10615737699e213ffeaddde50/R/CMCRMethods.R#L65) | [Script](../ci/check-horizontal-examples.R) | [Workflow](https://oligopod.github.io/antitrust/articles/Workflow.html) |
| [Partial ownership](Screens.md#ownership-and-concentration) | [`mhhi_decomposition`](Ioverse/Screens.lean#L125) | [Control weights](https://github.com/oligopod/antitrust/blob/bd9397cafdcda9a10615737699e213ffeaddde50/R/HHIFunctions.R#L69) | [Script](../ci/check-extra-math.R) | [HHI-Functions](https://oligopod.github.io/antitrust/reference/HHI-Functions.html) |

## vertical

| Derivation | Lean theorem | Implementation | Check | Example |
|---|---|---|---|---|
| [Vertical integration](Network.md#what-a-retailer-gains-from-integration) | [`vertical_incentive`](Ioverse/Pricing.lean#L71) | [Retail incentive](https://github.com/oligopod/vertical/blob/f0bf7186323be4863d56f56a83265d1da750d4c6/R/VerticalEquations.R#L82) | [Package test](https://github.com/oligopod/vertical/blob/f0bf7186323be4863d56f56a83265d1da750d4c6/tests/testthat/test-retailer-objective.R#L36-L65) | [divestitures](https://oligopod.github.io/vertical/articles/divestitures.html) |
| [Bargaining](Demand.md#vertical-bargaining) | [`vertical_stationarity`](Ioverse/Vertical.lean#L67) | [Contract residual](https://github.com/oligopod/vertical/blob/f0bf7186323be4863d56f56a83265d1da750d4c6/R/VerticalEquations.R#L82) | [Package test](https://github.com/oligopod/vertical/blob/f0bf7186323be4863d56f56a83265d1da750d4c6/tests/testthat/test-independent-bargaining.R) | [linked supply chain merger](https://oligopod.github.io/vertical/articles/linked-supply-chain-merger.html) |
| [Flow responses](Network.md#from-final-sales-to-shipments) | [`network_balance_deviation`](Ioverse/Network.lean#L22) | [Shipment changes](https://github.com/oligopod/vertical/blob/f0bf7186323be4863d56f56a83265d1da750d4c6/R/SupplyChainPricing.R#L354) | [Script](../ci/check-network-math.R) | [Worked calculation](Network.md#rerouting-a-purchase) |
| [Portfolio profits](Network.md#from-invoices-to-a-portfolio-incentive) | [`network_profit_deviation`](Ioverse/Network.lean#L81) | [Firm earnings](https://github.com/oligopod/vertical/blob/f0bf7186323be4863d56f56a83265d1da750d4c6/R/SupplyChainPricing.R#L390) | [Script](../ci/check-network-math.R) | [production network](https://oligopod.github.io/vertical/articles/production-network.html) |
| [Acyclic production](Network.md#when-recursion-suffices) | [`dag_clearing_iff`](Ioverse/Network.lean#L143) | [Reverse order](https://github.com/oligopod/vertical/blob/f0bf7186323be4863d56f56a83265d1da750d4c6/R/SupplyChainPricing.R#L370) | [Script](../ci/check-network-math.R) | [Worked calculation](Network.md#rerouting-a-purchase) |
| [Circular production](Markets.md#productive-circular-blocks) | [`productive_clearing`](Ioverse/Productivity.lean#L86) | [Block solver](https://github.com/oligopod/vertical/blob/f0bf7186323be4863d56f56a83265d1da750d4c6/R/CircularFlows.R#L28) | [Script](../ci/check-network-examples.R) | [Worked calculation](Markets.md#how-sensitive-is-output-near-the-boundary) |
| [Monopolistic competition](Armington.md#monopolistic-competition-in-a-network) | [`moncom_ces_optimum`](Ioverse/Moncom.lean#L74) | [Perceived slope](https://github.com/oligopod/vertical/blob/c0b894e5d7d15ac91f1f79960c2a740a8288ec09/R/SupplyChainPricing.R#L492) | [Script](../ci/check-armington.R) | [Section 232](https://oligopod.github.io/vertical/articles/section232-industries.html) |

## coordination

| Derivation | Lean theorem | Implementation | Check | Example |
|---|---|---|---|---|
| [Grim trigger](Coordination.md#grim-trigger-and-price-leadership) | [`grim_critical`](Ioverse/Coordination.lean#L50) | [Discounting](https://github.com/oligopod/coordination/blob/c891f463874aa6a95c0e38e962a953b7dbc31fed/R/GrimTriggerMethods.R#L221) | [Script](../ci/check-coordination-math.R) | [grim trigger](https://oligopod.github.io/coordination/articles/grim-trigger.html) |
| [Portfolio incentives](Coordination.md#grim-trigger-and-price-leadership) | [`grim_firm_critical`](Ioverse/Coordination.lean#L77) | [Included products](https://github.com/oligopod/coordination/blob/c891f463874aa6a95c0e38e962a953b7dbc31fed/R/GrimTriggerMethods.R#L150) | [Script](../ci/check-coordination-math.R) | [grim trigger](https://oligopod.github.io/coordination/articles/grim-trigger.html) |
| [Price leadership](Coordination.md#grim-trigger-and-price-leadership) | [`leadership_slack`](Ioverse/Coordination.lean#L28) | [Incentive slack](https://github.com/oligopod/coordination/blob/c891f463874aa6a95c0e38e962a953b7dbc31fed/R/LeadershipGame.R#L116) | [Package test](https://github.com/oligopod/coordination/blob/c891f463874aa6a95c0e38e962a953b7dbc31fed/tests/testthat/test-price-leadership-invariants.R) | [price leadership](https://oligopod.github.io/coordination/articles/price-leadership.html) |
| [Core and fringe](Coordination.md#price-responses-and-core-fringe-markups) | [`core_ces_cournot`](Ioverse/Coordination.lean#L134) | [Role markups](https://github.com/oligopod/coordination/blob/c891f463874aa6a95c0e38e962a953b7dbc31fed/R/CoreFringe.R#L79-L120) | [Script](../ci/check-coordination-math.R) | [role games](https://oligopod.github.io/coordination/articles/role-games.html) |
| [Conduct comparison](Coordination.md#when-is-the-cournot-markup-higher) | [`core_logit_order`](Ioverse/Coordination.lean#L143) | [Common slope](https://github.com/oligopod/coordination/blob/c891f463874aa6a95c0e38e962a953b7dbc31fed/R/CoreFringe.R#L79) | [Script](../ci/check-network-examples.R) | [Worked calculation](Coordination.md#when-is-the-cournot-markup-higher) |

## trade

| Derivation | Lean theorem | Implementation | Check | Example |
|---|---|---|---|---|
| [Tariff accounts](QuotaIndex.md#what-the-seller-retains) | [`tariff_accounting`](Ioverse/Pricing.lean#L111) | [Retained revenue](https://github.com/oligopod/trade/blob/aa37860decd63c4d97e19adcc2151371bbf1c6dd/R/TariffAccounting.R#L3) | [Script](../ci/check-comparison.R) | [Reference](https://oligopod.github.io/trade/articles/Reference.html) |
| [Binding quotas](QuotaIndex.md#the-value-of-one-more-unit) | [`quota_match`](Ioverse/QuotaIndex.lean#L32) | [Binding quantity](https://github.com/oligopod/trade/blob/aa37860decd63c4d97e19adcc2151371bbf1c6dd/R/TradeArchitecture.R#L356) | [Script](../ci/check-extra-math.R) | [quotas](https://oligopod.github.io/trade/articles/quotas.html) |
| [Price indices](QuotaIndex.md#price-indices) | [`paasche_laspeyres`](Ioverse/QuotaIndex.lean#L106) | [Basket weights](https://github.com/oligopod/antitrust/blob/bd9397cafdcda9a10615737699e213ffeaddde50/R/PriceDeltaMethods.R#L70) | [Script](../ci/check-extra-math.R) | [Linked markets](https://oligopod.github.io/vertical/articles/linked-supply-chain-merger.html) |
| [CES baseline purchases](Armington.md#which-purchases-does-a-change-of-model-preserve) | [`arm_ces_purchases`](Ioverse/Moncom.lean#L102) | [Demand coefficients](https://github.com/oligopod/trade/blob/8a36f1cafe45fc9de712709f492d651162fe835c/R/ArmingtonTransitions.R) | [Script](../ci/check-armington.R) | [Comparing models](../experiments/conversions/README.md) |
| [Competitive supply](Armington.md#prices-and-quantity-limits) | [`arm_price_rule`](Ioverse/Armington.lean#L19) | [Source prices](https://github.com/oligopod/trade/blob/dca634509e3e8f39a3ef50ec100b6370a1aed0cd/R/Armington.R#L110) | [Script](../ci/check-armington.R) | [Section 232](https://oligopod.github.io/trade/articles/section232-supply.html) |
| [Armington uniqueness](Armington.md#uniqueness-and-its-limit) | [`arm_unique`](Ioverse/Armington.lean#L151) | [Index solver](https://github.com/oligopod/trade/blob/dca634509e3e8f39a3ef50ec100b6370a1aed0cd/R/Armington.R#L119) | [Script](../ci/check-armington.R) | [Section 232](https://oligopod.github.io/trade/articles/section232-supply.html) |
| [Ownership and surplus](Armington.md#ownership-and-producer-surplus) | [`arm_surplus`](Ioverse/Armington.lean#L198) | [Producer surplus](https://github.com/oligopod/trade/blob/dca634509e3e8f39a3ef50ec100b6370a1aed0cd/R/Armington.R#L270) | [Script](../ci/check-armington.R) | [Section 232](https://oligopod.github.io/trade/articles/section232-supply.html) |
| [Flat supply](Armington.md#when-the-two-models-agree) | [`arm_moncom_equivalence`](Ioverse/Moncom.lean#L40) | [Price response](https://github.com/oligopod/trade/blob/dca634509e3e8f39a3ef50ec100b6370a1aed0cd/R/Armington.R#L112) | [Script](../ci/check-armington.R) | [Section 232](https://oligopod.github.io/trade/articles/section232-supply.html) |

## financial

| Derivation | Lean theorem | Implementation | Check | Example |
|---|---|---|---|---|
| [Solvency and shares](Finance.md#how-debt-changes-measured-shares) | [`solvent_share`](Ioverse/Finance.lean#L9) | [Conditional moments](https://github.com/oligopod/financial/blob/599d4ec0e38b3c89995d248920ca59b849ea1797/R/DebtEquilibrium.R#L49) | [Package test](https://github.com/oligopod/financial/blob/599d4ec0e38b3c89995d248920ca59b849ea1797/tests/testthat/test-debt-numerics.R) | [debt default merger](https://oligopod.github.io/financial/articles/debt-default-merger.html) |
| [Debt selection](Finance.md#how-debt-changes-measured-shares) | [`debt_truncation`](Ioverse/Finance.lean#L122) | [Cutoff](https://github.com/oligopod/financial/blob/599d4ec0e38b3c89995d248920ca59b849ea1797/R/DebtEquilibrium.R#L49) | [Script](../ci/check-inference-examples.R) | [Worked calculation](Finance.md#a-higher-payment-at-fixed-prices-and-after-repricing) |
| [Default and deviations](Debt.md#moving-default-boundaries) | [`equity_stationary`](Ioverse/Debt.lean) | [Equations](https://github.com/oligopod/financial/blob/5c9ac1db85f84d69dea0768a89ac6ad5d3f7cd6e/R/DebtSupply.R) | [Script](../ci/check-debt-games.R) | [Debt games](https://oligopod.github.io/financial/reference/debt-games.html) |
| [Debt and prices](Debt.md#price-choice) | [`debt_portfolio`](Ioverse/Debt.lean) | [Equations](https://github.com/oligopod/financial/blob/5c9ac1db85f84d69dea0768a89ac6ad5d3f7cd6e/R/DebtSupply.R) | [Script](../ci/check-debt-games.R) | [Debt games](https://oligopod.github.io/financial/reference/debt-games.html) |
| [Debt and quantities](Debt.md#quantity-choice) | [`debt_cournot`](Ioverse/Debt.lean) | [Equations](https://github.com/oligopod/financial/blob/5c9ac1db85f84d69dea0768a89ac6ad5d3f7cd6e/R/DebtSupply.R) | [Script](../ci/check-debt-games.R) | [Debt games](https://oligopod.github.io/financial/reference/debt-games.html) |
| [Debt and bargaining](Debt.md#bargaining) | [`debt_nash`](Ioverse/Debt.lean) | [Equations](https://github.com/oligopod/financial/blob/5c9ac1db85f84d69dea0768a89ac6ad5d3f7cd6e/R/DebtSupply.R) | [Script](../ci/check-debt-games.R) | [Debt games](https://oligopod.github.io/financial/reference/debt-games.html) |
| [Debt and bidding](Debt.md#auctions) | [`debt_bid`](Ioverse/Debt.lean) | [Equations](https://github.com/oligopod/financial/blob/5c9ac1db85f84d69dea0768a89ac6ad5d3f7cd6e/R/DebtAuction.R) | [Script](../ci/check-debt-games.R) | [Debt games](https://oligopod.github.io/financial/reference/debt-games.html) |
| [Liquidity pooling](Finance.md#when-pooling-saves-money) | [`expected_pooling_bound`](Ioverse/Finance.lean#L106) | [Funding shortfall](https://github.com/oligopod/financial/blob/599d4ec0e38b3c89995d248920ca59b849ea1797/R/BankRateGame.R#L91) | [Script](../ci/check-finance-math.R) | [bank liquidity merger](https://oligopod.github.io/financial/articles/bank-liquidity-merger.html) |
| [Bank pricing](Decisions.md#bank-rate-game) | [`bank_interior_spreads`](Ioverse/Decisions.lean#L91) | [Owner gradient](https://github.com/oligopod/financial/blob/599d4ec0e38b3c89995d248920ca59b849ea1797/R/BankRateGame.R#L135) | [Package test](https://github.com/oligopod/financial/blob/599d4ec0e38b3c89995d248920ca59b849ea1797/tests/testthat/test-bank-blocksolve.R) | [bank liquidity merger](https://oligopod.github.io/financial/articles/bank-liquidity-merger.html) |

## antitrustBayes

| Derivation | Lean theorem | Implementation | Check | Example |
|---|---|---|---|---|
| [Merger decisions](Decisions.md#decisions-and-regret) | [`challenge_bayes_cutoff`](Ioverse/Decisions.lean#L111) | [Loss rule](https://github.com/oligopod/antitrustBayes/blob/f370656510d6305b2fc6fdefb309a99c5bb4e75c/R/decisions.R#L16) | [Script](../ci/check-extra-math.R) | [Worked calculation](Decisions.md#worked-example-from-shares-to-a-decision) |
| [Variance decomposition](Bayes.md#total-scale-and-variance-fraction) | [`bayes_scale_jacobian`](Ioverse/Bayes.lean#L24) | [Stan adjustment](https://github.com/oligopod/antitrustBayes/blob/f370656510d6305b2fc6fdefb309a99c5bb4e75c/inst/stan/logit_supply.stan#L994) | [Script](../ci/check-bayes-math.R) | [Worked calculation](Bayes.md#worked-example-with-two-candidate-slopes) |
| [Share and margin transformations](Bayes.md#relative-shares-and-observed-margins) | [`bayes_ilr_jacobian`](Ioverse/Bayes.lean#L72) | [Response data](https://github.com/oligopod/antitrustBayes/blob/f370656510d6305b2fc6fdefb309a99c5bb4e75c/R/stan_data.R#L30) | [Script](../ci/check-bayes-math.R) | [Worked calculation](Bayes.md#worked-example-with-two-candidate-slopes) |
| [Measurement error](Bayes.md#conditional-gaussian-likelihood) | [`bayes_measurement_conditioning`](Ioverse/Bayes.lean#L36) | [Conditional shift](https://github.com/oligopod/antitrustBayes/blob/f370656510d6305b2fc6fdefb309a99c5bb4e75c/R/latent_quality_simulation.R#L1133) | [Script](../ci/check-bayes-math.R) | [Prior sensitivity](https://github.com/oligopod/antitrustBayes/blob/f370656510d6305b2fc6fdefb309a99c5bb4e75c/doc/validation/measurement_prior_sensitivity_20261215.md) |
| [Centered latent quality](Decisions.md#collapsing-a-quality-block) | [`quality_block_collapse`](Ioverse/Decisions.lean#L53) | [Stan quadratic](https://github.com/oligopod/antitrustBayes/blob/f370656510d6305b2fc6fdefb309a99c5bb4e75c/inst/stan/logit_supply.stan#L239) | [Script](../ci/check-extra-math.R) | [Worked calculation](Decisions.md#worked-example-from-shares-to-a-decision) |

## Checks spanning packages

[Local responses, welfare, evidence and bounds](ModelChecks.md) maps the
four differentiated Stackelberg multipliers, mixed auction loss,
restricted evidence and projected rate conditions to code and tests.

## competitiontoolbox

The interface delegates the economic calculations to the packages above.
Use the [GUI-to-R guide](https://oligopod.github.io/competitiontoolbox/articles/gui-to-r-merger.html)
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
