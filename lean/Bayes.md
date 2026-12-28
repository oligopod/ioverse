# antitrustBayes likelihood coordinates

[Lean proofs](Ioverse/Bayes.lean) · [Axiom audit](Audit.lean) · [Numerical checks](../ci/check-bayes-math.R)

The package assigns a density to transformed responses. A transformation of a sampled
parameter changes the prior density in the new coordinates. A transformation of fixed
data instead contributes a common factor when comparing models that use the same
observations, masks and transformation. The latter qualification matters when comparing
different share bases or likelihood modes.

## Total scale and variance fraction

All four [current Stan kernels](https://github.com/oligopod/antitrustBayes/tree/f370656510d6305b2fc6fdefb309a99c5bb4e75c/inst/stan)
use the same total/fraction branch. Write $s$ for the share shock SD before independent
measurement error, $q$ for the economic quality SD, $T>0$ for total scale, and
$f=\operatorname{logit}^{-1}(y)$ for the share variance fraction.

$$
s^2=T^2 f,\qquad q^2=T^2(1-f).
$$

`bayes_scale_split` recovers total variance and variance odds. Differentiating
the total variance and log odds gives
$f\,d\log s+(1-f)\,d\log q=dT/T$ and
$2(d\log s-d\log q)=dy$. From those equations `bayes_scale_tangent`
solves both differentials. With output order $(\log s,q)$, `bayes_scale_jacobian`
computes

$$
\det \begin{pmatrix}1/T&(1-f)/2\\q/T&-qf/2\end{pmatrix}=-q/(2T).
$$

The absolute determinant gives the explicit Stan adjustment
`log(sigma_b_strat_economic) - log(2.0) - log(sigma_b_strat)`.
Stan's positive-scale transformation supplies the other factor $T$, giving
$q/2$ in unconstrained coordinates. Adding it manually would count it twice.

## Relative shares and observed margins

[The Logit and CES wrappers](https://github.com/oligopod/antitrustBayes/blob/f370656510d6305b2fc6fdefb309a99c5bb4e75c/R/helpers.R)
delegate to [`.prepare_demand_data()`](https://github.com/oligopod/antitrustBayes/blob/f370656510d6305b2fc6fdefb309a99c5bb4e75c/R/stan_data.R).
Both use quantity shares for the log contrasts. CES uses revenue shares
in the supply calculation. Select observed inverse margins via `margin_idx`.
[The contrast basis](https://github.com/oligopod/antitrustBayes/blob/f370656510d6305b2fc6fdefb309a99c5bb4e75c/R/relative_shares.R)
eliminates common log levels by `bayes_contrast_invariance`. For three products,
write $z=1-x-y$. The two coordinates are
$A(\log x-\log y)$ and $B(\log x+\log y-2\log z)$.
`bayes_ilr_jacobian` gives $2AB/(xyz)$, or $1/(\sqrt{3}xyz)$ for
$A=1/\sqrt{2}$ and $B=1/\sqrt{6}$.
`bayes_log_inverse_margin` gives the signed derivative $-1/m$ per observed
margin. These factors convert the response density to a density in two free
inside shares and the observed margins, where all variables are positive
and the numerical floors are inactive. The proof does not recover a density
for unnormalized quantities, endogenous prices or latent equilibrium shocks.

## Conditional Gaussian likelihood

For demand shock SD $d$, independent measurement SD $e$, and latent
correlation $r$, the Stan kernels use $s_{obs}^2=d^2+e^2$ and observed
correlation $c=rd/s_{obs}$. `bayes_measurement_conditioning` gives residual
variance $d^2(1-r^2)+e^2$ and conditional shift $rd$ times the standardized
margin residual. These match the conditioning order in
[latent demand recovery](https://github.com/oligopod/antitrustBayes/blob/f370656510d6305b2fc6fdefb309a99c5bb4e75c/R/latent_quality_simulation.R).
`bayes_conditional_jacobian` proves that subtracting the conditional mean preserves
area. `bayes_gaussian_factor` checks both the covariance determinant and quadratic
form needed for the Gaussian factorization before projection.

## Worked example with two candidate slopes

Run `Rscript --vanilla ci/check-inference-examples.R` from the repository
root. The [second example](../ci/check-inference-examples.R) uses a pilot
market to learn the absolute Logit price slope for a separate merger
market. Pilot prices are $(3,3.2,3.1)$, and inside shares are proportional
to $\exp(0.1,-0.1,0)$ component by component. Both R preparation paths
give contrasts $(0.2/\sqrt{2},0)$ even when quantities are scaled tenfold.
The three-share Jacobian is common to both candidate slopes, so it cancels
from their odds. As a separate check, masking the third margin removes
a factor $1/0.4=2.5$ from the margin Jacobian. A change in the observed
data also changes the likelihood and its dimension. These two data sets
cannot be treated as the same evidence after a Jacobian correction.

Use only pilot share contrasts for inference. Assume equal mean qualities,
one quality per product and independent transitory errors. Set
$T^2=0.02/\log 2$ and omit measurement error. For slope magnitude $a$,
the centered residual is $(0.1-0.1a,-0.1+0.1a,0)$. The two orthonormal
contrasts each have variance $T^2$. Moving from $a=1.5$ to $a=2.5$
raises the squared norm by $0.04$, so the likelihood ratio favors the
smaller slope by $\exp(0.04/(2T^2))=2$. The script compares the package's
Gaussian density with the two scalar normal densities.

Changing $f$ from 0.25 to 0.75 leaves these odds unchanged while the
absolute scale Jacobian $\sqrt{1-f}/2$ falls from about 0.433 to 0.250.
This Jacobian matters when changing coordinates for a continuous prior
on $(\log s,q)$. Here the scales are fixed in each comparison. The pilot
alone cannot distinguish transitory noise from persistent quality.
See [the conditional qualities and merger decision](Decisions.md#worked-example-from-shares-to-a-decision).

For a separate fitted example, the [measurement-prior sensitivity study](https://github.com/oligopod/antitrustBayes/blob/f370656510d6305b2fc6fdefb309a99c5bb4e75c/doc/validation/measurement_prior_sensitivity_20261215.md)
reweights saved posterior draws. Raising the prior median measurement SD
from 0.075 to 0.15 changes the predicted Logit snapshot decline from
0.793% to 0.823%. That sensitivity concerns measurement error, a separate
source of uncertainty from the pilot's variance split.

## Coverage

Run `Rscript --vanilla ci/check-bayes-math.R` from the repository root with
antitrustBayes installed. The check uses finite differences of both R preparation
paths and of the scale map, checks the formula text in all four active Stan kernels,
and compares the package's contrast likelihood plus margin terms against a dense
joint Gaussian in 24 two-period cases. The cases include partial margins,
persistent quality, measurement error and both signs of correlation.

Lean checks field algebra given elementary differential rules and the displayed
covariance assumptions. The calculus rules, density transformation theorem,
positive definiteness, general-dimensional projection algorithm and execution
of the Stan kernels remain outside these proofs. The numerical checks use a
fixed design and do not compile Stan or test sampler recovery.
