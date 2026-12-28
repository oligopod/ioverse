# Centered quality, merger decisions and bank rates

[Decisions.lean](Ioverse/Decisions.lean) checks algebra behind two separate
packages. The [R checks](../ci/check-extra-math.R) use deterministic inputs.

## Collapsing a quality block

In the four active Stan kernels, [`centered_gaussian_from_stats`](https://github.com/oligopod/antitrustBayes/blob/f370656510d6305b2fc6fdefb309a99c5bb4e75c/inst/stan/logit_supply.stan) receives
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

In [decisions.R](https://github.com/oligopod/antitrustBayes/blob/f370656510d6305b2fc6fdefb309a99c5bb4e75c/R/decisions.R),
for positive false-positive and false-negative costs $F,N$, the posterior
costs of challenging and clearing are $F(1-p)$ and $Np$.
`challenge_bayes_cutoff` proves that challenging is strictly cheaper
exactly when $p>F/(F+N)$. The tie goes to clearance in `merger_decision()`.
`decision_regret_difference` factors the loss difference for any pair of
binary actions, including the default oracle in `decision_regret()`.
The R checks include exact ties, asymmetric costs and draws on the harm threshold.

### Worked example from shares to a decision

Run `Rscript --vanilla ci/check-inference-examples.R` from the repository
root. The [script](../ci/check-inference-examples.R) carries the two
[pilot slope hypotheses](Bayes.md#worked-example-with-two-candidate-slopes)
through an ownership change. Here we use the pilot's notation. The
quality standard deviation, called $s$ in the block calculation above,
is $q$ in the pilot, and $s$ now denotes the transitory standard deviation.
For this one-cell design, the centered
quality covariance is $q^2$ times the projection onto sum-zero vectors.
On that space, the conditional mean of quality in economic units is
the centered residual times $q^2/(q^2+s^2)=1-f$. This calculation checks
[`.relative_share_gaussian()`](https://github.com/oligopod/antitrustBayes/blob/f370656510d6305b2fc6fdefb309a99c5bb4e75c/R/relative_shares.R)
in a balanced example. The Stan block above expresses quality in
standardized units. The script exercises the R contrast likelihood.

| Absolute slope | Pilot quality A, $f=0.25$ | Pilot quality A, $f=0.75$ | Merger price increase for A |
| ---: | ---: | ---: | ---: |
| 1.5 | −0.0375 | −0.0125 | 10.06% |
| 2.5 | −0.1125 | −0.0375 | 6.04% |

The merger market shares the slope alone with the pilot. It uses prices
$(3,3.2,3.1)$, quantities $(20,15,10)$, outside share 0.2 and Bertrand
pricing. A buys B. Each `bayes_specify()` forecast conditions on this
market's observations. The script joins the results by draw ID and
checks the percentage increase in A's price under each slope. This
two-point posterior uses only the pilot's share evidence, without Stan
sampling, margin evidence or estimation of model probabilities across games.

Suppose the harm event is an increase **above 8%**. Equal prior odds
and a likelihood ratio of two give posterior odds $2:1$. The posterior
mean increase is 8.72% and the harm probability is $2/3$. A challenge
minimizes expected loss strictly when $F/N<2$. With prior odds $1:3$,
the posterior odds become $2:3$, the mean falls to 7.65% and the harm
probability is $2/5$. The critical loss ratio falls to $2/3$. Equal costs
therefore favor opposite decisions. Both ties clear. The exact integer
weights let `merger_decision()` and `decision_regret()` use repeated
outcomes without Monte Carlo error. The threshold and loss ratios are
illustrative assumptions.

## Bank rate game

In [BankRateGame.R](https://github.com/oligopod/financial/blob/599d4ec0e38b3c89995d248920ca59b849ea1797/R/BankRateGame.R), `treasury_scores()` uses opposite signs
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
