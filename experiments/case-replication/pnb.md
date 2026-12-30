# Philadelphia National Bank and Girard Trust

**What happens to depositors if Philadelphia National Bank (PNB) and Girard merge?** The first three simulations compare a merged bank with two independent banks. Each uses the same 1960 data, Bertrand competition and a 46.362% outside share. Account quality captures everything depositors value apart from interest, such as branch access and customer service.

1. **Two accounts.** The merged bank keeps both accounts and sets a separate rate for each. It pays 0.213% on the PNB account and 0.263% on the Girard account. Depositors lose an estimated **$2.82 million a year**.
2. **One account at PNB’s quality.** The Girard option disappears. The merged bank pays 0.377%, more than either rate above, but the loss of choice outweighs that rate increase. Annual losses rise to **$11.86 million**.
3. **One account with improved quality.** Suppose both original accounts paid the same rate. The new account is good enough to attract as much in deposits at that rate as both accounts together, holding rival rates fixed. The model then solves for the rate the bank would actually choose, 0.258%. Annual losses fall to **$2.40 million**.

The last three rows test other ways to fit demand and model competition. Rate changes are in basis points (bp) relative to each bank’s premerger rate.

| Logit scenario | PNB change (bp) | Girard change (bp) | Annual depositor loss ($ millions) |
|---|---:|---:|---:|
| Bertrand, two accounts | −13.81 | −21.18 | 2.816 |
| One account, PNB quality | +2.63 | −9.77 | 11.858 |
| One account, improved quality | −9.32 | −21.71 | 2.404 |
| Bertrand, two accounts, fit only the parties' ratios | −14.76 | −22.63 | 3.009 |
| Cournot, two accounts, fixed Bertrand demand parameters | −18.26 | −31.28 | 3.775 |
| Cournot, two accounts, refitted | −17.60 | −30.15 | 3.639 |

Both single-account simulations give the merged bank the higher of the two banks’ estimated marginal values of deposits. Only the assumed quality changes, which accounts for the **$9.45 million difference in annual losses** using unrounded values. The premerger data cannot establish how good the new account would be.

In the Logit model, each account’s utility intercept measures its quality. The default uses the larger intercept, PNB’s. To preserve combined demand at any common rate, the alternative uses `log(exp(qPNB) + exp(qGirard))`, where `qPNB` and `qGirard` are the original intercepts.

## What is reconstructed

[The calculation](pnb.R) starts with the [39-bank 1960 extract](https://github.com/oligopod/antitrust/blob/0d5f77454258299b0b39655f3b94c00be1514b2b/man/pnb.Rd). The optional `PNB_PANEL` environment variable points to `supreme_data_operating_v3.RData` at the [recorded revision](https://github.com/oligopod/antitrust/blob/0d5f77454258299b0b39655f3b94c00be1514b2b/data-raw/pnb.R). The script checks its digest and matches banks by holder ID, including a separate reconstruction of the markdown ratio from the level. This check ran when creating the exhibit. It verifies the extraction, leaving the underlying accounting choices as assumptions.

The script fits a positive rate coefficient by least squares on proportional markdowns. Shares match by construction. At the reference outside share the fitted PNB and Girard ratios are 5.30 and 3.76 against accounting ratios of 5.04 and 4.88. These are markdowns divided by deposit rates. The all-bank root mean squared error is 0.628 in ratio units.

For Bertrand, the markdown in rate points for owner share S is 1 / [alpha × (1 − S)]. An independent solver finds each owner's share conditional on the outside share, then adjusts the latter until shares sum to one. It checks baseline rates, shares, markdowns and marginal values, then active postmerger rates and shares against `antitrust` within 0.000001 in their own units. Annual loss equals total potential deposits times log(post / pre outside share) divided by the rate coefficient and by 100. The division converts rate points to fractions. The result agrees with `CV()` within $10.

## Stress tests and limits

[The 24 rows](pnb.csv) vary the outside share over 10%, 25%, 46.362% and 60%, keeping observed deposits fixed and rescaling market size. With two Bertrand offers fitted to all banks, annual loss ranges from $2.05 million to $5.23 million. These are scenario comparisons. The grid has no probability weights.

For Cournot the inverse Logit supply condition replaces the markdown with (1 + S / outside share) / alpha. The independent calculation recomputes marginal values to rationalize the same initial rates. It either holds the Bertrand demand parameters fixed or refits the slope to all accounting ratios with exact shares. This deliberately differs from a joint fit of shares and level markdowns. The script checks the portfolio profit derivative numerically at each postmerger quantity and tests 1% deviations in both directions. The four low-outside-share Cournot rows flagged `negative_rate = 1` imply a negative Girard rate. Exclude them when nonnegative rates are required. A binding floor would require a new equilibrium.
