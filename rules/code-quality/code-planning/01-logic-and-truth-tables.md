# Logic and Truth Tables

> Every branch condition, every specification, and every invariant is a logical formula. Plan the formula first and its truth table second; write the code last.

---

## 1. Operators

### 1.1 The master truth table

| $p$ | $q$ | $\neg p$ | $p \wedge q$ | $p \vee q$ | $p \oplus q$ | $p \to q$ | $p \leftrightarrow q$ | $p \uparrow q$ (NAND) | $p \downarrow q$ (NOR) |
|---|---|---|---|---|---|---|---|---|---|
| 0 | 0 | 1 | 0 | 0 | 0 | 1 | 1 | 1 | 1 |
| 0 | 1 | 1 | 0 | 1 | 1 | 1 | 0 | 1 | 0 |
| 1 | 0 | 0 | 0 | 1 | 1 | 0 | 0 | 1 | 0 |
| 1 | 1 | 0 | 1 | 1 | 0 | 1 | 1 | 0 | 0 |

### 1.2 Counting equations

| Quantity | Equation | $n = 2$ | $n = 3$ | $n = 4$ |
|---|---|---|---|---|
| Rows in a truth table | $2^n$ | 4 | 8 | 16 |
| Distinct Boolean functions of $n$ variables | $2^{2^n}$ | 16 | 256 | 65,536 |
| Rows with $k$ predicates of domain sizes $d_i$ | $\prod_{i=1}^{k} d_i$ | — | — | — |

The count $2^{2^n}$ is why "I'll just reason about it" fails beyond 3 variables: the space of possible meanings grows doubly exponentially.

### 1.3 Functional completeness

| Set | Complete? | Note |
|---|---|---|
| $\{\neg, \wedge, \vee\}$ | Yes | Standard basis |
| $\{\neg, \wedge\}$ | Yes | $p \vee q \equiv \neg(\neg p \wedge \neg q)$ |
| $\{\uparrow\}$ (NAND) | Yes | $\neg p \equiv p \uparrow p$ |
| $\{\downarrow\}$ (NOR) | Yes | $\neg p \equiv p \downarrow p$ |
| $\{\wedge, \vee\}$ | No | Cannot express $\neg$ (monotone only) |
| $\{\oplus, \wedge, 1\}$ | Yes | Algebraic normal form (ring $\mathbb{Z}_2$) |

---

## 2. Laws of Boolean algebra

| Law | AND form | OR form |
|---|---|---|
| Identity | $p \wedge 1 \equiv p$ | $p \vee 0 \equiv p$ |
| Domination | $p \wedge 0 \equiv 0$ | $p \vee 1 \equiv 1$ |
| Idempotent | $p \wedge p \equiv p$ | $p \vee p \equiv p$ |
| Complement | $p \wedge \neg p \equiv 0$ | $p \vee \neg p \equiv 1$ |
| Commutative | $p \wedge q \equiv q \wedge p$ | $p \vee q \equiv q \vee p$ |
| Associative | $(p \wedge q) \wedge r \equiv p \wedge (q \wedge r)$ | $(p \vee q) \vee r \equiv p \vee (q \vee r)$ |
| Distributive | $p \wedge (q \vee r) \equiv (p \wedge q) \vee (p \wedge r)$ | $p \vee (q \wedge r) \equiv (p \vee q) \wedge (p \vee r)$ |
| Absorption | $p \wedge (p \vee q) \equiv p$ | $p \vee (p \wedge q) \equiv p$ |
| De Morgan | $\neg(p \wedge q) \equiv \neg p \vee \neg q$ | $\neg(p \vee q) \equiv \neg p \wedge \neg q$ |
| Double negation | $\neg\neg p \equiv p$ | — |
| Consensus | $(p \wedge q) \vee (\neg p \wedge r) \vee (q \wedge r) \equiv (p \wedge q) \vee (\neg p \wedge r)$ | dual holds |

### 2.1 Implication and equivalence identities

| Identity | Equation |
|---|---|
| Material implication | $p \to q \equiv \neg p \vee q$ |
| Contrapositive | $p \to q \equiv \neg q \to \neg p$ |
| Negated implication | $\neg(p \to q) \equiv p \wedge \neg q$ |
| Exportation | $(p \wedge q) \to r \equiv p \to (q \to r)$ |
| Biconditional | $p \leftrightarrow q \equiv (p \to q) \wedge (q \to p)$ |
| XOR | $p \oplus q \equiv (p \wedge \neg q) \vee (\neg p \wedge q) \equiv \neg(p \leftrightarrow q)$ |
| XOR algebra | $p \oplus p = 0$, $p \oplus 0 = p$, $p \oplus 1 = \neg p$ |

**Converse trap:** $p \to q \not\equiv q \to p$. "Valid events are logged" does not mean "logged events are valid".

### 2.2 Worked example: deriving the else-branch condition

$$\text{overlap}(a,b) \equiv a.s \le b.e \;\wedge\; b.s \le a.e$$

$$\neg\text{overlap}(a,b) \equiv a.s > b.e \;\vee\; b.s > a.e \qquad \text{(De Morgan)}$$

Under the sweep's invariant $b.s \ge a.s$ (and $a.s \le a.e$), the disjunct $a.s > b.e$ is impossible:
$a.s \le b.s \le b.e$. So the else-branch simplifies to $b.s > a.e$.

**Planning rule:** use invariants as extra axioms when simplifying. A clause that contradicts the invariant is a dead branch.

---

## 3. Inference rules (for proofs and lemmas)

| Rule | Premises | Conclusion |
|---|---|---|
| Modus ponens | $p$, $p \to q$ | $q$ |
| Modus tollens | $\neg q$, $p \to q$ | $\neg p$ |
| Hypothetical syllogism | $p \to q$, $q \to r$ | $p \to r$ |
| Disjunctive syllogism | $p \vee q$, $\neg p$ | $q$ |
| Resolution | $p \vee q$, $\neg p \vee r$ | $q \vee r$ |
| Case analysis | $p \vee q$, $p \to r$, $q \to r$ | $r$ |
| Conjunction elimination | $p \wedge q$ | $p$ |

**Case analysis is the logical shape of every if/else in a maintenance proof:** prove $I$ in the then-branch, prove $I$ in the else-branch, and conclude $I$.

---

## 4. Planning a condition: the procedure

| Step | Action | Output |
|---|---|---|
| 1 | Name the atomic predicates ($V$ = valid, $D$ = duplicate, …) | Predicate table |
| 2 | Write the formula in those names | $f(V, D, T)$ |
| 3 | Build the truth table: $2^n$ rows (or $\prod d_i$) | Truth table |
| 4 | Mark impossible rows (constraints) | Don't-care rows |
| 5 | Simplify (laws, K-map, invariants) | Minimal formula |
| 6 | Check satisfiability and validity | No dead or always-true branches |
| 7 | Order the evaluation (§8) | Short-circuit order |

### 4.1 Predicate table template

| Name | Definition | Domain | Cost to evaluate | $P(\text{true})$ | Requires |
|---|---|---|---|---|---|
| $V$ | schema valid | {0,1} | low | 0.90 | — |
| $D$ | key seen in window | {0,1} | high (lookup) | 0.05 | $V$ |
| $T$ | event time $\ge$ watermark | {0,1} | low | 0.90 | $V$ |

The **Requires** column defines a dependency order: $D$ is undefined when $V = 0$.

### 4.2 Satisfiability classes

| Class | Definition | Test | Planning meaning |
|---|---|---|---|
| Tautology | true on every row | column all 1 | Branch always taken (remove the test) |
| Contradiction | false on every row | column all 0 | Dead branch (remove the code) |
| Contingent | some 1s, some 0s | mixed column | Real decision |
| Equivalence $f \equiv g$ | same column | $f \leftrightarrow g$ is a tautology | Safe refactor |

---

## 5. Normal forms

### 5.1 Minterms and maxterms

For variables $x_1, \dots, x_n$ and row $m = (b_1, \dots, b_n)$:

$$\text{minterm}_m = \bigwedge_{i=1}^{n} \ell_i, \qquad \ell_i = \begin{cases} x_i & b_i = 1 \\ \neg x_i & b_i = 0 \end{cases}$$

$$\text{maxterm}_m = \bigvee_{i=1}^{n} \ell_i', \qquad \ell_i' = \begin{cases} \neg x_i & b_i = 1 \\ x_i & b_i = 0 \end{cases}$$

### 5.2 Canonical forms

$$f = \bigvee_{m \,:\, f(m) = 1} \text{minterm}_m \qquad \text{(canonical DNF, sum of products)}$$

$$f = \bigwedge_{m \,:\, f(m) = 0} \text{maxterm}_m \qquad \text{(canonical CNF, product of sums)}$$

| Form | Shape | Maps to |
|---|---|---|
| DNF | OR of AND-terms | One decision-table rule per term ([Decision Tables](02-decision-tables.md)) |
| CNF | AND of OR-clauses | Validation checklists, SAT solvers |
| ANF | XOR of AND-terms | Parity, checksums, linear algebra over $\mathbb{Z}_2$ |

### 5.3 Worked example

Truth table for $f(V,D,T)$ = "write to main output":

| $V$ | $D$ | $T$ | $f$ |
|---|---|---|---|
| 0 | 0 | 0 | 0 |
| 0 | 0 | 1 | 0 |
| 0 | 1 | 0 | 0 |
| 0 | 1 | 1 | 0 |
| 1 | 0 | 0 | 0 |
| 1 | 0 | 1 | **1** |
| 1 | 1 | 0 | 0 |
| 1 | 1 | 1 | 0 |

Only one row is true, so the canonical DNF is $f = V \wedge \neg D \wedge T$.

---

## 6. Minimisation

### 6.1 Karnaugh maps (2–4 variables)

**Gray-code ordering:** adjacent cells differ in exactly one variable. For two variables per axis: $00, 01, 11, 10$.

**Grouping rule:** a rectangular group of $2^k$ adjacent 1-cells (including wrap-around) is one implicant, and it eliminates $k$ variables:

$$\text{literals in implicant} = n - k$$

| Group size | Variables eliminated (n = 4) | Literals left |
|---|---|---|
| 1 | 0 | 4 |
| 2 | 1 | 3 |
| 4 | 2 | 2 |
| 8 | 3 | 1 |
| 16 | 4 | 0 (constant 1) |

**Procedure:**

1. Cover all 1s with the largest possible groups.
2. Use the fewest groups.
3. Groups may overlap.
4. Don't-care cells (impossible rows) may be included in a group if that makes the group larger.

### 6.2 Quine–McCluskey (more than 4 variables)

| Step | Action |
|---|---|
| 1 | List minterms, grouped by number of 1s |
| 2 | Combine terms that differ in one bit; replace that bit with "–" |
| 3 | Repeat until no combination is possible, giving the prime implicants |
| 4 | Build the prime-implicant chart (rows = implicants, columns = minterms) |
| 5 | Select essential implicants (sole coverers), then cover the rest minimally |

**Same operation as decision-table reduction:** merging two rules that differ in one condition ([Decision Tables](02-decision-tables.md) §6) is step 2 of Quine–McCluskey.

---

## 7. Predicate logic: specifications and invariants

### 7.1 Quantifier laws

| Law | Equation |
|---|---|
| Negation (universal) | $\neg \forall x\, P(x) \equiv \exists x\, \neg P(x)$ |
| Negation (existential) | $\neg \exists x\, P(x) \equiv \forall x\, \neg P(x)$ |
| $\forall$ distributes over $\wedge$ | $\forall x (P \wedge Q) \equiv \forall x P \wedge \forall x Q$ |
| $\exists$ distributes over $\vee$ | $\exists x (P \vee Q) \equiv \exists x P \vee \exists x Q$ |
| Does **not** distribute | $\forall x (P \vee Q) \not\equiv \forall x P \vee \forall x Q$ |
| Empty domain | $\forall x \in \emptyset : P \equiv 1$; $\exists x \in \emptyset : P \equiv 0$ |
| Order matters | $\forall x \exists y\, P \not\equiv \exists y \forall x\, P$ |

The **empty-domain rule** is why the invariant "all of $L$ is sorted" is true at initialization ($L = \emptyset$).

### 7.2 Specification patterns (reusable)

| Property | Equation |
|---|---|
| Sorted | $\forall i \in [1, n-1] : A[i] \le A[i+1]$ |
| Strictly sorted | $\forall i \in [1, n-1] : A[i] < A[i+1]$ |
| Permutation of input | $\forall x : \#_A(x) = \#_{A'}(x)$ (multiset equality) |
| All distinct | $\forall i \ne j : A[i] \ne A[j]$ |
| Partitioned at $p$ | $\forall i < p \le j : A[i] \le A[p] \le A[j]$ |
| Maximum | $m = A[k] \wedge \forall i : A[i] \le m$ |
| Prefix property | $\forall k \le i : P(A[1..k])$ |
| Membership / search | $\text{found} \leftrightarrow \exists i : A[i] = x$ |

### 7.3 From a specification to a test

Negate the specification and the negation tells you what a witness looks like:

$$\neg \text{Sorted} \equiv \exists i : A[i] > A[i+1].$$

A test that searches for such an $i$ is derived directly from the specification. Every universally quantified specification yields an existential bug witness.

---

## 8. Short-circuit evaluation: ordering conditions by cost

### 8.1 Two conditions

Let $c_p$ be the cost of evaluating $p$, and $P_p = P(p\ \text{true})$, with $p$ and $q$ independent.

**AND** ($p \wedge q$; $q$ is evaluated only if $p$ is true):

$$\text{cost}(p \text{ first}) = c_p + P_p\, c_q$$

Evaluate $p$ first iff

$$c_p + P_p c_q < c_q + P_q c_p \iff \frac{c_p}{1 - P_p} < \frac{c_q}{1 - P_q}.$$

**OR** ($p \vee q$; $q$ is evaluated only if $p$ is false):

$$\text{cost}(p \text{ first}) = c_p + (1 - P_p)\, c_q$$

Evaluate $p$ first iff

$$\frac{c_p}{P_p} < \frac{c_q}{P_q}.$$

### 8.2 $n$ independent conditions

| Chain | Sort ascending by | Intuition |
|---|---|---|
| $\bigwedge_i p_i$ | $\dfrac{c_i}{1 - P_i}$ | Cheap tests that are likely to **fail** go first |
| $\bigvee_i p_i$ | $\dfrac{c_i}{P_i}$ | Cheap tests that are likely to **succeed** go first |

**Override:** dependency (the Requires column) beats cost. $D$ cannot be evaluated before $V$, whatever the ratios say.

### 8.3 Worked example

AND chain over $V$ and $T$ with $c_V = 1$, $P_V = 0.9$, $c_T = 1$, $P_T = 0.9$: the ratios tie ($10 = 10$), so order doesn't matter. Now suppose $T$ needs a clock read with $c_T = 5$: then $V$ goes first ($10 < 50$).

---

## 9. Three-valued (Kleene) logic

Truth values are $\{T, F, U\}$, where $U$ means unknown (SQL `NULL`, a missing field).

| $p$ | $q$ | $p \wedge q$ | $p \vee q$ | $\neg p$ |
|---|---|---|---|---|
| T | T | T | T | F |
| T | U | U | T | F |
| T | F | F | T | F |
| U | U | U | U | U |
| U | F | F | U | U |
| F | F | F | F | T |

**Rules:** $F$ dominates $\wedge$, $T$ dominates $\vee$, and $\neg U = U$.

| Consequence | Equation |
|---|---|
| Excluded middle fails | $p \vee \neg p = U$ when $p = U$ |
| Equality with NULL | `x = NULL` $\to U$ (never $T$) |
| Filter semantics | Rows where the predicate is $U$ are **dropped** (treated like $F$) |
| Row count | $\lvert \sigma_{p}\rvert + \lvert \sigma_{\neg p}\rvert \le n$, with equality only if no row has $p = U$ |

**Planning rule:** for every predicate that can see a missing value, add $U$ to its domain. The truth table grows from $2^n$ to $3^n$ rows.

---

## 10. Coverage criteria for conditions

| Criterion | Requirement | Minimum tests for $n$ conditions in one decision |
|---|---|---|
| Decision coverage | Each decision both T and F | 2 |
| Condition coverage | Each condition both T and F | 2 |
| Condition/decision | Both of the above | 2 |
| MC/DC | Each condition shown to **independently** flip the decision | $n + 1$ |
| Multiple-condition | Every combination | $2^n$ |

**MC/DC independence pair for condition $c_i$:** two test rows that differ **only** in $c_i$ and produce different outcomes. For $a \wedge b \wedge c$: the all-true row, plus one row per condition with only that condition false, gives $3 + 1 = 4$ tests.
