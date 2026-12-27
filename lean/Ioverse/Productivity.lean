import Ioverse.Finite

/-! Pointwise productivity of finite nonnegative production systems.
Eliminate one product at a time, including any self-use at that product. -/
namespace Ioverse
open Lean.Grind Std
variable {I R : Type} [Field R]

def eliminate (H : I → I → R) (k : I) (i j : I) : R :=
  H i j + H i k * (1 - H k k)⁻¹ * H k j

theorem reduced_row (js : List I) (H : I → I → R) (k i : I) (q : I → R) :
    mv js (eliminate H k) q i =
      mv js H q i + H i k * (1 - H k k)⁻¹ * mv js H q k := by
  unfold mv eliminate
  rw [← total_scale, ← total_add]
  apply total_congr
  intro j _
  grind

/-- Retain the pivot row too, so the reduced equations reconstruct the
eliminated output without extending a function on a smaller index type. -/
theorem pivot_equivalence (js : List I) (H : I → I → R) (k : I) (y q : I → R)
    (pivot : 1 - H k k ≠ 0) :
    (∀ i, q i = y i + mv (k :: js) H q i) ↔
    (∀ i, q i = y i + H i k * (1 - H k k)⁻¹ * y k +
      mv js (eliminate H k) q i) := by
  have head (i : I) : mv (k :: js) H q i = H i k * q k + mv js H q i := rfl
  have inv := Field.mul_inv_cancel pivot
  simp only [head, reduced_row]
  constructor
  · intro sol i
    have hk := sol k
    have eq : q k = (1 - H k k)⁻¹ * (y k + mv js H q k) := by grind
    have hi := sol i
    grind
  · intro sol i
    have hk := sol k
    have eq : q k = (1 - H k k)⁻¹ * (y k + mv js H q k) := by grind
    have hi := sol i
    grind

variable [LE R] [LT R] [LawfulOrderLT R] [IsLinearOrder R] [OrderedRing R]

theorem inputs_nonnegative (js : List I) (H : I → I → R) (q : I → R)
    (h : ∀ i j, 0 ≤ H i j) (pos : ∀ j, 0 ≤ q j) (i : I) :
    0 ≤ mv js H q i := by
  induction js with
  | nil => change (0 : R) ≤ 0; grind
  | cons j js ih =>
    have term := OrderedRing.mul_nonneg (h i j) (pos j)
    change 0 ≤ H i j * q j + mv js H q i
    grind

/-- Strict positive supersolution Hr < r implies every pivot is positive
and the same weights certify the reduced matrix. -/
theorem productive_pivot (js : List I) (H : I → I → R) (k : I) (r : I → R)
    (h : ∀ i j, 0 ≤ H i j) (pos : ∀ i, 0 < r i)
    (strict : ∀ i, mv (k :: js) H r i < r i) :
    0 < 1 - H k k ∧ ∀ i, mv js (eliminate H k) r i < r i := by
  have row (i : I) : H i k * r k + mv js H r i < r i := strict i
  have hk := row k
  have rem := inputs_nonnegative js H r h (fun j => Preorder.le_of_lt (pos j)) k
  have pivot : 0 < 1 - H k k := by
    apply Classical.byContradiction
    intro bad
    have weak : 1 ≤ H k k := by grind
    have := OrderedRing.mul_le_mul_of_nonneg_right weak (Preorder.le_of_lt (pos k))
    grind
  refine ⟨pivot, fun i => ?_⟩
  rw [reduced_row]
  have inv := Field.mul_inv_cancel (show 1 - H k k ≠ 0 by grind)
  have smaller : (1 - H k k)⁻¹ * mv js H r k ≤ r k := by
    have gap : mv js H r k ≤ (1 - H k k) * r k := by grind
    have := OrderedRing.mul_le_mul_of_nonneg_left gap
      (Preorder.le_of_lt (Field.IsOrdered.inv_pos_iff.mpr pivot))
    have cancel : (1 - H k k)⁻¹ * ((1 - H k k) * r k) = r k := by grind
    rw [cancel] at this
    exact this
  have := OrderedRing.mul_le_mul_of_nonneg_left smaller (h i k)
  have hi := row i
  grind

/-- For any final demand there is exactly one solution. Even with cycles
or self-loops, nonnegative final demand implies nonnegative production. -/
theorem productive_clearing (js : List I) (H : I → I → R) (r y : I → R)
    (h : ∀ i j, 0 ≤ H i j) (pos : ∀ i, 0 < r i)
    (strict : ∀ i, mv js H r i < r i) :
    ∃ q : I → R, (∀ i, q i = y i + mv js H q i) ∧
      (∀ z : I → R, (∀ i, z i = y i + mv js H z i) → z = q) ∧
      ((∀ i, 0 ≤ y i) → ∀ i, 0 ≤ q i) := by
  induction js generalizing H y with
  | nil =>
    refine ⟨y, ?_, ?_, fun hy => hy⟩
    · intro i; simp only [mv, total_nil]; grind
    · intro z hz; funext i; specialize hz i; simp only [mv, total_nil] at hz; grind
  | cons k js ih =>
    obtain ⟨pivot, cert⟩ := productive_pivot js H k r h pos strict
    have factor (i : I) : 0 ≤ H i k * (1 - H k k)⁻¹ :=
      OrderedRing.mul_nonneg (h i k) (Preorder.le_of_lt (Field.IsOrdered.inv_pos_iff.mpr pivot))
    have nn (i j : I) : 0 ≤ eliminate H k i j := by
      unfold eliminate
      have := OrderedRing.mul_nonneg (factor i) (h k j)
      have base := h i j
      grind
    obtain ⟨q, sol, uniq, nonneg⟩ := ih (eliminate H k)
      (fun i => y i + H i k * (1 - H k k)⁻¹ * y k) nn cert
    have equiv (z : I → R) := pivot_equivalence js H k y z (by grind)
    refine ⟨q, (equiv q).mpr sol, fun z hz => uniq z ((equiv z).mp hz), ?_⟩
    intro hy
    apply nonneg
    intro i
    have := OrderedRing.mul_nonneg (factor i) (hy k)
    have hi := hy i
    grind

end Ioverse
