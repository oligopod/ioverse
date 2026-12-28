# Relative shares in a cell of any size

[Lean proofs](Ioverse/ShareVolume.lean) · [Numerical checks](../ci/check-share-volume.R)

For a cell of $n$ positive shares summing to one, let $H$ be the
[orthonormal Helmert basis](https://github.com/oligopod/antitrustBayes/blob/f370656510d6305b2fc6fdefb309a99c5bb4e75c/R/relative_shares.R#L15-L32)
in antitrustBayes and $z=H^\top\log x$. With one share determined by
the others and numerical floors inactive,

$$
\left|\det\frac{\partial z}{\partial(x_n,\ldots,x_2)}\right|
=\frac{1}{\sqrt n\prod_i x_i}.
$$

This factor converts density in contrast coordinates to density with
respect to the $n-1$ free shares. Its log adds across cells. It cancels
in a likelihood ratio when both models use the same fixed data, cells,
masks and transformation. It gives no density for the unobserved common
scale or for the original unnormalized quantities. The
[market data calculation](https://github.com/oligopod/antitrustBayes/blob/f370656510d6305b2fc6fdefb309a99c5bb4e75c/R/stan_data.R#L1-L25)
uses conditional quantity shares for both Logit and CES likelihoods.
CES supply and ordered rankings use revenue shares.

## Why two triangular changes of variables suffice

Start with mass $M$ and $k+1$ products. Assign $M(1-u)$ to product $k+1$
and split the remaining $Mu$ among the first $k$ products, with $0<u<1$.
Repeat in descending product order. Each free share depends only on its
own split and previous splits. Its diagonal derivative is $-M$ at this
stage. Write $D$ for the product of the absolute diagonal entries.

Order the contrasts in the same descending order. For

$$
z_k=\frac{\sum_{i=1}^k\log x_i-k\log x_{k+1}}{\sqrt{k(k+1)}},
$$

previous splits scale all $k+1$ shares together and cancel out. Later
splits can affect this contrast. Its diagonal derivative equals
$\sqrt{k/(k+1)}(1/u+1/(1-u))$ by the log derivative and `helmert_step`.
Write $J$ for the product of these positive diagonal entries. The share
and contrast Jacobians are triangular in opposite directions.

Let $P$ be the product of all shares. For one product $P=M$, $D=J=1$.
For the remaining $k$ products write $P',D',J'$ for their values at mass
$Mu$. The recursions are

$$
P=M(1-u)P',\quad D=MD',\quad
J=\sqrt{k/(k+1)}\,J'/[u(1-u)] .
$$

`volume_step` propagates $k(J'P')^2=(MuD')^2$ through this split.
`helmert_volume` proves $n(JP)^2=(MD)^2$ by induction. At $M=1$ the
absolute determinant is $J/D$ as claimed. The ordinary log derivative,
triangular determinant, chain rule and choice of the positive square
root enter outside Lean. The formal statement concerns the diagonal
products and uses squared coefficients.

**Example.** With four shares $(.1,.2,.3,.4)$ the absolute determinant
is $1/(2\times .0024)=208.3333$ to four decimals. For a singleton the
empty determinant is one. The script perturbs free shares while offsetting
the omitted share, differentiates the package transform numerically,
and compares both choices of omitted endpoint with the formula. It tests
cell sizes 1 through 9 and interleaved cells with unequal totals, including
a singleton, without fitting a model or running Stan.
