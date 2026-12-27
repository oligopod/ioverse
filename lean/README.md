# Economic identities in Lean

The proofs cover finite sums, first-order conditions and accounting in exact arithmetic.
They use Lean 4.24.0 and its standard library. The R packages do not require Lean.

## Reproduce the checks

From this directory with the pinned Lean toolchain on the path, run
`bash check.sh` with Python 3.9 or newer. The script builds the library and
checks each named theorem in [Audit.lean](Audit.lean) for dependencies outside
the three standard Lean axioms. Add new theorem names to the audit when extending
the library. Run `lake build` for compilation alone.

[Finite.lean](Ioverse/Finite.lean) defines sums, matrix products and the
transpose identity over any field implementing `Lean.Grind.Field`. Give each
product, plant or constraint a single index in the relevant list. Repeated
indices count repeatedly. Economic sign interpretations assume real-valued inputs.

## Stackelberg quantity competition

[Stackelberg.lean](Ioverse/Stackelberg.lean) checks the algebra behind
[the plant solver](https://github.com/oligopod/antitrust/blob/master/R/QuantitySolver.R).
For a unit change in one leader decision, let x denote the vector of free
follower responses, J the Jacobian of follower stationarity equations, A the
active capacity matrix, and b and h the corresponding direct changes in the
two blocks of equations. Let g measure leader profit exposure to the followers.

`constrained_adjoint` assumes the active set stays fixed and solutions satisfy

$$
Jx-A^T d\mu=-b,\quad Ax=-h,\qquad J^Tz+A^Tw=g,\quad Az=0.
$$

It proves that the direct marginal incentive plus the follower effect equals
the direct term minus $(z^Tb+w^Th)$. The derivation allows nonsymmetric J.
`follower_adjoint` covers the unconstrained case. Neither result proves
differentiability, existence, uniqueness, the entries of J, or the solver's
choice of active constraints. With unchanged binding capacity, a single good
cannot change output. Two goods can move in opposite directions.

`linear_followers` compares two interior outcomes under $P=a-bQ$, constant
firm-specific marginal costs, and independent single-product Cournot followers.
Summing their first-order conditions gives $\Delta P=-b\Delta L/(n+1)$
when $n+1$ is nonzero. With two followers and $b=1$ the slope is $-1/3$,
as in the [plant tests](https://github.com/oligopod/antitrust/blob/master/tests/testthat/test-plant-solver.R).
`leader_deviation` gives the exact profit change $-k(\Delta L)^2$ from a
stationary leader choice within the same regime, for $k=b/(n+1)$.

## Pricing, vertical ownership and tariffs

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

## Additional derivations and R checks

| Area | Proof scope and assumptions | Independent checks |
| --- | --- | --- |
| Multiproduct Logit and CES, second-score auctions and vertical bargaining | [Demand, diversion, score gaps and bargaining](Demand.md) | [Solved margins, diversion and transfers](../ci/check-demand-math.R) |
| Consumer welfare, multiproduct Cournot and circular production | [Baselines, inverse demand and productivity](Markets.md) | [Equivalent prices, profit gradients and block solves](../ci/check-market-proofs.R) |
| Coordination | [Grim Trigger thresholds, leadership and core-fringe conditions](Coordination.md) | [Discounted payoffs and incentives](../ci/check-coordination-math.R) |
| Bayesian models | [Change of variables, measurement error and the three-product simplex](Bayes.md) | [Numerical Jacobians and Stan source checks](../ci/check-bayes-math.R) |
| Financial models | [Solvency and liquidity pooling](Finance.md) | [Debt integration and pooling](../ci/check-finance-math.R) |

[Additional R checks](../ci/check-extra-math.R) accompany these proofs.

| Area | Proof scope and assumptions |
| --- | --- |
| [Nested Logit](Ioverse/Nested.lean) and [demand systems](Ioverse/Systems.lean) | [Conditional share responses, diversion, calibration, AIDS restrictions and linear demand](Systems.md) |
| [Merger screens and ownership](Ioverse/Screens.lean) | [Price pressure, cost reductions, asymmetric control and changes in concentration](Screens.md) |
| [Trade policy and indices](Ioverse/QuotaIndex.lean) | [Matched quota conditions and fixed-basket accounting](QuotaIndex.md) |
| [Bayesian decisions and bank pricing](Ioverse/Decisions.lean) | [Centered quality, decision losses and interior rate conditions](Decisions.md) |

Run each R script from the repository root using `Rscript --vanilla` with the
packages installed. The [Stackelberg check](../ci/check-stackelberg.R) tests the
price response for one, two, four and seven followers, including binding plants.
Run the mathematical checks separately from estimation and sampling.
