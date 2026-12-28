# Philadelphia National Bank and Girard Trust

**The effect of consolidating two deposit products depends on what happens to their appeal.** At the example's assumed 46.362% outside share, moving to one rate raises or lowers the rate offered to former PNB customers depending on that assumption. Aggregate depositor loss remains positive in both cases.

| Logit scenario | PNB change (bp) | Girard change (bp) | Annual depositor loss ($ millions) |
|---|---:|---:|---:|
| Bertrand, two offers | −13.81 | −21.18 | 2.816 |
| One offer, default appeal | +2.63 | −9.77 | 11.858 |
| One offer, pooled appeal | −9.32 | −21.71 | 2.404 |
| Bertrand, two offers, fit only the parties' ratios | −14.76 | −22.63 | 3.009 |
| Cournot, two offers, fixed Bertrand demand parameters | −18.26 | −31.28 | 3.775 |
| Cournot, two offers, refitted | −17.60 | −30.15 | 3.639 |

The one-offer rows compare a single new rate with each bank's old rate. Both assign the higher inferred marginal value of deposits to the consolidated bank. The default keeps the larger utility intercept. Pooled appeal uses the log of the sum of the two exponentiated intercepts, preserving combined demand at any common rate with rival rates fixed. Both offer the same rate to all customers within each scenario. **The $9.45 million difference between them isolates the appeal assumption.** The banking panel cannot identify the appeal of the combined product.

## What is reconstructed

[The calculation](pnb.R) starts with the [39-bank 1960 extract](https://github.com/oligopod/antitrust/blob/0d5f77454258299b0b39655f3b94c00be1514b2b/man/pnb.Rd). The optional `PNB_PANEL` environment variable points to `supreme_data_operating_v3.RData` at the [recorded revision](https://github.com/oligopod/antitrust/blob/0d5f77454258299b0b39655f3b94c00be1514b2b/data-raw/pnb.R). The script checks its digest and matches banks by holder ID, including a separate reconstruction of the markdown ratio from the level. This check ran when creating the exhibit. It verifies the extraction, leaving the underlying accounting choices as assumptions.

The script fits a positive rate coefficient by least squares on proportional markdowns. Shares match by construction. At the reference outside share the fitted PNB and Girard ratios are 5.30 and 3.76 against accounting ratios of 5.04 and 4.88. These are markdowns divided by deposit rates. The all-bank root mean squared error is 0.628 in ratio units.

For Bertrand, the markdown in rate points for owner share S is 1 / [alpha × (1 − S)]. An independent solver finds each owner's share conditional on the outside share, then adjusts the latter until shares sum to one. It checks baseline rates, shares, markdowns and marginal values, then active postmerger rates and shares against `antitrust` within 0.000001 in their own units. Annual loss equals total potential deposits times log(post / pre outside share) divided by the rate coefficient and by 100. The division converts rate points to fractions. The result agrees with `CV()` within $10.

## Stress tests and limits

[The 24 rows](pnb.csv) vary the outside share over 10%, 25%, 46.362% and 60%, keeping observed deposits fixed and rescaling market size. With two Bertrand offers fitted to all banks, annual loss ranges from $2.05 million to $5.23 million. These are scenario comparisons. The grid has no probability weights.

For Cournot the inverse Logit supply condition replaces the markdown with (1 + S / outside share) / alpha. The independent calculation recomputes marginal values to rationalize the same initial rates. It either holds the Bertrand demand parameters fixed or refits the slope to all accounting ratios with exact shares. This deliberately differs from a joint fit of shares and level markdowns. The script checks the portfolio profit derivative numerically at each postmerger quantity and tests 1% deviations in both directions. The four low-outside-share Cournot rows flagged `negative_rate = 1` imply a negative Girard rate. Exclude them when nonnegative rates are required. A binding floor would require a new equilibrium.
