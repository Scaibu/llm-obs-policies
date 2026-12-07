# Dynamic Programming — Bitmask DP

> **Conventions.** §0.x and Theorem 0.x refer to [Foundations and theorems](01-foundations-and-theorems.md). Every `DP-` and `OPT-` ID is listed in [Master tables](16-master-tables.md). Core entries (IDs below 200) use the proof style of §0.13; extended entries (IDs 200 and up) use the numbered (P)/(B)/(R) equation format of §0.14.

## Core recurrences (DP-80 … DP-85)

The state includes a subset $S \subseteq \{0..n-1\}$, encoded as an integer bitmask. Fill in increasing integer order, which is valid because every proper subset of $S$ has a smaller integer value. This is feasible for $n \le \sim 20$.

### DP-80 Hamiltonian path existence

- **State:** $H(S, v)$ = is there a path that visits exactly the vertices in $S$ and ends at $v$?
- **Recurrence:**
$$H(S, v) = \bigvee_{u \in S \setminus \{v\},\ (u,v) \in E} H(S \setminus \{v\}, u), \qquad H(\{v\}, v) = \text{true}$$
- **Cost:** $O(2^n n^2)$.

**Proof.** This is the DP-75 decomposition with the feasibility semiring: a Hamiltonian path on $S$ ending at $v$ exists iff, for some $u \in S \setminus \{v\}$ with $(u,v) \in E$, a Hamiltonian path on $S \setminus \{v\}$ ending at $u$ exists. $\blacksquare$

### DP-81 Assignment problem ($n$ workers, $n$ jobs)

- **State:** $A(S)$ = minimum cost to assign the first $\lvert S\rvert$ workers to the job set $S$.
- **Recurrence:**
$$A(S) = \min_{j \in S} \big(A(S \setminus \{j\}) + c(\lvert S\rvert, j)\big), \qquad A(\emptyset) = 0$$
- **Trick:** the worker index is implied by $\lvert S\rvert$ (popcount), so it doesn't need its own state dimension.
- **Cost:** $O(2^n n)$. (The Hungarian algorithm is $O(n^3)$.)

**Proof.** An assignment of workers $1..m$ to a job set $S$ with $\lvert S\rvert = m$ is a bijection. Partition the assignments by the job $j$ given to worker $m$. Removing worker $m$ and job $j$ is a bijection onto the assignments of workers $1..m-1$ to $S \setminus \{j\}$, and the cost changes by $c(m, j)$. Theorem 0.2 applies. The worker index $m = \lvert S\rvert$ is determined by $S$, so it doesn't need to be stored. $\blacksquare$

### DP-82 Sum over subsets (SOS)

- **Goal:**
$$F(S) = \sum_{T \subseteq S} f(T)$$
- **State:** $F_i(S)$ = sum of $f(T)$ over subsets $T \subseteq S$ that agree with $S$ on bits $i..n-1$ (so they may differ only in bits $0..i-1$). Then $F_0 = f$, and $F_n(S)$ is the goal.
- **Recurrence:**
$$F_{i+1}(S) = F_i(S) + [i \in S]\cdot F_i(S \setminus \{i\})$$
- **In-place update:** for each bit $i$ (outer loop), for each $S$ containing bit $i$: $F[S] \mathrel{+}= F[S \oplus 2^i]$.
- **Cost:** $O(n 2^n)$, versus $O(3^n)$ for direct submask enumeration.

**Proof.** Define $F_i(S) = \sum \{f(T) : T \subseteq S,\ T \cap \{i, \dots, n-1\} = S \cap \{i, \dots, n-1\}\}$, i.e. $T$ may differ from $S$ only in bits $0..i-1$. Then $F_0(S) = f(S)$ and $F_n(S) = \sum_{T \subseteq S} f(T)$.

**Recurrence:** $F_{i+1}(S) = F_i(S) + [i \in S] \cdot F_i(S \setminus \{i\})$. The sets $T$ counted by $F_{i+1}(S)$ either keep bit $i$ equal to $S$'s bit $i$ (they're counted in $F_i(S)$), or, when $i \in S$, clear it (counted in $F_i(S \setminus \{i\})$). The two cases are disjoint.

**In-place update:** during pass $i$, only masks containing bit $i$ are written. The source $S \setminus \{i\}$ doesn't contain bit $i$, so it still holds its layer-$i$ value when it's read. $\blacksquare$

### DP-83 Direct submask enumeration

- **Equation (total work):**
$$\sum_{S} 2^{\lvert S\rvert} = \sum_{k=0}^{n} \binom{n}{k} 2^k = 3^n$$
- **Enumeration:** $T \leftarrow (T - 1)\ \&\ S$ steps through every submask of $S$ in decreasing order.
- **Use:** partitioning DPs, $\mathrm{OPT}(S) = \min_{T \subseteq S} (\mathrm{OPT}(S \setminus T) + \mathrm{cost}(T))$, which cost $O(3^n)$.

**Proof (count).** Pairs $(T \subseteq S \subseteq [n])$ correspond to assigning each element one of three states: in $T$, in $S \setminus T$, or outside $S$. That gives $3^n$ pairs. Equivalently, $\sum_k \binom{n}{k} 2^k = (1+2)^n$ by the binomial theorem.

**Proof (enumeration).** For a submask $T \ne 0$ of $S$, the value $(T - 1)\ \&\ S$ is the largest submask of $S$ smaller than $T$. Subtracting 1 clears the lowest set bit of $T$ and sets all lower bits; the AND then keeps exactly the bits allowed by $S$. So the iteration visits every submask once, in decreasing order. $\blacksquare$

### DP-84 Minimum number of bins (each item set fits capacity $C$)

- **State:** $B(S) = (k, r)$ = the fewest bins used for items $S$, and the smallest load of the last open bin. The pairs are compared lexicographically.
- **Transition:** add item $j \notin S$. If $r + s_j \le C$, the result is $(k, r + s_j)$; otherwise $(k + 1, s_j)$. Keep the lexicographic minimum.
- **Cost:** $O(2^n n)$, instead of $3^n$ (DP-83).

**Proof.** Two claims.

1. **Item order.** Any packing can be produced by inserting its items bin by bin, in some order. So the minimum over all insertion orders (which the transitions over $j \notin S$ explore) equals the optimum.
2. **Dominance.** For the same set $S$, a state $(k, r)$ that is lexicographically $\le (k', r')$ is never worse for completing the remaining items.
   - If $k < k'$: close the current bin and run any continuation of $(k', r')$ starting from an empty bin. That uses $\le k + 1 + x \le k' + x$ bins.
   - If $k = k'$ and $r \le r'$: any continuation of $(k', r')$ fits at least as well with the lower load $r$.

So keeping only the lexicographic minimum per $S$ is exact (Theorem 0.3 in a dominance form). $\blacksquare$

### DP-85 Profile DP (broken profile)

- **State:** (column, row position, bitmask of which cells in the frontier are already filled).
- **Transition:** place a piece at the current cell, or skip it if already filled.
- **Cost:** $O(n \cdot m \cdot 2^m)$ for an $n \times m$ board; DP-46 is its closed-form consequence for $m = 3$.

**Proof.** Process the cells in a fixed order. In any tiling, each piece has a unique first cell in that order. So a tiling corresponds bijectively to the sequence of decisions "which piece starts here, or none (the cell is already covered)". The mask records exactly which cells of the frontier are already covered by pieces started earlier, which is all that future decisions depend on. Theorem 0.2 with $(+,\times)$ then counts the tilings. $\blacksquare$

## Extended recurrences with equational proofs (DP-282 … DP-287)

### DP-282 Shortest superstring

**Definition.** The words are such that none is a substring of another (remove those first). $\mathrm{ov}(i,j)$ = the longest suffix of $w_i$ that is a prefix of $w_j$. Let $A(S, j)$ = the maximum total overlap of an ordering of $S$ that ends with $j$.

**Recurrence.**
$$A(S, j) = \max_{i \in S \setminus \{j\}} \big(A(S \setminus \{j\}, i) + \mathrm{ov}(i,j)\big), \qquad A(\{j\}, j) = 0$$
$$\text{length} = \sum_t \lvert w_t\rvert - \max_j A([n], j)$$

**Proof.**
$$\begin{aligned}
&(1)\quad \text{In a shortest superstring, order the words by their first occurrence. No word contains another, so the occurrences} \\
&\qquad \text{also end in that order, and consecutive words overlap by at most } \mathrm{ov}. \\
&\qquad \text{Merging greedily along the order gives length } \sum \lvert w\rvert - \sum_{\text{consecutive}} \mathrm{ov}. \\
&(2)\quad \text{So minimising the length means maximising the total consecutive overlap over permutations.} \\
&(3)\quad \text{That's a Held–Karp DP (DP-75) with } (\max, +).
\end{aligned}$$
$\blacksquare$

### DP-283 Assigning distinct hats (people $\le 10$, hats $\le 40$)

**Recurrence.**
$$D(h, S) = D(h-1, S) + \sum_{p \in S,\ p \text{ likes } h} D\big(h-1,\ S \setminus \{p\}\big), \qquad D(0, \emptyset) = 1$$
where $S$ is the set of people who already have a hat.

**Answer:** $D(H, \text{everyone})$.

**Proof.** Process the hats in order. Hat $h$ goes either to nobody or to exactly one person $p \in S$ who likes it. That's a disjoint partition, and removing hat $h$'s assignment is a bijection. Iterating over the hats with a mask over the people keeps the state at $2^{10}$ instead of $2^{40}$. $\blacksquare$

### DP-284 Maximum students seated without cheating (row-mask DP)

**Recurrence.**
$$D(r, m) = \mathrm{pop}(m) + \max_{m' \text{ compatible with } m} D(r-1, m')$$
where:

- $m$ is valid iff it uses only good seats and has no two adjacent students: $m\ \&\ (m \gg 1) = 0$;
- $m$ and $m'$ are compatible iff no diagonal neighbours: $m\ \&\ (m' \ll 1) = 0$ and $m\ \&\ (m' \gg 1) = 0$.

**Proof.** The constraints only involve the same row and the adjacent row, so the previous row's mask is a sufficient state. Partition by $m'$; the counts add across rows. **Cost:** $O(R \cdot 4^C)$. $\blacksquare$

### DP-285 Steiner tree (Dreyfus–Wagner)

**Definition.** $S(T, v)$ = the minimum weight of a tree that connects the terminal set $T$ together with vertex $v$.

**Recurrence.**
$$S(T, v) = \min\Big(\min_{\emptyset \ne T' \subsetneq T} \big(S(T', v) + S(T \setminus T', v)\big),\ \ \min_u \big(S(T, u) + \delta(u, v)\big)\Big)$$
$$S(\{t\}, v) = \delta(t, v)$$

**Proof.**
$$\begin{aligned}
&\text{Take an optimal tree for } T \cup \{v\}, \text{ rooted at } v. \\
&(a)\quad \deg(v) \ge 2: \text{ split at } v \text{ into two subtrees whose terminal sets partition } T \text{ (the first term).} \\
&(b)\quad \deg(v) = 1: \text{ follow the path from } v \text{ to the first vertex } u \text{ that is a terminal or has degree} \ge 3. \\
&\qquad \text{That path costs at least } \delta(u, v), \text{ and the rest is a tree for } T \cup \{u\} \text{ in which } u \text{ splits or is a terminal (the second term).} \\
&\text{Both terms are achievable by gluing trees, so the min is exact. The second term is a shortest-path relaxation (Dijkstra per } T). \\
&\textbf{Cost: } O(3^k n + 2^k (m + n) \lg n) \text{ for } k \text{ terminals.}
\end{aligned}$$
$\blacksquare$

### DP-286 Chromatic number via subsets

**Recurrence.**
$$\chi(S) = 1 + \min\big\{\chi(S \setminus I) : I \subseteq S \text{ independent},\ \min(S) \in I\big\}, \qquad \chi(\emptyset) = 0$$

**Proof.**
$$\begin{aligned}
&(1)\quad \text{A proper colouring of } S \text{ is a partition of } S \text{ into independent sets.} \\
&(2)\quad \text{The colour class containing the smallest element of } S \text{ is some independent } I \ni \min(S). \\
&\qquad \text{Removing it leaves a colouring of } S \setminus I \text{ with one fewer class.} \\
&(3)\quad \text{Fixing } \min(S) \in I \text{ makes the decomposition canonical (each partition is reached exactly once); for min it only saves time.}
\end{aligned}$$
**Cost:** $O(3^n)$ (DP-83). $\blacksquare$

### DP-287 Number of perfect matchings (bitmask)

**Recurrence.**
$$M(S) = \sum_{j \in S,\ (i,j) \in E} M\big(S \setminus \{i, j\}\big), \qquad i = \min(S),\quad M(\emptyset) = 1$$

**Proof.** In any perfect matching of $S$, the smallest vertex $i$ is matched to a unique partner $j$. Partitioning by $j$ is disjoint, and removing the pair is a bijection onto the perfect matchings of $S \setminus \{i,j\}$. Choosing $i = \min(S)$ (rather than any vertex) is what prevents double counting. **Cost:** $O(2^n n)$. $\blacksquare$
