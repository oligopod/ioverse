# Economic results verified in Lean

How much would costs have to fall for a merger to leave prices unchanged?
Start with [compensating cost reductions](Screens.md#pressure-and-compensating-costs).
The proof checks the firms’ incentives at the original prices. The
[worked example](https://oligopod.github.io/antitrust/articles/Workflow.html)
applies those savings and solves for prices again. A separate question
is whether the firms could achieve those savings.

Lean checks each mathematical step against the stated assumptions. Browse
**33 economic results and four statistical derivations** by package, or
[trace a result to code, checks and examples](Evidence.md).
[Ten extensions](#ten-extensions) explore additional assumptions.

[antitrust](#antitrust) · [vertical](#vertical) · [coordination](#coordination) ·
[trade](#trade) · [financial](#financial) · [antitrustBayes](#antitrustbayes) ·
[competitiontoolbox](#competitiontoolbox) · [Run the checks](#reproduce-the-checks)

## antitrust

### Pricing, conduct and welfare

1. **Multiproduct Bertrand.** A price increase affects profit through own sales
   and the margins on every product whose sales respond. Under full common
   ownership and unit retention, the Logit markup is $1/[a(1-S)]$ for absolute
   price sensitivity $a$ and firm share $S$. [Logit and CES margins](Demand.md#multiproduct-bertrand)
2. **Multiproduct Cournot.** A quantity change affects the prices of every
   product in the portfolio. The incentive uses the corresponding **column**
   of the inverse demand Jacobian. [Inverse responses and margins](Markets.md#multiproduct-cournot)
3. **Consumer welfare.** Using new quality in the baseline removes the direct
   quality gain from compensation. With other weights fixed, adding a
   positive-weight choice lowers required compensation for a buyer with a
   negative price slope. [Quality, entry, exit and expenditure rebasing](Markets.md#welfare-and-changes-in-product-quality)
4. **Quantity leadership.** A leader can account for follower responses by
   solving a transposed system, even with binding capacity, provided the
   active constraints stay fixed. [Constrained responses](#stackelberg-quantity-competition)
5. **Linear Stackelberg competition.** With inverse demand $P=a-bQ$ and $n$
   independent interior followers, a unit increase in leader output lowers
   price by $b/(n+1)$. [Leader profit and follower responses](#stackelberg-quantity-competition)
6. **Second-score auctions.** Given the model's expected score gaps, the
   proofs recover conditional rents for Logit and proportional margins for
   CES. [Score gaps and rents](Demand.md#second-score-auctions)

### Demand, substitution and calibration

7. **Product removal.** Under proportional diversion, surviving alternatives
   absorb the full removed share when the denominator includes every remaining
   option, including any outside good. [Removal and diversion](Demand.md#product-removal)
8. **Nested Logit substitution.** Within-nest and across-nest responses differ.
   A discrete removal also changes the inclusive weight of the affected nest.
   [Derivatives and removal](Systems.md#nested-logit)
9. **Nested Logit calibration.** Given the price slope, shares and own elasticity,
   the nesting parameter follows when the denominator is nonzero. A singleton
   nest cannot identify it this way. [Calibration equation](Systems.md#nested-logit)
10. **AIDS restrictions.** Zero column and row sums imply adding-up and homogeneity,
    respectively. Symmetric slopes imply compensated symmetry.
    [Budget-share restrictions](Systems.md#budget-share-and-linear-systems)
11. **PCAIDS calibration.** Budget-share diversion from $j$ to $i$ is
    $s_i/(1-s_j)$. An own elasticity and market elasticity anchor the reference
    slope. [Proportional shares and calibration](Systems.md#budget-share-and-linear-systems)

### Merger screens

12. **Pricing pressure.** At fixed prices and demand slopes, diversion-weighted
    margins measure the change in the Bertrand profit derivative after scaling
    by the own slope. [UPP and GUPPI](Screens.md#pressure-and-compensating-costs)
13. **Compensating cost reductions.** A system of diversion equations gives
    the savings required to restore stationarity at the original prices.
    [CMCR and the two-product solution](Screens.md#pressure-and-compensating-costs)
14. **Partial ownership.** Changes in modified HHI split into an ownership
    effect at fixed shares and terms due to share changes. The transpose
    convention matters with asymmetric control. [Ownership weights and MHHI](Screens.md#ownership-and-concentration)

## vertical

1. **Vertical integration.** Internal transfers cancel when both tiers use
   the same weights. The integrated pricing incentive includes the upstream
   margin on the change in downstream sales. [Transfer accounting](Network.md#what-a-retailer-gains-from-integration)
2. **Bargaining.** With positive gains and an interior bargaining weight, the
   Nash condition links the two parties' portfolio gains. For one isolated
   link it gives the transfer price directly. [Bargaining equations](Demand.md#vertical-bargaining)
3. **Flow responses.** For requirements $H$, output $q$ and final demand $y$,
   changes satisfy $(I-H)dq=dy+(dH)q$. This includes changes in sourcing.
   [Shipment and output derivatives](Network.md#from-final-sales-to-shipments)
4. **Portfolio profits.** Given each buyer's sourcing envelope, the portfolio
   gradient accounts for both seller receipts and buyer expenditures, including
   shared quotes and tariff wedges. [Profit gradients](Network.md#from-invoices-to-a-portfolio-incentive)
5. **Acyclic production.** Working back from final buyers gives the unique
   simultaneous solution for output and its local response on a ranked DAG.
   [Recursive clearing](Network.md#when-recursion-suffices)
6. **Circular production.** If $H$ is nonnegative and some positive vector
   $r$ satisfies $Hr<r$ componentwise, physical output is unique and exists
   for every final demand. Nonnegative demand gives nonnegative output.
   This conclusion holds at fixed requirements. [Productivity certificate](Markets.md#productive-circular-blocks)

## coordination

1. **Grim trigger.** The critical discount factor is a lower bound if deviation
   pays more than punishment. The inequality reverses if deviation pays less.
   [Thresholds and ties](Coordination.md#grim-trigger-and-price-leadership)
2. **Portfolio incentives.** The firm-level threshold includes profits from
   products outside the agreement. With different discount factors, discount
   product payoffs before summing. [Firm incentives](Coordination.md#grim-trigger-and-price-leadership)
3. **Price leadership.** The incentive calculation separates the immediate
   deviation gain from the discounted loss. The Logit best-response equations
   imply equal markups within a fully controlled portfolio.
   [Leadership pricing](Coordination.md#price-responses-and-core-fringe-markups)
4. **Core and fringe.** Under Logit and CES, the reduced pricing and quantity
   conditions give strategic core markups and their price-taking limits.
   [Four markup formulas](Coordination.md#price-responses-and-core-fringe-markups)
5. **Conduct comparison.** At common Logit slopes and fixed positive firm and
   outside shares, the Cournot markup exceeds the Bertrand markup exactly when
   the outside share is below one minus the firm's share.
   [Markup ordering and a refit](Coordination.md#when-is-the-cournot-markup-higher)

## trade

1. **Tariff incidence in the accounts.** Adding government receipts to the
   seller's retained margin recovers the full margin at the same prices and
   quantities. [Retention and revenue](QuotaIndex.md#what-the-seller-retains)
2. **Binding quotas.** For a single-product importer with constant marginal
   cost $c$, a matched statutory tariff $d$ implies a local quota shadow value
   of $dc$. The duty collected per unit can differ.
   [Quota rents and tariff wedges](QuotaIndex.md#the-value-of-one-more-unit)
3. **Price indices.** A fixed-basket change equals a weighted average of
   product price relatives. Changing the basket distinguishes Paasche from
   Laspeyres. [Price indices](QuotaIndex.md#price-indices)

## financial

1. **Solvency and shares.** The solvency cutoff determines the contributing
   states. Higher participation receives more weight in the adjusted share.
   [Survival weighting](Finance.md#how-debt-changes-measured-shares)
2. **Debt selection.** At fixed positive single-market profit and fixed
   conditional shares, increasing debt weakly raises the adjusted share
   while positive solvent mass remains. [Truncation](Finance.md#how-debt-changes-measured-shares)
3. **Liquidity pooling.** At fixed rates, with common shocks and common
   quadratic cost curvature, pooling weakly reduces expected shortfall costs.
   Both offsetting gaps and unequal gaps per asset contribute.
   [Savings decomposition](Finance.md#when-pooling-saves-money)
4. **Bank pricing.** Interior loan and deposit spreads reflect other products
   held by the same owner and the opposite effects of loan and deposit
   volumes on funding needs. [Rate incentives](Decisions.md#bank-rate-game)

## antitrustBayes

**Merger decisions.** For positive false-positive and false-negative costs
$F$ and $N$, challenging is strictly cheaper when the posterior probability
of harm exceeds $F/(F+N)$. The package clears ties.
[Decision rule and regret](Decisions.md#decisions-and-regret)

### Four statistical derivations

1. **Variance decomposition.** The total scale and variance fraction determine
   the two shock scales and the Jacobian adjustment.
   [Scale transformation](Bayes.md#total-scale-and-variance-fraction)
2. **Share and margin transformations.** Log contrasts eliminate a common
   scale. The proof gives the three-product share Jacobian and the derivative
   of the log inverse margin. [Response coordinates](Bayes.md#relative-shares-and-observed-margins)
3. **Measurement error.** Conditioning on the margin residual gives the
   demand shock's conditional shift and residual variance, including
   independent measurement noise. [Gaussian factorization](Bayes.md#conditional-gaussian-likelihood)
4. **Centered latent quality.** Completing the square on the sum-zero
   subspace gives the conditional mean and marginal quadratic. The R checks
   separately compare log determinants. [Quality block](Decisions.md#collapsing-a-quality-block)

## competitiontoolbox

The interface delegates economic calculations to the underlying packages.
The results above apply to the corresponding models. The Lean audit does
not cover interface behavior.

## Ten extensions

These results strengthen or delimit earlier claims. Each linked guide gives
the assumptions, the package calculation and a worked example. The R checks
exercise specific cases. Lean checks the stated mathematical implications.

| Package | Question and worked example | Representative proof | R check |
| --- | --- | --- | --- |
| antitrust | [How do markdowns and supplier compensation work when a payment crosses zero?](InputWelfare.md#signed-input-payments) | [Input markdown](Ioverse/InputWelfare.lean#L31) | [Rates and supplier welfare](../ci/check-input-welfare.R) |
| antitrust | [Can changing multiple Logit or CES prices together raise profit?](Optimality.md#simultaneous-price-changes) | [Portfolio comparison](Ioverse/Optimality.lean#L23) | [Joint deviations](../ci/check-optimality.R) |
| antitrust | [How does heterogeneity affect price responses and compensation?](InputWelfare.md#heterogeneous-logit) | [Draw aggregation](Ioverse/InputWelfare.lean#L48) | [Share derivatives and compensation](../ci/check-input-welfare.R) |
| antitrust | [What score distribution gives the portfolio rent?](ScoreDistributions.md#from-maxima-to-rent) | [Maximum and rent](Ioverse/ScoreDistributions.lean#L49) | [Logit and CES integrals](../ci/check-score-distributions.R) |
| antitrust | [Can expected rent differ by winning bid in a nested auction?](ScoreDistributions.md#nested-diversion-and-portfolio-payments) | [Total payment](Ioverse/ScoreDistributions.lean#L123) | [Joint and conditional payments](../ci/check-score-distributions.R) |
| antitrust | [When does a capacity check bound gains from a large quantity change?](Optimality.md#plant-capacity-and-follower-responses) | [Plant profit](Ioverse/Optimality.lean#L101) | [Reallocation and leadership](../ci/check-optimality.R) |
| antitrust | [When can welfare changes be added across steps?](InputWelfare.md#sequential-compensation) | [CES rebasing](Ioverse/InputWelfare.lean#L112) | [Paths and endpoints](../ci/check-input-welfare.R) |
| vertical | [Which transfers cancel after a change in control?](VerticalControl.md#control-across-both-tiers) | [Linked stakes](Ioverse/VerticalControl.lean#L13) | [Portfolio derivatives](../ci/check-vertical-control.R) |
| vertical | [When is an agreement feasible and how do prices respond to cost changes?](VerticalControl.md#disagreement-and-participation) | [Participation](Ioverse/VerticalControl.lean#L91) and [pass-through](Ioverse/VerticalControl.lean#L121) | [Removal gains and cost shocks](../ci/check-vertical-control.R) |
| antitrustBayes | [How does the share density change with any number of products?](ShareVolume.md) | [Helmert volume](Ioverse/ShareVolume.lean#L63) | [Free-share derivatives](../ci/check-share-volume.R) |

A [capacity counterexample](Optimality.md#when-a-local-check-can-pass)
shows why a passing local diagnostic can miss a profitable deviation.
The [nested auction example](ScoreDistributions.md#independent-numerical-checks)
shows why a correct portfolio payment can conceal bid-level differences.

## Stackelberg quantity competition

[Stackelberg.lean](Ioverse/Stackelberg.lean) checks the algebra behind
[the plant solver](https://github.com/oligopod/antitrust/blob/5ec0ed92028519c05d018955a0822efaf9f38356/R/QuantitySolver.R).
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
as in the [plant tests](https://github.com/oligopod/antitrust/blob/5ec0ed92028519c05d018955a0822efaf9f38356/tests/testthat/test-plant-solver.R).
`leader_deviation` gives the exact profit change $-k(\Delta L)^2$ from a
stationary leader choice within the same regime, for $k=b/(n+1)$.

### Why a binding plant can still matter

Run `Rscript --vanilla ci/check-stackelberg.R` from the repository root.
In the one-good example, a unit increase in leader output lowers price
by $1/3$ with two free followers. If one follower stays at capacity, the
other can absorb half the change and price falls by $1/2$. Both comparisons
use the same active set before and after the leader's cost change.

Now let one follower make two goods at unit cost 2 with total capacity 3.
For leader quantities $L$ and follower quantities $q$, prices are
$14-L_1-q_1$ and $16-2(L_2+q_2)$. At $L=(3,1.5)$ the follower equates
marginal profits $9-2q_1$ and $11-4q_2$. Capacity binds at
$q=(5/3,4/3)$ with a positive shadow value of $17/3$.
While the same constraint binds,

$$
q_1=(14-L_1-16+2L_2+4\cdot 3)/6,\qquad q_2=3-q_1.
$$

Raising $L_1$ by one unit shifts $1/6$ of a unit of follower output to
market 2. The leader therefore earns marginal revenue
$28/3-3(5/6)-1.5(1/3)=19/3$ in market 1, including the price change on its
other sales. The corresponding calculation in market 2 gives
$31/3-3(1/3)-1.5(4/3)=22/3$. The script compares both values with
`.plant_mr()` and with revenue differences after independently maximizing
the follower's profit along the capacity line. A fixed total does not
imply fixed sales in either market. A change of active set would require
a new response calculation.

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

## Reproduce the checks

The [audit](Audit.lean) counts 179 named theorems, including intermediate steps, special cases and shared algebra.

The proofs use exact arithmetic with Lean 4.24.0 and its standard library.
The R packages do not require Lean.

From this directory with the pinned Lean toolchain on the path, run
`bash check.sh` with Python 3.9 or newer. The script builds the library and
checks each named theorem in [Audit.lean](Audit.lean) for dependencies outside
the three standard Lean axioms. Add new theorem names to the audit when extending
the library. Run `lake build` for compilation alone.

[Finite.lean](Ioverse/Finite.lean) defines sums, matrix products and the
transpose identity over any field implementing `Lean.Grind.Field`. Give each
product, plant or constraint a single index in the relevant list. Repeated
indices count repeatedly. Economic sign interpretations assume real-valued inputs.

### Derivations and numerical checks

| Area | Proof scope and assumptions | Independent checks |
| --- | --- | --- |
| Multiproduct Logit and CES, second-score auctions and vertical bargaining | [Demand, diversion, score gaps and bargaining](Demand.md) | [Solved margins, diversion and transfers](../ci/check-demand-math.R) |
| Production networks | [Flow derivatives, ownership and recursive clearing](Network.md) | [Material balance, shipment derivatives and profit gradients](../ci/check-network-math.R) |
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
price response for one, two, four and seven followers, including binding plants, and
checks the leader’s marginal revenues when a follower shares capacity
across goods. The [worked examples](../ci/README.md#worked-checks-for-economic-assumptions)
also cover removal, cost savings, changes in supply routes and Bayesian decisions.
Run the mathematical checks separately from estimation and sampling.
