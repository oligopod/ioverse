import Ioverse.Finite

namespace Ioverse
open Lean.Grind
variable {I R : Type} [Field R]

/-- Log Nash product stationarity at a nonintegrated link. The
retailer has power l. The supplier retains r of its transfer.
Positive gains, shares and bargaining weights are the economic case.
Multiplication by a nonzero scalar preserves the zero residual. -/
theorem nash_bargain (l r share supplier buyer : R)
    (hl : l ≠ 0) (hs : share ≠ 0) (hu : supplier ≠ 0) (hd : buyer ≠ 0) :
    ((1 - l) * (r * share) / supplier - l * share / buyer = 0) ↔
    (supplier - (1 - l) / l * r * buyer = 0) := by
  have il := Field.mul_inv_cancel hl
  have is := Field.mul_inv_cancel hs
  have iu := Field.mul_inv_cancel hu
  have id := Field.mul_inv_cancel hd
  simp only [Field.div_eq_mul_inv]
  constructor <;> intro h <;> grind

/-- Per affected product, u and v denote the two parties' supplier
holdings. x and y denote their retailer holdings. q is the change
in sales on removal, not the agreement-minus-disagreement quantity.
The matrix coefficients a,b include transfer retention. -/
theorem link_coefficients (u v x y r k a b mu md q : R)
    (up : a = u + r * ((u - k * v) - u))
    (down : b = (k * y - x) + (r - 1) * k * y) :
    a * q * mu - b * q * md =
      (-q) * (u * mu + x * md) * (-1) +
      k * r * ((-q) * (v * mu + y * md)) := by
  rw [up, down]
  grind

/-- Summing over the entire portfolio gives the package's upstream
equation, with the opposite sign from agreement gains. -/
theorem link_residual (is : List I) (q u v x y mu md a b : I → R) (r k : R)
    (up : ∀ i ∈ is, a i = u i + r * ((u i - k * v i) - u i))
    (down : ∀ i ∈ is, b i = (k * y i - x i) + (r - 1) * k * y i) :
    total is (fun i => a i * q i * mu i - b i * q i * md i) =
    -(total is (fun i => (-q i) * (u i * mu i + x i * md i)) -
      k * r * total is (fun i => (-q i) * (v i * mu i + y i * md i))) := by
  have h : total is (fun i => a i * q i * mu i - b i * q i * md i) =
      (-1) * total is (fun i => (-q i) * (u i * mu i + x i * md i)) +
      k * r * total is (fun i => (-q i) * (v i * mu i + y i * md i)) := by
    rw [← total_scale, ← total_scale, ← total_add]
    apply total_congr
    intro i hi
    have hi' := link_coefficients (u i) (v i) (x i) (y i) r k (a i) (b i)
      (mu i) (md i) (q i) (up i hi) (down i hi)
    grind
  rw [h]
  grind

/-- One isolated transfer, net of upstream and downstream costs.
With no cross-holdings the two sides split the available surplus. -/
theorem single_link_transfer (w p cu cd l r : R) (hl : l ≠ 0) (hr : r ≠ 0) :
    (r * w - cu - (1 - l) / l * r * (p - w - cd) = 0) ↔
    (w = l * (cu / r) + (1 - l) * (p - cd)) := by
  have il := Field.mul_inv_cancel hl
  have ir := Field.mul_inv_cancel hr
  simp only [Field.div_eq_mul_inv]
  constructor <;> intro h <;> grind

/-- Combining the Nash condition and the ownership row. Positive
party gains must still be checked by the economic application. -/
theorem vertical_stationarity (is : List I) (q u v x y mu md a b : I → R)
    (l r share supplier buyer : R) (hl : l ≠ 0) (hs : share ≠ 0)
    (hu : supplier ≠ 0) (hd : buyer ≠ 0)
    (su : supplier = total is (fun i => (-q i) * (u i * mu i + x i * md i)))
    (bu : buyer = total is (fun i => (-q i) * (v i * mu i + y i * md i)))
    (up : ∀ i ∈ is, a i = u i + r * ((u i - (1-l)/l * v i) - u i))
    (down : ∀ i ∈ is, b i = ((1-l)/l * y i - x i) + (r-1) * ((1-l)/l) * y i) :
    ((1 - l) * (r * share) / supplier - l * share / buyer = 0) ↔
    (total is (fun i => a i * q i * mu i - b i * q i * md i) = 0) := by
  rw [nash_bargain l r share supplier buyer hl hs hu hd,
      link_residual is q u v x y mu md a b r ((1-l)/l) up down, ← su, ← bu]
  constructor <;> intro h <;> grind

end Ioverse
