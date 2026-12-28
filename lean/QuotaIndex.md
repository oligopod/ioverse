# Binding quotas and price indices

[QuotaIndex.lean](Ioverse/QuotaIndex.lean) covers single-product importers
and fixed baskets. The [R checks](../ci/check-extra-math.R) solve the beer
market in [the quota guide](https://github.com/oligopod/trade/blob/aa37860decd63c4d97e19adcc2151371bbf1c6dd/vignettes/quotas.Rmd).

## What the seller retains

Let $d>-1$ be a statutory duty on net receipts and $p$ the price paid
by the buyer. The seller receives $p/(1+d)$. The duty is a fraction
$\tau=d/(1+d)$ of the buyer's price. [`tariff_rate()`](https://github.com/oligopod/antitrust/blob/5ec0ed92028519c05d018955a0822efaf9f38356/R/TariffRate.R#L18-L36)
performs this conversion. For example, a 25% statutory tariff corresponds
to 20% of the buyer's price. Passing 0.25 directly as the fraction of
that price would overstate the duty.

For retention $r=1-\tau$, physical cost $c$ per unit and sales $q$,
[Pricing.lean](Ioverse/Pricing.lean) verifies `tariff_conversion`,
`retained_profit` and `tariff_accounting`. Rewriting the seller's margin
and adding the government's receipts gives

$$
(rp-c)q=r(p-c/r)q,\qquad
(rp-c)q+\tau p q=(p-c)q.
$$

The first expression uses effective cost $c/r$. Each product keeps
its own multiplier unless all retention rates coincide. In
[TariffAccounting.R](https://github.com/oligopod/trade/blob/aa37860decd63c4d97e19adcc2151371bbf1c6dd/R/TariffAccounting.R#L3-L26),
`.tariff_product_accounts()` uses physical cost and `.tariff_receipts()`
splits gross receipts. The [mixed tariff and subsidy check](../ci/check-comparison.R)
rebuilds each product's profit and revenue after a merger. These identities
hold at given prices and quantities. Measuring incidence requires solving
for the prices and quantities under both policies.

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

For the Logit example, [`.trade_recalculate_quota()`](https://github.com/oligopod/trade/blob/aa37860decd63c4d97e19adcc2151371bbf1c6dd/R/TradeArchitecture.R#L356-L375)
uses [`.quota_capacity()`](https://github.com/oligopod/trade/blob/aa37860decd63c4d97e19adcc2151371bbf1c6dd/R/trade-utils.R#L71-L77)
to multiply baseline quantities by the quota factors. The inherited
[LogitCap price solver](https://github.com/oligopod/antitrust/blob/5ec0ed92028519c05d018955a0822efaf9f38356/R/PricesMethods.R#L673-L701)
imposes complementarity for finite limits. The check independently
reconstructs the shadow value from a numerical demand derivative with
rival prices fixed and verifies the duty difference at the matched prices.

## Price indices

Choose a common product set with both prices observed and use the same
quantity basket in numerator and denominator. The ordinary market
[`calcPriceDelta()`](https://github.com/oligopod/antitrust/blob/5ec0ed92028519c05d018955a0822efaf9f38356/R/PriceDeltaMethods.R) uses post quantities for Paasche and pre quantities for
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
