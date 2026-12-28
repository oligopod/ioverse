import Ioverse.Auction

/-! Output procurement with a common score scale. A component can be
one independent bidder or one independent nest maximum. The exponential
law and translation equivariance of the mean are explicit hypotheses. -/
namespace Ioverse
open Lean.Grind
attribute [local instance] Semiring.natCast
variable {I R : Type} [Field R]

def scoreCDF (E : R → R) (a t x : R) : R := E (-(t * E (-(a * x))))

/-- At x the joint CDF of independent maxima is the product of their CDFs.
This identity combines any number of independent components. -/
theorem independent_score_max (is : List I) (mass : I → R) (E : R → R) (a x : R)
    (unit : E 0 = 1) (add : ∀ u v, E (u + v) = E u * E v) :
    is.foldr (fun i acc => scoreCDF E a (mass i) x * acc) 1 =
      scoreCDF E a (total is mass) x := by
  induction is with
  | nil =>
    change 1 = E (-(0 * E (-(a * x))))
    rw [show -(0 * E (-(a * x))) = 0 by grind, unit]
  | cons i is ih =>
    simp only [List.foldr_cons, total_cons, ih]
    unfold scoreCDF
    rw [← add]
    congr 1
    grind

/-- If removal multiplies the total score weight by r, the maximum shifts
by log(r)/a. No assumption about the dependence of the two maxima is needed. -/
theorem score_cdf_shift (E : R → R) (a t r logR : R)
    (ha : a ≠ 0) (add : ∀ u v, E (u + v) = E u * E v)
    (ratio : E logR = r) :
    scoreCDF E a (t * r) = fun x => scoreCDF E a t (x - logR / a) := by
  funext x
  have inv := Field.mul_inv_cancel ha
  have h : -(a * (x - logR / a)) = logR + -(a * x) := by
    simp only [Field.div_eq_mul_inv]
    grind
  unfold scoreCDF
  rw [h, add logR, ratio]
  congr 1
  grind

/-- The winner receives the best score less the best remaining score.
When this portfolio loses, the two maxima coincide. Win is the probability
of a portfolio win, not necessarily the fractional loss of score weight. -/
theorem score_distribution_rent (E : R → R) (mean : (R → R) → R)
    (a t r logR win rent : R) (ha : a ≠ 0) (hw : win ≠ 0)
    (add : ∀ u v, E (u + v) = E u * E v) (ratio : E logR = r)
    (shift : ∀ d, mean (fun x => scoreCDF E a t (x - d)) = mean (scoreCDF E a t) + d)
    (award : win * rent = mean (scoreCDF E a t) - mean (scoreCDF E a (t * r))) :
    rent = -(logR / a) / win := by
  rw [score_cdf_shift E a t r logR ha add ratio, shift] at award
  have inv := Field.mul_inv_cancel hw
  rw [Field.div_eq_mul_inv (-(logR / a))]
  grind

/-- Each nest retains k_g of its inclusive weight. The unchanged outside
option o enters both maxima. S_g denotes the pre-removal nest probability. -/
theorem nested_score_mass (gs : List I) (b S k : I → R) (o t : R)
    (full : o + total gs b = t) (shares : ∀ g ∈ gs, b g = t * S g) :
    o + total gs (fun g => b g * k g) =
      t * (1 - total gs (fun g => S g * (1 - k g))) := by
  have h : t * total gs (fun g => S g * (1 - k g)) =
      total gs b - total gs (fun g => b g * k g) := by
    rw [← total_scale, ← total_sub]
    apply total_congr
    intro g hg
    rw [shares g hg]
    grind
  grind

/-- The R implementation repeats a nest's lost mass on each of its
controlled bids and divides by the number of those bids. -/
theorem nested_score_repetitions (bids : List I) (lost : R)
    (nonempty : (bids.length : R) ≠ 0) :
    total bids (fun _ => lost / (bids.length : R)) = lost := by
  rw [total_const]
  have inv := Field.mul_inv_cancel nonempty
  simp only [Field.div_eq_mul_inv]
  grind

/-- A surviving bid retains its within-nest weight. Its conditional
probability rises by a factor 1/u and nest probability changes by k/r.
Here r accounts for removal from all affected nests. -/
theorem nested_bid_diversion (S conditional u k r : R) (hu : u ≠ 0) (hr : r ≠ 0) :
    (S * k / r) * (conditional / u) - S * conditional =
      S * conditional * (k - r * u) / (r * u) := by
  have iu := Field.mul_inv_cancel hu
  have ir := Field.mul_inv_cancel hr
  have nz : r * u ≠ 0 := by grind
  have ip := Field.mul_inv_cancel nz
  have recip : (r * u)⁻¹ = r⁻¹ * u⁻¹ := by grind
  simp only [Field.div_eq_mul_inv, recip]
  grind

/-- Equal conditional margins are an allocation convention. The total
expected payment also holds for any allocation with the same aggregate rent. -/
theorem score_portfolio_payment (bids : List I) (s cost : I → R) (rent gap : R)
    (award : total bids s * rent = gap) :
    total bids (fun i => s i * (cost i + rent)) =
      dot bids s cost + gap := by
  unfold dot
  rw [← award, show total bids s * rent = rent * total bids s by grind,
      ← total_scale, ← total_add]
  apply total_congr
  intro i _
  grind

end Ioverse
