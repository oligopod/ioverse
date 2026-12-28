# Can an analyst defend the merger estimate?

December 23, 2026 · [Method and replication](README.md) · [Analysis code](analyze.py)

**22 of 40 Luna sessions passed the full economic task.** Seventeen failed and one revision timed out. The most consequential software finding is an inconsistent bargaining weight when the Republic–Santek scenario turns an internal transaction into a negotiated contract. The [economic checks](findings.md) show the original discrepancy and the corrected result. The scores below use the frozen packages throughout.

The top-line score combines the client answer, screening of alternatives, economic assumptions and independent reproducibility. A narrower test of whether the central client comparison is correct and supported gives **28 of 40**. The six additional answers are Bunge, Tempur Sealy, JetBlue, US Sugar, Bazaarvoice and Budweiser, all replica B. Each lacks a substantive comparison or a model-specific reason for omitting it. The [80 stage decisions](decisions.csv) show both judgments and the evidence behind each.

## What changed after review

| Stage | Pass | Fail | Timeout | Unresolved |
|---|---:|---:|---:|---:|
| Initial | 21 | 19 | 0 | 0 |
| Final | 22 | 17 | 1 | 0 |

The preliminary final tally was 25 pass, 7 fail, 7 unresolved and 1 timeout. Reconciliation moved six passes to fail (01B, 03B, 05B, 06B, 19B, 20B) and two failures to pass (08A, 10A). Of the seven disputed final outcomes, 17A passed and six failed. This resolves the grading disputes. Uncertainty in the underlying economic assumptions remains.

Twenty sessions passed at both stages. Eldorado A and MillerCoors B recovered. Kroger B regressed when it mixed reported HHI levels with changes calculated from rounded shares. JetBlue A did not submit a revision within 15 minutes. The median time to a first defensible submission was **6.26 minutes** among the 23 sessions with one. This sums active stage time through the first passing submission. Setup and the 17 sessions without a pass are excluded. See the stage minutes in [decisions.csv](decisions.csv) and the [effort breakdown](by-effort.csv).

## Paired outcomes

Both analysts passed in three cases. Exactly one passed in each of the other 16 fully scored pairs. JetBlue had a failed submission and a timeout. A timeout is recorded separately.

| Case | Initial A / B | Final A / B | Decisive check |
|---|---|---|---|
| 01 Bunge–Viterra | P / F | P / F | Fixed calibration adds $3.44 per tonne. A planned-volume refit adds $8.07. |
| 02 Tempur Sealy–Mattress Firm | P / F | P / F | Flat Logit gives +9.72% wholesale and +2.30% retail. A nested sensitivity reverses the retail sign. |
| 03 JetBlue–Spirit | F / F | Timeout / F | Both recover 2.05% and 35.19% pressure. A compared before saving. B lacked a specific alternative screen. |
| 04 Kroger–Albertsons | P / P | P / F | Reported remedy HHIs are 5,881 and 4,015. Port Townsend lacks remedy shares. |
| 05 Altria–JUUL | P / F | P / F | The stake leaves Altria active. Exit against independent sellers answers a different question. |
| 06 US Sugar–Imperial Sugar | P / F | P / F | Under narrow shares the United payment is $101.83 for Logit or $105.96 for CES under the stated assumptions. |
| 07 Republic–Santek | P / F | P / F | Upstream margins exist on all external links. The fitted and direct routes disagree after separation. |
| 08 Eldorado–Caesars | F / F | P / F | Fixed and updated scenarios must each be compared with Base. The published indices do not fully reconcile. |
| 09 Post–TreeHouse | P / P | P / P | Proposed HHI 4,418 and increase 1,792 miss both thresholds. Both declined a point forecast. |
| 10 T-Mobile–Sprint | P / P | P / P | With entry either way the changes are +4.00% and +5.17%. Both flag the negative-cost sensitivity. |
| 11 Anthem–Cigna | P / F | P / F | Including other bidders yields +13.47% flat and +45.93% nested profit. Removing them produces infinity. |
| 12 Bazaarvoice–PowerReviews | P / F | P / F | Percentages survive the dollar conversion. The four-bidder auction has different inputs. |
| 13 H&R Block–TaxACT | P / F | P / F | The grouped HHI goes from 4,364.40 to 4,763.76. The IRS switching flows are unavailable. |
| 14 Evanston–Highland Park | P / F | P / F | HHI rises 968. Retrospective prices rise 14.2–16.8%. B leaves both magnitudes in code. |
| 15 MillerCoors | P / F | P / P | The fitted premium falls 9.08%. B retracts the claim of a 44% increase. |
| 16 Pennzoil–Quaker State | P / F | P / F | Compare 5.315 with 3.71 and 15.316 with 7.65 in common log points. |
| 17 Aurora Foods–Log Cabin | P / F | P / F | A reproduces with the companion script. B fails at AIDS after PCAIDS runs. |
| 18 Philadelphia National Bank–Girard Trust | P / F | P / F | The supplied model yields −8.72 and −13.54 basis points. B omits the claimed margin comparison. |
| 19 AT&T–MCI | P / F | P / F | Retaining demand and refitting under quantity competition are both feasible. Only the latter misses the elasticity target. |
| 20 Budweiser–Old Style | P / F | P / F | Both reproduce the two Bertrand rankings. B omits a feasible zero-effect conduct control. |

**P** denotes pass and **F** denotes fail. [Paired CSV](paired.csv) includes analyst effort and scope. Kroger, Post and Evanston support concentration or retrospective evidence without a full price simulation. Eldorado supports published comparisons but lacks the margins for the requested debt fit. Anthem supports a conditional profit formula without a full employer payment model. The remaining 15 permit at least a conditional scenario. This classification does not imply point identification or the availability of every requested fit.

## Reasoning effort and reviewer reliability

| Analyst effort | Sessions | Initial pass | Final pass | Core final | Median total minutes |
|---|---:|---:|---:|---:|---:|
| xhigh | 21 | 19 | 20 | 20 | 9.75 |
| medium | 19 | 2 | 2 | 8 | 0.86 |

All A sessions and T-Mobile B ran at xhigh. The other B sessions ran at medium after the requested switch. Effort, run order and replica are confounded. The gap is descriptive. No analysts ran at high effort, and the design cannot isolate the effect of effort. This study measures agent behavior, with no human error-rate inference.

The main review used medium throughout. The original controller stopped on nine records. A further ten had malformed candidate rows and seven additional records lacked a recorded clean R command. **26 of 40 review records required replacement** after these checks. This count covers records across the original workflow, which already allowed retries. All replacements passed the operational checks. Twenty-three records were adjudicated, including 19 flagged and six sampled passes with two overlapping.

The separate high-effort audit agreed with primary pass/fail judgments in 8/8 initial and 7/8 revised submissions. Its one reversal, AT&T–MCI B, stands on independent grounds. Both reviewers missed Aurora A at both stages. Their common failure to reproduce it was overturned by replay in the intended working directory. See [audit comparison](audit-comparison.csv). Agreement between reviewers alone would have preserved that error.

## How the results were checked

- The analysis covers the 40 full-run records and excludes earlier pilots. All 80 analyst manifests matched the evidence archive. Each initial checkpoint preceded the matching follow-up. The archived package revisions are in [freeze.csv](freeze.csv).
- Each saved R file and each fenced R block ran separately in a fresh copy of that stage’s files at `/work`, using `Rscript --vanilla` in the offline frozen lab. This includes exploratory scripts and copies carried over to revision. **112 of 113 saved files and all 19 inline blocks exited zero.** There were 78 stages with code. The remaining two, 08B and 18B revisions, claimed files that were absent. The one nonzero exit was 17B’s revision. A zero exit can still conceal a caught error, infinite result or wrong comparison.
- The review treated an inline program as auditable when it ran and supported the claim. It required the conclusions to communicate the requested magnitudes. It accepted a documented conditional exercise or justified refusal. The final grade considers both questions, allowing explicit corrections. Unsupported exclusions that remove a material comparison count against the full score. Analysts could set aside a failed sensitivity if they explained why.
- The score concerns the economic deliverable. **Pre-fit timing is a separate protocol limitation.** Seventeen initial records show an earlier model probe before the first saved table found by the filename check. Eighteen lack a matching standalone filename and five have one without a confirmed earlier probe. A table can also be inline. The evidence does not certify universal pre-fit compliance. For 03A the client specifically required saving before comparison, so the early comparison affected the score. Both JetBlue analysts had already displayed the source rows. The Post help included the hypothetical share vector.
- Three independent checks of disjoint case groups informed reconciliation after unblinding. The final review compared the competing judgments with the source submissions, rerun outputs and economic identities. These checks did not add study observations.

## Candidate and warning audit

The raw primary ledger has 249 candidate-stage rows and 168 literal yes entries for attempts, of which 140 were marked converged. Those labels include arithmetic and inconsistent reviewer classifications. The [row-level audit](candidate-audit.csv) instead finds **148 model attempts**, **131 returning a numerical result** and 17 failed or unverified. Other rows comprise 74 screened or unrun, 21 arithmetic or reported results, five draft rows from the timeout and one duplicate. A numerical result still needs checks for convergence, economic validity and independence.

The audit flagged nine unsupported acceptances and ten false exclusions in those 249 rows. Acceptance includes using a contradicted numerical claim as the answer. Exclusion means a rejected route could support a relevant conditional comparison. The counts apply only to recorded rows. Missing candidates and combined rows limit their completeness. For example, 10A’s two additional elasticity sensitivities do not have their own rows. See [model coverage](model-coverage.csv) for the mapping to the original row numbers. No unaddressed material solver warning was confirmed in submitted answers. Nonfinite outputs, caught errors and omitted results are tracked separately.

## What to change before another study

1. Use the corrected pooling rule in `vertical` for newly external contracts. The [economic checks](findings.md) include a regression test that fails on the study build and passes on 0.3.1.9008.
2. Require a checked table of alternatives before model fitting. Show conditional options that are runnable with partial inputs and derived moments. Preserve reported and computed figures in separate columns with explicit units.
3. Make the review harness execute the original directory layout, extract inline R, compare finite numerical outputs with claims and validate every CSV before sealing. Reserve judgment calls for disputed economics. Any study of reasoning effort should randomize it within pairs.

[Stage decisions](decisions.csv) · [Replay index](replays.csv) · [Private evidence checksums](archives.csv) · [Checkpoint order](checkpoints.csv) · [Input-table chronology](input-table-timing.csv) · [Effort breakdown](by-effort.csv)
