# Control, disagreement and vertical pass-through

[VerticalControl.lean](Ioverse/VerticalControl.lean) treats a retail price
decision, a bilateral transfer and a cost shock as separate experiments. The
[reproduction script](../ci/check-vertical-control.R) runs each against
`vertical` with ordinary Bertrand pricing, unit revenue retention, fixed
unit costs within each pricing decision and an outside option.

## Control across both tiers

For retail decision $i$, let $C_{ki}$ be investor $k$'s control weight.
Let $U_{kj},D_{kj}$ be its financial stakes in supply and retail on link $j$.
Use one row per investor. With positive own retail exposure
$z_i=(C^\top D)_{ii}$, define

$$
u_{ij}= (C^\top U)_{ij}/z_i,\qquad
d_{ij}= (C^\top D)_{ij}/z_i.
$$

The upstream and downstream margins are $m^u=w-c^u$ and $m^d=p-w-c^d$.
`linked_control` expands the control-weighted sum of both profit streams
per sale into $u_{ij}m^u_j+d_{ij}m^d_j$. Using the same denominator keeps
relative stakes intact even if the retailer owns none of its own supplier.
The [own weight](Ioverse/Screens.lean) $d_{ii}$ equals one.
`sole_controller` reduces each cross-product to the controlling firm's
row under exclusive control. With unit stakes this gives an owner match
between the retailer of $i$ and the supplier or retailer of $j$.

Apply this construction to each assignment of assets. Hold sales $q$,
slopes $J_{ij}=\partial q_j/\partial p_i$, prices, transfers and costs
fixed. The direct derivative of the own margin contributes $q_i$ under
either assignment. By [portfolio pricing](Ioverse/Pricing.lean) and
`linked_reassignment`, the change in the retail profit derivative is

$$
\Delta G_i=\sum_j J_{ij}
  (\Delta u_{ij}m^u_j+\Delta d_{ij}m^d_j).
$$

At fixed weights, changing one transfer by $h$ changes that derivative by
$h J_{ij}(u_{ij}-d_{ij})$. For nonzero $h$ and slope, `transfer_neutral`
gives cancellation exactly when the two weights coincide. A zero slope can
hide a mismatch. Multiple simultaneous changes can offset one another.

In the [consolidated retailer calculation](https://github.com/oligopod/vertical/blob/f0bf7186323be4863d56f56a83265d1da750d4c6/R/VerticalEquations.R#L14-L31),
`v` and `od` are the supply and retail weights. The
[pricing residual](https://github.com/oligopod/vertical/blob/f0bf7186323be4863d56f56a83265d1da750d4c6/R/VerticalEquations.R#L82-L109)
divides $G_i$ by the absolute own slope. The test reverses that scaling and
compares with finite differences of the owner's dollar profit per potential
customer. It separately checks fractional control and stakes on a synthetic
portfolio. The package comparison uses named firms with full ownership.

**Example.** Suppliers are A, B, A, B and retailers are X, X, Y, Y. A buys X.
At prices 3000, transfers 1500, shares $(.1304,.0704,.23968,.35952)$, supply
margins 450 and Logit price coefficient $-.002$, the retail ownership matrix
stays fixed. The first two decisions now count supply profits on links 1
and 3. The four changes in $G_i$ are $(-.0739274,.0234483,0,0)$.
Raising transfer 1 by 100 has no effect. Raising transfer 3 by 100 raises
A's first derivative by $.00625085$ because it supplies Y. These are local
incentives at the original quotes. Predicting new prices requires solving
the pricing game.

## Disagreement and participation

For an external bargain with positive share $s_i$, remove the link while
holding surviving quotes fixed. Let $A$ and $B$ be the resulting changes
in the seller's and buyer's profits **on other links**, respectively,
divided by $s_i$. Each party counts both tiers of its portfolio. For
example, with party $F$'s combined margin $m^F_j$ and unit market size,

$$
A=\sum_{j\ne i}(s_j^{(-i)}-s_j)m^{\mathrm{seller}}_j/s_i .
$$

Use the buyer's margins for $B$. The
[removal calculation](https://github.com/oligopod/vertical/blob/f0bf7186323be4863d56f56a83265d1da750d4c6/R/VerticalDemand.R#L32-L44)
uses removal minus agreement. The [bargaining row](https://github.com/oligopod/vertical/blob/f0bf7186323be4863d56f56a83265d1da750d4c6/R/VerticalOwnershipMethods.R#L57-L99)
combines the two portfolios. The gains from agreement per focal sale are
$g_u=w-c^u-A$ and $g_d=p-w-c^d-B$.

With interior buyer weight $\lambda$ and positive gains, the
[log Nash condition](Demand.md#vertical-bargaining) gives
$\lambda g_u=(1-\lambda)g_d$. By `disagreement_transfer` this is equivalent
to the transfer equation

$$
w=\lambda(c^u+A)+(1-\lambda)(p-c^d-B).
$$

At that algebraic root let $S=p-c^u-c^d-A-B$. The two gains are
$(1-\lambda)S$ and $\lambda S$. Thus `disagreement_participation`
requires exactly $S>0$ for both parties to gain strictly. With $S\le 0$
the algebraic root still exists but the log objective is undefined there.

**Example.** Refit the four links with full-chain negotiation and divisional
pricing. The integrated link has $w_1=c^u_1$ and no bilateral bargain. For
link 3 after integration, recomputing Logit probabilities with its mass
removed gives $A=245.82$, $B=553.47$. At $\lambda=0.63819$, the two gains
are 349.93 and 617.24. Ignoring both outside options at those quotes would
overstate the transfer of 1645.76 by 43.37. The script checks every external
link and constructs a second algebraic root with $S=-1$ by raising seller
recapture. The negative gains there rule out agreement.

## Local pass-through

Consider two independent single-product bargaining pairs competing for
consumers. Fix the active set, demand intercepts, slope $-\alpha<0$ and
bargaining weights. Assume a differentiable interior solution. For own
share $s$, rival share $t$ and rival price $r$, differentiate the
[Logit markup](Demand.md#multiproduct-bertrand)
$p-w-c^d=1/[\alpha(1-s)]$ using
$ds=\alpha[-s(1-s)dp+st\,dr]$. This gives

$$
(1-s)^2(dp-dw-dc^d)=-s(1-s)dp+st\,dr .
$$

Differentiating the transfer equation gives
$dw=\lambda(dc^u+dA)+(1-\lambda)(dp-dc^d-dB)$.
Taking both differentials as inputs, `linked_response` yields

$$
(1-s)[\lambda(1-s)+s]dp-st\,dr
=(1-s)^2[\lambda(dc^u+dc^d+dA)-(1-\lambda)dB].
$$

Here $A=B=0$ for each isolated pair. The formula retains shifts in outside
options for settings with the same retail markup equation. A portfolio
retailer generally requires a different pricing derivative.

Call the two own coefficients $a,b$, the common cross term $c=st$ and
the two right sides $h,k$. For $ab-c^2\ne0$, `linked_pass_through` gives
$dp_1=(bh+ck)/(ab-c^2)$ and, exchanging indices,
$dp_2=(ak+ch)/(ab-c^2)$. Substitute each price response into the transfer
differential to obtain wholesale pass-through.

**Example.** Take shares $(.15,.20)$, $\alpha=1$, buyer weights $(.4,.65)$
and costs $c^u=(1,1.2)$, $c^d=(.5,.6)$. The script compares the following
level derivatives with four re-solves at relative upstream cost shocks
of $\pm 10^{-4}$, dividing the price differences by the cost changes.

| Response | Unit change in first upstream cost | Unit change in second upstream cost |
| --- | ---: | ---: |
| Retail price 1 | 0.696490 | 0.052217 |
| Retail price 2 | 0.036276 | 0.724942 |
| Wholesale price 1 | 0.817894 | 0.031330 |
| Wholesale price 2 | 0.012696 | 0.903730 |

Lean establishes the stated conditional identities. The comparisons exercise
specific R paths and finite-difference tolerances. They leave empirical
control rights, identification of disagreement payoffs, equilibrium
existence, branch selection and responses at changes in participation open.
