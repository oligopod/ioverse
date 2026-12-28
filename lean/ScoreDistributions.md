# Second-score distributions and payments

[ScoreDistributions.lean](Ioverse/ScoreDistributions.lean) studies output
auctions with a unit purchase, full control of each bid by one firm and
uniform retention. A supplier offers its best product at cost. Its next
competitor is the best offer **outside the supplier's entire portfolio**,
including any outside option. See the
[auction specification](https://github.com/oligopod/antitrust/blob/bd9397cafdcda9a10615737699e213ffeaddde50/R/Auction2ndLogitFunctions.R#L73-L93).

## From maxima to rent

Let $a=-\alpha>0$ be the absolute Logit price slope. A bid with mean
index $\delta_i$ and an additive extreme-value shock has score in
currency units with CDF $\exp[-e^{\delta_i}e^{-ax}]$ at $x$. For
independent bids, or independent nest maxima with weights $b_g$, the
maximum has CDF

$$
G_t(x)=\prod_g \exp[-b_g e^{-ax}]=\exp[-t e^{-ax}],
\qquad t=\sum_g b_g .
$$

Include any outside option as another independent component.
`independent_score_max` proves the product formula. Remove the portfolio
at unchanged rival scores, leaving mass $tr>0$. By `score_cdf_shift`,

$$
G_{tr}(x)=G_t(x-\log(r)/a).
$$

Thus the expected maximum falls by $-\log(r)/a$. This uses the
translation law for means. For example, coupling both distributions
through the same uniform $U$ gives quantiles
$(\log t-\log(-\log U))/a$ and $(\log(tr)-\log(-\log U))/a$.
The actual maxima need not be independent or share those quantile ranks.

Let $M$ be the full maximum and $M_-$ the maximum excluding the firm.
The second-score rule gives a currency rent of $M-M_-$ on a win and
the gap is zero on a loss. With continuous scores and firm win probability
$F>0$, total expectation gives $F m=E[M]-E[M_-]$ for mean rent $m$
conditional on the firm winning. `score_distribution_rent` therefore gives

$$
m=-\frac{\log r}{aF}=\frac{\log r}{\alpha F}.
$$

For [flat Logit](https://github.com/oligopod/antitrust/blob/bd9397cafdcda9a10615737699e213ffeaddde50/R/MarginsMethods.R#L545-L585)
the removed mass fraction equals $F$, so $r=1-F$.

## Nested diversion and portfolio payments

Under the nested extreme-value model the joint score CDF within nest $g$
is $\exp[-(\sum_{i\in g}\exp((\delta_i-a x_i)/\sigma_g))^{\sigma_g}]$,
where $0<\sigma_g\le 1$. Setting every $x_i=x$ yields a component of
the form above with $b_g=(\sum_{i\in g} w_i)^{\sigma_g}$ and
$w_i=\exp(\delta_i/\sigma_g)$. With outside weight $o$ and
$t=o+\sum_g b_g$, the [nested share method](https://github.com/oligopod/antitrust/blob/bd9397cafdcda9a10615737699e213ffeaddde50/R/OutputMethods.R#L651-L703)
uses $S_g=b_g/t$, $q_i=w_i/\sum_{j\in g} w_j$ and $s_i=S_g q_i$.
These shares also follow by integrating the partial derivative of the
joint CDF with respect to $x_i$ on its diagonal. The integrand there is
$s_i G_t'(x)$.

For portfolio $P$, let $F=\sum_{i\in P}s_i$,
$u_g=1-\sum_{i\in P\cap g}q_i$ and $k_g=u_g^{\sigma_g}$.
The retained mass of nest $g$ is $b_g k_g$. By `nested_score_mass`,

$$
r=\frac{o+\sum_g b_g k_g}{t}
  =1-\sum_g S_g(1-k_g).
$$

The [nested margin method](https://github.com/oligopod/antitrust/blob/bd9397cafdcda9a10615737699e213ffeaddde50/R/MarginsMethods.R#L644-L699)
computes the loss once for each controlled bid, dividing by the number
of controlled bids in that nest. `nested_score_repetitions` verifies
this cancellation. An emptied nest has $k_g=0$ and no survivor.

A surviving bid has new share $(S_g k_g/r)(q_i/u_g)$.
`nested_bid_diversion` gives its gain $s_i(k_g-r u_g)/(r u_g)$.
Divide by $F$ to obtain the fraction of removed wins diverted to that
bid. The outside share rises from $o/t$ to $o/(tr)$. These gains sum
to $F$ including the outside option. The withdrawal calculation prices
the next best offer. A merger alone at fixed costs leaves all bids active.

The [historical price method](https://github.com/oligopod/antitrust/blob/bd9397cafdcda9a10615737699e213ffeaddde50/R/PricesMethods.R#L521-L546)
in antitrust 1.0.1.9021 assigns the common firm rent $m$ to each bid with cost $c_i$.
`score_portfolio_payment` verifies the resulting ex ante payment

$$
\sum_{i\in P}s_i(c_i+m)=\sum_{i\in P}s_i c_i+E[M]-E[M_-].
$$

This identifies the aggregate. In a portfolio spanning different nests,
conditioning on the specific winning bid can change the expected gap.
From 1.0.1.9022 the [nested margin calculation](https://github.com/oligopod/antitrust/blob/822c2a0809f6775a4b5fd6beade7f6decab824c8/R/MarginsMethods.R#L651)
uses the expected gap conditional on each winning bid for disjoint supplier
portfolios. Reducing every score in the supplier's portfolio by the same
amount $y$ leaves their internal ordering intact. Bid $i$ still wins
exactly when it originally won by more than $y$ over the best independent
offer, up to ties of probability zero. Integrating its win probability
over $y\ge 0$ and dividing by $s_i$ gives $m_i$. Thus
$\sum_{i\in P}s_i m_i=F m$ at fixed score primitives. This conditional
step is checked numerically. The Lean identity concerns the aggregate.

Recalibrate from the original moments when a baseline supplier spans
several nests. Re-estimation can change the primitives themselves.
Ownership weights that do not define disjoint portfolios retain the
historical approximation with a warning. For the non-bidding side,
[nested compensation](https://github.com/oligopod/antitrust/blob/822c2a0809f6775a4b5fd6beade7f6decab824c8/R/CVMethods.R#L339)
is the loss in expected best score plus the change in expected rents.
Both terms can move when bids exit or costs change.

## CES log premium

At fixed candidate prices the [CES expenditure weights](https://github.com/oligopod/antitrust/blob/bd9397cafdcda9a10615737699e213ffeaddde50/R/OutputMethods.R#L717-L763)
are $b_i=A_i p_i^{1-\gamma}$ with $\gamma>1$. One representation
uses independent Fréchet quality per dollar with CDF
$\exp[-b_i y^{-(\gamma-1)}]$ for $y>0$. Log quality per dollar
then has the same score CDF with $a=\gamma-1$. Removing a firm
leaves $r=1-F_R$ for its **expenditure share** $F_R$.
The [CES pricing equation](https://github.com/oligopod/antitrust/blob/bd9397cafdcda9a10615737699e213ffeaddde50/R/PricesMethods.R#L552-L586)
requires the log premium $\log p-\log c$ to equal the unconditional
drop in expected log maxima. Under this explicit model restriction,
`ces_distribution_margin` and [ces_score_gap](Ioverse/Auction.lean)
give $c/p=r^{1/(\gamma-1)}$ and the
[proportional margin](https://github.com/oligopod/antitrust/blob/bd9397cafdcda9a10615737699e213ffeaddde50/R/MarginsMethods.R#L593-L630)
$1-r^{1/(\gamma-1)}$. The distribution alone does not imply this
pricing restriction or an expected cash transfer conditional on winning.

## Independent numerical checks

Run [check-score-distributions.R](../ci/check-score-distributions.R)
from the repository root with `Rscript --vanilla ci/check-score-distributions.R`.
The script integrates the difference of the two score CDFs on the real
line. It uses individual withdrawal integrals as calibration inputs,
then checks portfolio removal, conditional margins and expected transfers
against the fitted model.

With $a=2.5$, shares $(.07,.11,.10,.25,.27)$, outside share $.20$,
nests $(1,1,1,2,2)$ and baseline prices $(2,2.1,2.2,2.3,2.4)$,
the last column is the change in expected total payments from combining
the listed bids at unchanged costs.

| Scale | Combined bids | Win share | Retained mass fraction | Integrated gap | Conditional rent | Payment change |
| --- | --- | ---: | ---: | ---: | ---: | ---: |
| 1 | 1, 2, 4 | .43 | .570000 | .224848 | .522901 | .034133 |
| .65 | 1, 2, 4 | .43 | .683001 | .152504 | .354659 | .021070 |
| .65 | 1, 2, 3, 4 | .53 | .539616 | .246759 | .465584 | .086342 |

**What changes when the winning bid is known?** In the second row
the expected rents conditional on bids 1, 2 and 4 winning are .365968,
.365968 and .346517. Weighting by their relative win probabilities gives
the common firm figure .354659. To reproduce this distinction, fix the
winning score at $x+y$ for $y\ge 0$. A gap above $y$ requires all rival
scores, including the outside option, below $x$ and the firm's other
scores below $x+y$. Evaluate the joint CDF's partial derivative for
the winning bid at those thresholds, integrate over $x$, and divide by
the bid's win probability. With common scale $\sigma$ this gives

$$
\Pr(M-M_->y\mid i\text{ wins})=
\frac{h B_g^{\sigma-1}}{o/t+\sum_l S_l B_l^\sigma},
\qquad h=e^{-ay/\sigma},\quad B_l=u_l+(1-u_l)h .
$$

The script integrates this probability over $y\ge 0$ and checks that
the resulting rents recover the portfolio gap after weighting by $s_i$.

For CES, initial expenditure shares $(.20,.25,.35)$ at unit prices,
$\gamma=3$ and a merger of bids 1 and 2 give an integrated log premium
of .252711 at the solved prices, implying a proportional margin of .223308.

Lean checks field identities given the score laws, exponential identities,
mean translation, win-share formulas, retained nest factors and the stated
payment assumptions. Distribution validity, differentiation, integration,
parameter identification and price solver convergence remain outside
the proofs. The numerical examples test particular inputs. Zero win
probability and zero remaining score mass have no finite conditional
formula here.
