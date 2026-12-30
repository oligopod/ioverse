# Stackelberg quantity competition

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

## Why a binding plant can still matter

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

[Back to the economic results](README.md)
