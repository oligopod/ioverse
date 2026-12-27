import Ioverse.Pricing

/-! Interior output Cournot. Rows of inverse demand are prices and columns
are quantity controls. Use one row of normalized ownership weights at a time. -/
namespace Ioverse
open Lean.Grind
variable {I R : Type} [Field R]

/-- Apply a left inverse K to the differentiated demand equation J dp = dq.
Neither symmetry nor diagonal ownership is assumed. -/
theorem inverse_demand_response (is : List I) (J K : I → I → R) (dp dq : I → R)
    (left : ∀ v, mv is K (mv is J v) = v) (demand : mv is J dp = dq) :
    dp = mv is K dq := by
  rw [← demand, left]

/-- A unit change in quantity j moves all prices in column j.
Constant marginal costs and affine inverse demand give the exact remainder.
For nonlinear inverse demand the first coefficient applies to the tangent. -/
theorem cournot_portfolio_deviation (j : I) (others : List I) (a m q : I → R)
    (K : I → I → R) (t : R) (own : a j = 1) :
    (m j + t * K j j) * (q j + t) +
      profit others a (fun i => m i + t * K i j) q -
      profit (j :: others) a m q =
    t * (m j + mv (j :: others) (tr K) (fun i => a i * q i) j) +
      t * t * K j j := by
  have other :
      profit others a (fun i => m i + t * K i j) q - profit others a m q =
        t * mv others (tr K) (fun i => a i * q i) j := by
    unfold profit mv tr
    rw [← total_sub, ← total_scale]
    apply total_congr
    intro i _
    grind
  unfold profit mv tr at *
  simp only [total_cons, own]
  grind

/-- Aggregate the relative-quantity responses with arbitrary weights.
u is a price change for Logit or a log-price change for CES. -/
theorem cournot_response_sum (is : List I) (a s u v : I → R) (b c : R)
    (response : ∀ i ∈ is, v i = -b * u i + c * dot is s u) :
    profit is a s v = -b * profit is a s u + c * dot is s u * dot is a s := by
  unfold profit
  unfold dot
  rw [← total_scale, ← total_scale _ (c * _), ← total_add]
  apply total_congr
  intro i hi
  rw [response i hi]
  unfold dot
  grind

/-- Recover the common inverse-demand term for any quantity direction.
The individual equations then give each price response. -/
theorem cournot_inverse_common (is : List I) (s u v : I → R) (b c : R)
    (response : ∀ i ∈ is, v i = -b * u i + c * dot is s u)
    (regular : b - c * total is s ≠ 0) :
    dot is s u = -dot is s v / (b - c * total is s) := by
  have sum := cournot_response_sum is (fun _ => 1) s u v b c response
  have ones (x : I → R) : total is (fun i => (1 : R) * x i) = total is x := by
    apply total_congr
    intro i _
    grind
  unfold profit dot at *
  rw [ones, ones, ones] at sum
  rw [Field.div_eq_mul_inv]
  have := Field.mul_inv_cancel regular
  grind

/-- Normalize the focal quantity direction so both ordinary and ownership-
weighted share sums of v are one. Stationarity then determines the margin. -/
theorem cournot_rank_one_margin (is : List I) (a s u v : I → R) (b c m : R)
    (response : ∀ i ∈ is, v i = -b * u i + c * dot is s u)
    (unit : dot is s v = 1) (owned : profit is a s v = 1)
    (foc : m + profit is a s u = 0)
    (slope : b ≠ 0) (regular : b - c * total is s ≠ 0) :
    m = 1 / b + c * dot is a s / (b * (b - c * total is s)) := by
  have common := cournot_inverse_common is s u v b c response regular
  have weighted := cournot_response_sum is a s u v b c response
  rw [unit] at common
  rw [owned, common] at weighted
  have ib := Field.mul_inv_cancel slope
  have id := Field.mul_inv_cancel regular
  have both : b * (b - c * total is s) ≠ 0 := by grind
  have inv := Field.mul_inv_cancel both
  simp only [Field.div_eq_mul_inv] at *
  grind

/-- Individual price response for arbitrary relative quantity changes.
This inverts the diagonal plus rank-one system without assuming the inverse. -/
theorem cournot_inverse_row (is : List I) (s u v : I → R) (b c : R)
    (response : ∀ i ∈ is, v i = -b * u i + c * dot is s u)
    (slope : b ≠ 0) (regular : b - c * total is s ≠ 0) (i : I) (hi : i ∈ is) :
    u i = -(v i + c * (dot is s v / (b - c * total is s))) / b := by
  have row := response i hi
  rw [cournot_inverse_common is s u v b c response regular] at row
  have := Field.mul_inv_cancel slope
  simp only [Field.div_eq_mul_inv] at row ⊢
  grind

end Ioverse
