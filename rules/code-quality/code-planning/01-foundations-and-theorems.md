# Dynamic Programming — Foundations and Theorems

> Read this file first. Every recurrence in the other files in this folder depends on the theorems in §0.13 and the proof format in §0.14.

## Foundations

### 0.1 The Bellman equation: the shape of every DP

Every recurrence in this chapter is an instance of one equation:

$$\mathrm{OPT}(s) \;=\; \bigoplus_{a \,\in\, A(s)} \Big(\, c(s,a) \;\otimes\; \mathrm{OPT}\big(T(s,a)\big) \Big), \qquad \mathrm{OPT}(s) = b(s) \text{ for base states } s$$

| Symbol | Meaning | Example (0/1 knapsack) |
|---|---|---|
| $s$ | A **state**: the smallest description of "what's left to decide" | (items $1..i$ still available, capacity $w$) |
| $A(s)$ | The **decisions** available in state $s$ | {skip item $i$, take item $i$ if $w_i \le w$} |
| $T(s,a)$ | The **transition**: the state you're in after decision $a$ | $(i-1, w)$ or $(i-1, w - w_i)$ |
| $c(s,a)$ | The **local cost/value** of decision $a$ | $0$ or $v_i$ |
| $\otimes$ | How a decision's value **combines with the rest** of the solution | $+$ |
| $\oplus$ | How **alternative decisions** are combined | $\max$ |
| $b(s)$ | The value of states with nothing left to decide | $\mathrm{OPT}(0, w) = 0$ |

### 0.2 One skeleton, four kinds of question

The same recurrence answers different questions depending on which pair $(\oplus, \otimes)$ you use:

| Question | $\oplus$ | $\otimes$ | Base "impossible" value | Example |
|---|---|---|---|---|
| Minimum cost | $\min$ | $+$ | $+\infty$ | Coin change (min coins) |
| Maximum value | $\max$ | $+$ | $-\infty$ | Knapsack |
| Number of ways | $+$ | $\times$ | $0$ | Coin change (count) |
| Is it possible? | $\vee$ | $\wedge$ | false | Subset sum |
| Probability | $+$ | $\times$ (by transition probability) | $0$ | Dice sums |
| Most likely path | $\max$ | $\times$ | $0$ | Viterbi |

**Consequence:** once you have a correct recurrence for one question, you get the others by swapping operators. The one exception is counting, which needs the decisions to be **non-overlapping** (§0.7).

### 0.3 Deriving a recurrence: the last-decision method

| Step | Question to answer | Output |
|---|---|---|
| 1 | Describe any solution as a **sequence of decisions** | Decision order (left to right, smallest to largest, …) |
| 2 | What is the **last** decision? List all its options | $A(s)$ |
| 3 | Remove the last decision. Is what remains **the same problem on a smaller input**? | $T(s,a)$ |
| 4 | If not, what extra fact about the past does the remainder need? Add it to the state | Extra state parameters |
| 5 | Write $\mathrm{OPT}(s) = \bigoplus_a (\ldots)$ and the base cases | The recurrence |
| 6 | Check: every solution is generated exactly once (counting) or at least once (optimisation) | Correctness |

**Step 4 is where most of the design happens.** For example, in house robbing (DP-04), "the remainder after deciding house $i$" needs to know whether house $i$ was robbed, because it constrains house $i-1$. Rather than adding a flag, the recurrence jumps to $i-2$. Kadane (DP-06) adds "the sum must end exactly here" to the state. The bitmask DPs add "which elements have been used".

The mirror image, the **first-decision method**, gives suffix states ($\mathrm{OPT}(i)$ = best for $i..n$) and is equally valid. Use whichever makes step 3 work.

### 0.4 When DP is valid

| Condition | Meaning | How to check |
|---|---|---|
| Optimal substructure | An optimal solution contains optimal solutions to its subproblems | Cut-and-paste: if a sub-solution weren't optimal, replace it and improve the whole, which is a contradiction |
| Overlapping subproblems | The same states are reached by many decision paths | Count distinct states ≪ number of recursive calls |
| Acyclic dependencies | No state depends (directly or indirectly) on itself | The dependency graph is a DAG; a fill order exists |
| Finite state space | The number of states fits the budget | $\#\text{states} \times \text{transition cost} \le B$ |

**Optimal substructure fails** when the subproblems interact. Longest **simple** path in a general graph is the classic example: the sub-path's best route may reuse vertices the rest of the path needs.

### 0.5 Pull vs push updates

**Pull** (each state reads its predecessors):

$$dp[s] \leftarrow \bigoplus_{p \in \mathrm{pred}(s)} \big(dp[p] \otimes w(p, s)\big)$$

**Push** (each finished state relaxes its successors):

$$\text{for each } s \text{ in order: } \forall t \in \mathrm{succ}(s) : \; dp[t] \leftarrow dp[t] \oplus \big(dp[s] \otimes w(s,t)\big)$$

| | Pull | Push |
|---|---|---|
| Natural when | Predecessors are easy to list ("where could I have come from?") | Successors are easy to list ("where can I go next?") |
| Initialisation | Base cases only | All states to $\mathrm{id}_\oplus$ ($\infty$, $-\infty$, $0$, false), then the base cases |
| Typical use | Most textbook recurrences | Probability DP, digit DP, BFS-like DP |

Both give identical results when the states are processed in a topological order of the dependencies.

### 0.6 In-place updates and loop direction: the most important rule

When you compress a 2D table $dp[i][w]$ into one array $dp[w]$, the **direction** of the inner loop decides whether $dp[w - x]$ holds the **old** row ($i-1$) or the **new** row ($i$):

| Inner loop over $w$ | $dp[w - x]$ at the time it's read | Meaning | Use for |
|---|---|---|---|
| **Descending** ($W \to x$) | Old value (row $i-1$) | Item $i$ used **at most once** | 0/1 knapsack, subset sum, count subsets |
| **Ascending** ($x \to W$) | New value (row $i$) | Item $i$ may be used **again** | Unbounded knapsack, coin change |

**Proof by example:** one item with weight 1, value 1, and capacity $W = 2$.

- Ascending: $dp[1] = 1$, then $dp[2] = dp[1] + 1 = 2$. The item was used twice.
- Descending: $dp[2] = dp[1]_{\text{old}} + 1 = 1$, then $dp[1] = 1$. The item was used once.

### 0.7 Counting without double counting

To count, every object must be generated by **exactly one** sequence of decisions. Fix a canonical order for the decisions:

| Count | Canonical order | Loop structure |
|---|---|---|
| Combinations (multisets of coins) | Coin types in a fixed order | Outer loop over coins, inner over amounts (DP-14a) |
| Sequences (order matters) | Positions left to right | Outer loop over amounts, inner over coins (DP-14b) |

Swapping the loops silently changes **what** is being counted.

### 0.8 Rolling arrays

If $dp[i]$ depends only on $dp[i-1], \dots, dp[i-k]$, keep $k + 1$ rows and index them by $i \bmod (k+1)$:

$$\text{space: } O(\#\text{states}) \;\to\; O\big((k+1) \times \text{row width}\big)$$

**Cost:** solution reconstruction is lost unless you also store the choices, or use Hirschberg's method (OPT-11).

### 0.9 Memoisation vs tabulation

| | Memoisation (top-down) | Tabulation (bottom-up) |
|---|---|---|
| Computes | Only states reachable from the start | All states |
| Order | Automatic (recursion) | You must give a topological order |
| Space tricks | Hard to roll | Easy to roll (§0.8) |
| Overhead | Recursion + hash/array lookups | Tight loops |
| Risk | Stack depth (recursion depth = longest dependency chain) | Wrong fill order |
| Choose when | Sparse reachable states; complex order | Dense states; need speed or rolling |

### 0.10 Reconstruction

Either store the winning decision for each state, $\mathrm{choice}[s] = \arg\bigoplus_a(\ldots)$, or recompute it while walking back: at state $s$, pick any $a$ with

$$\mathrm{OPT}(s) = c(s,a) \otimes \mathrm{OPT}(T(s,a)),$$

then move to $T(s,a)$ and repeat until you reach a base state.

### 0.11 Correctness proof template

The proof is by strong induction on the fill order.

| Part | Argument |
|---|---|
| Base | $dp[s] = b(s)$ is correct by definition |
| Step, $\ge$ (achievability) | Every option $a$ gives a real solution with value $c(s,a) \otimes \mathrm{OPT}(T(s,a))$ |
| Step, $\le$ (optimality) | Take any optimal solution; its last decision $a^*$ is in $A(s)$, and its remainder is optimal for $T(s,a^*)$ (optimal substructure), so it's counted in the $\oplus$ |
| Conclusion | $dp[s] = \mathrm{OPT}(s)$ for all states, including the answer state |

### 0.12 Cost equations

$$\text{Time} = \sum_{s} \lvert A(s)\rvert \cdot (\text{cost of one transition}) \approx \#\text{states} \times \#\text{transitions per state}$$

$$\text{Space} = \#\text{states} \quad (\text{or rolled, §0.8})$$


### 0.13 Formal foundations: theorems and proofs

Every proof in Parts 1–14 reduces to one of the theorems below. Each entry's proof does two things:

1. it gives the **decomposition** of that problem's solution set (Theorem 0.2's hypothesis), and
2. it checks that the **value** of a solution splits as $c \otimes (\text{value of the rest})$.

Theorem 0.2 then turns that into the recurrence, and Theorem 0.1 makes the table compute it.

**Setting.** A problem instance has a finite set of states $\mathcal S$. Each state $s$ has a set of feasible solutions $\mathrm{Sol}(s)$, and each solution $\sigma$ has a value $\mathrm{val}(\sigma)$ in a commutative semiring $(K, \oplus, \otimes, \bar 0, \bar 1)$. The target is

$$\mathrm{OPT}(s) = \bigoplus_{\sigma \in \mathrm{Sol}(s)} \mathrm{val}(\sigma), \qquad \text{with } \bigoplus_{\emptyset} = \bar 0.$$

For minimisation the semiring is $(\mathbb R \cup \{\infty\}, \min, +, \infty, 0)$; for counting it's $(\mathbb N, +, \times, 0, 1)$; for feasibility $(\{0,1\}, \vee, \wedge, 0, 1)$.

---

**Theorem 0.1 (tabulation computes the recurrence).** Suppose the values $X(s)$ satisfy

$$X(s) = b(s) \text{ for base states}, \qquad X(s) = \bigoplus_{a \in A(s)} c(s,a) \otimes X(T(s,a)) \text{ otherwise},$$

and the dependency relation $s \to T(s,a)$ is acyclic. Then filling a table in any topological order of the dependencies (dependencies first) produces $dp[s] = X(s)$ for every $s$.

*Proof.* Let $s_1, s_2, \dots, s_N$ be the fill order. We use strong induction on the position $t$.

- If $s_t$ is a base state, then $dp[s_t] = b(s_t) = X(s_t)$.
- Otherwise, every $T(s_t, a)$ is some $s_u$ with $u < t$, because the order is topological. By the induction hypothesis $dp[s_u] = X(s_u)$, so the assignment $dp[s_t] = \bigoplus_a c \otimes dp[T(s_t,a)]$ evaluates exactly the right-hand side of the equation defining $X(s_t)$.

Acyclicity guarantees that a topological order exists. Finiteness guarantees that the process ends. $\blacksquare$

---

**Theorem 0.2 (decomposition lemma: where every recurrence comes from).** Fix a non-base state $s$. Suppose that:

- **(D1) Partition.** $\mathrm{Sol}(s)$ is the disjoint union $\biguplus_{a \in A(s)} \mathrm{Sol}_a(s)$.
- **(D2) Bijection.** For each $a$ there is a bijection $\phi_a : \mathrm{Sol}_a(s) \to \mathrm{Sol}(T(s,a))$ (remove decision $a$).
- **(D3) Separability.** $\mathrm{val}(\sigma) = c(s,a) \otimes \mathrm{val}(\phi_a(\sigma))$ for every $\sigma \in \mathrm{Sol}_a(s)$.

Then

$$\mathrm{OPT}(s) = \bigoplus_{a \in A(s)} c(s,a) \otimes \mathrm{OPT}(T(s,a)).$$

For **idempotent** $\oplus$ (min, max, ∨), (D1) may be weakened to a union that isn't necessarily disjoint, and (D2) to a surjection.

*Proof.*

$$\mathrm{OPT}(s) = \bigoplus_{\sigma \in \mathrm{Sol}(s)} \mathrm{val}(\sigma) \overset{\text{D1}}{=} \bigoplus_{a} \bigoplus_{\sigma \in \mathrm{Sol}_a(s)} \mathrm{val}(\sigma) \overset{\text{D2, D3}}{=} \bigoplus_a \bigoplus_{\tau \in \mathrm{Sol}(T(s,a))} c(s,a) \otimes \mathrm{val}(\tau) \overset{\text{distributivity}}{=} \bigoplus_a c(s,a) \otimes \mathrm{OPT}(T(s,a)).$$

- The second equality regroups a finite $\oplus$, which is allowed because $\oplus$ is associative and commutative.
- The third re-indexes by the bijection $\phi_a$.
- The last uses that $\otimes$ distributes over $\oplus$. For $(\min, +)$ this is the identity $c + \min X = \min_{x \in X}(c + x)$, which also holds for $X = \emptyset$ since $c + \infty = \infty$.

**Idempotent case:** if the parts overlap, an element counted twice doesn't change an idempotent $\oplus$ ($x \oplus x = x$). If $\phi_a$ is only surjective, every $\tau$ still appears at least once. $\blacksquare$

**Remark (why counting is fragile).** For $\oplus = +$, which isn't idempotent, an overlapping cover in (D1) counts some solutions twice, and a non-injective $\phi_a$ does the same. This is the mathematical reason behind §0.7.

---

**Theorem 0.3 (cut-and-paste ⇒ optimal substructure).** Let $\mathrm{val}(\sigma) = c(s,a) + \mathrm{val}(\phi_a(\sigma))$, where $\phi_a$ satisfies (D1)–(D2) (minimisation). If $\sigma^*$ is optimal for $s$ and lies in $\mathrm{Sol}_a(s)$, then $\phi_a(\sigma^*)$ is optimal for $T(s,a)$.

*Proof.* Suppose some $\tau \in \mathrm{Sol}(T(s,a))$ had $\mathrm{val}(\tau) < \mathrm{val}(\phi_a(\sigma^*))$. Then $\phi_a^{-1}(\tau) \in \mathrm{Sol}(s)$ would have value $c + \mathrm{val}(\tau) < c + \mathrm{val}(\phi_a(\sigma^*)) = \mathrm{val}(\sigma^*)$, contradicting the optimality of $\sigma^*$. $\blacksquare$

---

**Theorem 0.4 (pull = push).** Process the states in topological order. Initialise every $dp[t] = \bar 0$ (except the base states). When state $s$ is processed, set $dp[t] \leftarrow dp[t] \oplus (w(s,t) \otimes dp[s])$ for every successor $t$. Then, when a state $t$ is reached, $dp[t] = \bigoplus_{s \in \mathrm{pred}(t)} w(s,t) \otimes dp[s]$, which is the pull value.

*Proof.* Every predecessor $s$ of $t$ precedes $t$ in the order. So each such $s$ has already been processed, and has contributed exactly once. Its contribution used the final value of $dp[s]$, because by induction $dp[s]$ was complete when $s$ was processed. No other state contributes to $dp[t]$. $\oplus$ is associative and commutative, so the order of the contributions doesn't matter. $\blacksquare$

---

**Theorem 0.5 (loop direction).** Let $K_i(w)$ denote the row-$i$ values. In the single-array loop for item $i$, `K[w] = max(K[w], K[w - w_i] + v_i)`:

- **(a)** if $w$ runs **downwards** from $W$ to $w_i$, the loop computes $K_i(w) = \max(K_{i-1}(w),\ K_{i-1}(w - w_i) + v_i)$ (the 0/1 recurrence);
- **(b)** if $w$ runs **upwards** from $w_i$ to $W$, it computes $K_i(w) = \max(K_{i-1}(w),\ K_i(w - w_i) + v_i)$, which is the recurrence for "item $i$ can be used any number of times".

*Proof.*

**(a)** When cell $w$ is written, the loop has written only cells $w' > w$ so far in this pass. Cell $w - w_i < w$ (for $w_i > 0$) still holds its row-$(i-1)$ value, and so does cell $w$ itself. So the right-hand side reads $K_{i-1}(w)$ and $K_{i-1}(w - w_i)$, as claimed.

**(b)** When cell $w$ is written, every cell $w' < w$ has already been written in this pass. So cell $w - w_i$ holds $K_i(w - w_i)$, while cell $w$ still holds $K_{i-1}(w)$.

It remains to check that the recurrence in (b) characterises the best value $U_i(w)$ over multisets of items $1..i$ with weight $\le w$. Partition those multisets by the multiplicity of item $i$:

- multiplicity zero gives $U_{i-1}(w)$;
- otherwise, removing one copy of item $i$ is a bijection onto multisets of items $1..i$ with weight $\le w - w_i$ (D2), and it changes the value by exactly $v_i$ (D3).

Theorem 0.2 then gives $U_i(w) = \max(U_{i-1}(w),\ U_i(w - w_i) + v_i)$. $\blacksquare$

---

**Theorem 0.6 (combinations vs sequences).**

- Let $W(v)$ be the number of **multisets** of coins summing to $v$.
- Let $P(v)$ be the number of **sequences** of coins summing to $v$.

Then the coins-outer loop computes $W$, and the amount-outer loop computes $P$.

*Proof.*

**Coins outer.** After the outer iteration for coin $j$, cell $v$ holds $W_j(v)$, the number of multisets over coin types $1..j$. This follows by Theorem 0.5(b) applied to counting (the multiplicity of type $j$ is unbounded). Theorem 0.2 applies with the partition "type $j$ is absent / present at least once". The two parts are disjoint, and removing one copy of type $j$ is a bijection, so the requirements for $\oplus = +$ hold.

**Amount outer.** $P(v) = \sum_c P(v - c)$. Partition the sequences by their **last** element. The parts are disjoint, and deleting the last element is a bijection onto sequences summing to $v - c$.

**Why the multiset count can't use the second loop:** the multiset $\{1, 2\}$ arises both from the sequence ending in 1 and from the sequence ending in 2. So "last element" isn't a function of the multiset, and (D1) fails for multisets. $\blacksquare$

---

**Theorem 0.7 (rolling arrays).** If $dp[i][\cdot]$ reads only rows $i-1, \dots, i-k$, then storing row $i$ in slot $i \bmod (k+1)$ gives the same values.

*Proof.* When row $i$ is computed, slot $i \bmod (k+1)$ holds row $i - k - 1$. That row is never read again, because every later row $i' \ge i$ reads only rows $\ge i' - k > i - k - 1$. The slots of rows $i-1..i-k$ are distinct from slot $i \bmod (k+1)$ and from each other, so none of the rows being read is overwritten. $\blacksquare$

---

**Theorem 0.8 (reconstruction).** Suppose that, starting from $s$, you repeatedly choose any $a$ with $\mathrm{OPT}(s) = c(s,a) \otimes \mathrm{OPT}(T(s,a))$ and move to $T(s,a)$, until you reach a base state. Under (D1)–(D3), the decisions chosen form a solution of value $\mathrm{OPT}(s)$.

*Proof.* Induct on the topological rank of $s$. The base case is immediate. For a non-base state, the induction hypothesis gives a solution $\tau$ of $T(s,a)$ with value $\mathrm{OPT}(T(s,a))$. Then $\phi_a^{-1}(\tau)$ has value $c \otimes \mathrm{OPT}(T(s,a)) = \mathrm{OPT}(s)$ by (D3). Such an $a$ always exists for idempotent $\oplus$ (min, max): the $\oplus$ of finitely many values equals one of them. $\blacksquare$

---

**Theorem 0.9 (memoisation).** Top-down recursion with a cache, on an acyclic dependency relation, terminates. It computes $X(s)$ for every state reachable from the start, and it evaluates each such state's right-hand side exactly once.

*Proof.* Recursion follows dependency edges. Since the relation is acyclic and finite, every call chain is finite, so the recursion terminates. Correctness follows by induction along the order in which calls *return*, which is a topological order. A state's right-hand side is evaluated only on its first call; later calls hit the cache. $\blacksquare$

### 0.14 Proof format of the extended entries (IDs 200 and up)

> Every entry in this part has the same structure, and every proof is a chain of numbered equations.
>
> - **Definition:** the solution set as a set-builder expression, and the objective as $\bigoplus$ over it.
> - **Recurrence:** the equation, plus base cases, answer, and cost.
> - **Proof:** three kinds of steps.
>   - **(P)** partitions or covers the solution set;
>   - **(B)** gives a bijection (or surjection, for idempotent $\oplus$) onto smaller states, together with a **value identity**;
>   - **(R)** derives the recurrence through a chain of equalities that cite (P), (B) and an algebraic law (distributivity, monotonicity, or a telescoping sum).
>
> "Theorem 0.2" refers to the decomposition lemma in §0.13 above.

**Notation used in this part.**

| Symbol | Meaning |
|---|---|
| $\sigma \cdot x$ | Sequence $\sigma$ with $x$ appended |
| $\lvert\sigma\rvert$ | Length of a sequence |
| $\mathrm{val}(\sigma)$ | Value (sum, product, count…) of a solution |
| $\uplus$ | Disjoint union |
| $[\phi]$ | Iverson bracket |
| $P[i]$ | Prefix sum $\sum_{t \le i} a_t$ |
| $\max \emptyset = -\infty$, $\min \emptyset = +\infty$, $\sum \emptyset = 0$ | Empty-aggregate conventions |
