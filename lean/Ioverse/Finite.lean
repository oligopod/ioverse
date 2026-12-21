import Std

/-! Finite sums over explicit lists of products, plants or constraints. -/
namespace Ioverse
open Lean.Grind
attribute [local instance] Semiring.natCast

variable {I J R : Type} [Field R]

def total (is : List I) (f : I → R) : R :=
  is.foldr (fun i t => f i + t) 0

@[simp] theorem total_nil (f : I → R) : total [] f = 0 := rfl
@[simp] theorem total_cons (i : I) (is : List I) (f : I → R) :
    total (i :: is) f = f i + total is f := rfl

theorem total_congr (is : List I) {f g : I → R} (h : ∀ i ∈ is, f i = g i) :
    total is f = total is g := by
  induction is with
  | nil => rfl
  | cons i is ih =>
    rw [total_cons, total_cons, h i (by simp), ih (fun j hj => h j (by simp [hj]))]

theorem total_add (is : List I) (f g : I → R) :
    total is (fun i => f i + g i) = total is f + total is g := by
  induction is with
  | nil => simp; grind
  | cons i is ih => simp only [total_cons, ih]; grind

theorem total_sub (is : List I) (f g : I → R) :
    total is (fun i => f i - g i) = total is f - total is g := by
  induction is with
  | nil => simp; grind
  | cons i is ih => simp only [total_cons, ih]; grind

theorem total_scale (is : List I) (a : R) (f : I → R) :
    total is (fun i => a * f i) = a * total is f := by
  induction is with
  | nil => simp; grind
  | cons i is ih => simp only [total_cons, ih]; grind

theorem total_zero (is : List I) : total is (fun _ => (0 : R)) = 0 := by
  induction is with
  | nil => rfl
  | cons i is ih => simp only [total_cons, ih]; grind

theorem total_const (is : List I) (a : R) :
    total is (fun _ => a) = (is.length : R) * a := by
  induction is with
  | nil => simp; grind
  | cons i is ih => simp only [total_cons, ih, List.length_cons, Semiring.natCast_succ]; grind

theorem total_swap (is : List I) (js : List J) (f : I → J → R) :
    total is (fun i => total js (f i)) =
    total js (fun j => total is (fun i => f i j)) := by
  induction is with
  | nil => simp only [total_nil, total_zero]
  | cons i is ih =>
    simp only [total_cons, ih]
    exact (total_add js (f i) (fun j => total is (fun k => f k j))).symm

def dot (is : List I) (u v : I → R) := total is (fun i => u i * v i)
def mv (js : List J) (M : I → J → R) (x : J → R) (i : I) :=
  total js (fun j => M i j * x j)
def tr (M : I → J → R) (j : J) (i : I) := M i j

theorem transpose_dot (is : List I) (js : List J) (M : I → J → R)
    (z : I → R) (x : J → R) :
    dot is z (mv js M x) = dot js x (mv is (tr M) z) := by
  unfold dot mv tr
  simp only [← total_scale]
  rw [total_swap is js (fun i j => z i * (M i j * x j))]
  apply total_congr
  intro j _
  apply total_congr
  intro i _
  grind

end Ioverse
