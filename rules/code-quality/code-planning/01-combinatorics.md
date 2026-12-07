# Combinatorics: Counting for Planning

> Count before you design. The size of the search space decides between brute force, dynamic programming, and heuristics. The size of the test space decides between exhaustive, pairwise, and each-choice testing. The size of a decision table decides whether to factor it.

---

## 1. Counting principles

| Principle | Equation | Planning use |
|---|---|---|
| Sum rule | $\lvert A \cup B\rvert = \lvert A\rvert + \lvert B\rvert$ if $A \cap B = \emptyset$ | Disjoint case splits |
| Product rule | $\lvert A_1 \times \cdots \times A_k\rvert = \prod_i \lvert A_i\rvert$ | Decision-table size, state space, test matrix |
| Complement | $\lvert \bar A\rvert = \lvert U\rvert - \lvert A\rvert$ | "At least one" counts |
| Division rule | $\lvert A\rvert / d$ when every outcome is counted exactly $d$ times | Symmetry (circular arrangements) |
| Bijection | $\lvert A\rvert = \lvert B\rvert$ if $f: A \to B$ is bijective | Count a structure by mapping it to an easier one |
| Pigeonhole | $n$ items in $k$ boxes means some box holds $\ge \lceil n/k \rceil$ | Collision guarantees, existence proofs |

### 1.1 Inclusion–exclusion (general form)

$$\Big\lvert \bigcup_{i=1}^{n} A_i \Big\rvert = \sum_{\emptyset \ne J \subseteq [n]} (-1)^{\lvert J\rvert + 1} \Big\lvert \bigcap_{j \in J} A_j \Big\rvert$$

| Terms | Expansion |
|---|---|
| 2 sets | $\lvert A\rvert + \lvert B\rvert - \lvert A \cap B\rvert$ |
| 3 sets | $\lvert A\rvert + \lvert B\rvert + \lvert C\rvert - \lvert A\cap B\rvert - \lvert A \cap C\rvert - \lvert B\cap C\rvert + \lvert A\cap B\cap C\rvert$ |

**Worked example:** integers in $[1,100]$ divisible by 2, 3, or 5:

$$50 + 33 + 20 - 16 - 10 - 6 + 3 = 74$$

**Planning use:** completeness of overlapping decision-table rules ([Decision Tables](../02-logic-and-decisions/02-decision-tables.md) §3.3), and counting inputs that hit at least one edge case.

---

## 2. The selection table (choosing $k$ from $n$)

The two planning questions are: **does order matter?** and **is repetition allowed?**

| Order matters | Repetition | Name | Count | Example |
|---|---|---|---|---|
| Yes | Yes | $k$-tuples | $n^k$ | $k$-character strings over $n$ symbols |
| Yes | No | $k$-permutations | $n^{\underline{k}} = \dfrac{n!}{(n-k)!}$ | Ranked top-$k$ |
| No | No | $k$-combinations | $\dbinom{n}{k} = \dfrac{n!}{k!\,(n-k)!}$ | Choose $k$ servers of $n$ |
| No | Yes | $k$-multisets | $\dbinom{n+k-1}{k}$ | Distribute $k$ identical tokens over $n$ types |

### 2.1 Special permutation counts

| Situation | Count |
|---|---|
| All arrangements of $n$ distinct items | $n!$ |
| With repeated items (multiplicities $n_1, \dots, n_r$, $\sum n_i = n$) | $\dbinom{n}{n_1, \dots, n_r} = \dfrac{n!}{n_1!\cdots n_r!}$ |
| Circular arrangements | $(n-1)!$ |
| Circular, reflections identical | $(n-1)!/2$ |
| Derangements (no fixed point) | $D_n = n!\sum_{i=0}^{n} \frac{(-1)^i}{i!} \approx \frac{n!}{e}$ |
| Permutations with exactly $k$ fixed points | $\binom{n}{k} D_{n-k}$ |
| Subsets of an $n$-set | $2^n$ |
| Ordered pairs of disjoint subsets | $3^n$ (each element: in A, in B, or neither) |

---

## 3. The twelvefold way: distributing $n$ balls into $k$ boxes

This table answers almost every "how many ways to assign / partition / distribute" question.

| Balls | Boxes | Any assignment | At most 1 per box (injective) | At least 1 per box (surjective) |
|---|---|---|---|---|
| Distinct | Distinct | $k^n$ | $k^{\underline{n}}$ | $k!\, S(n,k)$ |
| Identical | Distinct | $\dbinom{n+k-1}{n}$ | $\dbinom{k}{n}$ | $\dbinom{n-1}{k-1}$ |
| Distinct | Identical | $\sum_{i=0}^{k} S(n,i)$ | $[n \le k]$ | $S(n,k)$ |
| Identical | Identical | $\sum_{i=0}^{k} p_i(n)$ | $[n \le k]$ | $p_k(n)$ |

Where:

- $S(n,k)$ is the Stirling number of the second kind (§5);
- $p_k(n)$ is the number of partitions of $n$ into exactly $k$ parts;
- $[\cdot]$ is the Iverson bracket.

**Planning translations:**

| Planning question | Row / column | Count |
|---|---|---|
| Assign $n$ tasks to $k$ workers | distinct/distinct, any | $k^n$ |
| Assign $n$ tasks to $k$ workers, nobody idle | distinct/distinct, surjective | $k!\,S(n,k)$ |
| Partition $n$ items into $k$ unlabeled groups | distinct/identical, surjective | $S(n,k)$ |
| Split a budget of $n$ units across $k$ buckets | identical/distinct, any | $\binom{n+k-1}{k-1}$ |
| Same, every bucket gets at least 1 | identical/distinct, surjective | $\binom{n-1}{k-1}$ |

**Surjections by inclusion–exclusion:**

$$k!\,S(n,k) = \sum_{i=0}^{k} (-1)^i \binom{k}{i} (k-i)^n$$

---

## 4. Binomial coefficients

### 4.1 Identities

| Identity | Equation |
|---|---|
| Symmetry | $\binom{n}{k} = \binom{n}{n-k}$ |
| Pascal | $\binom{n}{k} = \binom{n-1}{k-1} + \binom{n-1}{k}$ |
| Row sum | $\sum_{k=0}^{n} \binom{n}{k} = 2^n$ |
| Alternating sum | $\sum_{k=0}^{n} (-1)^k \binom{n}{k} = 0$ for $n \ge 1$ |
| Weighted sum | $\sum_{k=0}^{n} k\binom{n}{k} = n\,2^{n-1}$ |
| Absorption | $k\binom{n}{k} = n\binom{n-1}{k-1}$ |
| Vandermonde | $\sum_{i} \binom{m}{i}\binom{n}{k-i} = \binom{m+n}{k}$ |
| Hockey stick | $\sum_{i=r}^{n} \binom{i}{r} = \binom{n+1}{r+1}$ |
| Binomial theorem | $(x+y)^n = \sum_{k=0}^{n} \binom{n}{k} x^k y^{n-k}$ |
| Multinomial theorem | $(x_1 + \cdots + x_r)^n = \sum \binom{n}{n_1,\dots,n_r} \prod x_i^{n_i}$ |

### 4.2 Pascal's triangle as a DP table

The Pascal identity *is* a recurrence. Fill the table row by row:

| $n \backslash k$ | 0 | 1 | 2 | 3 | 4 | 5 |
|---|---|---|---|---|---|---|
| 0 | 1 | | | | | |
| 1 | 1 | 1 | | | | |
| 2 | 1 | 2 | 1 | | | |
| 3 | 1 | 3 | 3 | 1 | | |
| 4 | 1 | 4 | 6 | 4 | 1 | |
| 5 | 1 | 5 | 10 | 10 | 5 | 1 |

| Planning aspect | Value |
|---|---|
| Cell meaning | $C[n][k] = \binom{n}{k}$ |
| Base cases | $C[n][0] = C[n][n] = 1$ |
| Fill order | Increasing $n$ |
| Time / space | $O(nk)$ / $O(k)$ with a single rolling row |
| Why use it | Avoids factorial overflow |

### 4.3 Asymptotics

| Quantity | Approximation |
|---|---|
| Central binomial | $\binom{2n}{n} \sim \dfrac{4^n}{\sqrt{\pi n}}$ |
| Small $k$ | $\binom{n}{k} \approx \dfrac{n^k}{k!}$ when $k \ll \sqrt{n}$ |
| Bounds | $\left(\frac{n}{k}\right)^k \le \binom{n}{k} \le \left(\frac{en}{k}\right)^k$ |
| Entropy form | $\binom{n}{\alpha n} = 2^{n H(\alpha) - O(\log n)}$ |

---

## 5. Stirling, Bell, Catalan, partition, and derangement numbers

### 5.1 Recurrences

| Number | Counts | Recurrence | Base |
|---|---|---|---|
| $S(n,k)$ | Partitions of an $n$-set into $k$ non-empty blocks | $S(n,k) = k\,S(n-1,k) + S(n-1,k-1)$ | $S(0,0) = 1$ |
| $B_n$ (Bell) | All partitions of an $n$-set | $B_{n+1} = \sum_{k=0}^{n}\binom{n}{k} B_k$ | $B_0 = 1$ |
| $C_n$ (Catalan) | Binary trees with $n$ internal nodes; balanced bracket strings; triangulations | $C_{n+1} = \sum_{i=0}^{n} C_i C_{n-i}$; $C_n = \frac{1}{n+1}\binom{2n}{n}$ | $C_0 = 1$ |
| $D_n$ (derangements) | Permutations with no fixed point | $D_n = (n-1)(D_{n-1} + D_{n-2})$ | $D_0 = 1, D_1 = 0$ |
| $p(n)$ | Integer partitions of $n$ | $p_k(n) = p_k(n-k) + p_{k-1}(n-1)$ | $p_0(0) = 1$ |
| $F_n$ (Fibonacci) | Tilings of $1 \times (n-1)$ with 1- and 2-tiles | $F_n = F_{n-1} + F_{n-2}$ | $F_1 = F_2 = 1$ |

### 5.2 Value tables

| $n$ | 0 | 1 | 2 | 3 | 4 | 5 | 6 | 7 | 8 | 9 | 10 |
|---|---|---|---|---|---|---|---|---|---|---|---|
| $B_n$ | 1 | 1 | 2 | 5 | 15 | 52 | 203 | 877 | 4,140 | 21,147 | 115,975 |
| $C_n$ | 1 | 1 | 2 | 5 | 14 | 42 | 132 | 429 | 1,430 | 4,862 | 16,796 |
| $D_n$ | 1 | 0 | 1 | 2 | 9 | 44 | 265 | 1,854 | 14,833 | 133,496 | 1,334,961 |
| $p(n)$ | 1 | 1 | 2 | 3 | 5 | 7 | 11 | 15 | 22 | 30 | 42 |

**Stirling numbers of the second kind $S(n,k)$:**

| $n \backslash k$ | 1 | 2 | 3 | 4 | 5 | Row sum $= B_n$ |
|---|---|---|---|---|---|---|
| 1 | 1 | | | | | 1 |
| 2 | 1 | 1 | | | | 2 |
| 3 | 1 | 3 | 1 | | | 5 |
| 4 | 1 | 7 | 6 | 1 | | 15 |
| 5 | 1 | 15 | 25 | 10 | 1 | 52 |

---

## 6. Growth table: what's feasible

| $n$ | $n^2$ | $n^3$ | $2^n$ | $\binom{n}{n/2}$ | $n!$ |
|---|---|---|---|---|---|
| 10 | $10^2$ | $10^3$ | 1,024 | 252 | $3.6 \times 10^6$ |
| 20 | $4 \times 10^2$ | $8 \times 10^3$ | $1.0 \times 10^6$ | $1.8 \times 10^5$ | $2.4 \times 10^{18}$ |
| 30 | $9 \times 10^2$ | $2.7 \times 10^4$ | $1.1 \times 10^9$ | $1.6 \times 10^8$ | $2.7 \times 10^{32}$ |
| 50 | $2.5 \times 10^3$ | $1.25 \times 10^5$ | $1.1 \times 10^{15}$ | $1.3 \times 10^{14}$ | $3.0 \times 10^{64}$ |
| 100 | $10^4$ | $10^6$ | $1.3 \times 10^{30}$ | $1.0 \times 10^{29}$ | $9.3 \times 10^{157}$ |

### 6.1 Search-space sizing for exhaustive search (budget $\approx 10^8$ objects)

| Search space | Size | Max feasible $n$ |
|---|---|---|
| Pairs | $\binom{n}{2}$ | $\approx 14{,}000$ |
| Triples | $\binom{n}{3}$ | $\approx 840$ |
| Subsets | $2^n$ | $\approx 26$ |
| 3-colourings / ternary assignments | $3^n$ | $\approx 16$ |
| Subset × element (bitmask DP) | $n\,2^n$ | $\approx 22$ |
| Binary-tree shapes | $C_n$ | $\approx 16$ |
| Set partitions | $B_n$ | $\approx 14$ |
| Permutations | $n!$ | $\approx 11$ |

**Planning rule:** compute the space size **before** choosing exhaustive search. If it exceeds the budget, move to DP over a smaller state space, pruning, or a heuristic ([Algorithm Selection and Dynamic-Programming Tables](../04-algorithm-selection/01-algorithm-selection-and-dp-tables.md)).

---

## 7. Ranking and unranking: turning combinatorial objects into table indices

Ranking maps each object to an integer in $[0, \text{count})$. This lets you **index a table or array by a permutation or combination**: DP tables, lookup tables, distributing work across shards.

### 7.1 Permutations (Lehmer code / factorial number system)

$$\mathrm{rank}(\pi) = \sum_{i=1}^{n} d_i\,(n-i)!, \qquad d_i = \big\lvert \{ j > i : \pi_j < \pi_i \} \big\rvert$$

**Worked example:** $\pi = (3,1,2)$: $d = (2, 0, 0)$, so $\mathrm{rank} = 2 \cdot 2! = 4$.

| Lexicographic order | 123 | 132 | 213 | 231 | 312 | 321 |
|---|---|---|---|---|---|---|
| Rank | 0 | 1 | 2 | 3 | **4** | 5 |

### 7.2 Combinations (combinatorial number system, colex order)

For a $k$-combination $c_1 < c_2 < \cdots < c_k$ of $\{0, \dots, n-1\}$:

$$\mathrm{rank}(c) = \sum_{i=1}^{k} \binom{c_i}{i}$$

| Combination | {0,1} | {0,2} | {1,2} | {0,3} | {1,3} | {2,3} |
|---|---|---|---|---|---|---|
| Rank | 0 | 1 | 2 | 3 | 4 | 5 |

### 7.3 Subsets (bitmask)

$$\mathrm{rank}(S) = \sum_{x \in S} 2^{x}$$

This is the index used by bitmask DP tables ($2^n$ rows).

---

## 8. Generating functions: counting by algebra

| Problem | Ordinary generating function | Answer |
|---|---|---|
| Ways to make value $v$ with coin types $c_1, \dots, c_m$ (unlimited) | $\prod_{j} \frac{1}{1 - x^{c_j}}$ | $[x^v]$ of the product |
| Same, each coin at most once | $\prod_j (1 + x^{c_j})$ | $[x^v]$ |
| Multisets of size $k$ from $n$ types | $(1-x)^{-n}$ | $\binom{n+k-1}{k}$ |
| Compositions of $n$ into parts 1 and 2 | $\frac{1}{1 - x - x^2}$ | $F_{n+1}$ |

**Connection to DP tables:** multiplying the generating-function factors one at a time is exactly the row-by-row update of the coin-change DP table:

$$W_j[v] = W_{j-1}[v] + W_j[v - c_j]$$

---

## 9. Backtracking search-tree sizing

### 9.1 Node count

With branching factor $b_l$ at depth $l$:

$$N = \sum_{l=0}^{d} \prod_{j=1}^{l} b_j$$

| Tree | Nodes |
|---|---|
| Subsets ($b = 2$, depth $n$) | $2^{n+1} - 1$ |
| Permutations ($b_l = n - l + 1$) | $\sum_{l=0}^{n} n^{\underline{l}} \approx e\cdot n!$ |
| $k$-combinations, with the pruning bound $i \le n - (k - \lvert C\rvert) + 1$ | $\le (k+1)\binom{n}{k}$ (every node extends to a valid output) |

### 9.2 Knuth's estimator (size a search before running it)

Walk one random root-to-leaf path, recording the branching factor $b_1, b_2, \dots$ at each level:

$$\hat N = 1 + b_1 + b_1 b_2 + b_1 b_2 b_3 + \cdots$$

$\hat N$ is an unbiased estimate of the tree size. Average it over a few hundred random paths to decide whether the search is feasible.

### 9.3 Pruning effectiveness

$$\text{pruning ratio} = 1 - \frac{N_{\text{pruned}}}{N_{\text{full}}}$$

A pruning rule is worth adding when the nodes it saves times the per-node cost exceed the cost of evaluating the rule at every node.

---

## 10. Test-space sizing

| Strategy | Test count | Guarantee |
|---|---|---|
| Exhaustive | $\prod_{i=1}^{k} v_i$ | Every combination |
| Each-choice | $\max_i v_i$ | Every value appears at least once |
| Pairwise ($t = 2$) | $\ge v_{(1)} v_{(2)}$ (the two largest domains); grows as $O(v^2 \log k)$ | Every pair of values appears together |
| $t$-wise covering array $CA(N; t, k, v)$ | $N \ge v^t$; $N = O(v^t \log k)$ | Every $t$-tuple of values appears |
| Boundary value (normal) | $4m + 1$ for $m$ variables | Min, min+, max−, max, nominal |
| Boundary value (robust) | $6m + 1$ | Adds min−, max+ |
| Worst-case boundary | $5^m$ | All boundary combinations |

**Worked example:** 10 parameters with 3 values each: exhaustive $3^{10} = 59{,}049$; pairwise $\approx 15$ tests (lower bound $3^2 = 9$).

---

## 11. Combinatorics review checklist

| Check | Question / equation |
|---|---|
| Order and repetition decided | Selection table row identified |
| Distribution type identified | Twelvefold cell identified |
| Space vs. budget | Size $\le$ budget, or switch strategy |
| Overflow | $n!$, $\binom{n}{k}$ computed via the Pascal table or logarithms if large |
| Test strategy sized | Exhaustive vs. pairwise vs. each-choice count compared |
| Symmetry exploited | Division rule applied where outcomes repeat |
