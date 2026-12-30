import Ioverse.Finite

/-! An atomistic seller varies a quote w, taking the demand index and
buyer activity as fixed. A delivered unit costs G*w + b. -/
namespace Ioverse
open Lean.Grind Std
variable {I R : Type} [Field R]

/-- A perceived quantity slope dq and positive sales q. -/
theorem moncom_logit (q dq w c G α : R) (hq : q ≠ 0) (ha : α*G ≠ 0)
    (slope : dq = -α*G*q) :
    q + (w-c)*dq = 0 ↔ w-c = 1/(α*G) := by
  have := Field.mul_inv_cancel hq
  have := Field.mul_inv_cancel ha
  simp only [Field.div_eq_mul_inv]
  grind

theorem moncom_ces (q dq w c G b s : R) (hq : q ≠ 0) (hg : G ≠ 0)
    (hd : G*w+b ≠ 0) (hs : s-1 ≠ 0) (slope : (G*w+b)*dq = -s*G*q) :
    q + (w-c)*dq = 0 ↔ w = (s*c + b/G)/(s-1) := by
  have := Field.mul_inv_cancel hq
  have := Field.mul_inv_cancel hg
  have := Field.mul_inv_cancel hd
  have := Field.mul_inv_cancel hs
  simp only [Field.div_eq_mul_inv]
  constructor <;> intro h <;> grind

/-- For the same physical cost c, a purely ad valorem change leaves
the optimal net CES quote fixed. Armington's flat supply is calibrated
to that quote, not to the monopolistic competitor's marginal cost. -/
theorem moncom_net_quote (s c pre post : R) (hs : s-1 ≠ 0)
    (baseline : s*(pre-c) = pre) (policy : s*(post-c) = post) :
    pre = post := by
  have := Field.mul_inv_cancel hs
  grind

/-- Common baseline net prices, common demand, fixed expenditure B.
D maps buyer prices to CES expenditure weights. Net-price equations are
imposed at both dates. A and M are post-policy buyer prices. -/
theorem arm_moncom_equivalence (s B : R) (c net quote gross A M : I → R)
    (D : (I → R) → I → R) (is : List I) (hs : s-1 ≠ 0)
    (base : ∀ i, s*(net i-c i) = net i)
    (post : ∀ i, s*(quote i-c i) = quote i)
    (flat : ∀ i, A i = gross i * net i)
    (tax : ∀ i, M i = gross i * quote i) :
    A = M ∧ (∀ i, B * D A i / (total is (D A) * A i) =
                  B * D M i / (total is (D M) * M i)) := by
  have same : A = M := by
    funext i
    rw [flat i, tax i, moncom_net_quote s (c i) _ _ hs (base i) (post i)]
  exact ⟨same, by rw [same]; intro i; rfl⟩

variable [LE R] [LT R] [LawfulOrderLT R] [IsLinearOrder R] [OrderedRing R]

/-- At alternative quote u, demand changes from q to v in the ratio
v/q = exp(-α G (u-w)). Use the tangent bound on the reciprocal. -/
theorem moncom_logit_optimum (w u c q v α G : R) (F : R → R)
    (pos : 0 < α*G) (sales : 0 ≤ v) (markup : α*G*(w-c) = 1)
    (demand : q = v * F (α*G*(u-w))) (tangent : ∀ z, 1+z ≤ F z) :
    (u-c)*v ≤ (w-c)*q := by
  have support := OrderedRing.mul_le_mul_of_nonneg_left (tangent (α*G*(u-w))) sales
  rw [← demand] at support
  apply Classical.byContradiction
  intro bad
  have lt := OrderedRing.mul_lt_mul_of_pos_left
    (show (w-c)*q < (u-c)*v by grind) pos
  have e : α*G*(u-c) = 1 + α*G*(u-w) := by grind
  rw [show α*G*((w-c)*q) = (α*G*(w-c))*q by grind,
      show α*G*((u-c)*v) = v*(α*G*(u-c)) by grind, markup, e] at lt
  grind

/-- For t=(G*u+b)/(G*w+b), q/v=t^s. Use the tangent bound for t^s
at one. The objective is perceived profit at fixed buyer activity. -/
theorem moncom_ces_optimum (w u c q v s G b t : R) (F : R → R)
    (pos : 0 < s*G) (sales : 0 ≤ v) (delivered : 0 < G*w+b)
    (markup : s*G*(w-c) = G*w+b) (ratio : t*(G*w+b) = G*u+b)
    (ht : 0 < t) (demand : q = v * F t)
    (tangent : ∀ z, 0 < z → 1+s*(z-1) ≤ F z) :
    (u-c)*v ≤ (w-c)*q := by
  have h := OrderedRing.mul_le_mul_of_nonneg_left (tangent t ht) sales
  rw [← demand] at h
  have support := OrderedRing.mul_le_mul_of_nonneg_right h (Preorder.le_of_lt delivered)
  rw [show v*(1+s*(t-1))*(G*w+b) = v*((G*w+b) + s*G*(u-w)) by grind] at support
  apply Classical.byContradiction
  intro bad
  have lt := OrderedRing.mul_lt_mul_of_pos_left
    (show (w-c)*q < (u-c)*v by grind) pos
  rw [show s*G*((w-c)*q) = q*(s*G*(w-c)) by grind,
      show s*G*((u-c)*v) = v*(s*G*(u-c)) by grind, markup,
      show s*G*(u-c) = (G*w+b) + s*G*(u-w) by grind] at lt
  grind

end Ioverse

namespace Ioverse
open Lean.Grind
variable {I R : Type} [Field R]

/-- In a fixed-spending CES market let h be p^(s-1). Setting the demand
coefficient v to a common multiple of p*q*h gives each source its
original quantity. This is a baseline identity, independent of conduct. -/
theorem arm_ces_purchases (is : List I) (p q h v : I → R) (B k : R)
    (budget : total is (fun i => p i * q i) = B)
    (hb : B ≠ 0) (hk : k ≠ 0)
    (hp : ∀ i, p i ≠ 0) (hh : ∀ i, h i ≠ 0)
    (coeff : ∀ i, v i = k * (p i * q i) * h i) (i : I) :
    B * (v i / h i) / (total is (fun j => v j / h j) * p i) = q i := by
  have weights : (fun j => v j / h j) = (fun j => k * (p j * q j)) := by
    funext j
    rw [coeff j, Field.div_eq_mul_inv]
    have := Field.mul_inv_cancel (hh j)
    grind
  have wi := congrFun weights i
  rw [wi, weights, total_scale, budget, Field.div_eq_mul_inv]
  have nz : k * B * p i ≠ 0 := by
    have := Field.mul_inv_cancel hk
    have := Field.mul_inv_cancel hb
    have := Field.mul_inv_cancel (hp i)
    grind
  have := Field.mul_inv_cancel nz
  grind

end Ioverse
