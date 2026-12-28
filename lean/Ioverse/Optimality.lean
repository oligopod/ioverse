import Ioverse.Finite

/-! Finite unilateral deviations. No assumption that a local optimum is global. -/
namespace Ioverse
open Lean.Grind Std

variable {I R : Type} [Field R] [LE R] [LT R] [LawfulOrderLT R]
    [IsLinearOrder R] [OrderedRing R]

theorem sum_upper_bound (is : List I) (f g : I → R)
    (bound : ∀ i ∈ is, f i ≤ g i) : total is f ≤ total is g := by
  induction is with
  | nil => simp; grind
  | cons i rest ih =>
    have hi := bound i (by simp)
    have tail := ih (fun j hj => bound j (by simp [hj]))
    simp only [total_cons]
    grind

/-- For normalized demand with fixed rival and outside mass B, compare the
candidate V with the profit U at a simultaneous change of all own prices.
The product bounds are on unnormalized contributions net of V. -/
theorem portfolio_best_response (is : List I) (w m v n : I → R) (B V U : R)
    (base : V * (B + total is w) = dot is w m)
    (alt : U * (B + total is v) = dot is v n)
    (pos : 0 < B + total is v)
    (bound : ∀ i ∈ is, v i * (n i - V) ≤ w i * (m i - V)) :
    U ≤ V := by
  have decomp (a b : I → R) :
      total is (fun i => a i * (b i - V)) = dot is a b - V * total is a := by
    unfold dot
    rw [← total_scale, ← total_sub]
    apply total_congr
    intro i _
    grind
  have h := sum_upper_bound is _ _ bound
  rw [decomp, decomp] at h
  apply Classical.byContradiction
  intro bad
  have := OrderedRing.mul_lt_mul_of_pos_right (show V < U by grind) pos
  grind

/-- Logit. w/v = exp(a * (p' - p)). The elementary exponential
support inequality supplies the final premise, at any deviation. -/
theorem logit_global_response (is : List I) (w v p r c : I → R) (a B V U : R)
    (ha : 0 < a)
    (base : V * (B + total is w) = dot is w (fun i => p i - c i))
    (alt : U * (B + total is v) = dot is v (fun i => r i - c i))
    (pos : 0 < B + total is v)
    (foc : ∀ i ∈ is, a * (p i - c i - V) = 1)
    (support : ∀ i ∈ is, v i * (1 + a * (r i - p i)) ≤ w i) :
    U ≤ V := by
  apply portfolio_best_response is w _ v _ B V U base alt pos
  intro i hi
  have f := foc i hi
  have h := support i hi
  have e : a * (r i - c i - V) = 1 + a * (r i - p i) := by grind
  apply Classical.byContradiction
  intro bad
  have lt : w i * (p i - c i - V) < v i * (r i - c i - V) := by grind
  have hlt := OrderedRing.mul_lt_mul_of_pos_left lt ha
  rw [show a * (w i * (p i - c i - V)) = w i * (a * (p i - c i - V)) by grind,
      show a * (v i * (r i - c i - V)) = v i * (a * (r i - c i - V)) by grind,
      f, e] at hlt
  grind

/-- CES. m,n are proportional margins and t is the ratio of new to old
price. Convexity of t^gamma gives v*(1+gamma*(t-1)) ≤ w*t.
All profits are measured per unit of total expenditure. -/
theorem ces_global_response (is : List I) (w v m n t : I → R) (g B V U : R)
    (base : V * (B + total is w) = dot is w m)
    (alt : U * (B + total is v) = dot is v n)
    (pos : 0 < B + total is v)
    (foc : ∀ i ∈ is, g * (m i - V) = 1 - V)
    (margin : ∀ i ∈ is, t i * (1 - n i) = 1 - m i)
    (positive : ∀ i ∈ is, 0 < t i)
    (surplus : ∀ i ∈ is, 0 ≤ m i - V)
    (support : ∀ i ∈ is, v i * (1 + g * (t i - 1)) ≤ w i * t i) :
    U ≤ V := by
  apply portfolio_best_response is w m v n B V U base alt pos
  intro i hi
  have f := foc i hi
  have k := margin i hi
  have eq : (1 + g * (t i - 1)) * (m i - V) = t i * (n i - V) := by
    rw [show (1 + g * (t i - 1)) * (m i - V) =
      (m i - V) + (t i - 1) * (g * (m i - V)) by grind, f]
    grind
  have h := OrderedRing.mul_le_mul_of_nonneg_right (support i hi) (surplus i hi)
  rw [show v i * (1 + g * (t i - 1)) * (m i - V) =
      v i * ((1 + g * (t i - 1)) * (m i - V)) by grind, eq] at h
  apply Classical.byContradiction
  intro bad
  have lt : w i * (m i - V) < v i * (n i - V) := by grind
  have := OrderedRing.mul_lt_mul_of_pos_left lt (positive i hi)
  grind

/-- A plant can shift its limited total capacity among all its goods.
p is the candidate price, r the deviation price and b the absolute slope
of each affine residual demand. For a leader this requires that the same
affine follower response applies at the deviation. C and D are total costs. -/
theorem capacity_best_response (is : List I) (q y p r b : I → R)
    (K shadow C D mc : R)
    (_feasible : total is q ≤ K) (alternative : total is y ≤ K)
    (nonneg : ∀ i ∈ is, 0 ≤ y i ∧ 0 ≤ q i ∧ 0 ≤ b i)
    (prices : ∀ i ∈ is, r i - p i = -b i * (y i - q i))
    (convex : mc * (total is y - total is q) ≤ D - C)
    (dual : 0 ≤ shadow) (slack : shadow * (K - total is q) = 0)
    (kkt : ∀ i ∈ is, p i - b i * q i ≤ mc + shadow ∧
      (mc + shadow - (p i - b i * q i)) * q i = 0) :
    dot is r y - D ≤ dot is p q - C := by
  have point (i : I) (hi : i ∈ is) :
      r i * y i - p i * q i ≤ (mc + shadow) * (y i - q i) := by
    obtain ⟨hy, _, hb⟩ := nonneg i hi
    obtain ⟨bound, comp⟩ := kkt i hi
    have h := prices i hi
    have slope := OrderedRing.mul_le_mul_of_nonneg_right bound hy
    have loss := OrderedRing.mul_nonneg hb (OrderedRing.sq_nonneg (a := y i - q i))
    have expand : r i * y i - p i * q i =
        (p i - b i * q i) * (y i - q i) - b i * (y i - q i)^2 := by grind
    rw [expand]
    grind
  have h := sum_upper_bound is _ _ point
  rw [total_sub, total_scale, total_sub] at h
  have := OrderedRing.mul_le_mul_of_nonneg_left alternative dual
  unfold dot
  grind

end Ioverse
