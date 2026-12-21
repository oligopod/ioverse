import Ioverse.Pricing

/-! Output-price screens at an unchanged price vector and share accounting.
All margins and savings below are in levels unless explicitly normalized. -/
namespace Ioverse
open Lean.Grind
variable {I K R : Type} [Field R]

/-- A one-product price move has own quantity slope -b. The signed diversion
row includes -1 at the focal product. Ownership weights have unit diagonal. -/
theorem screen_gradient (is : List I) (w0 w1 m0 m1 d slope : I → R) (q b : R)
    (response : ∀ j ∈ is, slope j = b * d j) :
    (q + profit is w1 m1 slope) - (q + profit is w0 m0 slope) =
      b * (profit is w1 m1 d - profit is w0 m0 d) := by
  have scale (w m : I → R) : profit is w m slope = b * profit is w m d := by
    unfold profit
    rw [← total_scale]
    apply total_congr
    intro j hj
    rw [response j hj]
    grind
  rw [scale, scale]
  grind

/-- Convert the level diversion screen to the price-ratio times Lerner
margin formula in upp.bertrand, as a fraction of the focal price. -/
theorem screen_normalization (is : List I) (w p lerner d : I → R) (price : R) :
    profit is w (fun j => p j * lerner j) d / price =
      total is (fun j => d j * (p j / price) * w j * lerner j) := by
  unfold profit
  rw [Field.div_eq_mul_inv, CommSemiring.mul_comm, ← total_scale]
  apply total_congr
  intro j _
  rw [Field.div_eq_mul_inv]
  grind

/-- With constant costs, the required vector of savings exactly offsets
gross pressure iff it restores the stationary first-order condition.
This is one row of the coupled CMCR system, including own diversion -1. -/
theorem cmcr_system (is : List I) (w0 w1 m saving d : I → R) (q b : R)
    (hb : b ≠ 0) (stationary : q + b * profit is w0 m d = 0) :
    q + b * profit is w1 (fun j => m j + saving j) d = 0 ↔
      -profit is w1 saving d = profit is w1 m d - profit is w0 m d := by
  have split : profit is w1 (fun j => m j + saving j) d =
      profit is w1 m d + profit is w1 saving d := by
    unfold profit
    rw [← total_add]
    apply total_congr
    intro j _
    grind
  rw [split]
  have inv := Field.mul_inv_cancel hb
  constructor <;> intro h <;> grind

/-- Two previously independent products. GUPPI is gross and price-normalized.
A saving at the destination increases the value of recaptured sales. -/
theorem guppi_net_upp (price marginJ diversion savingI savingJ : R)
    (hp : price ≠ 0) :
    price * (diversion * marginJ / price) - savingI + diversion * savingJ =
      diversion * (marginJ + savingJ) - savingI := by
  have inv := Field.mul_inv_cancel hp
  rw [Field.div_eq_mul_inv]
  grind

/-- Eliminate the second price-pressure equation to solve the first CMCR.
Swap products to obtain the other required cost reduction. -/
theorem cmcr_pair (dij dji mi mj si sj : R)
    (nonsingular : 1 - dij * dji ≠ 0)
    (second : sj = dji * (mi + si)) :
    si = dij * (mj + sj) ↔
      si = dij * (mj + dji * mi) / (1 - dij * dji) := by
  rw [second, Field.div_eq_mul_inv]
  have inv := Field.mul_inv_cancel nonsingular
  constructor <;> intro h <;> grind

/-- control' ownership. Rows of both inputs identify investors. -/
def jointStake (ks : List K) (control stake : K → I → R) (i j : I) :=
  total ks (fun k => control k i * stake k j)

/-- Profit weight divided by the diagonal of the decision maker.
For HHI() supply the transpose of its raw cross-product. -/
def profitWeight (raw : I → I → R) (i j : I) := raw i j / raw i i

theorem own_profit_weight (raw : I → I → R) (i : I) (h : raw i i ≠ 0) :
    profitWeight raw i i = 1 := by
  unfold profitWeight
  rw [Field.div_eq_mul_inv, Field.mul_inv_cancel h]

/-- Normalizing the portfolio derivative by exposure to own profits scales
each destination's diversion by the corresponding relative profit weight. -/
theorem stake_diversion (is : List I) (ks : List K) (control stake : K → I → R)
    (i : I) (m d : I → R) :
    profit is (jointStake ks control stake i) m d / jointStake ks control stake i i =
      dot is m (fun j => profitWeight (jointStake ks control stake) i j * d j) := by
  unfold profit dot profitWeight
  rw [Field.div_eq_mul_inv, CommSemiring.mul_comm, ← total_scale]
  apply total_congr
  intro j _
  dsimp only
  rw [Field.div_eq_mul_inv]
  grind

def concentration (is : List I) (w : I → I → R) (s : I → R) :=
  dot is s (mv is w s)

/-- Row-normalized ownership' control, or column-normalized control'
ownership, give identical quadratic forms when the same shares are used. -/
theorem mhhi_transpose (is : List I) (ks : List K)
    (control stake : K → I → R) (s : I → R) :
    concentration is (profitWeight (jointStake ks stake control)) s =
      concentration is (fun i j =>
        jointStake ks control stake i j / jointStake ks control stake j j) s := by
  have symm (i j : I) : jointStake ks stake control i j = jointStake ks control stake j i := by
    unfold jointStake
    apply total_congr
    intro k _
    grind
  unfold concentration
  rw [transpose_dot]
  unfold tr profitWeight
  simp only [symm]

/-- Split a change into the effect of new ownership at baseline shares and
reallocation under new ownership. The two share terms need not be equal. -/
theorem mhhi_decomposition (is : List I) (w v : I → I → R) (s t : I → R) :
    concentration is v t - concentration is w s =
      concentration is (fun i j => v i j - w i j) s +
      dot is (fun i => t i - s i) (mv is v t) +
      dot is s (mv is v (fun i => t i - s i)) := by
  have change (i : I) : mv is (fun a j => v a j - w a j) s i = mv is v s i - mv is w s i := by
    unfold mv
    rw [← total_sub]
    apply total_congr
    intro j _
    grind
  have shift (i : I) : mv is v (fun j => t j - s j) i = mv is v t i - mv is v s i := by
    unfold mv
    rw [← total_sub]
    apply total_congr
    intro j _
    grind
  unfold concentration dot
  rw [← total_sub, ← total_add, ← total_add]
  apply total_congr
  intro i _
  rw [change, shift]
  grind

end Ioverse
