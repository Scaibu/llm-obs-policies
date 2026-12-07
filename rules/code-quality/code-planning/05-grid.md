# Dynamic Programming — Grid DP

> **Conventions.** §0.x and Theorem 0.x refer to [Foundations and theorems](01-foundations-and-theorems.md). Every `DP-` and `OPT-` ID is listed in [Master tables](16-master-tables.md). Core entries (IDs below 200) use the proof style of §0.13; extended entries (IDs 200 and up) use the numbered (P)/(B)/(R) equation format of §0.14.

## Core recurrences (DP-40 … DP-46)

The state is a cell $(i,j)$. The last decision is which neighbour you came from. Fill in row-major order (or reverse row-major for suffix states).

### DP-40 Unique paths (right/down moves)

- **Recurrence:**
$$P(i,j) = P(i-1,j) + P(i,j-1), \qquad P(1,j) = P(i,1) = 1$$
- **Closed form:**
$$P(m,n) = \binom{m+n-2}{m-1}$$
(choose which of the $m+n-2$ moves are "down").
- **With obstacles:** $P(i,j) = 0$ on blocked cells; the closed form no longer applies.

**Proof.** Partition the monotone paths to $(i,j)$ by their last move. Down moves come from $(i-1,j)$, right moves from $(i,j-1)$; the parts are disjoint, and deleting the last move is a bijection. Theorem 0.2 with $(+,\times)$ gives the recurrence.

**Closed form:** a path from $(1,1)$ to $(m,n)$ is a word with $m - 1$ D's and $n - 1$ R's, and conversely every such word is a path. There are $\binom{m+n-2}{m-1}$ such words.

**Obstacles:** paths through a blocked cell are excluded by setting $P = 0$ there. The decomposition still holds for the remaining cells. $\blacksquare$

### DP-41 Minimum path sum

- **Recurrence:**
$$G(i,j) = c(i,j) + \min\big(G(i-1,j),\ G(i,j-1)\big)$$
with out-of-grid values $= \infty$, except $G(1,1) = c(1,1)$.
- **1D update:** $G[j] = c(i,j) + \min(G[j], G[j-1])$. Here $G[j]$ still holds the "up" value and $G[j-1]$ the new "left" value.

**Proof.** This is the DP-40 decomposition with $(\min, +)$. The path cost is additive, and the last cell contributes $c(i,j)$.

**1D update:** when cell $j$ of row $i$ is written, $G[j]$ still holds row $i-1$ (up), and $G[j-1]$ has already been overwritten with row $i$ (left), which is exactly what the recurrence needs. $\blacksquare$

### DP-42 Largest square of 1s

- **State:** $S(i,j)$ = side length of the largest all-1 square with its **bottom-right corner** at $(i,j)$.
- **Recurrence:**
$$S(i,j) = \begin{cases} 1 + \min\big(S(i-1,j),\ S(i,j-1),\ S(i-1,j-1)\big) & \text{cell} = 1 \\ 0 & \text{cell} = 0 \end{cases}$$
- **Why the min of three:** a square of side $k$ ending at $(i,j)$ exists iff squares of side $k-1$ end at the top, left and diagonal neighbours.
- **Answer:** $\max S^2$ (area).

**Proof.** Let $t = \min\big(S(i-1,j), S(i,j-1), S(i-1,j-1)\big)$, and suppose cell $(i,j) = 1$.

**$S(i,j) \le t + 1$.** If a $k \times k$ all-1 square ends at $(i,j)$ with $k \ge 2$, then its three $(k-1) \times (k-1)$ sub-squares ending at $(i-1,j)$, $(i,j-1)$ and $(i-1,j-1)$ are all-1. So each of the three values is $\ge k - 1$, hence $t \ge k - 1$. For $k = 1$ the bound is trivial.

**$S(i,j) \ge t + 1$.** The three $t \times t$ squares ending at the up, left and diagonal neighbours, together with cell $(i,j)$, cover the $(t+1) \times (t+1)$ square ending at $(i,j)$:

| Part of the big square | Covered by |
|---|---|
| Rows $i-t..i-1$, columns $j-t..j-1$ | Diagonal square |
| Rows $i-t..i-1$, column $j$ | Up square |
| Row $i$, columns $j-t..j-1$ | Left square |
| Cell $(i,j)$ | Given |

So that square is all-1. $\blacksquare$

### DP-43 Dungeon (minimum starting health), a reverse DP

- **State:** $H(i,j)$ = the minimum health needed **on entering** $(i,j)$ to reach the goal alive (health always $\ge 1$).
- **Recurrence:**
$$H(i,j) = \max\Big(1,\ \min\big(H(i+1,j),\ H(i,j+1)\big) - d(i,j)\Big)$$
- **Why reverse:** the requirement at a cell depends on the **future**: the best next cell. Forward states would need to carry two quantities (current health and minimum health so far), and neither dominates the other.
- **Base:** at the goal, $H = \max(1, 1 - d)$. Out-of-grid cells are $\infty$.

**Proof.** Health after entering $(i,j)$ with $h$ is $h + d(i,j)$. Survival needs $h \ge 1$ on entry (you're alive when you enter) and $h + d(i,j) \ge 1$. Continuing to the next cell $n$ needs $h + d(i,j) \ge H(n)$.

So the feasible $h$ are those with $h \ge 1$, $h \ge 1 - d$, and $h \ge \min_n H(n) - d$ (choosing the best next cell). Since $H(n) \ge 1$, the condition $h \ge 1 - d$ is implied by the third. Hence $H(i,j) = \max(1, \min_n H(n) - d(i,j))$. The goal has no next cell, which gives $\max(1, 1 - d)$.

**Why forward DP fails:** a forward state would have to rank partial paths by two quantities, (current health, minimum prefix health), and neither dominates the other. So no single scalar satisfies Theorem 0.3. $\blacksquare$

### DP-44 Falling path (three parents)

- **Recurrence:**
$$F(i,j) = a(i,j) + \min\big(F(i-1,j-1),\ F(i-1,j),\ F(i-1,j+1)\big)$$
with out-of-range parents $= \infty$.

**Proof.** Partition the paths ending at $(i,j)$ by their parent column $j' \in \{j-1, j, j+1\}$. The rest is the DP-41 argument with $(\min, +)$. $\blacksquare$

### DP-45 Two walkers (cherry pickup)

- **Problem:** two paths from the top-left to the bottom-right (right/down moves), maximising the cherries collected; a shared cell counts once.
- **Key insight:** move both walkers simultaneously. After $t$ steps, a walker in row $r$ is in column $t - r$.
- **State:** $C(t, r_1, r_2)$.
- **Recurrence:**
$$C(t, r_1, r_2) = g(r_1, t - r_1) + [r_1 \ne r_2]\, g(r_2, t - r_2) + \max_{\delta_1, \delta_2 \in \{0, 1\}} C(t-1,\ r_1 - \delta_1,\ r_2 - \delta_2)$$
- **Cost:** $O(n^3)$. The naive "best path, then second best" approach is wrong, because the greedy first path can block a better pair of paths.

**Proof.**

**Synchronisation.** Both walkers make $2n - 2$ moves. Index a path by time $t$; at time $t$ the walker is on the anti-diagonal $r + c = t$. Two paths can share a cell only at the **same** time $t$, because a cell determines $t = r + c$. So the cherries collected by the union of the two paths are

$$\sum_t \Big(g(p^1_t) + [p^1_t \ne p^2_t]\, g(p^2_t)\Big)$$

which is a sum of per-time terms that depend only on the two positions at that time.

**Decomposition.** Partition the pairs of paths reaching $(t, r_1, r_2)$ by their previous rows $(r_1 - \delta_1, r_2 - \delta_2)$. Removing time $t$ is a bijection onto the pairs reaching that predecessor, and the value changes by the time-$t$ term. Theorem 0.2 with $(\max, +)$ applies.

**Why two greedy passes fail:** taking the best single path first and then the best path on what's left can do worse than the optimal pair. A first path through a central cluster can force the second path to miss two separate side clusters that two coordinated paths would both reach. $\blacksquare$

### DP-46 Domino tilings of $2 \times n$ and $3 \times n$

- **$2 \times n$:**
$$T(n) = T(n-1) + T(n-2)$$
The last column is either one vertical domino or two stacked horizontal ones.
- **$3 \times n$:**
$$T(n) = 4T(n-2) - T(n-4), \qquad T(0) = 1,\ T(2) = 3,\ T(\text{odd}) = 0$$
This follows from a profile DP over the shape of the right edge. Check: $T(4) = 4 \cdot 3 - 1 = 11$ ✓.
- **General $k \times n$:** profile (broken-profile) DP with $2^k$ states per column.

**Proof ($2 \times n$).** The top-left cell is covered either by a vertical domino (the rest is a $2 \times (n-1)$ board) or by a horizontal domino. In the latter case the bottom-left cell must also be covered by a horizontal domino, because a vertical one would need the top-left cell. The rest is then a $2 \times (n-2)$ board.

**Proof ($3 \times n$).** Let $U(n)$ be the number of tilings of a $3 \times n$ board with its top-left cell removed. By symmetry, the bottom-left version also has $U(n)$ tilings. Look at the left column.

**Full board.** The three left cells are covered by three horizontals (leaving $T(n-2)$), or by a vertical over rows 1–2 plus a horizontal in row 3 (leaving a $3 \times (n-1)$ board missing one corner: $U(n-1)$), or by the mirror image (another $U(n-1)$). Two verticals don't fit in 3 rows. So

$$T(n) = T(n-2) + 2U(n-1).$$

**Corner-missing board.** Rows 2–3 of the left column are covered either by one vertical (leaving $T(n-1)$), or by two horizontals. In the second case, cell $(1, 2)$ can only be covered by a horizontal reaching $(1, 3)$, leaving a $3 \times (n-2)$ board with a corner missing. So

$$U(n) = T(n-1) + U(n-2).$$

**Eliminate $U$.** From the first equation, $U(n-1) = \frac{T(n) - T(n-2)}{2}$. Shift the second equation to $U(n+1) = T(n) + U(n-1)$ and substitute:

$$\frac{T(n+2) - T(n)}{2} = T(n) + \frac{T(n) - T(n-2)}{2} \;\Rightarrow\; T(n+2) = 4T(n) - T(n-2).$$

**Bases:** $T(0) = 1$ and $U(1) = 1$ give $T(2) = 1 + 2 = 3$. $\blacksquare$

## Extended recurrences with equational proofs (DP-250 … DP-259)

### DP-250 Minimum falling path where adjacent rows use different columns

**Recurrence.**
$$F(i,j) = a(i,j) + \min_{j' \ne j} F(i-1, j')$$
Evaluate it in $O(1)$ per cell from the row's best and second-best values (DP-103).

**Proof.** Partition by the column $j'$ of the previous row. Removing the last row is a bijection, and the cost is additive. The best/second-best identity is proved in DP-103. **Cost:** $O(n^2)$ for an $n \times n$ grid. $\blacksquare$

### DP-251 Number of monotone paths whose sum is divisible by $k$

**Recurrence.**
$$P(i,j,r) = P\big(i-1, j, (r - a_{ij}) \bmod k\big) + P\big(i, j-1, (r - a_{ij}) \bmod k\big)$$

**Answer:** $P(m, n, 0)$.

**Proof.** This is the DP-40 partition by the last move, with the extra coordinate "path sum mod $k$". The update $r = (r' + a_{ij}) \bmod k$ is a bijection $r' \leftrightarrow r$ for a fixed $a_{ij}$, so each predecessor residue is determined uniquely. $\blacksquare$

### DP-252 Maximal all-ones rectangle

**Recurrence.**
$$h(i,j) = \begin{cases} h(i-1, j) + 1 & \text{cell} = 1 \\ 0 & \text{cell} = 0 \end{cases}$$
$$\text{ans} = \max_i \mathrm{Hist}(h(i, \cdot)), \qquad \mathrm{Hist}(h) = \max_j h_j \big(R_j - L_j - 1\big)$$
where $L_j$ / $R_j$ is the nearest index to the left / right with $h < h_j$ (found with a monotonic stack).

**Proof.**
$$\begin{aligned}
&(1)\quad h(i,j) = \text{the number of consecutive 1s ending at row } i \text{ in column } j \text{ (induction on } i). \\
&(2)\quad \text{An all-1 rectangle with bottom row } i \text{ and columns } [l, r] \text{ exists with height } H \iff H \le \min_{l \le j \le r} h(i,j). \\
&\qquad \text{So the best rectangle with bottom row } i \text{ is the largest histogram rectangle of } h(i, \cdot). \\
&(3)\quad \text{The histogram optimum has height } \min_{[l,r]} h = h_{j^*} \text{ for some bar } j^*; \text{ for that height the widest interval is } (L_{j^*}, R_{j^*}). \\
&\qquad \text{Taking the max over } j^* \text{ covers every candidate.}
\end{aligned}$$
$\blacksquare$

### DP-253 Number of all-ones square submatrices

**Equation.**
$$N = \sum_{i,j} S(i,j)$$
with $S$ from DP-42.

**Proof.** A square is identified by its bottom-right corner $(i,j)$ and its side $q$. An all-1 square of side $q$ with that corner exists iff $q \le S(i,j)$, by DP-42 and the fact that sub-squares of an all-1 square are all-1. So each corner contributes $S(i,j)$ squares. $\blacksquare$

### DP-254 Gold mine (move right, right-up or right-down)

**Recurrence.**
$$G(i,j) = g(i,j) + \max\big(G(i-1, j-1),\ G(i, j-1),\ G(i+1, j-1)\big)$$
with out-of-grid values $= -\infty$ and $G(i, 1) = g(i, 1)$.

**Answer:** $\max_i G(i, n)$.

**Proof.** Partition by the row of the previous column, as in DP-44 with $\max$. $\blacksquare$

### DP-255 Tilings of a $2 \times n$ board with dominoes and L-trominoes

**Definition.**

- $f(n)$ = tilings of the full $2 \times n$ board.
- $g(n)$ = tilings of a $2 \times (n-1)$ board plus the top cell of column $n$. By reflection, the same count holds for the bottom cell.

**Recurrence.**
$$f(n) = 2f(n-1) + f(n-3), \qquad f(0) = 1,\ f(1) = 1,\ f(2) = 2$$

**Proof.**
$$\begin{aligned}
&(1)\quad \text{Right edge of the full board: a vertical domino } (f(n-1)), \text{ two horizontal dominoes } (f(n-2)), \\
&\qquad \text{or a tromino covering column } n \text{ and one cell of column } n-1 \text{ (two orientations, each leaving a } g(n-1) \text{ shape):} \\
&\qquad\qquad f(n) = f(n-1) + f(n-2) + 2g(n-1) \\
&(2)\quad \text{The protruding cell: a horizontal domino on top of columns } n-1, n \text{ (leaving the mirrored } g(n-1)), \\
&\qquad \text{or a tromino covering it and all of column } n-1 \text{ (leaving } f(n-2)): \\
&\qquad\qquad g(n) = g(n-1) + f(n-2) \\
&(3)\quad \text{Subtract (1) at } n-1 \text{ from (1) at } n: \\
&\qquad\qquad f(n) - f(n-1) = f(n-1) - f(n-3) + 2\big(g(n-1) - g(n-2)\big) \\
&(4)\quad \text{By (2), } g(n-1) - g(n-2) = f(n-3), \text{ so } f(n) = 2f(n-1) + f(n-3).
\end{aligned}$$
**Check:** $f(3) = 2 \cdot 2 + 1 = 5$ and $f(4) = 2 \cdot 5 + 1 = 11$. $\blacksquare$

### DP-256 Knight dialer (count $n$-digit numbers formed by knight moves on a keypad)

**Recurrence.**
$$K(m, d) = \sum_{d' \in \mathrm{Nbr}(d)} K(m-1, d'), \qquad K(1, d) = 1$$

**Answer:** $\sum_d K(n, d)$.

**Proof.** This is a walk count (DP-76): partition by the previous digit; the map is a bijection. Equivalently, $\mathbf K_m = A^{m-1}\mathbf 1$, so OPT-07 gives $O(\lg n)$ for large $n$. $\blacksquare$

### DP-257 Out-of-boundary paths (at most $K$ moves)

**Recurrence.** Let $P_k(c)$ = number of $k$-move walks from the start that stay inside the grid and end at $c$. Then
$$P_k(c) = \sum_{c' \to c,\ c' \in \text{grid}} P_{k-1}(c'), \qquad \text{Exits} = \sum_{k=1}^{K} \sum_{c \in \text{grid}} P_{k-1}(c) \cdot \mathrm{out}(c)$$
where $\mathrm{out}(c)$ is the number of moves from $c$ that leave the grid.

**Proof.** An exiting path is uniquely determined by its exit time $k$ (the first and only time it leaves), its position $c$ at time $k - 1$, and the leaving move. That's a disjoint partition, giving the product $P_{k-1}(c) \cdot \mathrm{out}(c)$. $\blacksquare$

### DP-258 Longest strictly increasing path in a matrix

**Recurrence.**
$$L(c) = 1 + \max\big(\{0\} \cup \{L(c') : c' \sim c,\ v(c') > v(c)\}\big)$$
Compute it with memoisation, or in decreasing order of value.

**Proof.**
$$\begin{aligned}
&(1)\quad \text{The edges } c \to c' \text{ with } v(c') > v(c) \text{ form a DAG, because } v \text{ strictly increases along every edge (so there are no cycles).} \\
&(2)\quad \text{A path starting at } c \text{ is } (c) \text{, or } c \text{ followed by a path starting at some successor } c'. \\
&(3)\quad \text{Theorem 0.2 with } (\max, +), \text{ and Theorem 0.9 for memoisation.}
\end{aligned}$$
**Cost:** $O(mn)$. $\blacksquare$

### DP-259 Largest plus sign of 1s

**Recurrence.** Compute the four arm lengths; for example
$$U(i,j) = \begin{cases} U(i-1,j) + 1 & \text{cell} = 1 \\ 0 & \text{otherwise} \end{cases}$$
and similarly $D$, $L$, $R$. Then
$$\text{order}(i,j) = \min(U, D, L, R)$$

**Proof.** By induction, $U(i,j)$ is the run of consecutive 1s ending at $(i,j)$ going upward (likewise for the other directions). A plus of order $q$ centred at $(i,j)$ needs all four runs to be $\ge q$, so the largest $q$ is the minimum of the four. $\blacksquare$
