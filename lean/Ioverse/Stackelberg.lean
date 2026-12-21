import Ioverse.Finite

namespace Ioverse
open Lean.Grind
attribute [local instance] Semiring.natCast

variable {I K R : Type} [Field R]

theorem dot_balance (is : List I) (z a b c : I → R)
    (h : ∀ i ∈ is, a i = b i + c i) :
    dot is z a = dot is z b + dot is z c := by
  unfold dot
  rw [← total_add]
  apply total_congr
  intro i hi
  rw [h i hi]
  grind

theorem dot_vanishes (is : List I) (z a : I → R)
    (h : ∀ i ∈ is, a i = 0) : dot is z a = 0 := by
  unfold dot
  rw [← total_zero is (R := R)]
  apply total_congr
  intro i hi
  rw [h i hi]
  grind

/-- One column of the response to a change in a leader's decision.
The rows are free follower quantities and active plant capacities.
The vectors x and dμ are the primal and multiplier responses.
The adjoint system uses the transpose, even for a nonsymmetric J. -/
theorem constrained_adjoint (is : List I) (ks : List K)
    (J : I → I → R) (A : K → I → R)
    (x b g z : I → R) (dμ h w : K → R) (direct : R)
    (response : ∀ i ∈ is, mv is J x i - mv ks (tr A) dμ i = -b i)
    (active : ∀ k ∈ ks, mv is A x k = -h k)
    (adjoint : ∀ i ∈ is, mv is (tr J) z i + mv ks (tr A) w i = g i)
    (orthogonal : ∀ k ∈ ks, mv is A z k = 0) :
    direct + dot is x g = direct - (dot is z b + dot ks w h) := by
  have r := dot_balance is z (mv ks (tr A) dμ) (mv is J x) b
    (fun i hi => by have := response i hi; grind)
  have d := dot_balance is x g (mv is (tr J) z) (mv ks (tr A) w)
    (fun i hi => (adjoint i hi).symm)
  have c := dot_balance ks w (fun _ => 0) (mv is A x) h
    (fun k hk => by have := active k hk; grind)
  rw [← transpose_dot ks is A dμ z, dot_vanishes ks dμ _ orthogonal,
      transpose_dot is is J z x] at r
  rw [← transpose_dot ks is A w x] at d
  rw [dot_vanishes ks w _ (fun _ _ => rfl)] at c
  grind

/-- Unconstrained special case J x = -b, Jᵀ z = g. -/
theorem follower_adjoint (is : List I) (J : I → I → R)
    (x b g z : I → R) (direct : R)
    (response : ∀ i ∈ is, mv is J x i = -b i)
    (adjoint : ∀ i ∈ is, mv is (tr J) z i = g i) :
    direct + dot is x g = direct - dot is z b := by
  have r := dot_balance is z (fun _ => 0) (mv is J x) b
    (fun i hi => by have := response i hi; grind)
  rw [dot_vanishes is z _ (fun _ _ => rfl), transpose_dot is is J z x] at r
  have d : dot is x (mv is (tr J) z) = dot is x g := by
    apply total_congr
    intro i hi
    rw [adjoint i hi]
  grind

/-- With unchanged capacity and a single good, a binding plant cannot respond. -/
theorem binding_output (x : I → R) (i : I)
    (capacity : total [i] x = 0) : x i = 0 := by
  simp only [total_cons, total_nil] at capacity
  grind

/-- A binding two-good plant can reallocate output across markets. -/
theorem binding_reallocation (x : I → R) (i j : I)
    (capacity : total [i,j] x = 0) : x i = -x j := by
  simp only [total_cons, total_nil] at capacity
  grind

/-- Interior, independent one-product Cournot followers face P = a - b Q.
The two equilibria may have different leader quantities. Each follower's
marginal cost is constant across equilibria and may differ across firms. -/
theorem linear_followers (is : List I) (a b L L' p p' : R)
    (q q' c : I → R)
    (demand : p = a - b * (L + total is q))
    (demand' : p' = a - b * (L' + total is q'))
    (foc : ∀ i ∈ is, p - b * q i = c i)
    (foc' : ∀ i ∈ is, p' - b * q' i = c i)
    (hn : (is.length : R) + 1 ≠ 0) :
    p' - p = -b * (L' - L) / ((is.length : R) + 1) := by
  have agg : total is (fun i => b * q' i - b * q i) =
      total is (fun _ => p' - p) := by
    apply total_congr
    intro i hi
    have h := foc i hi
    have h' := foc' i hi
    grind
  rw [total_sub, total_scale, total_scale, total_const] at agg
  have inv := Field.mul_inv_cancel hn
  rw [Field.div_eq_mul_inv]
  grind

/-- With constant leader marginal cost, a stationary leader's exact profit
change is quadratic in its deviation, within a fixed linear follower regime.
Use linear_followers to supply the price change, with k = b / (n + 1). -/
theorem leader_deviation (L L' p p' cost k : R)
    (slope : p' - p = -k * (L' - L))
    (stationary : p - cost = k * L) :
    (p' - cost) * L' - (p - cost) * L = -k * (L' - L) * (L' - L) := by
  grind

end Ioverse
