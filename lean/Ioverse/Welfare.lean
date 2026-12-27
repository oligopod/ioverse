import Ioverse.Finite

/-! Output-market compensation is positive for a loss of consumer welfare.
Inclusive values and expenditure indices are evaluated on each state's own
active products. Elementary log and power evaluations are external inputs. -/
namespace Ioverse
open Lean.Grind Std
variable {I D R : Type} [Field R]

/-- Within-nest log weight changes by L when quality rises by sigma L.
The price equivalent uses the signed price slope of this draw. -/
theorem logit_quality_price (v p alpha sigma L : R)
    (slope : alpha ≠ 0) (scale : sigma ≠ 0) :
    (v + sigma * L + alpha * p) / sigma =
      (v + alpha * (p + sigma * L / alpha)) / sigma ∧
    (v + sigma * L + alpha * p) / sigma - (v + alpha * p) / sigma = L := by
  have := Field.mul_inv_cancel slope
  have := Field.mul_inv_cancel scale
  simp only [Field.div_eq_mul_inv]
  grind

/-- Given the CES power law for the price multiplier, a multiplicative
quality change produces the same within-nest expenditure weight. -/
theorem ces_quality_price (v p k factor : R) (power : R → R)
    (mul : power (p * factor) = power p * power factor)
    (root : power factor = k) :
    (v * k) * power p = v * power (p * factor) := by
  rw [mul, root]
  grind

/-- Preserve active product identities as well as their weights, allowing
different nests or available products in each state. -/
def choiceValue (active : List I) (weight : I → R)
    (index : List (I × R) → R) : R :=
  index (active.map (fun i => (i, weight i)))

omit [Field R] in
theorem active_equivalence (active : List I) (w v : I → R)
    (index : List (I × R) → R) (same : ∀ i ∈ active, w i = v i) :
    choiceValue active w index = choiceValue active v index := by
  unfold choiceValue
  congr 1
  apply List.map_congr_left
  intro i hi
  rw [same i hi]

def drawCV (draws : List D) (mass : R) (weight alpha before after : D → R) :=
  mass * total draws (fun d => weight d * ((after d - before d) / alpha d))

/-- The welfare omitted by reusing new quality in the baseline is exactly
the compensation for the direct quality step. The second step may change
prices and active products. Draw weights and slopes stay fixed. -/
theorem welfare_baseline (draws : List D) (mass : R)
    (weight alpha before updated after : D → R) :
    drawCV draws mass weight alpha before after -
      drawCV draws mass weight alpha updated after =
    drawCV draws mass weight alpha before updated := by
  unfold drawCV
  rw [← total_scale, ← total_scale, ← total_scale, ← total_sub]
  apply total_congr
  intro d _
  simp only [Field.div_eq_mul_inv]
  grind

/-- Equivalent price changes may differ across BLP draws. Matching active
weights in each draw suffices, even if pre and post choice sets differ. -/
theorem draw_equivalent_price (draws : List D) (mass : R) (weight alpha before : D → R)
    (post : List I) (quality price : D → I → R) (index : D → List (I × R) → R)
    (same : ∀ d ∈ draws, ∀ i ∈ post, quality d i = price d i) :
    drawCV draws mass weight alpha before (fun d => choiceValue post (quality d) (index d)) =
    drawCV draws mass weight alpha before (fun d => choiceValue post (price d) (index d)) := by
  unfold drawCV
  congr 1
  apply total_congr
  intro d hd
  simp only [active_equivalence post _ _ (index d) (same d hd)]

/-- CES compensation uses the ratio of unit expenditure indices. Rebase
expenditure on the intermediate utility cost before adding a second step. -/
theorem ces_rebase (budget pre mid post : R) (p : pre ≠ 0) (m : mid ≠ 0) :
    budget * (post / pre - 1) =
      budget * (mid / pre - 1) + budget * (mid / pre) * (post / mid - 1) := by
  have := Field.mul_inv_cancel p
  have := Field.mul_inv_cancel m
  simp only [Field.div_eq_mul_inv]
  grind

variable [LE R] [LT R] [LawfulOrderLT R] [IsLinearOrder R] [OrderedRing R]

/-- At unchanged prices, a strictly higher inclusive value (e.g. entry
of a positive-weight good) requires negative compensation for a buyer.
Swapping states covers exit. -/
theorem cv_improvement (pre post alpha : R) (neg : alpha < 0) :
    (post - pre) / alpha < 0 ↔ pre < post := by
  rw [Field.div_eq_mul_inv]
  have inv : alpha⁻¹ < 0 := Field.IsOrdered.inv_neg_iff.mpr neg
  constructor
  · intro loss
    apply Classical.byContradiction
    intro bad
    have := OrderedRing.mul_nonneg (show 0 ≤ pre - post by grind)
      (show 0 ≤ -alpha⁻¹ by grind)
    grind
  · intro gain
    have := OrderedRing.mul_pos (show 0 < post - pre by grind)
      (show 0 < -alpha⁻¹ by grind)
    grind

/-- Entry increases one nest's mass. Hold all other nests and the outside
option fixed. Assume strictly increasing nest and log maps on nonnegative
and positive arguments respectively. Exit reverses the compensation. -/
theorem entry_exit_cv (other old extra alpha : R) (nest logValue : R → R)
    (neg : alpha < 0) (nonneg : 0 ≤ old) (entry : 0 < extra)
    (base : 0 < other + nest old)
    (group : ∀ a b : R, 0 ≤ a → a < b → nest a < nest b)
    (logInc : ∀ a b : R, 0 < a → a < b → logValue a < logValue b) :
    let pre := logValue (other + nest old)
    let post := logValue (other + nest (old + extra))
    (post - pre) / alpha < 0 ∧ 0 < (pre - post) / alpha := by
  intro pre post
  have gain := group old (old + extra) nonneg (by grind)
  have better : pre < post :=
    logInc _ _ base (by grind)
  have cv := (cv_improvement pre post alpha neg).mpr better
  have reverse : (pre - post) / alpha = -((post - pre) / alpha) := by
    simp only [Field.div_eq_mul_inv]
    grind
  grind

end Ioverse
