import Ioverse.Pricing

namespace Ioverse
open Lean.Grind
variable {I R : Type} [Field R]

/-- A multiplier on q ≤ cap enters the price FOC as an extra marginal cost.
Here dq is the derivative of unconstrained demand holding rivals fixed. -/
theorem quota_shadow (p q dq c rent : R) (slope : dq ≠ 0) :
    q + (p - c - rent) * dq = 0 ↔ rent = p - c + q / dq := by
  have inv := Field.mul_inv_cancel slope
  simp only [Field.div_eq_mul_inv]
  constructor <;> intro h <;> grind

/-- A slack quota with complementary slackness carries no scarcity value. -/
theorem quota_slack (cap q rent : R) (slack : cap - q ≠ 0)
    (complement : rent * (cap - q) = 0) : rent = 0 := by
  have inv := Field.mul_inv_cancel slack
  grind

/-- For a single-product firm the statutory rate d raises the effective cost
by d*c. Multiplication by 1+d converts the taxed FOC into the quota FOC. -/
theorem quota_tariff_foc (p q dq c d : R) (hd : 1 + d ≠ 0) :
    q / (1 + d) + (p / (1 + d) - c) * dq = 0 ↔
    q + (p - c - d * c) * dq = 0 := by
  have inv := Field.mul_inv_cancel hd
  simp only [Field.div_eq_mul_inv]
  constructor <;> intro h <;> grind

/-- The two policies support the same local condition exactly when the
multiplier equals d*c. The quantity must be feasible at the given price. -/
theorem quota_match (p q dq c d rent : R) (hd : 1 + d ≠ 0) (slope : dq ≠ 0)
    (quota : q + (p - c - rent) * dq = 0) :
    q / (1 + d) + (p / (1 + d) - c) * dq = 0 ↔ rent = d * c := by
  rw [quota_tariff_foc p q dq c d hd]
  have inv := Field.mul_inv_cancel slope
  constructor <;> intro h <;> grind

/-- A tariff payment per unit differs from the matching quota multiplier
by the statutory rate times the after-duty markup. -/
theorem quota_wedge (p c d : R) (hd : 1 + d ≠ 0) :
    p - p / (1 + d) - d * c = d * (p / (1 + d) - c) := by
  have inv := Field.mul_inv_cancel hd
  simp only [Field.div_eq_mul_inv]
  grind

/-- Fixed-basket relative change. Use q₁ for Paasche and q₀ for Laspeyres. -/
def basketChange (is : List I) (q p₀ p₁ : I → R) : R :=
  dot is q p₁ / dot is q p₀ - 1

/-- The aggregate change equals a base-price expenditure-weighted
average of product changes, for either choice of quantity weights. -/
theorem basket_relative (is : List I) (q p₀ p₁ : I → R)
    (hp : ∀ i ∈ is, p₀ i ≠ 0) (hb : dot is q p₀ ≠ 0) :
    basketChange is q p₀ p₁ =
      total is (fun i => q i * p₀ i * (p₁ i / p₀ i - 1)) / dot is q p₀ := by
  have level : total is (fun i => q i * p₀ i * (p₁ i / p₀ i - 1)) =
      dot is q p₁ - dot is q p₀ := by
    unfold dot
    rw [← total_sub]
    apply total_congr
    intro i hi
    have inv := Field.mul_inv_cancel (hp i hi)
    simp only [Field.div_eq_mul_inv]
    grind
  rw [level]
  unfold basketChange
  have inv := Field.mul_inv_cancel hb
  simp only [Field.div_eq_mul_inv]
  grind

/-- Common rescaling of quantities, e.g. converting sales to normalized
market shares, leaves either proportional index unchanged. -/
theorem basket_scale (is : List I) (q p₀ p₁ : I → R) (k : R)
    (hk : k ≠ 0) (hb : dot is q p₀ ≠ 0) :
    basketChange is (fun i => k * q i) p₀ p₁ = basketChange is q p₀ p₁ := by
  have scale (p : I → R) : dot is (fun i => k * q i) p = k * dot is q p := by
    unfold dot
    rw [← total_scale]
    apply total_congr
    intro i _
    grind
  unfold basketChange
  rw [scale, scale]
  have inv := Field.mul_inv_cancel hb
  have kinv := Field.mul_inv_cancel hk
  have nz : k * dot is q p₀ ≠ 0 := by intro h; grind
  have both := Field.mul_inv_cancel nz
  simp only [Field.div_eq_mul_inv]
  grind

/-- The incremental expenditure of a basket separates into the change
in producer revenue and the change in tariff receipts, at those quantities. -/
theorem basket_tariff_units (is : List I) (q p₀ p₁ r₀ r₁ : I → R) :
    dot is q p₁ - dot is q p₀ =
      dot is q (fun i => r₁ i * p₁ i - r₀ i * p₀ i) +
      dot is q (fun i => (1 - r₁ i) * p₁ i - (1 - r₀ i) * p₀ i) := by
  unfold dot
  rw [← total_sub, ← total_add]
  apply total_congr
  intro i _
  grind

/-- Paasche minus Laspeyres arises from the change in the basket.
Cross-multiplication avoids denominators formed from post prices. -/
theorem paasche_laspeyres (is : List I) (q₀ q₁ p₀ p₁ : I → R)
    (h₀ : dot is q₀ p₀ ≠ 0) (h₁ : dot is q₁ p₀ ≠ 0) :
    (basketChange is q₁ p₀ p₁ - basketChange is q₀ p₀ p₁) *
      dot is q₁ p₀ * dot is q₀ p₀ =
    dot is q₁ p₁ * dot is q₀ p₀ - dot is q₀ p₁ * dot is q₁ p₀ := by
  have i₀ := Field.mul_inv_cancel h₀
  have i₁ := Field.mul_inv_cancel h₁
  unfold basketChange
  simp only [Field.div_eq_mul_inv]
  grind

/-- Level changes use the normalized basket. Multiplying the proportional
change by its base unit value gives the level change. -/
theorem basket_level (is : List I) (q p₀ p₁ : I → R)
    (h : dot is q p₀ ≠ 0) :
    basketChange is q p₀ p₁ * (dot is q p₀ / total is q) =
    dot is q (fun i => p₁ i - p₀ i) / total is q := by
  have diff : dot is q (fun i => p₁ i - p₀ i) = dot is q p₁ - dot is q p₀ := by
    unfold dot
    rw [← total_sub]
    apply total_congr
    intro i _
    grind
  rw [diff]
  have inv := Field.mul_inv_cancel h
  unfold basketChange
  simp only [Field.div_eq_mul_inv]
  grind

end Ioverse
