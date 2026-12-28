# Demand, second-score auctions and bargaining

The files below use exact arithmetic and explicit finite product lists. List
each relevant product once. The economic readings use real numbers, positive
active shares and the output-market sign conventions. Results are conditional
on the specified demand, information and conduct assumptions.

## Multiproduct Bertrand

[Demand.lean](Ioverse/Demand.lean) follows
[ElastMethods.R](https://github.com/oligopod/antitrust/blob/5ec0ed92028519c05d018955a0822efaf9f38356/R/ElastMethods.R#L143)
and [MarginsMethods.R](https://github.com/oligopod/antitrust/blob/5ec0ed92028519c05d018955a0822efaf9f38356/R/MarginsMethods.R#L65).
For a normalized weight, `share_response` starts from the level and product-rule
identities for weight = share × denominator. If only product j's weight changes,
at proportional rate k, it obtains $ds_i=k s_i(1_{i=j}-s_j)$.
Logit takes $k=\alpha$ for a unit price change. CES takes
$k=1-\gamma$ for a unit log-price change. With a fixed expenditure budget,
`ces_quantity_response` then gives the quantity response, including the own-price
effect of dividing revenue by price. The underlying exponential and power
derivatives are inputs to the calculation.

Lean reduces each portfolio first-order condition using these slopes
and product-specific ownership weights, with own weight one. For a fully
controlled portfolio and common retention, let $S$ be the firm's combined share
and $M=\sum_i s_i m_i$. With nonzero shares the rows take the following form.

| Model | Share | Stationarity for each product j | Implied margin |
| --- | --- | --- | --- |
| Logit | Quantity | $1+\alpha m_j-\alpha M=0$ | $m_j=1/[-\alpha(1-S)]$ in price units |
| CES | Expenditure | $1-\gamma m_j+(\gamma-1)M=0$ | $m_j=1/[\gamma-(\gamma-1)S]$ as a fraction of price |

`portfolio_markups` proves both directions at given shares, including equality
of all product margins. The own coefficient and the displayed denominator must
be nonzero. These are conditional solutions for margins. They leave equilibrium
price existence, uniqueness, curvature and heterogeneous retention open.

## Product removal

Suppose alternatives have fixed weights summing to $t>0$. Remove a set
of products with combined weight $f<t$ and share $F=f/t$. A surviving
alternative with weight $x_i$ had share $s_i=x_i/t$. Its gain is

$$
\frac{x_i}{t-f}-\frac{x_i}{t}
=\frac{x_i}{t}\frac{f}{t-f}
=F\frac{s_i}{1-F}.
$$

The survivors originally held $1-F$, so their gains sum to $F$. See
`iia_removal` and `iia_diversion_total` in [Auction.lean](Ioverse/Auction.lean).
Count an outside alternative among survivors. Otherwise the accounted
gains fall short by $F s_0/(1-F)$, where $s_0$ was the outside share.

For example, shares are 35%, 25% and 20%, leaving 20% outside. Remove
products A and C at unchanged prices. Of their combined 55 percentage
points, B gains $55(25/45)=30.56$ points and the outside option gains
$55(20/45)=24.44$ points. Attributing all 55 points to B would overstate
recapture. If the survivor changes price, its weight can change as well.

From the repository root run
`Rscript --vanilla ci/check-horizontal-examples.R`. The
[example](../ci/check-horizontal-examples.R) compares simultaneous
removal in the [Logit share method](https://github.com/oligopod/antitrust/blob/5ec0ed92028519c05d018955a0822efaf9f38356/R/OutputMethods.R#L382)
with both orders of link removal using
[vertical's demand terms](https://github.com/oligopod/vertical/blob/f0bf7186323be4863d56f56a83265d1da750d4c6/R/VerticalDemand.R#L34).
Each step recomputes the shares. For nested demand, removal also changes
the inclusive weight of a nest, as explained in [Systems.md](Systems.md).

## Second-score auctions

[Auction.lean](Ioverse/Auction.lean) covers the flat, uniform-retention
cases in the [Logit](https://github.com/oligopod/antitrust/blob/5ec0ed92028519c05d018955a0822efaf9f38356/R/MarginsMethods.R#L545)
and [CES](https://github.com/oligopod/antitrust/blob/5ec0ed92028519c05d018955a0822efaf9f38356/R/MarginsMethods.R#L596)
methods for `calcMargins()`.

* **Logit.** Assume the signed price coefficient times the expected best-score
  gap equals $\log(t-f)-\log(t)$ and the gap equals win probability times
  conditional rent. Given the log quotient law, `second_score_logit` obtains
  $\log(1-F)/(\alpha F)$. The portfolio sum of product-level rents weighted by
  win probabilities recovers the expected gap.
* **CES.** For firm revenue share F, supply the model equation
  $(1-\gamma)(\log p-\log c)=\log(1-F)$ and define z by
  $(\gamma-1)\log z=\log(1-F)$. Given the relevant log product and injectivity
  laws, `ces_score_gap` proves $c=pz$ and the proportional margin $1-z$.

Use $0<F<1$, $\alpha<0$ for Logit and $\gamma>1$ with positive price and cost
for CES. The distributional derivation of the score gaps and the log laws
themselves lie outside these proofs.

## Vertical bargaining

[Vertical.lean](Ioverse/Vertical.lean) matches the upstream row of
[VerticalEquations.R](https://github.com/oligopod/vertical/blob/f0bf7186323be4863d56f56a83265d1da750d4c6/R/VerticalEquations.R)
and the participation calculation in
[VerticalEquilibrium.R](https://github.com/oligopod/vertical/blob/f0bf7186323be4863d56f56a83265d1da750d4c6/R/VerticalEquilibrium.R).
For an external link with sales share s, supplier retention r and retailer
bargaining weight $\lambda$, hold retail prices, quantities and disagreement
payoffs fixed in the transfer derivative. Let U and D be the supplier's and
buyer's portfolio gains over disagreement. Their derivatives are rs and
$-s$. For positive gains, positive sales and $0<\lambda<1$, the log Nash
first-order condition becomes

$$
(1-\lambda)rs/U-\lambda s/D=0
\quad\Longleftrightarrow\quad U-krD=0,
\qquad k=(1-\lambda)/\lambda.
$$

In `vertical_stationarity`, q is the vector of **removal minus agreement**
sales shares. The two parties hold upstream weights u and v and downstream
weights x and y, respectively. Assume the bargaining row uses
$a=u-rkv$ and $b=rky-x$. Lean verifies the implementation's retention
adjustment and shows the row residual is exactly $-(U-krD)$. Dividing by the
positive link share leaves its zeros unchanged. The mapping assumes these
ownership coefficients, including any adjustments for excluded links.
Integrated links with no bargaining disagreement use a separate rule.

For an isolated link the same condition implies
$w=\lambda c_u/r+(1-\lambda)(p-c_d)$, where p is retained retail price and
the two costs may include fixed scarcity rents. Feasible participation and a
joint solution for prices and transfers require separate checks.
