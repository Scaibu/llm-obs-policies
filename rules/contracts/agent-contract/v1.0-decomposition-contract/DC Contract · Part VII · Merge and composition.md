# DC Contract · Part VII · Merge and composition

Dec 17, 2026 · @Chief

**A merge is a declared operation on verified results, followed by a test of the parent goal on the whole: correct parts do not prove a correct whole.** Conflicts are surfaced and settled by evidence, never smoothed over. Rules DC-67 to DC-79. Part of the Decomposition Contract v1.0.

## VII.1 Kinds of merge operator

The merge operator is chosen when the problem is split, because the axis of the cut decides it. Each kind has algebraic properties that decide whether children can run in parallel and whether a merge can be retried safely (MM.5).

| Operator | Typical axis | What it does | Associative | Commutative | Idempotent | Risk |
| --- | --- | --- | --- | --- | --- | --- |
| Union | Partition | Combines disjoint results into one set | Yes | Yes | Yes | Low, if the partition was total and disjoint |
| Composition | Stage | Feeds each stage’s output into the next: f then g | Yes | No | No | Medium: an early stage’s error flows on |
| Conjunction | Goal | All child goals must hold on one shared final state | Yes | Yes | Yes | Medium: children may interfere on the shared state |
| Assembly | Component | Places components together behind their contracts | Yes | Yes | Yes | Medium: emergent behavior between components |
| Fold | Partition, case | Aggregates values: sum, maximum, count, vote | Depends on the function | Depends | Depends | Low to medium |
| Selection | OR node | Takes the first verified alternative in order | n/a | n/a | Yes | Low |
| Synthesis | Any | Writes a new whole from parts: a report, a design, an answer | No | No | No | Highest: meaning can be added, lost or distorted |

## VII.2 The merge specification

Every decomposition carries a merge specification (Y.5) written at split time. It names the operator, the order of inputs when the operator is order-sensitive, the conflict rule, the emergent properties to check, and the integration witness. Writing it at split time forces the agent to know how the parts will come back together before it sends them apart.

## VII.3 Conflicts

The single-writer rule (DC-24) prevents two children from writing the same thing. It does not prevent their results from disagreeing. Five kinds of conflict occur:

| Conflict | Example | Resolution |
| --- | --- | --- |
| Contradiction | One child finds the function is called in 3 places; another finds 5 | Compare evidence grades; re-check both at a higher strength if equal |
| Assumption mismatch | Two children assumed different input formats | Check the ledger; the assumption that failed its test loses; re-verify the child that relied on it |
| Meaning mismatch | Both use “active user” with different definitions | Defect in the interface (DC-36); fix the definition and re-verify both |
| Combined constraint breach | Each child stays inside its memory limit, the total exceeds the parent’s | Emergent property failure; backtrack to the parent’s split (VII.5) |
| Value conflict | Children reach different but valid choices on a preference | Apply the parent’s objective; if the objective does not decide, it is the requester’s choice |

The resolution order is always the same:

1. Higher evidence grade wins, when grades differ.
2. With equal grades, both results are re-verified at the next strength (VI.4).
3. If the conflict still stands, or touches a requirement, the goal or the requester’s preferences, it goes to the requester with both results, their evidence and the agent’s pick.

A conflict is never resolved by silently choosing one side, by averaging, or by dropping the inconvenient result.

## VII.4 The integration witness

After the operator runs, the merged result is tested against the parent goal directly: the parent’s own acceptance tests run on the merged output. This is not redundant with the children’s tests. The children’s tests check the children’s goals; the soundness argument (DC-22) claims those imply the parent goal; the integration witness checks that claim on real output. When the argument was wrong, only the integration witness finds it.

```latex
\mathrm{Verified}(P) \iff \Big(\bigwedge_i \mathrm{Verified}(P_i)\Big) \wedge \mathrm{Valid}(\oplus) \wedge \mathrm{checks}(w_{\mathrm{int}}, G, \oplus(r_1, \dots, r_n))
```

## VII.5 Emergent properties

An emergent property belongs to the whole and is stated by no child goal. Every parent lists the emergent properties its goal depends on, and the merge checks each on the whole. Common ones:

| Property | Why the parts cannot show it |
| --- | --- |
| Totals: time, cost, memory, size | Each part is within its share; the sum is what matters |
| Coherence: one voice, one terminology, one style | Each part is coherent alone; together they disagree |
| Global invariants: uniqueness, ordering, conservation | Each part keeps the invariant locally; the union breaks it |
| Security of the combination | Each part is safe alone; their composition exposes something |
| Interference on shared state | Each part works alone; together they overwrite each other’s effect |
| Completeness of the answer | Each part answers its question; the parent’s question has a gap between them |

The metaphysical ground for this section, why wholes have properties their parts lack, is Part XI, PH.4.

## VII.6 Synthesis merges

A synthesis merge writes a new whole: a report from findings, a design from studies, an answer from facts. It is the highest-risk operator because it can add claims nobody verified and lose qualifications the children carefully kept. Three rules govern it:

- **Provenance.** Every claim in the merged result traces to a child’s witness, or is marked as new inference with its own evidence grade.
- **No new facts at merge.** The merge may connect, order and conclude, but a new factual claim needs its own verification.
- **Contradictions are shown.** Disagreement between children is reported in the result, not smoothed into a single confident sentence.

## VII.7 Diagrams and critical equations

**The merge pipeline.** A merge is a step with its own checks, not a concatenation.

```mermaid
flowchart TD
  C1[Child 1 verified] --> AL
  C2[Child 2 verified] --> AL
  C3[Child n verified] --> AL
  AL[Align on the interfaces:<br/>versions match, Post implies Pre] --> OP[Apply the merge operator<br/>named in the merge spec]
  OP --> CF{Conflicts?}
  CF -- yes --> RS[Resolve in the order of VII.3;<br/>record each resolution]
  RS --> OP
  CF -- no --> IW[Integration witness on the whole (VII.4)]
  IW --> EM[Check emergent properties<br/>on the whole (VII.5, DC-117)]
  EM -- pass --> MG[merged]
  IW -- fail --> F8[Failure: Part VIII]
  EM -- fail --> F8
```

**Which operator (VII.1).**

```mermaid
flowchart LR
  Q{What do the children produce?} --> U[Disjoint pieces of one collection: union]
  Q --> CO[Stages of one pipeline: composition]
  Q --> CJ[Constraints that must all hold: conjunction]
  Q --> AS[Parts of one artifact: assembly]
  Q --> FO[Many results of one kind: fold]
  Q --> SE[Alternatives for one goal: selection]
  Q --> SY[Views on one question: synthesis]
```

**E1 Fold needs a monoid.** A fold over n results can be split across agents and regrouped freely only when ⊕ is associative with an identity e. Then a balanced tree of merges has depth ⌈log₂ n⌉ instead of n − 1:

```latex
(a \oplus b) \oplus c = a \oplus (b \oplus c), \qquad e \oplus a = a \oplus e = a, \qquad \mathrm{depth}_{\mathrm{tree}} = \lceil \log_2 n \rceil
```

**E2 Order-free and retry-safe merges.** When ⊕ is also commutative and idempotent (a join-semilattice), children can arrive in any order and a repeated delivery changes nothing, so a retried delegate can never corrupt the merge (MM.5):

```latex
a \oplus b = b \oplus a, \qquad a \oplus a = a \quad\Longrightarrow\quad \bigoplus_{\pi(1..n)} x_{\pi(i)} \ \text{is the same for every order } \pi
```

**E3 Where conflicts come from (VII.3).** Let Wᵢ be what child i writes. A conflict is two children writing the same key with different values. Exclusive outputs (III.4) make conflicts impossible for union and assembly:

```latex
\mathrm{conflict}(i, j) \iff \exists k \in W_i \cap W_j : \mathrm{val}_i(k) \ne \mathrm{val}_j(k), \qquad W_i \cap W_j = \varnothing \Rightarrow \neg\,\mathrm{conflict}(i, j)
```

**E4 Composition is typed.** Stage g feeds stage f only if what g can produce lies inside what f accepts, and g’s promise meets f’s demand:

```latex
f \circ g \ \text{well formed} \iff \mathrm{cod}(g) \subseteq \mathrm{dom}(f) \;\wedge\; \mathrm{Post}_g \Rightarrow \mathrm{Pre}_f
```

**E5 Conjunction keeps the cross terms.** The merged result satisfies every child’s constraints and also the constraints that span children, which no child could check alone:

```latex
C_{\oplus}(\mathrm{out}) = \bigwedge_{i} C_i(\mathrm{out}_i) \;\wedge\; C_{\mathrm{cross}}(\mathrm{out}_1, \dots, \mathrm{out}_n)
```

**E6 Selection at an OR node.** Only verified alternatives compete; among them the one with the highest utility U is chosen, and the losers are kept in the record:

```latex
w^{*} = \arg\max_{i \,:\, \mathrm{verified}(w_i)} U(w_i)
```

**E7 Synthesis of independent estimates (VII.6).** When children give independent probabilities pᵢ for the same claim from a shared prior p₀, evidence adds in log-odds. Correlated children must not be pooled this way; they count once (MA.4).

```latex
\mathrm{logit}(p) = \mathrm{logit}(p_0) + \sum_{i=1}^{n} \big(\mathrm{logit}(p_i) - \mathrm{logit}(p_0)\big), \qquad \mathrm{logit}(x) = \ln \frac{x}{1-x}
```

**E8 Merging along an interface (MM.5).** Two parts A and B that share an interface K are glued by identifying exactly the shared part, nothing more and nothing less. In category terms the merge is the pushout:

```latex
A \xleftarrow{\;f\;} K \xrightarrow{\;g\;} B \quad\Longrightarrow\quad A \sqcup_K B = (A \sqcup B) \,/\, \big(f(k) \sim g(k)\ \forall k \in K\big)
```

**E9 The merge has its own budget.** The merge is planned as work, with a reserve set aside at the split:

```latex
B_{\oplus} \ge \texttt{dc.merge\_reserve\_fraction} \cdot B(P)
```

## VII.8 Rules

| ID | Rule | Level | Mode | Check |
| --- | --- | --- | --- | --- |
| DC-67 | The merge operator, its input order where it matters, its conflict rule, the emergent properties and the integration witness are declared at split time in the merge specification | 2 | MUST | R |
| DC-68 | Only verified child results are merged. Stubs, partial results and unchecked speculative results are never merged | 1 | MUST | R |
| DC-69 | For an operator declared commutative, the merged result does not depend on the order in which children finished. An order-sensitive operator declares its order | 2 | MUST | V |
| DC-70 | Every merge runs an integration witness: the parent’s own acceptance tests on the merged output | 2 | MUST | V |
| DC-71 | Every parent lists the emergent properties its goal depends on, and the merge checks each on the whole | 2 | MUST | R |
| DC-72 | Conflicts are settled in the order of VII.3. Silent choice, averaging and dropping a result are forbidden | 1 | MUST | A |
| DC-73 | A conflict that touches a requirement, the goal or a preference of the requester goes to the requester with both results, their evidence and the agent’s pick | 2 | MUST | A |
| DC-74 | A synthesis merge keeps provenance: every claim traces to a child witness or is marked as new inference with its own grade (VII.6) | 2 | MUST | R |
| DC-75 | The evidence grade of a merged result is at most the lowest grade among the child results it depends on, unless the integration witness itself establishes a higher grade (MA.4) | 2 | MUST | R |
| DC-76 | A share `dc.merge_reserve_fraction` of each parent’s budget is held back for the merge and the integration witness, and is not given to children | 4 | MUST | R |
| DC-77 | A failed merge names the seam or child that broke and returns control by Part VIII. The merge never patches across an interface to make the parts fit | 2 | MUST | A |
| DC-78 | After a merge, the parent result is the single source of truth. Child artifacts that the result replaces are removed or marked as superseded | 5 | MUST | R |
| DC-79 | The agent MAY merge incrementally, adding each child as it is verified into a running result, when the operator is associative (MM.5). The integration witness still runs on the final result | 5 | MAY | R |
