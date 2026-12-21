import Ioverse.Finite

namespace Ioverse
open Lean.Grind Std
variable {I R : Type} [Field R]

/-- One centered Gaussian quality coordinate. x is standard-prior quality,
s the quality scale, and a the precision of the group mean y.
k is conditional precision before imposing the sum-to-zero constraint. -/
theorem quality_square (a y s x w b : R) (hw : (1+s*s*a)*w = 1) :
    a*(y-s*x)^2 + x^2 =
    (1+s*s*a)*(x-s*w*(a*y-b))^2 + a*y^2*w -
      2*s*b*x + s*s*(2*b*(a*y*w) - b*b*w) := by
  have h : (1+s*s*a) * (s*w*(a*y-b)) = s*(a*y-b) := by
    rw [show (1+s*s*a)*(s*w*(a*y-b)) = ((1+s*s*a)*w)*(s*(a*y-b)) by grind, hw]
    grind
  have h' : (1+s*s*a) * (s*w*(a*y-b))^2 = s*(a*y-b)*(s*w*(a*y-b)) := by
    rw [show (1+s*s*a) * (s*w*(a*y-b))^2 =
         ((1+s*s*a) * (s*w*(a*y-b))) * (s*w*(a*y-b)) by grind, h]
  have t := congrArg (fun z => z * (a*y^2)) hw
  grind

/-- Constrained quality means sum to zero when b is the precision correction
(sum c*w)/(sum w), with c = a*y. -/
theorem quality_mean_centered (is : List I) (c w : I → R) (s b : R)
    (hb : total is (fun i => c i * w i) = b * total is w) :
    total is (fun i => s * w i * (c i - b)) = 0 := by
  calc
    _ = total is (fun i => s * (c i * w i - b * w i)) := by
      apply total_congr
      intro i _
      grind
    _ = 0 := by rw [total_scale, total_sub, total_scale, hb]; grind

/-- On the sum-zero subspace, applying the restricted diagonal precision
to a weighted, recentered score recovers the score against every feasible
direction. Together with quality_mean_centered this characterizes the
conditional mean for positive precision. -/
theorem quality_restricted_precision (is : List I) (k w c d : I → R) (s b : R)
    (hw : ∀ i ∈ is, k i * w i = 1) (hd : total is d = 0) :
    dot is d (fun i => k i * (s * w i * (c i - b))) = s * dot is d c := by
  calc
    _ = total is (fun i => s * (d i * c i) - (s * b) * d i) := by
      unfold dot
      apply total_congr
      intro i hi
      have := hw i hi
      grind
    _ = _ := by unfold dot; rw [total_sub, total_scale, total_scale, hd]; grind

/-- Exact decomposition of the centered block quadratic used by
centered_gaussian_from_stats. The within-group constant cancels. -/
theorem quality_block_collapse (is : List I) (a y w x : I → R) (s b : R)
    (hw : ∀ i ∈ is, (1+s*s*a i)*w i = 1)
    (hb : total is (fun i => a i*y i*w i) = b * total is w)
    (hx : total is x = 0) :
    total is (fun i => a i*(y i-s*x i)^2 + x i^2) =
      total is (fun i => (1+s*s*a i)*(x i-s*w i*(a i*y i-b))^2) +
      total is (fun i => a i*y i^2*w i) + s*s*b*b*total is w := by
  have h := total_congr is (fun i hi => quality_square (a i) (y i) s (x i) (w i) b (hw i hi))
  rw [h, total_add, total_sub, total_add, total_scale, hx, total_scale,
      total_sub, total_scale, total_scale, hb]
  grind

/-- A loan raises the funding gap and a deposit reduces it. For draw-specific
volume slopes u*I+v*I², the shadow-cost derivative is the dot product of
the two score moments with the slopes' coefficients. sign = +1 or -1. -/
theorem treasury_score_gradient (is : List I) (w excess part : I → R)
    (scale sign u v : R) :
    total is (fun i => scale * sign * (w i * excess i) * (u*part i + v*part i^2)) =
      u * (scale * sign * total is (fun i => w i * excess i * part i)) +
      v * (scale * sign * total is (fun i => w i * excess i * part i^2)) := by
  calc
    _ = total is (fun i => (u*scale*sign)*(w i*excess i*part i) +
                            (v*scale*sign)*(w i*excess i*part i^2)) := by
      apply total_congr
      intro i _
      grind
    _ = _ := by rw [total_add, total_scale, total_scale]; grind

/-- Rearrange the rate gradient into the own spread times own quantity
slope less the owner's other margin exposure. h = (1-rho)*m1+rho*m2. -/
theorem bank_owner_gradient (sign q z n spread m1 share h other shadow : R) :
    sign*q + z*(n*spread*m1 - (n*share*spread+other)*h) - shadow =
      sign*q + (z*n*(m1-share*h))*spread - z*other*h - shadow := by
  grind

/-- At interior rates with nonzero own slopes, solve the two FOCs.
C is the signed treasury cost derivative, X the other-margin exposure
z*other*h, and spreads include the fitted residual correction. -/
theorem bank_interior_spreads (loan deposit qL qD dL dD xL xD cL cD : R)
    (l : qL + dL*loan - xL - cL = 0)
    (d : -qD + dD*deposit - xD - cD = 0)
    (hl : dL ≠ 0) (hd : dD ≠ 0) :
    loan = (cL + xL - qL)/dL ∧ deposit = (cD + xD + qD)/dD := by
  have il := Field.mul_inv_cancel hl
  have id := Field.mul_inv_cancel hd
  simp only [Field.div_eq_mul_inv]
  rw [show cL + xL - qL = dL*loan by grind, show cD + xD + qD = dD*deposit by grind]
  grind

/-- Regret relative to an arbitrary benchmark action, using 0/1 indicators. -/
theorem decision_regret_difference (actual oracle harm fp fn : R) :
    (fp*actual*(1-harm) + fn*(1-actual)*harm) -
    (fp*oracle*(1-harm) + fn*(1-oracle)*harm) =
    (actual-oracle)*(fp*(1-harm)-fn*harm) := by grind

variable [LE R] [LT R] [LawfulOrderLT R] [IsLinearOrder R] [OrderedRing R]

/-- Challenge only for a strictly smaller loss. Ties clear. -/
theorem challenge_bayes_cutoff (p fp fn : R) (hf : 0 < fp) (hn : 0 < fn) :
    fp*(1-p) < fn*p ↔ fp/(fp+fn) < p := by
  have pos : 0 < fp+fn := by grind
  have nz : fp+fn ≠ 0 := by grind
  have clear : (fp+fn)*(fp/(fp+fn)) = fp := by
    have := Field.mul_inv_cancel nz
    simp only [Field.div_eq_mul_inv]
    grind
  constructor
  · intro h
    apply Classical.byContradiction
    intro bad
    have le : p ≤ fp/(fp+fn) := by grind
    have := OrderedRing.mul_le_mul_of_nonneg_left le (Preorder.le_of_lt pos)
    rw [clear] at this
    grind
  · intro h
    have := OrderedRing.mul_lt_mul_of_pos_left h pos
    rw [clear] at this
    grind

end Ioverse
