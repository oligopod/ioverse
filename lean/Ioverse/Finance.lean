import Ioverse.Finite

namespace Ioverse
open Lean.Grind Std
variable {I R : Type} [Field R]

/-- Inside participation under solvency weighting is the ratio of the
second to the first inside-participation moment. Unsolvent states have weight zero. -/
theorem solvent_share (states : List I) (w u : I → R) (s : R)
    (hg : total states (fun i => w i * (1 - u i)) ≠ 0) :
    s * (1 - total states (fun i => w i * u i * (1 - u i)) /
        total states (fun i => w i * (1 - u i))) =
    s * total states (fun i => w i * (1 - u i)^2) /
        total states (fun i => w i * (1 - u i)) := by
  have id : total states (fun i => w i * (1 - u i)^2) =
      total states (fun i => w i * (1 - u i)) -
      total states (fun i => w i * u i * (1 - u i)) := by
    rw [← total_sub]
    apply total_congr
    intro i _
    grind
  rw [id]
  have := Field.mul_inv_cancel hg
  simp only [Field.div_eq_mul_inv]
  grind

variable [LE R] [LT R] [LawfulOrderLT R] [IsLinearOrder R] [OrderedRing R]

/-- Single-market debt truncates from above in the outside share. -/
theorem solvent_cutoff (p d u : R) (hp : 0 < p) :
    d ≤ p * (1 - u) ↔ u ≤ 1 - d / p := by
  have hn : p ≠ 0 := by grind
  have eq : p * (1 - d / p) = p - d := by
    have := Field.mul_inv_cancel hn
    simp only [Field.div_eq_mul_inv]
    grind
  constructor
  · intro h
    apply Classical.byContradiction
    intro h'
    have hlt : 1 - d / p < u := by grind
    have := OrderedRing.mul_lt_mul_of_pos_left hlt hp
    rw [eq] at this
    grind
  · intro h
    have := OrderedRing.mul_le_mul_of_nonneg_left h (Preorder.le_of_lt hp)
    rw [eq] at this
    grind

def gapPlus (x : R) [Decidable (0 < x)] : R := if 0 < x then x else 0

variable [DecidableLT R]

omit [LE R] [LawfulOrderLT R] [IsLinearOrder R] [OrderedRing R] in
/-- Asset-scaled fixed-rate savings (clearing positive denominators).
The first square measures dispersion of positive gaps per asset, the
remaining term captures offsetting slack. -/
theorem pooling_decomposition (a b x y : R) :
    (a+b) * (b * gapPlus x ^ 2 + a * gapPlus y ^ 2) - a*b * gapPlus (x+y)^2 =
    (b * gapPlus x - a * gapPlus y)^2 +
      a*b * ((gapPlus x + gapPlus y)^2 - gapPlus (x+y)^2) := by grind

theorem pooling_bound (a b x y : R) (ha : 0 < a) (hb : 0 < b) :
    a*b * gapPlus (x+y)^2 ≤ (a+b) * (b * gapPlus x ^ 2 + a * gapPlus y ^ 2) := by
  have h : gapPlus (x+y) ≤ gapPlus x + gapPlus y := by
    unfold gapPlus
    split <;> split <;> split <;> grind
  have hz : 0 ≤ gapPlus (x+y) := by unfold gapPlus; split <;> grind
  have hp : 0 ≤ (gapPlus x + gapPlus y - gapPlus (x+y)) *
        (gapPlus x + gapPlus y + gapPlus (x+y)) :=
    OrderedRing.mul_nonneg (by grind) (by grind)
  have hn : 0 ≤ (gapPlus x + gapPlus y)^2 - gapPlus (x+y)^2 := by grind
  have ht := OrderedRing.mul_nonneg (Preorder.le_of_lt (OrderedRing.mul_pos ha hb)) hn
  have hs := OrderedRing.sq_nonneg (a := b * gapPlus x - a * gapPlus y)
  have := pooling_decomposition a b x y
  grind

/-- Cost identities clear denominators in the separate and combined treasuries.
A common curvature is essential. No independence assumption is used. -/
theorem pooling_savings (a b x y k ca cb cp : R)
    (ha : 0 < a) (hb : 0 < b) (hk : 0 ≤ k)
    (hca : 2*a*ca = k * gapPlus x ^ 2)
    (hcb : 2*b*cb = k * gapPlus y ^ 2)
    (hcp : 2*(a+b)*cp = k * gapPlus (x+y)^2) :
    cp ≤ ca + cb := by
  have h := OrderedRing.mul_le_mul_of_nonneg_left (pooling_bound a b x y ha hb) hk
  have e1 : 2*a*b*(a+b)*cp = k * (a*b * gapPlus (x+y)^2) := by
    rw [show 2*a*b*(a+b)*cp = a*b*(2*(a+b)*cp) by grind, hcp]
    grind
  have e2 : 2*a*b*(a+b)*(ca+cb) =
      k * ((a+b) * (b * gapPlus x ^ 2 + a * gapPlus y ^ 2)) := by
    rw [show 2*a*b*(a+b)*(ca+cb) = (a+b)*(b*(2*a*ca)+a*(2*b*cb)) by grind, hca, hcb]
    grind
  have pos : 0 < 2*a*b*(a+b) := by
    have one := OrderedRing.zero_lt_one (R := R)
    exact OrderedRing.mul_pos (OrderedRing.mul_pos (OrderedRing.mul_pos (by grind) ha) hb) (by grind)
  apply Classical.byContradiction
  intro bad
  have lt : ca+cb < cp := by grind
  have := OrderedRing.mul_lt_mul_of_pos_left lt pos
  rw [e1, e2] at this
  grind

omit [DecidableLT R] in
/-- Aggregate a pointwise cost bound with arbitrary nonnegative joint weights. -/
theorem expected_pooling_bound (states : List I) (w ca cb cp : I → R)
    (hw : ∀ i ∈ states, 0 ≤ w i)
    (hc : ∀ i ∈ states, cp i ≤ ca i + cb i) :
    dot states w cp ≤ dot states w ca + dot states w cb := by
  unfold dot
  induction states with
  | nil => simp; grind
  | cons i rest ih =>
    have tail := ih (fun j hj => hw j (by simp [hj])) (fun j hj => hc j (by simp [hj]))
    have now := OrderedRing.mul_le_mul_of_nonneg_left (hc i (by simp)) (hw i (by simp))
    simp only [total_cons]
    grind

omit [DecidableLT R] in
/-- Tightening the solvent support removes low participation states.
The weights include the inside participation factor. -/
theorem debt_truncation (kept lost : List I) (w t : I → R)
    (nonneg : ∀ i, 0 ≤ w i)
    (order : ∀ i ∈ kept, ∀ j ∈ lost, t j ≤ t i) :
    dot lost w t * total kept w ≤ dot kept w t * total lost w := by
  induction kept with
  | nil => unfold dot; simp; grind
  | cons i rest ih =>
    have tail := ih (fun j hj => order j (by simp [hj]))
    have point : dot lost w t ≤ t i * total lost w := by
      unfold dot
      rw [← total_scale]
      have aux : ∀ xs : List I, (∀ j ∈ xs, t j ≤ t i) →
          total xs (fun j => w j * t j) ≤ total xs (fun j => t i * w j) := by
        intro xs
        induction xs with
        | nil => simp; grind
        | cons j js hj =>
          intro bound
          have now := OrderedRing.mul_le_mul_of_nonneg_left (bound j (by simp)) (nonneg j)
          have tail' := hj (fun k hk => bound k (by simp [hk]))
          simp only [total_cons]
          grind
      exact aux lost (order i (by simp))
    have := OrderedRing.mul_le_mul_of_nonneg_left point (nonneg i)
    rw [total_cons, show dot (i::rest) w t = w i*t i + dot rest w t by rfl]
    grind

end Ioverse
