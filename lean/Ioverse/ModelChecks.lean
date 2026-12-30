import Ioverse.Welfare
import Ioverse.Coordination

/-! The differentiated leader equations are local. The active firms are fixed
and each follower has a common within-firm action change, expressed in the
units in ModelChecks.md. The derivatives of demand are inputs. -/
namespace Ioverse
open Lean.Grind Std
variable {I R : Type} [Field R]

/-- Aggregate the individual follower responses. A negative response
coefficient handles quantity competition with the same identity. -/
theorem follower_feedback (fs : List I) (s a x : I → R) (z u : R)
    (balance : z = u + dot fs s x)
    (response : ∀ j ∈ fs, x j = a j * z)
    (nz : 1 - dot fs s a ≠ 0) :
    z = u / (1 - dot fs s a) := by
  have agg : dot fs s x = z * dot fs s a := by
    unfold dot
    rw [← total_scale]
    apply total_congr
    intro j hj
    rw [response j hj]
    grind
  rw [agg] at balance
  have inv := Field.mul_inv_cancel nz
  rw [Field.div_eq_mul_inv]
  grind

/-- Differentiate the Logit follower's scaled dollar markup. -/
theorem logit_price_response (s ds x z : R) (share : ds = s * (z-x))
    (margin : (1-s)^2 * x = ds) (nz : 1-s+s^2 ≠ 0) :
    x = s / (1-s+s^2) * z := by
  have inv := Field.mul_inv_cancel nz
  rw [Field.div_eq_mul_inv]
  grind

/-- h is the substitution elasticity less one. The margin condition
has been multiplied by the square of its denominator and divided by h. -/
theorem ces_price_response (s ds x z h : R) (share : ds = h*s*(z-x))
    (margin : (1-s)*(1+h*(1-s))*x = ds)
    (nz : 1-s+h*(1-s+s^2) ≠ 0) :
    x = h*s / (1-s+h*(1-s+s^2)) * z := by
  have inv := Field.mul_inv_cancel nz
  rw [Field.div_eq_mul_inv]
  grind

/-- Logit quantity followers preserve their ratio to the outside good.
x is the proportional quantity change and z the change in total inside share. -/
theorem logit_output_response (s outside x z : R)
    (foc : -outside*(outside*x+z) = s*(outside*x+z))
    (nz : outside+s ≠ 0) : outside*x = -z := by
  have inv := Field.mul_inv_cancel nz
  grind

/-- CES quantity follower. The reduced differential uses H = 1 + h*r0
and k = g*h*r0/H for the movement of the outside share. -/
theorem ces_output_response (s H h g r0 x z k : R)
    (elasticity : g = 1+h) (_outsideTerm : k*H = g*h*r0)
    (margin : (H-s)*(x*H+h*z) = s*(h*(1-k)*z-h*H*x))
    (nz : H*(H+(g-2)*s) ≠ 0) :
    x = -(h*(H-2*s+k*s) / (H*(H+(g-2)*s))) * z := by
  have inv := Field.mul_inv_cancel nz
  rw [Field.div_eq_mul_inv]
  grind

/-- A unit scaled price deviation contributes the leader's share S.
B is the weighted sum of the price response coefficients above. -/
theorem leader_logit_price (S B z m : R)
    (balance : z = S/(1-B)) (nz : 1-S/(1-B) ≠ 0) :
    1-m+m*z = 0 ↔ m = 1/(1-S/(1-B)) := by
  rw [balance]
  exact core_logit_bertrand _ _ nz

theorem leader_ces_price (S B z g m : R)
    (balance : z = S/(1-B)) (nz : g-(g-1)*(S/(1-B)) ≠ 0) :
    1-g*m+(g-1)*m*z = 0 ↔ m = 1/(g-(g-1)*(S/(1-B))) := by
  rw [balance]
  exact core_ces_bertrand _ _ _ nz

/-- F is total follower share and t is the reduction in log outside share.
The balance follows from each follower's proportional response -t. -/
theorem leader_logit_output (S F outside t m : R)
    (balance : outside*t = S-F*t) (nz : outside+F ≠ 0) :
    m-1-t = 0 ↔ m = 1+S/(outside+F) := by
  have inv := Field.mul_inv_cancel nz
  rw [Field.div_eq_mul_inv]
  grind

/-- C is the weighted sum of the negative CES output responses
with the minus sign removed. -/
theorem leader_ces_output (S C z g H m : R)
    (balance : z = S/(1+C)) (hg : g ≠ 0) (hh : g*H ≠ 0) :
    H*(g*m-1)-(g-1)*z = 0 ↔ m = 1/g + (g-1)/(g*H)*(S/(1+C)) := by
  rw [balance]
  exact core_ces_cournot _ _ _ _ hg hh

/-- Expected buyer loss equals the integrated best-score loss plus
the change in ex ante winner rent. Each conditional score uses the
slope of its own draw. -/
theorem mixed_auction_loss (ds : List I) (w a before after r0 r1 : I → R)
    (mass : R) :
    mass * total ds (fun j => w j * ((after j - before j) / a j + r1 j - r0 j)) =
      drawCV ds mass w a before after + mass * (dot ds w r1 - dot ds w r0) := by
  unfold drawCV dot
  rw [← total_sub]
  have splitSum : total ds (fun j => w j * ((after j - before j) / a j + r1 j - r0 j)) =
      total ds (fun j => w j * ((after j - before j) / a j)) +
      total ds (fun j => w j * r1 j - w j * r0 j) := by
    rw [← total_add]
    apply total_congr
    intro j _
    grind
  rw [splitSum]
  grind

/-- Finite encompassing prior. The indicator represents the joint event
across all markets. No independence of marginal posterior events is used. -/
theorem restricted_evidence (states : List I) (prior likelihood post event : I → R)
    (Z A : R) (_ha : A ≠ 0) (bayes : ∀ j ∈ states, Z * post j = prior j * likelihood j) :
    total states (fun j => (prior j * event j / A) * likelihood j) =
      Z * dot states post event / A := by
  unfold dot
  simp only [Field.div_eq_mul_inv]
  rw [show Z * total states (fun j => post j * event j) * A⁻¹ =
       (Z * A⁻¹) * total states (fun j => post j * event j) by grind, ← total_scale]
  apply total_congr
  intro j hj
  have h := bayes j hj
  grind

/-- The outside probability independently recovers the inclusive mass.
Weights are evaluated at each active product's wholesale and operating
costs. The outside weight is normalized to one. -/
theorem linked_outside_mass (active : List I) (w s : I → R) (Z : R)
    (mass : Z = 1 + total active w)
    (shares : ∀ i ∈ active, Z * s i = w i) :
    Z * (1 - total active s) = 1 := by
  have inside : Z * total active s = total active w := by
    rw [← total_scale]
    exact total_congr active shares
  grind

/-- A common score normalization preserves shares, but the monetary loss
must undo the change of reference. v0 and v1 use the same monetary origin. -/
theorem linked_score_origin (v0 v1 ref0 ref1 a : R) (slope : a ≠ 0) :
    ((v1 - a * ref1) - (v0 - a * ref0)) / a + (ref1 - ref0) =
      (v1 - v0) / a := by
  have inv := Field.mul_inv_cancel slope
  simp only [Field.div_eq_mul_inv]
  grind

/-- Path additivity for linked buyer losses requires the intermediate
score AND rent to be carried forward. The signed slope and buyer mass
stay fixed. Scores are log inclusive masses and rents are ex ante. -/
theorem linked_auction_path (M a v0 v1 v2 r0 r1 r2 : R) :
    M * ((v1 - v0) / a + r1 - r0) + M * ((v2 - v1) / a + r2 - r1) =
    M * ((v2 - v0) / a + r2 - r0) := by
  simp only [Field.div_eq_mul_inv]
  grind

variable [LE R] [LT R] [LawfulOrderLT R] [IsLinearOrder R] [OrderedRing R]

/-- Projection at a nondegenerate rate interval. d is the own profit
derivative scaled by a positive inverse absolute quantity slope. -/
theorem projected_rate [DecidableLE R] (lo hi x d : R)
    (bounds : lo < hi) (feasible : lo ≤ x ∧ x ≤ hi) :
    (if x+d ≤ lo then lo else if hi ≤ x+d then hi else x+d) = x ↔
    (x = lo ∧ d ≤ 0) ∨ (x = hi ∧ 0 ≤ d) ∨ (lo < x ∧ x < hi ∧ d = 0) := by
  grind

end Ioverse
