import Ioverse.Optimality

/-! Competitive CES supply in logs. x is the buyer price relative to the
aggregate index h, q the quantity relative to baseline. ρ is inverse supply
elasticity (zero for flat supply), g the cost plus tariff shift, a quality. -/
namespace Ioverse
open Lean.Grind Std
variable {I R : Type} [Field R] [LE R] [LT R] [LawfulOrderLT R]
    [IsLinearOrder R] [OrderedRing R]

/-- None represents an unlimited source. A finite limit is the tighter
of a quota and physical capacity, in log deviations from baseline. -/
def armSource (s d a g ρ : R) (cap : Option R) (h x q : R) : Prop :=
  q = a + d*h - s*x ∧ g + ρ*q ≤ h+x ∧
  (∀ k, cap = some k → q ≤ k) ∧ (g + ρ*q = h+x ∨ cap = some q)

/-- The solver takes the larger of the free price and the price that
rations demand. Both branches are characterized here without division. -/
theorem arm_price_rule (s d a g ρ k h x q free ration : R)
    (hs : 0 < s) (hr : 0 ≤ ρ)
    (hf : (1+ρ*s)*free = g - h + ρ*(a+d*h))
    (hk : s*ration = a + d*h - k) :
    armSource s d a g ρ (some k) h x q ↔
    q = a + d*h - s*x ∧ (x = free ∧ ration ≤ x ∨ x = ration ∧ free ≤ x) := by
  have hp : 0 < 1+ρ*s := by
    have := OrderedRing.mul_nonneg hr (Preorder.le_of_lt hs)
    grind
  have order (t u v : R) (ht : 0 < t) : t*u ≤ t*v ↔ u ≤ v := by
    constructor
    · intro hle
      apply Classical.byContradiction
      intro bad
      have := OrderedRing.mul_lt_mul_of_pos_left (show v < u by grind) ht
      grind
    · intro hle
      exact OrderedRing.mul_le_mul_of_nonneg_left hle (Preorder.le_of_lt ht)
  have := order s ration x hs
  have := order s x ration hs
  have := order (1+ρ*s) free x hp
  have := order (1+ρ*s) x free hp
  simp only [armSource, Option.some.injEq]
  by_cases dem : q = a + d*h - s*x
  · subst q
    grind
  · grind

theorem arm_free_price (s d a g ρ h x q : R) :
    armSource s d a g ρ none h x q ↔
    q = a + d*h - s*x ∧ (1+ρ*s)*x = g - h + ρ*(a+d*h) := by
  simp [armSource]
  grind

/-- A higher log index weakly lowers each relative price. Equality
requires fixed demand and a binding quantity limit at both indices. -/
theorem arm_relative_price {s d a g ρ h H x y q v : R} {cap : Option R}
    (hs : 0 < s) (hd : d ≤ 0) (hr : 0 ≤ ρ)
    (lo : armSource s d a g ρ cap h x q)
    (hi : armSource s d a g ρ cap H y v) (rise : h ≤ H) :
    y ≤ x ∧ (h < H → (d < 0 ∨ cap ≠ some q ∨ cap ≠ some v) → y < x) := by
  obtain ⟨lq, lp, lk, _⟩ := lo
  obtain ⟨hq, _, _, bind⟩ := hi
  have down := OrderedRing.mul_nonneg (show 0 ≤ -d by grind) (show 0 ≤ H-h by grind)
  have key (le : x ≤ y) (strict : h < H ∨ x < y) : q = v ∧ cap = some v := by
    have := OrderedRing.mul_le_mul_of_nonneg_left le (Preorder.le_of_lt hs)
    have vq : v ≤ q := by grind
    have := OrderedRing.mul_le_mul_of_nonneg_left vq hr
    have atCap : cap = some v := by grind
    have := lk v atCap
    grind
  constructor
  · apply Classical.byContradiction
    intro bad
    have lt : x < y := by grind
    have := key (Preorder.le_of_lt lt) (.inr lt)
    have := OrderedRing.mul_lt_mul_of_pos_left lt hs
    grind
  · intro lt slack
    apply Classical.byContradiction
    intro bad
    have := key (show x ≤ y by grind) (.inl lt)
    have := OrderedRing.mul_le_mul_of_nonneg_left (show x ≤ y by grind) (Preorder.le_of_lt hs)
    have := OrderedRing.mul_lt_mul_of_pos_left lt (show 0 < -d by grind)
    grind

/-- Strictness in one summand is enough, including at a kink. -/
theorem arm_sum_strict (is : List I) (f g : I → R)
    (weak : ∀ i ∈ is, f i ≤ g i) (strict : ∃ i ∈ is, f i < g i) :
    total is f < total is g := by
  induction is with
  | nil => simp at strict
  | cons i rest ih =>
    have w := weak i (by simp)
    have tail : ∀ j ∈ rest, f j ≤ g j := fun j hj => weak j (by simp [hj])
    simp only [total_cons]
    obtain ⟨j, hj, lt⟩ := strict
    cases List.mem_cons.mp hj with
    | inl eq => have := sum_upper_bound rest f g tail; grind
    | inr mem => have := ih tail ⟨j, mem, lt⟩; grind

/-- φ i is the strictly increasing expenditure contribution in relative
log prices. Use w exp((1-s)x) for s<1, its negative for s>1, w x for s=1.
At fixed demand require some source below its limit at the solution. -/
structure ArmMarket (I R : Type) [Field R] [LE R] [LT R] where
  sources : List I
  s : R
  d : R
  a : I → R
  g : I → R
  ρ : I → R
  cap : I → Option R
  φ : I → R → R
  target : R
  positive : 0 < s
  demand : d ≤ 0
  cost : ∀ i ∈ sources, 0 ≤ ρ i
  increasing : ∀ i ∈ sources, ∀ x y, x < y → φ i x < φ i y

def ArmMarket.clears (m : ArmMarket I R) (h : R) (x q : I → R) : Prop :=
  (∀ i ∈ m.sources, armSource m.s m.d (m.a i) (m.g i) (m.ρ i) (m.cap i) h (x i) (q i)) ∧
  total m.sources (fun i => m.φ i (x i)) = m.target

def ArmMarket.regular (m : ArmMarket I R) (q : I → R) : Prop :=
  ∃ i ∈ m.sources, m.d < 0 ∨ m.cap i ≠ some (q i)

theorem arm_index_order {m : ArmMarket I R} {h H : R} {x y q v : I → R}
    (lo : m.clears h x q) (hi : m.clears H y v) (reg : m.regular q ∨ m.regular v) : H ≤ h := by
  apply Classical.byContradiction
  intro bad
  have lt : h < H := by grind
  have rel (i : I) (mem : i ∈ m.sources) :=
    arm_relative_price m.positive m.demand (m.cost i mem) (lo.1 i mem) (hi.1 i mem)
      (Preorder.le_of_lt lt)
  have gap : total m.sources (fun i => m.φ i (y i)) < total m.sources (fun i => m.φ i (x i)) := by
    apply arm_sum_strict
    · intro i mem
      have := (rel i mem).1
      by_cases eq : y i = x i
      · grind
      exact Preorder.le_of_lt (m.increasing i mem _ _ (by grind))
    · have witness : ∃ i ∈ m.sources, m.d < 0 ∨ m.cap i ≠ some (q i) ∨ m.cap i ≠ some (v i) := by
        cases reg with
        | inl r => obtain ⟨i, mem, slack⟩ := r; exact ⟨i, mem, by grind⟩
        | inr r => obtain ⟨i, mem, slack⟩ := r; exact ⟨i, mem, by grind⟩
      obtain ⟨i, mem, slack⟩ := witness
      exact ⟨i, mem, m.increasing i mem _ _ ((rel i mem).2 lt slack)⟩
  rw [lo.2, hi.2] at gap
  grind

/-- Two solutions on the same primitives agree, even when the sources
are grouped differently for purposes of paying out producer surplus. -/
theorem arm_unique {m : ArmMarket I R} {h H : R} {x y q v : I → R}
    (lo : m.clears h x q) (hi : m.clears H y v) (r : m.regular q) :
    h = H ∧ ∀ i ∈ m.sources, h + x i = H + y i ∧ q i = v i := by
  have a := arm_index_order lo hi (.inl r)
  have b := arm_index_order hi lo (.inr r)
  refine ⟨by grind, fun i mem => ?_⟩
  have l := lo.1 i mem
  have u := hi.1 i mem
  have := (arm_relative_price m.positive m.demand (m.cost i mem) l u b).1
  have := (arm_relative_price m.positive m.demand (m.cost i mem) u l a).1
  have := l.1
  have := u.1
  grind

/-- If every quantity is capped and aggregate demand is fixed, raising
the entire price vector preserves equilibrium. -/
theorem arm_plateau {m : ArmMarket I R} {h H : R} {x q : I → R}
    (base : m.clears h x q) (fixed : m.d = 0)
    (bind : ∀ i ∈ m.sources, m.cap i = some (q i)) (up : h ≤ H) :
    m.clears H x q := by
  refine ⟨fun i hi => ?_, base.2⟩
  obtain ⟨dem, price, limit, _⟩ := base.1 i hi
  exact ⟨by grind, by grind, limit, .inr (bind i hi)⟩

/-- At fixed producer prices, convex variable cost and complementary
slackness suffice for any merged portfolio to prefer its current outputs
to any feasible joint deviation. There are no joint production constraints. -/
theorem arm_portfolio (owned : List I) (p mc q y cost alt : I → R)
    (support : ∀ i ∈ owned, cost i + mc i * (y i - q i) ≤ alt i)
    (rent : ∀ i ∈ owned, mc i ≤ p i)
    (feasible : ∀ i ∈ owned, mc i = p i ∨ y i ≤ q i) :
    total owned (fun i => p i * y i - alt i) ≤
    total owned (fun i => p i * q i - cost i) := by
  apply sum_upper_bound
  intro i mem
  have := support i mem
  cases feasible i mem with
  | inl eq => rw [eq] at this; grind
  | inr bound =>
    have := OrderedRing.mul_nonneg (show 0 ≤ p i - mc i by have := rent i mem; grind)
      (show 0 ≤ q i - y i by grind)
    grind

/-- A is integration from zero to q. Take integration by parts with
the identity function and scalar linearity as inputs. dm is the slope
of inverse supply away from zero, with t*dm(t) extended by zero there. Extend
both functions by zero on the negative half-line. -/
theorem arm_surplus (q p ρ : R) (mc dm : R → R) (A : (R → R) → R)
    (nonneg : 0 ≤ ρ)
    (elasticity : ∀ t, t * dm t = ρ * mc t)
    (parts : q * mc q = A mc + A (fun t => t * dm t))
    (scale : A (fun t => ρ * mc t) = ρ * A mc) :
    p*q - A mc = (p - mc q)*q + mc q*q*ρ / (1+ρ) := by
  rw [funext elasticity, scale] at parts
  have := Field.mul_inv_cancel (show 1+ρ ≠ 0 by grind)
  simp only [Field.div_eq_mul_inv]
  grind

theorem arm_unconstrained_surplus (p q cost e ρ : R)
    (inverse : e*ρ = 1) (pos : 0 < e)
    (surplus : p*q - cost = (p-p)*q + p*q*ρ / (1+ρ)) :
    p*q - cost = p*q / (1+e) := by
  have := Field.mul_inv_cancel (show 1+e ≠ 0 by grind)
  have := Field.mul_inv_cancel (show 1+ρ ≠ 0 by grind)
  simp only [Field.div_eq_mul_inv] at surplus ⊢
  grind

end Ioverse
