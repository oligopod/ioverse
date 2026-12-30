# Pricing, vertical ownership and tariffs

[Pricing.lean](Ioverse/Pricing.lean) proves the following results.

* **Multiproduct Bertrand.** The profit change along an affine price and
  quantity path has a linear and a quadratic term. For a price change of
  product j, put j first and list every other product once. With unit own
  weight, the linear coefficient is own sales plus the ownership-weighted
  sum of margins times quantity slopes. For nonlinear demand this describes
  the tangent problem. The exact finite change requires affine quantities
  and constant marginal cost.
* **Vertical integration.** A one-for-one internal input transfer cancels
  from combined profits when both tiers use the same weights. At fixed
  transfer prices the additional pricing incentive is upstream margin
  times the downstream quantity response summed across affected products.
  This leaves bargaining and price-equilibrium selection open.
* **Trade.** The statutory rate d implies retention $1/(1+d)$, with the
  economic restriction $d>-1$. For each nonzero retention rate r, physical
  margin $rp-c$ equals $r(p-c/r)$. Mixed rates remain inside the weighted
  sum. Adding government receipts recovers the full accounting margin at
  the same prices and quantities. This identity makes no claim about
  welfare across equilibria.

These proofs check the stated equations. Independent R tests remain necessary
for dispatch, calibration, economic inputs, numerical convergence and the
mapping from package objects to these equations.

See [vertical production networks](Network.md) for flow derivatives,
portfolio incentives and the equivalence of recursive and simultaneous
clearing on a DAG. Run `Rscript --vanilla ci/check-network-math.R` from
the repository root for the numerical checks.

[Back to the economic results](README.md)
