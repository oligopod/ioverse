import Ioverse.Finite

namespace Ioverse
open Lean.Grind
variable {I R : Type} [Field R]

/-- Linear demand. A full vector of price changes moves quantities by
the slope matrix times that vector, even for non-symmetric slopes. -/
theorem linear_demand_change (js : List I) (B : I → I → R) (a : I → R)
    (p dp : I → R) (i : I) :
    (a i + mv js B (fun j => p j + dp j) i) - (a i + mv js B p i) =
      mv js B dp i := by
  have h : mv js B (fun j => p j + dp j) i = mv js B p i + mv js B dp i := by
    unfold mv
    rw [← total_add]
    apply total_congr
    intro j _
    grind
  rw [h]
  grind

theorem linear_price_elasticity (p q slope elasticity : R)
    (eq : elasticity * q = p * slope) (hq : q ≠ 0) :
    elasticity = slope * (p / q) := by
  have inv := Field.mul_inv_cancel hq
  rw [Field.div_eq_mul_inv]
  grind

/-- AIDS budget-share changes B times log price changes. Column sums
zero preserve the total budget share for any vector of price shocks. -/
theorem aids_adding_up (is js : List I) (B : I → I → R) (s x : I → R)
    (budget : total is s = 1)
    (columns : ∀ j ∈ js, total is (fun i => B i j) = 0) :
    total is (fun i => s i + mv js B x i) = 1 := by
  rw [total_add, budget]
  have h : total is (mv js B x) = 0 := by
    unfold mv
    rw [total_swap, ← total_zero js]
    apply total_congr
    intro j hj
    have hc := total_scale is (x j) (fun i => B i j)
    rw [columns j hj] at hc
    have comm : total is (fun i => B i j * x j) = total is (fun i => x j * B i j) := by
      apply total_congr
      intro i _
      grind
    rw [comm, hc]
    grind
  rw [h]
  grind

/-- Row sums zero make every share invariant under common log-price shifts. -/
theorem aids_homogeneity (js : List I) (B : I → I → R) (i : I) (x : I → R) (c : R)
    (row : total js (B i) = 0) :
    mv js B (fun j => x j + c) i = mv js B x i := by
  have h := linear_demand_change js B (fun _ => 0) x (fun _ => c) i
  have shift : mv js B (fun _ => c) i = 0 := by
    unfold mv
    have eq : total js (fun j => B i j * c) = total js (fun j => c * B i j) := by
      apply total_congr
      intro j _
      grind
    rw [eq, total_scale, row]
    grind
  rw [shift] at h
  grind

/-- For distinct products with common expenditure elasticity, symmetric
budget-share slopes give a symmetric Slutsky substitution matrix after
weighting each compensated elasticity by its own revenue share. -/
theorem aids_slutsky_symmetry (si sj bij bji eij eji market income : R)
    (symm : bij = bji)
    (ij : si * eij = bij + si * sj * (market + 1))
    (ji : sj * eji = bji + sj * si * (market + 1)) :
    si * (eij + sj * income) = sj * (eji + si * income) := by grind

/-- The conditional AIDS compensated matrix is symmetric exactly
when the off-diagonal share slopes are symmetric. -/
theorem aids_compensated_matrix (si sj bij bji : R) :
    bij + si * sj = bji + sj * si ↔ bij = bji := by
  constructor <;> intro h <;> grind

/-- With proportional-to-share diversion and a common scale, off-diagonal
budget-share slopes satisfy the same symmetry restriction. -/
theorem pcaids_symmetry (si sj k : R) :
    k * sj * si = k * si * sj := by grind

/-- Column adding-up with all remaining products in others. -/
theorem pcaids_column (others : List I) (s : I → R) (sj k : R)
    (budget : sj + total others s = 1) :
    -k * sj * (1 - sj) + total others (fun i => k * sj * s i) = 0 := by
  rw [total_scale]
  grind

/-- Budget-share diversion from j to i. This is not quantity diversion. -/
theorem pcaids_diversion (si sj k bij bjj : R)
    (cross : bij = k * sj * si) (own : bjj = -k * sj * (1 - sj))
    (hb : bjj ≠ 0) (hs : 1 - sj ≠ 0) :
    -bij / bjj = si / (1 - sj) := by
  have inv := Field.mul_inv_cancel hb
  have hi := Field.mul_inv_cancel hs
  simp only [Field.div_eq_mul_inv]
  grind

/-- Inverting the quantity elasticity for the PCAIDS reference slope. -/
theorem pcaids_anchor (sj bjj market eta : R)
    (hs : sj ≠ 0) :
    eta = bjj / sj + sj * (market + 1) - 1 ↔
      bjj = sj * (eta + 1 - sj * (market + 1)) := by
  have inv := Field.mul_inv_cancel hs
  rw [Field.div_eq_mul_inv]
  constructor <;> intro h <;> grind

/-- Single-product Bertrand margin anchor at an interior optimum. -/
theorem pcaids_margin (margin eta : R) (foc : 1 + margin * eta = 0)
    (hm : margin ≠ 0) : eta = -1 / margin := by
  have inv := Field.mul_inv_cancel hm
  rw [Field.div_eq_mul_inv]
  grind

end Ioverse
