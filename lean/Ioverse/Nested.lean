import Ioverse.Demand

namespace Ioverse
open Lean.Grind
variable {R : Type} [Field R]

/-- Tangents of the conditional share and group probability for a price
change inside the nest. own is 1 for the affected product and 0 for
its siblings. b is the within-nest slope alpha / sigma. -/
theorem nested_within_response (alpha sigma b group ri rj si sj own dri dg ds : R)
    (scale : sigma * b = alpha) (level : si = group * ri) (changed : sj = group * rj)
    (within : dri = b * ri * (own - rj))
    (between : dg = alpha * group * rj * (1 - group))
    (product : ds = group * dri + ri * dg) :
    ds = b * si * (own - (1 - sigma) * rj - sigma * sj) := by
  rw [product, within, between, level, changed, ← scale]
  grind

/-- Outside the affected nest, the conditional share is constant. -/
theorem nested_across_response (alpha group ri si sj dg ds : R)
    (level : si = group * ri) (between : dg = -alpha * group * sj)
    (product : ds = ri * dg) : ds = -alpha * si * sj := by
  rw [product, between, level]
  grind

/-- A common nest scale of one recovers the flat Logit response. -/
theorem nested_unit_scale (alpha si sj rj own : R) :
    alpha * si * (own - (1 - (1 : R)) * rj - 1 * sj) =
      alpha * si * (own - sj) := by grind

/-- For a price change at j, same-nest marginal diversion to i uses the
recipient's conditional share. Shares are fractions of the full market. -/
theorem nested_within_diversion (sigma b group ri rj si sj dij djj : R)
    (li : si = group * ri) (lj : sj = group * rj)
    (cross : dij = b * si * (0 - (1 - sigma) * rj - sigma * sj))
    (diag : djj = b * sj * (1 - (1 - sigma) * rj - sigma * sj))
    (nonzero : djj ≠ 0) (den : 1 - (1 - sigma) * rj - sigma * sj ≠ 0) :
    -dij / djj = ((1 - sigma) * ri + sigma * si) / (1 - (1 - sigma) * rj - sigma * sj) := by
  have h : -dij = b * sj * ((1 - sigma) * ri + sigma * si) := by
    rw [cross, li, lj]
    grind
  have inv := Field.mul_inv_cancel nonzero
  have iden := Field.mul_inv_cancel den
  simp only [Field.div_eq_mul_inv]
  grind

theorem nested_across_diversion (sigma b alpha rj si sj dij djj : R)
    (scale : sigma * b = alpha) (cross : dij = -alpha * si * sj)
    (diag : djj = b * sj * (1 - (1 - sigma) * rj - sigma * sj))
    (nonzero : djj ≠ 0) (den : 1 - (1 - sigma) * rj - sigma * sj ≠ 0) :
    -dij / djj = sigma * si / (1 - (1 - sigma) * rj - sigma * sj) := by
  have inv := Field.mul_inv_cancel nonzero
  have iden := Field.mul_inv_cancel den
  simp only [Field.div_eq_mul_inv]
  grind

/-- Given alpha and an exact own-price elasticity eta, isolate sigma
when the within-nest share r is not one and the denominator is nonzero. -/
theorem nested_scale_from_elasticity (alpha price eta r s sigma : R)
    (obs : sigma * eta = alpha * price * (1 - (1 - sigma) * r - sigma * s))
    (den : eta - alpha * price * (r - s) ≠ 0) :
    sigma = alpha * price * (1 - r) / (eta - alpha * price * (r - s)) := by
  have inv := Field.mul_inv_cancel den
  rw [Field.div_eq_mul_inv]
  grind

/-- The log share inversion against an outside option, conditional on
the log identities for the inclusive value and the conditional share. -/
theorem nested_mean_value (delta alpha p p0 sigma logR logH logOdds : R)
    (inside : sigma * (logR + logH) = delta + alpha * p)
    (between : logOdds = sigma * logH - alpha * p0) :
    delta = logOdds + sigma * logR - alpha * (p - p0) := by grind

/-- A link is removed, leaving a fraction t of within-nest mass and
a fraction k of the inclusive weight. In the model k = t^sigma.
This is a discrete change, not a marginal diversion. -/
theorem nested_removal (t k group lost si sibling other : R)
    (loss : lost = group * (1 - k))
    (within : sibling * t * (1 - lost) = si * k)
    (across : other * (1 - lost) = si) :
    (sibling - si) * t * (1 - lost) = si * (k - t * (1 - group * (1 - k))) ∧
    (other - si) * (1 - lost) = si * group * (1 - k) := by
  constructor <;> grind

end Ioverse
