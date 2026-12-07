# Decision Trees

> A decision table says *what* happens for every combination (completeness). A decision tree says *in what order* the conditions are tested (cost). Always derive the tree **from** a completed decision table. A tree drawn first hides missing combinations behind its branches.

---

## 1. Definitions and structural equations

| Term | Definition |
|---|---|
| Internal node | A test on one condition |
| Edge | One outcome of that test |
| Leaf | An action; corresponds to one reduced decision-table rule |
| Path | Conjunction of the tests on the way from root to leaf |
| Depth $d(\ell)$ | Number of tests on the path to leaf $\ell$ |

### 1.1 Correctness equations

**Path semantics:**
$$\text{path}(\ell) \equiv \bigwedge_{t \in \text{tests}(\ell)} (t = \text{outcome})$$

**Mutual exclusion:** any two leaves differ on at least one shared test, so
$$\forall \ell \ne \ell' : \text{path}(\ell) \wedge \text{path}(\ell') \equiv 0$$

**Exhaustiveness:**
$$\bigvee_\ell \text{path}(\ell) \equiv 1$$

**Coverage balance (the same equation as decision-table completeness):**
$$\sum_{\ell} \mathrm{cov}(\ell) = R, \qquad \mathrm{cov}(\ell) = \prod_{i \notin \text{tests}(\ell)} \lvert D_i\rvert$$

### 1.2 Size equations (binary tests)

| Quantity | Equation |
|---|---|
| Max leaves at depth $d$ | $2^d$ |
| Min depth for $L$ distinct outcomes | $d \ge \lceil \lg L \rceil$ |
| Nodes in a full binary tree with $L$ leaves | $2L - 1$ (internal nodes $= L - 1$) |
| $k$-ary tests: min depth | $d \ge \lceil \log_k L \rceil$ |
| Kraft inequality (leaf depths) | $\sum_\ell 2^{-d(\ell)} \le 1$ |

---

## 2. Table → tree derivation procedure

| Step | Action | Check |
|---|---|---|
| 1 | Start from the **reduced** decision table | Coverage sum balances |
| 2 | Choose the root test (§3) | Respects dependencies |
| 3 | Partition the rules by the root's outcome; a rule with "–" for that condition goes to **every** branch | Each branch's coverage sum $= R / \lvert D_{\text{root}}\rvert$ |
| 4 | Recurse on each branch with the remaining conditions | — |
| 5 | Stop when all rules in a branch have the same action, which gives a leaf | — |
| 6 | Merge identical subtrees | If they can't merge, the table was missing a "–"; fix the table |

**Duplication cost:** a rule with "–" on a test placed above it is copied into each branch. Testing such conditions early increases the tree size. This is a signal to test them later.

---

## 3. Choosing the test order

### 3.1 Priority of criteria

| Priority | Criterion | Equation / rule |
|---|---|---|
| 1 | **Dependency** (guards first) | If $c_j$ requires $c_i$, then $c_i$ is an ancestor of $c_j$ |
| 2 | **Expected cost** | Minimise $E[\text{cost}]$ (§4) |
| 3 | **Discrimination** | Maximise information gain (§5) when probabilities are unknown or the tree is learned |
| 4 | **Cheapness** | Lower $c_t$ first, all else equal |
| 5 | **Duplication** | Prefer tests that don't split "–" rules (§2) |

### 3.2 Number of possible orderings

| Tree kind | Count |
|---|---|
| Fixed order on every path ("ordered" tree) | $n!$ orders of $n$ conditions |
| Order may differ per branch | far more than $n!$ (choose independently in every subtree) |

Finding the minimum expected-cost tree is NP-hard in general (Hyafil–Rivest, 1976). For the small rule sets typical in planning (up to ~6 conditions), enumerate the candidate orders and compute $E[\text{cost}]$ exactly.

---

## 4. Expected-cost model

### 4.1 Equations

With leaf probabilities $p_\ell$ and per-test costs $c_t$:

$$E[\text{cost}] = \sum_{\ell} p_\ell \sum_{t \in \text{tests}(\ell)} c_t$$

With unit costs this reduces to the expected depth:

$$E[d] = \sum_\ell p_\ell\, d(\ell)$$

**Information-theoretic lower bound** (from the Kraft inequality, binary tests):

$$E[d] \ge H(p) = -\sum_\ell p_\ell \lg p_\ell$$

### 4.2 Worked example (event-processing tree)

**Probabilities:** $P(V) = 0.9$; within $V$: $P(D) = 0.05$; within $V \wedge \neg D$: $P(T) = 0.9$. All tests have unit cost.

**Order A: $V \to D \to T$**

```
V?
├── no  → Dead-letter
└── yes → D?
          ├── yes → Drop + count
          └── no  → T?
                    ├── yes → Write main
                    └── no  → Write late
```

| Leaf | $p_\ell$ | Depth | $p_\ell \cdot d$ |
|---|---|---|---|
| Dead-letter | $0.1$ | 1 | 0.100 |
| Drop | $0.9 \times 0.05 = 0.045$ | 2 | 0.090 |
| Main | $0.9 \times 0.95 \times 0.9 = 0.7695$ | 3 | 2.3085 |
| Late | $0.9 \times 0.95 \times 0.1 = 0.0855$ | 3 | 0.2565 |
| **Total** | 1.000 | | **2.755** |

**Order B: $V \to T \to D$** ($D$ must then be tested on both $T$ branches, which duplicates the Drop leaf)

| Leaf | $p_\ell$ | Depth | $p_\ell \cdot d$ |
|---|---|---|---|
| Dead-letter | 0.1 | 1 | 0.10 |
| All four $V$-leaves | 0.9 | 3 | 2.70 |
| **Total** | | | **2.80** |

**Result:** order A is cheaper ($2.755 < 2.80$) and has 4 leaves instead of 5.

**Lower bound check:** $H(0.1,\, 0.045,\, 0.7695,\, 0.0855) \approx 1.13$ bits, so $E[d] \ge 1.13$. The gap from 2.755 exists because the tests are fixed predicates. You can't ask the ideal question, "is the action Main?", directly.

---

## 5. Entropy and information gain

### 5.1 Equations

**Entropy of a label distribution:**

$$H(S) = -\sum_{k} p_k \lg p_k, \qquad 0 \le H(S) \le \lg K$$

(The convention $0 \lg 0 = 0$ applies; $K$ is the number of labels.)

**Conditional entropy after splitting on test $A$ with outcomes $v$:**

$$H(S \mid A) = \sum_{v} \frac{\lvert S_v\rvert}{\lvert S\rvert} H(S_v)$$

**Information gain:**

$$IG(S, A) = H(S) - H(S \mid A)$$

**Gain ratio** (penalises many-valued tests):

$$GR(S,A) = \frac{IG(S,A)}{-\sum_v \frac{\lvert S_v\rvert}{\lvert S\rvert} \lg \frac{\lvert S_v\rvert}{\lvert S\rvert}}$$

**Gini impurity** (an alternative to entropy):

$$G(S) = 1 - \sum_k p_k^2$$

### 5.2 Binary entropy reference table

| $p$ | $H(p) = -p\lg p - (1-p)\lg(1-p)$ |
|---|---|
| 0.5 | 1.000 |
| 0.4 | 0.971 |
| 0.3 | 0.881 |
| 0.2 | 0.722 |
| 0.1 | 0.469 |
| 0.05 | 0.286 |
| 0.01 | 0.081 |

### 5.3 Worked example (second level, inside $V = $ Y)

Label distribution given $V$: Drop 0.05, Main 0.855, Late 0.095.

$$H = 0.732 \text{ bits}$$

| Split | Branch distributions | $H(S \mid A)$ | $IG$ |
|---|---|---|---|
| $D$ | D=Y (0.05): pure Drop → 0; D=N (0.95): Main 0.9 / Late 0.1 → 0.469 | $0.95 \times 0.469 = 0.446$ | **0.286** |
| $T$ | T=Y (0.9): Drop 0.05 / Main 0.95 → 0.286; T=N (0.1): Drop 0.05 / Late 0.95 → 0.286 | 0.286 | **0.446** |

**Lesson:** information gain prefers $T$, but expected cost (§4.2) prefers $D$. IG is a greedy heuristic for **learned** trees. For **rule** trees with known probabilities, compute $E[\text{cost}]$ directly, because IG ignores the duplication that $T$-first causes.

---

## 6. Tree → code translation

| Tree shape | Code shape | When |
|---|---|---|
| Deep, guard-ordered chain | Guard clauses with early return | Dependencies dominate |
| Wide, flat, many rules | Lookup keyed on the condition tuple $(c_1, \dots, c_n) \mapsto$ action | Conditions cheap; table changes often |
| Sparse rules, many conditions | Ordered rule list (First/Unique policy) | $R$ huge, few rules |
| Multi-valued test | `switch` / dispatch table | $\lvert D_i\rvert > 2$ |

**Lookup table size:** $\prod \lvert D_i\rvert$ entries. Feasible for small $R$; for large $R$, use the reduced rule list.

---

## 7. Decision trees as lower-bound proofs

Any comparison-based algorithm is a binary decision tree. It must have at least as many leaves as there are distinguishable outputs:

$$d_{\text{worst}} \ge \lceil \lg L \rceil, \qquad E[d] \ge \lg L \;\;\text{(uniform outcomes)}$$

### 7.1 Classic bounds

| Problem | Distinct outcomes $L$ | Lower bound (comparisons) | Achieved by |
|---|---|---|---|
| Search in sorted array | $n + 1$ | $\lceil \lg(n+1)\rceil$ | Binary search |
| Sorting | $n!$ | $\lceil \lg n!\rceil = n\lg n - n\lg e + O(\lg n)$ | Mergesort ($\approx n\lg n$), merge-insertion |
| Merging sorted lists of sizes $m, n$ | $\binom{m+n}{m}$ | $\left\lceil \lg \binom{m+n}{m}\right\rceil$ ($= 2n - O(\lg n)$ when $m = n$) | Linear merge |
| Maximum | — (adversary) | $n - 1$ | Linear scan |
| Max and min together | — (adversary) | $\lceil 3n/2 \rceil - 2$ | Pairwise comparison |
| Second largest | — (adversary) | $n + \lceil \lg n\rceil - 2$ | Tournament |
| Element distinctness | — (algebraic decision tree) | $\Omega(n \lg n)$ | Sort + scan |

### 7.2 Sorting bound in numbers

| $n$ | $n!$ | $\lceil \lg n!\rceil$ |
|---|---|---|
| 3 | 6 | 3 |
| 4 | 24 | 5 |
| 5 | 120 | 7 |
| 10 | 3,628,800 | 22 |
| 20 | $\approx 2.43 \times 10^{18}$ | 62 |

**Stirling's approximation (used to get the bound):**

$$\ln n! = n \ln n - n + \tfrac{1}{2}\ln(2\pi n) + O(1/n)$$

---

## 8. Decision-tree review checklist

| Check | Equation / question |
|---|---|
| Derived from a complete table | $\sum \mathrm{cov} = R$ holds at the leaves |
| Mutual exclusion | Any two leaves differ on some shared test |
| Dependencies respected | Every test's prerequisites are its ancestors |
| No duplicate subtrees | Identical subtrees merged (or table fixed) |
| Order justified | $E[\text{cost}]$ computed for the candidate orders |
| Lower bound known | $E[d] \ge H(p)$; $d_{\text{worst}} \ge \lceil \lg L\rceil$ |
