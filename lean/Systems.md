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

## Budget-share and linear systems

[Systems.lean](Ioverse/Systems.lean) proves adding-up from zero column
sums of the AIDS slope matrix and homogeneity from zero row sums.
Symmetric slopes yield a symmetric compensated substitution matrix.
These are conditional restrictions. A numerical penalty on asymmetry
does not establish exact symmetry, and the proofs do not imply demand
curvature.

The proportional PCAIDS column has diagonal $-k s_j(1-s_j)$ and off-diagonal
$k s_j s_i$. Its budget-share diversion from $j$ to $i$ is $s_i/(1-s_j)$.
The reference slope follows from the own quantity elasticity and market
elasticity. The inverse-margin shortcut assumes a single-product firm
with an interior Bertrand optimum. For linear demand, the proofs cover
finite price changes and the conversion of slopes to elasticities.

[The numerical checks](../ci/check-extra-math.R) compare nested
elasticities and marginal diversion to finite differences, vertical
diversion to explicit product removal, and PCAIDS and linear identities
to fitted models. Lean does not establish optimizer convergence.
