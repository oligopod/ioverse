# Centered quality, merger decisions and bank rates

[Decisions.lean](Ioverse/Decisions.lean) checks algebra behind two separate
packages. The [R checks](../ci/check-extra-math.R) use deterministic inputs.

## Collapsing a quality block

In the four active Stan kernels, `centered_gaussian_from_stats` receives
precision sums $a_i$, precision-weighted residual sums $c_i$, a within-group
sum of squares, and a quality standard deviation $s$. Write $y_i=c_i/a_i$
for a nonempty group. For an empty group set $y_i=c_i=0$. Set

$$
k_i=1+s^2a_i,\quad w_i=1/k_i,\quad
b=\frac{\sum_i w_i c_i}{\sum_i w_i},\quad
m_i=s w_i(c_i-b).
$$

The latent standardized qualities $x_i$ sum to zero. Their prior precision
on that subspace is one. `quality_mean_centered` proves that $m$ also sums
to zero. `quality_restricted_precision` verifies that applying precision to
that mean recovers the score against every sum-zero direction.
`quality_square` and `quality_block_collapse` complete the square

$$
\sum_i [a_i(y_i-s x_i)^2+x_i^2]
=\sum_i k_i(x_i-m_i)^2
+\sum_i a_i y_i^2 w_i + s^2 b^2 \sum_i w_i .
$$

Thus the constrained Gaussian has mean $m$ in standardized coordinates
and diagonal precision restricted to the centered subspace. Integrating
out the first term leaves the last two terms in the marginal quadratic.
The within-group contribution is unchanged. Lean checks this decomposition
assuming the supplied sufficient statistics and reciprocal weights. The R
test compares the resulting marginal quadratic, log determinant and
conditional mean with dense covariance formulas for unequal variances and
repeated groups. Gaussian integration and log determinants are outside the
Lean proof.

## Decisions and regret

For positive false-positive and false-negative costs $F,N$, the posterior
costs of challenging and clearing are $F(1-p)$ and $Np$.
`challenge_bayes_cutoff` proves that challenging is strictly cheaper
exactly when $p>F/(F+N)$. The tie goes to clearance in `merger_decision()`.
`decision_regret_difference` factors the loss difference for any pair of
binary actions, including the default oracle in `decision_regret()`.
The R checks include exact ties, asymmetric costs and draws on the harm threshold.

## Bank rate game

In `financial/R/BankRateGame.R`, `treasury_scores()` uses opposite signs
for loan and deposit exposures. For finite joint participation draws,
`treasury_score_gradient` rewrites a state volume derivative
$uI+vI^2$ weighted by the positive funding gap as the two score terms used
in `evaluate_rates()`. Treasury scale is the asset-weighted curvature
divided by total treasury assets. The R check differentiates a pooled
shortfall cost numerically on both sides of the balance sheet.

`bank_owner_gradient` splits each row's demand effect between its own
corrected spread and other products of the same owner. Using $z=\alpha a$,
conditional share $a$, market size $n$, and
$h=(1-\rho)E[I]+\rho E[I^2]$, the own slope is $d=zn(E[I]-ah)$.
Write $X$ for $zh$ times the other products' aggregate conditional margin
exposure and $C$ for the signed derivative of treasury cost. For quantity
$Q$ and corrected spread $M$, the interior conditions become

$$
M_L=(C_L+X_L-Q_L)/d_L,\qquad
M_D=(C_D+X_D+Q_D)/d_D.
$$

`bank_interior_spreads` assumes nonzero slopes and zero gradients. For
multiple rows sharing a rate, sum their gradient contributions first and
retain row-specific spread offsets. The proof takes demand derivatives
as inputs and does not cover active rate bounds, the normal approximation
to liquidity risk, or solver convergence.
