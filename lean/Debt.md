# Limited liability and equilibrium margins

What changes when owners receive only the positive part of profit after
debt? [Debt.lean](Ioverse/Debt.lean) supplies the necessary optimality
argument and the algebra below. [The independent checks](../ci/check-debt-games.R)
use the public API of financial 0.2.0.9017 or later. Run
`Rscript --vanilla ci/check-debt-games.R` from the repository root.

## Moving default boundaries

Write $p_i(t)$ for operating profit in state $i$ after a deviation of
size $t$ and $D$ for the fixed payment. For every state, including a tie,

$$
[p_i(t)-D]_+ - [p_i(0)-D]_+
\geq 1_{\{p_i(0)>D\}}[p_i(t)-p_i(0)].
$$

The inequality holds even when the deviation moves the firm into or out
of default. The expectation of the right side is bounded above by zero
at a local maximum. It equals zero at the proposed action. Its derivative,
when defined, must therefore vanish at an interior solution.

`equity_support`, `expected_equity_support` and `equity_stationary` prove
these steps. The last theorem assumes an order-preserving expectation
of integrable differences and local lower approximations in both directions
for the fixed-set profit change. Differentiability implies those approximations.
Identifying the derivative with an integral of state derivatives requires
a valid interchange, for example a locally integrable bound on the difference
quotients. The theorem avoids differentiating equity at the kink.
It establishes neither existence nor global optimality or uniqueness.
The shock distribution is held fixed throughout.

## Price choice

Let $s_j$ be conditional product shares within a market, $T$ inside
participation, $m_j$ dollar markups for Logit or proportional margins
for CES, and $S$ the sum of shares under common ownership. Weights
$w_i$ include state probability and the original solvency indicator for
the entire firm, including its other markets. Define
$r=\sum w_i T_i^2/\sum w_i T_i$. With the state gradients from
[portfolio pricing](Demand.md), the conditions reduce to

$$
s_j(1-bm_j+dr\sum_{k\in f}s_km_k)=0,\qquad m_j=1/(b-drS).
$$

`debt_portfolio` proves the equivalence from the weighted gradients
with nonzero participation, shares and denominators. Use $b=d=-\alpha$
for Logit and $(b,d)=(\gamma,\gamma-1)$ for CES. An atomistic price setter
treats the index as fixed, so $d=0$ and the markup is independent of debt
as long as the firm has solvent sales.

## Quantity choice

`debt_cournot` sums marginal revenue including the effect on the prices
of all the firm's products. Under constant marginal cost the conditional
mean of that marginal revenue equals unit cost. For inverse Logit,
`debt_logit_mr` gives $p_j-(1+Q_f/L)/a$ at a state, with $a=-\alpha$,
portfolio quantity $Q_f$ and outside volume $L$. For CES, all state
prices share a multiplier $x$. Differentiating the budget identity
$Zx^\gamma+x\sum_j v_j^{1/\gamma}q_j^{1-1/\gamma}=M$ gives
$[T+\gamma(1-T)]d\log x=-(1-1/\gamma)s_j$ for a unit change in
$\log q_j$, where here $s_j$ denotes the full expenditure share.
`debt_ces_mr` turns this response into the marginal revenue coefficient
for firm expenditure share $F$. The formal statements take the indicated
inverse-demand derivatives as premises. The numerical check instead
perturbs quantities and solves inverse demand anew at each draw.

## Bargaining

For Logit let $G$ and $H$ be positive expected seller and buyer gains
relative to removing the negotiated good. Other own goods can recapture
sales. With buyer weight $b$, stationarity requires
$(1-b)G'/G + b H'/H=0$. The seller derivative uses solvent sales times
$1-a(m_j-\text{recapture})$. The buyer derivative is minus unconditional
sales. Given those derivatives, `debt_nash` proves equivalence to the
solver residual. The check differences the log Nash product directly.

CES uses the stipulated rule $m_j=(1-b)/[\gamma-(\gamma-1)rS]$.
`debt_ces_rule` verifies its residual only. Consider one good with
cost 3, weight 1, benchmark price 5, expenditure 10, elasticity 4,
debt 0.35, buyer power 0.4 and benchmark outside share distributed
Beta(2,3). The rule gives 4.45243. Taking expected log-index gain
$E[-10\log(1-T)/3]$ as the buyer objective, the derivative
of the weighted log Nash product with respect to log price is 0.26211 at
that solution. Maximizing the log Nash product on [3.2,8] gives 4.66741. This example
rules out identifying the rule with this particular Nash objective.

## Auctions

For a fixed rival threshold and a given opportunity, `debt_bid` proves
that bidding production cost plus the expense paid only on a win weakly
dominates any other bid. Fixed debt can create indifference. The result
conditions on other cash flows and does not address strategic financing.
`debt_payment` aggregates cost plus rents using units as weights.
[Second-score identities](Demand.md#second-score-auctions) supply the
state formulas. The check directly iterates CES payments and integrates
Logit and CES revenues, volumes and defaults over 20,000 Beta quantiles.
It also varies fixed debt separately from the financing expense.
