# Phase 4 & Phase 6 Equation Reference (Daily Use)

> This is a lookup reference, not a tutorial. [Phase 4 in Depth: Finding the Key Insight, Writing the Lemma, Building the Model](03-key-insight-and-modelling.md) and [Phase 6 in Depth: Deriving Code from the Invariant](04-invariant-to-code.md) explain the *method*; this chapter collects the *equations* the method runs on, in 8 categories of 30–40 equations each. Every equation has a stable ID (e.g. `C-09`), so you can cite it in a design note ("maintenance via C-09 + F-10") and find it again in seconds.

---

## 0. How to use this reference

| Situation | Go to |
|---|---|
| Writing $Pre$/$Post$ formally | **A** Specification & quantifier calculus |
| Proving a statement correct / deriving a statement | **B** Hoare logic & wp calculus |
| Choosing or strengthening a loop invariant | **C** Invariant construction |
| Proving the loop stops; counting iterations | **D** Termination & variants |
| Planning `if` / `else if` inside a loop body | **E** Branch logic & case analysis |
| Looking for the Phase 4 insight | **F** Insight algebra |
| Turning the domain problem into a known problem | **G** Modelling & reductions |
| Costing the result; deciding how much to test | **H** Cost & verification |

### 0.1 Category → phase map

| Cat. | Name | IDs | Phase(s) |
|---|---|---|---|
| A | Specification & quantifier calculus | A-01 … A-38 | 1, 6 |
| B | Hoare logic & weakest preconditions | B-01 … B-36 | 6, 9 |
| C | Invariant construction & strengthening | C-01 … C-38 | 6 |
| D | Termination, variants & progress | D-01 … D-34 | 6, 9 |
| E | Branch logic & case analysis | E-01 … E-34 | 6, 7 |
| F | Insight algebra: redundancy, decomposition, structure | F-01 … F-38 | 4 |
| G | Problem modelling & reductions | G-01 … G-34 | 4 |
| H | Cost, bookkeeping & verification | H-01 … H-34 | 8, 9 |

### 0.2 Notation

| Symbol | Meaning |
|---|---|
| $\bigoplus_{k : R(k)} E(k)$ | Quantification: combine $E(k)$ with operator $\oplus$ over all $k$ satisfying range $R$ |
| $\mathrm{id}_\oplus$ | Identity element of $\oplus$ (A-02 table) |
| $Q[x := E]$ | $Q$ with every free $x$ replaced by $E$ |
| $A(i : E)$ | Array $A$ with position $i$ replaced by $E$ |
| $\mathrm{wp}(S, Q)$ / $\mathrm{wlp}(S,Q)$ / $\mathrm{sp}(S,P)$ | Weakest precondition / weakest liberal precondition / strongest postcondition |
| $I, B, V$ | Invariant, guard, variant |
| $S(p,q)$ | $\sum_{t=p}^{q} A[t]$ |
| $P[j]$ | Prefix aggregate $\bigoplus_{k=1}^{j} A[k]$, with $P[0] = \mathrm{id}_\oplus$ |
| $[\phi]$ | Iverson bracket: 1 if $\phi$ holds, else 0 |
| $\#_{k : R}\, \phi$ | Count of $k$ in range $R$ where $\phi$ holds |
| $\mathrm{perm}(A, A_0)$ | $A$ is a permutation of its initial value $A_0$ |

### 0.3 Symptom → equation index

| Symptom | Check these IDs |
|---|---|
| Wrong result at loop exit | B-19, C-36, A-06, A-07 |
| Off-by-one | A-06, A-07, A-12, C-30, D-21, D-22, E-12 |
| Loop never terminates | D-02, D-03, D-24, D-21, D-22 |
| Wrong on equal keys / touching intervals | A-33, A-34, E-11, E-12 |
| Index out of bounds | A-32, B-03, B-08, C-37 |
| Element lost or duplicated | C-30, C-31, B-10 |
| Can't find an invariant | C-01 … C-09 |
| Invariant can't be maintained in $O(1)$ | C-09, C-10, F-10, F-04 |
| Missing or overlapping `if` cases | E-02, E-03, E-05, E-07 |
| Need sub-quadratic time | F-01, F-04, F-14, F-15, F-18, F-26 |
| Can't recognise the problem | G-01, G-07 … G-26 |
| Integer overflow | H-25, H-26, H-27, D-23 |
| Floating-point drift | H-24, C-14 |
| How many tests are enough? | H-14, H-15, H-16, E-27, E-28 |

---

## A. Specification & Quantifier Calculus

**When:** formalising $Pre$ and $Post$ (Phase 1), and manipulating ranges while deriving invariants and loop bodies (Phase 6). The range-splitting rules (A-06, A-07) are the most-used equations in all of Phase 6.

### A.1 Equations

| ID | Name | Equation | Planning use |
|---|---|---|---|
| A-01 | General quantification | $\bigoplus_{k : R(k)} E(k)$, $\oplus$ associative and commutative | One notation for sum, max, min, ∀, ∃, count, ∪ |
| A-02 | Empty range | $\bigoplus_{k : \text{false}} E(k) = \mathrm{id}_\oplus$ | Loop initialisation (see A.2 table) |
| A-03 | One-point rule | $\bigoplus_{k : k = e} E(k) = E(e)$ | Base of a non-empty initial range |
| A-04 | Disjoint range split | $\bigoplus_{R \vee S} E = \big(\bigoplus_R E\big) \oplus \big(\bigoplus_S E\big)$ if $R \wedge S \equiv \text{false}$ | Splitting processed vs unprocessed regions |
| A-05 | Idempotent range split | $\bigoplus_{R \vee S} E = \big(\bigoplus_R E\big) \oplus \big(\bigoplus_S E\big)$ for idempotent $\oplus$ (max, min, ∧, ∨, ∪), even if $R, S$ overlap | Overlapping windows are fine for max, fatal for sum |
| A-06 | Split off last term | $\bigoplus_{k=1}^{i} E(k) = \big(\bigoplus_{k=1}^{i-1} E(k)\big) \oplus E(i)$ | **The** maintenance step for left-to-right loops |
| A-07 | Split off first term | $\bigoplus_{k=i}^{n} E(k) = E(i) \oplus \bigoplus_{k=i+1}^{n} E(k)$ | Right-to-left loops, tail invariants |
| A-08 | Term split | $\bigoplus_R (E \oplus F) = \big(\bigoplus_R E\big) \oplus \big(\bigoplus_R F\big)$ | Computing two aggregates in one pass |
| A-09 | Distributivity | $c \otimes \bigoplus_R E = \bigoplus_R (c \otimes E)$ when $\otimes$ distributes over $\oplus$ | $c \cdot \sum x = \sum c x$; $c + \max x = \max (c + x)$ |
| A-10 | Nesting | $\bigoplus_{(j,k) : R(j) \wedge S(j,k)} E = \bigoplus_{j : R(j)} \bigoplus_{k : S(j,k)} E$ | Turning pair quantifiers into nested loops |
| A-11 | Interchange | $\bigoplus_{j} \bigoplus_{k} E(j,k) = \bigoplus_{k} \bigoplus_{j} E(j,k)$ (finite ranges) | Contribution technique (F-33) |
| A-12 | Index shift | $\bigoplus_{k=a}^{b} E(k) = \bigoplus_{k=a+c}^{b+c} E(k - c)$ | 0- vs 1-based conversion |
| A-13 | Reversal | $\bigoplus_{k=a}^{b} E(k) = \bigoplus_{k=a}^{b} E(a + b - k)$ | Processing from the right |
| A-14 | ∀ negation | $\neg \forall k : R.\ P(k) \equiv \exists k : R.\ \neg P(k)$ | Spec → counterexample witness |
| A-15 | ∃ negation | $\neg \exists k : R.\ P(k) \equiv \forall k : R.\ \neg P(k)$ | "Not found" postconditions |
| A-16 | ∀ range trading | $\forall k : R \wedge S.\ P \equiv \forall k : R.\ (S \Rightarrow P)$ | Moving conditions between range and body |
| A-17 | ∃ range trading | $\exists k : R \wedge S.\ P \equiv \exists k : R.\ (S \wedge P)$ | Same, for ∃ |
| A-18 | Count as sum | $\#_{k : R}\, \phi(k) = \sum_{k : R} [\phi(k)]$ | Counting loops are sum loops |
| A-19 | Max characterisation | $m = \max_R E \iff (\forall k : R.\ E(k) \le m) \wedge (\exists k : R.\ E(k) = m)$, $R \ne \emptyset$ | Two-part invariant for max loops |
| A-20 | Sorted (local ⇔ global) | $\forall i \in [1, n-1] : A[i] \le A[i+1] \iff \forall i < j : A[i] \le A[j]$ | Check adjacents only; use globally in proofs |
| A-21 | Permutation | $\mathrm{perm}(A, A_0) \iff \forall v : \#_k (A[k] = v) = \#_k (A_0[k] = v)$ | Frame condition for in-place algorithms |
| A-22 | Partitioned at $p$ | $\forall i < p \le j : A[i] \le A[p] \le A[j]$ | Quicksort / selection postcondition |
| A-23 | Membership | $x \in A[1..n] \iff \exists k \in [1, n] : A[k] = x$ | Search postcondition |
| A-24 | First occurrence | $r = \min(\{k : A[k] = x\} \cup \{n+1\}) \iff (\forall k < r : A[k] \ne x) \wedge (r \le n \Rightarrow A[r] = x)$ | Linear-search postcondition with sentinel answer |
| A-25 | Lower bound (sorted) | $r = \min\{k : A[k] \ge x\} \iff (\forall k < r : A[k] < x) \wedge (\forall k \ge r : A[k] \ge x)$ | Binary-search postcondition |
| A-26 | Partial vs total triple | $\{P\}\, S\, \{Q\}$ (if it terminates); $[P]\, S\, [Q]$ (and it terminates) | State which one you prove |
| A-27 | Ghost initial value | Refer to $x_0$ (value at entry) in $Post$: $s = \sum A_0[k]$ | Specs of in-place algorithms |
| A-28 | Frame condition | $\forall v \notin \mathrm{mod}(S) : v = v_0$ | Which variables the code may change |
| A-29 | Strength order | $Q_1 \Rightarrow Q_2$: $Q_1$ is stronger (admits fewer states) | Weakening $Post$ to get $I$ |
| A-30 | Rule of consequence | $P' \Rightarrow P,\ \{P\}S\{Q\},\ Q \Rightarrow Q' \;\vdash\; \{P'\}S\{Q'\}$ | Gluing proof steps |
| A-31 | Refinement | $S'$ refines $S$ iff $Pre_S \Rightarrow Pre_{S'}$ and $Pre_S \wedge Post_{S'} \Rightarrow Post_S$ | Is the optimised version a valid replacement? |
| A-32 | Definedness | $\mathrm{def}(A[i]) \equiv 1 \le i \le n$; $\mathrm{def}(a/b) \equiv b \ne 0$ | Index safety obligations |
| A-33 | Closed-interval overlap | $[a,b] \cap [c,d] \ne \emptyset \iff a \le d \wedge c \le b$ | Overlap tests (touching counts) |
| A-34 | Half-open disjointness | $[a,b) \cap [c,d) = \emptyset \iff b \le c \vee d \le a$ | Overlap tests (touching doesn't count) |
| A-35 | Segment via prefix | $S(p, q) = P[q] - P[p-1]$, $P[0] = 0$ | Range queries (needs inverse, F-04) |
| A-36 | Half-open concatenation | $[a,b) \cup [b,c) = [a,c)$, sizes $(b-a) + (c-b) = c - a$ | Region invariants without $\pm 1$ |
| A-37 | Implication as a range | $\forall k : R.\ \text{false} \iff R \equiv \text{false}$ (vacuity) | Why invariants hold on empty regions |
| A-38 | Lexicographic order | $(a_1, a_2) <_{\text{lex}} (b_1, b_2) \iff a_1 < b_1 \vee (a_1 = b_1 \wedge a_2 < b_2)$ | Multi-key comparators, lexicographic variants (D-07) |

### A.2 Identity elements (for A-02 and loop initialisation)

| $\oplus$ | $\mathrm{id}_\oplus$ | Idempotent? | Inverse? |
|---|---|---|---|
| $+$ | $0$ | No | Yes ($-x$) |
| $\times$ | $1$ | No | Yes for non-zero (fields) |
| $\max$ | $-\infty$ | Yes | No |
| $\min$ | $+\infty$ | Yes | No |
| $\wedge$ (∀) | true | Yes | No |
| $\vee$ (∃) | false | Yes | No |
| $\oplus$ (XOR) | $0$ | No | Yes (self-inverse) |
| $\cup$ | $\emptyset$ | Yes | No |
| $\cap$ | universe $U$ | Yes | No |
| $\gcd$ | $0$ | Yes | No |
| $\mathrm{lcm}$ | $1$ | Yes | No |
| concatenation | $\varepsilon$ (empty) | No | No |

### A.3 Formalisation templates

| Words in the spec | Formal pattern | IDs |
|---|---|---|
| "the total / count / best of …" | $r = \bigoplus_{k : R} E(k)$ | A-01, A-18, A-19 |
| "for every …" | $\forall k : R.\ P(k)$ | A-16 |
| "there is some …" | $\exists k : R.\ P(k)$ | A-17 |
| "the first / last position where …" | $\min$ / $\max$ of a set, with a sentinel | A-24, A-25 |
| "rearranged so that …" | property $\wedge\ \mathrm{perm}(A, A_0)$ | A-21, A-22 |
| "unchanged except …" | frame condition | A-28 |

---

## B. Hoare Logic & Weakest-Precondition Calculus

**When:** deriving each statement of the loop body (Phase 6), and writing the correctness proof (Phase 9). Read $\{P\}S\{Q\}$ as "$P \Rightarrow \mathrm{wp}(S, Q)$" (B-18).

### B.1 Equations

| ID | Name | Equation | Planning use |
|---|---|---|---|
| B-01 | Skip | $\mathrm{wp}(\textbf{skip}, Q) = Q$ | Empty branches |
| B-02 | Abort | $\mathrm{wp}(\textbf{abort}, Q) = \text{false}$ | Unreachable / error states |
| B-03 | Assignment | $\mathrm{wp}(x \leftarrow E, Q) = \mathrm{def}(E) \wedge Q[x := E]$ | Every assignment; includes index safety |
| B-04 | Simultaneous assignment | $\mathrm{wp}(x, y \leftarrow E, F;\ Q) = Q[x, y := E, F]$ | Swaps of scalars, paired updates |
| B-05 | Sequence | $\mathrm{wp}(S_1; S_2, Q) = \mathrm{wp}(S_1, \mathrm{wp}(S_2, Q))$ | Compute right-to-left through the body |
| B-06 | If–then–else | $\mathrm{wp}(\textbf{if } C\ S_1\ \textbf{else}\ S_2, Q) = (C \Rightarrow \mathrm{wp}(S_1,Q)) \wedge (\neg C \Rightarrow \mathrm{wp}(S_2,Q))$ | Two-way branches |
| B-07 | Guarded IF | $\mathrm{wp}(\textbf{if}\ [\,]_j\, C_j \to S_j\ \textbf{fi}, Q) = \big(\bigvee_j C_j\big) \wedge \bigwedge_j (C_j \Rightarrow \mathrm{wp}(S_j, Q))$ | $k$-way branches = decision table (E-01) |
| B-08 | Array assignment | $\mathrm{wp}(A[i] \leftarrow E, Q) = \mathrm{def}(i) \wedge \mathrm{def}(E) \wedge Q[A := A(i:E)]$ | Treat the whole array as the variable |
| B-09 | Array update axiom | $A(i:E)[j] = \begin{cases} E & i = j \\ A[j] & i \ne j \end{cases}$ | Simplifying B-08 (forces an aliasing case split) |
| B-10 | Swap | $\mathrm{wp}(\text{swap}\ A[i], A[j];\ Q) = Q[A := A(i : A[j])(j : A[i])]$; preserves $\mathrm{perm}$ | Partition algorithms |
| B-11 | Field update | $\mathrm{wp}(x.f \leftarrow E, Q) = Q[f := f(x : E)]$ (treat field $f$ as an array indexed by object) | Linked structures, records |
| B-12 | Monotonicity | $Q \Rightarrow R \;\vdash\; \mathrm{wp}(S,Q) \Rightarrow \mathrm{wp}(S,R)$ | Weakening targets safely |
| B-13 | Conjunctivity | $\mathrm{wp}(S, Q \wedge R) = \mathrm{wp}(S,Q) \wedge \mathrm{wp}(S,R)$ | Prove each invariant conjunct separately |
| B-14 | Disjunctivity | $\mathrm{wp}(S,Q) \vee \mathrm{wp}(S,R) \Rightarrow \mathrm{wp}(S, Q \vee R)$ (equality if $S$ deterministic) | Case-based reasoning |
| B-15 | Excluded miracle | $\mathrm{wp}(S, \text{false}) = \text{false}$ | Sanity check on derived wp |
| B-16 | sp of assignment | $\mathrm{sp}(x \leftarrow E, P) = \exists x_0 : P[x := x_0] \wedge x = E[x := x_0]$ | Forward reasoning (trace tables) |
| B-17 | sp of sequence | $\mathrm{sp}(S_1; S_2, P) = \mathrm{sp}(S_2, \mathrm{sp}(S_1, P))$ | Forward desk checks |
| B-18 | Triple ⇔ wp ⇔ sp | $\{P\}S\{Q\} \iff P \Rightarrow \mathrm{wp}(S,Q) \iff \mathrm{sp}(S,P) \Rightarrow Q$ | Choose backward (wp) or forward (sp) |
| B-19 | Loop rule (partial) | $\{I \wedge B\}\,S\,\{I\} \;\vdash\; \{I\}\ \textbf{while}\ B\ \textbf{do}\ S\ \{I \wedge \neg B\}$ | Core of every loop proof |
| B-20 | Loop rule (total) | B-19 $\;+\; I \wedge B \Rightarrow V \ge 0 \;+\; \{I \wedge B \wedge V = v\}\,S\,\{V < v\}$ | Adds termination (category D) |
| B-21 | DO as fixpoint | $H_0 = \neg B \wedge Q$; $H_{k+1} = H_0 \vee (B \wedge \mathrm{wp}(S, H_k))$; $\mathrm{wp}(\textbf{do}, Q) = \exists k : H_k$ | $H_k$ = "terminates in $\le k$ steps with $Q$" |
| B-22 | For-loop rule | $\{I(a)\}$ and $\forall i \in [a,b] : \{I(i)\}\,S_i\,\{I(i+1)\}$ $\;\vdash\; \{I(b+1)\}$ | Counted loops: no separate variant needed |
| B-23 | Invariance (frame) rule | $\{P\}S\{Q\}$ and $S$ modifies no variable of $R$ $\;\vdash\; \{P \wedge R\}S\{Q \wedge R\}$ | Carry untouched facts across statements |
| B-24 | Procedure call | $\{Pre_f[\bar p := \bar a] \wedge (\forall r : Post_f[\bar p, res := \bar a, r] \Rightarrow Q[x := r])\}\ x \leftarrow f(\bar a)\ \{Q\}$ | Using a verified helper |
| B-25 | Nondeterministic choice | $\mathrm{wp}(S_1 \,[\,]\, S_2, Q) = \mathrm{wp}(S_1,Q) \wedge \mathrm{wp}(S_2,Q)$ | "Either order works" proofs |
| B-26 | wp vs wlp | $\mathrm{wp}(S,Q) = \mathrm{wlp}(S,Q) \wedge \mathrm{wp}(S, \text{true})$ | Separate correctness from termination |
| B-27 | Termination domain | $\mathrm{wp}(S, \text{true})$ = set of states from which $S$ terminates | Where the loop is safe to run |
| B-28 | Conditional expression | $\mathrm{wp}(x \leftarrow C\,?\,E_1 : E_2,\ Q) = (C \Rightarrow Q[x := E_1]) \wedge (\neg C \Rightarrow Q[x := E_2])$ | `max`, `min`, ternaries |
| B-29 | Early return | $\mathrm{wp}(\textbf{return}\ E;\ \ldots,\ Q) = Q_{\text{ret}}[res := E]$ (code after is skipped) | Guard clauses |
| B-30 | Break | Loop exit condition becomes $I \wedge (\neg B \vee \text{brk})$; must imply $Post$ | Search loops with `break` |
| B-31 | Aliasing | $\mathrm{wp}(*p \leftarrow E, Q(*q)) = (p = q \Rightarrow Q(E)) \wedge (p \ne q \Rightarrow Q(*q))$ | Mandatory case split for pointer/array aliases |
| B-32 | Assert | $\mathrm{wp}(\textbf{assert}\ C, Q) = C \wedge Q$ | Runtime-checked invariants |
| B-33 | Assume | $\mathrm{wp}(\textbf{assume}\ C, Q) = C \Rightarrow Q$ | Documenting $Pre$ |
| B-34 | Havoc | $\mathrm{wp}(\textbf{havoc}\ x, Q) = \forall x : Q$ | Modelling unknown input / concurrency |
| B-35 | Loop as havoc + assume | $\textbf{while}$ ≈ $\textbf{assert}\ I;\ \textbf{havoc}\ \mathrm{mod};\ \textbf{assume}\ I \wedge \neg B$ | How verifiers reason about loops after the loop |
| B-36 | Invariant sufficiency | $I \wedge \neg B \Rightarrow Post$ | The exit obligation (paired with C-36) |

### B.2 Direction of reasoning

| Use | Direction | Rule IDs | Best for |
|---|---|---|---|
| Derive a statement to reach a target | Backward | B-03, B-05, B-07 | Phase 6 body derivation |
| Check what a statement produces | Forward | B-16, B-17 | Trace tables, debugging |
| Prove an existing loop | Both | B-19, B-20, B-36 | Phase 9 |

### B.3 Worked micro-derivations

| Target $Q$ | Statement | wp result | Simplifies to |
|---|---|---|---|
| $s = \sum_{k=1}^{i} A[k]$ | $s \leftarrow s + A[i]$ | $s + A[i] = \sum_{k=1}^{i} A[k]$ | $s = \sum_{k=1}^{i-1} A[k]$ (A-06) |
| $A[lo] \le x$ | $lo \leftarrow mid$ | $A[mid] \le x$ | the branch guard |
| $A[lo] \le x$ | $lo \leftarrow mid + 1$ | $A[mid+1] \le x$ | **not** implied by $A[mid] \le x$, so this is a bug |
| $m \ge e$ | $m \leftarrow \max(m, e)$ | $\max(m, e) \ge e$ | true (B-28) |
| $A[i] = v$ | $A[j] \leftarrow w$ | $A(j:w)[i] = v$ | $(i = j \Rightarrow w = v) \wedge (i \ne j \Rightarrow A[i] = v)$ (B-09) |

---

## C. Invariant Construction & Strengthening

**When:** Phase 6, step 2. C-01 to C-09 are construction techniques; C-11 to C-29 are invariants of known algorithm patterns, worth recognising on sight; C-30 to C-38 are the quality tests every invariant must pass.

### C.1 Equations

| ID | Name | Equation | Planning use |
|---|---|---|---|
| C-01 | Replace constant by variable | $Post(n) \;\to\; I \equiv Post(i) \wedge a \le i \le n$ (or $n+1$) | Default technique (T1) |
| C-02 | Accumulator form | $I \equiv r = \bigoplus_{k=1}^{i-1} E(k) \wedge 1 \le i \le n+1$ | Any aggregate loop |
| C-03 | Delete a conjunct | $Post \equiv P \wedge Q \;\to\; I \equiv P,\ B \equiv \neg Q$ | When $Post$ is "shape ∧ finished" (T2) |
| C-04 | Tail / accumulator equation | $I \equiv r \oplus F(x) = F(x_0)$ | Recursion → iteration (T3) |
| C-05 | Fast exponentiation | $I \equiv r \cdot b^{e} = B_0^{E_0}$; even $e$: $b^e = (b^2)^{e/2}$; odd $e$: $r \cdot b^e = (rb) \cdot b^{e-1}$ | Classic T3 instance; $O(\lg E_0)$ |
| C-06 | GCD | $I \equiv \gcd(a, b) = \gcd(a_0, b_0)$; $\gcd(a,b) = \gcd(b, a \bmod b)$ | Conserved-quantity invariant |
| C-07 | Regions | $A = R_1 \mathbin{+\!\!+} R_2 \mathbin{+\!\!+} U \mathbin{+\!\!+} R_3$, each $R_j$ satisfying $\phi_j$; $U$ unknown | Partition algorithms (T4) |
| C-08 | Bracket | $I \equiv P(lo) \wedge \neg P(hi) \wedge lo < hi$ | Search for a boundary (T5) |
| C-09 | Strengthening | $I' \equiv I \wedge aux = G(\text{state})$ | Body needs information $I$ doesn't carry (T6) |
| C-10 | Strengthening criterion | Gap $= \mathrm{wp}(\text{progress}, I) \setminus (I \wedge B)$; choose $G$ such that the gap is $O(1)$ from $aux$ and $aux$ updates in $O(1)$ | Deciding *what* auxiliary to add |
| C-11 | Kadane | $e = \max_{1 \le p \le i-1} S(p, i-1)$; $e' = \max(A[i], e + A[i])$; $m' = \max(m, e')$ | Max subarray in $O(n)$ |
| C-12 | Best pair difference | $mn = \min_{k < j} A[k]$; $ans' = \max(ans, A[j] - mn)$; $mn' = \min(mn, A[j])$ | $\max_{i<j}(A[j] - A[i])$ in $O(n)$ |
| C-13 | Equal-pair counting | $c = \#\{(i,j) : i < j < t,\ A[i] = A[j]\}$; $c' = c + \text{cnt}[A[t]]$ | Pair counts via a frequency map |
| C-14 | Welford running variance | $\delta = x - \bar x$; $\bar x' = \bar x + \delta/k$; $M_2' = M_2 + \delta (x - \bar x')$ | Numerically stable streaming variance |
| C-15 | Window sum | $I \equiv s = \sum_{k=l}^{r-1} A[k] \wedge l \le r$ | Sliding windows (half-open) |
| C-16 | Monotonic stack | stack values strictly decreasing $\wedge$ every popped $k$ has $nge[k]$ = the element that popped it | Next-greater / histogram |
| C-17 | Sorted two-sum exclusion | $\forall p < q : (p < lo \vee q > hi) \Rightarrow A[p] + A[q] \ne t$ | Two-pointer correctness |
| C-18 | Insertion sort | $\mathrm{sorted}(A[1..i-1]) \wedge \mathrm{perm}(A, A_0)$ | Sorted-prefix pattern |
| C-19 | Selection sort | $\mathrm{sorted}(A[1..i-1]) \wedge \forall p < i \le q : A[p] \le A[q] \wedge \mathrm{perm}$ | Sorted-and-separated prefix |
| C-20 | Bubble sort | $A[n-i+2..n]$ sorted and $\ge$ every element of $A[1..n-i+1]$ | Sorted suffix |
| C-21 | Max-heap | $\forall k \in [2, n] : A[\lfloor k/2 \rfloor] \ge A[k]$ | Heap operations |
| C-22 | BST | $\forall x \in \mathrm{left}(v) : x.key < v.key$, $\forall y \in \mathrm{right}(v) : y.key > v.key$ | Tree updates |
| C-23 | Union–find | $\mathrm{find}(x) = \mathrm{find}(y) \iff x \sim y$ in the processed edges | Connectivity, Kruskal |
| C-24 | BFS | visited $v$: $d[v] = \delta(s,v)$; queue distances lie in $\{k, k+1\}$, non-decreasing | Unweighted shortest paths |
| C-25 | Dijkstra | $\forall v \in S : d[v] = \delta(s,v)$; $\forall v \notin S$: $d[v]$ = shortest path whose interior lies in $S$ | Weighted shortest paths ($w \ge 0$) |
| C-26 | DP table | $\forall s \in \text{Filled} : T[s] = \mathrm{OPT}(s)$; Filled is closed under dependencies | DP correctness by fill order |
| C-27 | Greedy stays ahead | partial greedy solution $G_k \subseteq$ some optimal solution | Greedy correctness |
| C-28 | Semiring accumulator | $r = \bigoplus_{k < i} \bigotimes_{t \in \text{path}_k} w_t$ | Path / DP loops over semirings |
| C-29 | Bounded counter | $0 \le c \le cap$ | Resource / retry loops |
| C-30 | Conservation | $\sum_{\text{regions}} \lvert R_j\rvert = n$ (half-open: $b_k - b_0 = n$) | Off-by-one detector for region invariants |
| C-31 | Swap preserves perm | $\mathrm{perm}(A, A_0) \Rightarrow \mathrm{perm}(\mathrm{swap}(A, i, j), A_0)$ | Frame condition for swap-only algorithms |
| C-32 | Empty-range initialisability | choose init so every range in $I$ is empty; $I$ then reduces to A-02 / A-37 | Cheap initialisation |
| C-33 | Enlarge the range | $Post$ over $[1..n]$ → $I$ over $[1..i]$, $i$ grows to $n$ | Variant of C-01 for inclusive bounds |
| C-34 | Coupling invariant | $\alpha(\text{concrete state}) = \text{abstract state}$ | Data refinement: fast structure ≈ simple spec |
| C-35 | Establishable | $Pre \Rightarrow \mathrm{wp}(\text{init}, I)$ | Quality test 1 |
| C-36 | Sufficient | $I \wedge \neg B \Rightarrow Post$ | Quality test 2 |
| C-37 | Safe | $I \wedge B \Rightarrow \mathrm{def}(\text{every expression in the body})$ | Quality test 3 (index safety) |
| C-38 | Maintainable | $I \wedge B \Rightarrow \mathrm{wp}(S, I)$ with $S$ cheap | Quality test 4 |

### C.2 Technique selection table

| Shape of $Post$ | Technique | ID | Typical guard | Typical variant |
|---|---|---|---|---|
| Aggregate over $[1..n]$ | Replace constant | C-01, C-02 | $i \le n$ | $n + 1 - i$ |
| $P \wedge Q$ with $Q$ "done" | Delete conjunct | C-03 | $\neg Q$ | problem-specific |
| Recursive definition | Tail equation | C-04 | $x \ne$ base | size of $x$ |
| Rearrangement into classes | Regions | C-07 | $U \ne \emptyset$ | $\lvert U\rvert$ |
| Boundary / position | Bracket | C-08 | $hi - lo > 1$ | $hi - lo$ |
| C-01 works but maintenance costs $> O(1)$ | Strengthen | C-09, C-10 | unchanged | unchanged |

### C.3 Strengthening catalogue (what auxiliary fixes which gap)

| Target $Post$ | Gap after C-01 | Auxiliary $aux$ | Update | ID |
|---|---|---|---|---|
| Max subarray sum | best subarray ending at $i$ | best sum ending at $i-1$ | $\max(A[i], e + A[i])$ | C-11 |
| Max $A[j] - A[i]$, $i < j$ | best partner for $j$ | prefix minimum | $\min(mn, A[j])$ | C-12 |
| Number of equal pairs | partners of $A[t]$ | frequency map | $\text{cnt}[A[t]]{+}{+}$ | C-13 |
| Subarrays with sum $k$ | starts for end $j$ | map of prefix-sum counts | $\text{cnt}[P[j]]{+}{+}$ | F-04, F-08 |
| Variance | new squared deviation | $(\bar x, M_2, k)$ | Welford | C-14 |
| Longest increasing subsequence | best predecessor | tails array (min tail per length) | binary search replace | — |
| Next greater element | answer for future elements | monotonic stack | push/pop | C-16 |

### C.4 Invariant quality test table

| Test | ID | Fails when | Repair |
|---|---|---|---|
| Establishable | C-35 | $I$ too strong for a cheap init | Weaken, or use empty/one-point ranges (A-02, A-03) |
| Sufficient | C-36 | $I$ too weak | Strengthen toward $Post$ |
| Safe | C-37 | Body indexes outside the ranges $I$ guarantees | Add range conjuncts |
| Maintainable | C-38 | Restoring $I$ needs $> O(1)$ | Strengthen (C-09, C-10) |

---

## D. Termination, Variants & Progress

**When:** Phase 6, step 5 (choosing $V$), and Phase 9 (bounding iterations). Every loop needs one variant; every branch must decrease it.

### D.1 Equations

| ID | Name | Equation | Planning use |
|---|---|---|---|
| D-01 | Variant | $V : \text{State} \to (W, <)$, with $<$ well-founded (no infinite descending chain) | Usually $W = \mathbb{N}$ |
| D-02 | Bounded below | $I \wedge B \Rightarrow V \ge 1$ (or $V > 0$) | Variant can't go negative inside the loop |
| D-03 | Strict decrease | $\{I \wedge B \wedge V = v\}\ S\ \{V < v\}$ | Checked per branch |
| D-04 | Iteration bound | $\#\text{iter} \le V_0$ ($V \in \mathbb{N}$, decrease $\ge 1$) | Cost bound |
| D-05 | Decrease by $d$ | $\#\text{iter} \le \lceil V_0 / d \rceil$ | Stepping by $d$ |
| D-06 | Multiplicative decrease | $V' \le cV$, $0 < c < 1$ $\Rightarrow$ $\#\text{iter} \le \lceil \log_{1/c} V_0 \rceil + 1$ | Halving loops: $\lceil \lg(n+1) \rceil$ |
| D-07 | Lexicographic variant | $(V_1', V_2') <_{\text{lex}} (V_1, V_2)$ (A-38) | Outer/inner progress in one loop |
| D-08 | Lexicographic bound | $\#\text{iter} \le \prod_j \lvert \mathrm{range}(V_j) \rvert$ | Worst-case count for D-07 |
| D-09 | Multiset ordering | Replace one element by any finite number of smaller ones ⇒ decrease (Dershowitz–Manna) | Worklists that split tasks |
| D-10 | Bracket variant | $V = hi - lo$ | Binary search |
| D-11 | Two forward pointers | $V = 2(n+1) - l - r$, each step increments $l$ or $r$ | Sliding window: $\le 2n$ steps |
| D-12 | Euclid | $V = b$; $b' = a \bmod b < b$; steps $= O(\log_\varphi b)$ (Lamé) | Worst case: consecutive Fibonacci numbers |
| D-13 | Bisection on reals | $\#\text{iter} = \left\lceil \lg \frac{hi_0 - lo_0}{\varepsilon} \right\rceil$ | Numeric search to precision $\varepsilon$ |
| D-14 | Lattice fixpoint | Monotone updates on a lattice of height $h$ with $N$ variables ⇒ $\le hN$ updates | Dataflow, closure computations |
| D-15 | Bounded re-entry worklist | each item enters $\le k$ times ⇒ $\le kn$ iterations | BFS ($k=1$), Bellman–Ford queue |
| D-16 | Potential decrease | $\Phi \ge 0$; each inner step $\Delta \Phi \le -1$; outer step $\Delta\Phi \le c$ ⇒ total inner $\le \Phi_0 + cn$ | Amortised nested loops |
| D-17 | Monotone inner pointer | inner pointer never moves back ⇒ total inner iterations $\le n$ | Two-pointer nested loops are $O(n)$ |
| D-18 | Recursion measure | $\mu(\text{args}') < \mu(\text{args})$ on every recursive call | Recursive termination |
| D-19 | Recursion depth | depth $\le \mu_0$ | Stack-size planning |
| D-20 | Divide-and-conquer depth | depth $= \lceil \log_b n \rceil$ | Splitting by factor $b$ |
| D-21 | Smallest-case check | at the minimum $V$ admitted by $B$, every branch still gives $\Delta V \le -1$ | Catches infinite loops at size 2 |
| D-22 | Midpoint direction | branch sets $lo \leftarrow mid$ ⇒ need $mid > lo$ ⇒ $mid = lo + \lceil (hi - lo)/2 \rceil$; branch sets $hi \leftarrow mid$ ⇒ need $mid < hi$ ⇒ $mid = lo + \lfloor (hi-lo)/2 \rfloor$ | Choosing floor vs ceiling |
| D-23 | Overflow-safe midpoint | $mid = lo + \lfloor (hi - lo)/2 \rfloor$ | Avoids $lo + hi \ge 2^{w-1}$ |
| D-24 | Per-branch progress | $\forall j : \Delta V_j \le -1$ | One row of the branch table (E-29) |
| D-25 | No progress → no termination | some branch with $\Delta V_j = 0$ reachable infinitely often ⇒ possible non-termination | Spotting "retry" bugs |
| D-26 | Region variant | $V = \lvert U \rvert$ (unknown region size) | Partition loops |
| D-27 | DP fill | steps $= \#\text{states}$; each state computed once | Termination and cost of DP |
| D-28 | BFS | $\le \lvert V\rvert$ dequeues, $\le \lvert E\rvert$ (directed) or $2\lvert E\rvert$ (undirected) edge scans | Graph traversal bound |
| D-29 | Dijkstra | $\lvert V\rvert$ extract-min + $\le \lvert E\rvert$ decrease-key | Heap cost $O((V+E)\lg V)$ |
| D-30 | Union–find | $m$ operations in $O(m\,\alpha(n))$ | Effectively linear |
| D-31 | Exponential search | $\le 2\lceil \lg i \rceil + 1$ comparisons to find position $i$ | Unbounded search |
| D-32 | Interpolation search | $O(\lg\lg n)$ expected (uniform keys), $O(n)$ worst | When keys are uniform |
| D-33 | Fixed retry budget | $\#\text{attempts} \le R$ ⇒ variant $R - \text{attempts}$ | Bounded retries |
| D-34 | Unknown-termination warning | no variant found (e.g. Collatz-like updates) ⇒ add an explicit bound or prove a variant | Don't ship loops without D-01 |

### D.2 Variant selection table

| Loop pattern | Variant | Bound | IDs |
|---|---|---|---|
| Index $i$ from 1 to $n$ | $n + 1 - i$ | $n$ | D-04 |
| Index step $d$ | $n + 1 - i$ | $\lceil n/d \rceil$ | D-05 |
| Bracket halving | $hi - lo$ | $\lceil \lg(n+1) \rceil$ | D-06, D-10 |
| Region partition | $\lvert U\rvert$ | $n$ | D-26 |
| Two pointers forward | $2(n+1) - l - r$ | $2n$ | D-11, D-17 |
| Two pointers converging | $hi - lo$ | $n$ | D-10 |
| Nested with monotone inner pointer | potential | $O(n)$ total | D-16, D-17 |
| Worklist | unvisited count, or multiset | $kn$ | D-09, D-15 |
| Recursion | measure $\mu$ | depth $\mu_0$ | D-18, D-19 |

### D.3 Smallest-case table (apply D-21)

| Algorithm | Guard | Minimum $V$ admitted | Check |
|---|---|---|---|
| Bracket binary search | $hi - lo > 1$ | $V = 2$ | $mid = lo + 1$: both branches give $V = 1$ ✓ |
| Closed binary search ($lo \le hi$, $lo \leftarrow mid + 1$, $hi \leftarrow mid - 1$) | $lo \le hi$ | $V = hi - lo + 1 = 1$ | Both branches give $V = 0$ ✓ |
| Half-open with $lo \leftarrow mid$ and floor midpoint | $lo < hi$ | $V = 1$ | $mid = lo$, so $lo \leftarrow mid$ gives $\Delta V = 0$ ✗ (use D-22) |
| Dutch flag | $mid \le hi$ | $V = 1$ | Every branch gives $\Delta V = -1$ ✓ |

---

## E. Branch Logic & Case Analysis

**When:** Phase 6, step 8. You need this whenever one restoring statement can't re-establish $I$ in every state. Branches are planned as a decision table whose rows are the predicates the wp calculation depends on ([Phase 6 in Depth: Deriving Code from the Invariant](04-invariant-to-code.md) §8).

### E.1 Equations

| ID | Name | Equation | Planning use |
|---|---|---|---|
| E-01 | Guarded IF = decision table | $\mathrm{wp}(\textbf{if}\,[\,]_j C_j \to R_j\,\textbf{fi}, I) = \big(\bigvee_j C_j\big) \wedge \bigwedge_j (C_j \Rightarrow \mathrm{wp}(R_j, I))$ | One rule per guard; one obligation per rule |
| E-02 | Completeness | $I \wedge B \Rightarrow \bigvee_j C_j$ | No state without a branch |
| E-03 | Exclusiveness (Unique policy) | $\forall j \ne k : I \wedge B \wedge C_j \wedge C_k \equiv \text{false}$ | Deterministic, order-independent code |
| E-04 | Overlap tolerance (Any policy) | $C_j \wedge C_k$ satisfiable is fine if both $R_j$ and $R_k$ restore $I$ there | Simplifies guards when both actions are valid |
| E-05 | Effective guard of an `else if` chain | $C'_j = C_j \wedge \bigwedge_{k < j} \neg C_k$ | What each branch actually runs under (First policy) |
| E-06 | Effective `else` guard | $C'_{\text{else}} = \bigwedge_{k} \neg C_k$ | The else-branch obligation must use this |
| E-07 | Coverage sum | $\sum_j \mathrm{cov}(r_j) = R_C$ | Arithmetic completeness check |
| E-08 | Rule coverage | $\mathrm{cov}(r) = \prod_{i \in \Delta(r)} \lvert D_i\rvert$ | Dashes multiply coverage |
| E-09 | Full rule count | $R = \prod_i \lvert D_i \rvert$ | Size of the full proof table |
| E-10 | Feasible rules under the invariant | $R_C = \lvert\{x \in \prod D_i : I \wedge B \text{ satisfiable with } x\}\rvert$ | Impossible rows removed by $I$ |
| E-11 | Trichotomy | $x < y \;\dot\vee\; x = y \;\dot\vee\; x > y$ (exactly one) | Three-way branches |
| E-12 | Boundary placement | $x \le y \equiv x < y + 1$ (integers); $x < y \equiv \neg(x \ge y)$ | Deciding which side owns equality |
| E-13 | Parity split | $n = 2\lfloor n/2 \rfloor + (n \bmod 2)$ | Fast exponentiation, pairing |
| E-14 | Emptiness split | $lo \le mid \Rightarrow (lo = mid \;\dot\vee\; lo < mid)$ | Proof-only cases (Dutch flag $r_{1a}/r_{1b}$) |
| E-15 | Aliasing split | $i = j \;\dot\vee\; i \ne j$ | Required by B-09, B-31 |
| E-16 | Sign split | $x < 0 \;\dot\vee\; x = 0 \;\dot\vee\; x > 0$ | Numeric updates |
| E-17 | Branch-free max/min | $\max(a,b) = \frac{a + b + \lvert a - b\rvert}{2}$, $\min(a,b) = \frac{a + b - \lvert a - b\rvert}{2}$ | Removing branches; proof by sign split |
| E-18 | Branch merge | $(C \wedge \phi \to R) \text{ and } (\neg C \wedge \phi \to R) \;\equiv\; (\phi \to R)$ | Reduction (dash) in the action table |
| E-19 | Guard simplification under the invariant | if $I \Rightarrow (C \Leftrightarrow C')$, test the cheaper $C'$ | Sweep: $\neg\text{overlap} \to b.s > cur.e$ |
| E-20 | Dead branch | $I \wedge B \wedge C_j \equiv \text{false}$ ⇒ remove $R_j$ | Unreachable code |
| E-21 | Proof table ⊇ action table | $\#\text{proof cases} \ge \#\text{action rules}$; equal coverage sum | Keep the full table for proofs |
| E-22 | Nested to flat | `if C1 (if C2 A else B) else D` ≡ rules $(Y,Y)\!\to\! A$, $(Y,N)\!\to\! B$, $(N,-)\!\to\! D$; $\mathrm{cov}$: $1+1+2 = 4$ | Checking nested code with a flat table |
| E-23 | Expected branch cost | $E[c] = \sum_j P(C'_j)\, c_j$ | Cost of the body |
| E-24 | Sequential test ordering (Smith's rule) | exclusive tests, first-true wins: order ascending by $c_j / p_j$; expected cost $\sum_j c_j \sum_{k \ge j} p_k$ | Ordering an `else if` chain |
| E-25 | AND ordering | $\frac{c_p}{1 - P_p} < \frac{c_q}{1 - P_q}$ ⇒ test $p$ first | Short-circuit `&&` |
| E-26 | OR ordering | $\frac{c_p}{P_p} < \frac{c_q}{P_q}$ ⇒ test $p$ first | Short-circuit `\|\|` |
| E-27 | MC/DC tests | $\ge n + 1$ for $n$ conditions | Condition-level test planning |
| E-28 | Boundary tests per comparison | 3 tests: $x = y - 1,\ y,\ y + 1$ | Catches $<$ vs $\le$ |
| E-29 | Branch table obligations | per rule: $I \wedge B \wedge C'_j \Rightarrow \mathrm{wp}(R_j, I)$ and $\Delta V_j \le -1$ | The two extra rows of every branch table |
| E-30 | Conservation per branch | $\sum_{\text{regions}} \Delta\lvert R\rvert = 0$ in every column | Element-loss check |
| E-31 | Branchless select | $x = b \cdot E_1 + (1 - b) \cdot E_2$, $b \in \{0,1\}$ | Same wp as B-28 |
| E-32 | Misprediction cost | $T \approx n(c_{\text{base}} + \min(p, 1-p)\, c_{\text{miss}})$ for an unpredictable binary branch | When E-31 pays off |
| E-33 | Three-valued guard | under NULL, $C$ may be $U$: guards must cover $\{T, F, U\}$ | Nullable data paths |
| E-34 | Enum switch completeness | handled cases $= \lvert D\rvert$, or an explicit default with a stated policy | Extended-entry completeness |

### E.2 Branch table template (copy for each loop body)

| | $r_1$ | $r_2$ | $r_3$ |
|---|---|---|---|
| Condition $c_1$ | | | |
| Condition $c_2$ (proof-only?) | | | |
| Effective guard $C'_j$ (E-05) | | | |
| Statements $R_j$ | | | |
| Obligation $I \wedge B \wedge C'_j \Rightarrow \mathrm{wp}(R_j, I)$ | ✓/✗ | | |
| $\Delta V_j$ (D-24) | | | |
| Region $\Delta$s sum to 0 (E-30) | | | |
| $\mathrm{cov}(r_j)$ (E-08) | | | |
| $P(C'_j)$ and cost (E-23) | | | |

**Completeness:** $\sum \mathrm{cov} = R_C$ (E-07).

### E.3 Worked branch table: two-pointer sorted two-sum

Invariant C-17. Guard $lo < hi$. Variant $hi - lo$ (D-10).

| | $r_1$ | $r_2$ | $r_3$ |
|---|---|---|---|
| $A[lo] + A[hi]$ vs $t$ | $<$ | $=$ | $>$ |
| Statements | $lo \leftarrow lo + 1$ | return $(lo, hi)$ | $hi \leftarrow hi - 1$ |
| Obligation | $\forall q \le hi : A[lo] + A[q] \le A[lo] + A[hi] < t$, so every pair using $lo$ is excluded ✓ | found ✓ | $\forall p \ge lo : A[p] + A[hi] \ge A[lo] + A[hi] > t$, so every pair using $hi$ is excluded ✓ |
| $\Delta V$ | $-1$ | exit | $-1$ |
| $\mathrm{cov}$ | 1 | 1 | 1 |

$\sum \mathrm{cov} = 3$ = the trichotomy domain (E-11) ✓.

---

## F. Insight Algebra: Redundancy, Decomposition & Structure

**When:** Phase 4. Start with F-01 to name the factor to remove, then scan F-04 to F-38 for an identity that removes it. Each equation is a reusable insight.

### F.1 Equations

| ID | Name | Equation | Planning use |
|---|---|---|---|
| F-01 | Redundancy product | $T_{\text{brute}} = N \times K \times C$ | Name the factor to attack |
| F-02 | Quantifier reduction | $\bigoplus_{y \in \text{All}(x)} f = \bigoplus_{y \in \text{Rel}(x)} f$, $\lvert\text{Rel}\rvert \ll \lvert\text{All}\rvert$ | What every lemma proves |
| F-03 | Speed-up | $\sigma = T_{\text{brute}}(n_{\max}) / T_{\text{new}}(n_{\max})$ | Is the insight worth it? |
| F-04 | Prefix sums | $P[j] = \sum_{k \le j} A[k]$; $S(p,q) = P[q] - P[p-1]$ | $O(1)$ range sum (needs an inverse) |
| F-05 | 2D prefix sums | $S = P[x_2][y_2] - P[x_1 - 1][y_2] - P[x_2][y_1 - 1] + P[x_1 - 1][y_1 - 1]$ | $O(1)$ rectangle sum (inclusion–exclusion) |
| F-06 | Difference array | $D[i] = A[i] - A[i-1]$; add $c$ on $[l, r]$: $D[l] \mathrel{+}= c,\ D[r+1] \mathrel{-}= c$; $A = $ prefix sum of $D$ | $O(1)$ range updates, batched |
| F-07 | Prefix XOR | $X[q] \oplus X[p-1] = \bigoplus_{k=p}^{q} A[k]$ | XOR is self-inverse |
| F-08 | Modular prefix | $k \mid S(p,q) \iff P[q] \equiv P[p-1] \pmod k$ | Divisible-sum subarrays |
| F-09 | Equal-pair count | $\#\{i < j : A[i] = A[j]\} = \sum_v \binom{c_v}{2}$ | Counting with frequencies |
| F-10 | $(\max,+)$ distributivity | $\max(a, b) + c = \max(a + c,\ b + c)$ | Kadane, Viterbi, longest paths |
| F-11 | $(\min,+)$ composition | $d(i,j) = \min_k \big(d(i,k) + d(k,j)\big)$ | Shortest paths, DP over splits |
| F-12 | Horner | $\sum_{i=0}^{n} a_i x^i = (\cdots((a_n x + a_{n-1})x + a_{n-2})\cdots)x + a_0$ | $n$ multiplications instead of $O(n^2)$ |
| F-13 | Rolling hash | $H_{i+1} = \big((H_i - s_i b^{m-1})\, b + s_{i+m}\big) \bmod p$ | $O(1)$ window hash |
| F-14 | Monotone predicate | $P(x) \Rightarrow P(x+1)$ ⇒ binary search over $[L, R]$ in $\lceil \lg(R - L + 1) \rceil$ checks | "Minimise the max" problems |
| F-15 | Monotone optimum | $j^*(i) \le j^*(i+1)$ ⇒ two pointers in $O(n)$ instead of $O(n^2)$ | Sliding optimum |
| F-16 | Monge / quadrangle inequality | $A[i,j] + A[i',j'] \le A[i,j'] + A[i',j]$ for $i < i',\ j < j'$ ⇒ row optima are monotone | Knuth / SMAWK / divide-and-conquer DP speed-ups |
| F-17 | Convex hull trick | $\min_j (m_j x + b_j)$ is the lower envelope of lines (concave piecewise linear) | DP transitions of linear form |
| F-18 | Domination | $z$ after $y$ with $z \ge y$ ⇒ $y$ is never a future "previous greater" answer; each element is pushed/popped once ⇒ $\le 2n$ ops | Monotonic stack/deque |
| F-19 | Exchange inequality (Smith's rule) | $i$ before $j$ is no worse iff $p_i w_j \le p_j w_i$ ⇒ sort by $p/w$ ascending | Greedy ordering proofs |
| F-20 | Greedy choice | $\exists\, \mathrm{OPT} \ni g$ (the greedy choice) | First greedy lemma |
| F-21 | Optimal substructure | $\mathrm{OPT}(x) = \bigoplus_{c} \big(\mathrm{cost}(c) \otimes \mathrm{OPT}(\mathrm{sub}(x, c))\big)$ | DP recurrence shape |
| F-22 | Overlap ratio | $\rho = \#\text{calls} / \#\text{distinct subproblems}$; memoisation gain $\approx \rho$ | Is DP worth it? |
| F-23 | Sweep events | $2n$ events; state changes by $\pm 1$; answer $= \max$ (or $\sum$) over the prefix | Interval problems |
| F-24 | Coordinate compression | map values to ranks $0..d-1$, $d \le n$ | Makes bounded-value techniques apply |
| F-25 | Meet in the middle | $2^n \to O(2^{n/2} \cdot n)$ via two halves + sort/merge | Subset problems, $n \le 40$ |
| F-26 | Square-root decomposition | cost $n/b + b$ minimised at $b = \sqrt n$ ⇒ $O(\sqrt n)$ per operation | Mixed updates and queries |
| F-27 | General balancing | $\frac{a}{b} + cb$ minimised at $b^* = \sqrt{a/c}$, value $2\sqrt{ac}$ | Block, bucket, batch sizing |
| F-28 | Bit parallelism | $n$-bit operations in $\lceil n / w \rceil$ word operations | Bitset DP: $O(nW/w)$ |
| F-29 | Burnside (symmetry) | $\#\text{orbits} = \frac{1}{\lvert G\rvert} \sum_{g \in G} \lvert \mathrm{Fix}(g) \rvert$ | Counting up to symmetry |
| F-30 | Conserved quantity | $\Phi(\text{move}(s)) = \Phi(s)$ for every move ⇒ unreachable if $\Phi$ differs | Impossibility in $O(1)$ |
| F-31 | Pigeonhole on prefixes | $n+1$ prefix sums mod $n$ ⇒ two are equal ⇒ some subarray sum is divisible by $n$ | Existence guarantees |
| F-32 | Linearity of expectation | $E[\sum X_i] = \sum E[X_i]$ | Decompose expected costs |
| F-33 | Contribution technique | $\sum_{\text{subarrays}} \sum_{k} A[k] = \sum_k A[k] \cdot k(n - k + 1)$ | Swap sum order (A-11) |
| F-34 | Sum of subarray minima | $\sum_i A[i] \cdot (i - L_i)(R_i - i)$, with $L_i$ = previous strictly smaller, $R_i$ = next smaller-or-equal | Contribution + monotonic stack |
| F-35 | Complement lookup | pair $(x, y)$ with $x + y = t$ ⇔ $t - x \in \text{seen}$ | Hashing replaces a scan |
| F-36 | Complement counting | $\lvert \text{good}\rvert = \lvert \text{all}\rvert - \lvert \text{bad}\rvert$ | When "bad" is easier to count |
| F-37 | Inclusion–exclusion | $\lvert \bigcup A_i\rvert = \sum_{\emptyset \ne J} (-1)^{\lvert J\rvert+1} \lvert \bigcap_J A_j\rvert$ | Counting with overlapping conditions |
| F-38 | Decomposability test | $F(X \cup Y) = G(F(X), F(Y))$ with $\lvert\text{state}\rvert = O(1)$ | Can it be streamed, parallelised, windowed? |

### F.2 Factor → insight lookup

| Factor to remove (F-01) | First identities to try |
|---|---|
| $C$ (cost per check) | F-04 … F-08, F-12, F-13 (precompute / incremental) |
| $K$ (candidates per unit) | F-14, F-15, F-16, F-18, F-35 (monotonicity, domination, lookup) |
| $N$ (number of units) | F-21, F-22 (DP), F-25 (meet in the middle), F-29 (symmetry) |
| Whole product | F-23 (sweep), F-33 (contribution), F-38 (decomposition) |

### F.3 Algebraic property → enabled identity

| Property of $\oplus$ | Enables | IDs |
|---|---|---|
| Inverse ($a \ominus a = \mathrm{id}$) | Prefix subtraction, $O(1)$ windows | F-04, F-07, F-08, F-13 |
| Idempotence | Overlapping ranges (sparse tables) | A-05 |
| Distributivity of $\otimes$ over $\oplus$ | Factoring, semiring DP | F-10, F-11, F-12 |
| Associativity only | Segment trees, two-stack windows | F-38 |
| Monotonicity | Binary search, two pointers | F-14, F-15 |
| Convexity / Monge | Optimum-index monotonicity | F-16, F-17 |

---

## G. Problem Modelling & Reductions

**When:** Phase 4, before and alongside F. The goal is to restate the problem so that it **matches a known problem**: either a known algorithm applies directly, or the structure (order, graph, monotonicity) needed by F becomes visible.

### G.1 Equations

| ID | Name | Equation | Planning use |
|---|---|---|---|
| G-01 | Canonical statement | Given $X$, find $Y \in \mathcal{F}(X)$ optimising $f(Y)$, subject to $C(X, Y)$ | Forces objects, objective and constraints to be explicit |
| G-02 | Reduction correctness | $\forall x : g\big(\mathrm{Sol}_B(f(x))\big) \in \mathrm{Sol}_A(x)$ | Solving $A$ with $B$'s algorithm |
| G-03 | Reduction cost | $T_A(n) = T_f(n) + T_B(\lvert f(x)\rvert) + T_g(\lvert y\rvert)$ | Total cost via $B$ |
| G-04 | Size blow-up | $\lvert f(x)\rvert = O(h(n))$; feasible iff $T_B(h(n_{\max})) \le$ budget | e.g. interval graph: up to $\binom{n}{2}$ edges |
| G-05 | Polynomial reduction | $A \le_p B$: $B \in \mathrm{P} \Rightarrow A \in \mathrm{P}$; $A$ NP-hard $\Rightarrow B$ NP-hard | Tractability direction |
| G-06 | Transitivity | $A \le_p B \wedge B \le_p C \Rightarrow A \le_p C$ | Chaining reductions |
| G-07 | Interval as a 2D point | $[s, e] \mapsto (s, e)$ with $s \le e$; $[s,e]$ overlaps $[a,b]$ iff $s \le b \wedge e \ge a$ (a quadrant) | Interval queries → 2D range queries |
| G-08 | Event encoding | $\text{count}(t) = \sum_i [s_i \le t] - \sum_i [e_i < t]$ | Overlap depth, sweep |
| G-09 | Interval graph | $E = \{(i,j) : I_i \cap I_j \ne \emptyset\}$; components ↔ merged hulls | Merge = components without materialising $E$ |
| G-10 | Relation → graph | $E = \{(u, v) : u R v\}$ | Any binary relation becomes a graph |
| G-11 | DAG ordering | topological order exists ⇔ no cycle; $1 \le \#\text{orders} \le n!$ | Dependency problems |
| G-12 | Shortest path | $d(v) = \min_{(u,v) \in E} d(u) + w(u,v)$, $d(s) = 0$ | Cheapest sequence of transitions |
| G-13 | Critical path | $L(v) = \max_{(u,v)} L(u) + w(u,v)$ on a DAG | Makespan with unlimited workers |
| G-14 | Matching ↔ flow | bipartite max matching = max flow with unit capacities $s \to L \to R \to t$ | Assignment problems |
| G-15 | Max-flow min-cut | $\max \lvert f\rvert = \min_{(S,T)} c(S,T)$ | Throughput = bottleneck; certificate |
| G-16 | König | bipartite: max matching $=$ min vertex cover | Covering problems |
| G-17 | 2-SAT | clause $(a \vee b)$ ↦ edges $\neg a \to b$, $\neg b \to a$; unsatisfiable iff $x$ and $\neg x$ share an SCC | Pairwise boolean constraints in $O(n+m)$ |
| G-18 | Difference constraints | $x_j - x_i \le c$ ↦ edge $i \to j$ weight $c$; feasible iff no negative cycle; $x = $ shortest distances | Scheduling and timing constraints |
| G-19 | Deadline feasibility (EDF) | feasible on one machine (all released at 0) iff $\forall t : \sum_{d_j \le t} p_j \le t$ (check at deadlines) | Sort by deadline |
| G-20 | Interval scheduling | max non-overlapping = greedy by earliest finish | Selecting activities |
| G-21 | Interval partitioning | min rooms $=$ max overlap depth (G-08) | Resource count |
| G-22 | Knapsack | $K[i][w] = \max(K[i-1][w],\ K[i-1][w - w_i] + v_i)$; $O(nW)$ pseudo-polynomial | Budgeted selection |
| G-23 | Subset-sum bitset | $\text{reach} \leftarrow \text{reach} \mid (\text{reach} \ll a_i)$; $O(nS/w)$ | Fast feasibility (F-28) |
| G-24 | Prefix function | $\pi[i] = \max\{k < i : s[1..k] = s[i-k+1..i]\}$ | Pattern matching in $O(n + m)$ |
| G-25 | Edit distance as a grid DAG | $D[i][j] = \min(D[i-1][j] + 1,\ D[i][j-1] + 1,\ D[i-1][j-1] + [x_i \ne y_j])$ | Alignment = shortest path |
| G-26 | LCS as a grid DAG | longest path with diagonal edges of weight $[x_i = y_j]$ | Similarity = longest path |
| G-27 | Question type | decision ≤ search ≤ optimisation; counting may be #P-hard; enumeration $\Omega(\text{output})$ | Classify before choosing |
| G-28 | Bijective counting | $\lvert A\rvert = \lvert B\rvert$ if $\exists$ bijection | Count an easier structure |
| G-29 | Optimisation via decision | $T_{\text{opt}} = T_{\text{dec}} \cdot \lceil \lg(R) \rceil$ for answer range $R$ (needs F-14) | Binary search on the answer |
| G-30 | LP relaxation bound | $\mathrm{OPT}_{LP} \le \mathrm{OPT}_{IP}$ (minimisation) | Lower bounds, approximation |
| G-31 | Weak duality | primal objective $\ge$ dual objective (min primal) | Optimality certificates |
| G-32 | Equivalence closure | groups $=$ components of the "same as" pairs; union–find $O(m\,\alpha(n))$ | Dedup / merge entities |
| G-33 | State-space graph | vertices $=$ states, edges $=$ moves; $\lvert V\rvert = \prod \lvert\mathrm{dom}(v)\rvert$ | Puzzles, protocols → BFS |
| G-34 | Model fit | model algorithm cost at $n_{\max}$ $\le B$ ([Algorithm Selection and Dynamic-Programming Tables](../04-algorithm-selection/01-algorithm-selection-and-dp-tables.md) §2) | Accept or reject the model |

### G.2 Domain pattern → model lookup

| Domain phrasing | Model | IDs |
|---|---|---|
| "overlapping bookings / sessions" | Intervals, events | G-07, G-08, G-09 |
| "how many rooms / servers at peak" | Max overlap depth | G-21 |
| "most jobs we can fit" | Interval scheduling | G-20 |
| "meet all deadlines" | EDF feasibility | G-19 |
| "A must happen before B" | DAG, topological order | G-11, G-13 |
| "cheapest / fastest route" | Shortest path | G-12 |
| "assign workers to tasks" | Bipartite matching / flow | G-14, G-15 |
| "these records are the same entity" | Equivalence closure | G-32 |
| "x must be at most c after y" | Difference constraints | G-18 |
| "choose items within a budget" | Knapsack | G-22, G-23 |
| "similar strings" | Edit distance / LCS | G-25, G-26 |
| "either A or B must hold, pairwise" | 2-SAT | G-17 |
| "reach a target configuration" | State-space BFS | G-33 |

### G.3 Model acceptance table

| Check | Equation | Pass |
|---|---|---|
| Correct | G-02 holds on the example table | ☐ |
| Affordable | G-03 with G-04 at $n_{\max}$ $\le B$ | ☐ |
| Right question type | G-27 | ☐ |
| Not harder than needed | No NP-hard model for a polynomial problem (G-05) | ☐ |
| Certificate available | G-15 / G-31 dual for self-checking | ☐ |

---

## H. Cost, Bookkeeping & Verification

**When:** costing the insight (Phase 4 exit), proving cost (Phase 9), and sizing verification (Phase 8).

### H.1 Equations

| ID | Name | Equation | Planning use |
|---|---|---|---|
| H-01 | Line cost | $T(n) = \sum_i c_i\, t_i$ | Exact accounting |
| H-02 | Loop cost | $T_{\text{loop}} \le V_0 \cdot \max(\text{body cost})$ | From the variant (D-04) |
| H-03 | Triangular nesting | $\sum_{i=1}^{n} \sum_{j=1}^{i} 1 = \frac{n(n+1)}{2}$ | $j \le i$ loops |
| H-04 | Strict pairs | $\sum_{i=1}^{n} (n - i) = \binom{n}{2}$ | $i < j$ loops |
| H-05 | Geometric shrink | $\sum_{k \ge 0} n / 2^k < 2n$ | Halving work |
| H-06 | Harmonic | $\sum_{i=1}^{n} \lfloor n / i \rfloor \approx n \ln n$ | Sieve-like loops, multiples |
| H-07 | Master theorem | $T = aT(n/b) + f$; compare $f$ with $n^{\log_b a}$ | Recursive cost |
| H-08 | Potential | $\hat c_i = c_i + \Phi_i - \Phi_{i-1}$, $\sum c_i \le \sum \hat c_i$ if $\Phi_m \ge \Phi_0$ | Amortised bounds |
| H-09 | Push/pop aggregate | each element pushed $\le 1$, popped $\le 1$ ⇒ $\le 2n$ stack ops | Monotonic stacks (F-18) |
| H-10 | Two-pointer aggregate | $\le 2n$ pointer moves (D-11) | Windows |
| H-11 | Expected body cost | $E[c] = \sum_j P(C'_j)\, c_j$ | Branchy bodies (E-23) |
| H-12 | Budget check | $T(n_{\max}) \le B = r \cdot t$, $r \approx 10^8$/s | Accept the plan |
| H-13 | Memory | $\text{bytes} = \#\text{cells} \times \text{size}$; rolling DP keeps $k+1$ rows | Space budget |
| H-14 | Random-test miss probability | $P(\text{miss}) = (1 - p)^m \le e^{-pm}$ | Limits of random testing |
| H-15 | Tests for confidence | $m \ge \ln(1/\delta)/p$ | Sizing the differential test |
| H-16 | Small-scope size | $\lvert\text{inputs}\rvert = v^n$ (arrays), $n!$ (perms), $\binom{m+2}{2}^n$ (intervals on $[0,m]$) | Exhaustive verification feasibility |
| H-17 | All sizes up to $n$ | $\sum_{k=0}^{n} v^k = \frac{v^{n+1} - 1}{v - 1}$ | Exhaustive over all lengths |
| H-18 | Branch coverage | $\frac{\#\text{branches executed}}{\#\text{branches}}$ | Target 1.0 for the loop body |
| H-19 | Rule coverage | $\frac{\#\text{decision rules tested}}{\#\text{rules}}$ | One test per branch-table rule |
| H-20 | Mutation score | $\frac{\#\text{mutants killed}}{\#\text{non-equivalent mutants}}$ | Do tests detect `<`→`<=`? |
| H-21 | Runtime invariant-check cost | overhead $= q \cdot \mathrm{cost}(I) \cdot \#\text{iter}$ for sampling rate $q$ | Asserting $I$ in debug builds |
| H-22 | Proof obligation count | per loop: 4 (init, maint, exit, termination) + 1 per extra branch | Proof effort estimate |
| H-23 | Oracle independence | $P(\text{both wrong identically}) \ll P(\text{one wrong})$ only if implementations are independent | Brute force must not share code |
| H-24 | Summation error | naive: $\lvert \hat s - s\rvert \le \gamma_{n-1} \sum \lvert x_i\rvert$, $\gamma_k = \frac{k\varepsilon}{1 - k\varepsilon}$; Kahan: $\le (2\varepsilon + O(n\varepsilon^2)) \sum \lvert x_i\rvert$ | Floating-point accumulators |
| H-25 | Integer range | every intermediate $\lvert x\rvert < 2^{w-1}$ | Overflow proof obligation |
| H-26 | Midpoint overflow | $lo + hi < 2^{w-1}$, else use D-23 | Binary search |
| H-27 | Accumulator bound | $\lvert \sum_{k \le n} A[k]\rvert \le n \cdot \max \lvert A\rvert$ | Choose the accumulator width |
| H-28 | Stack depth | bytes $=$ depth (D-19) $\times$ frame size | Recursion vs iteration |
| H-29 | Hash lookup | expected probes $1 + \alpha$ (chaining) | Cost of F-35 / C-13 |
| H-30 | Success amplification | failure after $k$ independent runs $\le (1 - p)^k$ | Randomised algorithms |
| H-31 | Monte Carlo error | standard error $= \sigma / \sqrt{m}$ | Sizing benchmark or estimate runs |
| H-32 | Benchmark CI | $\bar x \pm t_{k-1,\,0.975}\, s / \sqrt{k}$ | Comparing two implementations |
| H-33 | Speed-up check | measured $\frac{T_{\text{old}}(n)}{T_{\text{new}}(n)}$ should track $\frac{f_{\text{old}}(n)}{f_{\text{new}}(n)}$ up to constants | Confirms the asymptotic claim (F-03) |
| H-34 | Doubling experiment | $\log_2 \frac{T(2n)}{T(n)} \approx$ exponent $k$ for $T = \Theta(n^k)$ | Empirical complexity check |

### H.2 Verification plan table

| Layer | Equation | Target |
|---|---|---|
| Example table (Phase 2) | all rows pass | 100% |
| Branch-table rules | H-19 | 1.0 |
| Boundary tests | E-28 per comparison | all |
| Exhaustive small scope | H-16 within budget | all inputs up to chosen size |
| Differential random | H-15 | $\delta \le 10^{-3}$ for $p \ge 10^{-3}$ ⇒ $m \ge 6{,}908$ |
| Mutation | H-20 | $\ge 0.9$ on the loop body |
| Empirical complexity | H-34 | exponent matches the analysis |

---

## I. Daily Quick Card (the 30 most-used IDs)

| Task | IDs |
|---|---|
| Write $Post$ | A-01, A-19, A-21, A-24, A-25 |
| Get an invariant | C-01, C-02, C-07, C-08, C-09 |
| Init | A-02, A-03, C-32 |
| Guard | B-36, C-36 |
| Body | A-06, B-03, B-05, B-08, C-10 |
| Branches | E-01, E-05, E-07, E-29 |
| Termination | D-02, D-03, D-21, D-22 |
| Insight | F-01, F-04, F-10, F-14, F-18 |
| Model | G-01, G-02, G-04 |
| Cost and tests | H-12, H-15, H-16 |

### I.1 One-page loop derivation sequence

| Step | Do | IDs |
|---|---|---|
| 1 | Formalise $Post$ | A-01 … A-25 |
| 2 | Choose a technique, write $I$ | C.2 table |
| 3 | Derive the guard from $I \wedge \neg B \Rightarrow Post$ | B-36 |
| 4 | Derive init from empty/one-point ranges | A-02, A-03, C-35 |
| 5 | Choose the variant; check the smallest case | D.2 table, D-21 |
| 6 | Progress step; compute $\mathrm{wp}(\text{progress}, I)$ | B-03, B-05 |
| 7 | Close the gap (split terms; strengthen if costly) | A-06, C-10 |
| 8 | If the gap is conditional: build the branch table | E.2 table |
| 9 | Derive the post-loop finish | B-36 |
| 10 | Cost and verification plan | H-01, H.2 table |
