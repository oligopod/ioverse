# Can one firm profitably deviate?

[Lean proofs](Ioverse/Optimality.lean) · [Independent checks](../ci/check-optimality.R)

A zero derivative alone says little about the gain from a large change.
Here the shape of demand or the technology gives a bound on that gain.
The results compare one firm's profit with every feasible deviation
satisfying the stated hypotheses. Establishing an equilibrium requires
checking every firm. Existence, uniqueness and convergence are separate
questions.

## Simultaneous price changes

Consider a fully controlled portfolio with constant unit costs, unit
revenue retention and fixed rivals. Write $w_i$ for product mass, $m_i$
for margin and $B$ for the combined mass of rivals and any outside good.
Profits $V$ at the proposed prices and $U$ after changing any number of
own prices satisfy

$$
V(B+\sum_i w_i)=\sum_i w_i m_i,\qquad
U(B+\sum_i v_i)=\sum_i v_i n_i ,
$$

where $v,n$ denote the new masses and margins. With positive denominators,
subtracting the equations gives

$$
(V-U)(B+\sum_i v_i)
=\sum_i [w_i(m_i-V)-v_i(n_i-V)].
$$

Thus it suffices for every term in brackets to be nonnegative.
`portfolio_best_response` proves this implication. The following two
applications use the [portfolio first-order conditions](Demand.md#multiproduct-bertrand)
underlying [antitrust margins](https://github.com/oligopod/antitrust/blob/bd9397cafdcda9a10615737699e213ffeaddde50/R/MarginsMethods.R#L93-L165).

**Flat Logit.** Fix market size. Profit is per potential customer,
$m_i=p_i-c_i$ and $n_i=r_i-c_i$, where $r_i$ is the new price. Let
$-a<0$ be the common price slope. At an interior stationary point,
$a(m_i-V)=1$, so $a(n_i-V)=1+a(r_i-p_i)$. The exponential inequality
$e^x\ge 1+x$ implies

$$
w_i=v_i e^{a(r_i-p_i)}\ge v_i[1+a(r_i-p_i)] .
$$

Dividing by $a$ gives the required bound. `logit_global_response` checks
this argument given the support inequality and first-order condition.

**CES.** Fix total expenditure and use profit per unit of expenditure.
Prices are positive, $m_i=1-c_i/p_i$, $n_i=1-c_i/r_i$ and $t_i=r_i/p_i$.
With elasticity $\gamma>1$, $v_i=w_i t_i^{1-\gamma}$. Stationarity gives
$\gamma(m_i-V)=1-V$. Nonnegative costs and nonnegative outside mass imply
$V\le 1$, hence $m_i-V\ge 0$. Since $t_i(1-n_i)=1-m_i$,

$$
t_i(n_i-V)=[1+\gamma(t_i-1)]\,(m_i-V).
$$

Convexity gives $t_i^\gamma\ge 1+\gamma(t_i-1)$. Multiply by $v_i(m_i-V)$
and divide by $t_i$ to obtain the bound. `ces_global_response` takes the
power inequality in mass units and the sign condition as hypotheses.
Neither proof formalizes the underlying calculus.

**Example.** Start with prices $(2,2.5,3)$ and merge products 1 and 2.
The script fixes product 3 at its solved price. It independently maximizes
the merged firm's reconstructed profit over both prices and checks the
exact loss decomposition at 16 joint deviations per model.

| Demand | Initial shares | Slope or elasticity | Merged prices | Normalized profit |
| --- | --- | ---: | --- | ---: |
| Logit | .30, .25, .20 | −2 | 2.193848, 2.741468 | .408134 |
| CES | .40, .35, .25 | 3 | 2.651355, 3.434273 | .382820 |

## Plant capacity and follower responses

One plant supplies several markets with nonnegative quantities $q_i$,
$\sum q_i\le K$. At alternative feasible output $y$, assume residual
prices change by $r_i-p_i=-b_i(y_i-q_i)$ with $b_i\ge 0$.
Let $c$ support total cost at the proposed quantity, so that the cost
increase is at least $c\sum_i(y_i-q_i)$. Suppose the capacity multiplier
$\lambda\ge 0$ vanishes at slack capacity and $p_i-b_iq_i\le c+\lambda$
with equality whenever $q_i>0$. Expanding revenue gives

$$
\Delta\pi \le \lambda\sum_i(y_i-q_i)-\sum_i b_i(y_i-q_i)^2 \le 0 .
$$

`capacity_best_response` verifies the final profit comparison. It allows
output to move between markets, including movement to a previously idle
market. The sufficient conditions apply to separate affine residual
demands and a common convex plant cost. Cross-market price effects or
common ownership across multiple plants can require different conditions.

For Cournot with linear inverse demand and a fixed rival, the relevant
slope is the market slope in absolute value. For Stackelberg with $n$
independent interior constant-cost followers it is $b/(n+1)$ by
[the follower response](Ioverse/Stackelberg.lean). This reduction applies
only where that response continues to hold. The
[plant solver](https://github.com/oligopod/antitrust/blob/bd9397cafdcda9a10615737699e213ffeaddde50/R/QuantitySolver.R#L4-L37)
uses the local response.

**Examples.** In two Cournot markets with prices $10-Q_1$ and $8-Q_2$,
unit cost 2 and a plant capacity of 2, the plant supplies $(4/3,2/3)$.
The multiplier is 2. The script checks the loss at 231 allocations.
With price $14-Q$, unit cost 2 and two unconstrained followers, each
follower supplies $(12-L)/3$ throughout the feasible leader range $[0,4]$.
The leader chooses 4 and the multiplier is $4/3$.

## When a local check can pass

Keep $14-Q$ and cost 2, but use **one** follower with capacity 3.25 and
a leader with capacity 7. The follower supplies
$\min(3.25,(12-L)/2)$. The two pieces meet at $L=5.5$.
At $L=6$ the follower is unconstrained and the leader earns 18.
At $L=4.375$ the follower is constrained and the leader earns 19.140625.
The [original local equilibrium checks](https://github.com/oligopod/antitrust/blob/bd9397cafdcda9a10615737699e213ffeaddde50/R/Equilibrium.R#L164-L185)
pass at the first candidate in antitrust 1.0.1.9021. Applying the same
affine slope across the threshold would miss the gain of 1.140625.

```r
library(antitrust)
fit <- calibrate("linear", "stackelberg", prices = 5, quantities = matrix(c(6,3)),
  margins = matrix(.6,2,1), cost = rep("constant",2), ownerPre = LETTERS[1:2],
  isLeaderPre = matrix(c(TRUE,FALSE)))
game <- simulate(fit, counterfactual(capacity = c(7,3.25)))
print(game@quantityPost)
print(checkEquilibrium(game))
profit <- function(L) (12-L-pmin(3.25,(12-L)/2))*L
profit(c(6,4.375))
```

Starting with antitrust 1.0.1.9022, the [single-market solver](https://github.com/oligopod/antitrust/blob/822c2a0809f6775a4b5fd6beade7f6decab824c8/R/QuantitySolver.R#L70)
selects the second candidate. For inverse demand $p=a-bQ$, $b>0$, and
marginal cost $c_i+d_i q_i$, $d_i\ge 0$, follower $i$ supplies
$\min(K_i,\max(0,(p-c_i)/(b+d_i)))$. Subtracting all follower quantities
from $(a-p)/b$ gives the leader commitment that induces price $p$.
This relation is strictly decreasing and piecewise affine. The solver
checks the feasible optimum of each quadratic profit segment including
its endpoints. The `leader_deviation` diagnostic compares attainable
profit to the profit at the stored commitment with followers reoptimized.

This comparison covers one active leader and independent followers
in one linear market with built-in constant or increasing linear marginal
costs. Input markets with constant marginal values can reverse prices and
values. With shared ownership, multiple leaders, custom costs or joint
capacity across markets, continue to check feasible deviations separately.
The Lean proof above applies within each affine segment. The R checks
exercise selection between segments.
