# Vertical production networks

[Network.lean](Ioverse/Network.lean) works over the same field and finite sums as
[Pricing.lean](Ioverse/Pricing.lean). A direction can move one price, a shared
quote or several controls at once. The results concern accounting and local
incentives at supplied values, including values away from an equilibrium.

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
In [the pricing code](https://github.com/oligopod/vertical/blob/de1684d5bc9913e389f2fb37620676cd24d9fde6/R/SupplyChainPricing.R),
direct invoice receipts and Bertrand own-price sales enter through
`volume + seller`. Cournot includes the price response inside `seller`.
The same accounting applies to the [circular calculation](https://github.com/oligopod/vertical/blob/de1684d5bc9913e389f2fb37620676cd24d9fde6/R/CircularSlopes.R).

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

## Check against R

From the repository root run `Rscript --vanilla ci/check-network-math.R`
with vertical and igraph installed. The script checks both a three-tier DAG
with a direct supplier-to-retailer link and a circular economy. It compares
quantities with a dense simultaneous solve, derivatives with independently
perturbed requirements and final sales, and profit gradients with centered
finite differences. It uses vertical's internal trial-price evaluator.
The formal results take the aggregated matrix, edge mapping and sourcing
envelopes as inputs. The numerical checks exercise that mapping in R.
