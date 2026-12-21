import Ioverse.Pricing

namespace Ioverse
open Lean.Grind
variable {I R : Type} [Field R]

/-- Differentiating weight_i = share_i * denominator. The own indicator
is 1 for i=j, 0 otherwise. k is the growth rate of weight_j. -/
theorem share_response (weight denom share changedShare own k ds : R)
    (level : weight = share * denom)
    (tangent : own * k * weight = ds * denom + share * (k * changedShare * denom))
    (h : denom ≠ 0) :
    ds = k * share * (own - changedShare) := by
  have inv := Field.mul_inv_cancel h
  grind

/-- In CES with a fixed expenditure budget, d/d log p_j of p_i q_i
equals expenditure times the revenue-share derivative. dq is the
quantity response to a unit log price move. -/
theorem ces_quantity_response (price quantity budget own share changedShare gamma dq : R)
    (level : price * quantity = budget * share)
    (tangent : own * price * quantity + price * dq =
      budget * ((1 - gamma) * share * (own - changedShare)))
    (hp : price ≠ 0) :
    dq = quantity * ((gamma - 1) * changedShare - gamma * own) := by
  have inv := Field.mul_inv_cancel hp
  grind

/-- Column j of the Logit derivative matrix in share units. -/
theorem logit_portfolio_foc (j : I) (others : List I)
    (w m s slope : I → R) (alpha : R) (own : w j = 1)
    (diag : slope j = alpha * s j * (1 - s j))
    (off : ∀ i ∈ others, slope i = -alpha * s i * s j) :
    s j + profit (j :: others) w m slope =
      s j * (1 + alpha * m j - alpha * profit (j :: others) w m s) := by
  have row : profit others w m slope = (-alpha * s j) * profit others w m s := by
    unfold profit
    rw [← total_scale]
    apply total_congr
    intro i hi
    rw [off i hi]
    grind
  change s j + (w j * (m j * slope j) + profit others w m slope) =
      s j * (1 + alpha * m j - alpha * (w j * (m j * s j) + profit others w m s))
  rw [row, diag, own]
  grind

/-- d profit / d log p_j divided by expenditure. m is the Lerner
index, s the revenue share, and e_i the elasticity of q_i to p_j. -/
theorem ces_portfolio_foc (j : I) (others : List I)
    (w m s e : I → R) (gamma : R) (own : w j = 1)
    (diag : e j = -gamma + (gamma - 1) * s j)
    (off : ∀ i ∈ others, e i = (gamma - 1) * s j) :
    s j + profit (j :: others) w m (fun i => s i * e i) =
      s j * (1 - gamma * m j + (gamma - 1) * profit (j :: others) w m s) := by
  have row : profit others w m (fun i => s i * e i) =
      ((gamma - 1) * s j) * profit others w m s := by
    unfold profit
    rw [← total_scale]
    apply total_congr
    intro i hi
    dsimp only
    rw [off i hi]
    grind
  change s j + (w j * (m j * (s j * e j)) + profit others w m (fun i => s i * e i)) =
      s j * (1 - gamma * m j + (gamma - 1) * (w j * (m j * s j) + profit others w m s))
  rw [row, diag, own]
  grind

/-- A firm with common portfolio control has one markup across all
products whenever these first-order conditions hold. Conversely the
closed form solves every equation. This is conditional on the shares. -/
theorem portfolio_markups (is : List I) (m s : I → R) (b d : R)
    (hs : ∀ i ∈ is, s i ≠ 0) (hb : b ≠ 0) (hd : b - d * total is s ≠ 0) :
    (∀ i ∈ is, s i * (1 - b * m i + d * dot is s m) = 0) ↔
    (∀ i ∈ is, m i = 1 / (b - d * total is s)) := by
  have inv := Field.mul_inv_cancel hd
  constructor
  · intro foc i hi
    have eq (j : I) (hj : j ∈ is) : 1 - b * m j + d * dot is s m = 0 := by
      have h := foc j hj
      have u := Field.mul_inv_cancel (hs j hj)
      grind
    have agg : dot is s m = m i * total is s := by
      unfold dot
      rw [← total_scale]
      apply total_congr
      intro j hj
      have h := eq i hi
      have g := eq j hj
      have ib := Field.mul_inv_cancel hb
      grind
    have h := eq i hi
    rw [agg] at h
    rw [Field.div_eq_mul_inv]
    grind
  · intro mark i hi
    have agg : dot is s m = m i * total is s := by
      unfold dot
      rw [← total_scale]
      apply total_congr
      intro j hj
      rw [mark i hi, mark j hj]
      grind
    rw [agg, mark i hi, Field.div_eq_mul_inv]
    grind

theorem logit_markup (is : List I) (m s : I → R) (alpha : R)
    (hs : ∀ i ∈ is, s i ≠ 0) (ha : -alpha ≠ 0)
    (hd : -alpha * (1 - total is s) ≠ 0) :
    (∀ i ∈ is, s i * (1 + alpha * m i - alpha * dot is s m) = 0) ↔
    (∀ i ∈ is, m i = 1 / (-alpha * (1 - total is s))) := by
  have e : -alpha * (1 - total is s) = -alpha - -alpha * total is s := by grind
  rw [e] at hd ⊢
  rw [← portfolio_markups is m s (-alpha) (-alpha) hs ha hd]
  have ident (i : I) : 1 + alpha * m i - alpha * dot is s m = 1 - -alpha * m i + -alpha * dot is s m := by grind
  simp only [ident]

theorem ces_markup (is : List I) (m s : I → R) (gamma : R)
    (hs : ∀ i ∈ is, s i ≠ 0) (hg : gamma ≠ 0)
    (hd : gamma - (gamma - 1) * total is s ≠ 0) :
    (∀ i ∈ is, s i * (1 - gamma * m i + (gamma - 1) * dot is s m) = 0) ↔
    (∀ i ∈ is, m i = 1 / (gamma - (gamma - 1) * total is s)) :=
  portfolio_markups is m s gamma (gamma - 1) hs hg hd

end Ioverse
