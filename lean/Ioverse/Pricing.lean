import Ioverse.Finite

namespace Ioverse
open Lean.Grind
variable {I R : Type} [Field R]

/-- Profit on a portfolio. Weights permit partial ownership. -/
def profit (is : List I) (weight margin q : I → R) : R :=
  total is (fun i => weight i * (margin i * q i))

/-- Exact change when margins and quantities vary along an affine path.
The first coefficient is the multiproduct Bertrand directional condition. -/
theorem bertrand_deviation (is : List I) (w m q u d : I → R) (t : R) :
    profit is w (fun i => m i + t * u i) (fun i => q i + t * d i)
      - profit is w m q =
    t * (profit is w u q + profit is w m d) + (t * t) * profit is w u d := by
  unfold profit
  rw [← total_sub, ← total_add, ← total_scale, ← total_scale, ← total_add]
  apply total_congr
  intro i _
  grind

/-- A single product j changes price by t. The list others excludes j.
For locally affine demand the linear coefficient is the usual own quantity
plus the ownership-weighted sum of margin times the demand derivative.
The quadratic coefficient is the focal product's own quantity slope. -/
theorem own_price_deviation (j : I) (others : List I) (w m q d : I → R)
    (t : R) (own : w j = 1) :
    ((m j + t) * (q j + t * d j) +
        profit others w m (fun i => q i + t * d i)) -
      (m j * q j + profit others w m q) =
    t * (q j + profit (j :: others) w m d) + (t * t) * d j := by
  have other :
      profit others w m (fun i => q i + t * d i) =
      profit others w m q + t * profit others w m d := by
    unfold profit
    rw [← total_scale, ← total_add]
    apply total_congr
    intro i _
    grind
  rw [other]
  unfold profit
  rw [total_cons]
  grind

/-- For an own-price move, u is one at the focal product and zero elsewhere.
Its directly retained sales then equal own sales if the ownership weight is one.
A stationary price eliminates the first-order term in the exact deviation. -/
theorem bertrand_stationary (is : List I) (w m q u d : I → R) (t : R)
    (foc : profit is w u q + profit is w m d = 0) :
    profit is w (fun i => m i + t * u i) (fun i => q i + t * d i)
      - profit is w m q = (t * t) * profit is w u d := by
  rw [bertrand_deviation, foc]
  grind

/-- Internal transfers cancel product by product when a unit of the
upstream good is used for each downstream sale and both tiers have the
same weight. The result applies even if each transfer price differs. -/
theorem integrated_profit (is : List I) (w p transfer cu cd q : I → R) :
    profit is w (fun i => transfer i - cu i) q +
      profit is w (fun i => p i - transfer i - cd i) q =
    profit is w (fun i => p i - cu i - cd i) q := by
  unfold profit
  rw [← total_add]
  apply total_congr
  intro i _
  grind

/-- Holding the wholesale price fixed, the integrated retailer adds the
upstream margin times the quantity response to its own price incentive. -/
theorem vertical_incentive (is : List I) (w p transfer cu cd q u d : I → R) :
    (profit is w u q + profit is w (fun i => p i - cu i - cd i) d) -
      (profit is w u q + profit is w (fun i => p i - transfer i - cd i) d) =
    profit is w (fun i => transfer i - cu i) d := by
  have h := integrated_profit is w p transfer cu cd d
  grind

/-- A statutory rate is a fraction of the net price. -/
theorem tariff_conversion (d : R) (h : 1 + d ≠ 0) :
    1 - d / (1 + d) = 1 / (1 + d) := by
  have inv := Field.mul_inv_cancel h
  simp only [Field.div_eq_mul_inv]
  grind

/-- Variable profits under product-specific retention rates r. The retention
factor stays inside the sum. Quantities may be zero. -/
theorem retained_profit (is : List I) (w p c r q : I → R)
    (hr : ∀ i ∈ is, r i ≠ 0) :
    profit is w (fun i => r i * p i - c i) q =
    profit is (fun i => w i * r i) (fun i => p i - c i / r i) q := by
  unfold profit
  apply total_congr
  intro i hi
  have inv := Field.mul_inv_cancel (hr i hi)
  simp only [Field.div_eq_mul_inv]
  grind

/-- Only a common retention rate is factored out in this result. -/
theorem common_retention (is : List I) (w p c q : I → R) (r : R) (hr : r ≠ 0) :
    profit is w (fun i => r * p i - c i) q =
    r * profit is w (fun i => p i - c i / r) q := by
  rw [retained_profit is w p c (fun _ => r) q (fun _ _ => hr)]
  unfold profit
  rw [← total_scale]
  apply total_congr
  intro i _
  grind

/-- Government receipts plus producer profit at physical cost recover
the untaxed accounting margin, evaluated at the same prices and sales. -/
theorem tariff_accounting (is : List I) (p c r q : I → R) :
    profit is (fun _ => 1) (fun i => r i * p i - c i) q +
    profit is (fun _ => 1) (fun i => (1 - r i) * p i) q =
    profit is (fun _ => 1) (fun i => p i - c i) q := by
  unfold profit
  rw [← total_add]
  apply total_congr
  intro i _
  grind

end Ioverse
