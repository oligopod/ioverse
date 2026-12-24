# Binding quotas and price indices

[QuotaIndex.lean](Ioverse/QuotaIndex.lean) covers single-product importers
and fixed baskets. The [R checks](../ci/check-extra-math.R) solve the beer
market in [the quota guide](https://github.com/oligopod/trade/blob/master/vignettes/quotas.Rmd).

## The value of one more unit

Hold rivals' prices fixed. Let $p$ be the consumer price, $q$ sales,
$q'$ the slope of unrestricted demand, and $c$ physical marginal cost.
For a separate binding quota the price first-order condition is
$q+(p-c-\lambda)q'=0$. Given a nonzero slope, `quota_shadow` gives
$\lambda=p-c+q/q'$. Under complementary slackness, `quota_slack`
gives zero rent when sales fall short of the limit.

At statutory duty $d>-1$ the seller retains $1/(1+d)$ of the buyer's
price. Multiplying the taxed pricing condition by $1+d$ gives
$q+(p-c-dc)q'=0$. Thus the matching local multiplier is **$dc$**.
The actual duty per unit is $dp/(1+d)$. Their difference is $d$ times
the seller's after-duty margin, as `quota_wedge` shows.

The proof assumes a feasible matched quantity, the two pricing conditions
as applicable, and constant marginal cost. For economic equivalence the
multiplier must be nonnegative and the optima must satisfy the relevant
higher-order conditions. These identities do not establish a global
equilibrium, determine who gets license revenue, or cover multiproduct
reallocation under a common quota.

## Price indices

Choose a common product set with both prices observed and use the same
quantity basket in numerator and denominator. The ordinary market
`calcPriceDelta()` uses post quantities for Paasche and pre quantities for
Laspeyres. Given a positive base value and nonnegative quantities,

$$
I(q)=\frac{q^T p_1}{q^T p_0}-1
=\frac{\sum_i q_i p_{0i}(p_{1i}/p_{0i}-1)}{q^T p_0}.
$$

The second expression requires each included baseline price to be nonzero.
`basket_relative`, `basket_scale` and `basket_level` connect these formulas,
normalized shares and the weighted average level change. `paasche_laspeyres`
gives the difference between the two indices after cross multiplication.
`basket_tariff_units` separates the change in what buyers pay into changes
in producer receipts and government revenue for one fixed basket. This
does not predict the change in actual revenue when quantities also move.
The tests cover complete, positive-price markets. Matching products after
entry or exit, missing values and near-zero denominator handling remain R
implementation questions.
