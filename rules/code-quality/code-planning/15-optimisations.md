# Dynamic Programming — Optimisations

> **Conventions.** §0.x and Theorem 0.x refer to [Foundations and theorems](01-foundations-and-theorems.md). Every `DP-` and `OPT-` ID is listed in [Master tables](16-master-tables.md). Core entries (IDs below 200) use the proof style of §0.13; extended entries (IDs 200 and up) use the numbered (P)/(B)/(R) equation format of §0.14.

## Optimisations (OPT-01 … OPT-12)

Each optimisation is an equation that removes a factor from $\#\text{states} \times \#\text{transitions}$.

### OPT-01 Rolling array

$$dp[i][\cdot] \text{ depends on rows } i-1..i-k \;\Rightarrow\; \text{store } dp[i \bmod (k+1)][\cdot]$$

Space drops from $O(n \cdot W)$ to $O(k \cdot W)$ (§0.8).

**Proof.** This is Theorem 0.7. $\blacksquare$

### OPT-02 Prefix sums over transitions

When the transition is a sum over a contiguous range:

$$dp[i][j] = \sum_{t = j - a}^{j - b} dp[i-1][t] = S_{i-1}[j - b] - S_{i-1}[j - a - 1]$$

This cuts each transition from $O(a - b)$ to $O(1)$ (used in DP-115).

**Proof.** With $S_{i-1}[x] = \sum_{t \le x} dp[i-1][t]$, a telescoping sum gives

$$\sum_{t=a'}^{b'} dp[i-1][t] = S_{i-1}[b'] - S_{i-1}[a'-1],$$

which is exactly the transition, computed in $O(1)$ per cell after an $O(\text{width})$ pass to build $S_{i-1}$. $\blacksquare$

### OPT-03 Monotonic deque (sliding-window max/min transitions)

$$dp[i] = a_i + \max_{i - k \le j < i} dp[j]$$

Keep a deque of indices with **decreasing** $dp$ values. Pop from the back any index dominated by the new one, and from the front any index outside the window. Each index enters and leaves once, so the whole DP is $O(n)$ instead of $O(nk)$.

**Proof.** **Invariant:** the deque holds indices in increasing order, with strictly decreasing $dp$ values, and it contains every index in the window that could still become the window maximum.

- **Back removal.** When index $i$ arrives, every back index $j$ with $dp[j] \le dp[i]$ is removed. Such a $j$ can never be the unique maximum again: every future window that contains $j$ also contains $i$ (because $i > j$ leaves the window later), and $dp[i] \ge dp[j]$.
- **Front removal.** Only indices that have left the window are removed from the front.

So the front is the maximum of the window. Each index is pushed once and popped at most once, so the total work is $O(n)$. $\blacksquare$

### OPT-04 Convex hull trick

$$dp[i] = \min_{j < i} \big(dp[j] + b_j \cdot x_i\big) + c_i$$

Each $j$ defines a line $y = b_j x + dp[j]$, and $dp[i]$ queries the lower envelope of the lines at $x_i$.

- With monotone slopes and monotone query points: a deque, $O(n)$ total.
- Otherwise: a Li Chao tree, $O(n \lg n)$.

**Proof.** For each $j$, $dp[j] + b_j x_i$ is the line $\ell_j(x) = b_j x + dp[j]$ evaluated at $x = x_i$. So $dp[i] = \min_j \ell_j(x_i) + c_i$, which is a query on the lower envelope of the lines.

**Monotone case.** Suppose the slopes are added in decreasing order and the queries $x_i$ are non-decreasing. Lines $\ell_1, \ell_2, \ell_3$ with $m_1 > m_2 > m_3$ satisfy: $\ell_2$ is never strictly minimal iff

$$x(\ell_1, \ell_3) \le x(\ell_1, \ell_2), \qquad \text{where } x(\ell_a, \ell_b) = \frac{c_b - c_a}{m_a - m_b}$$

is the $x$-coordinate where they intersect. In words, $\ell_3$ overtakes $\ell_1$ no later than $\ell_2$ does.

Removing such middle lines keeps the envelope, and with non-decreasing queries the optimal line's position in the deque never moves left. So the front can be popped once it's beaten, which gives amortised $O(1)$ per operation. $\blacksquare$

### OPT-05 Divide-and-conquer optimisation

$$dp[i][j] = \min_{k < j} \big(dp[i-1][k] + C(k, j)\big), \qquad \text{if } \mathrm{opt}(i, j) \le \mathrm{opt}(i, j+1)$$

Compute the middle $j$ first, then recurse on each half with a restricted range of $k$. Each layer costs $O(n \lg n)$ instead of $O(n^2)$. The monotonicity holds when $C$ satisfies the quadrangle inequality.

**Proof.**

**Monotonicity from the quadrangle inequality (QI).** Let $f(k) = dp[i-1][k]$, and assume

$$C(k_1, j_1) + C(k_2, j_2) \le C(k_1, j_2) + C(k_2, j_1) \quad \text{for } k_1 < k_2,\ j_1 < j_2.$$

Let $a = \mathrm{opt}(j)$ be the **largest** minimiser for $j$, and let $b < a$. Optimality of $a$ for $j$ gives $f(a) - f(b) \le C(b,j) - C(a,j)$. QI with $k_1 = b$, $k_2 = a$, $j_1 = j$, $j_2 = j+1$ gives $C(b,j) - C(a,j) \le C(b,j+1) - C(a,j+1)$. Chaining these:

$$f(a) + C(a, j+1) \le f(b) + C(b, j+1),$$

so no $b < a$ beats $a$ at $j + 1$. Hence $\mathrm{opt}(j+1) \ge \mathrm{opt}(j)$.

**Cost.** Solve the middle column $j_m$ by scanning its allowed range $[L, R]$. The left half then only needs $k \in [L, \mathrm{opt}(j_m)]$, and the right half $k \in [\mathrm{opt}(j_m), R]$. At each recursion depth the ranges overlap only at their endpoints, so the total scan per depth is $O(n)$, and there are $O(\lg n)$ depths. $\blacksquare$

### OPT-06 Knuth's optimisation

$$dp[i][j] = \min_{i \le k < j} \big(dp[i][k] + dp[k+1][j]\big) + C(i,j), \qquad \mathrm{opt}(i, j-1) \le \mathrm{opt}(i,j) \le \mathrm{opt}(i+1, j)$$

This applies when $C$ satisfies the quadrangle inequality and is monotone on nested intervals. Restricting $k$ to the bracket telescopes the work, giving $O(n^2)$ instead of $O(n^3)$ (DP-55, DP-56).

**Proof (cost, given the bracket).** For a fixed length $\ell = j - i$, the work for interval $(i, j)$ is $\mathrm{opt}(i+1, j) - \mathrm{opt}(i, j-1) + 1$. Summing over $i$ (with $j = i + \ell$) telescopes, because $\mathrm{opt}(i+1, i+\ell)$ appears with a plus sign in term $i$ and $\mathrm{opt}(i+1, i+\ell)$ appears with a minus sign in term $i+1$:

$$\sum_i \big(\mathrm{opt}(i+1, j) - \mathrm{opt}(i, j-1) + 1\big) \le \mathrm{opt}(n - \ell, n) - \mathrm{opt}(1, \ell) + n = O(n).$$

So each length costs $O(n)$, and the $n$ lengths cost $O(n^2)$ in total.

**The bracket itself** (Yao, 1980): $\mathrm{opt}(i, j-1) \le \mathrm{opt}(i,j) \le \mathrm{opt}(i+1,j)$ holds when $C$ satisfies the QI and is monotone on nested intervals ($C(b,c) \le C(a,d)$ for $[b,c] \subseteq [a,d]$). The proof first shows by induction on length that $dp$ inherits the QI, then repeats the OPT-05 exchange argument in both directions. Before using the bracket, verify both conditions for your $C$. For DP-55, $C = S(i,j)$ satisfies the QI with equality. $\blacksquare$

### OPT-07 Matrix exponentiation

$$\mathbf{v}_{n} = M^{n}\, \mathbf{v}_0$$

For any linear recurrence of order $k$ (DP-01, DP-46, DP-104), this costs $O(k^3 \lg n)$. It also works in other semirings (DP-74).

**Proof.** If $\mathbf v_n = M \mathbf v_{n-1}$, then by induction $\mathbf v_n = M^n \mathbf v_0$. Write $n = \sum_b 2^b$ in binary. Then $M^n = \prod_b M^{2^b}$, and each $M^{2^b}$ is the square of $M^{2^{b-1}}$. That's at most $2\lfloor \lg n \rfloor$ multiplications.

Associativity, which holds in any semiring, is what makes it valid to regroup the product this way. $\blacksquare$

### OPT-08 Bitset parallelism

$$\text{reach}_i = \text{reach}_{i-1} \mid (\text{reach}_{i-1} \ll a_i)$$

Boolean DPs process $w$ states per machine word, a factor-of-$w$ speed-up (DP-33).

**Proof.** For a bit vector $R$ representing a set $X \subseteq [0, T]$, the vector $R \ll a$ represents $X + a$, truncated to $[0, T]$. So $R \mid (R \ll a)$ represents $X \cup (X + a)$, which is the DP-33 transition. A word operation processes $w$ elements at once. $\blacksquare$

### OPT-09 Lagrangian relaxation ("Aliens" / WQS binary search)

If $g(k)$ = the best cost using **exactly** $k$ items is convex in $k$, solve the unconstrained problem

$$h(\lambda) = \min_{\text{solutions}} \big(\text{cost} - \lambda \cdot \text{count}\big)$$

and binary search for the $\lambda$ at which the optimal count equals $k$. This removes the $k$ dimension from the state.

**Proof.** Let $g(k)$ be convex. For a given $k$, any slope $\lambda$ in the subdifferential $[g(k) - g(k-1),\ g(k+1) - g(k)]$ makes $k$ a minimiser of $g(k') - \lambda k'$ over $k'$. Convexity guarantees that this interval is non-empty and that these intervals cover all $\lambda$ in order.

So $h(\lambda) = \min_{k'} (g(k') - \lambda k')$, which is computable without the count dimension, satisfies

$$h(\lambda) = g(k) - \lambda k \;\Rightarrow\; g(k) = h(\lambda) + \lambda k.$$

As $\lambda$ increases, the optimal count is non-decreasing, so binary search on $\lambda$ finds the right slope. Ties in the optimal count must be broken consistently, for example always taking the smallest count. $\blacksquare$

### OPT-10 Meet in the middle

Split the $n$ items into two halves, enumerate the $2^{n/2}$ subsets of each, sort one list, and combine them by binary search or two pointers:

$$O(2^n) \;\to\; O\big(2^{n/2}\, n\big)$$

**Proof.** Every subset $X$ of the items is uniquely $X_L \cup X_R$, with $X_L$ from the left half and $X_R$ from the right half, and additive objectives split as $f(X) = f(X_L) + f(X_R)$.

For a target or constraint on the sum, sort the right sums. Then, for each left sum, the best compatible right sum can be found by binary search, which is correct because the right list is sorted. The cost is $2 \cdot 2^{n/2}$ enumerations plus $O(2^{n/2} \lg 2^{n/2}) = O(2^{n/2} n)$ for sorting and searching. $\blacksquare$

### OPT-11 Hirschberg (linear-space reconstruction)

For two-sequence DPs, compute the forward DP on $x_{1..m/2}$ and the backward DP on $x_{m/2+1..m}$. The best split column for row $m/2$ is

$$j^* = \arg\max_j \big(\mathrm{fwd}(m/2, j) + \mathrm{bwd}(m/2, j)\big)$$

Recurse on the two halves. The cost is $O(mn)$ time with $O(\min(m,n))$ space, **including** reconstruction.

**Proof.** Every alignment path from $(0,0)$ to $(m,n)$ crosses row $m/2$ at some column $j$. Its score splits as

(best path $(0,0) \to (m/2, j)$) + (best path $(m/2, j) \to (m,n)$) $= \mathrm{fwd}(m/2, j) + \mathrm{bwd}(m/2, j)$.

So $\mathrm{OPT} = \max_j(\mathrm{fwd} + \mathrm{bwd})$, and the maximising $j^*$ lies on an optimal path.

Recursing on the two sub-rectangles gives a total work of $mn\,(1 + \tfrac12 + \tfrac14 + \cdots) \le 2mn$, while only $O(n)$ space is in use at any time. $\blacksquare$

### OPT-12 State reduction by dominance

If state $s$ is dominated by $s'$ (equal or better on every future-relevant attribute), drop $s$. Examples: LIS tails (DP-09), Pareto fronts in two-criteria knapsacks. The surviving states form a frontier that is often much smaller than the full table.

**Proof.** Suppose state $s'$ dominates $s$: every completion $\rho$ that is feasible from $s$ is also feasible from $s'$, with $\mathrm{val}(s' \cdot \rho) \ge \mathrm{val}(s \cdot \rho)$. Then

$$\max_{\rho} \mathrm{val}(s \cdot \rho) \le \max_{\rho} \mathrm{val}(s' \cdot \rho),$$

so deleting $s$ doesn't change the optimum. $\blacksquare$
