import Ioverse.Screens
import Ioverse.Vertical

/-! A retail decision may affect an owner's profits on both sides of the
market. In the bargaining equations the two outside options need not agree. -/
namespace Ioverse
open Lean.Grind Std
variable {I K R : Type} [Field R]

/-- Aggregate each investor's positions on both tiers before normalizing.
Both margins are in levels. The retail and supply legs use the SAME
diagonal, the controller's exposure to the focal retail margin. -/
theorem linked_control (ks : List K) (control up down : K → I → R) (i j : I)
    (mu md : R) :
    (total ks (fun k => control k i * (up k j * mu + down k j * md))) /
      jointStake ks control down i i =
    jointStake ks control up i j / jointStake ks control down i i * mu +
      profitWeight (jointStake ks control down) i j * md := by
  unfold profitWeight jointStake
  rw [show (total ks (fun k => control k i * (up k j * mu + down k j * md))) =
          mu * total ks (fun k => control k i * up k j) +
          md * total ks (fun k => control k i * down k j) by
        rw [← total_scale, ← total_scale, ← total_add]
        apply total_congr
        intro k _
        grind]
  simp only [Field.div_eq_mul_inv]
  grind

/-- A sole controller picks out its own row. Enumerate that firm first
and all other investors once. Apply separately to upstream and retail stakes. -/
theorem sole_controller (others : List K) (firm : K) (control stake : K → I → R)
    (i j : I) (own : control firm i = 1)
    (rest : ∀ k ∈ others, control k i = 0) :
    jointStake (firm :: others) control stake i j = stake firm j := by
  have h : total others (fun k => control k i * stake k j) = 0 := by
    rw [← total_zero others (R := R)]
    apply total_congr
    intro k hk
    rw [rest k hk]
    grind
  unfold jointStake
  rw [total_cons, own, h]
  grind

/-- Reassigning assets changes the retail gradient at unchanged prices,
unit costs, demand slopes and unit own weight. The within-tier change alone
misses the supply margin on sales to other retailers. -/
theorem linked_reassignment (is : List I) (u v d e mu md slope : I → R) (q : R) :
    (q + profit is v mu slope + profit is e md slope) -
      (q + profit is u mu slope + profit is d md slope) =
    profit is (fun j => v j - u j) mu slope +
      profit is (fun j => e j - d j) md slope := by
  unfold profit
  have hu : total is (fun j => v j * (mu j * slope j)) -
      total is (fun j => u j * (mu j * slope j)) =
      total is (fun j => (v j - u j) * (mu j * slope j)) := by
    rw [← total_sub]
    apply total_congr
    intro j _
    grind
  have hd : total is (fun j => e j * (md j * slope j)) -
      total is (fun j => d j * (md j * slope j)) =
      total is (fun j => (e j - d j) * (md j * slope j)) := by
    rw [← total_sub]
    apply total_congr
    intro j _
    grind
  grind

/-- The transfer derivative vanishes precisely when the two normalized
holdings coincide, for a product with a nonzero quantity response. -/
theorem transfer_neutral (u d mu md change slope : R) (hc : change ≠ 0)
    (hs : slope ≠ 0) :
    ((u * (mu + change) + d * (md - change)) * slope =
     (u * mu + d * md) * slope) ↔ u = d := by
  have ci := Field.mul_inv_cancel hc
  have si := Field.mul_inv_cancel hs
  constructor <;> intro h <;> grind

/-- A and B are the incremental profits recaptured on other links in
disagreement, per focal sale. l denotes the retailer's Nash weight.
This rearranges the first-order condition at unit retention. -/
theorem disagreement_transfer (w p cu cd A B l : R) :
    l * (w - cu - A) = (1 - l) * (p - w - cd - B) ↔
    w = l * (cu + A) + (1 - l) * (p - cd - B) := by
  constructor <;> intro h <;> grind

/-- Conditional on a stationary transfer, a positive surplus net of both
outside options is necessary and sufficient for strict participation. -/
theorem disagreement_participation [LE R] [LT R] [LawfulOrderLT R]
    [IsLinearOrder R] [OrderedRing R] (w p cu cd A B l : R)
    (lo : 0 < l) (hi : l < 1)
    (stationary : l * (w - cu - A) = (1 - l) * (p - w - cd - B)) :
    (0 < w - cu - A ∧ 0 < p - w - cd - B) ↔ 0 < p - cu - cd - A - B := by
  have split := (disagreement_transfer w p cu cd A B l).mp stationary
  have seller : w - cu - A = (p - cu - cd - A - B) * (1 - l) := by grind
  have buyer : p - w - cd - B = (p - cu - cd - A - B) * l := by grind
  constructor
  · intro h
    obtain ⟨hu, hd⟩ := h
    grind
  · intro h
    rw [seller, buyer]
    exact ⟨OrderedRing.mul_pos h (show 0 < 1 - l by grind), OrderedRing.mul_pos h lo⟩

/-- Two single-product pairs with outside demand. s and t are own and
rival shares. dp and dr are the two retail price responses. The first
hypothesis is the differentiated Logit markup, the second follows from
the transfer formula with fixed bargaining weight l. -/
theorem linked_response (s t l dp dr dw dcu dcd dA dB : R)
    (retail : (1-s)*(1-s)*(dp-dw-dcd) = -s*(1-s)*dp + s*t*dr)
    (wholesale : dw = l*(dcu+dA) + (1-l)*(dp-dcd-dB)) :
    (1-s)*(l*(1-s)+s)*dp - s*t*dr =
      (1-s)*(1-s)*(l*(dcu+dcd+dA)-(1-l)*dB) := by
  rw [wholesale] at retail
  grind

/-- Simultaneous retail response. Interchange the markets for the second
response. The nonzero determinant is a local condition. -/
theorem linked_pass_through (a b c x y h k : R) (det : a*b-c*c ≠ 0)
    (first : a*x - c*y = h) (second : b*y - c*x = k) :
    x = (b*h + c*k) / (a*b-c*c) := by
  have inv := Field.mul_inv_cancel det
  rw [Field.div_eq_mul_inv]
  rw [← first, ← second]
  grind

end Ioverse
