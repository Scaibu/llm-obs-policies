# Dynamic Programming — Tree DP

> **Conventions.** §0.x and Theorem 0.x refer to [Foundations and theorems](01-foundations-and-theorems.md). Every `DP-` and `OPT-` ID is listed in [Master tables](16-master-tables.md). Core entries (IDs below 200) use the proof style of §0.13; extended entries (IDs 200 and up) use the numbered (P)/(B)/(R) equation format of §0.14.

## Core recurrences (DP-60 … DP-66)

The state is a subtree rooted at $v$, often with a small flag about $v$ itself. The decisions are made at $v$ and combine the children's results. Fill in **post-order** (children before parents). The total cost is usually $O(n)$, because each edge is used once.

### DP-60 Maximum-weight independent set on a tree

- **State:** $\mathrm{in}(v)$ / $\mathrm{out}(v)$ = best total in $v$'s subtree with $v$ taken / not taken.
- **Recurrence:**
$$\mathrm{in}(v) = w_v + \sum_{c \in \mathrm{ch}(v)} \mathrm{out}(c), \qquad \mathrm{out}(v) = \sum_{c} \max\big(\mathrm{in}(c),\ \mathrm{out}(c)\big)$$
- **Meaning:** if $v$ is taken, none of its children can be; if $v$ isn't taken, each child is free.
- **Answer:** $\max(\mathrm{in}(\text{root}), \mathrm{out}(\text{root}))$.
- **Generalisation:** the house robber (DP-04) is this on a path.

**Proof.** An independent set $I$ of the subtree $T_v$ either contains $v$ or doesn't.

- **$v \in I$:** no child of $v$ is in $I$. The edges of $T_v$ other than those at $v$ lie inside the child subtrees $T_c$, and there are no edges between different $T_c$. So $I \setminus \{v\}$ is a union of independent sets of the $T_c$ that each avoid their root $c$. The decomposition $(I \cap T_c)_c$ is a bijection onto the product of those families.
- **$v \notin I$:** $I$ is any union of independent sets of the $T_c$, again as a product.

The value is additive across the disjoint subtrees, and $\max$ over a product of independent choices is the sum of the per-child maxima. $\blacksquare$

### DP-61 Minimum vertex cover on a tree

- **Recurrence:**
$$\mathrm{take}(v) = 1 + \sum_c \min\big(\mathrm{take}(c),\ \mathrm{skip}(c)\big), \qquad \mathrm{skip}(v) = \sum_c \mathrm{take}(c)$$
- **Meaning:** if $v$ isn't in the cover, every edge $(v, c)$ must be covered by $c$.

**Proof.** A vertex cover must cover each edge $(v, c)$. If $v$ isn't in the cover, every child $c$ must be. If $v$ is in the cover, each child is unconstrained by $v$'s edges. The other edges lie inside the child subtrees, so the choices in different subtrees are independent. As in DP-60, the min of the sum of independent choices is the sum of the mins. $\blacksquare$

### DP-62 Tree diameter (in edges)

- **State:** $h(v)$ = height of $v$'s subtree in edges ($0$ for a leaf).
- **Recurrence:**
$$h(v) = \max_{c} \big(h(c) + 1\big), \qquad \mathrm{diam} = \max_v \big(\text{sum of the two largest } (h(c)+1) \text{ over } c \in \mathrm{ch}(v)\big)$$
- **Meaning:** the longest path has a highest vertex $v$; it descends into at most two of $v$'s child subtrees.

**Proof.** Every path in a rooted tree has a unique highest vertex $v$, the one closest to the root. The path consists of $v$ plus at most two downward paths starting at distinct children of $v$; a downward path into child $c$ followed by $v$'s edge to $c$ has length $1 + (\text{downward length from } c)$.

The longest downward path from $c$ has length $h(c)$, by induction on post-order: a downward path from $v$ is either empty or an edge to a child followed by a downward path from that child.

So the longest path with top $v$ is the sum of the two largest values $h(c) + 1$ (or just the largest, if $v$ has one child), and the diameter is the maximum over all $v$. $\blacksquare$

### DP-63 Maximum path sum (node weights may be negative)

- **State:** $g(v)$ = best sum of a downward path starting at $v$.
- **Recurrence:**
$$g(v) = w_v + \max\big(0,\ \max_c g(c)\big)$$
$$\text{best} = \max_v \Big(w_v + \max(0, g(c_1)) + \max(0, g(c_2))\Big)$$
where $c_1, c_2$ are the two children with the largest $g$.
- **The $\max(0, \cdot)$:** a negative branch is never extended. This is Kadane's "restart" option on a tree.

**Proof.** A downward path starting at $v$ is either $(v)$ alone or $v$ followed by a downward path starting at some child $c$. So $g(v) = w_v + \max(0, \max_c g(c))$, where the $0$ represents "stop at $v$".

Every path has a unique top vertex $v$, and it's $v$ plus at most two downward paths into distinct children. Each of these is included only if its sum is positive, so its contribution is $\max(0, g(c))$. Taking the top two children maximises the path through $v$. $\blacksquare$

### DP-64 Rerooting: sum of distances to all nodes

- **Pass 1 (post-order):** compute subtree sizes and the sum of distances **within** the subtree:
$$\mathrm{size}(v) = 1 + \sum_c \mathrm{size}(c), \qquad \mathrm{sd}(v) = \sum_c \big(\mathrm{sd}(c) + \mathrm{size}(c)\big)$$
- **Pass 2 (pre-order):** set $\mathrm{ans}(\text{root}) = \mathrm{sd}(\text{root})$, then for each child $c$ of $v$:
$$\mathrm{ans}(c) = \mathrm{ans}(v) - \mathrm{size}(c) + \big(n - \mathrm{size}(c)\big)$$
- **Meaning of the update:** moving the root from $v$ to $c$ brings the $\mathrm{size}(c)$ nodes inside $c$'s subtree one step closer, and pushes the other $n - \mathrm{size}(c)$ nodes one step further away.
- **Cost:** $O(n)$ for all roots, instead of $O(n^2)$.

**Proof.**

**Pass 1.** For a node $u$ in $T_c$, $\mathrm{dist}(v, u) = 1 + \mathrm{dist}(c, u)$. Summing over $u \in T_c$ gives $\mathrm{sd}(c) + \mathrm{size}(c)$. Summing over the children, and adding $\mathrm{dist}(v,v) = 0$, gives the recurrence for $\mathrm{sd}(v)$.

**Pass 2.** Moving the root from $v$ to an adjacent $c$:

- for $u \in T_c$ (the subtree of $c$ when rooted at $v$), $\mathrm{dist}(c,u) = \mathrm{dist}(v,u) - 1$;
- for every other $u$, $\mathrm{dist}(c,u) = \mathrm{dist}(v,u) + 1$.

So $\mathrm{ans}(c) = \mathrm{ans}(v) - \mathrm{size}(c) + (n - \mathrm{size}(c))$. Pre-order processing ensures that $\mathrm{ans}(v)$ is known before $c$ is processed. $\blacksquare$

### DP-65 Tree knapsack (choose $k$ nodes forming a rooted connected set)

- **State:** $f_v[a]$ = best value choosing $a$ nodes in $v$'s subtree, with $v$ chosen and the chosen set connected.
- **Merge step for each child $c$:**
$$f_v[a + b] \leftarrow \max\big(f_v[a + b],\ f_v[a] + f_c[b]\big)$$
Iterate $a$ descending, so that each child is merged once (a 0/1 merge, §0.6).
- **Cost:** $O(n^2)$ in total if each merge is bounded by the current subtree sizes. (Each pair of nodes is "merged" once, at their lowest common ancestor.)

**Proof.**

**Correctness.** A connected set containing $v$ is $\{v\}$ plus, for each child $c$, either nothing or a connected set containing $c$. These are independent choices, because connectivity to $v$ only goes through $c$. Merging the children one at a time is a $(\max, +)$ convolution over counts, $f[a + b] = \max(f[a] + f_c[b])$. Iterating $a$ descending makes each child contribute once (Theorem 0.5(a)).

**$O(n^2)$ bound.** The merge of a current block of size $A$ with a child block of size $B$ costs $O(AB)$. Map each pair (node $x$ in the current block, node $y$ in the child block) to the pair $(x, y)$. Their lowest common ancestor is $v$, and each unordered pair of nodes has exactly one LCA and is merged at exactly one step. So the total work is $\le \binom{n}{2} + O(n) = O(n^2)$. $\blacksquare$

### DP-66 Counting independent sets on a tree

- **Recurrence:**
$$\mathrm{in}(v) = \prod_c \mathrm{out}(c), \qquad \mathrm{out}(v) = \prod_c \big(\mathrm{in}(c) + \mathrm{out}(c)\big)$$
- **Answer:** $\mathrm{in}(r) + \mathrm{out}(r)$.
- **Note:** this is DP-60 with the semiring switched from $(\max, +)$ to $(+, \times)$ (§0.2).

**Proof.** This is the DP-60 decomposition, but counting. The choices in different child subtrees are independent, so the counts multiply (product rule). The two cases ($v$ in or out) are disjoint, so they add. That's Theorem 0.2 with $(+, \times)$. $\blacksquare$

## Extended recurrences with equational proofs (DP-266 … DP-273)

### DP-266 Maximum matching in a tree

**Definition.**

- $a(v)$ = maximum matching in $T_v$ with $v$ unmatched.
- $b(v) = $ maximum matching in $T_v$, $= \max(a(v), m(v))$.
- $m(v)$ = maximum matching in $T_v$ with $v$ matched (to a child).

**Recurrence.**
$$a(v) = \sum_c b(c), \qquad m(v) = a(v) + \max_c \big(a(c) + 1 - b(c)\big)$$

**Proof.**
$$\begin{aligned}
&(1)\quad v \text{ unmatched: the edges inside different child subtrees are independent, so } a(v) = \sum_c b(c). \\
&(2)\quad v \text{ matched to } c: \text{the edge } (v,c) \text{ adds } 1, \ c \text{ must be unmatched inside } T_c \ (a(c)), \text{ and the other children are free:} \\
&\qquad\qquad 1 + a(c) + \sum_{c' \ne c} b(c') = a(v) + \big(a(c) + 1 - b(c)\big) \\
&(3)\quad \text{Maximise over } c. \text{ For a leaf, } m(v) = -\infty.
\end{aligned}$$
$\blacksquare$

### DP-267 Minimum dominating set on a tree

**States.**

- $I(v)$: $v$ is in the set.
- $C(v)$: $v$ isn't in the set, and is dominated by one of its children.
- $N(v)$: $v$ isn't in the set and isn't yet dominated, so it must be dominated by its parent.

**Recurrence.**
$$I(v) = 1 + \sum_c \min\big(I(c), C(c), N(c)\big), \qquad N(v) = \sum_c C(c)$$
$$C(v) = \sum_c \min\big(I(c), C(c)\big) + \max\Big(0,\ \min_c \big(I(c) - \min(I(c), C(c))\big)\Big)$$
For a leaf, $C = \infty$. The answer is $\min(I(\text{root}), C(\text{root}))$.

**Proof.**
$$\begin{aligned}
&(1)\quad v \in \text{set}: \text{ every child is dominated by } v, \text{ so it can be in any state, including } N. \\
&(2)\quad N(v): \ v \text{ isn't dominated by any child, so no child is in the set; each child must be dominated} \\
&\qquad \text{from below (}C\text{), because } v \text{ isn't in the set to dominate it.} \\
&(3)\quad C(v): \text{ each child is in } I \text{ or } C \text{ (not } N\text{, since } v \notin \text{set), and at least one child is in } I. \\
&\qquad \text{The cheapest way to enforce "at least one } I\text{" adds the smallest extra cost } I(c) - \min(I(c), C(c)) \ge 0, \\
&\qquad \text{which is } 0 \text{ if some child already prefers } I. \\
&(4)\quad \text{The children's states are otherwise independent, so the minimum of the sum is the sum of the minima.}
\end{aligned}$$
$\blacksquare$

### DP-268 Sum of distances over all pairs of vertices

**Equation.**
$$\sum_{\{u,w\}} \mathrm{dist}(u,w) = \sum_{\text{edges } (p,c)} \mathrm{size}(c)\,\big(n - \mathrm{size}(c)\big)$$

**Proof.**
$$\begin{aligned}
&(1)\quad \mathrm{dist}(u,w) = \sum_{e} [e \text{ lies on the } u\text{–}w \text{ path}] \\
&(2)\quad \text{The edge } (p,c) \text{ lies on the path iff exactly one of } u, w \text{ is in } T_c \\
&\qquad \text{(removing the edge disconnects } T_c \text{ from the rest).} \\
&(3)\quad \sum_{\{u,w\}} \mathrm{dist} = \sum_e \#\{\{u,w\} \text{ separated by } e\} = \sum_e \mathrm{size}(c)\,(n - \mathrm{size}(c)) \quad \text{(swap the sums, A-11)}
\end{aligned}$$
**Cost:** $O(n)$. $\blacksquare$

### DP-269 Number of proper $k$-colourings of a tree

**Recurrence.**
$$P(v) = \prod_c (k-1)\,P'(c)$$
where $P'(c)$ counts the colourings of $T_c$ for a fixed colour at $c$. Hence the total is $k(k-1)^{n-1}$.

**Proof.** Fix the root's colour ($k$ ways). For each child, any colour other than the parent's is allowed ($k - 1$ ways), and the subtrees below are independent given their roots' colours. Induction on the tree gives the product $k \cdot (k-1)^{\#\text{edges}} = k(k-1)^{n-1}$. $\blacksquare$

### DP-270 Number of connected subtrees

**Recurrence.**
$$f(v) = \prod_c \big(1 + f(c)\big), \qquad \text{total} = \sum_v f(v)$$

**Proof.**
$$\begin{aligned}
&(1)\quad \text{Every connected subtree has a unique top vertex } v \text{ (the one closest to the root).} \\
&(2)\quad \text{A connected subtree with top } v = \{v\} \cup \bigcup_c X_c, \text{ where each } X_c \text{ is either empty or a connected subtree with top } c. \\
&\qquad \text{These choices are independent: } 1 + f(c) \text{ options per child.} \\
&(3)\quad \text{The product rule gives } f(v), \text{ and (1) makes the sum over } v \text{ a disjoint union.}
\end{aligned}$$
$\blacksquare$

### DP-271 Maximum-weight connected subtree

**Recurrence.**
$$f(v) = w_v + \sum_c \max\big(0, f(c)\big), \qquad \text{ans} = \max_v f(v)$$

**Proof.** This is the decomposition of DP-270, with weights. For each child, either nothing (contributing $0$) or a connected subtree with top $c$ (best $f(c)$). The choices are independent, so the max of the sum is the sum of the maxima. $\blacksquare$

### DP-272 Eccentricity of every vertex (rerooting)

**Definition.**

- $d_1(v)$, $d_2(v)$ = the two largest values of $1 + d_1(c)$ over children $c$ (with $0$ as a default), and $\beta(v)$ = the child achieving $d_1$.
- $\mathrm{up}(v)$ = the longest path from $v$ that starts by going to its parent.

**Recurrence.**
$$\mathrm{up}(c) = 1 + \max\Big(\mathrm{up}(v),\ \ \beta(v) = c\ ?\ d_2(v) : d_1(v)\Big), \qquad \mathrm{ecc}(v) = \max\big(d_1(v), \mathrm{up}(v)\big)$$

**Proof.**
$$\begin{aligned}
&(1)\quad \text{The farthest vertex from } v \text{ is reached either downward (giving } d_1(v)) \text{ or through the parent.} \\
&(2)\quad \text{From } c, \text{ a path through the parent } v \text{ costs } 1 \text{ and then continues upward from } v \text{ (}\mathrm{up}(v)\text{)} \\
&\qquad \text{or downward into a sibling subtree. The best downward option at } v \text{ that avoids } c \\
&\qquad \text{is } d_1(v) \text{ unless it uses } c, \text{ in which case it's } d_2(v).
\end{aligned}$$
$\blacksquare$

### DP-273 Time to inform everyone (weighted tree depth)

**Recurrence.**
$$T(v) = \max_c \big(t_v + T(c)\big), \qquad T(\text{leaf}) = 0$$
where $t_v$ is the time $v$ needs to inform its direct reports.

**Proof.** Each employee $u$ is informed at time $\sum_{x \text{ a proper ancestor of } u} t_x$, so the total time is the maximum weighted root-to-leaf path. Partition the leaves by the first child on their path; $\max$ distributes over $+$. This is DP-70 on a tree. $\blacksquare$
