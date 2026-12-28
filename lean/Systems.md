# Nested Logit, budget shares and linear demand

## Nested Logit

[Nested.lean](Ioverse/Nested.lean) uses the dissimilarity convention of
`antitrust::logit.nests()` and `vertical`. For a product in group $g$,
write $s_i = S_g r_i$, where $r_i$ is the conditional share. Given the
elementary within-group and group probability tangents, Lean derives
the own and same-group derivatives

$$
\frac{\partial s_i}{\partial p_j}
= \frac{\alpha s_i}{\sigma_g}
  [\mathbf{1}_{i=j}-(1-\sigma_g)r_j-\sigma_g s_j].
$$

Across groups the derivative is $-\alpha s_i s_j$. The distinction
between $r_j$ and $S_g$ matters when calibrating from margins. With a
known price slope and exact own elasticity $e_{jj}$, Lean isolates

$$
\sigma_g=\frac{\alpha p_j(1-r_j)}
                 {e_{jj}-\alpha p_j(r_j-s_j)}
$$

when the denominator is nonzero. This does not establish identification
of the full model. In a singleton group both numerator and denominator
vanish. The outside-good inversion uses the observed log odds of group
membership against the outside option and the log conditional share.

Marginal quantity diversion divides a cross derivative by the negative
own derivative. A vertical supplier losing a link faces a discrete
removal instead. If $t=1-r_j$ and $k=t^{\sigma_g}$, the inclusive weight
of the group falls by a fraction $1-k$. Lean checks renormalization
given this change, without proving the power or exponential rules.
The within-group gain is relevant only when another product remains.

The [LogitNests elasticity method](https://github.com/oligopod/antitrust/blob/5ec0ed92028519c05d018955a0822efaf9f38356/R/ElastMethods.R#L327)
uses [nested shares](https://github.com/oligopod/antitrust/blob/5ec0ed92028519c05d018955a0822efaf9f38356/R/OutputMethods.R#L545).
[Calibration](https://github.com/oligopod/antitrust/blob/5ec0ed92028519c05d018955a0822efaf9f38356/R/ParamsMethods.R#L1327)
fits the model to the available moments. In the output market it
normalizes singleton scales to one. In a negotiation,
[vertical's demand calculation](https://github.com/oligopod/vertical/blob/f0bf7186323be4863d56f56a83265d1da750d4c6/R/VerticalDemand.R#L34)
reports the derivative and the discrete share change separately.

## Budget-share and linear systems

Let $w$ be the initial budget shares, $x$ the vector of log price
changes and $B_{ij}$ the slope of share $i$ with respect to log price $j$.
The [AIDS share method](https://github.com/oligopod/antitrust/blob/5ec0ed92028519c05d018955a0822efaf9f38356/R/OutputMethods.R#L516)
evaluates $w(x)=w+Bx$. [Systems.lean](Ioverse/Systems.lean) checks
three implications.

1. **Adding-up.** Total expenditure shares change by
   $\sum_j x_j\sum_i B_{ij}$. Zero column sums keep the total at one.
2. **Homogeneity.** Increase every log price by $c$. Share $i$ changes
   by $c\sum_j B_{ij}$, which vanishes for zero row sums.
3. **Compensated symmetry.** For distinct products the
   [quantity elasticity](https://github.com/oligopod/antitrust/blob/5ec0ed92028519c05d018955a0822efaf9f38356/R/ElastMethods.R#L307)
   obeys $w_i E_{ij}=B_{ij}+w_i w_j(1+\eta)$, with market elasticity
   $\eta$. Compensation adds $w_i w_j e$ for common expenditure
   elasticity $e$. Subtracting the reverse effect leaves $B_{ij}-B_{ji}$.
   Symmetry thus requires equality of the two cross slopes.

[General AIDS calibration](https://github.com/oligopod/antitrust/blob/5ec0ed92028519c05d018955a0822efaf9f38356/R/ParamsMethods.R#L938)
allows supplied diversions and penalizes discrepancies. Inspect the
fitted restrictions directly. A small objective need not imply exact
symmetry, and these restrictions alone say nothing about curvature.

The proportional PCAIDS column has diagonal $-k w_j(1-w_j)$ and off-diagonal
$k w_j w_i$. Its budget-share diversion from $j$ to $i$ is $w_i/(1-w_j)$.
[PCAIDS calibration](https://github.com/oligopod/antitrust/blob/5ec0ed92028519c05d018955a0822efaf9f38356/R/ParamsMethods.R#L1034)
uses the reference elasticity $E_{jj}=B_{jj}/w_j+w_j(1+\eta)-1$, hence
$B_{jj}=w_j(E_{jj}+1-w_j(1+\eta))$. Recovering $E_{jj}$ from the
negative reciprocal of a proportional margin assumes a single-product
firm with an interior Bertrand optimum. For linear demand, the proofs
cover finite price changes and the conversion of slopes to elasticities.

### What does a diversion restriction change?

Run `Rscript --vanilla ci/check-horizontal-examples.R` from the
repository root. The [example](../ci/check-horizontal-examples.R) fits
three products with expenditure shares of 40%, 35% and 25%. At a market
elasticity of $-1$ and own elasticity of $-2$ for A, the target slope
$B_{AA}$ is $-0.40$. A consistent general AIDS design has
$B_{BA}=0.23$, so B receives $0.23/0.40=57.5\%$ of A's lost budget share.
The proportional model instead implies $0.35/0.60=58.33\%$.
The [diversion method](https://github.com/oligopod/antitrust/blob/5ec0ed92028519c05d018955a0822efaf9f38356/R/DiversionMethods.R#L99)
puts the source product in the row. These are changes in spending shares,
which can differ from changes in units sold.

Both fitted matrices satisfy the three restrictions to numerical tolerance.
As a check, transfer 0.01 from one row to another within a single column.
Every column still sums to zero, yet a common price increase changes
the budget allocation and compensated symmetry fails.

[The numerical checks](../ci/check-extra-math.R) compare nested
elasticities and marginal diversion to finite differences, vertical
diversion to explicit product removal, and PCAIDS and linear identities
to fitted models. Lean does not establish optimizer convergence.
