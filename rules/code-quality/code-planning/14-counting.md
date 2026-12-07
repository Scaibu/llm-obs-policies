# Dynamic Programming — Counting DP

> **Conventions.** §0.x and Theorem 0.x refer to [Foundations and theorems](01-foundations-and-theorems.md). Every `DP-` and `OPT-` ID is listed in [Master tables](16-master-tables.md). Core entries (IDs below 200) use the proof style of §0.13; extended entries (IDs 200 and up) use the numbered (P)/(B)/(R) equation format of §0.14.

## Core recurrences (DP-110 … DP-117)

### DP-110 Binomial coefficients (Pascal)

$$\binom{n}{k} = \binom{n-1}{k-1} + \binom{n-1}{k}, \qquad \binom{n}{0} = \binom{n}{n} = 1$$

Element $n$ is either in the chosen set or not. Computing this table avoids factorial overflow, and works modulo any $m$ (unlike factorial formulas, which need modular inverses).

**Proof.** Partition the $k$-subsets of $\{1..n\}$ by whether $n$ is in the subset. Those containing $n$ correspond, by removing $n$, to the $(k-1)$-subsets of $\{1..n-1\}$. Those not containing $n$ are exactly the $k$-subsets of $\{1..n-1\}$. $\blacksquare$

### DP-111 Integer partitions with parts $\le k$

$$p(n, k) = p(n, k-1) + p(n - k, k), \qquad p(0, k) = 1,\ p(n > 0, 0) = 0,\ p(n < 0, k) = 0$$

Either no part equals $k$, or remove one part of size $k$ (more parts of size $k$ are still allowed). This is DP-14a with coins $1..k$.

**Proof.** Partition the partitions of $n$ with parts $\le k$ by whether some part equals $k$.

- If none does, all parts are $\le k-1$: $p(n, k-1)$.
- Otherwise, remove one part of size $k$. This is a bijection onto the partitions of $n - k$ with parts $\le k$, because more parts of size $k$ may remain: $p(n-k, k)$.

**Bases:** the empty partition of $0$ counts as 1; a positive $n$ can't be partitioned with no allowed parts; negative $n$ has no partitions. $\blacksquare$

### DP-112 Catalan numbers

$$C_{n+1} = \sum_{i=0}^{n} C_i\, C_{n-i}, \qquad C_0 = 1$$

Split at the root or the first matching bracket pair: a left part of size $i$ and a right part of size $n - i$. This counts binary trees, BSTs on $n$ keys, valid bracket strings, and polygon triangulations.

**Proof (recurrence).** A binary tree with $n+1$ nodes is a root, a left subtree with $i$ nodes and a right subtree with $n - i$ nodes, for a unique $i$. The pair of subtrees determines the tree, so $C_{n+1} = \sum_i C_i C_{n-i}$.

**Proof (closed form, reflection).** $C_n$ also counts the up/down lattice paths of $2n$ steps that never go below 0 (Dyck paths). Among all $\binom{2n}{n}$ paths with $n$ up-steps, the bad ones touch the line $-1$. Reflecting a bad path's prefix up to its first touch of $-1$ is a bijection onto the paths ending at $-2$, i.e. the paths with $n-1$ up-steps, of which there are $\binom{2n}{n+1}$. So

$$C_n = \binom{2n}{n} - \binom{2n}{n+1} = \binom{2n}{n}\Big(1 - \frac{n}{n+1}\Big) = \frac{1}{n+1}\binom{2n}{n}.$$

$\blacksquare$

### DP-113 Stirling numbers of the second kind

$$S(n, k) = k\, S(n-1, k) + S(n-1, k-1), \qquad S(0,0) = 1$$

Element $n$ either joins one of the $k$ existing blocks ($k$ choices), or forms a new block on its own.

**Proof.** Partition the partitions of $\{1..n\}$ into $k$ blocks by where element $n$ goes.

- If $\{n\}$ is a block on its own, removing it gives a partition of $\{1..n-1\}$ into $k-1$ blocks.
- Otherwise, removing $n$ gives a partition of $\{1..n-1\}$ into $k$ blocks. Each such partition arises from exactly $k$ partitions here, one for each block $n$ could have joined.

So $S(n,k) = S(n-1,k-1) + k\, S(n-1,k)$. $\blacksquare$

### DP-114 Derangements

$$D_n = (n-1)\big(D_{n-1} + D_{n-2}\big), \qquad D_0 = 1,\ D_1 = 0$$

Element $n$ goes to some position $j$ ($n-1$ choices). Then either $j$ goes to position $n$ (a swap, leaving $D_{n-2}$), or it doesn't (equivalent to a derangement of $n-1$ elements, $D_{n-1}$).

**Proof.** Let $\pi$ be a derangement of $\{1..n\}$ with $\pi(n) = j$, where $j \ne n$ ($n-1$ choices). Two cases:

- **(i) $\pi(j) = n$.** Then $n$ and $j$ swap. The restriction of $\pi$ to the other $n - 2$ elements is a derangement of those elements, and every such derangement arises. That gives $D_{n-2}$.
- **(ii) $\pi(j) \ne n$.** Let $k = \pi^{-1}(n)$, so $k \ne j$ and $k \ne n$. Define $\sigma$ on $\{1..n-1\}$ by $\sigma(x) = \pi(x)$ for $x \ne k$, and $\sigma(k) = j$.
  - $\sigma$ is a permutation of $\{1..n-1\}$: $\pi$ maps $\{1..n-1\} \setminus \{k\}$ onto $\{1..n\} \setminus \{j, n\}$, and $\sigma(k) = j$ fills in the missing value.
  - $\sigma$ is a derangement: $\sigma(x) = \pi(x) \ne x$ for $x \ne k$, and $\sigma(k) = j \ne k$.
  - The map is invertible: given $\sigma$ and $j$, set $k = \sigma^{-1}(j)$, $\pi(k) = n$, $\pi(n) = j$.

  So case (ii) contributes $D_{n-1}$.

Summing over the $n-1$ values of $j$ gives $D_n = (n-1)(D_{n-1} + D_{n-2})$. $\blacksquare$

### DP-115 Permutations with exactly $k$ inversions

$$I(n, k) = \sum_{j=0}^{\min(k,\, n-1)} I(n-1,\, k - j), \qquad I(0, 0) = 1$$

Inserting element $n$ into a permutation of $1..n-1$ creates $j$ new inversions, where $j$ is the number of elements to its right, $0 \le j \le n-1$. The inner sum is a sliding window over the previous row, so with prefix sums the table costs $O(nk)$ (OPT-02).

**Proof.** Remove $n$ from a permutation of $1..n$. This gives a permutation of $1..n-1$ together with $n$'s position. If $n$ has $j$ elements to its right ($0 \le j \le n-1$), it creates exactly $j$ inversions, since it's larger than all of them. Removing $n$ doesn't change any other inversion.

So the map $\pi \mapsto (\pi \setminus n,\ j)$ is a bijection from the permutations of $1..n$ with $k$ inversions onto the pairs (a permutation of $1..n-1$ with $k - j$ inversions, $j$). This gives the sum.

**Prefix sums:** consecutive inner sums are windows over the previous row, so OPT-02 applies. $\blacksquare$

### DP-116 Compositions with parts from a set

$$c(n) = \sum_{s \in S,\ s \le n} c(n - s), \qquad c(0) = 1$$

This counts ordered sequences, like DP-02 and DP-14b.

**Proof.** Partition the compositions by their last part $s \in S$. Removing it is a bijection onto the compositions of $n - s$, and the parts are disjoint (as in DP-02). $\blacksquare$

### DP-117 Counting lattice paths below the diagonal (ballot numbers)

$$B(i, j) = B(i-1, j) + B(i, j-1) \text{ for } j \le i, \qquad B(i, j) = 0 \text{ for } j > i, \qquad B(0,0) = 1$$

$B(n, n) = C_n$ (Catalan). This is a grid DP (DP-40) with forbidden cells above the diagonal.

**Proof.** The recurrence is DP-40 restricted to the cells with $j \le i$: removing the last step of an allowed path leaves an allowed path, and blocked cells contribute 0.

**$B(n,n) = C_n$:** map steps to up/down moves. The paths staying weakly below the diagonal correspond exactly to Dyck paths, which DP-112 counts. $\blacksquare$

## Extended recurrences with equational proofs (DP-299)

### DP-299 Number of music playlists

**Setup.** $N$ songs, playlist length $L$. Every song must be played at least once, and a song can only be replayed after $K$ other songs have been played in between.

**Recurrence.** $P(i, j)$ = number of playlists of length $i$ that use exactly $j$ distinct songs:
$$P(i, j) = P(i-1, j-1)\,(N - j + 1) + P(i-1, j)\,\max(j - K, 0), \qquad P(0,0) = 1$$

**Answer:** $P(L, N)$.

**Proof.**
$$\begin{aligned}
&\text{(P)}\quad \text{position } i \text{ is a new song, or a replay} \\
&\text{(B1)}\quad \text{new song: the first } i - 1 \text{ positions use } j - 1 \text{ distinct songs; the new song is one of the } N - (j-1) \text{ unused ones} \\
&\text{(B2)}\quad \text{replay: the first } i - 1 \text{ positions use } j \text{ distinct songs. The last } K \text{ songs played are pairwise distinct} \\
&\qquad \text{(two equal songs within a window of } K \text{ would violate the rule), and all are forbidden.} \\
&\qquad \text{So exactly } j - K \text{ songs remain allowed, for } j > K. \\
&\text{(R)}\quad \text{the choice count doesn't depend on which earlier playlist it was, so the product rule gives the recurrence.}
\end{aligned}$$
$\blacksquare$
