import Ioverse.Finite

namespace Ioverse
open Lean.Grind
variable {I R : Type} [Field R]

/-- An alternative with unchanged score weight x faces removal of a
portfolio of weight f from a denominator t. This applies equally to
other bidders and to an outside option. -/
theorem iia_removal (x f t : R) (ht : t ≠ 0) (hl : t - f ≠ 0) :
    x / (t - f) - x / t = (f / t) * ((x / t) / (1 - f / t)) := by
  have inv := Field.mul_inv_cancel ht
  have rem := Field.mul_inv_cancel hl
  have hn : 1 - f / t ≠ 0 := by
    rw [Field.div_eq_mul_inv]
    grind
  have scale := Field.mul_inv_cancel hn
  simp only [Field.div_eq_mul_inv] at scale ⊢
  grind

theorem iia_diversion_total (others : List I) (s : I → R) (f : R)
    (balanced : total others s = 1 - f) (h : 1 - f ≠ 0) :
    total others (fun i => s i / (1 - f)) = 1 := by
  have inv := Field.mul_inv_cancel h
  have norm : total others (fun i => s i / (1 - f)) =
      (1 - f)⁻¹ * total others s := by
    rw [← total_scale]
    apply total_congr
    intro i _
    rw [Field.div_eq_mul_inv]
    grind
  rw [norm, balanced]
  grind

/-- Logit score inclusive values before and after removal give the
unconditional surplus accruing to the winning firm. The two inclusive
values use the same additive location. Only one logarithm rule is needed. -/
theorem second_score_logit (t f alpha full other conditional : R) (log : R → R)
    (ht : t ≠ 0) (hα : alpha ≠ 0) (hF : f / t ≠ 0)
    (log_ratio : log ((t - f) / t) = log (t - f) - log t)
    (gap : alpha * (full - other) = log (t - f) - log t)
    (surplus : (f / t) * conditional = full - other) :
    conditional = log (1 - f / t) / (alpha * (f / t)) := by
  have it := Field.mul_inv_cancel ht
  have frac : (t - f) / t = 1 - f / t := by
    simp only [Field.div_eq_mul_inv]
    grind
  rw [frac] at log_ratio
  have nz : alpha * (f / t) ≠ 0 := by
    have a := Field.mul_inv_cancel hα
    have b := Field.mul_inv_cancel hF
    grind
  have inv := Field.mul_inv_cancel nz
  rw [Field.div_eq_mul_inv (log (1 - f / t))]
  grind

/-- Product-level ex ante rents sum to the firm's score gap.
Price sensitivity alpha follows the signed R convention. -/
theorem auction_rent_sum (is : List I) (s : I → R) (alpha logComplement : R)
    (h : alpha * total is s ≠ 0) :
    total is (fun i => s i * (logComplement / (alpha * total is s))) =
      logComplement / alpha := by
  have factor (x : R) : total is (fun i => s i * x) = x * total is s := by
    rw [← total_scale]
    apply total_congr
    intro i _
    grind
  have inv := Field.mul_inv_cancel h
  have na : alpha ≠ 0 := by grind
  have ia := Field.mul_inv_cancel na
  rw [factor]
  simp only [Field.div_eq_mul_inv]
  grind

/-- For output CES the price/cost ratio is the reciprocal of the
outside power term z = (1 - firmRevenueShare)^(1/(gamma - 1)).
The proportional and level readings of the markup agree. -/
theorem second_score_ces (p c z : R) (hp : p ≠ 0) (hc : c ≠ 0) (hz : z ≠ 0)
    (ratio : p / c = 1 / z) :
    (p - c) / p = 1 - z ∧ p * (1 - z) = p - c := by
  have ip := Field.mul_inv_cancel hp
  have ic := Field.mul_inv_cancel hc
  have iz := Field.mul_inv_cancel hz
  simp only [Field.div_eq_mul_inv] at ratio ⊢
  grind

/-- Normalizing a CES score gap by gamma - 1. The two hypotheses
encode the log price/cost relationship and the log of the power term.
Injectivity and the product law need only hold at the indicated pair. -/
theorem ces_score_gap (p c z gamma logComplement : R) (log : R → R)
    (hp : p ≠ 0) (hc : c ≠ 0) (hz : z ≠ 0) (hg : gamma - 1 ≠ 0)
    (gap : (1 - gamma) * (log p - log c) = logComplement)
    (power : (gamma - 1) * log z = logComplement)
    (product : log (p * z) = log p + log z)
    (injective : log (p * z) = log c → p * z = c) :
    (p - c) / p = 1 - z ∧ p * (1 - z) = p - c := by
  have ig := Field.mul_inv_cancel hg
  have level : p * z = c := by apply injective; grind
  apply second_score_ces p c z hp hc hz
  have ic := Field.mul_inv_cancel hc
  have iz := Field.mul_inv_cancel hz
  simp only [Field.div_eq_mul_inv]
  grind

end Ioverse
