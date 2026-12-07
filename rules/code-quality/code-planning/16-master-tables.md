# Dynamic Programming — Master Tables

> **Conventions.** §0.x and Theorem 0.x refer to [Foundations and theorems](01-foundations-and-theorems.md). Every `DP-` and `OPT-` ID is listed in [Master tables](16-master-tables.md). Core entries (IDs below 200) use the proof style of §0.13; extended entries (IDs 200 and up) use the numbered (P)/(B)/(R) equation format of §0.14.

## Core master table and phrase lookup

### Core master table (DP-01 … DP-117)

| ID | Name | State | Recurrence (short) | Time | Space |
|---|---|---|---|---|---|
| DP-01 | Stairs / Fibonacci | $f(i)$ | $f(i-1) + f(i-2)$ | $O(n)$ | $O(1)$ |
| DP-02 | Steps from set $S$ | $f(i)$ | $\sum_s f(i - s)$ | $O(n\lvert S\rvert)$ | $O(n)$ |
| DP-03 | Min-cost stairs | $c(i)$ | $\mathrm{cost}_i + \min(c(i-1), c(i-2))$ | $O(n)$ | $O(1)$ |
| DP-04 | House robber | $R(i)$ | $\max(R(i-1), R(i-2) + a_i)$ | $O(n)$ | $O(1)$ |
| DP-05 | Circular robber | — | two linear runs | $O(n)$ | $O(1)$ |
| DP-06 | Kadane | $e(i)$ | $\max(a_i, e(i-1) + a_i)$ | $O(n)$ | $O(1)$ |
| DP-07 | Max product | $\mathrm{hi}, \mathrm{lo}$ | max/min of $a_i \cdot \{\mathrm{hi}, \mathrm{lo}\}$, $a_i$ | $O(n)$ | $O(1)$ |
| DP-08 | LIS | $L(i)$ | $1 + \max_{j<i, a_j<a_i} L(j)$ | $O(n^2)$ | $O(n)$ |
| DP-09 | LIS (fast) | tails | lower-bound replace | $O(n \lg n)$ | $O(n)$ |
| DP-10 | Decode ways | $d(i)$ | $[\cdot]d(i-1) + [\cdot]d(i-2)$ | $O(n)$ | $O(1)$ |
| DP-11 | Word break | $w(i)$ | $\bigvee_j w(j) \wedge s_{j+1..i} \in \mathcal D$ | $O(nL)$ | $O(n)$ |
| DP-12 | Min jumps | $J(i)$ | $1 + \min J(j)$ over reachable $j$ | $O(n^2)$ | $O(n)$ |
| DP-13 | Coin change (min) | $M(v)$ | $1 + \min_c M(v - c)$ | $O(V\lvert\mathcal C\rvert)$ | $O(V)$ |
| DP-14a | Coin combinations | $W(v)$ | coins outer: $W[v] \mathrel{+}= W[v - c]$ | $O(V\lvert\mathcal C\rvert)$ | $O(V)$ |
| DP-14b | Coin sequences | $P(v)$ | $\sum_c P(v - c)$ | $O(V\lvert\mathcal C\rvert)$ | $O(V)$ |
| DP-15 | Rod cutting | $R(n)$ | $\max_k p_k + R(n - k)$ | $O(n^2)$ | $O(n)$ |
| DP-16 | Weighted intervals | $\mathrm{OPT}(j)$ | $\max(\mathrm{OPT}(j-1), v_j + \mathrm{OPT}(p(j)))$ | $O(n \lg n)$ | $O(n)$ |
| DP-17 | Window-constrained picks | $F(i)$ | window max + deque | $O(n)$ | $O(n)$ |
| DP-20 | LCS | $c(i,j)$ | diag $+1$ / max(up, left) | $O(mn)$ | $O(n)$ |
| DP-21 | Edit distance | $D(i,j)$ | min(del, ins, sub) | $O(mn)$ | $O(n)$ |
| DP-22 | Common substring | $C(i,j)$ | diag $+1$ / 0 | $O(mn)$ | $O(n)$ |
| DP-23 | Supersequence | — | $m + n - \mathrm{LCS}$ | $O(mn)$ | $O(n)$ |
| DP-24 | Distinct subsequences | $N(i,j)$ | $N(i-1,j) + [=]N(i-1,j-1)$ | $O(mn)$ | $O(n)$ |
| DP-25 | Interleaving | $I(i,j)$ | from up or left | $O(mn)$ | $O(n)$ |
| DP-26 | Wildcard | $M(i,j)$ | `*`: left ∨ up | $O(mn)$ | $O(n)$ |
| DP-27 | Regex | $M(i,j)$ | `x*`: $j-2$ ∨ consume | $O(mn)$ | $O(mn)$ |
| DP-28 | Global alignment | $F(i,j)$ | max(diag $+\sigma$, gaps) | $O(mn)$ | $O(n)$ |
| DP-29 | Local alignment | $H(i,j)$ | max(0, …) | $O(mn)$ | $O(n)$ |
| DP-30 | 0/1 knapsack | $K(w)$ | $w$ descending | $O(nW)$ | $O(W)$ |
| DP-31 | Unbounded knapsack | $K(w)$ | $w$ ascending | $O(nW)$ | $O(W)$ |
| DP-32 | Bounded knapsack | — | binary splitting | $O(W \sum \lg c_i)$ | $O(W)$ |
| DP-33 | Subset sum | $S(t)$ | $S(t) \vee S(t - a)$ | $O(nT)$, or $/w$ | $O(T)$ |
| DP-34 | Count subsets | $C(t)$ | $C(t) \mathrel{+}= C(t - a)$ | $O(nT)$ | $O(T)$ |
| DP-35 | Equal partition | — | subset sum $T/2$ | $O(nT)$ | $O(T)$ |
| DP-36 | Min difference | — | $T - 2\max s$ | $O(nT)$ | $O(T)$ |
| DP-37 | Group knapsack | $K_g(w)$ | max over group | $O(W \sum \lvert g\rvert)$ | $O(W)$ |
| DP-38 | 2-constraint knapsack | $K(w,u)$ | both descending | $O(nWU)$ | $O(WU)$ |
| DP-39 | Knapsack by value | $M(v)$ | min weight for value | $O(n\sum v)$ | $O(\sum v)$ |
| DP-40 | Unique paths | $P(i,j)$ | up + left | $O(mn)$ | $O(n)$ |
| DP-41 | Min path sum | $G(i,j)$ | $c + \min$(up, left) | $O(mn)$ | $O(n)$ |
| DP-42 | Largest square | $S(i,j)$ | $1 + \min$ of 3 | $O(mn)$ | $O(n)$ |
| DP-43 | Dungeon | $H(i,j)$ | reverse, $\max(1, \cdot)$ | $O(mn)$ | $O(n)$ |
| DP-44 | Falling path | $F(i,j)$ | $a + \min$ of 3 parents | $O(mn)$ | $O(n)$ |
| DP-45 | Two walkers | $C(t,r_1,r_2)$ | 4 predecessors | $O(n^3)$ | $O(n^2)$ |
| DP-46 | Tilings | $T(n)$ | $4T(n-2) - T(n-4)$ ($3 \times n$) | $O(n)$ | $O(1)$ |
| DP-50 | Matrix chain | $m(i,j)$ | min over split | $O(n^3)$ | $O(n^2)$ |
| DP-51 | LPS | $L(i,j)$ | ends match $+2$ / max | $O(n^2)$ | $O(n^2)$ |
| DP-52 | Palindrome table | $\mathrm{pal}(i,j)$ | ends equal ∧ inner | $O(n^2)$ | $O(n^2)$ |
| DP-53 | Palindrome cuts | $C(i)$ | $\min C(j-1) + 1$ | $O(n^2)$ | $O(n^2)$ |
| DP-54 | Burst balloons | $B(i,j)$ | last burst $k$ | $O(n^3)$ | $O(n^2)$ |
| DP-55 | Stone merge | $M(i,j)$ | min split $+ S(i,j)$ | $O(n^2)$ Knuth | $O(n^2)$ |
| DP-56 | Optimal BST | $e(i,j)$ | min root $+ W(i,j)$ | $O(n^2)$ Knuth | $O(n^2)$ |
| DP-57 | Triangulation | $T(i,j)$ | min apex $k$ | $O(n^3)$ | $O(n^2)$ |
| DP-58 | CYK | $P(i,j)$ | rules × splits | $O(n^3\lvert G\rvert)$ | $O(n^2)$ |
| DP-59 | Egg drop (inverted) | $F(t,k)$ | $F(t-1,k-1) + F(t-1,k) + 1$ | $O(kt)$ | $O(k)$ |
| DP-60 | Tree MIS | in/out | children sums | $O(n)$ | $O(n)$ |
| DP-61 | Tree vertex cover | take/skip | children sums | $O(n)$ | $O(n)$ |
| DP-62 | Tree diameter | $h(v)$ | top two children | $O(n)$ | $O(n)$ |
| DP-63 | Tree max path | $g(v)$ | $w + \max(0, \cdot)$ | $O(n)$ | $O(n)$ |
| DP-64 | Rerooting | sd, ans | $\mathrm{ans}(v) - s + (n - s)$ | $O(n)$ | $O(n)$ |
| DP-65 | Tree knapsack | $f_v[a]$ | size-bounded merge | $O(n^2)$ | $O(n^2)$ |
| DP-66 | Count independent sets | in/out | products | $O(n)$ | $O(n)$ |
| DP-70 | DAG longest path | $L(v)$ | $\max L(u) + w$ | $O(n+m)$ | $O(n)$ |
| DP-71 | DAG path count | $N(v)$ | $\sum N(u)$ | $O(n+m)$ | $O(n)$ |
| DP-72 | Bellman–Ford | $d_k(v)$ | relax all edges | $O(nm)$ | $O(n)$ |
| DP-73 | Floyd–Warshall | $d_k(i,j)$ | via $k$ or not | $O(n^3)$ | $O(n^2)$ |
| DP-74 | Exactly $k$ edges | $D_k$ | $(\min,+)$ power | $O(n^3 \lg k)$ | $O(n^2)$ |
| DP-75 | Held–Karp TSP | $C(S,j)$ | min over last-but-one | $O(n^2 2^n)$ | $O(n 2^n)$ |
| DP-76 | Walk count | $A^k$ | matrix power | $O(n^3 \lg k)$ | $O(n^2)$ |
| DP-80 | Hamiltonian path | $H(S,v)$ | OR over predecessors | $O(n^2 2^n)$ | $O(n 2^n)$ |
| DP-81 | Assignment | $A(S)$ | worker $= \lvert S\rvert$ | $O(n 2^n)$ | $O(2^n)$ |
| DP-82 | SOS | $F(S)$ | per-bit pass | $O(n 2^n)$ | $O(2^n)$ |
| DP-83 | Submask DP | $\mathrm{OPT}(S)$ | over submasks | $O(3^n)$ | $O(2^n)$ |
| DP-84 | Bin packing (mask) | $(k, r)$ | add one item | $O(n 2^n)$ | $O(2^n)$ |
| DP-85 | Profile DP | (col, row, mask) | place / skip | $O(nm 2^m)$ | $O(2^m)$ |
| DP-90 | Digit DP | (pos, tight, aux) | sum over digits | $O(D \cdot 2 \cdot \lvert\mathrm{aux}\rvert \cdot 10)$ | same |
| DP-92 | Expected steps | $E(s)$ | $1 + \sum P E$ | $O(\lvert S\rvert + \lvert T\rvert)$ (DAG) | $O(\lvert S\rvert)$ |
| DP-93 | Dice sums | $P(k,t)$ | average of 6 | $O(k \cdot 6k \cdot 6)$ | $O(6k)$ |
| DP-94 | Random walk on board | $P_k(c)$ | push to neighbours | $O(K \cdot \text{cells} \cdot \text{moves})$ | $O(\text{cells})$ |
| DP-96 | Win/lose | $\mathrm{Win}(s)$ | ∃ move to a losing position | $O(\lvert S\rvert + \lvert T\rvert)$ | $O(\lvert S\rvert)$ |
| DP-97 | End-picking game | $D(i,j)$ | $\max(a - D, a - D)$ | $O(n^2)$ | $O(n)$ |
| DP-98 | Grundy | $g(s)$ | mex | $O(\lvert S\rvert + \lvert T\rvert)$ | $O(\lvert S\rvert)$ |
| DP-100 | Stocks, $k$ transactions | hold/cash | buy/sell switches | $O(nk)$ | $O(k)$ |
| DP-101 | Stocks, cooldown | 3 modes | hold/sold/rest | $O(n)$ | $O(1)$ |
| DP-103 | Paint houses | $C(i,c)$ | best/second best | $O(nk)$ | $O(k)$ |
| DP-104 | Pattern-avoiding strings | $N(i,q)$ | KMP automaton | $O(n\lvert P\rvert\lvert\Sigma\rvert)$ | $O(\lvert P\rvert)$ |
| DP-105 | Viterbi | $V(t,q)$ | $e \cdot \max V a$ | $O(TQ^2)$ | $O(Q)$ |
| DP-110 | Pascal | $\binom{n}{k}$ | sum of two above | $O(nk)$ | $O(k)$ |
| DP-111 | Partitions | $p(n,k)$ | $p(n,k-1) + p(n-k,k)$ | $O(nk)$ | $O(n)$ |
| DP-112 | Catalan | $C_n$ | $\sum C_i C_{n-1-i}$ | $O(n^2)$ | $O(n)$ |
| DP-113 | Stirling (2nd kind) | $S(n,k)$ | $kS(n-1,k) + S(n-1,k-1)$ | $O(nk)$ | $O(k)$ |
| DP-114 | Derangements | $D_n$ | $(n-1)(D_{n-1} + D_{n-2})$ | $O(n)$ | $O(1)$ |
| DP-115 | $k$ inversions | $I(n,k)$ | window sum | $O(nk)$ | $O(k)$ |

### Phrase → DP lookup

| If the problem says… | Try |
|---|---|
| "number of ways to reach / climb / make" | DP-01, DP-02, DP-14a/b, DP-40 |
| "no two adjacent", "skip at least one" | DP-04, DP-17, DP-60 |
| "best contiguous segment" | DP-06, DP-07, DP-22 |
| "longest increasing / chain / nested envelopes" | DP-08, DP-09 (sort by one key, then LIS on the other) |
| "split a string into valid pieces" | DP-10, DP-11, DP-53 |
| "fewest coins / steps / jumps" | DP-12, DP-13 |
| "choose items within capacity" | DP-30 … DP-39 |
| "transform one string into another", "similarity" | DP-20, DP-21, DP-28, DP-29 |
| "pattern with wildcards" | DP-26, DP-27 |
| "grid, move right/down" | DP-40 … DP-45 |
| "order of merging / multiplying / bursting" | DP-50, DP-54, DP-55 |
| "palindrome" | DP-51 … DP-53 |
| "tree, choose nodes" | DP-60 … DP-66 |
| "dependencies, longest chain" | DP-70 |
| "visit all, $n \le 20$" | DP-75, DP-80 … DP-84 |
| "count numbers in $[L, R]$ whose digits …" | DP-90 |
| "expected number of steps / probability" | DP-92 … DP-95 |
| "two players, optimal play" | DP-96 … DP-99 |
| "buy/sell, modes, cooldown" | DP-100 … DP-102 |
| "avoid a substring" | DP-104 |
| "$O(n^2)$ or $O(n^3)$ DP is too slow" | OPT-02 … OPT-06, OPT-09 |

## Extended master table (DP-200 … DP-299)

| ID | Name | Recurrence (short) | Time |
|---|---|---|---|
| DP-200 | Zig-zag subsequence | $U(i) = 1 + \max D(j)$, $D(i) = 1 + \max U(j)$ | $O(n^2)$ |
| DP-201 | Max-sum increasing subsequence | $a_i + \max(0, S(j))$ | $O(n^2)$ |
| DP-202 | Bitonic subsequence | $\max_i (I(i) + R(i) - 1)$ | $O(n^2)$ |
| DP-203 | Arithmetic subsequence | $L(i,d) = 1 + L(j,d)$ | $O(n^2)$ |
| DP-204 | Fibonacci-like subsequence | $F(j,k) = F(i,j) + 1$, $a_i = a_k - a_j$ | $O(n^2)$ |
| DP-205 | Russian dolls | sort (w ↑, h ↓) + LIS | $O(n \lg n)$ |
| DP-206 | Circular max subarray | $\max(K_{\max}, T - K_{\min})$ | $O(n)$ |
| DP-207 | Max subarray, one deletion | $d(i) = \max(k(i-1), d(i-1) + a_i)$ | $O(n)$ |
| DP-208 | Longest valid parentheses | $L(i-1) + 2 + L(j-1)$ | $O(n)$ |
| DP-209 | Delete and earn | robber over values | $O(n + V)$ |
| DP-210 | Blocks: max × length | $\max_\ell f(i - \ell) + \ell \max$ | $O(nk)$ |
| DP-211 | Count increasing $\ell$-subsequences | $\sum C(j, \ell - 1)$ | $O(n\ell \lg n)$ |
| DP-212 | Text justification | $\min J(j) + \mathrm{bad}$ | $O(n^2)$ |
| DP-213 | Segmented least squares | $\min e(i,j) + C + \mathrm{OPT}(i-1)$ | $O(n^2)$ |
| DP-214 | Paint fence | $s = d'$, $d = (k-1)(s' + d')$ | $O(n)$ |
| DP-215 | Min swaps for increasing pair | keep/swap states | $O(n)$ |
| DP-216 | Integer break | $\max k \cdot \max(n-k, B(n-k))$ | $O(n^2)$ |
| DP-217 | Perfect squares | $1 + \min Q(n - j^2)$ | $O(n\sqrt n)$ |
| DP-218 | Ugly numbers | three-pointer min | $O(n)$ |
| DP-219 | Arithmetic slices | $A(i) = A(i-1) + 1$ | $O(n)$ |
| DP-220 | Longest repeating subsequence | LCS(s, s), $i \ne j$ | $O(n^2)$ |
| DP-221 | Min ASCII delete sum | delete-only alignment | $O(mn)$ |
| DP-222 | Count palindromic substrings | $\sum \mathrm{pal}$ | $O(n^2)$ |
| DP-223 | Count palindromic subsequences | inclusion–exclusion | $O(n^2)$ |
| DP-224 | Scramble string | split ± swap | $O(n^4)$ |
| DP-225 | LCS of 3 strings | 3D LCS | $O(mnp)$ |
| DP-226 | OSA distance | DP-21 + transposition | $O(mn)$ |
| DP-227 | String chain | $1 + \max L(w^{(-p)})$ | $O(\sum \lvert w\rvert^2)$ |
| DP-228 | Distinct subsequences (of $s$) | $2D(i-1) - D(\mathrm{prev} - 1)$ | $O(n)$ |
| DP-229 | Insert/delete distance | $m + n - 2\,\mathrm{LCS}$ | $O(mn)$ |
| DP-230 | Count segmentations | $\sum W(j)[\cdot]$ | $O(nL)$ |
| DP-231 | Split into $t$ valid parts | $\sum N(i - \ell, t - 1)$ | $O(n t \lvert\Lambda\rvert)$ |
| DP-232 | Count interleavings | $N(i-1,j)[\cdot] + N(i,j-1)[\cdot]$ | $O(mn)$ |
| DP-233 | Wildcard with `+` | $M(i-1,j-1) \vee M(i-1,j)$ | $O(mn)$ |
| DP-234 | Min flips to monotone | $\min(F(i-1) + [0], o(i))$ | $O(n)$ |
| DP-235 | Target sum | subsets with sum $(T+S)/2$ | $O(nT)$ |
| DP-236 | Ones and zeroes | 2D 0/1 knapsack | $O(kZO)$ |
| DP-237 | Bounded coin combinations | telescoped window | $O(mV)$ |
| DP-238 | Knapsack + count of optima | (value, count) semiring | $O(nW)$ |
| DP-239 | Profitable schemes | capped profit | $O(nGP)$ |
| DP-240 | Knapsack with attachments | group knapsack | $O(W \sum 2^{a})$ |
| DP-241 | Exactly $k$ items | $K(i, c, w)$ | $O(nkW)$ |
| DP-242 | Bounded min coins | deque per residue | $O(mV)$ |
| DP-243 | $k$ equal-sum subsets | mask + load $= \sigma \bmod t$ | $O(n 2^n)$ |
| DP-244 | Max sum divisible by $k$ | residue states | $O(nk)$ |
| DP-245 | Count subsets with sum ≡ 0 | residue counts | $O(nk)$ |
| DP-246 | Subset sum with negatives | offset index | $O(n(N^+ - N^-))$ |
| DP-247 | Travel passes | $\min$ over 1/7/30 | $O(\text{days})$ |
| DP-248 | Min cost to reach $\ge W$ | $c_i + M(\max(0, w - w_i))$ | $O(nW)$ |
| DP-249 | Dice ways | $\sum_f R(n-1, t-f)$ | $O(nt)$ |
| DP-250 | Falling path, different columns | best/second best | $O(n^2)$ |
| DP-251 | Paths with sum divisible by $k$ | residue grid | $O(mnk)$ |
| DP-252 | Maximal rectangle | heights + histogram | $O(mn)$ |
| DP-253 | Count squares | $\sum S(i,j)$ | $O(mn)$ |
| DP-254 | Gold mine | 3 parents, max | $O(mn)$ |
| DP-255 | Domino + tromino | $2f(n-1) + f(n-3)$ | $O(n)$ |
| DP-256 | Knight dialer | walk count | $O(n)$ |
| DP-257 | Out-of-boundary paths | $\sum P_{k-1}\,\mathrm{out}$ | $O(Kmn)$ |
| DP-258 | Increasing path in matrix | DAG memo | $O(mn)$ |
| DP-259 | Largest plus sign | min of 4 arms | $O(n^2)$ |
| DP-260 | Cut stick | min split $+ (x_j - x_i)$ | $O(m^3)$ |
| DP-261 | Boolean parenthesisation | $T/F$ by operator | $O(n^3)$ |
| DP-262 | Guess number | $\min_k k + \max(\cdot)$ | $O(n^3)$ |
| DP-263 | Max expression value | min/max corners | $O(n^3)$ |
| DP-264 | LPS with $c$ changes | DP-51 + budget | $O(n^2 c)$ |
| DP-265 | BSTs with height $\le h$ | $\sum N \cdot N$ | $O(n^2 h)$ |
| DP-266 | Tree max matching | $a$, $m$, $b$ | $O(n)$ |
| DP-267 | Tree dominating set | $I$, $C$, $N$ | $O(n)$ |
| DP-268 | Sum of all distances | $\sum \mathrm{size}(n - \mathrm{size})$ | $O(n)$ |
| DP-269 | Tree $k$-colourings | $k(k-1)^{n-1}$ | $O(n)$ |
| DP-270 | Connected subtrees | $\prod (1 + f(c))$ | $O(n)$ |
| DP-271 | Max-weight connected subtree | $w + \sum \max(0, f)$ | $O(n)$ |
| DP-272 | Eccentricities | $d_1$, $d_2$, up | $O(n)$ |
| DP-273 | Inform time | $\max (t + T(c))$ | $O(n)$ |
| DP-274 | $k$-edge walks | $\sum N_{k-1}(u)$ | $O(km)$ |
| DP-275 | Linear extensions | over downsets | $O(2^n n)$ |
| DP-276 | Critical path | ES / LS / slack | $O(n + m)$ |
| DP-277 | Longest $k$-edge walk | $(\max, +)$ layers | $O(km)$ |
| DP-278 | DAG closure | bitset union | $O(nm/w)$ |
| DP-279 | Dijkstra as DP | extract-min order | $O((n+m) \lg n)$ |
| DP-280 | Count shortest paths (unweighted) | BFS layers | $O(n + m)$ |
| DP-281 | Bitonic TSP | $B(i,j)$ | $O(n^2)$ |
| DP-282 | Shortest superstring | Held–Karp on overlaps | $O(n^2 2^n)$ |
| DP-283 | Hats | hats × mask | $O(H\, 2^P P)$ |
| DP-284 | Exam seating | row masks | $O(R\, 4^C)$ |
| DP-285 | Steiner tree | split + relax | $O(3^k n + \ldots)$ |
| DP-286 | Chromatic number | min over independent sets | $O(3^n)$ |
| DP-287 | Perfect matchings | partner of min | $O(2^n n)$ |
| DP-288 | No equal adjacent digits | digit DP + last | $O(D \cdot 10^2)$ |
| DP-289 | Divisible by $m$ | $r' = (10r + d) \bmod m$ | $O(D\,m\,10)$ |
| DP-290 | Digit-sum total | (count, sum) pairs | $O(D \cdot 10)$ |
| DP-291 | Coupon collector | $n H_n$ | $O(n)$ |
| DP-292 | Gambler's ruin | $i/N$ or geometric | $O(1)$ |
| DP-293 | Rolls to reach $n$ | $1 + \frac16 \sum E$ | $O(n)$ |
| DP-294 | Best-of series | $pP(a-1,b) + qP(a,b-1)$ | $O(ab)$ |
| DP-295 | Stone game III | negamax over $k \le 3$ | $O(n)$ |
| DP-296 | Can I win | mask game | $O(2^M M)$ |
| DP-297 | Kayles | mex of XORs | $O(n^2)$ |
| DP-298 | Attendance records | 6-state automaton | $O(n)$ |
| DP-299 | Music playlists | new / replay | $O(LN)$ |
