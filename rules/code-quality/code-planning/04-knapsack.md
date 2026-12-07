# Dynamic Programming — Knapsack and subset DP

> **Conventions.** §0.x and Theorem 0.x refer to [Foundations and theorems](01-foundations-and-theorems.md). Every `DP-` and `OPT-` ID is listed in [Master tables](16-master-tables.md). Core entries (IDs below 200) use the proof style of §0.13; extended entries (IDs 200 and up) use the numbered (P)/(B)/(R) equation format of §0.14.

## Core recurrences (DP-30 … DP-39)

The state is (items considered so far, remaining capacity). The last decision is how many copies of item $i$ to take.

### DP-30 0/1 knapsack

- **State:** $K(i,w)$ = best value using items $1..i$ with capacity $w$.
- **Recurrence:**
$$K(i,w) = \max\big(K(i-1,w),\ K(i-1, w - w_i) + v_i\big) \quad (\text{second option only if } w_i \le w)$$
- **Meaning:** item $i$ is either left out, or taken once (losing $w_i$ capacity and gaining $v_i$).
- **Base:** $K(0,w) = 0$.
- **1D update:** for each item, for $w = W \to w_i$ **descending**: $K[w] = \max(K[w], K[w - w_i] + v_i)$ (§0.6).
- **Cost:** $O(nW)$ time, $O(W)$ space. This is **pseudo-polynomial**: polynomial in the *value* $W$, exponential in its bit length.
- **Exact-fill variant:** initialise $K[0] = 0$ and $K[w > 0] = -\infty$. The answer is then $K[W]$ = best value with weight exactly $W$.

**Proof.** Let $\mathcal F_i(w)$ be the subsets of items $1..i$ with total weight $\le w$, with value $\sum v$. Partition them by whether $i \in S$.

- **$i \notin S$:** this part is exactly $\mathcal F_{i-1}(w)$.
- **$i \in S$** (possible only if $w_i \le w$): removing $i$ is a bijection onto $\mathcal F_{i-1}(w - w_i)$ with value change $v_i$.

Theorem 0.2 with $(\max, +)$ gives the recurrence. The 1D implementation is correct by Theorem 0.5(a).

**Exact-fill variant:** with $K[0] = 0$ and $K[w > 0] = -\infty$, a cell is finite only if some subset has weight exactly $w$. The same decomposition, applied to "weight $= w$", then holds, and $-\infty$ absorbs the infeasible cases ($-\infty + v = -\infty$). $\blacksquare$

### DP-31 Unbounded knapsack

- **Recurrence:**
$$K(w) = \max\Big(0,\ \max_{i : w_i \le w} \big(K(w - w_i) + v_i\big)\Big)$$
- **Why the $0$:** $K(w)$ means \"best value with weight **at most** $w$\". The empty multiset is always allowed, and without the $0$, a capacity that no combination fills exactly would wrongly get $-\infty$. Initialising the array to $0$ does this automatically.
- **1D update:** the 0/1 loop with $w$ **ascending** (§0.6).

**Proof.** Let $U(w)$ be the best value of a multiset of items with weight $\le w$. The empty multiset gives $0$. A non-empty multiset contains some item $i$, and removing one copy leaves a multiset with weight $\le w - w_i$ and value $v_i$ less. Conversely, adding item $i$ to any multiset with weight $\le w - w_i$ gives one with weight $\le w$.

So $U(w) = \max\big(0,\ \max_{i : w_i \le w} U(w - w_i) + v_i\big)$; the parts overlap, but $\max$ is idempotent. The array version, initialised to $0$ with ascending $w$, computes exactly this (Theorem 0.5(b)). $\blacksquare$

### DP-32 Bounded knapsack (item $i$ available $c_i$ times)

- **Binary splitting:** replace item $i$ by bundles of $1, 2, 4, \dots, 2^{k-1}$ copies plus a remainder $r = c_i - (2^k - 1)$, where $k$ is the largest integer with $2^k - 1 \le c_i$. Every count $0..c_i$ is a subset sum of the bundles, so solving 0/1 knapsack (DP-30) over the bundles is exact.
- **Cost:** $O\big(W \sum_i \lg c_i\big)$.
- **Alternative:** a monotonic queue per residue class modulo $w_i$ gives $O(nW)$ (OPT-03).

**Proof.** Let $k$ be maximal with $2^k - 1 \le c$, and let $r = c - (2^k - 1)$. Maximality gives $2^{k+1} - 1 > c$, hence $0 \le r < 2^k$.

**Claim.** The subset sums of $B = \{1, 2, \dots, 2^{k-1}, r\}$ are exactly $\{0, 1, \dots, c\}$.

*Proof.* Every subset sum is $\le \sum B = c$. Now take any $m \in [0, c]$.

- If $m \le 2^k - 1$, write $m$ in binary using $\{1, \dots, 2^{k-1}\}$.
- Otherwise $m \ge 2^k$. Then $m - r \ge 2^k - r > 0$ and $m - r \le c - r = 2^k - 1$, so $m - r$ is representable in binary; add $r$. $\square$

So choosing a subset of the bundles is the same as choosing a count in $\{0..c\}$ (several subsets may give the same count, which is harmless for $\max$). A 0/1 knapsack over the bundles therefore equals the bounded knapsack. There are $\sum_i O(\lg c_i)$ bundles. $\blacksquare$

### DP-33 Subset sum (feasibility)

- **Recurrence:**
$$S(i,t) = S(i-1,t) \vee S(i-1, t - a_i), \qquad S(0,0) = \text{true}$$
- **1D update:** $t$ descending.
- **Bitset version:** $\text{reach} \leftarrow \text{reach} \mid (\text{reach} \ll a_i)$, which is $O(nT/w)$ (OPT-08).

**Proof.** This is the DP-30 decomposition with the feasibility semiring $(\vee, \wedge)$, and the 1D descending loop is correct by Theorem 0.5(a).

**Bitset version:** represent $\{t : S(i,t)\}$ as a bit vector $R_i$. The recurrence $R_i = R_{i-1} \cup (R_{i-1} + a_i)$ is exactly `R | (R << a_i)`, because a left shift by $a_i$ adds $a_i$ to every member of the set. $\blacksquare$

### DP-34 Count subsets with sum $t$

- **Recurrence:**
$$C(t) \mathrel{+}= C(t - a_i) \quad (\text{for each item; } t \text{ descending}), \qquad C(0) = 1$$
- **Note:** zeros in the input double the count, because each zero can be in or out of the subset.

**Proof.** The DP-30 partition (by whether item $i$ is in the subset) is disjoint, and removing $i$ is a bijection, so Theorem 0.2 applies with $(+,\times)$. The descending loop reads row $i-1$ by Theorem 0.5(a).

**Zeros:** if $a_i = 0$, both parts of the partition map onto the same sum, which doubles the count. That's correct, since the subsets with and without that element are different subsets. $\blacksquare$

### DP-35 Partition into two equal-sum subsets

- **Reduction:** let $T = \sum a_i$. If $T$ is odd, the answer is false. Otherwise, the answer is $S(n, T/2)$ from DP-33.

**Proof.** A partition $(A, \bar A)$ with equal sums satisfies $\sum A = T - \sum A$, i.e. $\sum A = T/2$. This requires $T$ to be even. Conversely, any subset with sum $T/2$ and its complement form such a partition. $\blacksquare$

### DP-36 Minimum subset-sum difference

- **Equation:**
$$\text{ans} = T - 2\max\{s \le T/2 : S(n,s)\}$$
- **Why:** one side has sum $s$ and the other $T - s$, so the difference is $T - 2s$, minimised by the largest reachable $s \le T/2$.

**Proof.** For a subset with sum $s$, the difference is $\lvert(T - s) - s\rvert = \lvert T - 2s\rvert$.

**Symmetry:** $s$ is achievable iff $T - s$ is (take the complement), and $\lvert T - 2s\rvert = \lvert T - 2(T-s)\rvert$. So it suffices to consider achievable $s \le T/2$. On that range $T - 2s \ge 0$ is decreasing in $s$, so the minimum is reached at the largest achievable $s \le T/2$. $\blacksquare$

### DP-37 Group (multiple-choice) knapsack

- **Setup:** items are partitioned into groups, and at most one item can be taken from each group.
- **Recurrence:**
$$K_g(w) = \max\Big(K_{g-1}(w),\ \max_{i \in g,\ w_i \le w} \big(K_{g-1}(w - w_i) + v_i\big)\Big)$$
- **1D update:** $w$ descending in the outer loop, and the items of the group in the inner loop. This order makes all items of the group read row $g-1$.

**Proof.** Partition the feasible selections by the item chosen from group $g$: none, or item $i \in g$. Removing it is a bijection onto the selections from groups $1..g-1$ with capacity $w - w_i$, with value change $v_i$. Theorem 0.2 gives the recurrence.

**Loop order:** with $w$ descending in the outer loop and the items inside, the computation of $K[w]$ reads only cells $K[w - w_i] < w$ (for $w_i > 0$). None of those has been written yet in this group's pass, so every candidate reads row $g-1$. This is what enforces "at most one item per group". $\blacksquare$

### DP-38 Two-constraint knapsack (weight and volume)

- **Recurrence:**
$$K(w,u) = \max\big(K(w,u),\ K(w - w_i,\ u - u_i) + v_i\big)$$
with both $w$ and $u$ descending.
- **Cost:** $O(nWU)$.

**Proof.** The decomposition is the same as DP-30, with the state $(w, u)$. For the in-place update, cell $(w - w_i, u - u_i)$ must still hold row $i-1$ when $(w,u)$ is written. With both loops descending, a cell $(w', u')$ has been written before $(w, u)$ in this pass only if $w' > w$, or $w' = w$ and $u' > u$. The source cell has $w' = w - w_i \le w$ and $u' = u - u_i \le u$, and isn't equal to $(w,u)$ when $(w_i, u_i) \ne (0,0)$, so it hasn't been written. An item with $(w_i, u_i) = (0, 0)$ is always taken if $v_i > 0$, so handle it separately. $\blacksquare$

### DP-39 Knapsack by value (large $W$, small values)

- **State:** $M(v)$ = minimum weight needed to achieve value **exactly** $v$.
- **Recurrence:**
$$M(v) = \min\big(M(v),\ M(v - v_i) + w_i\big) \quad (v \text{ descending}), \qquad M(0) = 0,\ M(v>0) = \infty$$
- **Answer:** $\max\{v : M(v) \le W\}$.
- **Cost:** $O(n \sum v_i)$. Use this when $\sum v_i \ll W$. It's also the basis of the knapsack FPTAS (scale the values down, then run this DP).

**Proof.** $M(v)$ is the minimum weight over subsets with total value exactly $v$. The DP-30 decomposition, applied with $(\min, +)$ to weight, with the state indexed by value, gives the recurrence, and $\infty$ marks infeasibility.

Value $v$ is attainable within capacity $W$ iff some subset has value $v$ and weight $\le W$, i.e. iff $M(v) \le W$. So the optimum is the largest such $v$. $\blacksquare$

## Extended recurrences with equational proofs (DP-235 … DP-249)

### DP-235 Target sum (assign $\pm$ to each number)

**Equation.** Let $T = \sum a_i$. The number of sign assignments with signed sum $S$ is
$$\#\Big\{P \subseteq [n] : \sum_{i \in P} a_i = \tfrac{T + S}{2}\Big\}$$
(zero if $T + S$ is odd or $\lvert S\rvert > T$), computed with DP-34.

**Proof.**
$$\begin{aligned}
&(1)\quad \text{A sign assignment } \leftrightarrow \text{ the set } P \text{ of plus-signed indices (a bijection)} \\
&(2)\quad \sum_{i \in P} a_i - \sum_{i \notin P} a_i = S \iff 2\sum_{i \in P} a_i - T = S \iff \sum_{i \in P} a_i = \tfrac{T + S}{2}
\end{aligned}$$
Valid for non-negative $a_i$. $\blacksquare$

### DP-236 Ones and zeroes (most strings within budgets of $z$ zeros and $o$ ones)

**Recurrence.**
$$K(z, o) \leftarrow \max\big(K(z, o),\ K(z - z_i,\ o - o_i) + 1\big)$$
with both $z$ and $o$ descending, for each string $i$.

**Proof.** This is DP-38 (two-constraint 0/1 knapsack) with value 1 per item. The descending order is correct by the DP-38 proof. $\blacksquare$

### DP-237 Coin combinations with bounded counts (coin $j$ at most $c_j$ times)

**Recurrence.**
$$W_j(v) = \sum_{t=0}^{c_j} W_{j-1}(v - t\,c_j)$$
**Telescoped $O(1)$ form:**
$$W_j(v) = W_j(v - c_j) + W_{j-1}(v) - W_{j-1}\big(v - (c_j + 1)\,c_j\big)$$
with out-of-range values $= 0$.

**Proof.**
$$\begin{aligned}
&\text{(P)}\quad \text{partition by the multiplicity } t \in [0, c_j] \text{ of coin } j \\
&\text{(B)}\quad \text{removing all } t \text{ copies is a bijection onto multisets over coins } 1..j-1 \text{ summing to } v - t c_j \\
&\text{(R1)}\quad W_j(v) = \sum_{t=0}^{c_j} W_{j-1}(v - t c_j) \\
&\text{(R2)}\quad W_j(v) - W_j(v - c_j) = \sum_{t=0}^{c_j} W_{j-1}(v - t c_j) - \sum_{t=1}^{c_j+1} W_{j-1}(v - t c_j) = W_{j-1}(v) - W_{j-1}\big(v - (c_j+1) c_j\big)
\end{aligned}$$
$\blacksquare$

### DP-238 Knapsack optimum together with the number of optimal subsets

**Semiring.** Elements are pairs $(x, n)$ = (best value, number of subsets achieving it), with
$$(x, n) \oplus (y, m) = \begin{cases} (x, n) & x > y \\ (y, m) & y > x \\ (x, n + m) & x = y \end{cases}, \qquad (x, n) \otimes (c, 1) = (x + c, n)$$

**Recurrence.** DP-30 with these operations, starting from $K(0, w) = (0, 1)$.

**Proof.**
$$\begin{aligned}
&(1)\quad (\oplus, \otimes) \text{ is a semiring: } \oplus \text{ is associative and commutative with identity } (-\infty, 0), \\
&\qquad \text{and } \otimes \text{ by a constant distributes over } \oplus \text{ (adding } c \text{ preserves which side is larger, and equality).} \\
&(2)\quad \text{The DP-30 partition is disjoint and its maps are bijections, so Theorem 0.2 applies to this non-idempotent } \oplus. \\
&(3)\quad \text{Hence the first component is the optimum, and the second counts the optimal subsets exactly.}
\end{aligned}$$
$\blacksquare$

### DP-239 Profitable schemes (count subsets with $\le G$ members and profit $\ge P$)

**Definition.** $D(g, p)$ = number of subsets of the crimes so far using exactly $g$ members, with capped profit $\min(P, \text{profit}) = p$.

**Recurrence.** For each crime $i$, iterating $g$ descending:
$$D(g, p) \mathrel{+}= \sum_{p' : \min(P,\ p' + \pi_i) = p} D(g - g_i,\ p')$$

**Answer:** $\sum_{g \le G} D(g, P)$.

**Proof.**
$$\begin{aligned}
&(1)\quad \textbf{Cap compatibility: } \min\big(P, \min(P, a) + b\big) = \min(P, a + b) \text{ for } a, b \ge 0. \\
&\qquad \text{If } a \ge P, \text{ both sides equal } P; \text{ otherwise } \min(P, a) = a. \\
&(2)\quad \text{So the capped profit after adding crime } i \text{ depends only on the capped profit before it, which makes the state sufficient.} \\
&(3)\quad \text{The include/exclude partition is disjoint and bijective (DP-34), so the counts add.} \\
&(4)\quad \text{Profit} \ge P \iff \text{capped profit} = P.
\end{aligned}$$
$\blacksquare$

### DP-240 Knapsack with dependencies (main items with attachments)

**Reduction.** Each main item $m$ together with its attachments $A_m$ becomes a **group** whose options are $\{\text{none}\} \cup \{\{m\} \cup X : X \subseteq A_m\}$. Solve with DP-37.

**Proof.**
$$\begin{aligned}
&(1)\quad \text{A feasible selection picks, for each main item } m, \text{ either nothing from } \{m\} \cup A_m, \\
&\qquad \text{or } m \text{ plus any subset of } A_m \text{ (an attachment requires its main item).} \\
&(2)\quad \text{The choices for different } m \text{ are independent apart from the shared capacity,} \\
&\qquad \text{so this is exactly one option per group, which is DP-37's model.}
\end{aligned}$$
**Cost:** $O\big(W \sum_m 2^{\lvert A_m\rvert}\big)$. $\blacksquare$

### DP-241 Knapsack with exactly $k$ items

**Recurrence.**
$$K(i, c, w) = \max\big(K(i-1, c, w),\ K(i-1, c-1, w - w_i) + v_i\big)$$
$$K(0, 0, w) = 0, \qquad K(0, c > 0, w) = -\infty$$

**Proof.** This is the DP-30 partition, with the item count as a coordinate: taking item $i$ maps the state $(c, w) \to (c - 1, w - w_i)$. The $-\infty$ base enforces "exactly $c$". $\blacksquare$

### DP-242 Fewest coins with bounded counts (monotonic-deque form)

**Recurrence.**
$$M_j(v) = \min_{0 \le t \le c_j} \big(M_{j-1}(v - t\,c_j) + t\big)$$

**Deque form.** Write $v = r + q c_j$ with $0 \le r < c_j$. Then
$$M_j(r + q c_j) = q + \min_{q - c_j \le q' \le q} \big(M_{j-1}(r + q' c_j) - q'\big)$$
which is a sliding-window minimum in $q$ (OPT-03).

**Proof.**
$$\begin{aligned}
&\text{(R1)}\quad \text{partition by the multiplicity } t \text{ (DP-237), with cost } + t \\
&\text{(R2)}\quad \text{substitute } q' = q - t: \quad M_{j-1}(r + q' c_j) + (q - q') = q + \big(M_{j-1}(r + q' c_j) - q'\big)
\end{aligned}$$
The constant $q$ factors out of the minimum. **Cost:** $O(V)$ per coin type. $\blacksquare$

### DP-243 Partition into $k$ subsets of equal sum (bitmask)

**Definition.** Target $t = T/k$. $F(S)$ = "the items in $S$ can be placed so that every bucket except the current one is exactly full".

**Recurrence.**
$$F(S) = \bigvee_{i \in S} \Big(F(S \setminus \{i\}) \wedge \big(\sigma(S \setminus \{i\}) \bmod t\big) + a_i \le t\Big), \qquad F(\emptyset) = \text{true}$$
where $\sigma(S) = \sum_{i \in S} a_i$.

**Answer:** $F([n])$.

**Proof.**
$$\begin{aligned}
&(1)\quad \text{Fill buckets one at a time. If the items } S \text{ have been placed and every closed bucket is full,} \\
&\qquad \text{the open bucket's load is } \sigma(S) - t \cdot \#\text{closed} = \sigma(S) \bmod t \\
&\qquad \text{(load } 0 \text{ means a bucket was just closed).} \\
&(2)\quad \text{So the load is a function of } S, \text{ and } S \text{ alone is a sufficient state.} \\
&(3)\quad \text{Partition by the last item placed; it fits iff load} + a_i \le t. \\
&(4)\quad \text{Every valid } k\text{-partition gives an insertion order bucket by bucket, so the answer is complete.}
\end{aligned}$$
**Cost:** $O(n 2^n)$. $\blacksquare$

### DP-244 Maximum subset sum divisible by $k$

**Recurrence.**
$$D(i, r) = \max\Big(D(i-1, r),\ D\big(i-1,\ (r - a_i) \bmod k\big) + a_i\Big)$$
$$D(0, 0) = 0, \qquad D(0, r \ne 0) = -\infty$$

**Answer:** $D(n, 0)$.

**Proof.** This is the DP-30 partition with the state "sum mod $k$". Modular addition $(r' + a_i) \bmod k$ depends only on $r'$, so the state is sufficient (a homomorphism $\mathbb Z \to \mathbb Z_k$). $\blacksquare$

### DP-245 Count subsets whose sum is divisible by $k$

**Recurrence.**
$$C(i, r) = C(i-1, r) + C\big(i-1,\ (r - a_i) \bmod k\big), \qquad C(0, 0) = 1$$

**Answer:** $C(n, 0)$, which includes the empty set.

**Proof.** This is DP-244's argument in the counting semiring. The include/exclude partition is disjoint and its maps are bijections. $\blacksquare$

### DP-246 Subset sum with negative numbers

**Equation.** Let $N^- = \sum_{a_i < 0} a_i$ and $N^+ = \sum_{a_i > 0} a_i$. Every subset sum lies in $[N^-, N^+]$, so index the array by $t - N^-$ with size $N^+ - N^- + 1$.

**Proof.**
$$\begin{aligned}
&\sum_{i \in S} a_i \ge \sum_{i \in S,\ a_i < 0} a_i \ge N^- \\
&\sum_{i \in S} a_i \le \sum_{i \in S,\ a_i > 0} a_i \le N^+
\end{aligned}$$
The DP-33 recurrence is unchanged. With negative $a_i$, the in-place loop must run in the direction **away** from the source cell ($t$ ascending when $a_i < 0$), by Theorem 0.5's argument. $\blacksquare$

### DP-247 Minimum cost of travel passes (1-, 7- and 30-day)

**Recurrence.** For each day $d$:
$$T(d) = \begin{cases} T(d-1) & d \text{ is not a travel day} \\ \min\big(T(d-1) + c_1,\ T(d-7)^+ + c_7,\ T(d-30)^+ + c_{30}\big) & d \text{ is a travel day} \end{cases}$$
where $T(x)^+ = T(\max(0, x))$ and $T(0) = 0$.

**Proof.**
$$\begin{aligned}
&(1)\quad \text{Consider the pass covering the last travel day } d, \text{ with duration } D. \text{ Shifting it to end exactly at } d \\
&\qquad \text{only uncovers days} \le d - D \text{ that are still covered by the other passes, or none after } d \text{ in this prefix,} \\
&\qquad \text{so WLOG it covers } [d - D + 1, d]. \\
&(2)\quad \text{The remaining passes must cover the travel days} \le d - D \text{: an optimal solution of the prefix } d - D \text{ (Theorem 0.3).} \\
&(3)\quad \text{Non-travel days need no pass, so } T(d) = T(d-1). \\
&(4)\quad \text{Theorem 0.2 over } D \in \{1, 7, 30\}.
\end{aligned}$$
$\blacksquare$

### DP-248 Minimum cost to reach weight at least $W$ (unbounded items)

**Recurrence.**
$$M(w) = \min_i \Big(c_i + M\big(\max(0,\ w - w_i)\big)\Big), \qquad M(0) = 0$$

**Proof.**
$$\begin{aligned}
&\text{(B)}\quad \text{removing one copy of item } i: \quad \sum \ge w \iff \sum - w_i \ge w - w_i, \text{ and a threshold} \le 0 \text{ is met by the empty multiset} \\
&\text{(R)}\quad \text{Theorem 0.2 (idempotent cover), with } (\min, +).
\end{aligned}$$
$\blacksquare$

### DP-249 Number of ways to roll $n$ dice with $k$ faces summing to $t$

**Recurrence.**
$$R(n, t) = \sum_{f=1}^{\min(k, t)} R(n-1,\ t - f), \qquad R(0, 0) = 1$$

**$O(nt)$ form:** with prefix sums over $t$ (OPT-02).

**Proof.** Partition by the value of the last die. Removing it is a bijection onto rolls of $n - 1$ dice summing to $t - f$. The parts are disjoint. $\blacksquare$
