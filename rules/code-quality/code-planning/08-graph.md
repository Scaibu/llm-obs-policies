# Dynamic Programming — Graph and DAG DP

> **Conventions.** §0.x and Theorem 0.x refer to [Foundations and theorems](01-foundations-and-theorems.md). Every `DP-` and `OPT-` ID is listed in [Master tables](16-master-tables.md). Core entries (IDs below 200) use the proof style of §0.13; extended entries (IDs 200 and up) use the numbered (P)/(B)/(R) equation format of §0.14.

## Core recurrences (DP-70 … DP-76)

The state is a vertex, possibly with an extra counter (edges used, or which intermediate vertices are allowed). Fill in topological order. On graphs **with cycles**, add a layer index so the dependencies become acyclic, as Bellman–Ford and Floyd–Warshall do.

### DP-70 Longest path in a DAG

- **Recurrence:**
$$L(v) = \max_{(u,v) \in E} \big(L(u) + w(u,v)\big), \qquad L(\text{source}) = 0$$
- **Order:** topological.
- **Use:** critical path / project makespan.
- **Warning:** on general graphs, longest simple path is NP-hard (§0.4).

**Proof.** Every path ending at $v \ne$ source has a last edge $(u,v)$. Removing it is a bijection onto the paths ending at $u$, and the weight changes by $w(u,v)$. In a DAG every walk is a path, so there are no repeated-vertex issues. A topological order exists, so Theorem 0.1 applies.

**General graphs:** the decomposition breaks, because the remainder must avoid $v$. That's not expressible in the state $u$ alone, and the longest simple path problem is NP-hard. $\blacksquare$

### DP-71 Counting paths in a DAG

- **Recurrence:**
$$N(v) = \sum_{(u,v) \in E} N(u), \qquad N(s) = 1$$
- **Counting shortest paths:** process the vertices in order of distance. A predecessor $u$ contributes only if $d(u) + w(u,v) = d(v)$.

**Proof.** Partition the $s \to v$ paths by their last edge. The parts are disjoint and the map (remove the last edge) is a bijection, so the counts add.

**Shortest-path counting** (positive weights): a shortest path to $v$ has a last edge $(u,v)$ with $d(u) + w(u,v) = d(v)$, and its prefix is a shortest path to $u$ (Theorem 0.3). Conversely, extending any shortest path to such a $u$ gives a shortest path to $v$. Positive weights make "$d(u) < d(v)$" a valid topological order. $\blacksquare$

### DP-72 Bellman–Ford (shortest paths with at most $k$ edges)

- **Recurrence:**
$$d_k(v) = \min\Big(d_{k-1}(v),\ \min_{(u,v)} \big(d_{k-1}(u) + w(u,v)\big)\Big), \qquad d_0(s) = 0,\ d_0(v \ne s) = \infty$$
- **Why $n - 1$ layers suffice:** a shortest simple path has at most $n-1$ edges.
- **Negative-cycle test:** a negative cycle is reachable iff some $d$ still improves in round $n$.
- **In-place update:** using a single array is allowed. It can only make the values reach their correct limit sooner, never make them wrong.
- **Cost:** $O(nm)$.

**Proof.** Let $d_k(v)$ be the minimum weight of an $s \to v$ walk with at most $k$ edges.

**Recurrence.** Such a walk has either $\le k-1$ edges (giving $d_{k-1}(v)$), or exactly $k$ edges with a last edge $(u,v)$, whose prefix has $\le k - 1$ edges (giving $d_{k-1}(u) + w$).

**$n - 1$ rounds suffice.** If there's no negative cycle, a minimum-weight walk can be shortcut to a simple path without increasing its weight (removing a cycle of non-negative weight). A simple path has $\le n-1$ edges, so $d_{n-1} = \delta$.

**Detection.** Suppose a negative cycle $C$ is reachable, but no value improves in round $n$. Then $d(v) \le d(u) + w(u,v)$ for every edge. Summing this around $C$ gives $0 \le w(C)$, a contradiction.

**In-place update.** Every stored value is the weight of some real walk, so it's $\ge \delta$. By induction, after round $k$ each value is $\le d_k$, since in-place updates can only make values smaller sooner. Hence the values still converge to $\delta$. $\blacksquare$

### DP-73 Floyd–Warshall (all pairs)

- **State:** $d_k(i,j)$ = shortest $i \to j$ path whose intermediate vertices all lie in $\{1..k\}$.
- **Recurrence:**
$$d_k(i,j) = \min\big(d_{k-1}(i,j),\ d_{k-1}(i,k) + d_{k-1}(k,j)\big)$$
- **Meaning:** the best path either avoids vertex $k$, or visits it exactly once (shortest paths don't repeat vertices when there are no negative cycles).
- **In-place correctness:** in round $k$, row $k$ and column $k$ don't change, because $d(k,k) = 0$. So it's safe to overwrite with a single matrix.
- **Cost:** $O(n^3)$ time, $O(n^2)$ space.
- **Variants by semiring:** $(\vee, \wedge)$ gives transitive closure (Warshall); $(\max, \min)$ gives widest paths.

**Proof.** Assume there are no negative cycles. Then shortest walks can be taken to be simple paths.

Consider a simple $i \to j$ path whose intermediate vertices are all in $\{1..k\}$. Either $k$ isn't an intermediate vertex, in which case the path is counted by $d_{k-1}$, or $k$ appears exactly once. In the latter case, splitting at $k$ gives an $i \to k$ path and a $k \to j$ path, each with intermediates in $\{1..k-1\}$. The concatenation of any such pair is a walk with intermediates in $\{1..k\}$, whose weight is $\ge$ that of the best simple path. So the minimum is unchanged.

**In-place update.**

$$d_k(i,k) = \min\big(d_{k-1}(i,k),\ d_{k-1}(i,k) + d_{k-1}(k,k)\big) = d_{k-1}(i,k)$$

because $d(k,k) = 0$. Symmetrically, $d_k(k,j) = d_{k-1}(k,j)$. So the entries that round $k$ reads don't change during round $k$, and overwriting a single matrix is safe. $\blacksquare$

### DP-74 Shortest path with exactly $k$ edges

- **Recurrence:**
$$D_k = D_{k-1} \otimes W \quad \text{in the } (\min,+) \text{ semiring}, \qquad (A \otimes B)_{ij} = \min_t \big(A_{it} + B_{tj}\big)$$
- **Fast version:** compute $W^k$ by repeated squaring in $O(n^3 \lg k)$ (OPT-07).

**Proof.** A walk with exactly $k$ edges is a walk with exactly $k-1$ edges followed by one edge $(t, j)$. Taking the min over $t$ is exactly the $(\min, +)$ matrix product, so $D_k = D_{k-1} \otimes W$.

$(\min, +)$ matrix multiplication is associative, because $\min$ and $+$ form a semiring. So $W^k$ can be computed by repeated squaring along the binary expansion of $k$. $\blacksquare$

### DP-75 Travelling salesman (Held–Karp)

- **State:** $C(S, j)$ = cheapest path that starts at vertex 1, visits exactly the set $S$ (with $1, j \in S$), and ends at $j$.
- **Recurrence:**
$$C(S, j) = \min_{i \in S \setminus \{j\},\ i \ne 1 \text{ unless } S = \{1, j\}} \big(C(S \setminus \{j\}, i) + d(i,j)\big), \qquad C(\{1\}, 1) = 0$$
- **Answer:**
$$\min_{j \ne 1} \big(C(V, j) + d(j, 1)\big)$$
- **Why the set must be in the state:** the remaining tour depends on **which** vertices have been visited, not just how many. The order among them doesn't matter.
- **Cost:** $O(n^2 2^n)$ time, $O(n 2^n)$ space.

**Proof.** Consider the paths that start at vertex $1$, visit each vertex of $S$ exactly once, and end at $j$. Removing the last vertex $j$ is a bijection onto the paths that visit $S \setminus \{j\}$ and end at the previous vertex $i$. The cost changes by $d(i,j)$, and the partition by $i$ is disjoint.

The remaining path depends only on the **set** $S \setminus \{j\}$ and the endpoint $i$, not on the visiting order. That's why $(S, j)$ is a sufficient state (Theorem 0.3).

A tour is a Hamiltonian path from $1$ to some $j$ plus the closing edge $(j, 1)$, which gives the answer formula. $\blacksquare$

### DP-76 Counting walks of length $k$

- **Equation:**
$$\#\text{walks}_k(i, j) = (A^k)_{ij}$$
This is ordinary matrix multiplication (the $(+, \times)$ semiring) applied to the adjacency matrix.

**Proof.** Induction on $k$. Partition the walks of length $k$ from $i$ to $j$ by their second-to-last vertex $t$:

$$\#\text{walks} = \sum_t \#\text{walks}_{k-1}(i,t) \cdot A_{tj} = (A^{k-1} A)_{ij}.$$

$\blacksquare$

## Extended recurrences with equational proofs (DP-274 … DP-281)

### DP-274 Number of walks with exactly $k$ edges ending at each vertex

**Recurrence.**
$$N_k(v) = \sum_{(u,v) \in E} N_{k-1}(u), \qquad N_0 = \mathbf 1_s$$

**Proof.** Partition the $k$-edge walks by their last edge. Removing it is a bijection onto the $(k-1)$-edge walks ending at $u$. In matrix form, $N_k = (A^\top)^k \mathbf 1_s$. $\blacksquare$

### DP-275 Number of topological orders (linear extensions) of a DAG

**Recurrence.** Over **downward-closed** sets $S$ (if $v \in S$, all its predecessors are in $S$):
$$O(S) = \sum_{v \in \max(S)} O(S \setminus \{v\}), \qquad O(\emptyset) = 1$$
where $\max(S)$ is the set of $v \in S$ with no successor in $S$.

**Proof.**
$$\begin{aligned}
&\text{(P)}\quad \text{partition the orders of } S \text{ by their last element } v \\
&\text{(B)}\quad v \text{ can be last iff no element of } S \text{ must come after it, i.e. } v \in \max(S). \\
&\qquad \text{Removing it leaves an order of } S \setminus \{v\}, \text{ which is still downward-closed. This is a bijection.} \\
&\text{(R)}\quad \text{the counts add.}
\end{aligned}$$
**Cost:** $O(2^n n)$. Counting linear extensions is #P-complete in general. $\blacksquare$

### DP-276 Critical path: earliest start, latest start, slack

**Recurrence.** With task durations $d_u$:
$$\mathrm{ES}(v) = \max_{(u,v)} \big(\mathrm{ES}(u) + d_u\big), \qquad \mathrm{LS}(v) = \min_{(v,w)} \mathrm{LS}(w) - d_v$$
$$\mathrm{LS}(\text{sink}) = \mathrm{ES}(\text{sink}), \qquad \mathrm{slack}(v) = \mathrm{LS}(v) - \mathrm{ES}(v)$$

**Proof.**
$$\begin{aligned}
&(1)\quad \text{ES is the longest path to } v \text{ in the DAG with vertex weights (DP-70).} \\
&(2)\quad v \text{ must finish before every successor starts: } \mathrm{LS}(v) + d_v \le \mathrm{LS}(w) \text{ for all } (v, w). \\
&\qquad \text{The latest start satisfying all of these is the min.} \\
&(3)\quad \text{slack}(v) = 0 \iff v \text{ lies on a longest source–sink path (the critical path).}
\end{aligned}$$
$\blacksquare$

### DP-277 Longest walk with exactly $k$ edges

**Recurrence.**
$$L_k(v) = \max_{(u,v)} \big(L_{k-1}(u) + w(u,v)\big), \qquad L_0 = 0 \text{ at } s, \ -\infty \text{ elsewhere}$$

**Proof.** Partition by the last edge (bijection; weights are additive). This is the $(\max, +)$ version of DP-74. $\blacksquare$

### DP-278 Transitive closure of a DAG with bitsets

**Recurrence.**
$$R(v) = \{v\} \cup \bigcup_{(v,w) \in E} R(w)$$
computed in reverse topological order.

**Proof.** $w'$ is reachable from $v$ iff $w' = v$ or $w'$ is reachable from some successor $w$ (look at the first edge). Theorem 0.2 with $(\cup, \cdot)$. **Cost:** $O(nm / w)$ with machine-word bitsets. $\blacksquare$

### DP-279 Dijkstra as a DP (why extracting the minimum is a valid order)

**Claim.** With $w \ge 0$, when $v$ is extracted, $d(v) = \delta(v)$.

**Proof.** Suppose $v$ is the first vertex extracted with $d(v) > \delta(v)$, and let $X$ be the set extracted before $v$. Take a shortest path $s \leadsto v$, and let $(x, y)$ be its first edge leaving $X$.
$$\begin{aligned}
&(1)\quad d(y) \le d(x) + w(x,y) = \delta(x) + w(x,y) = \delta(y) \quad \text{(}x \text{ was correct; its edge was relaxed)} \\
&(2)\quad \delta(y) \le \delta(v) \quad \text{(}w \ge 0 \text{, and } y \text{ lies on the path to } v) \\
&(3)\quad d(v) \le d(y) \quad \text{(}v \text{ was extracted before } y\text{, or } y = v) \\
&(4)\quad \text{So } d(v) \le d(y) \le \delta(y) \le \delta(v) < d(v). \text{ Contradiction.}
\end{aligned}$$
Hence the extraction order is a topological order of the shortest-path dependencies, and $\delta(v) = \min_{(u,v)} \delta(u) + w$ is computed as in Theorem 0.1. $\blacksquare$

### DP-280 Number of shortest paths in an unweighted graph

**Recurrence.**
$$N(v) = \sum_{(u,v) \in E,\ \mathrm{dist}(u) = \mathrm{dist}(v) - 1} N(u), \qquad N(s) = 1$$

**Proof.** This is DP-71 with unit weights. A shortest path to $v$ has a last edge from a vertex at distance $\mathrm{dist}(v) - 1$, and the BFS layers give the order. $\blacksquare$

### DP-281 Bitonic Euclidean TSP

**Definition.** Points sorted by $x$. $B(i,j)$ ($i < j$) = the shortest pair of disjoint "left-going" paths covering points $1..j$, one ending at $i$ and the other at $j$.

**Recurrence.**
$$B(i,j) = B(i, j-1) + d(j-1, j) \quad (i < j - 1)$$
$$B(j-1, j) = \min_{k < j-1} \big(B(k, j-1) + d(k, j)\big), \qquad B(1,2) = d(1,2)$$
$$\text{tour} = B(n-1, n) + d(n-1, n)$$

**Proof.**
$$\begin{aligned}
&(1)\quad \text{Point } j \text{ (the rightmost) is an endpoint; its neighbour is the rightmost of the other covered points on its path.} \\
&(2)\quad \text{If } i < j - 1, \text{ point } j-1 \text{ isn't the endpoint } i, \text{ so it's on } j\text{'s path, and it's } j\text{'s neighbour} \\
&\qquad \text{(no other point lies between them in } x). \text{ Removing } j \text{ gives } B(i, j-1). \\
&(3)\quad \text{If } i = j - 1, \ j\text{'s neighbour is some } k < j-1. \text{ Removing } j \text{ gives } B(k, j-1) \text{ (with roles swapped).} \\
&(4)\quad \text{Theorem 0.2 with } (\min, +).
\end{aligned}$$
**Cost:** $O(n^2)$. $\blacksquare$
