# Anthem–Cigna

**Both published percentage gains reproduce. Which one to use depends on the evidence for substitution.** The outcome is the change in the merging bidders' expected combined profit, measured relative to their premerger sum. It is not a percentage increase in insurance premiums.

[Section 3.3 and footnote 5 of Froeb et al.](https://www.accessecon.com/Pubs/EB/2018/Volume38/EB-18-V38-I4-P209.pdf) report win shares, two conditional frequencies and a nested example. [The script](anthem.R) normalizes all three rounded shares, including other bidders. It lowers one or both scores by a common amount and integrates the probability of still winning, using inverse scale one. This gives independent rent estimates that agree with the closed-form surplus differences within 1e−10. The common scale cancels in the profit ratio.

| Model | Cigna replaces Anthem | Anthem replaces Cigna | Profit gain |
|---|---:|---:|---:|
| Flat Logit | 18.02% | 43.81% | 13.47% |
| Nested Logit, θ = 0.692285 | 38.34% | 61.00% | 45.93% |

Replacement means that the second bidder would win **if the original winner were removed**. A win when another bidder loses need not identify this probability. In a single exhaustive sample the two literal conditional win frequencies follow from the win shares alone. Using the reported 18% and 61% as replacement targets therefore requires an additional interpretation of the trial evidence.

Under that interpretation no common θ in (0, 1] fits both targets even allowing half a percentage point of rounding. Removing one bidder leaves the other with a nest contribution proportional to its within-nest share raised to θ. Hence both diversion probabilities rise as θ falls. Fitting 60.5–61.5% gives gains of 44.56–47.33% and reverse diversion of 37.67–39.01%. Keeping the reverse direction at or below 18.5% yields at most 14.06% profit growth at the tested boundary. The [sensitivity calculations](anthem.csv) vary rounding limits only.

## Two source discrepancies

With bidder 1 mapped to Anthem by the reported shares, footnote 5 labels the 61% event as bidder 2 beating bidder 3 when 1 wins. The printed locations and scale instead give 61% for **1 beating 3 when 2 wins**, consistent with the text's direction. They imply 38.34% for the labeled event.

Using those same parameters in equation (4) gives Anthem $19.50 per auction or $50.00 conditional on winning. Neither recovers the illustrative $24.50. The script keeps the reported inputs intact and checks both calculations. A dollar harm estimate needs a reconciled scale. The [bundled observations](https://github.com/oligopod/antitrust/blob/0d5f77454258299b0b39655f3b94c00be1514b2b/man/anthemCigna.Rd) provide only one illustrative margin, insufficient for the package's two-margin calibration.

## What changes if the dollar target is enforced?

Hold θ and each product βη fixed, rescaling the locations inversely
with β. This preserves all win and replacement probabilities and the
45.93% profit gain. Every dollar rent scales with 1/β.

| Interpretation | β | Anthem per auction | Anthem per win | Merging bidders’ gain per auction |
|---|---:|---:|---:|---:|
| Printed parameters | 0.0201346 | $19.50 | $50.00 | $10.83 |
| Target $24.50 per win | 0.0410927 | $9.55 | $24.50 | $5.31 |
| Target $24.50 per auction | 0.0160255 | $24.50 | $62.82 | $13.61 |

The middle row follows the bundled per-win definition. The last row
tests the alternative convention in equation (4). Neither interpretation
yields the printed β. Location normalization alone cannot change a
winning gap. The dollar difference requires a different scale or target.
The calculations do not establish which input the authors intended.
