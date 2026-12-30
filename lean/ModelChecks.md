# Local responses, welfare, evidence and bounds

[ModelChecks.lean](Ioverse/ModelChecks.lean) proves conditional identities.
The demand derivatives, fitted inputs and active sets come from the model.
The algebra does not establish global optimality, convergence or uniqueness.

## Differentiated leadership

See `.sk_h` in [StackelbergLogit.R](https://github.com/oligopod/coordination/blob/main/R/StackelbergLogit.R)
and `.ces_multipliers` in [StackelbergCES.R](https://github.com/oligopod/coordination/blob/main/R/StackelbergCES.R).
Consider an interior equilibrium with fixed ownership, roles and unit costs.
Use firm shares, in units for Logit and expenditure for CES. Let S be the
leader share, s a follower share and z the share-weighted sum of action
changes, including a unit leader movement. Other leaders hold actions fixed.
Each follower moves all its products by the same amount x in the units below.
With x = a z, `follower_feedback` gives z = S / (1 − Σ s a)
when the denominator is nonzero. The sum runs over followers only.

| Conduct | Follower equation and units | Leader result |
| --- | --- | --- |
| Logit price | Scale price changes and dollar margins by the absolute price slope. With ds = s(z − x), differentiating the scaled markup gives (1 − s)² x = ds. See `logit_price_response`. | `leader_logit_price` yields 1/(1 − z). |
| CES price | Set h = g − 1 for elasticity g > 1 and x = d log p. Then ds = h s(z − x) and (1 − s)(1 + h(1 − s))x = ds. See `ces_price_response`. | `leader_ces_price` yields a proportional margin 1/(g − h z). |
| Logit quantity | Set x = d log q. Outside share O changes by −z. Differentiating the markup 1 + s/O gives −O(Ox + z) = s(Ox + z), hence x = −z/O. See `logit_output_response`. | With follower share F, `leader_logit_output` yields a scaled markup 1 + S/(O + F). |
| CES quantity | At fixed nominal expenditure and x = d log q, use the differential below. See `ces_output_response`. | With C = −Σ s a, `leader_ces_output` yields 1/g + b S/(1 + C). |

For CES quantity, write r₀ for the outside expenditure share, H = 1 + h r₀,
b = h/(gH), and k = g h r₀/H. The inverse-demand differentials are
d log p = −b z − x/g, d log s = −b z + h x/g and d log H = −k b z.
At margin m = 1/g + b s the differential
(1 − m) d log p = b s (d log s − d log H) reduces to
(H − s)(xH + h z) = s[h(1 − k)z − hHx].
The theorem starts at that reduced equation. Each leader theorem starts
at the indicated feedback balance and a reduced first-order condition.
The [Logit](https://github.com/oligopod/coordination/blob/main/tests/testthat/test-stackelberg-logit.R)
and [CES](https://github.com/oligopod/coordination/blob/main/tests/testthat/test-stackelberg-ces.R)
tests compare responses and numerical gradients.

## Mixed second-score auctions

For each draw, divide the post-minus-pre change in the best log score
at effective costs by that draw's signed negative price coefficient.
Add the post-minus-pre change in expected winner rents. Multiplying the
weighted sum by market size gives buyer loss. `mixed_auction_loss` checks
this decomposition for finite sums, given conditional scores and rents.
It assumes the same draws and weights in both states. It does not derive
the distribution of order statistics. The [antitrust regression](https://github.com/oligopod/antitrust/pull/33)
checks the `Auction2ndBLP` method in `R/BLPCalibration.R` against an explicit exit calculation in the
zero-dispersion case, including renormalized winner shares.

## Linked vertical auctions

In [vertical's linked games](https://github.com/oligopod/vertical/pull/18),
the retailer's score uses its wholesale price at each endpoint and its
cumulative operating cost change. For an outside weight of one and total
score mass Z, `linked_outside_mass` gives Z × (1 − sum of winning shares) = 1.
The change in normalized log score mass equals the log of the pre/post outside
probability ratio. The historical fixture test uses archived shares and
winner margins to check the new CV independently. This outside-probability
check requires a positive outside option.

When the reference cost changes, log scores are expressed relative to
different monetary origins. `linked_score_origin` restores the difference
between those reference costs. In the archived linked auction, the reference
moves from 0 to 10 at the first solve and stays at 10 at the next. Add 10
per opportunity to the normalized loss at the first step and zero at the
second. This follows the legacy allocation rule for the outside alternative.
In a closed auction a common unit cost
increase leaves winning shares unchanged and increases the buyer's loss
by one per opportunity, holding wholesale prices and rents fixed.

`linked_auction_path` proves additivity when both the intermediate log mass
and the expected rent agree across steps, holding market size and the
nonzero price slope fixed. The identity is algebraic. The linked quality
tests check the actual intermediate states and resumed solutions in R.
The nested quality shift also uses `logit_quality_price` in Welfare.lean.

## Restricted model evidence

In [bayes_restriction_compare](https://github.com/oligopod/antitrustBayes/blob/main/R/restriction_comparison.R)
the event is the joint restriction across markets. With positive prior event
probability A, evidence Z, and Bayes' identity state by state,
`restricted_evidence` gives restricted evidence Z × posterior event mass / A.
The finite-state proof takes the prior normalizer as given. Monte Carlo error
and continuous integration are outside its scope. The [shared-draw test](https://github.com/oligopod/antitrustBayes/blob/main/tests/testthat/test-model-universe.R)
distinguishes joint mass from a product of marginal averages.

## Bank rate bounds

`projected_rate` checks the fixed-point condition for each feasible instrument
on a nondegenerate interval. The profit derivative divided by a positive
absolute quantity slope must be nonpositive at the lower bound, zero in the
interior and nonnegative at the upper bound. [BankRateGame.R](https://github.com/oligopod/financial/blob/main/R/BankRateGame.R)
computes the gradients and solver steps. The [profit-difference checks](https://github.com/oligopod/financial/blob/main/tests/testthat/test-bank-blocksolve.R)
perturb actual loan and deposit rates under both treasury regimes.
The [boundary test](https://github.com/oligopod/financial/pull/19)
uses both signs of the quantity slope and checks the projected residual
against one-sided conditions at the lower and upper bounds.
