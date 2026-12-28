import Ioverse.Finite

/-! Helmert contrasts on an open simplex. The list runs from the last
product toward the first. Each split stores (u, a) where u is the fraction
left for earlier products and a = sqrt(k/(k+1)) for k products left.
Use the diagonal products of the two triangular Jacobians. -/
namespace Ioverse
open Lean.Grind
attribute [local instance] Semiring.natCast
variable {R : Type} [Field R]

def validSplits : List (R × R) → Prop
  | [] => True
  | (u,a) :: xs =>
    u ≠ 0 ∧ 1-u ≠ 0 ∧
    ((xs.length : R) + 1 + 1) * a^2 = (xs.length : R) + 1 ∧ validSplits xs

def cellProduct : List (R × R) → R → R
  | [], M => M
  | (u,_) :: xs, M => (M * (1-u)) * cellProduct xs (M*u)

def shareVolume : List (R × R) → R → R
  | [], _ => 1
  | (u,_) :: xs, M => M * shareVolume xs (M*u)

def contrastVolume : List (R × R) → R
  | [] => 1
  | (u,a) :: xs => (a * (u⁻¹ + (1-u)⁻¹)) * contrastVolume xs

/-- The k earlier log shares each contribute 1/u to their own
derivative. The new product contributes -1/(1-u). The common scale
of all k+1 products disappears from this contrast. -/
theorem helmert_step (k A u level : R) :
    A * (k * (level + u⁻¹) - k * (level - (1-u)⁻¹)) =
      (k * A) * (u⁻¹ + (1-u)⁻¹) := by grind

/-- Move from k to k+1 products, clearing denominators before squaring. -/
theorem volume_step (u a M k P D J : R) (hu : u ≠ 0) (hv : 1-u ≠ 0)
    (coef : (k+1) * a^2 = k) (ih : k * (J * P)^2 = (M*u*D)^2) :
    (k+1) * ((a * (u⁻¹ + (1-u)⁻¹) * J) * (M * (1-u) * P))^2 =
      (M * (M*D))^2 := by
  have iu := Field.mul_inv_cancel hu
  have iv := Field.mul_inv_cancel hv
  have cancel : u * ((u⁻¹ + (1-u)⁻¹) * (1-u)) = 1 := by grind
  have aux : (u⁻¹ + (1-u)⁻¹) * (1-u) = u⁻¹ := by grind
  have factor : (a * (u⁻¹ + (1-u)⁻¹) * J) * (M * (1-u) * P) =
      a * (M * u⁻¹) * (J * P) := by
    calc
      _ = a * (M * ((u⁻¹ + (1-u)⁻¹) * (1-u))) * (J * P) := by grind
      _ = _ := by rw [aux]
  rw [factor]
  calc
    _ = (M*u⁻¹)^2 * (((k+1)*a^2) * (J*P)^2) := by grind
    _ = (M*u⁻¹)^2 * (M*u*D)^2 := by rw [coef, ih]
    _ = _ := by
      have eq : M*u⁻¹*(M*u*D) = M*(M*D) := by grind
      rw [← eq]
      grind

/-- Valid for every finite number of products, including a singleton.
For total mass one this gives |det(dz/dx)| = 1/(sqrt(n) prod x_i),
using the ordinary triangular determinant and chain rules. -/
theorem helmert_volume (xs : List (R × R)) (M : R) (h : validSplits xs) :
    ((xs.length : R) + 1) * (contrastVolume xs * cellProduct xs M)^2 =
      (M * shareVolume xs M)^2 := by
  induction xs generalizing M with
  | nil =>
    simp [contrastVolume, cellProduct, shareVolume]
    grind
  | cons s xs ih =>
    obtain ⟨u,a⟩ := s
    obtain ⟨hu,hv,hcoef,rest⟩ := h
    simp only [List.length_cons, Semiring.natCast_succ, contrastVolume, cellProduct, shareVolume]
    exact volume_step u a M ((xs.length : R)+1) _ _ _ hu hv hcoef (ih (M*u) rest)

end Ioverse
