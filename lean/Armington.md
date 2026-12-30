# When does a tariff change producer prices?

Consider a tariff cut on steel. With upward-sloping competitive supply,
foreign producers need a higher net price to expand output. Under CES
monopolistic competition with constant marginal cost, the net price stays
fixed. Give competitive suppliers perfectly elastic supply and the two
models agree on the new prices and quantities. They can still disagree
about producer surplus.

[Section 232 comparison](https://oligopod.github.io/trade/articles/section232-supply.html) ·
[Independent R checks](../ci/check-armington.R)

## Prices and quantity limits

Write $h$ for the log change in the CES price index, $x$ for a source's
log buyer price change **minus** $h$, and $q$ for its log quantity change.
The source has log quality shift $a$, inverse supply elasticity $ρ≥0$
and log cost shift $g$ inclusive of the change in the gross duty factor.
For example, a 25% duty cut to 10% contributes $\log(1.10/1.25)$ to $g$.

With substitution elasticity $s>0$ and aggregate demand elasticity $d≤0$,
demand implies $q=a+dh-sx$. Without a binding limit, the producer receives
marginal cost, so $h+x=g+ρq$. If a quota or capacity caps the log quantity
change at $k$, the relative log price is

$$
x=\max\left\{\frac{g-h+ρ(a+dh)}{1+ρs},\frac{a+dh-k}{s}\right\}.
$$

[arm_price_rule](Ioverse/Armington.lean#L19) proves both directions. The
maximum implements demand, feasibility, a nonnegative net price gap above
marginal cost and zero gap whenever the cap is slack. The second term
drops out for an [unlimited source](Ioverse/Armington.lean#L47).
The model gives scarcity rents to sellers.

## Uniqueness and its limit

As $h$ rises the first term falls strictly. The second falls if $d<0$
and stays fixed if $d=0$. Therefore every relative price weakly falls.
At least one falls strictly if demand slopes down or one source has
slack at either solution.

For each active source with positive weight $w$, use the following
strictly increasing contribution to the index equation.

| Case | Contribution | Sum at equilibrium |
|---|---|---|
| $s<1$ | $w\exp((1-s)x)$ | 1 |
| $s=1$ | $wx$ | 0, with weights summing to one |
| $s>1$ | $-w\exp((1-s)x)$ | −1 |

Weights include any applicable quality changes. Given strict increase,
[arm_unique](Ioverse/Armington.lean#L151) proves that a second solution
must have the same index, buyer prices and quantities. This is a
uniqueness result conditional on a solution. Existence and floating-point
convergence require separate arguments.

With fixed aggregate demand and every source exactly at its cap, a
[common increase in prices](Ioverse/Armington.lean#L167) leaves all
quantities unchanged and raises rents. The R check constructs two such
solutions and verifies that the solver flags the ambiguity.

## Ownership and producer surplus

For a price-taking firm, regrouping sources leaves the equilibrium
equations unchanged. [arm_portfolio](Ioverse/Armington.lean#L178)
shows why no owner can gain by jointly changing outputs at those prices.
Convex costs bound each deviation by its marginal value. Only a capped
source can earn a positive marginal rent, and it cannot expand further.
This argument requires separate production costs and constraints. A
merger that changes costs or capacity changes the primitives.

In **levels**, let $Q$ denote sales, $p$ net price and $m$ inverse
supply. Since $t m'(t)=ρm(t)$, integration by parts yields

$$
PS=(p-m(Q))Q + m(Q)Q\frac{ρ}{1+ρ}.
$$

[arm_surplus](Ioverse/Armington.lean#L198) takes the elasticity identity,
integration by parts and scalar linearity of integration as premises.
At zero, extend the product $t m'(t)$ by zero. Values below zero are
irrelevant and can be set to zero. With slack capacity and finite supply
elasticity $e=1/ρ$, surplus is $pQ/(1+e)$. Flat supply leaves only the
scarcity term.

## Monopolistic competition in a network

A supplier quotes $w$ at unit cost $c$. The buyer pays $Gw+b$, with
$G>0$ the gross ad valorem factor and $b$ a specific duty. The supplier
takes the demand index and buyer activity as given. At an interior optimum
with positive sales, $q+(w-c)q'=0$.

| Demand | Perceived slope divided by sales | Optimal quote |
|---|---|---|
| Logit | $-αG$ | $c+1/(αG)$ |
| CES | $-sG/(Gw+b)$ | $(sc+b/G)/(s-1)$ |

[Moncom.lean](Ioverse/Moncom.lean) derives the quotes from the slopes.
For $α>0$ or $s>1$, compare any feasible alternative quote with positive
delivered price to the candidate. Given the fixed-index demand ratios
and the tangent bounds $\exp(z)≥1+z$ and $t^s≥1+s(t-1)$ for $t>0$,
Lean proves that the alternative earns weakly less perceived profit.
This checks individual incentives under the stated conduct assumption.
It leaves uniqueness of a whole network equilibrium open.

## Which purchases does a change of model preserve?

For Armington, CES monopolistic competition and CES Bertrand, suppose
buyers spend a fixed amount $B$ entirely on the observed sources.
Let $p_i$ be the duty-inclusive price and $q_i$ the fitted quantity.
Set the CES coefficient to $v_i = k q_i p_i^s$ for any common $k > 0$.
The spending weight $v_i p_i^{1-s}$ then equals $k p_i q_i$, and the
weights sum to $kB$. Dividing each spending allocation by its buyer
price recovers $q_i$.

[arm_ces_purchases](Ioverse/Moncom.lean#L102) proves the normalization
step with $h_i = p_i^{s-1}$ represented by a nonzero factor. It makes
no claim about strategic optimality or what happens after a duty change.
The R check independently reconstructs weights and tests the pricing
conditions, including a multiproduct Bertrand firm's profit derivatives.

## When the two models agree

Set $b=0$. The CES net quote is $sc/(s-1)$ before and after any ad
valorem tariff change. Calibrate flat competitive supply to that same
baseline **net price**. With unchanged costs, no binding constraints
and the same gross tariff factors, buyer prices coincide. With the same
products, CES weights, substitution elasticity and fixed expenditure,
[arm_moncom_equivalence](Ioverse/Moncom.lean#L40) gives the same quantities
as well. The proof works for any common expenditure-weight function with
well-defined positive prices and total weight.

The implied marginal costs differ. At a net price of one, competitive
marginal cost is one and the monopolistic competitor's cost is $1-1/s$.
Matching prices alone cannot identify the welfare change.

## Reproduce the numerical comparisons

Run `Rscript --vanilla ci/check-armington.R` from the repository root
with trade 0.9.1.9017 and vertical 0.3.1.9038 or later. The script
solves simultaneous buyer-price equations from three starting points,
integrates marginal cost, changes ownership, maximizes perceived profit
directly and compares both models to CES expenditure allocations for
steel and aluminum. These checks complement the [56 USITC comparisons](../ci/check-section232.R)
for the separate 33-industry calculation.
