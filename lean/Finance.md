# Solvency and liquidity pooling

[Finance.lean](Ioverse/Finance.lean) works over ordered fields with finite state
lists. [The R check](../ci/check-finance-math.R) tests the corresponding
continuous examples using independent numerical integration.

## How debt changes measured shares

In [DebtEquilibrium.R](https://github.com/oligopod/financial/blob/0548ca5908e83f04334636f2c861b0ef3eb706e3/R/DebtEquilibrium.R),
`.debt_survival_moments()` computes the two moments used by `calcShares()`.
With positive conditional profit $p$, debt $d$, and outside share $u$,
`solvent_cutoff` proves that $d \le p(1-u)$ exactly when $u \le 1-d/p$.
Let $t=1-u$ and set the probability weight $w$ to zero in insolvent states.
For positive weighted participation, `solvent_share` gives the adjusted
share for a product with conditional share $s$.

$$
s\left(1-\frac{\sum wut}{\sum wt}\right)
=s\frac{\sum wt^2}{\sum wt}.
$$

The weighting favors states with higher participation. `debt_truncation`
compares retained and removed states by cross multiplication, using weights
$wt$. If every retained participation level is at least every removed level,
the retained weighted mean weakly exceeds the removed one when both masses
are positive. Thus raising debt at fixed positive single-market profit and
fixed conditional shares weakly increases the adjusted share when solvent
mass remains. Repricing or changing other markets can break this ordering.
The R check compares pre- and post-merger shares with independently integrated
Beta moments at the fitted prices.

### A higher payment at fixed prices and after repricing

Run [the two examples](../ci/check-inference-examples.R) from the repository
root with `Rscript --vanilla ci/check-inference-examples.R`. The first fits a
single market of size one using uniform baseline participation and product A's
observed margin. Each product has its own owner. A's debt increases from
0.50 to 0.60 through the [named debt update](https://github.com/oligopod/financial/blob/0548ca5908e83f04334636f2c861b0ef3eb706e3/R/DebtCounterfactual.R).
The script restores the original prices in a copy of the changed market,
then compares `calcShares()` in all three states.

| State | A's price | Conditional share | Adjusted share |
| --- | ---: | ---: | ---: |
| Original debt | 10.000 | 0.3000 | 0.2167 |
| Higher debt at original prices | 10.000 | 0.3000 | 0.2229 |
| Higher debt after repricing | 10.032 | 0.2985 | 0.2216 |

Conditional operating profit at the original price is $0.30(10-5)=1.5$.
The minimum participation $a=d/p$ rises from $1/3$ to $0.4$. Integrating
$t^2$ and $t$ on $[a,1]$ gives the benchmark
$s\,2(1-a^3)/[3(1-a^2)]$ for the two fixed-price rows.

After repricing, outside utility stays fixed. Let $s_j^0$ denote the baseline
conditional shares and $\alpha$ the signed price coefficient. Inside odds
scale by $\rho=\sum_j s_j^0\exp(\alpha\Delta p_j)$. Baseline participation
$t$ becomes $x=\rho t/(1-t+\rho t)$. For uniform $t$, the density of $x$ is
$\rho/[\rho+(1-\rho)x]^2$. The third row weights the first and second
moments by this density above the new solvency cutoff.

The first increase is pure selection. With prices free to adjust, A
raises its price and loses conditional share, partly offsetting selection.
Only the comparison between the first two rows follows from the ordering
theorem. The middle row is an accounting exercise at fixed behavior.

## When pooling saves money

In [BankRateGame.R](https://github.com/oligopod/financial/blob/599d4ec0e38b3c89995d248920ca59b849ea1797/R/BankRateGame.R),
`treasury_scores()` applies a quadratic penalty to positive funding gaps.
For gaps $x,y$, positive assets $a,b$, and $z_+=\max(z,0)$,
`pooling_decomposition` and `pooling_bound` establish

$$
ab(a+b)\left(\frac{x_+^2}{a}+\frac{y_+^2}{b}-
\frac{(x+y)_+^2}{a+b}\right)=
(bx_+-ay_+)^2+ab\left((x_++y_+)^2-(x+y)_+^2\right)\ge0.
$$

The first term captures dispersion in positive gaps per dollar of assets.
The second captures one bank's excess liquidity offsetting another's gap.
`pooling_savings` applies this identity to costs with a common nonnegative
curvature $\kappa$ and scale $\kappa/(2a)$ for assets $a$.
`expected_pooling_bound` preserves the inequality under common nonnegative
joint weights, allowing correlated shocks.

This applies to the fixed-rate comparison in `solve_bank_merger()` when
the pooled gap equals the sum of the separate gaps under the same shocks.
A switch from separate Beta quadrature to a pooled Normal approximation
can change the distribution used for the comparison. The argument does
not cover such switches, endogenous repricing, or unequal curvatures.
The R check uses `calc_portfolio_liquidity()` from
[BankRisk.R](https://github.com/oligopod/financial/blob/599d4ec0e38b3c89995d248920ca59b849ea1797/R/BankRisk.R)
with common county shocks, tests proportional replication, and gives a
counterexample with unequal asset-weighted curvatures.

The formal results cover finite sums and pointwise inequalities. They do
not certify numerical integration, the R implementation, or solver convergence.
