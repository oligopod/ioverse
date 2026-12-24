# Solvency and liquidity pooling

[Finance.lean](Ioverse/Finance.lean) works over ordered fields with finite state
lists. [The R check](../ci/check-finance-math.R) tests the corresponding
continuous examples using independent numerical integration.

## How debt changes measured shares

In [DebtEquilibrium.R](https://github.com/oligopod/financial/blob/7a408524a2d72291ef4f09677bb7a8262baa6b43/R/DebtEquilibrium.R),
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

## When pooling saves money

In [BankRateGame.R](https://github.com/oligopod/financial/blob/7a408524a2d72291ef4f09677bb7a8262baa6b43/R/BankRateGame.R),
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
[BankRisk.R](https://github.com/oligopod/financial/blob/7a408524a2d72291ef4f09677bb7a8262baa6b43/R/BankRisk.R)
with common county shocks, tests proportional replication, and gives a
counterexample with unequal asset-weighted curvatures.

The formal results cover finite sums and pointwise inequalities. They do
not certify numerical integration, the R implementation, or solver convergence.
