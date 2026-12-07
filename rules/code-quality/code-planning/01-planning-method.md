# The 10-Phase Planning Method

> Textbooks present an algorithm as **pseudocode → proof → analysis**. They discover it in the reverse order: **specification → examples → brute force → insight → invariant → pseudocode**. This chapter plans in the discovery order. Each phase ends with a filled-in table.

Running example throughout: **MERGE-INTERVALS** — given $n$ closed intervals, return the fewest disjoint intervals covering exactly the same points.

---

## 1. Phase overview

| Phase | Question it answers | Artifact (table) | Governing equation / check |
|---|---|---|---|
| 1. Specification | What exactly must be true at the end? | Decision log, Pre/Post | $\{Pre\}\;A\;\{Post\}$ |
| 2. Hand examples | What are the right answers on the hard cases? | Example table | Each-choice coverage $\ge \max_i \lvert P_i \rvert$ |
| 3. Brute force | Is it solvable at all? What is "correct"? | Naive algorithm + cost | $T_{\text{naive}}(n)$ |
| 4. Insight | What structure lets us do better? | Lemma | Lemma must imply a pruning or ordering |
| 5. State design | What must the algorithm remember? | State inventory | Every variable has a one-sentence meaning |
| 6. Invariant → code | What is true at every step? | Invariant table | Init / Maint / Term / Variant |
| 7. Refinement | What is each line exactly? | L0 → L1 → L2 | Each L2 line is unambiguous |
| 8. Verification | Does it actually work? | Trace table, differential test | $P(\text{miss}) = (1-p)^m$ |
| 9. Proof and analysis | Why is it correct, and how fast is it? | Proof, cost table | $T(n) = \sum c_i t_i$ |
| 10. Review | What did we assume that might be false? | Checklist | Every assumption traced to a decision |

---

## 2. Phase 1 — Specification

### 2.1 The specification as a Hoare triple

$$\{Pre\}\;\; A \;\;\{Post\}$$

- $Pre$: what the caller guarantees.
- $Post$: what the algorithm guarantees **if** $Pre$ held.

If $Pre$ is false, the triple is vacuously true. The algorithm owes nothing, so every input the caller can actually send must either satisfy $Pre$ or be explicitly rejected.

### 2.2 Specification equations for MERGE-INTERVALS

$$Pre \equiv \forall i \in [1,n] : A[i].s \le A[i].e$$

$$Post \equiv O_1 \wedge O_2 \wedge O_3 \wedge O_4$$

| Condition | Equation | Meaning |
|---|---|---|
| $O_1$ disjoint | $\forall j \neq k : L[j] \cap L[k] = \emptyset$ | No overlap in output |
| $O_2$ sorted | $\forall j \in [1, m-1] : L[j].s < L[j+1].s$ | Ordered by start |
| $O_3$ coverage | $\bigcup_{j=1}^{m} L[j] = \bigcup_{i=1}^{n} A[i]$ | Same set of points |
| $O_4$ maximal | $\forall j : L[j].e < L[j+1].s$ | A gap separates consecutive outputs (nothing left to merge) |

### 2.3 Decision log (table)

Every ambiguity becomes a row. An undecided row is a future bug.

| # | Question | Options | Decision | Consequence |
|---|---|---|---|---|
| D1 | Interval type | closed $[s,e]$ / half-open $[s,e)$ | closed | Overlap test uses $\le$ |
| D2 | Touching intervals | merge / keep separate | merge | $[1,3],[3,5] \to [1,5]$ |
| D3 | Degenerate $s = e$ | allow / reject | allow | Points are valid intervals |
| D4 | Input sorted? | assume / don't | don't | Algorithm must sort |
| D5 | Mutate input? | yes / copy | decide explicitly | Affects aliasing in Phase 10 |

**Completeness check:** every comparison operator and every branch in the final pseudocode must trace back to a row of this table.

---

## 3. Phase 2 — Hand examples

### 3.1 Edge-case partitions

For each input dimension $i$, partition its domain into classes $P_i$.

| Dimension | Partition classes |
|---|---|
| Size $n$ | $0$, $1$, $2$, many |
| Order | sorted, reverse, random |
| Relation of a pair | disjoint, touching, partial overlap, containment, identical |
| Degeneracy | none, $s = e$ |

### 3.2 How many examples are enough

| Strategy | Count | Guarantees |
|---|---|---|
| Each-choice (weak) | $\max_i \lvert P_i\rvert$ | Every class appears at least once |
| Pairwise | $\ge \max_{i \ne j} \lvert P_i\rvert \lvert P_j\rvert$ | Every pair of classes appears together |
| All combinations (strong) | $\prod_i \lvert P_i\rvert$ | Every combination appears |

For the table above: each-choice needs $\ge 5$ examples, while all combinations would need $4 \cdot 3 \cdot 5 \cdot 2 = 120$.

### 3.3 Example table

| # | Input | Expected | Class exercised |
|---|---|---|---|
| E1 | $[\,]$ | $[\,]$ | $n = 0$ |
| E2 | $[5,7]$ | $[5,7]$ | $n = 1$ |
| E3 | $[1,3],[5,7]$ | unchanged | disjoint |
| E4 | $[1,3],[2,6]$ | $[1,6]$ | partial overlap |
| E5 | $[1,3],[3,5]$ | $[1,5]$ | touching (D2) |
| E6 | $[1,10],[2,3]$ | $[1,10]$ | **containment** |
| E7 | $[8,9],[1,3],[2,4]$ | $[1,4],[8,9]$ | unsorted (D4) |
| E8 | $[1,4],[1,4]$ | $[1,4]$ | identical |
| E9 | $[2,2],[2,5]$ | $[2,5]$ | degenerate (D3) |

---

## 4. Phase 3 — Brute force

**Naive rule:** while any pair overlaps, replace it by its hull $[\min(s), \max(e)]$.

| Quantity | Bound | Reason |
|---|---|---|
| Merges | $\le n - 1$ | Each merge reduces the count by 1 |
| Pair scan per merge | $\binom{n}{2} = \frac{n(n-1)}{2}$ | All pairs |
| Total | $O(n^3)$ | $(n-1)\cdot\binom{n}{2}$ |

The brute force has two purposes:

1. It fixes the meaning of "correct".
2. It is the **oracle** for the Phase 8 differential test.

---

## 5. Phase 4 — Insight (the key lemma)

Find the reason the brute force is slow: it checks all pairs because any pair *might* interact. Then look for structure that limits which pairs can interact.

> **Lemma.** If $A$ is sorted by $s$, and $cur$ is the hull of a run ending before index $i$, then
> $$A[i].s > cur.e \;\Rightarrow\; \forall j \ge i : A[j] \cap cur = \emptyset.$$
> *Proof.* $A[j].s \ge A[i].s > cur.e$. ∎

**Consequence:** each interval only needs to be compared with $cur$. Total work is a sort plus a linear scan:

$$T(n) = \Theta(n \lg n) + \Theta(n) = \Theta(n \lg n).$$

**Planning rule:** a good lemma always turns a quantifier over *all pairs* ($\forall j, k$) into a quantifier over *one neighbour* ($cur$ vs. $A[i]$).

---

## 6. Phase 5 — State design

### 6.1 State inventory (table)

| Variable | Type | One-sentence meaning | Valid range | Mutated by | Lifetime |
|---|---|---|---|---|---|
| $L$ | list of intervals | Finished intervals; never touched again | sorted, disjoint | append only | whole run |
| $cur$ | interval | The run currently being built | $cur.s \le cur.e$ | extend / replace | loop |
| $i$ | integer | Next interval to absorb | $2 \le i \le n+1$ | loop increment | loop |

### 6.2 State size equation

The total state is the product of the variables' domains:

$$\lvert \text{State}\rvert = \prod_{v} \lvert \mathrm{dom}(v)\rvert$$

Use this equation when planning state machines ([Planning Tables Catalog](02-planning-tables-catalog.md) §16): each extra boolean flag doubles the number of states you must reason about.

**Planning rule:** if a variable needs two sentences to explain, split it, or reconsider the design.

---

## 7. Phase 6 — Invariant first, then derive the code

### 7.1 The four proof obligations

For a loop `while B do S`, with invariant $I$ and variant $V$:

| Obligation | Equation | Derives |
|---|---|---|
| Initialization | $Pre \Rightarrow I$ (after the setup code) | The lines before the loop |
| Maintenance | $\{I \wedge B\}\; S \;\{I\}$ | The loop body |
| Termination (correctness) | $I \wedge \neg B \Rightarrow Post$ | The lines after the loop |
| Termination (progress) | $I \wedge B \Rightarrow V > 0$, and $\{I \wedge B \wedge V = v\}\,S\,\{V < v\}$ | The guard and the step |

**Iteration bound:** if $V \in \mathbb{N}$ starts at $V_0$ and decreases by at least 1 per iteration, then

$$\#\text{iterations} \le V_0.$$

### 7.2 Invariant table for MERGE-INTERVALS

| Part | Statement $I(i)$ at the top of iteration $i$ |
|---|---|
| (a) | $L$ is sorted, disjoint, and $\forall x \in L : x.e < cur.s$ |
| (b) | $\bigcup L \,\cup\, cur = \bigcup_{k=1}^{i-1} A[k]$ |
| (c) | $cur.s \le A[i].s$ (because $A$ is sorted) |
| Guard $B$ | $i \le n$ |
| Variant $V$ | $n + 1 - i$, so $V_0 = n - 1$ |

### 7.3 Deriving each part of the code from the obligations

| Obligation | Reasoning | Line(s) derived |
|---|---|---|
| Init | Cheapest state satisfying (a) and (b) for $i = 2$: $L = \emptyset$, $cur = A[1]$ | $L \leftarrow \emptyset$; $cur \leftarrow A[1]$; this needs $n \ge 1$, so add the guard **if** $n = 0$ **return** $\emptyset$ |
| Maint, case $A[i].s \le cur.e$ | Absorb $A[i]$ into $cur$. By (c) the start is unchanged; for (b) to hold the end must cover both | $cur.e \leftarrow \max(cur.e, A[i].e)$ |
| Maint, case $A[i].s > cur.e$ | By the lemma, $cur$ is final, so it can join $L$. (a) holds because $cur.e < A[i].s$ | APPEND$(L, cur)$; $cur \leftarrow A[i]$ |
| Term | $\neg B \Rightarrow i = n+1$; (b) gives $L \cup cur = \bigcup A$, but $cur \notin L$ | final APPEND$(L, cur)$ |
| Progress | $V = n + 1 - i$ decreases by 1 per iteration | **for** $i \leftarrow 2$ **to** $n$ |

The `max` and the final APPEND are **derived** from the obligations, not remembered. These are the two lines most often wrong in hand-written versions.

---

## 8. Weakest preconditions (deriving statements formally)

$\mathrm{wp}(S, Q)$ is the weakest condition before $S$ that guarantees $Q$ after it.

| Statement | Rule |
|---|---|
| Assignment | $\mathrm{wp}(x \leftarrow E,\; Q) = Q[x := E]$ |
| Sequence | $\mathrm{wp}(S_1; S_2,\; Q) = \mathrm{wp}(S_1, \mathrm{wp}(S_2, Q))$ |
| Conditional | $\mathrm{wp}(\textbf{if } B \textbf{ then } S_1 \textbf{ else } S_2,\; Q) = (B \Rightarrow \mathrm{wp}(S_1,Q)) \wedge (\neg B \Rightarrow \mathrm{wp}(S_2,Q))$ |
| Skip | $\mathrm{wp}(\textbf{skip}, Q) = Q$ |

**Worked derivation (overlap branch).** We want $Q \equiv cur.e \ge A[i].e \wedge cur.e \ge \text{old}(cur.e)$ (so the hull covers both intervals). Take $S \equiv cur.e \leftarrow E$:

$$\mathrm{wp}(S, Q) = E \ge A[i].e \;\wedge\; E \ge cur.e$$

The smallest $E$ satisfying both is $E = \max(cur.e, A[i].e)$. A larger $E$ would violate $O_3$ (it would add points that aren't in the input).

---

## 9. Phase 7 — Stepwise refinement

| Level | Content | Stop when |
|---|---|---|
| L0 | One sentence: "sort, then sweep while absorbing into $cur$" | The intent is clear |
| L1 | 5–9 steps: guard, sort, init, loop with 2 cases, final append | The structure matches the invariant table |
| L2 | Exact comparisons and assignments | Every line maps to 1–2 lines of code and cannot be misread |

**Refinement ratio:** each level typically expands one line into 3–7 lines. If one line expands into more than about 10, insert an intermediate level.

---

## 10. Phase 8 — Verification

### 10.1 Trace table

| Column | Content |
|---|---|
| Step | init, $i = 2, \dots, n$, end |
| One column per state variable | Its value after the step |
| Guard / branch taken | Which case fired |
| Invariant holds? | ✓ / ✗ |

**Size:** rows $= V_0 + 2$ (init + iterations + end).

### 10.2 Differential testing equations

If a bug is triggered by a random input with probability $p$, then $m$ independent random tests miss it with probability

$$P(\text{miss}) = (1-p)^m \le e^{-pm}.$$

To reach a miss probability at most $\delta$:

$$m \ge \frac{\ln(1/\delta)}{p}.$$

| Bug trigger rate $p$ | Tests for $\delta = 0.01$ | Tests for $\delta = 0.001$ |
|---|---|---|
| $10^{-1}$ | 47 | 70 |
| $10^{-2}$ | 461 | 691 |
| $10^{-3}$ | 4,606 | 6,908 |
| $10^{-4}$ | 46,052 | 69,078 |

**Planning consequence:** random testing cannot find rare bugs cheaply. Those need the example table (Phase 2) and a proof (Phase 9).

---

## 11. Phase 9 — Proof and analysis

| Section | Content | Source phase |
|---|---|---|
| Lemma | Structural fact enabling the algorithm | 4 |
| Invariant proof | Init / Maint / Term / Variant | 6 |
| Post-condition | $I \wedge \neg B \Rightarrow O_1 \wedge O_2 \wedge O_3 \wedge O_4$ | 1, 6 |
| Cost | $T(n) = \sum_i c_i t_i$ (line-cost table, [Algebra and Analysis](../03-mathematics/03-algebra-and-analysis.md) §3) | 7 |
| Space | Extra memory as a function of $n$ | 5 |

---

## 12. Phase 10 — Review checklist

| Check | Question | Equation / test |
|---|---|---|
| Traceability | Does every operator trace to a decision-log row? | rows covered / rows = 1 |
| Strictness | $<$ vs $\le$ justified for each comparison? | Truth table at the boundary value |
| Aliasing | Does any variable alias input that must not change? | Check D5 |
| Hypotheses | Are lemma preconditions true wherever the lemma is used? | e.g. sortedness: $\forall i : A[i].s \le A[i+1].s$ |
| Overflow | Can arithmetic exceed the type's range? | $\max \lvert \text{expr}\rvert < 2^{w-1}$ |
| Termination | Does the variant strictly decrease in every branch? | $V_{\text{after}} < V_{\text{before}}$ |
| Examples | Do E1–E9 pass? | All rows ✓ |
