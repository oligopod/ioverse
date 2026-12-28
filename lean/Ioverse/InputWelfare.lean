import Ioverse.Demand
import Ioverse.Welfare

namespace Ioverse
open Lean.Grind Std
variable {I D R : Type} [Field R]

/-- A buyer pays t more per unit of input j. The value less payment
falls by t. This affine supply calculation never divides by a payment. -/
theorem input_rate_deviation (j : I) (others : List I) (w m q d : I → R)
    (t : R) (own : w j = 1) :
    ((m j - t) * (q j + t * d j) +
        profit others w m (fun i => q i + t * d i)) -
      (m j * q j + profit others w m q) =
    t * (-q j + profit (j :: others) w m d) - (t * t) * d j := by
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

/-- Fully owned Logit portfolio with common payment sensitivity a.
Every stationary markdown in levels is the reciprocal residual slope. -/
theorem input_logit_markdown (is : List I) (m s : I → R) (a : R)
    (hs : ∀ i ∈ is, s i ≠ 0) (ha : a ≠ 0) (hd : a * (1 - total is s) ≠ 0) :
    (∀ i ∈ is, s i * (-1 + a * m i - a * dot is s m) = 0) ↔
    (∀ i ∈ is, m i = 1 / (a * (1 - total is s))) := by
  have e : a * (1 - total is s) = a - a * total is s := by grind
  rw [e] at hd ⊢
  rw [← portfolio_markups is m s a a hs ha hd]
  constructor
  · intro h i hi
    have := h i hi
    grind
  · intro h i hi
    have := h i hi
    grind

/-- Entry i,j of a finite mixture's Jacobian. The level and tangent
equations for each normalized draw precede aggregation. -/
theorem mixed_logit_jacobian (draws : List D) (own : R)
    (w a raw denom s sj ds : D → R)
    (level : ∀ d ∈ draws, raw d = s d * denom d)
    (tangent : ∀ d ∈ draws, own * a d * raw d =
      ds d * denom d + s d * (a d * sj d * denom d))
    (nz : ∀ d ∈ draws, denom d ≠ 0) :
    dot draws w ds = total draws (fun d => w d * a d * s d * own)
      - total draws (fun d => w d * a d * s d * sj d) := by
  unfold dot
  rw [← total_sub]
  apply total_congr
  intro d hd
  rw [share_response _ _ _ _ _ _ _ (level d hd) (tangent d hd) (nz d hd)]
  grind

/-- Exact error from using a single price slope in place of draw slopes.
The inclusive value changes and weights are identical in both calculations. -/
theorem mixed_cv_gap (draws : List D) (mass common : R)
    (w a before after : D → R) :
    drawCV draws mass w a before after -
      drawCV draws mass w (fun _ => common) before after =
    mass * total draws (fun d =>
      w d * (after d - before d) * ((a d)⁻¹ - common⁻¹)) := by
  unfold drawCV
  rw [← total_scale, ← total_scale, ← total_scale, ← total_sub]
  apply total_congr
  intro d _
  simp only [Field.div_eq_mul_inv]
  grind

/-- Add the compensations on successive transitions, including the
transition from the initial state to the first state in the list. -/
def welfarePath (step : I → I → R) : I → List I → R
  | _, [] => 0
  | first, next :: rest => step first next + welfarePath step next rest

theorem compensation_chain (step : I → I → R) (cost : I → R)
    (h : ∀ i j, step i j = cost j - cost i) (start : I) (xs : List I) :
    welfarePath step start xs = cost (xs.foldl (fun _ j => j) start) - cost start := by
  induction xs generalizing start with
  | nil =>
    simp only [welfarePath, List.foldl_nil]
    grind
  | cons i is ih =>
    rw [welfarePath, List.foldl_cons, ih, h start i]
    grind

/-- With stable draws, mass and slopes, signed Logit compensation adds
along arbitrary finite paths. Use sign +1 for output and -1 for input. -/
theorem logit_cv_chain (draws : List D) (mass sign : R) (w a : D → R)
    (v : I → D → R) (start : I) (xs : List I) :
    welfarePath (fun i j => sign * drawCV draws mass w a (v i) (v j)) start xs =
      sign * drawCV draws mass w a (v start) (v (xs.foldl (fun _ j => j) start)) := by
  have step (i j : I) : sign * drawCV draws mass w a (v i) (v j) =
      sign * drawCV draws mass w a (v start) (v j) -
      sign * drawCV draws mass w a (v start) (v i) := by
    have := welfare_baseline draws mass w a (v start) (v i) (v j)
    grind
  have zero := welfare_baseline draws mass w a (v start) (v start) (v start)
  rw [compensation_chain _ (fun i => sign * drawCV draws mass w a (v start) (v i)) step]
  grind

/-- Scale each CES leg's budget to buy the initial utility at its own
starting prices. All unit expenditure indices must be nonzero. -/
theorem ces_cv_chain (budget : R) (p : I → R) (nz : ∀ i, p i ≠ 0)
    (start : I) (xs : List I) :
    welfarePath (fun i j => budget * (p i / p start) * (p j / p i - 1)) start xs =
      budget * (p (xs.foldl (fun _ j => j) start) / p start - 1) := by
  have step (i j : I) : budget * (p i / p start) * (p j / p i - 1) =
      budget * (p j / p start - 1) - budget * (p i / p start - 1) := by
    have := ces_rebase budget (p start) (p i) (p j) (nz start) (nz i)
    grind
  rw [compensation_chain _ (fun i => budget * (p i / p start - 1)) step]
  have := Field.mul_inv_cancel (nz start)
  simp only [Field.div_eq_mul_inv]
  grind

variable [LE R] [LT R] [LawfulOrderLT R] [IsLinearOrder R] [OrderedRing R]

/-- Positive payment sensitivity. An inclusive value decline requires
positive compensation per supplier. -/
theorem input_cv_loss (pre post alpha : R) (pos : 0 < alpha) :
    0 < (pre - post) / alpha ↔ post < pre := by
  rw [Field.div_eq_mul_inv]
  have inv : 0 < alpha⁻¹ := Field.IsOrdered.inv_pos_iff.mpr pos
  constructor
  · intro loss
    apply Classical.byContradiction
    intro bad
    have := OrderedRing.mul_nonneg (show 0 ≤ post - pre by grind)
      (show 0 ≤ alpha⁻¹ by grind)
    grind
  · intro lower
    exact OrderedRing.mul_pos (show 0 < pre - post by grind) inv

end Ioverse
