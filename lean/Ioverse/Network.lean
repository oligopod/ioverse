import Ioverse.Pricing

/-! Network accounting for one direction of change. Lists enumerate products
or contracts once, with separate indices for parallel contracts. -/
namespace Ioverse
open Lean.Grind
variable {I E R : Type} [Field R]

/-- Units shipped on a contract equal units per buyer output times output.
The last term is the exact remainder along the affine tangent path. -/
theorem shipment_deviation (h q dh dq t : R) :
    (h + t * dh) * (q + t * dq) - h * q =
      t * (dh * q + h * dq) + t * t * (dh * dq) := by
  grind

/-- Excess output after final sales and intermediate deliveries. -/
def networkBalance (js : List I) (H : I → I → R) (q y : I → R) (i : I) :=
  q i - y i - mv js H q i

/-- The linear coefficient vanishes exactly when (I-H)dq = dy + dH q.
This expansion uses no inverse or acyclicity assumption. -/
theorem network_balance_deviation (js : List I) (H dH : I → I → R)
    (q dq y dy : I → R) (i : I) (t : R) :
    networkBalance js (fun a b => H a b + t * dH a b)
      (fun j => q j + t * dq j) (fun j => y j + t * dy j) i -
      networkBalance js H q y i =
    t * (dq i - mv js H dq i - (dy i + mv js dH q i)) -
      t * t * mv js dH dq i := by
  have change :
      mv js (fun a b => H a b + t * dH a b) (fun j => q j + t * dq j) i -
        mv js H q i =
      t * (mv js dH q i + mv js H dq i) + t * t * mv js dH dq i := by
    unfold mv
    rw [← total_sub, ← total_add, ← total_scale, ← total_scale, ← total_add]
    apply total_congr
    intro j _
    exact shipment_deviation _ _ _ _ _
  unfold networkBalance
  grind

/-- Portfolio objective. Unit expenditure includes all input purchases,
so only the supplier receives an additional invoice term. -/
def networkProfit (nodes : List I) (edges : List E) (seller : E → I)
    (a p y c q : I → R) (w x : E → R) :=
  profit nodes a p y - profit nodes a c q + profit edges (fun e => a (seller e)) w x

/-- Ownership-weighted directional incentive. Gross factors are fixed.
Shared quotes may change on several edges in this direction. -/
def networkGradient (nodes : List I) (edges : List E) (seller buyer : E → I)
    (a p dp y dy c dq : I → R) (w dw x dx gross : E → R) :=
  total nodes (fun i => a i * (p i * dy i + y i * dp i - c i * dq i)) +
  total edges (fun e => a (seller e) * (w e * dx e + x e * dw e) -
    a (buyer e) * (x e * (gross e * dw e)))

/-- Each contract's cost enters the portfolio once at its buyer's weight. -/
theorem buyer_weight [DecidableEq I] (nodes : List I) (a : I → R)
    (j : I) (unique : nodes.Nodup) (mem : j ∈ nodes) (v : R) :
    total nodes (fun i => a i * (if i = j then v else 0)) = a j * v := by
  induction nodes with
  | nil => simp at mem
  | cons i rest ih =>
    obtain ⟨fresh, tail⟩ := List.nodup_cons.mp unique
    rw [total_cons]
    by_cases h : i = j
    · subst i
      have zero : total rest (fun k => a k * (if k = j then v else 0)) = 0 := by
        refine Eq.trans ?_ (total_zero rest)
        apply total_congr
        intro k hk
        have ne : k ≠ j := by grind
        rw [if_neg ne]
        grind
      rw [if_pos rfl, zero]
      grind
    · rw [if_neg h, ih tail (by grind)]
      grind

/-- Assume the individual sourcing envelopes q_j dc_j =
sum_{buyer(e)=j} x_e gross_e dw_e. The resulting first-order coefficient
is the network gradient, with the quadratic remainder retained. -/
theorem network_profit_deviation [DecidableEq I] (nodes : List I) (edges : List E)
    (seller buyer : E → I) (a p dp y dy c dc q dq : I → R)
    (w dw x dx gross : E → R) (t : R)
    (unique : nodes.Nodup) (buyers : ∀ e ∈ edges, buyer e ∈ nodes)
    (envelope : ∀ i ∈ nodes, q i * dc i =
      total edges (fun e => if i = buyer e then x e * (gross e * dw e) else 0)) :
    networkProfit nodes edges seller a
      (fun i => p i + t * dp i) (fun i => y i + t * dy i)
      (fun i => c i + t * dc i) (fun i => q i + t * dq i)
      (fun e => w e + t * dw e) (fun e => x e + t * dx e) -
        networkProfit nodes edges seller a p y c q w x =
    t * networkGradient nodes edges seller buyer a p dp y dy c dq w dw x dx gross +
      t * t * networkProfit nodes edges seller a dp dy dc dq dw dx := by
  have purchases : profit nodes a dc q =
      total edges (fun e => a (buyer e) * (x e * (gross e * dw e))) := by
    unfold profit
    calc
      _ = total nodes (fun i => total edges (fun e =>
          a i * (if i = buyer e then x e * (gross e * dw e) else 0))) := by
        apply total_congr
        intro i hi
        rw [total_scale, ← envelope i hi]
        grind
      _ = _ := by
        rw [total_swap]
        apply total_congr
        intro e he
        exact buyer_weight nodes a (buyer e) unique (buyers e he) _
  have prod :
      total nodes (fun i => a i * (p i * dy i + y i * dp i - c i * dq i)) =
      profit nodes a dp y + profit nodes a p dy - profit nodes a c dq := by
    unfold profit
    rw [← total_add, ← total_sub]
    apply total_congr
    intro i _
    grind
  have sales :
      total edges (fun e => a (seller e) * (w e * dx e + x e * dw e)) =
      profit edges (fun e => a (seller e)) dw x +
      profit edges (fun e => a (seller e)) w dx := by
    unfold profit
    rw [← total_add]
    apply total_congr
    intro e _
    grind
  unfold networkGradient networkProfit
  rw [prod, total_sub, sales, ← purchases]
  have rev := bertrand_deviation nodes a p y dp dy t
  have cost := bertrand_deviation nodes a c q dc dq t
  have invoices := bertrand_deviation edges (fun e => a (seller e)) w x dw dx t
  grind

/-- Evaluate downstream quantities first. The rank guard makes recursion
total even for an invalid order. The theorem below rules out dropped links. -/
def dagOutput (js : List I) (rank : I → Nat) (H : I → I → R) (y : I → R)
    (i : I) : R :=
  y i + total js (fun j => if _h : rank j < rank i then
    H i j * dagOutput js rank H y j else 0)
termination_by rank i

/-- Recursive output is the unique solution of the simultaneous balance
equations when every nonzero coefficient points to a lower rank. -/
theorem dag_clearing_iff (js : List I) (rank : I → Nat) (H : I → I → R)
    (y q : I → R) (order : ∀ i j, j ∈ js → H i j ≠ 0 → rank j < rank i) :
    (∀ i, networkBalance js H q y i = 0) ↔ q = dagOutput js rank H y := by
  have clears (i : I) :
      dagOutput js rank H y i = y i + mv js H (dagOutput js rank H y) i := by
    rw [dagOutput]
    congr 1
    unfold mv
    apply total_congr
    intro j hj
    split
    · rfl
    · have : H i j = 0 := by grind
      grind
  constructor
  · intro eq
    funext i
    induction hr : rank i using Nat.strongRecOn generalizing i with
    | ind n ih =>
      have same : mv js H q i = mv js H (dagOutput js rank H y) i := by
        apply total_congr
        intro j hj
        by_cases zero : H i j = 0
        · grind
        · rw [ih (rank j) (hr ▸ order i j hj zero) j rfl]
      have bal := eq i
      unfold networkBalance at bal
      rw [clears i, ← same]
      grind
  · rintro rfl i
    unfold networkBalance
    rw [clears i]
    grind

/-- The same recursive algorithm propagates the tangent using dy + dH q
as final demand. Only the baseline H needs to respect the ordering. -/
theorem dag_tangent_iff (js : List I) (rank : I → Nat) (H dH : I → I → R)
    (q dq dy : I → R) (order : ∀ i j, j ∈ js → H i j ≠ 0 → rank j < rank i) :
    (∀ i, dq i - mv js H dq i = dy i + mv js dH q i) ↔
      dq = dagOutput js rank H (fun i => dy i + mv js dH q i) := by
  rw [← dag_clearing_iff js rank H _ _ order]
  unfold networkBalance
  constructor <;> intro h i <;> specialize h i <;> grind

end Ioverse
