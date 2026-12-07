# Phase 6 in Depth: Deriving Code from the Invariant

> In Phase 6 the loop is **calculated**, not written. You choose an invariant by weakening the postcondition. The guard falls out of the termination obligation, the initialisation out of the empty-range identities, and the body out of weakest-precondition calculation. Wherever the calculation splits into cases, a decision table proves the cases are complete. Every line of the final loop has a derivation, so none of it is guessed.

---

## 0. Inputs and outputs of Phase 6

| Input | Source |
|---|---|
| Postcondition $Post$, precondition $Pre$ | Phase 1 ([The 10-Phase Planning Method](01-planning-method.md) §2) |
| Key lemma and its hypothesis | Phase 4 ([Phase 4 in Depth: Finding the Key Insight, Writing the Lemma, Building the Model](03-key-insight-and-modelling.md)) |
| State inventory | Phase 5 |

| Output | Used by |
|---|---|
| Invariant table (all parts, guard, variant) | Phase 9 proof (transcribed directly) |
| Derived initialisation, guard, body, and post-loop statements | Phase 7 pseudocode |
| Branch decision table with a proof obligation per rule | Phase 8 tests (one test per rule) |
| Variant table ($\Delta V$ per branch) | Termination proof |

---

## 1. The derivation pipeline

| Step | Derive | From | Equation to satisfy |
|---|---|---|---|
| 1 | Formal $Post$ | Spec | Quantified statement ([Logic and Truth Tables](../02-logic-and-decisions/01-logic-and-truth-tables.md) §7.2) |
| 2 | Invariant $I$ | $Post$ by a weakening technique (§3) | $I \wedge G \Rightarrow Post$ for some simple $G$ |
| 3 | Guard $B$ | $B \equiv \neg G$ | $I \wedge \neg B \Rightarrow Post$ |
| 4 | Initialisation | Empty-range identities (§5) | $\{Pre\}\ \text{init}\ \{I\}$ |
| 5 | Variant $V$ | Size of the unprocessed part | $I \wedge B \Rightarrow V > 0$ |
| 6 | Progress step | Shrink $V$ | $V_{\text{after}} < V_{\text{before}}$ |
| 7 | Restoring statements | wp calculation (§7) | $I \wedge B \Rightarrow \mathrm{wp}(S, I)$ |
| 8 | Branches (if needed) | Where wp fails, split cases (§8) | IF rule + decision-table completeness |
| 9 | Post-loop statements | Gap between $I \wedge \neg B$ and $Post$ | $\{I \wedge \neg B\}\ \text{finish}\ \{Post\}$ |

**The four obligations this pipeline discharges:**

$$\underbrace{\{Pre\}\,\text{init}\,\{I\}}_{\text{initialisation}} \qquad \underbrace{\{I \wedge B\}\,S\,\{I\}}_{\text{maintenance}} \qquad \underbrace{I \wedge \neg B \Rightarrow Post}_{\text{correctness at exit}} \qquad \underbrace{I \wedge B \Rightarrow V > 0,\;\; \{I \wedge B \wedge V = v\}\,S\,\{V < v\}}_{\text{termination}}$$

---

## 2. Step 1: make the postcondition fully formal

You can't derive anything from a postcondition written in words. Rewrite it with explicit quantifiers and ranges.

| Words | Formal $Post$ |
|---|---|
| "$s$ is the sum of the array" | $s = \sum_{k=1}^{n} A[k]$ |
| "$m$ is the best subarray sum" | $m = \max_{1 \le p \le q \le n} S(p,q)$, where $S(p,q) = \sum_{t=p}^{q} A[t]$ |
| "$A$ is 3-way partitioned around $p$" | $\exists\, a, b : \forall k \in [1,a) : A[k] < p \;\wedge\; \forall k \in [a,b) : A[k] = p \;\wedge\; \forall k \in [b,n] : A[k] > p$, and $A$ is a permutation of $A_0$ |
| "$r$ is the last position with $A[r] \le x$" | $0 \le r \le n \;\wedge\; A[r] \le x < A[r+1]$ (with sentinels $A[0] = -\infty$, $A[n+1] = +\infty$) |

**Check:** every free variable in $Post$ is either an input or an output; every range has explicit bounds.

---

## 3. Step 2: finding the invariant

An invariant is a **weakened postcondition**: true at the start (trivially), true after every iteration, and equal to $Post$ when the loop stops.

### 3.1 The six techniques

| # | Technique | From $Post$… | …to $I$ | Guard $B$ |
|---|---|---|---|---|
| T1 | **Replace a constant by a variable** | $s = \sum_{k=1}^{n} A[k]$ | $s = \sum_{k=1}^{i-1} A[k] \;\wedge\; 1 \le i \le n+1$ | $i \le n$ |
| T2 | **Delete a conjunct** | $P \wedge Q$ | $P$ | $\neg Q$ |
| T3 | **Accumulator / tail form** | $r = F(x_0)$ | $r \oplus F(x) = F(x_0)$ (what's done ⊕ what remains = total) | $x \ne$ base |
| T4 | **Regions (partition)** | Array partitioned into classes | Array = processed regions + **one unknown region** | unknown $\ne \emptyset$ |
| T5 | **Bracket** | $A[r] \le x < A[r+1]$ | $A[lo] \le x < A[hi] \;\wedge\; lo < hi$ | $hi - lo > 1$ |
| T6 | **Strengthen** (add an auxiliary variable) | When the body can't restore $I$ cheaply | $I \wedge J$, where $J$ defines the auxiliary | unchanged |

### 3.2 Choosing between them

| Shape of $Post$ | First technique to try |
|---|---|
| Aggregate over a range $[1..n]$ (sum, max, count, all, exists) | T1 |
| Conjunction of a "shape" property and a "finished" property | T2 |
| Recursive definition $F(x) = g(F(\text{smaller } x))$ | T3 |
| Rearrangement of an array into classes | T4 |
| "Find the boundary / position" in ordered data | T5 |
| T1 works, but the maintenance calculation costs more than $O(1)$ per step | T6 |

### 3.3 Mandatory conjuncts

| Always include | Why |
|---|---|
| **Range of every index**: $1 \le i \le n+1$ | Array accesses in the body must be in bounds; the exit proof needs $i = n+1$ |
| **The Phase 4 lemma's hypothesis** (sortedness, stack monotonicity) | The body uses the lemma; the lemma needs its hypothesis to hold |
| **Frame / permutation condition** for in-place algorithms: $\mathrm{perm}(A, A_0)$ | Swaps must not lose or invent elements |
| **Conservation equation** for regions (§10.2) | Catches off-by-one boundary errors |

### 3.4 Invariant quality test table

| Test | Equation | If it fails |
|---|---|---|
| Establishable | $Pre \Rightarrow \mathrm{wp}(\text{init}, I)$ for a cheap init | Weaken $I$ |
| Strong enough | $I \wedge \neg B \Rightarrow Post$ | Strengthen $I$ |
| Maintainable | $I \wedge B \Rightarrow \mathrm{wp}(S, I)$ for a cheap $S$ | Strengthen $I$ (T6) to carry what $S$ needs |
| Bounded | $I \wedge B \Rightarrow V > 0$ | Add index-range conjuncts |

The tension: **strong enough** pulls $I$ towards $Post$, while **establishable** pulls it towards $true$. T6 is how you resolve **maintainable** failures without losing either.

---

## 4. Step 3: the guard

Pick the simplest $G$ such that $I \wedge G \Rightarrow Post$. Then

$$B \equiv \neg G$$

| Invariant (T1 form) | $G$ | $B$ (exact) | $B$ (robust) |
|---|---|---|---|
| $s = \sum_{k<i} A[k] \wedge 1 \le i \le n+1$ | $i = n+1$ | $i \ne n+1$ | $i \le n$ |

**Robust guard rule:** prefer $i \le n$ to $i \ne n+1$. Under $I$ they're equivalent ($i \le n+1$ is part of $I$), but $i \le n$ still terminates if a later edit breaks the step size.

---

## 5. Step 4: initialisation via empty ranges

Choose initial values that make every range in $I$ **empty**, then use these identities:

| Quantity over $\emptyset$ | Value | Initialise as |
|---|---|---|
| $\sum$ | $0$ | $s \leftarrow 0$ |
| $\prod$ | $1$ | $p \leftarrow 1$ |
| $\max$ | $-\infty$ | $m \leftarrow -\infty$ (or start the range at 1 element; §6) |
| $\min$ | $+\infty$ | $m \leftarrow +\infty$ |
| count | $0$ | $c \leftarrow 0$ |
| $\forall$ | true | nothing to do |
| $\exists$ | false | $\text{found} \leftarrow \text{false}$ |
| $\bigcup$ | $\emptyset$ | $L \leftarrow \emptyset$ |
| Concatenation | empty sequence | $L \leftarrow [\,]$ |

These are the **identity elements** of the aggregation's monoid ([Algebra and Analysis](../03-mathematics/03-algebra-and-analysis.md) §7). An aggregation without an identity (for example, max over a type with no $-\infty$) forces a **non-empty** initial range. That means a precondition such as $n \ge 1$, and therefore a guard clause before the loop.

**Check:** $\mathrm{wp}(\text{init}, I)$ must be implied by $Pre$. Substitute the initial values into $I$ and simplify to $true$ (or to a conjunct of $Pre$).

---

## 6. Step 5: the variant

| Invariant technique | Natural variant $V$ |
|---|---|
| T1 (index $i$ to $n$) | $n + 1 - i$ |
| T4 (regions) | Size of the unknown region |
| T5 (bracket) | $hi - lo$ |
| Two pointers $l \le r$ | $2(n+1) - l - r$ (each pointer only moves forward) |
| Worklist / queue | Unvisited count, or a lexicographic pair (unvisited, queue length) |

**Obligations:**

$$I \wedge B \Rightarrow V \ge 1, \qquad \forall \text{ branches } b : \Delta V_b \le -1$$

$$\#\text{iterations} \le V_0$$

---

## 7. Step 6–7: deriving the body with weakest preconditions

### 7.1 wp rules

| Statement | $\mathrm{wp}(S, Q)$ |
|---|---|
| `skip` | $Q$ |
| $x \leftarrow E$ | $Q[x := E]$ |
| $x, y \leftarrow E, F$ (simultaneous) | $Q[x, y := E, F]$ |
| $S_1;\ S_2$ | $\mathrm{wp}(S_1, \mathrm{wp}(S_2, Q))$ |
| $A[i] \leftarrow E$ | $Q[A := A(i : E)]$, where $A(i:E)[k] = E$ if $k = i$, else $A[k]$ |
| swap $A[i], A[j]$ | $Q[A := A(i : A[j],\ j : A[i])]$ |
| **if** $B$ **then** $S_1$ **else** $S_2$ | $(B \Rightarrow \mathrm{wp}(S_1,Q)) \wedge (\neg B \Rightarrow \mathrm{wp}(S_2,Q))$ |
| Guarded IF: $B_1 \to S_1 \,[\,]\, \cdots \,[\,]\, B_k \to S_k$ | $(B_1 \vee \cdots \vee B_k) \;\wedge\; \bigwedge_{j} (B_j \Rightarrow \mathrm{wp}(S_j, Q))$ |

### 7.2 The "progress, then restore" method

| Step | Action | Equation |
|---|---|---|
| a | Choose the **progress** statement $P_r$ that decreases $V$ (e.g. $i \leftarrow i+1$) | $\Delta V \le -1$ |
| b | Compute what must hold **before** the progress step | $Q_1 = \mathrm{wp}(P_r, I)$ |
| c | Compute the **gap**: what $Q_1$ requires that $I \wedge B$ doesn't give | gap $= Q_1$ minus the facts implied by $I \wedge B$ |
| d | Choose restoring statements $R$ that close the gap | $I \wedge B \Rightarrow \mathrm{wp}(R, Q_1)$ |
| e | The body is $R;\ P_r$ | $\{I \wedge B\}\ R; P_r\ \{I\}$ ✓ |

### 7.3 Worked derivation 1: array sum (T1)

| Item | Value |
|---|---|
| $Post$ | $s = \sum_{k=1}^{n} A[k]$ |
| $I$ | $s = \sum_{k=1}^{i-1} A[k] \;\wedge\; 1 \le i \le n+1$ |
| $B$ | $i \le n$ |
| Init | $i \leftarrow 1;\ s \leftarrow 0$ (empty sum) |
| $V$ | $n + 1 - i$ |

**Progress:** $i \leftarrow i + 1$.

$$Q_1 = \mathrm{wp}(i \leftarrow i+1,\ I) = \Big(s = \sum_{k=1}^{i} A[k]\Big) \wedge 1 \le i+1 \le n+1$$

**Gap:** $I$ gives $s = \sum_{k=1}^{i-1} A[k]$, but $Q_1$ needs one more term, $A[i]$.

**Restore:** $s \leftarrow s + A[i]$:

$$\mathrm{wp}(s \leftarrow s + A[i],\ Q_1) = \Big(s + A[i] = \sum_{k=1}^{i} A[k]\Big) \wedge \ldots \iff s = \sum_{k=1}^{i-1} A[k] \;\; \text{✓ (given by } I\text{)}$$

The range conjunct $i + 1 \le n + 1$ follows from $B$ ($i \le n$) ✓.

**Body:** $s \leftarrow s + A[i];\ i \leftarrow i + 1$.

### 7.4 Worked derivation 2: maximum subarray (T1 fails, then T6 strengthening)

| Item | Value |
|---|---|
| $Pre$ | $n \ge 1$ |
| $Post$ | $m = \max_{1 \le p \le q \le n} S(p,q)$ |
| $I_1$ (T1) | $m = \max_{1 \le p \le q \le i-1} S(p,q) \;\wedge\; 2 \le i \le n+1$ |
| $B$ | $i \le n$ |
| $V$ | $n + 1 - i$ |

**Progress:** $i \leftarrow i+1$, so $Q_1 = \mathrm{wp}(i \leftarrow i + 1, I_1)$:

$$Q_1:\; m = \max_{1 \le p \le q \le i} S(p,q) = \max\Big(\underbrace{\max_{q \le i-1} S(p,q)}_{\text{old } m},\; \underbrace{\max_{1 \le p \le i} S(p, i)}_{\text{new: subarrays ending at } i}\Big)$$

**Gap:** the second term. Computing it directly costs $O(i)$, which would make the loop $O(n^2)$. **Maintainability fails, so strengthen (T6).** Introduce

$$J:\; e = \max_{1 \le p \le i-1} S(p, i-1) \qquad \text{(best sum ending exactly at } i-1\text{)}$$

and use $I = I_1 \wedge J$. The new term then follows from $J$ by splitting off $p = i$ and using the distributivity of $+$ over $\max$ (the $(\max, +)$ semiring, [Algebra and Analysis](../03-mathematics/03-algebra-and-analysis.md) §8):

$$\max_{1 \le p \le i} S(p,i) = \max\Big(S(i,i),\ \max_{1 \le p \le i-1} \big(S(p, i-1) + A[i]\big)\Big) = \max\big(A[i],\ e + A[i]\big)$$

**Restoring statements** (computing $J[i := i+1]$ first, then $I_1[i := i+1]$):

$$e \leftarrow \max(A[i],\ e + A[i]); \qquad m \leftarrow \max(m, e)$$

**Init** (non-empty range, because $\max$ over $\emptyset$ would need $-\infty$): $i \leftarrow 2$, $e \leftarrow A[1]$, $m \leftarrow A[1]$. Substituting into $I$: $m = \max_{1 \le p \le q \le 1} S = A[1]$ ✓ and $e = S(1,1) = A[1]$ ✓.

**Exit:** $i = n+1$, so $I_1$ becomes $Post$ ✓.

| Derived loop | Statement | Origin |
|---|---|---|
| Init | $e \leftarrow A[1];\ m \leftarrow A[1];\ i \leftarrow 2$ | Non-empty range identity |
| Guard | $i \le n$ | $\neg(i = n+1)$ |
| Restore $J$ | $e \leftarrow \max(A[i], e + A[i])$ | Semiring split |
| Restore $I_1$ | $m \leftarrow \max(m, e)$ | Gap closure |
| Progress | $i \leftarrow i + 1$ | Variant |
| Cost | $\Theta(n)$ time, $O(1)$ space | — |

---

## 8. Step 8: branches, derived and proven complete with decision tables

### 8.1 When branches appear

Branches appear when **no single restoring statement** satisfies $I \wedge B \Rightarrow \mathrm{wp}(R, Q_1)$ for every state. Then $\mathrm{wp}(R, Q_1)$ holds only under some condition $C$. The procedure is:

| Step | Action |
|---|---|
| 1 | Try a candidate $R_1$; compute $\mathrm{wp}(R_1, Q_1)$ |
| 2 | Find the condition $C_1$ under which $I \wedge B \wedge C_1 \Rightarrow \mathrm{wp}(R_1, Q_1)$. That condition is the first **guard** |
| 3 | For the remaining states ($\neg C_1$), find $R_2$ and $C_2$; repeat |
| 4 | Stop when the guards cover all states: $I \wedge B \Rightarrow C_1 \vee \cdots \vee C_k$ |

### 8.2 The guarded-IF rule is a decision table

$$\mathrm{wp}(\textbf{if } C_1 \to R_1 \,[\,]\, \cdots \,[\,]\, C_k \to R_k \textbf{ fi},\ Q) = \underbrace{(C_1 \vee \cdots \vee C_k)}_{\text{completeness}} \;\wedge\; \underbrace{\bigwedge_j (C_j \Rightarrow \mathrm{wp}(R_j, Q))}_{\text{each rule correct}}$$

| Guarded-command concept | Decision-table concept ([Decision Tables](../02-logic-and-decisions/02-decision-tables.md)) |
|---|---|
| Guard $C_j$ | Rule $r_j$ (its condition entries) |
| Statement $R_j$ | Rule's action |
| $C_1 \vee \cdots \vee C_k \equiv true$ (under $I \wedge B$) | Completeness: $\sum_j \mathrm{cov}(r_j) = R_C$ |
| Overlapping guards allowed if both satisfy $Q$ | **Any** hit policy |
| Deterministic code (`if/else if`) | **Unique** (disjoint) or **First** policy |
| $C_j \Rightarrow \mathrm{wp}(R_j, Q)$ | One proof obligation per rule column |

So the branch structure of a loop body is **planned as a decision table** whose conditions are the predicates the wp calculation depends on. Two extra rows record, for each rule, its proof obligation and its $\Delta V$.

### 8.3 Branch table template

| | $r_1$ | $r_2$ | … |
|---|---|---|---|
| Condition $c_1$ | | | |
| Condition $c_2$ | | | |
| **Statements** $R_j$ | | | |
| **Obligation** $I \wedge B \wedge C_j \Rightarrow \mathrm{wp}(R_j, I)$ | ✓ / ✗ | | |
| **$\Delta V$** | $\le -1$ | | |
| $\mathrm{cov}(r_j)$ | | | |

**Completeness:** $\sum \mathrm{cov} = \prod \lvert D_i\rvert$ (or $R_C$ under the invariant's constraints).

### 8.4 Worked derivation 3: MERGE-INTERVALS body

The invariant is from [The 10-Phase Planning Method](01-planning-method.md) §7.2. The wp of "absorb $A[i]$" depends on one predicate, $c \equiv A[i].s \le cur.e$.

| | $r_1$ | $r_2$ |
|---|---|---|
| $A[i].s \le cur.e$ | Y | N |
| Statements | $cur.e \leftarrow \max(cur.e, A[i].e)$ | APPEND$(L, cur)$; $cur \leftarrow A[i]$ |
| Obligation | (b) holds: the hull covers both; (a) unaffected ✓ | Lemma ⇒ $cur$ final; (a) holds since $cur.e < A[i].s$ ✓ |
| $\Delta V$ (after $i \leftarrow i+1$) | $-1$ | $-1$ |
| $\mathrm{cov}$ | 1 | 1 |

Completeness: $1 + 1 = 2 = 2^1$ ✓.

### 8.5 Worked derivation 4: binary search (T5 bracket)

| Item | Value |
|---|---|
| $Pre$ | $A[1..n]$ sorted ascending; virtual sentinels $A[0] = -\infty$, $A[n+1] = +\infty$ (never read) |
| $Post$ | $0 \le r \le n \;\wedge\; A[r] \le x < A[r+1]$ |
| $I$ | $0 \le lo < hi \le n+1 \;\wedge\; A[lo] \le x < A[hi]$ |
| $G$, $B$ | $G: hi = lo + 1$ (then $r = lo$ satisfies $Post$); $B: hi - lo > 1$ |
| Init | $lo \leftarrow 0;\ hi \leftarrow n+1$ ($I$ holds via the sentinels) |
| $V$ | $hi - lo$ |
| Probe | $mid \leftarrow \lfloor (lo + hi)/2 \rfloor$; $B \Rightarrow lo < mid < hi$, so $1 \le mid \le n$ and the sentinels are never read |

| | $r_1$ | $r_2$ |
|---|---|---|
| $A[mid] \le x$ | Y | N |
| Statements | $lo \leftarrow mid$ | $hi \leftarrow mid$ |
| Obligation | $\mathrm{wp}(lo \leftarrow mid, I) = A[mid] \le x < A[hi]$ ✓ | $\mathrm{wp}(hi \leftarrow mid, I) = A[lo] \le x < A[mid]$ ✓ |
| $\Delta V$ | $(hi - mid) - (hi - lo) = lo - mid \le -1$ | $(mid - lo) - (hi - lo) = mid - hi \le -1$ |
| $\mathrm{cov}$ | 1 | 1 |

**Why the classic bug happens:** writing $lo \leftarrow mid + 1$ in $r_1$ gives $\mathrm{wp} = A[mid+1] \le x$, which $A[mid] \le x$ does **not** imply. The obligation row catches this before any code exists.

### 8.6 Worked derivation 5: Dutch national flag (T4 regions, three-way branch)

**Specification:** rearrange $A[1..n]$ so that all elements $< p$ come first, then all elements $= p$, then all elements $> p$.

**Regions invariant** (closed ranges):

| Region | Range | Property |
|---|---|---|
| Red | $A[1..lo-1]$ | $< p$ |
| White | $A[lo..mid-1]$ | $= p$ |
| Unknown | $A[mid..hi]$ | unexamined |
| Blue | $A[hi+1..n]$ | $> p$ |

$$I \equiv \text{regions as above} \;\wedge\; 1 \le lo \le mid \le hi + 1 \le n + 1 \;\wedge\; \mathrm{perm}(A, A_0)$$

**Conservation equation** (region sizes always sum to $n$):

$$(lo - 1) + (mid - lo) + (hi - mid + 1) + (n - hi) = n$$

| Item | Value |
|---|---|
| $G$ | unknown empty: $mid = hi + 1$ |
| $B$ | $mid \le hi$ |
| Init | $lo \leftarrow 1;\ mid \leftarrow 1;\ hi \leftarrow n$ (everything unknown; red, white and blue empty) |
| $V$ | $hi - mid + 1$ (size of unknown) |

**Branch table (action view, reduced).** The wp depends on how $A[mid]$ compares with $p$, an extended-entry condition with domain $\{<, =, >\}$.

| | $r_1$ | $r_2$ | $r_3$ |
|---|---|---|---|
| $A[mid]$ vs $p$ | $<$ | $=$ | $>$ |
| Statements | swap $A[lo], A[mid]$; $lo \leftarrow lo+1$; $mid \leftarrow mid+1$ | $mid \leftarrow mid + 1$ | swap $A[mid], A[hi]$; $hi \leftarrow hi - 1$ |
| $\Delta$ red / white / unknown / blue | $+1 / 0 / -1 / 0$ | $0 / +1 / -1 / 0$ | $0 / 0 / -1 / +1$ |
| $\Delta V$ | $-1$ | $-1$ | $-1$ |
| $\mathrm{cov}$ | 1 | 1 | 1 |

Completeness: $1 + 1 + 1 = 3 = \lvert\{<,=,>\}\rvert$ ✓. Conservation: every column's $\Delta$s sum to $0$ ✓.

**Branch table (proof view, full).** The obligation for $r_1$ depends on a second condition that **doesn't change the action**: is the white region empty ($lo = mid$)?

| | $r_{1a}$ | $r_{1b}$ | $r_2$ | $r_3$ |
|---|---|---|---|---|
| $A[mid]$ vs $p$ | $<$ | $<$ | $=$ | $>$ |
| White empty ($lo = mid$) | Y | N | – | – |
| Why $I$ is restored | Swap is a self-swap; the element joins red | $A[lo] = p$ moves to position $mid$, which becomes the last white cell after $mid{+}{+}$; the element $< p$ joins red | Element joins white | The swapped-in $A[hi]$ is **unknown**, so $mid$ must **not** advance |
| $\mathrm{cov}$ | 1 | 1 | 2 | 2 |

Completeness: $1 + 1 + 2 + 2 = 6 = 3 \times 2$ ✓.

**Planning rule:** reduce the **action** table for the code, but keep the **full** table for the proof. Conditions that don't affect the action can still split the proof.

**Why $r_3$ must not advance $mid$:** $\mathrm{wp}(mid \leftarrow mid + 1, I)$ would require the swapped-in element to equal $p$. Nothing guarantees that, so the obligation fails. This is the most common bug in hand-written versions, and here it's caught by calculation.

**Exit:** $mid = hi + 1$, so unknown is empty, and red/white/blue give $Post$ ✓. Swaps preserve $\mathrm{perm}$ ✓.

---

## 9. Step 9: the post-loop statements

$$\text{finish} \text{ must satisfy } \{I \wedge \neg B\}\ \text{finish}\ \{Post\}$$

| Algorithm | $I \wedge \neg B$ gives | $Post$ needs | Finish |
|---|---|---|---|
| Sum | $s = \sum_{k=1}^{n} A[k]$ | same | nothing |
| MERGE-INTERVALS | $L \cup \{cur\}$ covers everything, $cur \notin L$ | all of it in $L$ | APPEND$(L, cur)$ |
| Binary search | $A[lo] \le x < A[lo+1]$ | $r$ with that property | $r \leftarrow lo$ |
| Kadane | $m = \max$ over $[1..n]$ | same | nothing |

**Rule:** if $I \wedge \neg B \not\Rightarrow Post$, the gap is exactly the post-loop code. A missing finish step is the "forgot the last element" bug.

---

## 10. Off-by-one control

### 10.1 Range conventions

| | Closed $[lo, hi]$ | Half-open $[lo, hi)$ |
|---|---|---|
| Size | $hi - lo + 1$ | $hi - lo$ |
| Empty when | $lo > hi$ | $lo = hi$ |
| Whole array (1-indexed) | $lo = 1, hi = n$ | $lo = 1, hi = n + 1$ |
| Split at $mid$ | $[lo, mid] \cup [mid+1, hi]$ | $[lo, mid) \cup [mid, hi)$ |
| Concatenation identity | sizes add, with $\pm 1$ corrections | $[a,b) \cup [b,c) = [a,c)$, with no corrections |

**Recommendation:** use half-open ranges in invariants with several adjacent regions. The boundaries are shared, so the conservation equation has no $\pm 1$ terms.

### 10.2 The conservation equation as a checker

For a region invariant with boundaries $b_0 \le b_1 \le \cdots \le b_k$ (half-open regions $[b_{j-1}, b_j)$):

$$\sum_{j=1}^{k} (b_j - b_{j-1}) = b_k - b_0 = n$$

Every branch must change the boundaries so that the region sizes still sum to $n$: the column of $\Delta$s sums to zero. A column that doesn't sum to zero means an element was lost or duplicated.

### 10.3 Midpoint and overflow

| Formula | Range | Risk |
|---|---|---|
| $\lfloor (lo + hi)/2 \rfloor$ | $lo \le mid < hi$ when $hi > lo$ | Overflow when $lo + hi \ge 2^{w-1}$ |
| $lo + \lfloor (hi - lo)/2 \rfloor$ | same | No overflow |
| $lo + \lceil (hi - lo)/2 \rceil$ | $lo < mid \le hi$ | Use when the branch sets $lo \leftarrow mid$ with a guard of $hi - lo \ge 1$ |

**Variant check:** whatever the formula, verify $\Delta V \le -1$ in **every** branch at the smallest $V$ the guard admits (for example $hi - lo = 2$ for the bracket guard $hi - lo > 1$).

---

## 11. Invariant pattern catalog

| Pattern | Invariant | Guard | Variant | Init | Examples |
|---|---|---|---|---|---|
| Accumulator (T1) | $r = F(A[1..i-1])$ | $i \le n$ | $n + 1 - i$ | identity of $F$ | sum, count, max, any/all |
| Strengthened accumulator (T6) | $r = F(A[1..i-1]) \wedge aux = G(A[1..i-1])$ | $i \le n$ | $n + 1 - i$ | identities | Kadane, running variance |
| Sorted prefix | $A[1..i-1]$ sorted $\wedge$ perm | $i \le n$ | $n + 1 - i$ | $i = 2$ | insertion sort |
| Selected prefix | $A[1..i-1]$ sorted and $\le$ everything in $A[i..n]$ | $i < n$ | $n - i$ | $i = 1$ | selection sort, heap-sort phase 2 |
| Regions (T4) | regions with properties + conservation | unknown $\ne \emptyset$ | size of unknown | all unknown | partition, Dutch flag |
| Bracket (T5) | $P(lo) \wedge \neg P(hi)$ | $hi - lo > 1$ | $hi - lo$ | sentinels | binary search, binary search on answer |
| Sliding window | window $[l, r)$ satisfies $Q$; all windows ending before $r$ considered | $r \le n$ | $2(n+1) - l - r$ | $l = r = 1$ | longest substring, min window |
| Monotonic stack | stack strictly monotone; every popped element has its answer | $i \le n$ | $2n -$ (pushes + pops) | empty stack | next greater, histogram area |
| Frontier (BFS) | vertices with $d < k$ final; queue holds exactly $d = k$ (and possibly $k+1$) | queue $\ne \emptyset$ | unvisited count | $\{s\}$ | shortest unweighted path |
| Components | DS sets = components of processed edges | edges remain | edges left | singletons | Kruskal, connectivity |
| Greedy stays ahead | partial solution $\subseteq$ some optimal solution | candidates remain | candidates left | $\emptyset$ | interval scheduling, Kruskal |

---

## 12. Derived pseudocode (unnumbered academic form)

The invariant is placed as a comment above the loop. Every line can be traced to a row in the derivation tables above.

```
DUTCH-FLAG(A, n, p)
Input:  array A[1..n], pivot value p
Output: A permuted so that A = (< p)(= p)(> p)

lo ← 1; mid ← 1; hi ← n
// I: A[1..lo−1] < p,  A[lo..mid−1] = p,  A[hi+1..n] > p,  A[mid..hi] unknown
// V: hi − mid + 1
while mid ≤ hi
    if A[mid] < p
        swap A[lo], A[mid]
        lo ← lo + 1; mid ← mid + 1
    else if A[mid] = p
        mid ← mid + 1
    else
        swap A[mid], A[hi]
        hi ← hi − 1              // mid unchanged: swapped-in element is unknown
```

```
MAX-SUBARRAY(A, n)
Input:  array A[1..n], n ≥ 1
Output: m = max over 1 ≤ p ≤ q ≤ n of A[p] + … + A[q]

e ← A[1]; m ← A[1]
// I: m = best sum within A[1..i−1];  e = best sum ending exactly at i−1
for i ← 2 to n
    e ← max(A[i], e + A[i])
    m ← max(m, e)
return m
```

---

## 13. The Phase 6 derivation worksheet

Fill this table in for every loop before writing its pseudocode.

| Field | Content | Check |
|---|---|---|
| $Pre$ | | Formal |
| $Post$ | | Formal, quantified, bounded |
| Technique | T1–T6 | Chosen by §3.2 |
| $I$ (conjuncts) | | Includes ranges, lemma hypothesis, frame, conservation |
| $G$ / $B$ | | $I \wedge G \Rightarrow Post$ |
| Init | | $Pre \Rightarrow \mathrm{wp}(\text{init}, I)$ |
| $V$ | | $I \wedge B \Rightarrow V \ge 1$ |
| Progress | | $\Delta V \le -1$ |
| $Q_1 = \mathrm{wp}(\text{progress}, I)$ | | Computed |
| Gap | | What $I \wedge B$ lacks |
| Restoring statements / branch table | | One obligation per rule ✓; $\sum \mathrm{cov}$ balanced |
| Finish | | $\{I \wedge \neg B\}\ \text{finish}\ \{Post\}$ |
| Cost | | Per-iteration cost × $V_0$ |

---

## 14. Failure modes in Phase 6

| Failure | Detected by | Fix |
|---|---|---|
| Invariant too weak | $I \wedge \neg B \not\Rightarrow Post$ | Strengthen towards $Post$ |
| Invariant too strong | Init can't establish it | Weaken; use an empty-range form |
| Expensive maintenance | Gap needs $O(n)$ work | T6: add an auxiliary variable |
| Missing lemma hypothesis | Body uses the lemma; $I$ doesn't guarantee its hypothesis | Add it as a conjunct |
| Incomplete branches | $\sum \mathrm{cov} < R$ | Add the missing rule |
| Branch breaks the invariant | Obligation row ✗ | Recalculate that branch's statements |
| Non-terminating branch | $\Delta V = 0$ in some column | Every branch must make progress |
| Lost or duplicated elements | Conservation column $\ne 0$; frame condition fails | Fix the boundary updates |
| Missing finish step | Gap between $I \wedge \neg B$ and $Post$ | Add post-loop code |
| Off-by-one at the smallest case | $\Delta V$ check at minimum $V$ fails | Change the midpoint formula or guard |

---

## 15. Phase 6 checklist

| Check | Pass condition |
|---|---|
| $Post$ formal | Quantifiers and ranges explicit |
| Invariant justified | Technique named; quality table (§3.4) all ✓ |
| Guard derived | $B \equiv \neg G$ with $I \wedge G \Rightarrow Post$ |
| Init derived | From empty-range or minimal-range identities |
| Variant valid | $\ge 1$ under $I \wedge B$; $\Delta V \le -1$ in every branch |
| Body derived | wp gap closed by the restoring statements |
| Branches complete | Branch table $\sum \mathrm{cov}$ balanced; one obligation ✓ per rule (full proof table if needed) |
| Finish derived | Gap from $I \wedge \neg B$ to $Post$ closed |
| Hand-off | Invariant table → Phase 9 proof; branch table rules → Phase 8 tests |
