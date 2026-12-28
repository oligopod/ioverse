# Merger screens and partial ownership

[Screens.lean](Ioverse/Screens.lean) covers output markets with fixed products,
constant marginal costs, unit revenue retention and unchanged demand at the
prices being screened. It takes the demand slopes as inputs.

## Pressure and compensating costs

For a price change of product $i$, let $b=-\partial q_i/\partial p_i>0$,
$D_{ij}=(\partial q_j/\partial p_i)/b$ and $m_j=p_j-c_j$. Thus $D_{ii}=-1$.
Let $w$ be the row of profit weights normalized to $w_i=1$.
Define $P(w,m)=\sum_j w_j D_{ij}m_j$.

* `screen_gradient` shows that the change in the Bertrand profit derivative
  is $b[P(w',m')-P(w,m)]$. This uses the same quantities and slopes in
  both states, as in the fitted Bertrand `upp()` method for unit diagonal
  ownership. The derivative uses the package's quantity normalization.
* `screen_normalization` converts $P/p_i$ to the price ratios and Lerner
  margins used by `upp.bertrand()`. For a full merger of two previously
  independent single-product firms with no efficiencies, gross pressure
  in dollars is $D_{ij}m_j$. GUPPI divides this by $p_i$. The standalone
  function reports percentages, so divide by 100 to get a fraction.
* `guppi_net_upp` gives net pressure $D_{ij}(m_j+s_j)-s_i$ for level
  savings $s$. As implemented, the standalone function's nonnegative
  `mcDelta` multiplies cost by $1+\mathrm{mcDelta}$, so its implied
  level saving is $-c_j\mathrm{mcDelta}_j$. This sign convention matters.
* Assuming a stationary baseline, `cmcr_system` shows that restoring
  stationarity at the same prices requires $-P(w',s)=P(w',m)-P(w,m)$
  in every row. For the two-product merger, `cmcr_pair` eliminates the
  second equation and gives
  $s_i=D_{ij}(m_j+D_{ji}m_i)/(1-D_{ij}D_{ji})$ when the denominator
  is nonzero. `cmcr.bertrand()` divides the saving by baseline price
  or cost, then multiplies by 100. The finite system proof does not
  guarantee invertibility, optimality or a price prediction.

### Do the joint cost reductions restore the prices?

The fitted [UPP method](https://github.com/oligopod/antitrust/blob/5ec0ed92028519c05d018955a0822efaf9f38356/R/UPPMethods.R#L56)
takes the change in profit gradients. The fitted
[CMCR method](https://github.com/oligopod/antitrust/blob/5ec0ed92028519c05d018955a0822efaf9f38356/R/CMCRMethods.R#L65)
compares implied margins under each ownership at the old prices.
The [standalone screens](https://github.com/oligopod/antitrust/blob/5ec0ed92028519c05d018955a0822efaf9f38356/R/CMCRBertrandFunctions.R#L85)
take margins and diversion as inputs.

From the repository root run `Rscript --vanilla ci/check-horizontal-examples.R`.
The [example](../ci/check-horizontal-examples.R) merges firms A and B
in a three-product Logit market. At the original prices of 2.00, 2.20 and
2.50, the combined share is $S=0.60$. With fitted price slope $\alpha<0$,
the merged firm's [common dollar markup](Demand.md#multiproduct-bertrand)
must be $m=-1/[\alpha(1-S)]$. The target costs are therefore $2.00-m$
and $2.20-m$. Relative to the fitted baseline costs, these imply cuts
of about 46.4% and 44.2%.

The script checks both implied costs, applies both reductions simultaneously
as negative fractions, then solves the merger again. All three prices
return to their original levels within $10^{-6}$. The
[portfolio check](https://github.com/oligopod/antitrust/blob/5ec0ed92028519c05d018955a0822efaf9f38356/R/Equilibrium.R#L39)
also finds near-zero profit gradients and negative largest Hessian
eigenvalues for each owner. This supplies numerical evidence of local
optimality for this example. Global optimality, uniqueness and the
feasibility of the cost reductions remain separate questions.

## Ownership and concentration

For raw weights $A$, `own_profit_weight` and `stake_diversion` show that
dividing by $A_{ii}\ne0$ gives unit own weight and scales each diversion by
$A_{ij}/A_{ii}$. The result applies to the specified weights. The standalone
screens use the supplied ownership rows directly after diagonal normalization.

For control matrix $C$ and financial interests $O$,
[`HHI()`](https://github.com/oligopod/antitrust/blob/5ec0ed92028519c05d018955a0822efaf9f38356/R/HHIFunctions.R#L69) divides each
**column** of $C^\top O$ by its diagonal element. The resulting
quadratic form equals the one using **row** normalization of $O^\top C$
by `mhhi_transpose`. Transposing only one part of that convention can
change the result. Use nonzero diagonal exposures.

For old and new weights $W,V$ and shares $s,t$, `mhhi_decomposition` gives

$$
t^\top Vt-s^\top Ws =
s^\top(V-W)s+(t-s)^\top Vt+s^\top V(t-s).
$$

Only the first term remains at fixed shares. Fractional shares require
multiplication by 10,000 for the reported HHI points.
[The R checks](../ci/check-extra-math.R) use unequal diversion ratios
and asymmetric stakes and control.
