import Ioverse.Finite

namespace Ioverse
open Lean.Grind
variable {R : Type} [Field R]

/-- Recover the total scale squared and odds from the two component variances. -/
theorem bayes_scale_split (s q T f : R)
    (hs : s*s = T*T*f) (hq : q*q = T*T*(1-f)) :
    s*s + q*q = T*T ∧ (s*s)*(1-f) = (q*q)*f := by
  grind

/-- Linearize log share SD and quality SD using u = dT/T and v = d(logit f).
The two equations are the differentiated total variance and log variance odds,
with a = d(log s), b = d(log q). -/
theorem bayes_scale_tangent (a b u v f h : R) (half : 2*h = 1)
    (scale : f*a + (1-f)*b = u) (odds : 2*(a-b) = v) :
    a = u + h*(1-f)*v ∧ b = u - h*f*v := by
  grind

/-- Signed determinant of the map (T, logit f) to (log s, q).
The first column scales by T inverse, the second by one half.
Multiplying by T accounts for Stan's additional log-scale coordinate. -/
theorem bayes_scale_jacobian (T q f : R) (ht : T ≠ 0) (htwo : (2:R) ≠ 0) :
    let j := T⁻¹ * (-(q * f * (2:R)⁻¹)) -
             ((1-f) * (2:R)⁻¹) * (q * T⁻¹)
    j = -(q * (2:R)⁻¹ * T⁻¹) ∧ j*T = -(q / 2) ∧ (2*T)*j = -q := by
  have two := Field.mul_inv_cancel htwo
  have inv := Field.mul_inv_cancel ht
  simp only [Field.div_eq_mul_inv]
  grind

/-- Independent measurement noise attenuates the observed correlation.
Conditioning on the standardized margin residual z leaves the same demand
shift and residual variance as conditioning first and adding noise last. -/
theorem bayes_measurement_conditioning (s d e r c z : R)
    (variance : s*s = d*d + e*e) (covariance : c*s = r*d) :
    c*s*z = r*d*z ∧ s*s*(1-c*c) = d*d*(1-r*r) + e*e := by
  grind

/-- The shear from (share, margin) to (share minus k times margin, margin)
preserves oriented area, including when k depends on fixed parameters. -/
theorem bayes_conditional_jacobian (x y u v k : R) :
    (x-k*y)*v - (u-k*v)*y = x*v - u*y := by
  grind

/-- The conditional variance and slope give precisely the determinant
and adjugate quadratic of the unconditioned Gaussian covariance matrix
[[a,b],[b,c]]. These identities precede projection onto share contrasts. -/
theorem bayes_gaussian_factor (a b c k w x y : R)
    (slope : k*c = b) (variance : w = a-k*b) :
    w*c = a*c-b*b ∧
    c*(x-k*y)*(x-k*y)+w*y*y = c*x*x-2*b*x*y+a*y*y := by
  grind

/-- A cell level added to every log share cancels in every zero-sum
contrast. The normalization of shares can therefore be omitted here. -/
theorem bayes_contrast_invariance {I : Type} (is : List I) (u x : I → R)
    (b : R) (zero : total is u = 0) :
    dot is u (fun i => x i + b) = dot is u x := by
  unfold dot
  calc
    _ = total is (fun i => u i * x i + b * u i) := by
      apply total_congr
      intro i _
      grind
    _ = _ := by rw [total_add, total_scale, zero]; grind

/-- Signed Jacobian on the three-product simplex. x and y are free,
z = 1 - x - y. The output coordinates are A(log x - log y)
and B(log x + log y - 2 log z). -/
theorem bayes_ilr_jacobian (x y z A B : R) (hx : x ≠ 0) (hy : y ≠ 0)
    (hz : z ≠ 0) (sum : x+y+z = 1) :
    let j := (A*x⁻¹)*(B*(y⁻¹+2*z⁻¹)) - (-A*y⁻¹)*(B*(x⁻¹+2*z⁻¹))
    j = 2*A*B*x⁻¹*y⁻¹*z⁻¹ := by
  have ix := Field.mul_inv_cancel hx
  have iy := Field.mul_inv_cancel hy
  have iz := Field.mul_inv_cancel hz
  have key : x⁻¹*y⁻¹*z⁻¹ = y⁻¹*z⁻¹ + x⁻¹*z⁻¹ + x⁻¹*y⁻¹ := by
    calc
      _ = (x+y+z)*(x⁻¹*y⁻¹*z⁻¹) := by rw [sum]; grind
      _ = _ := by grind
  have eq : (2*A*B*x⁻¹*y⁻¹*z⁻¹) = 2*A*B*(x⁻¹*y⁻¹*z⁻¹) := by grind
  rw [eq, key]
  grind

/-- Differentiating m times inverse margin p = 1 gives m dp + p dm = 0.
Under dlog p = dp / p the log inverse margin reverses the relative change. -/
theorem bayes_log_inverse_margin (m p dm dp : R)
    (inverse : m*p = 1) (differential : m*dp + p*dm = 0)
    (hm : m ≠ 0) (hp : p ≠ 0) : dp / p = -(dm / m) := by
  have im := Field.mul_inv_cancel hm
  have ip := Field.mul_inv_cancel hp
  simp only [Field.div_eq_mul_inv]
  grind

end Ioverse
