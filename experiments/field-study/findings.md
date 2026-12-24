# Economic findings and reproducible checks

These findings concern the [frozen revisions](freeze.csv). The study used R 4.6.2 with antitrust 1.0.1.9011, coordination 0.1.1.9004, trade 0.9.1.9006, vertical 0.3.1.9007, financial 0.2.0.9005, antitrustBayes 0.3.0.9004 and competitiontoolbox 0.9.1.9002. The later validation below is separate from the original grades. The code checks use bundled data and run with `Rscript --vanilla` against those installed versions.

## 1. Confirmed package inconsistency in vertical

In Republic–Santek, reassign Santek collection to Republic, leave disposal unchanged and pool bargaining weights by wholesaler. Routes 2 and 3 now have the same parties. Route 3 was internal before the merger. [Minimal example](reproducers/bargaining.R)

| Route to equilibrium | Disposal | Collection | Route 2 weight ratio | Route 3 weight ratio |
|---|---:|---:|---:|---:|
| calibrate then simulate | −25.4366% | +7.7016% | 0.010101 | 0 |
| vertical.barg | −24.4704% | +7.8569% | 0.010101 | 0.010101 |

The percentages compare own-period volume-weighted mean prices. Ownership, calibrated parameters and postmerger marginal costs agree. Both routes pass 36 stationarity checks. The fitted workflow inherits a bargaining weight of one from the premerger internal transfer. Its postmerger ratio (1−b)/b stays zero on the newly external contract. The direct workflow applies the supplier pool. The discrepancy changes the disposal result by about **0.97 percentage points**. Reversing the starting prices preserves the difference. See [additional diagnostic](reproducers/starts.R).

**Subsequent validation.** [vertical 0.3.1.9008](https://github.com/oligopod/vertical/commit/0a79465e84ec2d984abea9abd82cb0a6725875fd) preserves the estimated bargaining pool before applying internal ownership overrides. A formerly internal contract can use a weight identified on external contracts in that pool. Without an identified weight the analyst must supply a defensible assumption or omit that scenario. In this example the pooled weight of 0.99 is a legitimate bounded solution. It is the use of 1 on a newly negotiated contract that violates pooling.

With the corrected build both workflows give **−24.4704% disposal and +7.8569% collection**, with a ratio of 0.010101 on both routes. This is a consistency check under the maintained assumptions. It leaves the empirical fit of those assumptions open to scrutiny.

The [standalone regression test](reproducers/test-pooling.R) intentionally fails on the frozen code at the equal-weight assertion. The original 07A score credits correct use of the documented fitted method and its qualitative mechanism. The subsequent run confirms the direction and revises the magnitude.

## 2. False exclusions and identification

- **Republic–Santek B.** The finite negotiated-margin requirement concerns suppliers. All six external disposal margins exist. One observed collection margin does not by itself rule out the constrained model. A runnable full-transaction fit gives −3.18% disposal and +13.26% collection. A second-score sensitivity depends on treating volume fractions as win probabilities and triggers solver warnings. Do not use it as an observed estimate. [Code](reproducers/missing-margins.R)
- **AT&T–MCI B.** Differentiated Cournot is feasible here. Standard differentiated Cournot retains the Logit demand parameters through `respecify()`. A fresh ALM calibration refits them. Retention gives AT&T/MCI price changes of +0.305%/+58.250%. Refitting gives +0.002%/+31.213% but implies a market elasticity of −1.424. The primary reviewer passed the revision. The high reviewer failed it, focusing on discrepancies with published values. The decisive error is excluding the requested, supported comparison.
- **Independent check.** With outside share s₀, AT&T conditional inside share q, and inside-weighted mean price p̄, an exact single-product differentiated Cournot fit must have |ε| = p̄ × [s₀ + q(1−s₀)] / (0.17 × 0.44). This is at least 1.3648 for these data, so no positive outside share fits both 44% and −0.7. The refit is a compromise. A separate Bertrand calculation predicts an MCI margin of 25.73%. [Code](reproducers/checks.R)
- **Aurora A and B.** Both overlooked a conditional option. With one product per premerger firm, the Bertrand relation m = −1/ε supplies a conditional margin vector. A excluded CES despite using such margins for Logit. B did not explore conditional Logit. Both fits run but miss target margins. CES also warns on the objective. A had already provided three substantive comparisons and limited its recommendation to a screening benchmark. B supplied no numerical comparison in the client text. Require analysts to separate conditional calibratability from independent validation. [Code](reproducers/screens.R)

## 3. Silent wrong answers and repairs

| Record | Small check | Consequence and change |
|---|---|---|
| Bunge 01B | Both initial results contain “object 'quantities' not found” although R exits zero. | Bind columns explicitly and assert finite prices. The revision restores the refit comparison. |
| Tempur 02B | The initial script prints 9.72% and 2.30%. Text says 8.1% and 9.3%. | Generate the client table from the fitted output. The revision corrects both but still omits a nested sensitivity that reverses the retail sign. |
| JetBlue 03A and 03B | Call 006 exposed Las Vegas data in both sessions. A compared at 011 before saving at 015. | A crossed the requested sequence. B saved first but had already seen the source. Hide benchmark columns until a prediction file is sealed if genuine holdout performance is needed. |
| Kroger 04B and TaxACT 13B | Seattle reported remedy ΔHHI is 1,033 versus 1,008 from rounded shares. TaxACT post HHI is 4,763.76. | Separate reported and reconstructed levels. Keep all unchanged firms in level calculations. Check changes and levels independently. |
| Eldorado 08A and 08B | Compare both debt scenarios with Base using the same Paasche weights. The prose’s two values refer to Fixed and Observed. | A initially mislabels the comparator and B misstates the magnitudes. Include named scenario columns and an explicit reconciliation to the reported series. |
| Anthem 11B | Dividing the merging firms’ shares by their own total produces −log(1−1). | Both claimed finite results are infinite in the submitted code. Preserve other bidders. The full denominator gives 13.47% and 45.93%. Assert joint probability below one and finite results. |
| MillerCoors 15B | Fitted 0.9493 → 0.8631 versus paper 1.20 → 1.73. | A sign reversal. Keep fitted and published columns separate. B retracts the earlier +44% claim in the revision. |
| Motor oil 16B | 100 × 0.0371 = 3.71, in the same log points as the prediction of 5.315. | The comparison inflated the apparent discrepancy. Record units and the private-label reference before comparing. |
| Aurora 17B | The PCAIDS numbers print when isolated. The AIDS call then fails assigning NULL to margins. | Check each candidate separately and persist prior outputs before starting the next fit. The supplied OLS matrix does not substitute for the documented input. |
| Philadelphia 18B | No updated script was archived. The other analyst can calibrate and then encounter a failed counterfactual. | Record calibration and equilibrium outcomes separately. Require a file to exist before claiming it was saved. |

The [replay index](replays.csv) identifies each program by session, stage and filename. Command lines, scripts, console logs and original submissions remain in the [private archives](archives.csv).

## 4. Sensitivity and warnings

Both wireless analysts reject reliance on retained-demand Cournot results implying negative costs for Verizon and AT&T. Both procurement analysts flag implausible costs. Both beer analysts flag the CES optimizer warning. These repeated hazards are distinct from silent errors.

For oil and syrup, zero outside share makes the reported Logit quantity sensitivities dependent on the reference product. In syrup, changing the reference from Aunt Jemima to Mrs. Butterworth shifts 7.727/10.664 to −3.613/−2.460 log points. For oil, Castrol to Quaker shifts 1.807/39.353 to −29.811/−27.489. The alternative references involving merging parties trigger warnings. Flag the reference explicitly and avoid relying on an unstable sign. This sensitivity alone does not establish a package defect. [Code](reproducers/reference.R)

## 5. Reviewer controls

Run each submission in a disposable copy with the expected working directory and preserve its companion files. In Aurora A, the revision sources `/work/aurora_syrup_analysis.R`. The two private-relative PCAIDS changes equal 15.220866−3.511913 and 16.105751−3.511913 log points. Both first and revised calculations reproduce. Conversely, the apparently successful Anthem process produces nonfinite values. Test the named economic outcome against the stated units and baseline.

Require a structured per-stage inventory of submitted and executed scripts, proof of the economic baseline, the estimate with units and a held-out or identity check. Preserve initial reviewer judgments alongside corrections. Resolve substantive disagreement against that evidence before labeling an analyst error or a package issue.
