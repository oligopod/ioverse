import Ioverse.Finite

namespace Ioverse
open Lean.Grind Std
variable {I R : Type} [Field R]

/-- Slack from the stationary continuation equation for each payoff stream. -/
theorem grim_continuation (C D B δ vC vB : R) (h : 1 - δ ≠ 0)
    (hc : vC = C + δ * vC) (hb : vB = B + δ * vB) :
    vC - (D + δ * vB) = (C - B) / (1 - δ) + B - D := by
  have inv := Field.mul_inv_cancel h
  simp only [Field.div_eq_mul_inv]
  grind

/-- A common discount lets the firm aggregate the full portfolio first. -/
theorem grim_portfolio (is : List I) (C D B : I → R) (δ : R) :
    total is (fun i => (C i - B i) / (1 - δ) + B i - D i) =
    (total is C - total is B) / (1 - δ) + total is B - total is D := by
  rw [total_sub, total_add, ← total_sub is C B]
  simp only [Field.div_eq_mul_inv]
  rw [CommSemiring.mul_comm (total is _) _, ← total_scale]
  congr 2
  apply total_congr
  intro i _
  grind

/-- Leadership uses the one-period gain and the future cooperative premium. -/
theorem leadership_slack (C D B δ : R) (h : 1 - δ ≠ 0) :
    -(D - C) + δ / (1 - δ) * (C - B) =
    (C - B) / (1 - δ) + B - D := by
  have inv := Field.mul_inv_cancel h
  simp only [Field.div_eq_mul_inv]
  grind

section
variable [LE R] [LT R] [LawfulOrderLT R] [IsLinearOrder R] [OrderedRing R]
open Field.IsOrdered

theorem grim_ic (C D B δ : R) (hd : δ < 1) :
    0 ≤ (C - B) / (1 - δ) + B - D ↔ D - C ≤ δ * (D - B) := by
  have hp : 0 < 1 - δ := by grind
  have hi := Field.mul_inv_cancel (show 1 - δ ≠ 0 by grind)
  rw [← mul_le_mul_iff_of_pos_right hp]
  rw [show (0:R) * (1-δ) = 0 by grind,
      show ((C-B)/(1-δ)+B-D)*(1-δ) = δ*(D-B)-(D-C) by
        simp only [Field.div_eq_mul_inv]
        grind]
  grind

theorem grim_critical (C D B δ : R) (hd : δ < 1) (hb : B < D) :
    0 ≤ (C - B) / (1 - δ) + B - D ↔ (D - C) / (D - B) ≤ δ := by
  rw [grim_ic C D B δ hd, Field.div_eq_mul_inv,
    ← mul_le_mul_iff_of_pos_right (show 0 < D - B by grind) (a := (D - C) * (D - B)⁻¹)]
  have hi := Field.mul_inv_cancel (show D - B ≠ 0 by grind)
  rw [show (D-C)*(D-B)⁻¹*(D-B) = D-C by grind]

theorem grim_reversed (C D B δ : R) (hd : δ < 1) (hb : D < B) :
    0 ≤ (C - B) / (1 - δ) + B - D ↔ δ ≤ (D - C) / (D - B) := by
  rw [grim_ic C D B δ hd, Field.div_eq_mul_inv,
    ← mul_le_mul_iff_of_neg_right (show D - B < 0 by grind) (b := δ)]
  have hi := Field.mul_inv_cancel (show D - B ≠ 0 by grind)
  rw [show (D-C)*(D-B)⁻¹*(D-B) = D-C by grind]

theorem grim_flat (C D δ : R) (hd : δ < 1) :
    0 ≤ (C - D) / (1 - δ) + D - D ↔ D ≤ C := by
  rw [grim_ic C D D δ hd]
  grind

theorem leadership_critical (C D B δ : R) (hd : δ < 1) (hb : B < D) :
    0 ≤ -(D - C) + δ / (1 - δ) * (C - B) ↔
    (D - C) / ((D - C) + (C - B)) ≤ δ := by
  rw [leadership_slack C D B δ (by grind), grim_critical C D B δ hd hb,
    show (D - C) + (C - B) = D - B by grind]
end

/-- With a common discount, the grim-trigger rule is a firm inequality. -/
theorem grim_firm_critical [LE R] [LT R] [LawfulOrderLT R] [IsLinearOrder R] [OrderedRing R]
    (is : List I) (C D B : I → R) (δ : R) (hd : δ < 1)
    (hb : total is B < total is D) :
    0 ≤ total is (fun i => (C i - B i) / (1 - δ) + B i - D i) ↔
    (total is D - total is C) / (total is D - total is B) ≤ δ := by
  rw [grim_portfolio, grim_critical _ _ _ _ hd hb]

/-- Logit response of a firm to fixed rival prices. At share s the
own slope is -a*s*(1-s), the cross slope to another good k is a*s*s_k.
All prices adjust within the portfolio when computing a best response. -/
theorem leadership_logit_foc (others : List I) (share : I → R)
    (a s m : R) (hs : s ≠ 0) (ha : a ≠ 0)
    (hout : 1 - (s + total others share) ≠ 0) :
    s - a*s*(1-s)*m + total others (fun i => a*s*m*share i) = 0 ↔
    m = 1 / (a * (1 - (s + total others share))) := by
  rw [total_scale]
  have ha' := Field.mul_inv_cancel ha
  have hs' := Field.mul_inv_cancel hs
  have h : a * (1 - (s + total others share)) ≠ 0 := by
    have := Field.mul_inv_cancel hout
    grind
  have := Field.mul_inv_cancel h
  simp only [Field.div_eq_mul_inv]
  grind

/-- Under the Logit Jacobian, best response forces the same markup across
a multiproduct firm's active products, since both FOCs use the same
share-weighted portfolio margin M. -/
theorem leadership_uniform_markup (a s t m n M : R)
    (ha : a ≠ 0) (hs : s ≠ 0) (ht : t ≠ 0)
    (h₁ : s - a*s*(m-M) = 0) (h₂ : t - a*t*(n-M) = 0) : m = n := by
  have := Field.mul_inv_cancel ha
  have := Field.mul_inv_cancel hs
  have := Field.mul_inv_cancel ht
  grind

/-- S denotes firm share for the core, zero effective share for the fringe.
h is the Logit dollar markup times the positive price coefficient. -/
theorem core_logit_bertrand (S h : R) (hs : 1-S ≠ 0) :
    1 - h + h*S = 0 ↔ h = 1/(1-S) := by
  have := Field.mul_inv_cancel hs
  simp only [Field.div_eq_mul_inv]
  grind

theorem core_logit_cournot (S outside h : R) (ho : outside ≠ 0) :
    outside*(h-1) - S = 0 ↔ h = 1 + S/outside := by
  have := Field.mul_inv_cancel ho
  simp only [Field.div_eq_mul_inv]
  grind

/-- CES shares are expenditure shares and L is the Lerner margin. -/
theorem core_ces_bertrand (S γ L : R) (he : γ - (γ-1)*S ≠ 0) :
    1 - γ*L + (γ-1)*L*S = 0 ↔ L = 1/(γ - (γ-1)*S) := by
  have := Field.mul_inv_cancel he
  simp only [Field.div_eq_mul_inv]
  grind

theorem core_ces_cournot (S γ H L : R) (hg : γ ≠ 0) (hh : γ*H ≠ 0) :
    H*(γ*L - 1) - (γ-1)*S = 0 ↔ L = 1/γ + (γ-1)/(γ*H)*S := by
  have := Field.mul_inv_cancel hg
  have := Field.mul_inv_cancel hh
  simp only [Field.div_eq_mul_inv]
  grind

/-- The quantity-setting Logit markup exceeds its price-setting counterpart
exactly when there is positive inside share outside this core firm. -/
theorem core_logit_order [LE R] [LT R] [LawfulOrderLT R] [IsLinearOrder R] [OrderedRing R]
    (S outside : R) (hs : 0 < S) (ho : 0 < outside) (hr : S < 1) :
    1 / (1 - S) < 1 + S / outside ↔ outside < 1 - S := by
  have hp : 0 < 1 - S := by grind
  have hi := Field.mul_inv_cancel (show outside ≠ 0 by grind)
  rw [Field.div_eq_mul_inv, Field.div_eq_mul_inv,
    Field.IsOrdered.mul_inv_lt_iff_lt_mul _ _ hp,
    ← Field.IsOrdered.mul_lt_mul_iff_of_pos_right ho,
    show (1 + S*outside⁻¹)*(1-S)*outside = 1*outside + (S*(1-S)-S*outside) by grind,
    ← Field.IsOrdered.mul_lt_mul_iff_of_pos_left hs (a := outside)]
  grind

end Ioverse
