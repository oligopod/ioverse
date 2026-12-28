# Consumer welfare, Cournot incentives and circular production

## Welfare and changes in product quality

[Welfare.lean](Ioverse/Welfare.lean) follows the output-market sign in
[CVMethods.R](https://github.com/oligopod/antitrust/blob/41421e969e1fc2d87a51c7fcbd25659b8940f302/R/CVMethods.R).
Positive compensation means a loss for buyers. Evaluate each state on its
own products, prices and quality. In a Logit draw with signed slope
$\alpha<0$, compensation per buyer is $(V_1-V_0)/\alpha$ for log inclusive
values $V$. If $V_*$ applies the new quality at old prices and availability,
`welfare_baseline` proves the amount lost by substituting $V_*$ for $V_0$,
including fixed population and draw weights. It is the direct quality effect
$(V_*-V_0)/\alpha$ aggregated across draws. This is the baseline problem in
[issue 4](https://github.com/oligopod/ioverse/issues/4).

For a within-nest weight multiplier $k>0$ and dissimilarity $\sigma>0$,
`logit_quality_price` gives the equivalent price change
$\sigma\log(k)/\alpha$. For BLP the equivalent price can vary by draw.
`active_equivalence` and `draw_equivalent_price` preserve the post-state
inclusive value and compensation for equal active weights.
`entry_exit_cv` checks both signs when adding a positive weight to one nest
and reversing that change, with other weights fixed. It assumes increasing
nest and log functions and positive initial total mass. Repricing can change
the sign of the overall counterfactual.

For nested CES the within-nest price factor is $k^{1/(1-\sigma)}$ with
positive prices and $\sigma\ne 1$. The proof assumes the corresponding
power identities. With positive unit expenditure indices $P$, compensation
is $B(P_1/P_0-1)$ for initial budget $B$. The second step of a chained
comparison requires budget $B P_*/P_0$ to buy the original utility at
intermediate prices. Lean verifies this rebasing algebra. Evaluation of
logs, powers, choice sets and expenditure indices remains in R.

## Multiproduct Cournot

[Cournot.lean](Ioverse/Cournot.lean) uses an interior output decision, fixed
active products, unit retention and normalized ownership weights $a_j=1$
for focal product $j$. Let $K_{ij}=\partial p_i/\partial q_j$.
Given a left inverse of the direct demand Jacobian, the price response is
$K\,dq$. For constant marginal costs and affine inverse demand, changing
$q_j$ by $t$ changes portfolio profit by exactly

$$
t\left(p_j-c_j+\sum_i a_i q_i K_{ij}\right)+t^2K_{jj}.
$$

For nonlinear inverse demand the linear coefficient describes the tangent.
The column of $K$ matters even when ownership is symmetric. No general
invertibility, optimality or validity of a generalized inverse is assumed
by the profit expansion.

For the [Logit and CES margins](https://github.com/oligopod/antitrust/blob/41421e969e1fc2d87a51c7fcbd25659b8940f302/R/MarginsMethods.R),
let $v_i=dq_i/q_i$ for positive quantities. Given
$v_i=-b u_i+c\sum_j s_j u_j$, set $S=\sum_i s_i$ and $A=\sum_i a_i s_i$.
For nonzero $b$ and $b-cS$, the proofs recover each price response, then
derive the stationary margin for the focal direction $v_j=1/s_j$ and
$v_i=0$ elsewhere, with $s_j>0$.

$$
u_i=-\frac{v_i+c\sum_j s_j v_j/(b-cS)}b,
\qquad m=\frac1b+\frac{cA}{b(b-cS)}.
$$

| Model | Shares | Price change $u_i$ | Coefficients | Margin $m$ |
| --- | --- | --- | --- | --- |
| Logit | Quantity | $dp_i$ | $b=c=-\alpha>0$ | Level margin with positive outside share |
| CES | Expenditure | $dp_i/p_i$ | $b=\gamma$, $c=\gamma-1$ | Lerner index at fixed expenditure |

## Productive circular blocks

[Productivity.lean](Ioverse/Productivity.lean) extends the physical
[network clearing results](Network.md) to loops. Enumerate all products
once. At fixed nonnegative requirements $H$, suppose there is a vector
$r>0$ with $Hr<r$ componentwise. Then for **every** final demand $y$
there is a unique solution to $q=y+Hq$. If $y\ge 0$, then $q\ge 0$.
Signed right-hand sides also cover the linear system for quantity changes.

Eliminating product $k$ has a positive pivot $1-H_{kk}$. The remaining
coefficients become $H_{ij}+H_{ik}H_{kj}/(1-H_{kk})$. The proof checks
that the same weights certify this smaller sum and that the reduced
equations recover the original quantities. Induction completes the result.

[The block solver](https://github.com/oligopod/vertical/blob/f0bf7186323be4863d56f56a83265d1da750d4c6/R/CircularFlows.R#L28-L53)
computes a candidate from $(I-H)r=\mathbf{1}$ and checks positivity and
strict slack. A unit self-loop at positive final demand has no solution.
At zero demand the same loop admits every output. This illustrates the
need for strictness. The proof concerns the realized matrix. It does not
verify floating-point tolerances, the search for uniform weights across
sourcing choices or existence of strategic price equilibria.

### How sensitive is output near the boundary?

Run `Rscript --vanilla ci/check-network-examples.R` from the repository
root. In the [two-sector example](../ci/check-network-examples.R), each
sector uses $a$ units of the other per unit of output. Final demand is
one unit of the first product. Substituting $q_2=a q_1$ into $q_1=1+a q_2$
gives $q=(1,a)/(1-a^2)$. The script compares both output levels and
derivatives from `.sc_clear()` to these closed forms.

The solver's pointwise margin $1-\max_i (Hr)_i/r_i$ equals $1-a$ here.
Summing output in common physical units gives $1/(1-a)$, with slope
$1/(1-a)^2$ as both requirements rise together.

| Requirement $a$ | Margin | Total output | Slope |
| ---: | ---: | ---: | ---: |
| 0.50 | 0.50 | 2 | 4 |
| 0.90 | 0.10 | 10 | 100 |
| 0.99 | 0.01 | 100 | 10,000 |

All three systems clear uniquely. At 0.99, a small error in required
inputs can nevertheless move the estimate substantially. The margin
describes production at fixed requirements. Its size alone cannot
establish robustness to a change in sourcing or prices.

## Numerical checks

From the repository root run `Rscript --vanilla ci/check-market-proofs.R`
with antitrust and vertical installed. The checks cover separate quality
baselines, expenditure rebasing, heterogeneous draws, entry and exit,
finite differences of direct demand, asymmetric ownership, a nonsymmetric
affine price system and productive and nonproductive circular blocks.
