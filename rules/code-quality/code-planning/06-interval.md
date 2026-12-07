# Dynamic Programming — Interval DP

> **Conventions.** §0.x and Theorem 0.x refer to [Foundations and theorems](01-foundations-and-theorems.md). Every `DP-` and `OPT-` ID is listed in [Master tables](16-master-tables.md). Core entries (IDs below 200) use the proof style of §0.13; extended entries (IDs 200 and up) use the numbered (P)/(B)/(R) equation format of §0.14.

## Core recurrences (DP-50 … DP-59)

The state is a contiguous range $[i, j]$ (or an open range $(i, j)$). The last decision is where to **split** the range, or which element is handled **last**. The fill order is **by length** $\ell = j - i$ ascending, because every split produces strictly shorter intervals. The typical cost is $O(n^3)$: $O(n^2)$ intervals × $O(n)$ splits.

### DP-50 Matrix-chain multiplication

- **Setup:** matrix $A_k$ has dimensions $p_{k-1} \times p_k$.
- **State:** $m(i,j)$ = fewest scalar multiplications to compute $A_i \cdots A_j$.
- **Recurrence:**
$$m(i,j) = \min_{i \le k < j} \big(m(i,k) + m(k+1,j) + p_{i-1}\, p_k\, p_j\big), \qquad m(i,i) = 0$$
- **Meaning:** the **last** multiplication combines $(A_i \cdots A_k)$, a $p_{i-1} \times p_k$ matrix, with $(A_{k+1} \cdots A_j)$, a $p_k \times p_j$ matrix. That costs $p_{i-1} p_k p_j$, plus the cost of building each side optimally.
- **Reconstruction:** store $s(i,j) = $ the arg-min $k$, then recursively parenthesise.

**Proof.** A full parenthesisation of $A_i \cdots A_j$ is a binary tree whose leaves are $A_i..A_j$ in order. Its root multiplies the products of a left block $A_i..A_k$ and a right block $A_{k+1}..A_j$ for a unique $k$. That's a partition by $k$.

For each $k$, the pair (left subtree, right subtree) is a bijection onto (parenthesisations of $i..k$) × (parenthesisations of $k+1..j$). The cost is additive: (left cost) + (right cost) + the root product's cost. The root multiplies a $p_{i-1} \times p_k$ matrix by a $p_k \times p_j$ matrix, costing $p_{i-1} p_k p_j$ scalar multiplications.

Because the left and right costs are independent, minimising the sum means minimising each one, so $\min_{\text{pairs}} (L + R) = \min L + \min R$. Theorem 0.2 then gives the recurrence. The number of parenthesisations is the Catalan number $C_{j-i}$ (DP-112). $\blacksquare$

### DP-51 Longest palindromic subsequence

- **State:** $L(i,j)$ = LPS length of $s_{i..j}$.
- **Recurrence:**
$$L(i,j) = \begin{cases} L(i+1,j-1) + 2 & s_i = s_j \\ \max\big(L(i+1,j),\ L(i,j-1)\big) & s_i \ne s_j \end{cases}, \qquad L(i,i) = 1,\ L(i, i-1) = 0$$
- **Equivalence:** $\mathrm{LPS}(s) = \mathrm{LCS}(s, \mathrm{reverse}(s))$.
- **Related result:** the minimum number of insertions to make $s$ a palindrome is $n - \mathrm{LPS}(s)$.

**Proof.** Let $Z$ be a palindromic subsequence of $s_{i..j}$ ($i < j$) of length $\ell$, using index set $I$.

**Case $s_i = s_j$.** We show $\ell \le L(i+1,j-1) + 2$.

- If $i, j \notin I$, then $\ell \le L(i+1,j-1)$.
- If both $i, j \in I$, they're the first and last indices of $I$, so they're mirror partners in the palindrome. The inner part is a palindromic subsequence of $s_{i+1..j-1}$, so $\ell \le 2 + L(i+1,j-1)$.
- If exactly one is used, say $i \in I$ and $j \notin I$, then $Z$'s last character equals its first, $s_i = s_j$. Re-index that last character to position $j$: this is valid because $j$ exceeds every index in $I$. The result is a palindrome of the same length using both $i$ and $j$, which is the previous case.

Conversely, wrapping an optimal inner palindrome with $s_i$ and $s_j$ achieves $L(i+1,j-1) + 2$.

**Case $s_i \ne s_j$.** $I$ can't contain both $i$ and $j$, since they'd be mirror partners with different characters. So $Z$ lies in $s_{i+1..j}$ or in $s_{i..j-1}$, giving the max; the reverse inequality is trivial.

**Base:** a single character is a palindrome of length 1.

**Notes.**

- The identity $\mathrm{LPS}(s) = \mathrm{LCS}(s, \overline{s})$ holds. The direction $\le$ is immediate, because a palindromic subsequence is common to $s$ and its reverse. The direction $\ge$ (turning an LCS into a palindrome of equal length) is a known but longer argument; the direct recurrence above doesn't depend on it.
- **Minimum insertions to make a palindrome $= n - \mathrm{LPS}$.**
  - *Upper bound:* mirror every character that isn't in the LPS by inserting its partner.
  - *Lower bound:* in the final palindrome, the original characters that are matched with other original characters form a palindromic subsequence of $s$. Each remaining original character needs an inserted partner. $\blacksquare$

### DP-52 Palindromic-substring table

- **Recurrence:**
$$\mathrm{pal}(i,j) = (s_i = s_j) \wedge \big(j - i < 2 \;\vee\; \mathrm{pal}(i+1, j-1)\big)$$
- **Use:** an $O(n^2)$ precomputation that makes palindrome checks $O(1)$ in DP-53. Manacher's algorithm gives the same information in $O(n)$.

**Proof.** $s_{i..j}$ is a palindrome iff $s_{i+t} = s_{j-t}$ for all $t$. The condition for $t = 0$ is $s_i = s_j$, and the conditions for $t \ge 1$ say exactly that $s_{i+1..j-1}$ is a palindrome. When $j - i < 2$, the inner string has length $\le 1$ (or is empty), so it's trivially a palindrome. $\blacksquare$

### DP-53 Minimum palindrome-partition cuts

- **State:** $C(i)$ = the fewest cuts so that $s_{1..i}$ splits into palindromes.
- **Recurrence:**
$$C(i) = \min_{1 \le j \le i,\ \mathrm{pal}(j, i)} \big(C(j-1) + 1\big), \qquad C(0) = -1$$
- **Meaning:** the last piece is $s_{j..i}$.
- **Why $C(0) = -1$:** if the whole prefix is a palindrome, then $C(0) + 1 = 0$ cuts. This is a base-case trick that avoids a special case.

**Proof.** A partition of $s_{1..i}$ into palindromes is a sequence of pieces. Partition the partitions by their last piece $s_{j..i}$, which must be a palindrome. Removing that piece is a bijection onto the partitions of $s_{1..j-1}$, and the number of pieces drops by 1. So $\mathrm{pieces}(i) = 1 + \min_j \mathrm{pieces}(j-1)$, and $\mathrm{cuts} = \mathrm{pieces} - 1$.

With $\mathrm{pieces}(0) = 0$ we get $C(0) = 0 - 1 = -1$, and the recurrence for cuts is the same recurrence shifted by 1. $\blacksquare$

### DP-54 Burst balloons ("last element" interval DP)

- **Setup:** pad the array with $a_0 = a_{n+1} = 1$.
- **State:** $B(i,j)$ = maximum coins from bursting all balloons **strictly between** $i$ and $j$.
- **Recurrence:**
$$B(i,j) = \max_{i < k < j} \big(B(i,k) + a_i\, a_k\, a_j + B(k,j)\big), \qquad B(i, i+1) = 0$$
- **Why "last" instead of "first":** if $k$ is the **last** balloon burst in $(i,j)$, then at that moment its neighbours are exactly $i$ and $j$. Also, the two sides $(i,k)$ and $(k,j)$ never interact, because $k$ separates them. Choosing the **first** burst would leave neighbours that change over time, and the subproblems wouldn't be independent.
- **Answer:** $B(0, n+1)$.

**Proof.** Fix the boundary balloons $i < j$, both alive while everything strictly between them is burst. Let $k$ be the **last** balloon burst in $(i,j)$.

1. **Separation.** Until $k$ bursts, $k$ is alive and lies between the two sides. So when any balloon in $(i,k)$ bursts, its neighbours lie in $[i,k]$. Its coins depend only on the order of bursts within $(i,k)$, and symmetrically for $(k,j)$.
2. **Last burst.** When $k$ bursts, everything else in $(i,j)$ is gone, so its neighbours are exactly $i$ and $j$, and it earns $a_i a_k a_j$.
3. **Independence.** Any interleaving of an order for $(i,k)$ and an order for $(k,j)$, followed by $k$, is a valid order with total $= \mathrm{coins}(i,k) + \mathrm{coins}(k,j) + a_i a_k a_j$. Conversely, every order with $k$ last splits this way.

So the orders with last element $k$ map onto pairs of orders (the map is many-to-one because of the interleavings, which is harmless for $\max$). Theorem 0.2 (idempotent case) gives the recurrence. $\blacksquare$

### DP-55 Merging adjacent stones (cost = merged size)

- **State:** $M(i,j)$ = minimum total cost to merge piles $i..j$ into one pile, with $S(i,j) = \sum_{t=i}^{j} a_t$.
- **Recurrence:**
$$M(i,j) = \min_{i \le k < j} \big(M(i,k) + M(k+1,j)\big) + S(i,j), \qquad M(i,i) = 0$$
- **Meaning:** the last merge joins $[i,k]$ and $[k+1,j]$ and costs their total size, which doesn't depend on $k$.
- **Speed-up:** the cost function satisfies the quadrangle inequality, so Knuth's optimisation applies (OPT-06), giving $O(n^2)$.

**Proof.** A merge sequence for piles $i..j$ is a binary tree whose leaves are the piles in order. Every internal node costs the total size of its leaves, so the total cost is $\sum_{\text{nodes}} S(\text{node's range})$.

The root splits the piles at some $k$ and costs $S(i,j)$, whatever $k$ is. The left and right subtrees are independent merge sequences for $[i,k]$ and $[k+1,j]$. This is the DP-50 decomposition with root cost $S(i,j)$. $\blacksquare$

### DP-56 Optimal binary search tree

- **Setup:** sorted keys $1..n$ with access frequencies $f_k$; $W(i,j) = \sum_{k=i}^{j} f_k$.
- **State:** $e(i,j)$ = minimum total weighted depth (root depth 1) of a BST on keys $i..j$.
- **Recurrence:**
$$e(i,j) = \min_{i \le r \le j} \big(e(i, r-1) + e(r+1, j)\big) + W(i,j), \qquad e(i, i-1) = 0$$
- **Why $+W(i,j)$:** placing the subtrees under root $r$ makes every key in $[i,j]$ one level deeper, which adds each of their frequencies once.
- **Knuth bound:** $\mathrm{root}(i,j-1) \le \mathrm{root}(i,j) \le \mathrm{root}(i+1,j)$, giving $O(n^2)$ (OPT-06).

**Proof.** For a BST on keys $i..j$, let $\mathrm{cost}(T) = \sum_k f_k \cdot \mathrm{depth}_T(k)$, with root depth 1. If the root is $r$, the left subtree $T_L$ (keys $i..r-1$) and the right subtree $T_R$ (keys $r+1..j$) sit one level deeper:

$$\mathrm{cost}(T) = f_r \cdot 1 + \sum_{k \in T_L} f_k\big(\mathrm{depth}_{T_L}(k) + 1\big) + \sum_{k \in T_R} f_k\big(\mathrm{depth}_{T_R}(k) + 1\big) = \mathrm{cost}(T_L) + \mathrm{cost}(T_R) + W(i,j).$$

The BST property forces the left subtree to hold exactly keys $i..r-1$ and the right subtree $r+1..j$. So the trees with root $r$ are in bijection with the pairs $(T_L, T_R)$. Theorem 0.2 with $(\min, +)$ applies. $\blacksquare$

### DP-57 Minimum-weight polygon triangulation

- **State:** $T(i,j)$ = minimum cost to triangulate the sub-polygon with vertices $i..j$ of a convex polygon.
- **Recurrence:**
$$T(i,j) = \min_{i < k < j} \big(T(i,k) + T(k,j) + w(i,k,j)\big), \qquad T(i, i+1) = 0$$
- **Meaning:** edge $(i,j)$ belongs to exactly one triangle $(i,k,j)$, and that triangle splits the polygon in two.
- **Count of triangulations:** the Catalan number $C_{n-2}$.

**Proof.** In any triangulation of the convex polygon $i..j$, the edge $(i,j)$ is a side of exactly one triangle $(i,k,j)$ with $i < k < j$. That triangle splits the polygon into the sub-polygons $i..k$ and $k..j$, which are triangulated independently, and the total cost is additive. This is the DP-50 decomposition by apex $k$.

**Count:** the same decomposition with $(+,\times)$ gives $t(n) = \sum_k t(k - i + 1)\, t(j - k + 1)$, which is the Catalan recurrence. A convex $n$-gon has $C_{n-2}$ triangulations. $\blacksquare$

### DP-58 CYK parsing (grammar in Chomsky normal form)

- **State:** $P(i,j)$ = the set of nonterminals that derive $s_{i..j}$.
- **Recurrence:**
$$X \in P(i,j) \iff \exists\, (X \to YZ),\ \exists\, k \in [i, j) : Y \in P(i,k) \wedge Z \in P(k+1, j)$$
- **Base:** $P(i,i) = \{X : X \to s_i\}$.
- **Cost:** $O(n^3 \lvert G\rvert)$.

**Proof.** In Chomsky normal form, every derivation $X \Rightarrow^* s_{i..j}$ with $j > i$ starts with a rule $X \to YZ$. $Y$ then derives some prefix $s_{i..k}$ and $Z$ derives the rest $s_{k+1..j}$, with $i \le k < j$, since neither derives the empty string in CNF. Conversely, any such $Y, Z, k$ gives a derivation.

**Base:** $X \Rightarrow s_i$ only by a terminal rule $X \to s_i$. Induction on $j - i$ proves that $P(i,j)$ is exactly the set of nonterminals deriving $s_{i..j}$. $\blacksquare$

### DP-59 Egg drop (inverted DP)

- **Direct state:** $E(k,n)$ = the fewest trials that guarantee finding the critical floor among $n$ floors with $k$ eggs:
$$E(k,n) = 1 + \min_{1 \le x \le n} \max\big(E(k-1, x-1),\ E(k, n-x)\big)$$
If the egg breaks at floor $x$, search the $x-1$ floors below with one fewer egg; if not, search the $n-x$ floors above. Take the worst case of the two (max), and the best floor $x$ (min). This costs $O(kn^2)$.
- **Inverted state (much faster):** $F(t,k)$ = the maximum number of floors you can resolve with $t$ trials and $k$ eggs:
$$F(t,k) = F(t-1, k-1) + F(t-1, k) + 1, \qquad F(0,k) = F(t,0) = 0$$
The first drop resolves its own floor (+1), the floors below if it breaks ($F(t-1,k-1)$), and the floors above if it doesn't ($F(t-1,k)$). The answer is the minimum $t$ with $F(t,k) \ge n$, found in $O(k \cdot t)$.
- **Lesson:** when the answer is small and the input is large, **swap the roles** of the answer and a parameter.

**Proof (direct form).** A strategy is a decision tree. Its first drop is at some floor $x$. If the egg breaks, the critical floor lies among the $x - 1$ floors below, with $k - 1$ eggs left. If it doesn't, the critical floor lies among the $n - x$ floors above, with $k$ eggs. Worst-case trials $= 1 + \max(\text{subproblem costs})$, minimised over $x$.

**Proof (inverted form).** Claim: $F(t,k)$ is the largest $n$ that can be solved with $t$ trials and $k$ eggs. Induction on $t$:

- *$\le$:* the first drop is at some floor $x$. If it breaks, floors $1..x-1$ must be solvable with $(t-1, k-1)$, so $x - 1 \le F(t-1, k-1)$. If not, floors $x+1..n$ must be solvable with $(t-1, k)$, so $n - x \le F(t-1, k)$. Adding these gives $n \le F(t-1,k-1) + 1 + F(t-1,k)$.
- *$\ge$:* dropping at $x = F(t-1,k-1) + 1$ achieves equality.

Hence the minimum number of trials for $n$ floors is $\min\{t : F(t,k) \ge n\}$. $F$ is increasing in $t$, so the scan finishes in at most $n$ steps. $\blacksquare$

## Extended recurrences with equational proofs (DP-260 … DP-265)

### DP-260 Minimum cost to cut a stick

**Recurrence.** With cut positions $x_0 = 0 < x_1 < \cdots < x_m < x_{m+1} = L$:
$$C(i,j) = \min_{i < k < j} \big(C(i,k) + C(k,j)\big) + (x_j - x_i), \qquad C(i, i+1) = 0$$

**Proof.**
$$\begin{aligned}
&\text{(P)}\quad \text{every cutting order of the segment } (x_i, x_j) \text{ makes some first cut } x_k \\
&\text{(B)}\quad \text{after that cut, the two sides are independent subproblems, and the first cut costs } x_j - x_i \text{ whatever } k \text{ is} \\
&\text{(R)}\quad \min_{\text{orders}} = (x_j - x_i) + \min_k \big(\min C_{\text{left}} + \min C_{\text{right}}\big)
\end{aligned}$$
This is the DP-55 structure with "first" in place of "last". **Cost:** $O(m^3)$, or $O(m^2)$ with Knuth's optimisation (OPT-06). $\blacksquare$

### DP-261 Boolean parenthesisation (count true / false evaluations)

**Recurrence.** Let $T(i,j)$, $F(i,j)$ count the parenthesisations of symbols $i..j$ that evaluate to true / false, and $N = T + F$. For the operator $\circ_k$ between symbols $k$ and $k+1$, with left part $L = [i,k]$ and right part $R = [k+1,j]$:

| $\circ_k$ | adds to $T(i,j)$ | adds to $F(i,j)$ |
|---|---|---|
| AND | $T_L T_R$ | $N_L N_R - T_L T_R$ |
| OR | $N_L N_R - F_L F_R$ | $F_L F_R$ |
| XOR | $T_L F_R + F_L T_R$ | $T_L T_R + F_L F_R$ |

**Proof.**
$$\begin{aligned}
&\text{(P)}\quad \text{the outermost operator } k \text{ is unique, which partitions the parenthesisations} \\
&\text{(B)}\quad \text{the parenthesisations with root } k \text{ correspond bijectively to the pairs (left, right) (product rule)} \\
&\text{(R)}\quad \text{for each pair of truth values } (\ell, r), \text{ the result is } \ell \circ_k r. \text{ The count of pairs with result true is} \\
&\qquad \sum_{\ell \circ r = 1} \#\{\text{left} \to \ell\} \cdot \#\{\text{right} \to r\}, \text{ which expands to the table rows.}
\end{aligned}$$
$\blacksquare$

### DP-262 Guess the number (minimise the worst-case total paid)

**Recurrence.**
$$G(i,j) = \min_{i \le k \le j} \Big(k + \max\big(G(i, k-1),\ G(k+1, j)\big)\Big), \qquad G(i, i) = G(i, i-1) = 0$$

**Proof.**
$$\begin{aligned}
&(1)\quad \text{A strategy on } [i,j] \text{ is a binary search tree; guessing } k \text{ costs } k \text{ unless it's correct.} \\
&(2)\quad \text{The adversary chooses the side that costs the guesser more, which is the max.} \\
&(3)\quad \text{The guesser chooses the root } k \text{ that minimises (cost of root + worst side), which is the min.} \\
&(4)\quad \text{The subtrees are independent strategies on the two sub-ranges, so the minimax value composes} \\
&\qquad \text{(induction on } j - i). \text{ For a single number, the guess is correct and costs } 0.
\end{aligned}$$
$\blacksquare$

### DP-263 Maximum value of an arithmetic expression (operators $+$, $-$, $\times$)

**Recurrence.** Track both extremes, $M(i,j)$ and $m(i,j)$. For the operator $\circ_k$, writing $L = [i,k]$ and $R = [k+1,j]$, the candidate maxima are:
$$\circ = +: \ M_L + M_R \qquad\quad \circ = -: \ M_L - m_R \qquad\quad \circ = \times: \ \max\{M_L M_R,\ M_L m_R,\ m_L M_R,\ m_L m_R\}$$
(and symmetrically for $m(i,j)$). Then
$$M(i,j) = \max_k \text{candidate}_k$$

**Proof.**
$$\begin{aligned}
&(1)\quad \text{The values a sub-expression can take lie in } [m, M], \text{ and both endpoints are attained.} \\
&(2)\quad x + y \text{ is increasing in both arguments; } x - y \text{ is increasing in } x \text{ and decreasing in } y, \\
&\qquad \text{so their extremes over a box are at the stated corners.} \\
&(3)\quad xy \text{ is bilinear: for fixed } y \text{ it's linear in } x, \text{ so its max over } x \in [m_L, M_L] \text{ is at an endpoint.} \\
&\qquad \text{The same holds for } y, \text{ so the max over the box is at one of its four corners.} \\
&(4)\quad \text{Root partition plus independence of the sides (DP-50) gives the max over } k.
\end{aligned}$$
Tracking $M$ alone is wrong when $-$ or $\times$ can turn a minimum into a maximum. $\blacksquare$

### DP-264 Longest palindromic subsequence with at most $c$ character changes

**Recurrence.**
$$L(i,j,c) = \max\Big(L(i+1, j, c),\ L(i, j-1, c),\ 2 + L\big(i+1, j-1,\ c - [s_i \ne s_j]\big)\Big)$$
The last term applies only if $c - [s_i \ne s_j] \ge 0$. Bases: $L(i,i,c) = 1$ and $L(i, i-1, c) = 0$.

**Proof.** This is the DP-51 case analysis, where the "both ends used" case is now allowed when $s_i \ne s_j$ by spending one change (making them equal). Each mirror pair needs at most one change, and the changes for different pairs are independent, so the budget is additive. The re-indexing argument for "exactly one end used" is identical to DP-51's. $\blacksquare$

### DP-265 Number of BSTs on $n$ keys with height at most $h$

**Recurrence.**
$$N(n, h) = \sum_{r=1}^{n} N(r-1,\ h-1) \cdot N(n-r,\ h-1)$$
$$N(0, h) = 1 \ (h \ge 0), \qquad N(n \ge 1, 0) = 0$$
(height = number of nodes on the longest root-to-leaf path).

**Proof.** A BST on keys $1..n$ is a root $r$ with left subtree on keys $1..r-1$ and right subtree on keys $r+1..n$ (a bijection). The tree's height is $1 + \max(\text{subtree heights})$, so height $\le h$ iff both subtrees have height $\le h - 1$. This is the product rule for the counts. The number with height **exactly** $h$ is $N(n,h) - N(n, h-1)$. $\blacksquare$
