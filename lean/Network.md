# Vertical production networks

[Network.lean](Ioverse/Network.lean) works over the same field and finite sums as
[Pricing.lean](Ioverse/Pricing.lean). A direction can move one price, a shared
quote or several controls at once. The results concern accounting and local
incentives at supplied values, including values away from an equilibrium.

## What a retailer gains from integration

Consider an integrated link where each retail sale uses one upstream unit.
Let $w_i$ be its transfer price, $c^u_i$ and $c^d_i$ the two physical unit
costs, and $a_i$ the common weight on the two tiers. With full revenue retention,
`integrated_profit` adds the two profit contributions for each sale,

$$
a_i(w_i-c^u_i)q_i+a_i(p_i-w_i-c^d_i)q_i
=a_i(p_i-c^u_i-c^d_i)q_i.
$$

At fixed transfer prices and costs, each side's retail price derivative
includes the same direct term $a_j q_j$ when comparing the integrated firm
with the retailer alone. Subtracting the retailer's incentive from the
integrated incentive leaves

$$
\sum_i a_i(w_i-c^u_i)\frac{\partial q_i}{\partial p_j}.
$$

This is `vertical_incentive` for a change in price $j$. A lost sale costs
the owner both margins. A sale diverted to another downstream firm can
still earn the owner a supplier margin. With different weights at the two
tiers, the transfer contributes their difference times $w_i q_i$.

In [VerticalEquations.R](https://github.com/oligopod/vertical/blob/f0bf7186323be4863d56f56a83265d1da750d4c6/R/VerticalEquations.R#L20-L31),
`.vertical_market()` keeps downstream ownership (`od`) separate from exposure
to supplier profits (`v`). In the consolidated case it matches each retailer
to all its upstream interests. For a non-auction retailer, the
[retail pricing row](https://github.com/oligopod/vertical/blob/f0bf7186323be4863d56f56a83265d1da750d4c6/R/VerticalEquations.R#L82-L109)
of `.vertical_foc()` uses shares per market unit, applies these weights to
the two margins, then divides by the absolute own slope. For example, the
[divestiture analysis](https://github.com/oligopod/vertical/blob/f0bf7186323be4863d56f56a83265d1da750d4c6/vignettes/divestitures.Rmd)
changes which links share an owner. The [independent accounting test](https://github.com/oligopod/vertical/blob/f0bf7186323be4863d56f56a83265d1da750d4c6/tests/testthat/test-independent-welfare.R)
checks that transfers cancel when profits are added across tiers.

## From final sales to shipments

Let $q_i$ be total output and $y_i$ final sales. Contract $e$ delivers
$h_e$ units of its seller's input per unit produced by buyer $j$. Sum the
requirements of all contracts from $i$ to $j$ into $H_{ij}$ for clearing.
Keep the individual contracts for invoice accounting.

For a direction denoted by $d$, `shipment_deviation` and
`network_balance_deviation` give the first-order clearing equations

$$
dx_e = q_j dh_e + h_e dq_j, \qquad (I-H)dq = dy + (dH)q.
$$

The second equation sets the linear coefficient of the balance residual
$q-y-Hq$ to zero. Along the affine paths for requirements and outputs, the
exact quadratic terms are $t^2 dh_e dq_j$ in shipments and $-t^2(dH)dq$ in the
residual. These identities apply to cycles too. They establish neither
differentiability of a sourcing rule nor invertibility of the clearing system.

The [acyclic evaluator](https://github.com/oligopod/vertical/blob/f0bf7186323be4863d56f56a83265d1da750d4c6/R/SupplyChainPricing.R#L354-L386)
in `.sc_game()` loops over the contracts in [reverse market order](https://github.com/oligopod/vertical/blob/f0bf7186323be4863d56f56a83265d1da750d4c6/R/SupplyChainPricing.R#L36).
It adds each shipment `x[k]` to supplier output and the corresponding
`flow` to its derivative. For blocks containing cycles,
[`.sc_clear()`](https://github.com/oligopod/vertical/blob/f0bf7186323be4863d56f56a83265d1da750d4c6/R/CircularFlows.R#L115-L155)
solves each block before passing external orders to its suppliers.

## From invoices to a portfolio incentive

Use fixed portfolio weights $a_i$, prices $p_i$ and unit expenditures $c_i$
including purchases. The seller and buyer on edge $e$ are $s(e)$ and $b(e)$.
The seller receives $w_e$. With fixed tariff and duty, the delivered price
changes by $g_e dw_e$, where $g_e=1/(1-\tau_e)$.
Assume each buyer's sourcing envelope
$q_j dc_j=\sum_{b(e)=j} x_e g_e dw_e$. An independent cost shock or
a changing duty would require its own cost term.

`buyer_weight` counts each purchase once at the buyer's weight.
`network_profit_deviation` expands weighted profit on affine paths for
prices, sales, expenditures, output, invoices and shipments. The linear term is

$$
\sum_i a_i(p_i dy_i + y_i dp_i - c_i dq_i)
+ \sum_e \left[a_{s(e)}(w_e dx_e + x_e dw_e)
- a_{b(e)} x_e g_e dw_e\right].
$$

The proof retains the exact quadratic remainder for those affine paths.
For nonlinear responses only the linear term describes the local incentive.
In [the pricing code](https://github.com/oligopod/vertical/blob/f0bf7186323be4863d56f56a83265d1da750d4c6/R/SupplyChainPricing.R#L414-L452),
direct invoice receipts and Bertrand own-price sales enter through
`volume + seller`. Cournot includes the price response inside `seller`.
The same accounting applies to the [circular calculation](https://github.com/oligopod/vertical/blob/f0bf7186323be4863d56f56a83265d1da750d4c6/R/CircularSlopes.R).

Choose the portfolio for the control being changed. [`.sc_decisions()`](https://github.com/oligopod/vertical/blob/f0bf7186323be4863d56f56a83265d1da750d4c6/R/SupplyChainGraph.R#L589-L610)
identifies the owners in a joint pricing group. [`.sc_layout()`](https://github.com/oligopod/vertical/blob/f0bf7186323be4863d56f56a83265d1da750d4c6/R/SupplyChainPricing.R#L75-L88)
includes the affected profits of every member in that group's retail price
incentive. This leaves members' other controls and bilateral contracts
separate. Treating a pricing agreement as a merger could therefore change
whose profit enters a wholesale decision.

## When recursion suffices

Assign final buyers the lowest ranks. Require $H_{ij} \ne 0$ to imply
that buyer $j$ ranks strictly below supplier $i$. For the supplied list
of matrix columns, `dag_clearing_iff` proves that the recursively computed
output is the unique solution to $q=y+Hq$. The rank guard in `dagOutput`
can only discard zero contributions under this assumption.
`dag_tangent_iff` applies the same recursion to $dy+(dH)q$.
A self-loop or directed cycle of nonzero requirements violates the rank
condition. The uniqueness result concerns physical output at fixed requirements,
not equilibrium prices or contracts.

### Rerouting a purchase

Run `Rscript --vanilla ci/check-network-examples.R` from the repository root.
The [shipment example](../ci/check-network-examples.R) passes three acyclic
blocks to `.sc_clear()`. A store sells ten units. Each uses 0.20 units of
mill output and 0.10 units of direct ore. The mill requires 0.50 units of
ore per unit of output. Work back from the store to the mill and finally
the mine. The original ore requirement is $10(0.10+0.20\times0.50)=2$.

Raise the mill input per sale to 0.30 and halve direct ore use. The mill
now produces three units instead of two. Its ore orders rise by 0.50,
exactly offsetting the store's smaller orders. A supplier can therefore
lose half its direct sales without losing any output. The script checks
both shipment paths and their derivatives. The finite change equals the
derivative here because final sales and ore use per mill unit stay fixed.
For a feedback loop see [the circular example](Markets.md#productive-circular-blocks).

## Check against R

From the repository root run `Rscript --vanilla ci/check-network-math.R`
with vertical and igraph installed. The script checks both a three-tier DAG
with a direct supplier-to-retailer link and a circular economy. It compares
quantities with a dense simultaneous solve, derivatives with independently
perturbed requirements and final sales, and profit gradients with centered
finite differences. It uses vertical's internal trial-price evaluator.
The formal results take the aggregated matrix, edge mapping and sourcing
envelopes as inputs. The numerical checks exercise that mapping in R.
