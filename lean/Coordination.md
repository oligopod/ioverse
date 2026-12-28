# Incentives and strategic roles

[Coordination.lean](Ioverse/Coordination.lean) uses exact field algebra and a linear order for the incentive comparisons. The [numerical checks](../ci/check-coordination-math.R) exercise the installed R packages separately.

## Grim Trigger and price leadership

Write \(C,D,B\) for one-period cooperation, deviation and Bertrand punishment profits. At discount \(0\leq\delta<1\), the stationary values solve \(V_C=C+\delta V_C\) and \(V_B=B+\delta V_B\). Subtracting the value of a single deviation followed by punishment gives

\[
V_C-(D+\delta V_B)
=\frac{C-B}{1-\delta}+B-D
=-(D-C)+\frac{\delta}{1-\delta}(C-B).
\]

The left accounting formula corresponds to [GrimTriggerMethods.R](https://github.com/oligopod/coordination/blob/c891f463874aa6a95c0e38e962a953b7dbc31fed/R/GrimTriggerMethods.R) and the right formula to `ple_evaluator()` in [LeadershipGame.R](https://github.com/oligopod/coordination/blob/c891f463874aa6a95c0e38e962a953b7dbc31fed/R/LeadershipGame.R). Theorems `grim_continuation` and `leadership_slack` establish the two equalities. Since \(1-\delta>0\), nonnegative slack is equivalent to \(D-C\leq\delta(D-B)\) by `grim_ic`.

| Case | Incentive condition | Proof |
| --- | --- | --- |
| \(D>B\) | \(\delta\geq(D-C)/(D-B)\) | `grim_critical`, `leadership_critical` |
| \(D=B\) | \(C\geq D\) | `grim_flat` |
| \(D<B\) | \(\delta\leq(D-C)/(D-B)\) | `grim_reversed` |

The weak inequalities include exact indifference. PLE reports a critical value only with a positive supermarkup and positive denominator. The last two rows describe the economics when a lower cutoff is unavailable.

`grim_portfolio` and `grim_firm_critical` show when a single threshold can use firm totals. Include every product the firm owns, including products outside the agreement. With different product discount factors compute each discounted difference separately before summing. The numerical example uses two goods from one firm, one directly covered, and reconstructs continuation values recursively for 800 periods at discounts up to 0.95.

## Price responses and core-fringe markups

For Logit, write \(a>0\) for the absolute price coefficient. In `ple_logit()` the supplied coefficient is \(-a\). For an active product with share \(s\), own and cross slopes are \(-as(1-s)\) and \(as s_k\). The portfolio price condition in `ple_markup()` reduces to \(s-as(m-M)=0\), where \(m\) is the product's dollar margin and \(M\) the firm's share-weighted sum of margins. Two such equations imply equal margins by `leadership_uniform_markup`. Substitution into the own and cross terms yields \(m=1/[a(1-S)]\) for firm share \(S\) by `leadership_logit_foc`. This describes a best response, including fringe or punishment pricing. A coordinated price can include an additional supermarkup.

For the simultaneous role games in [CoreFringe.R](https://github.com/oligopod/coordination/blob/c891f463874aa6a95c0e38e962a953b7dbc31fed/R/CoreFringe.R#L79-L120), let \(s_0\) denote the outside share. Set \(S\) to the firm's share for a strategic core firm and zero for a price-index-taking fringe firm. Logit uses quantity shares and \(h=am\). CES uses expenditure shares and proportional margin \(L\), with elasticity \(\gamma>1\) and \(H=1+(\gamma-1)s_0\).

| Proof | Reduced first-order condition | Solution used in R |
| --- | --- | --- |
| `core_logit_bertrand` | \(1-h+hS=0\) | \(h=1/(1-S)\) |
| `core_logit_cournot` | \(s_0(h-1)=S\) | \(h=1+S/s_0\) |
| `core_ces_bertrand` | \(1-\gamma L+(\gamma-1)LS=0\) | \(L=1/[\gamma-(\gamma-1)S]\) |
| `core_ces_cournot` | \(H(\gamma L-1)=(\gamma-1)S\) | \(L=1/\gamma+(\gamma-1)S/(\gamma H)\) |

### When is the Cournot markup higher?

At a common Logit slope $a>0$, `.cf_logit_h()` gives the two multipliers
in the table. Subtraction yields the comparison in `core_logit_order`,

$$
m_C-m_B
=\frac{1}{a}\left(1+\frac{S}{s_0}-\frac{1}{1-S}\right)
=\frac{S(1-S-s_0)}{a s_0(1-S)}.
$$

For a core firm with $0<S<1$ and $s_0>0$, the sign depends on the inside
share held by other firms. With positive rival sales the gap is positive.
With a single owner of all inside goods the two margins equal $1/(a s_0)$.

Run `Rscript --vanilla ci/check-network-examples.R` from the repository
root. The [conduct example](../ci/check-network-examples.R) uses
`coordination::core_fringe()` and recovers dollar margins from observed
prices less fitted costs. All firms are strategic. A's products account
for 4% and 6%, B and C each hold 25%, and the outside share is 40%.
At $a=1$, A earns $10/9$ per unit under Bertrand and $5/4$ under Cournot.
Giving all four products to A at those same shares and slope gives $2.50$
in both models. These are comparisons at observed shares, before repricing.

Now use only B's observed dollar margin of $4/3$ to [calibrate the slope](https://github.com/oligopod/coordination/blob/c891f463874aa6a95c0e38e962a953b7dbc31fed/R/CoreFringe.R#L122-L130).
The Bertrand fit retains $a=1$. Cournot requires $a=(13/8)/(4/3)=39/32$.
A's Cournot margin drops to $40/39$, **below** its Bertrand margin.
Both models fit the observed margin exactly. Separate calibrations change
the parameter held fixed in the theorem.

The proofs take the payoff streams, demand slopes and reduced first-order conditions as inputs. They do not establish global optimality of a deviation, existence or uniqueness of equilibrium, selection of the best feasible supermarkup, BLP integration accuracy, or convergence of an R solver. The R checks evaluate actual payoff and margin outputs. They independently perturb core portfolio profits under direct or inverse demand, check the atomistic fringe and verify Logit responses at the punishment and leadership prices. These checks cover fixed examples with full revenue retention.
