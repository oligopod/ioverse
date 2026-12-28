# Input payments, mixed Logit and sequential compensation

The [Lean results](Ioverse/InputWelfare.lean) concern finite portfolios, draws
and paths. To reproduce all three examples from the repository root, run
`Rscript --vanilla ci/check-input-welfare.R` with antitrust installed.
The [checks](../ci/check-input-welfare.R) reconstruct responses and welfare
from model primitives. They take the simulated prices as given.

## Signed input payments

For a buyer of input $i$, the markdown in money per unit is $m_i=v_i-r_i$,
where $v_i$ is marginal value and $r_i$ is the payment to the supplier.
Hold values fixed. Let $w_{ji}$ be the weight on product $i$ in decision
$j$, with $w_{jj}=1$. Increasing rate $j$ by $t$ changes supply along the
affine path $q_i+t d_i$. Expanding profit, `input_rate_deviation` gives

$$
\Delta\pi_j=t\left(-q_j+\sum_i w_{ji}m_i d_i\right)-t^2d_j.
$$

For differentiable supply, set $d_i=\partial q_i/\partial r_j$ to recover
the first-order coefficient. The quadratic term is exact for the affine
path only. With physical shares $s$ and $J_{ij}=\partial s_i/\partial r_j$,
stationarity requires $(W\odot J^T)m=s$ after cancelling common market size.
This is the normalized-diagonal case of
[`calcMargins(level = TRUE)`](https://github.com/oligopod/antitrust/blob/bd9397cafdcda9a10615737699e213ffeaddde50/R/MarginsMethods.R#L94-L133).
This level equation remains defined at zero and negative candidate or
solved payments. The example supplies positive observed rates to
`specify()` and allows [counterfactual rates to cross zero](https://github.com/oligopod/antitrust/blob/bd9397cafdcda9a10615737699e213ffeaddde50/R/ModelArchitecture.R#L1373-L1398).
The constructor rejects negative observed prices. A zero observed price
can also prevent initialization of finite marginal costs.

For flat Logit, supplier sensitivity $a>0$ gives
$J_{ij}=a s_i(\mathbf{1}_{i=j}-s_j)$. With full ownership of a portfolio
$F$, substituting this into each equation gives
$s_j(-1+a m_j-a\sum_{i\in F}s_i m_i)=0$.
For nonzero shares and $S_F=\sum_{i\in F}s_i<1$,
`input_logit_markdown` proves equivalence to $m_j=1/[a(1-S_F)]$.
This characterizes stationary markdowns conditional on shares. It supplies
no global optimality or solver convergence guarantee.

Let $V$ denote the log of total choice weight including any outside option.
The [input sign in Logit CV](https://github.com/oligopod/antitrust/blob/bd9397cafdcda9a10615737699e213ffeaddde50/R/CVMethods.R#L156-L182)
gives each supplier $(V_0-V_1)/a$. By `input_cv_loss` this amount is
positive exactly when inclusive value falls.

**Example.** Start with rates $(0.2,0.1,0.3)$, shares $(0.405,0.315,0.18)$,
$a=0.8$ and 100 suppliers. After the first two buyers merge, simulated
rates are about $(-0.615,-0.991,0.131)$. The merged share of 0.5713 implies
a markdown of 2.916 per unit on both inputs. Total compensation of 63.882
measures the suppliers' loss. A separate check evaluates the same conditions
with one payment exactly zero.

## Heterogeneous Logit

In draw $d$, write $u_{id}$ for the raw exponential weight and $Z_d$ for
total weight. Assume a fixed choice set locally, $Z_d>0$ and a common
within-draw signed price slope $a_d$. Differentiating $u_{id}=s_{id}Z_d$
with respect to price $j$ gives the tangent equation
$\mathbf{1}_{i=j}a_du_{id}=s'_{id}Z_d+s_{id}a_ds_{jd}Z_d$.
Given this equation and the levels, `mixed_logit_jacobian` gives the
[flat LogitBLP partial derivative](https://github.com/oligopod/antitrust/blob/bd9397cafdcda9a10615737699e213ffeaddde50/R/ElastMethods.R#L180-L219)

$$
J_{ij}=\mathbf{1}_{i=j}\sum_d w_da_ds_{id}-\sum_d w_da_ds_{id}s_{jd}.
$$

Use fixed normalized weights $w_d$, nonzero slopes of the economically
appropriate sign, and population $M$. For output demand the
[LogitBLP CV method](https://github.com/oligopod/antitrust/blob/bd9397cafdcda9a10615737699e213ffeaddde50/R/CVMethods.R#L188-L244)
returns $M\sum_d w_d\Delta V_d/a_d$. The input convention reverses the
sign. For any nonzero common slope $b$, `mixed_cv_gap` gives the output
amount omitted by replacing $a_d$ with $b$ as
$M\sum_d w_d\Delta V_d(1/a_d-1/b)$.
Using the weighted mean slope does not generally make this gap zero.

**Example.** Use output slopes $(-1.7,-1.3)$ and weights $(0.25,0.75)$.
The check compares the entire Jacobian with central differences of
independently aggregated shares before each of three changes. A merger,
a 20% cost saving on product 2 and a 10% saving on product 3 yield
compensation of $-9.431$. Buyers gain 9.431 in aggregate. Dividing by the
mean slope of $-1.4$ understates this gain by about 0.319.

## Sequential compensation

[`CV(CounterfactualPath)`](https://github.com/oligopod/antitrust/blob/bd9397cafdcda9a10615737699e213ffeaddde50/R/CounterfactualPath.R#L167-L184)
returns one amount per step. `compensation_chain` proves that differences
of a common state value telescope on any finite path, including a path
with no changes. `logit_cv_chain` applies this to signed Logit compensation.
Adjacent states must agree on prices, quality and available products at
their shared endpoint. Use the same population, draw identities, weights,
slopes and sign throughout. With these assumptions the sum equals the
direct comparison, even when individual steps have opposite signs.

For [ordinary output CES](https://github.com/oligopod/antitrust/blob/bd9397cafdcda9a10615737699e213ffeaddde50/R/CVMethods.R#L388-L419)
let $P_i>0$ be unit expenditure at state $i$. Buying the initial utility at
$i$ costs $B_i=B_0P_i/P_0$ under homothetic preferences. A step from $i$
to $j$ reported as $C_{ij}=E_i(P_j/P_i-1)$ at expenditure $E_i>0$ must
therefore enter the sum as $B_i C_{ij}/E_i=B_j-B_i$.
`ces_cv_chain` proves that these increments add to
$B_0(P_{\mathrm{final}}/P_0-1)$. This calculation assumes comparable utility
units and monetary amounts. It excludes the separate input and auction
indices and percentage results for missing expenditure.

**Example.** With the same changes, CES elasticity 2 and initial expenditure
160, the reported amounts are 7.5554, −4.9420 and −3.5950. Multiplying
successive expenditure ratios gives required budgets of 167.5554,
162.3800 and 158.7316. The endpoint gain is 1.2684. Summing the unadjusted
step amounts would imply a gain of only 0.9816.

Lean verifies finite algebra conditional on supplied tangent equations,
inclusive values and expenditure indices. The numerical checks exercise
the package's exponentials, logarithms, powers and state transitions on
these examples. Neither establishes the fit of a model to a particular
market or the accuracy of continuous-distribution quadrature.
