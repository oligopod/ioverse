import Ioverse.Finance
import Ioverse.Demand
import Ioverse.Optimality

/-! Debt games. The support argument allows a moving default set.
The remaining results use explicit lists of states, with zero weight outside
the firm's baseline solvent set. All equilibrium statements are necessary
conditions or algebraic equivalences, not existence or sufficiency claims. -/
namespace Ioverse
open Lean.Grind Std
variable {I J R : Type} [Field R]

section Support
variable [LE R] [LT R] [LawfulOrderLT R] [IsLinearOrder R] [OrderedRing R] [DecidableLT R]

/-- Increase in equity dominates the profit change restricted to the
original solvent set. No smoothness assumption, including at ties. -/
theorem equity_support (p q debt : R) :
    (if debt < p then q - p else 0) ≤ gapPlus (q - debt) - gapPlus (p - debt) := by
  unfold gapPlus
  split <;> split <;> split <;> grind

/-- The same bound for expected equity. E is order preserving and additive
on the integrable functions used here. The distribution is held fixed. -/
theorem expected_equity_support (E : (I → R) → R) (p q : I → R) (debt : R)
    (integrable : (I → R) → Prop)
    (mono : ∀ f h k, integrable f → integrable h → integrable k →
      (∀ i, f i ≤ h i - k i) → E f ≤ E h - E k)
    (a : integrable (fun i => if debt < p i then q i - p i else 0))
    (b : integrable (fun i => gapPlus (q i - debt)))
    (c : integrable (fun i => gapPlus (p i - debt))) :
    E (fun i => if debt < p i then q i - p i else 0) ≤
    E (fun i => gapPlus (q i - debt)) - E (fun i => gapPlus (p i - debt)) := by
  exact mono _ _ _ a b c (fun i => equity_support (p i) (q i) debt)

omit [DecidableLT R] in
private theorem zero_of_small (g : R) (small : ∀ e : R, 0 < e → g ≤ e ∧ -g ≤ e) :
    g = 0 := by
  have half (x : R) (hx : 0 < x) : ∃ y, 0 < y ∧ y < x := by
    have nz : (2 : R) ≠ 0 := by grind
    have inv := Field.mul_inv_cancel nz
    have eq : x * (2 : R)⁻¹ + x * (2 : R)⁻¹ = x := by grind
    exact ⟨x * (2 : R)⁻¹, by grind, by grind⟩
  by_cases hg : 0 < g
  · obtain ⟨y, hy, lt⟩ := half g hg
    have := small y hy
    grind
  by_cases hn : g < 0
  · obtain ⟨y, hy, lt⟩ := half (-g) (by grind)
    have := small y hy
    grind
  grind

/-- A two-sided interior maximum forces the derivative of expected profit
on the *fixed original solvent set* to vanish. The first-order approximation
only needs to hold along arbitrarily small positive and negative deviations.
This avoids differentiating the moving cutoff or the positive part. -/
theorem equity_stationary (E : (I → R) → R) (p : R → I → R) (debt radius g : R)
    (integrable : (I → R) → Prop)
    (mono : ∀ f h k, integrable f → integrable h → integrable k →
      (∀ i, f i ≤ h i - k i) → E f ≤ E h - E k)
    (equity : ∀ t, -radius < t → t < radius → integrable (fun i => gapPlus (p t i - debt)))
    (change : ∀ t, -radius < t → t < radius →
      integrable (fun i => if debt < p 0 i then p t i - p 0 i else 0))
    (hr : 0 < radius)
    (best : ∀ t, -radius < t → t < radius →
      E (fun i => gapPlus (p t i - debt)) ≤ E (fun i => gapPlus (p 0 i - debt)))
    (approx : ∀ eps r : R, 0 < eps → 0 < r → ∃ h, 0 < h ∧ h < r ∧
      h * (g - eps) ≤ E (fun i => if debt < p 0 i then p h i - p 0 i else 0) ∧
      h * (-g - eps) ≤ E (fun i => if debt < p 0 i then p (-h) i - p 0 i else 0)) :
    g = 0 := by
  have bound (t : R) (lo : -radius < t) (hi : t < radius) :
      E (fun i => if debt < p 0 i then p t i - p 0 i else 0) ≤ 0 := by
    have a := expected_equity_support E (p 0) (p t) debt integrable mono
      (change t lo hi) (equity t lo hi) (equity 0 (by grind) hr)
    have b := best t lo hi
    grind
  have both (e : R) (he : 0 < e) : g ≤ e ∧ -g ≤ e := by
    obtain ⟨h, pos, small, fwd, back⟩ := approx e radius he hr
    have a := bound h (by grind) small
    have b := bound (-h) (by grind) (by grind)
    constructor
    · apply Classical.byContradiction
      intro bad
      have := OrderedRing.mul_lt_mul_of_pos_left (show 0 < g - e by grind) pos
      grind
    · apply Classical.byContradiction
      intro bad
      have := OrderedRing.mul_lt_mul_of_pos_left (show 0 < -g - e by grind) pos
      grind
  exact zero_of_small g both
end Support

/-- Integrate the portfolio price gradient over solvent states. Logit
uses (b,d) = (-alpha,-alpha), CES (gamma,gamma-1). Atomistic firms use d=0.
Shares are conditional on participation T. -/
theorem debt_portfolio (js : List J) (states : List I) (w T : I → R)
    (s m : J → R) (b d r : R) (hs : ∀ j ∈ js, s j ≠ 0) (hb : b ≠ 0)
    (mass : dot states w T ≠ 0)
    (moment : total states (fun i => w i * T i ^ 2) = r * dot states w T)
    (denom : b - d * r * total js s ≠ 0) :
    (∀ j ∈ js, total states (fun i => w i * T i * s j *
       (1 - b * m j + d * T i * dot js s m)) = 0) ↔
    (∀ j ∈ js, m j = 1 / (b - d * r * total js s)) := by
  rw [← portfolio_markups js m s b (d * r) hs hb denom]
  have eq (j : J) : total states (fun i => w i * T i * s j *
      (1 - b * m j + d * T i * dot js s m)) =
      dot states w T * (s j * (1 - b * m j + d * r * dot js s m)) := by
    calc
      _ = (s j * (1 - b * m j)) * dot states w T +
          (s j * d * dot js s m) * total states (fun i => w i * T i ^ 2) := by
        unfold dot
        rw [← total_scale, ← total_scale, ← total_add]
        apply total_congr
        intro i _
        grind
      _ = _ := by rw [moment]; grind
  simp only [eq]
  have inv := Field.mul_inv_cancel mass
  constructor <;> intro h j hj <;> have a := h j hj <;> grind

/-- Integrate portfolio marginal revenue, including price responses of
all other products. Commit quantities before the shock. -/
theorem debt_cournot (states : List I) (others : List J)
    (w p ownSlope : I → R) (cross : I → J → R) (q : J → R) (ownQ cost : R)
    (mass : total states w ≠ 0) :
    total states (fun i => w i *
      (p i - cost + ownQ * ownSlope i + dot others q (cross i))) = 0 ↔
    total states (fun i => w i *
      (p i + ownQ * ownSlope i + dot others q (cross i))) / total states w = cost := by
  have eq : total states (fun i => w i *
      (p i - cost + ownQ * ownSlope i + dot others q (cross i))) =
      total states (fun i => w i * (p i + ownQ * ownSlope i + dot others q (cross i))) -
      cost * total states w := by
    rw [← total_scale, ← total_sub]
    apply total_congr
    intro i _
    grind
  rw [eq, Field.div_eq_mul_inv]
  have := Field.mul_inv_cancel mass
  constructor <;> intro <;> grind

/-- Seller gain is expected equity less disagreement equity. Buyer gain
is the expected log-sum difference. Seller slope uses solvent sales,
buyer slope uses *all* sales. a is minus the signed Logit slope. -/
theorem debt_nash (b gain buyer sales solvent a markup recapture : R)
    (hb : 1 - b ≠ 0) (hg : gain ≠ 0) (hu : buyer ≠ 0)
    (hs : solvent ≠ 0) (ha : a ≠ 0) :
    (1 - b) * (solvent * (1 - a * (markup - recapture))) / gain -
      b * sales / buyer = 0 ↔
    markup - recapture - 1 / a + b / (1 - b) * gain * sales / (buyer * solvent * a) = 0 := by
  have i := Field.mul_inv_cancel hb
  have j := Field.mul_inv_cancel hg
  have k := Field.mul_inv_cancel hu
  have l := Field.mul_inv_cancel hs
  have n := Field.mul_inv_cancel ha
  have nz : buyer * solvent * a ≠ 0 := by grind
  have o := Field.mul_inv_cancel nz
  simp only [Field.div_eq_mul_inv]
  constructor <;> intro <;> grind

/-- CES bargaining is a specified seller-share rule. Its equivalent
equation scales the Bertrand margin. It does not follow from debt_nash. -/
theorem debt_ces_rule (b gamma effective margin : R)
    (h : gamma - (gamma - 1) * effective ≠ 0) :
    margin * (gamma - (gamma - 1) * effective) = 1 - b ↔
    margin = (1 - b) / (gamma - (gamma - 1) * effective) := by
  have := Field.mul_inv_cancel h
  rw [Field.div_eq_mul_inv]
  constructor <;> intro <;> grind

/-- Reported price is a ratio of totals. State prices can covary with
win counts. A fixed obligation never appears in the unit cost. -/
theorem debt_payment (states : List I) (units rent : I → R) (c fee p : R)
    (vol : total states units ≠ 0) :
    total states (fun i => (c + fee) * units i + rent i) = p * total states units ↔
    p = c + fee + total states rent / total states units := by
  rw [total_add, total_scale, Field.div_eq_mul_inv]
  have := Field.mul_inv_cancel vol
  constructor <;> intro <;> grind

section Bids
variable [LE R] [LT R] [LawfulOrderLT R] [IsLinearOrder R] [OrderedRing R] [DecidableLT R]

/-- Holding the best rival score fixed, truthful bidding at effective
cost weakly dominates any bid, even after truncating equity. Include all
other earnings in cash. Ties at cost yield zero incremental profit. -/
theorem debt_bid (cash debt c fee threshold bid : R) :
    gapPlus (cash + (if bid < threshold then threshold - c - fee else 0) - debt) ≤
    gapPlus (cash + (if c + fee < threshold then threshold - c - fee else 0) - debt) := by
  have mono (x y : R) (h : x ≤ y) : gapPlus x ≤ gapPlus y := by
    unfold gapPlus
    split <;> split <;> grind
  apply mono
  split <;> split <;> grind
end Bids
end Ioverse

namespace Ioverse
open Lean.Grind Std
variable {R : Type} [Field R]

/-- State Cournot marginal revenue from inverse Logit. Q is own
portfolio quantity, L is remaining outside volume. Own-price
derivative includes loss of the outside alternative. -/
theorem debt_logit_mr (p q Q L a own cross : R)
    (ha : a ≠ 0) (hL : L ≠ 0)
    (diag : a * q * (own - cross) = -1)
    (off : a * L * cross = -1) :
    p + q * own + (Q - q) * cross = p - (1 + Q / L) / a := by
  have := Field.mul_inv_cancel ha
  have := Field.mul_inv_cancel hL
  simp only [Field.div_eq_mul_inv]
  grind

/-- Inverse CES. With a common price multiplier x and own expenditure
share F, a relative quantity change changes log x by dx. The aggregate
resource identity gives dx for product share s at participation T.
Report marginal revenue in units of the state product price. -/
theorem debt_ces_mr (T gamma s F dx : R)
    (hs : s ≠ 0) (hg : gamma ≠ 0)
    (hd : T + gamma * (1 - T) ≠ 0)
    (balance : (T + gamma * (1 - T)) * dx + (1 - 1 / gamma) * s = 0) :
    1 - 1 / gamma + F * dx / s =
    1 - 1 / gamma - F * (gamma - 1) / (gamma * (T + gamma * (1 - T))) := by
  let d := T + gamma * (1 - T)
  have x : gamma * d ≠ 0 := by
    have := Field.mul_inv_cancel hg
    have := Field.mul_inv_cancel hd
    unfold d
    grind
  have i := Field.mul_inv_cancel x
  have j := Field.mul_inv_cancel hs
  have k := Field.mul_inv_cancel hg
  unfold d at i
  simp only [Field.div_eq_mul_inv] at balance ⊢
  grind
end Ioverse
