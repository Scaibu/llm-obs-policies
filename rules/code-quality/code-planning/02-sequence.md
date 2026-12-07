# Dynamic Programming — Sequence (1D) DP

> **Conventions.** §0.x and Theorem 0.x refer to [Foundations and theorems](01-foundations-and-theorems.md). Every `DP-` and `OPT-` ID is listed in [Master tables](16-master-tables.md). Core entries (IDs below 200) use the proof style of §0.13; extended entries (IDs 200 and up) use the numbered (P)/(B)/(R) equation format of §0.14.

## Core recurrences (DP-01 … DP-17)

The state is a prefix (or suffix) of a sequence. The last decision concerns the element at position $i$.

### DP-01 Climbing stairs / Fibonacci

- **Problem:** count the ways to climb $n$ steps taking 1 or 2 steps at a time.
- **State:** $f(i)$ = number of ways to reach step $i$.
- **Recurrence:**
$$f(i) = f(i-1) + f(i-2)$$
- **Meaning of each term:** the last move was either a 1-step (from step $i-1$) or a 2-step (from $i-2$). These cases are disjoint and cover everything, so the counts add.
- **Base / order / answer:** $f(0) = 1$ (one way to stand still), $f(1) = 1$; $i$ ascending; answer $f(n)$.
- **O(1) update:** $(a, b) \leftarrow (b,\ a + b)$.
- **Cost:** $O(n)$ time, $O(1)$ space; $O(\lg n)$ with matrix powers (OPT-07).

**Proof.** Let $\mathrm{Sol}(i)$ be the set of sequences over $\{1,2\}$ that sum to $i$. For $i \ge 2$, partition $\mathrm{Sol}(i)$ by the last term:

- sequences ending in $1$ biject with $\mathrm{Sol}(i-1)$ (delete the last term);
- sequences ending in $2$ biject with $\mathrm{Sol}(i-2)$.

The parts are disjoint and cover $\mathrm{Sol}(i)$, so Theorem 0.2 with $(+,\times)$ and $c = 1$ gives $f(i) = f(i-1) + f(i-2)$.

**Base cases:** $\mathrm{Sol}(0) = \{\varepsilon\}$ and $\mathrm{Sol}(1) = \{(1)\}$.

**Matrix form:** by induction, $\begin{pmatrix} f(i) \\ f(i-1)\end{pmatrix} = \begin{pmatrix}1&1\\1&0\end{pmatrix}^{i-1}\begin{pmatrix}1\\1\end{pmatrix}$, which gives the $O(\lg n)$ method (OPT-07). $\blacksquare$

### DP-02 Steps from an arbitrary set $S$

- **Recurrence:**
$$f(i) = \sum_{s \in S,\ s \le i} f(i - s), \qquad f(0) = 1$$
- **Meaning:** sum over the size of the last step.
- **Cost:** $O(n \lvert S\rvert)$.
- **Note:** this counts **ordered** sequences. It's the same equation as DP-14b.

**Proof.** Partition the sequences over $S$ summing to $i$ by their last term $s$. For each $s \le i$, deleting the last term is a bijection onto the sequences summing to $i - s$. The parts for distinct $s$ are disjoint, so by Theorem 0.2, $f(i) = \sum_{s} f(i - s)$. $\blacksquare$

### DP-03 Minimum-cost climbing

- **State:** $c(i)$ = cheapest cost to stand on step $i$, where stepping onto $i$ costs $\mathrm{cost}[i]$.
- **Recurrence:**
$$c(i) = \mathrm{cost}[i] + \min\big(c(i-1),\ c(i-2)\big)$$
- **Meaning:** pay for step $i$, then arrive from the cheaper of the two possible previous steps.
- **Base:** $c(0) = \mathrm{cost}[0]$, $c(1) = \mathrm{cost}[1]$.
- **Answer:** $\min(c(n-1), c(n-2))$ if the top is beyond the last step.

**Proof.** A path to step $i$ is a sequence of visited steps ending at $i$. Its cost is the sum of $\mathrm{cost}[\cdot]$ over the visited steps. Partition the paths by their second-to-last step, which is $i-1$ or $i-2$.

- Removing $i$ is a bijection onto the paths to that step (D2).
- The cost changes by exactly $\mathrm{cost}[i]$ (D3).

Theorem 0.2 with $(\min, +)$ gives $c(i) = \mathrm{cost}[i] + \min(c(i-1), c(i-2))$. $\blacksquare$

### DP-04 House robber (take or skip with a conflict)

- **Problem:** choose non-adjacent elements to maximise their sum.
- **State:** $R(i)$ = best total using houses $1..i$.
- **Recurrence:**
$$R(i) = \max\big(R(i-1),\ R(i-2) + a_i\big)$$
- **Meaning of each term:**
  - $R(i-1)$: house $i$ is **skipped**, so houses $1..i-1$ are unconstrained.
  - $R(i-2) + a_i$: house $i$ is **taken**, so house $i-1$ must be skipped, leaving houses $1..i-2$.
- **Base:** $R(0) = 0$, $R(1) = \max(0, a_1)$.
- **O(1) update:** $(p_2, p_1) \leftarrow (p_1,\ \max(p_1, p_2 + a_i))$.
- **Pitfall:** the circular version (DP-05) breaks the base case.

**Proof.** Let $\mathcal I_i$ be the family of independent subsets of $\{1..i\}$ (no two consecutive elements), with value $\sum_{k \in S} a_k$. Partition $\mathcal I_i$ by whether $i \in S$.

- **$i \notin S$:** $S \in \mathcal I_{i-1}$, and conversely every $S \in \mathcal I_{i-1}$ is in $\mathcal I_i$. This is a bijection with value change $0$.
- **$i \in S$:** independence forces $i - 1 \notin S$, so $S \setminus \{i\} \in \mathcal I_{i-2}$. Conversely, for any $S' \in \mathcal I_{i-2}$, the set $S' \cup \{i\}$ is independent, because $i$'s only lower neighbour $i-1 \notin S'$. This is a bijection with value change $+a_i$.

Theorem 0.2 with $(\max, +)$ gives the recurrence. $R(1) = \max(0, a_1)$ because $\emptyset \in \mathcal I_1$. $\blacksquare$

### DP-05 House robber, circular

- **Equation:**
$$\text{ans} = \max\big(\mathrm{Rob}(a_1..a_{n-1}),\ \mathrm{Rob}(a_2..a_n)\big) \quad (n \ge 2)$$
- **Why:** houses $1$ and $n$ are adjacent, so at least one of them is skipped. Each case is a linear problem.

**Proof.** On the cycle $1 - 2 - \cdots - n - 1$ (for $n \ge 3$), a set $S$ is independent iff it's independent on the path $1..n$ and doesn't contain both $1$ and $n$. Hence every independent set of the cycle has $n \notin S$ or $1 \notin S$.

- If $n \notin S$, then $S$ is an independent set of the path $1..n-1$. Its only cycle edge outside that path, $(n-1, n)$ or $(n, 1)$, involves $n$.
- If $1 \notin S$, symmetrically, $S$ is an independent set of the path $2..n$.

Conversely, every independent set of either path is independent on the cycle, because it misses one endpoint of the edge $(n,1)$.

So the cycle's family is the (overlapping) union of the two path families. $\max$ is idempotent, so the overlap is harmless (Theorem 0.2, idempotent case), and the answer is the larger of the two path optima. $\blacksquare$

### DP-06 Maximum subarray (Kadane)

- **State:** $e(i)$ = best sum of a subarray **ending exactly at** $i$ (the strengthening; see [Phase 6 in Depth: Deriving Code from the Invariant](../01-foundations/04-invariant-to-code.md) §7.4).
- **Recurrence:**
$$e(i) = \max\big(a_i,\ e(i-1) + a_i\big), \qquad \text{ans} = \max_i e(i)$$
- **Meaning:** a subarray ending at $i$ either starts at $i$ (giving $a_i$) or extends the best subarray ending at $i-1$.
- **Base:** $e(1) = a_1$.
- **Update:** $e \leftarrow \max(a_i, e + a_i)$; $m \leftarrow \max(m, e)$.
- **Cost:** $O(n)$ / $O(1)$.
- **Pitfall:** initialising $m = 0$ gives the wrong answer on all-negative input if subarrays must be non-empty.

**Proof.** Let $\mathcal E_i = \{[p, i] : 1 \le p \le i\}$ be the subarrays ending at $i$, with value $S(p, i)$. Then $\mathcal E_i = \{[i,i]\} \uplus \{[p,i] : p \le i-1\}$, and the map $[p,i] \mapsto [p, i-1]$ is a bijection from the second part onto $\mathcal E_{i-1}$ with $S(p,i) = S(p,i-1) + a_i$. By Theorem 0.2 with $(\max, +)$:

$$e(i) = \max\Big(a_i,\ \max_{p \le i-1} \big(S(p,i-1) + a_i\big)\Big) = \max\big(a_i,\ e(i-1) + a_i\big).$$

The last step uses $\max_p (x_p + c) = (\max_p x_p) + c$. Every non-empty subarray ends at exactly one index $i$, so the global optimum is $\max_i e(i)$. $\blacksquare$

### DP-07 Maximum product subarray

- **State:** $\mathrm{hi}(i)$ / $\mathrm{lo}(i)$ = the largest / smallest product of a subarray ending at $i$.
- **Recurrence:**
$$\mathrm{hi}(i) = \max\big(a_i,\ a_i \cdot \mathrm{hi}(i-1),\ a_i \cdot \mathrm{lo}(i-1)\big)$$
$$\mathrm{lo}(i) = \min\big(a_i,\ a_i \cdot \mathrm{hi}(i-1),\ a_i \cdot \mathrm{lo}(i-1)\big)$$
- **Why both are needed:** a negative $a_i$ turns the smallest product into the largest. This is a state strengthening forced by the sign.
- **Update:** compute both from the **old** pair (keep temporaries).

**Proof.** Let $X_{i-1} = \{P(p, i-1) : p \le i-1\}$ be the set of products of subarrays ending at $i-1$, so $\mathrm{hi}(i-1) = \max X_{i-1}$ and $\mathrm{lo}(i-1) = \min X_{i-1}$. The products of subarrays ending at $i$ are $\{a_i\} \cup a_i X_{i-1}$.

Multiplication by a constant $a_i$ is monotone non-decreasing if $a_i \ge 0$ and non-increasing if $a_i < 0$. So

$$\max(a_i X_{i-1}) = \begin{cases} a_i\, \mathrm{hi}(i-1) & a_i \ge 0 \\ a_i\, \mathrm{lo}(i-1) & a_i < 0 \end{cases} = \max\big(a_i\, \mathrm{hi}(i-1),\ a_i\, \mathrm{lo}(i-1)\big).$$

The last equality holds because, in each case, the other product is $\le$ the chosen one. The case for $\min$ is symmetric. Including the singleton $\{a_i\}$ gives both recurrences. $\blacksquare$

### DP-08 Longest increasing subsequence, $O(n^2)$

- **State:** $L(i)$ = length of the longest strictly increasing subsequence **ending at** $i$.
- **Recurrence:**
$$L(i) = 1 + \max\big(\{L(j) : j < i,\ a_j < a_i\} \cup \{0\}\big)$$
- **Meaning:** choose the previous element $j$ of the subsequence (or none).
- **Answer:** $\max_i L(i)$.
- **Counting variant:** $C(i) = \sum_{j < i,\ a_j < a_i,\ L(j) = L(i) - 1} C(j)$ (with $C(i) = 1$ if $L(i) = 1$) gives the number of LIS.

**Proof.** Let $\mathcal L_i$ be the set of strictly increasing subsequences (index sets) whose largest index is $i$. Partition it:

- the singleton $\{i\}$;
- the sequences whose second-largest index is $j$, for each $j < i$ with $a_j < a_i$.

Deleting $i$ maps the part for $j$ bijectively onto $\mathcal L_j$. The inverse appends $i$, which keeps the sequence increasing because its last value $a_j < a_i$. Length changes by $+1$. Theorem 0.2 with $(\max, +)$ gives $L(i) = 1 + \max(\{0\} \cup \{L(j)\})$.

**Counting variant:** restricted to maximum length, the same partition is disjoint, so the $(+,\times)$ version counts the longest sequences exactly. $\blacksquare$

### DP-09 Longest increasing subsequence, $O(n \lg n)$ (patience sorting)

- **State:** $\mathrm{tails}[k]$ = the **smallest** possible last value of an increasing subsequence of length $k+1$.
- **Invariant:** $\mathrm{tails}$ is strictly increasing.
- **Update for each $x$:**
$$k = \min\{k : \mathrm{tails}[k] \ge x\} \;(\text{lower bound});\qquad \mathrm{tails}[k] \leftarrow x \;\text{(append if } k = \text{length)}$$
- **Why:** replacing a tail with a smaller value never hurts future extensions, and appending means $x$ extends the longest subsequence found so far.
- **Answer:** $\mathrm{length}(\mathrm{tails})$.
- **Non-decreasing variant:** use the upper bound ($\mathrm{tails}[k] > x$).
- **Pitfall:** $\mathrm{tails}$ is **not** itself a valid subsequence. To reconstruct one, store predecessor indices.

**Proof.** Define $\tau_t[\ell]$ as the minimum last value over the strictly increasing subsequences of length $\ell + 1$ in $a_1..a_t$ (undefined if there are none). We show by induction on $t$ that after processing $a_t$:

1. $\mathrm{tails} = \tau_t$, and
2. $\mathrm{tails}$ is strictly increasing.

**Monotonicity of $\tau$.** A subsequence of length $\ell+2$ ending at value $v$ contains a subsequence of length $\ell+1$ ending at a value $< v$. So $\tau[\ell] < \tau[\ell+1]$.

**Step.** Let $x = a_{t+1}$, and let $k = \min\{\ell : \tau_t[\ell] \ge x\}$ (or $k = $ length if there's no such $\ell$).

- *Length $k+1$:* if $k \ge 1$, then $\tau_t[k-1] < x$, so some length-$k$ subsequence can be extended by $x$. (For $k = 0$, $x$ alone has length 1.) Hence a length-$(k+1)$ subsequence ends at $x$, and since $x \le \tau_t[k]$, the new minimum is $\tau_{t+1}[k] = x$.
- *Longer lengths $\ell > k$:* extending to length $\ell + 1$ with $x$ needs $\tau_t[\ell - 1] < x$. But $\tau_t[\ell-1] \ge \tau_t[k] \ge x$, so this is impossible, and $\tau$ is unchanged.
- *Shorter lengths $\ell < k$:* $\tau_t[\ell] < x$ already, so a new subsequence ending at $x$ can't lower the minimum, and $\tau$ is unchanged.

So the single assignment $\mathrm{tails}[k] \leftarrow x$ is exactly the update. Strictness is preserved because $\tau_t[k-1] < x \le \tau_t[k] < \tau_t[k+1]$.

The LIS length is the largest $\ell + 1$ with $\tau[\ell]$ defined, which is the array's length. $\blacksquare$

### DP-10 Decode ways

- **Problem:** count the decodings of a digit string, with $1 \to A, \dots, 26 \to Z$.
- **State:** $d(i)$ = number of decodings of $s_1..s_i$.
- **Recurrence:**
$$d(i) = [s_i \ne 0]\cdot d(i-1) \;+\; [10 \le \overline{s_{i-1}s_i} \le 26]\cdot d(i-2)$$
- **Meaning:** the last letter used either one digit or two digits. The Iverson brackets switch off invalid choices.
- **Base:** $d(0) = 1$, and $d(1) = [s_1 \ne 0]$.

**Proof.** A decoding of $s_1..s_i$ is a sequence of tokens of length 1 or 2, each a valid code ($1..9$ for one digit, $10..26$ for two). Partition the decodings by the length of the last token.

- A last token of length 1 is valid iff $s_i \ne 0$, and the rest is a decoding of $s_1..s_{i-1}$.
- A last token of length 2 is valid iff $10 \le \overline{s_{i-1}s_i} \le 26$, and the rest is a decoding of $s_1..s_{i-2}$.

Each part is in bijection with the corresponding shorter set when the token is valid, and is empty otherwise. That's what the Iverson factors express. Theorem 0.2 gives the recurrence. $\blacksquare$

### DP-11 Word break

- **State:** $w(i)$ = can $s_1..s_i$ be split into dictionary words?
- **Recurrence:**
$$w(i) = \bigvee_{j = \max(0, i - L)}^{i-1} \big(w(j) \wedge s_{j+1..i} \in \mathcal{D}\big)$$
- **Meaning:** the last word is $s_{j+1..i}$; $L$ is the maximum word length, which bounds $j$.
- **Base:** $w(0) = $ true.
- **Cost:** $O(nL)$ substring checks (with hashing or a trie).
- **Counting variant:** replace $\vee/\wedge$ with $+/\times$ (§0.2).

**Proof.** A segmentation of $s_1..s_i$ is a sequence of dictionary words whose concatenation is $s_1..s_i$. It exists iff, for some $j$, the last word is $s_{j+1..i} \in \mathcal D$ and $s_1..s_j$ has a segmentation. Only $j \ge i - L$ is possible, since no word is longer than $L$.

This is Theorem 0.2 with $(\vee, \wedge)$. The parts for different $j$ may overlap only in the trivial sense that a string can have several segmentations, which is harmless because $\vee$ is idempotent. $\blacksquare$

### DP-12 Minimum jumps

- **State:** $J(i)$ = fewest jumps to reach index $i$, where $a_j$ is the maximum jump length from $j$.
- **Recurrence:**
$$J(i) = 1 + \min\{J(j) : j < i,\ j + a_j \ge i\}, \qquad J(1) = 0$$
- **Cost:** $O(n^2)$. The BFS-layer greedy (the furthest reach of each layer) is $O(n)$ and computes the same values.

**Proof.** A jump path to $i$ is a sequence $1 = j_0 < j_1 < \cdots < j_r = i$ with $j_{t+1} - j_t \le a_{j_t}$; its cost is $r$. Partition the paths by their predecessor $j = j_{r-1}$. Removing the last jump is a bijection onto the paths to $j$, restricted to those $j$ with $j + a_j \ge i$, and it reduces the cost by 1.

Theorem 0.2 with $(\min, +)$ gives the recurrence, with $J(1) = 0$ for the empty path. $\blacksquare$

### DP-13 Coin change: minimum coins

- **State:** $M(v)$ = fewest coins summing to $v$.
- **Recurrence:**
$$M(v) = 1 + \min_{c \in \mathcal{C},\ c \le v} M(v - c), \qquad M(0) = 0, \quad M(v) = \infty \text{ if no option}$$
- **Meaning:** the last coin is $c$.
- **Cost:** $O(V \lvert\mathcal{C}\rvert)$.
- **Pitfall:** greedy-by-largest is wrong for general coin sets (e.g. $\{1, 3, 4\}$, $v = 6$: greedy gives $4+1+1$, while the optimum is $3+3$).

**Proof.** For $v > 0$, let $\mathcal M(v)$ be the set of non-empty multisets of coins summing to $v$, with value = number of coins.

**Every multiset is reached:** a multiset $X \in \mathcal M(v)$ contains some coin $c$, and $X - \{c\} \in \mathcal M(v - c) \cup \{\emptyset \text{ if } v = c\}$ has one coin fewer. So $\mathrm{OPT}(v) \ge 1 + \min_c M(v - c)$.

**Every option is achievable:** adding a coin $c$ to an optimal multiset for $v - c$ gives a multiset for $v$ with $1 + M(v - c)$ coins. So $\mathrm{OPT}(v) \le 1 + \min_c M(v - c)$.

This is the idempotent case of Theorem 0.2, since the "which coin is removed" parts overlap.

**Greedy counterexample:** with coins $\{1, 3, 4\}$ and $v = 6$, greedy uses $4, 1, 1$ (3 coins), while $3 + 3$ uses 2. So no exchange argument can hold for general coin sets. $\blacksquare$

### DP-14a Coin change: number of combinations

- **State:** $W_j(v)$ = number of multisets using coin types $1..j$ that sum to $v$.
- **Recurrence:**
$$W_j(v) = W_{j-1}(v) + W_j(v - c_j)$$
- **Meaning:**
  - $W_{j-1}(v)$: no coin of type $j$ is used.
  - $W_j(v - c_j)$: at least one is used. Remove one, and more of type $j$ are still allowed (so the same row $j$).
- **1D update:** for each coin $c$ (outer loop), for $v = c \to V$ **ascending**: $W[v] \mathrel{+}= W[v - c]$.
- **Base:** $W[0] = 1$.

**Proof.** See Theorem 0.6.

**Explicit partition:** the multisets over coin types $1..j$ summing to $v$ split, by the multiplicity $m_j$ of type $j$, into $m_j = 0$ (exactly the multisets over types $1..j-1$) and $m_j \ge 1$. Removing one copy of type $j$ maps the second part bijectively onto the multisets over types $1..j$ summing to $v - c_j$. The parts are disjoint and the maps are bijections, as counting requires. $\blacksquare$

### DP-14b Coin change: number of ordered sequences

- **Recurrence:**
$$P(v) = \sum_{c \le v} P(v - c), \qquad P(0) = 1$$
- **Update:** for $v$ (outer loop), for each $c$ (inner loop).
- **Worked difference:** with coins $\{1, 2\}$ and $v = 3$, DP-14a gives 2 ($\{1,1,1\}$, $\{1,2\}$) and DP-14b gives 3 ($111$, $12$, $21$).

**Proof.** See Theorem 0.6. Partition the sequences by their last element. Deleting it is a bijection onto the sequences summing to $v - c$. The parts are disjoint because a sequence has exactly one last element. $\blacksquare$

### DP-15 Rod cutting

- **State:** $R(n)$ = best revenue for a rod of length $n$, with price $p_k$ for a piece of length $k$.
- **Recurrence:**
$$R(n) = \max_{1 \le k \le n} \big(p_k + R(n - k)\big), \qquad R(0) = 0$$
- **Meaning:** the first piece cut has length $k$; the rest is the same problem.
- **Cost:** $O(n^2)$. It's an unbounded knapsack (DP-31) with weight = value index.

**Proof.** A cutting of a rod of length $n$ is a composition $n = k_1 + \cdots + k_r$ with revenue $\sum p_{k_t}$. Partition the compositions by their first part $k = k_1$. Deleting it is a bijection onto the compositions of $n - k$, and the revenue changes by $p_k$. Theorem 0.2 with $(\max, +)$ applies, and $R(0) = 0$ for the empty composition. $\blacksquare$

### DP-16 Weighted interval scheduling

- **Setup:** sort the intervals by finish time $f_1 \le \cdots \le f_n$. Let $p(j) = \max\{i < j : f_i \le s_j\}$ (0 if none) be the last interval compatible with $j$; find it by binary search.
- **State:** $\mathrm{OPT}(j)$ = best total value using intervals $1..j$.
- **Recurrence:**
$$\mathrm{OPT}(j) = \max\big(\mathrm{OPT}(j-1),\ v_j + \mathrm{OPT}(p(j))\big)$$
- **Meaning:** either interval $j$ is excluded, or it's included, and then everything overlapping it is excluded; the remaining compatible set is exactly $1..p(j)$.
- **Cost:** $O(n \lg n)$.
- **Pitfall:** $f_i \le s_j$ vs $f_i < s_j$ is the closed/half-open decision from the decision log.

**Proof.** Sort the intervals by finish time. Let $\mathcal C_j$ be the families of pairwise-compatible intervals from $1..j$.

**Lemma.** For $i < j$, interval $i$ is compatible with $j$ iff $f_i \le s_j$. Consequently, $\{i < j : i \text{ compatible with } j\} = \{1, \dots, p(j)\}$.

*Proof of the lemma.* Two intervals are compatible iff one finishes before the other starts: $f_i \le s_j$ or $f_j \le s_i$. If $f_j \le s_i$, then $f_j \le s_i \le f_i \le f_j$, so all four are equal. That's a degenerate zero-length case, already covered by $f_i \le s_j$. Since $f$ is sorted, $\{i : f_i \le s_j\}$ is a prefix of the index order, and $p(j)$ is its last element. $\square$

**Main proof.** Partition $\mathcal C_j$ by whether $j \in S$.

- If $j \notin S$, then $S \in \mathcal C_{j-1}$.
- If $j \in S$, every other member of $S$ is compatible with $j$, so by the lemma $S \setminus \{j\} \in \mathcal C_{p(j)}$. Conversely, adding $j$ to any member of $\mathcal C_{p(j)}$ keeps it compatible.

These are bijections, with value changes $0$ and $v_j$. Theorem 0.2 completes the proof. $\blacksquare$

### DP-17 Maximum sum with no $k$ consecutive picks (window constraint)

- **State:** $F(i)$ = best sum of picks from $1..i$, where any $k$ consecutive positions contain at least one skip, and position $i$ is skipped.
- **Recurrence:**
$$F(i) = \max_{i-k \le j \le i-1} \Big(F(j) + \sum_{t=j+1}^{i-1} a_t\Big)$$
- **Meaning:** $j$ is the previous skipped position. Everything strictly between $j$ and $i$ is picked; there are at most $k-1$ such positions.
- **Base / answer:** $F(0) = 0$ (a virtual skip before position 1); answer $F(n+1)$ (a virtual skip after position $n$).
- **Fast version:** write the sum with prefix sums, $F(j) - P[j]$, plus $P[i-1]$. Then $\max_j (F(j) - P[j])$ over a sliding window of size $k$ is a monotonic-deque query (OPT-03), giving $O(n)$.

**Proof.** A feasible pick set corresponds uniquely to its skip positions $0 = j_0 < j_1 < \cdots < j_r = n+1$ (including the two virtual skips), with consecutive gaps $j_{t+1} - j_t \le k$, since there are at most $k-1$ picks in between. The value is $\sum$ of the picked $a$'s.

Partition the configurations ending with a skip at $i$ by the previous skip $j \in [i-k, i-1]$. Deleting the skip at $i$ is a bijection onto the configurations ending with a skip at $j$. The value changes by the picks in between, $\sum_{t=j+1}^{i-1} a_t$. Theorem 0.2 with $(\max, +)$ gives the recurrence.

**Fast version:** rewrite the term as $\big(F(j) - P[j]\big) + P[i-1]$. The second part doesn't depend on $j$, so it factors out of the max, and OPT-03 applies to the first part. $\blacksquare$

## Extended recurrences with equational proofs (DP-200 … DP-219)

### DP-200 Longest alternating (zig-zag) subsequence

**Definition.** Let $\mathcal U_i$ ($\mathcal D_i$) be the alternating subsequences whose last index is $i$ and whose last step goes up (down); singletons belong to both. Let $U(i) = \max_{\sigma \in \mathcal U_i} \lvert\sigma\rvert$ and $D(i) = \max_{\sigma \in \mathcal D_i} \lvert\sigma\rvert$.

**Recurrence.**
$$U(i) = 1 + \max\big(\{0\} \cup \{D(j) : j < i,\ a_j < a_i\}\big), \qquad D(i) = 1 + \max\big(\{0\} \cup \{U(j) : j < i,\ a_j > a_i\}\big)$$

**Answer:** $\max_i \max(U(i), D(i))$. **Cost:** $O(n^2)$.

**Proof.**
$$\begin{aligned}
&\text{(P)}\quad \mathcal U_i = \{(i)\} \;\cup \bigcup_{j < i,\ a_j < a_i} \{\sigma \cdot i : \sigma \in \mathcal D_j\} \\
&\text{(B)}\quad \sigma \cdot i \mapsto \sigma \text{ is injective}, \qquad \lvert \sigma \cdot i \rvert = \lvert\sigma\rvert + 1 \\
&\text{(R)}\quad U(i) = \max\Big(1,\ \max_{j} \max_{\sigma \in \mathcal D_j} (\lvert\sigma\rvert + 1)\Big) = 1 + \max\big(0,\ \max_j D(j)\big)
\end{aligned}$$
(P) holds because an up-step into $i$ must follow a down-step or a singleton, and removing $i$ leaves a member of $\mathcal D_j$. The case for $D$ is symmetric. $\blacksquare$

### DP-201 Maximum-sum increasing subsequence

**Definition.** $\mathcal L_i$ = strictly increasing subsequences ending at $i$; $S(i) = \max_{\sigma \in \mathcal L_i} \sum_{t \in \sigma} a_t$.

**Recurrence.**
$$S(i) = a_i + \max\big(\{0\} \cup \{S(j) : j < i,\ a_j < a_i\}\big)$$

**Answer:** $\max_i S(i)$.

**Proof.**
$$\begin{aligned}
&\text{(P)}\quad \mathcal L_i = \{(i)\} \uplus \biguplus_{j < i,\ a_j < a_i} \{\sigma \cdot i : \sigma \in \mathcal L_j\} \quad \text{(partition by the second-to-last index)} \\
&\text{(B)}\quad \mathrm{val}(\sigma \cdot i) = \mathrm{val}(\sigma) + a_i \\
&\text{(R)}\quad S(i) = \max\Big(a_i,\ \max_j \big(S(j) + a_i\big)\Big) = a_i + \max\big(0,\ \max_j S(j)\big)
\end{aligned}$$
The last step uses $\max_x (x + c) = c + \max_x x$. $\blacksquare$

### DP-202 Longest bitonic subsequence

**Definition.** A bitonic subsequence strictly increases and then strictly decreases. Let $I(i)$ be the LIS ending at $i$ (DP-08), and $R(i)$ the longest strictly decreasing subsequence starting at $i$.

**Recurrence.**
$$B = \max_i \big(I(i) + R(i) - 1\big)$$
$$R(i) = 1 + \max\big(\{0\} \cup \{R(j) : j > i,\ a_j < a_i\}\big)$$

**Proof.**
$$\begin{aligned}
&\text{(P)}\quad \mathcal B = \biguplus_i \mathcal B_i, \qquad \mathcal B_i = \{\beta : \text{peak of } \beta \text{ is at index } i\} \\
&\text{(B)}\quad \mathcal B_i \to \mathcal L_i \times \mathcal R_i,\ \ \beta \mapsto (\beta_{\le i},\ \beta_{\ge i}) \text{ is a bijection}, \qquad \lvert\beta\rvert = \lvert\beta_{\le i}\rvert + \lvert\beta_{\ge i}\rvert - 1 \\
&\text{(R)}\quad \max_{\beta \in \mathcal B_i} \lvert\beta\rvert = \max_{\lambda \in \mathcal L_i} \lvert\lambda\rvert + \max_{\rho \in \mathcal R_i} \lvert\rho\rvert - 1 = I(i) + R(i) - 1
\end{aligned}$$
The peak (the unique maximum, by strictness) is unique, which gives (P). Concatenating at $i$ is always valid because the indices of $\lambda$ are $\le i \le$ the indices of $\rho$, which gives (B). In (R), the maximum over a product of independent factors splits into a sum of maxima. $\blacksquare$

### DP-203 Longest arithmetic subsequence

**Definition.** $L(i, d)$ = longest subsequence ending at $i$ with all consecutive differences equal to $d$; a singleton has length 1.

**Recurrence.**
$$L(i, d) = 1 + \max\big(\{0\} \cup \{L(j, d) : j < i,\ a_i - a_j = d\}\big)$$

**Answer:** $\max_{i,d} L(i,d)$. Only the $d$ values in $\{a_i - a_j : j < i\}$ need storing, so there are $O(n^2)$ states (hash map per $i$).

**Proof.**
$$\begin{aligned}
&\text{(P)}\quad \mathcal A_{i,d} = \{(i)\} \uplus \biguplus_{j < i,\ a_i - a_j = d} \{\sigma \cdot i : \sigma \in \mathcal A_{j,d}\} \\
&\text{(B)}\quad \text{if } \sigma \text{ ends at } j \text{ with difference } d \text{ (or is a singleton), then } \sigma \cdot i \text{ has difference } d \iff a_i - a_j = d; \qquad \lvert\sigma \cdot i\rvert = \lvert\sigma\rvert + 1 \\
&\text{(R)}\quad \text{Theorem 0.2 with } (\max, +).
\end{aligned}$$
$\blacksquare$

### DP-204 Longest Fibonacci-like subsequence

**Definition.** $F(j,k)$ ($j < k$) = longest subsequence $x_1, \dots, x_r$ with $x_{t+2} = x_t + x_{t+1}$ whose last two elements are at indices $j$ and $k$. Every pair counts, with length 2.

**Recurrence.**
$$F(j,k) = \max\big(2,\ \max\{F(i,j) + 1 : i < j,\ a_i = a_k - a_j\}\big)$$

**Answer:** $\max F$ if it's $\ge 3$, else $0$. **Cost:** $O(n^2)$ with a value → index map.

**Proof.**
$$\begin{aligned}
&\text{(P)}\quad \text{a Fibonacci-like sequence of length } r \ge 3 \text{ ending at } (j, k) \text{ has third-to-last element } x_{r-2} = x_r - x_{r-1} = a_k - a_j \\
&\text{(B)}\quad \text{removing the last element maps it to a sequence ending at } (i, j) \text{ with } a_i = a_k - a_j; \ \text{length} - 1 \\
&\text{(R)}\quad F(j,k) = \max\big(2,\ 1 + \max_i F(i,j)\big)
\end{aligned}$$
$\blacksquare$

### DP-205 Russian-doll envelopes (2D LIS)

**Claim.** Sort the envelopes by width ascending, breaking ties by height **descending**. Then the longest chain (strictly increasing in both width and height) equals the LIS (strict) of the height sequence.

**Proof.**
$$\begin{aligned}
&(1)\quad \text{Chain} \Rightarrow \text{increasing subsequence: a chain } e_1 \prec \cdots \prec e_r \text{ has } w_1 < \cdots < w_r, \text{ so it appears in sorted order,} \\
&\qquad \text{and its heights } h_1 < \cdots < h_r \text{ form a strictly increasing subsequence.} \\
&(2)\quad \text{Increasing subsequence} \Rightarrow \text{chain: if } h_{i_1} < \cdots < h_{i_r} \text{ in sorted order, then } w_{i_1} \le \cdots \le w_{i_r}. \\
&\qquad \text{Equal widths are sorted by decreasing height, so } w_{i_t} = w_{i_{t+1}} \text{ would force } h_{i_t} \ge h_{i_{t+1}}, \\
&\qquad \text{contradicting } h_{i_t} < h_{i_{t+1}}. \text{ Hence the widths are strict too.} \\
&(3)\quad \text{(1) and (2) give a length-preserving correspondence, so the maxima are equal.}
\end{aligned}$$
**Cost:** $O(n \lg n)$ with DP-09. $\blacksquare$

### DP-206 Maximum circular subarray sum

**Recurrence.**
$$\text{ans} = \begin{cases} \max_i a_i & \text{if all } a_i < 0 \\ \max\big(K_{\max},\ T - K_{\min}\big) & \text{otherwise} \end{cases}$$
where $T = \sum a_i$, $K_{\max}$ is the Kadane maximum (DP-06), and $K_{\min}$ is the Kadane minimum (the same recurrence with $\min$).

**Proof.**
$$\begin{aligned}
&\text{(P)}\quad \text{a circular subarray is non-wrapping } [p,q] \text{ or wrapping } [p,n] \cup [1,q] \text{ with } q < p - 1 \\
&\text{(B)}\quad \text{wrapping } \leftrightarrow \text{ its complement } [q+1, p-1], \text{ a non-empty middle segment}; \qquad \mathrm{val} = T - S(q+1, p-1) \\
&\text{(R)}\quad \max_{\text{wrap}} \mathrm{val} = T - \min_{\text{middle}} S \;\ge\; T - K_{\min} \\
&\text{Gap check}\quad K_{\min} \text{ may pick the whole array (a middle segment that isn't allowed), giving } T - T = 0. \\
&\qquad \text{If some } a_i \ge 0, \text{ then } K_{\max} \ge 0, \text{ so this spurious } 0 \text{ never exceeds the true answer.} \\
&\qquad \text{If all } a_i < 0, \text{ the spurious } 0 \text{ would win wrongly, hence the first case.}
\end{aligned}$$
Any other middle segment $M$ gives a genuine wrap, so the formula is exact. $\blacksquare$

### DP-207 Maximum subarray sum with at most one deletion

**Definition.**

- $k(i)$ = best sum of a subarray ending at $i$ with no deletion.
- $d(i)$ = best sum of a subarray ending at $i$ with exactly one deleted element, leaving at least one element.

**Recurrence.**
$$k(i) = \max(a_i,\ k(i-1) + a_i), \qquad d(i) = \max\big(k(i-1),\ d(i-1) + a_i\big), \qquad d(1) = -\infty$$

**Answer:** $\max_i \max(k(i), d(i))$.

**Proof.**
$$\begin{aligned}
&\text{(P)}\quad \text{a one-deletion subarray } [p, i] \text{ either deletes } a_i \text{ itself, or deletes some } a_t,\ t < i \\
&\text{(B1)}\quad \text{deletes } a_i: \ [p, i] \mapsto [p, i-1] \text{ with no deletion (non-empty, since } p \le i-1); \quad \mathrm{val} = \mathrm{val}([p, i-1]) \\
&\text{(B2)}\quad \text{deletes } a_t,\ t < i: \ [p,i] \mapsto [p, i-1] \text{ with the same deletion}; \quad \mathrm{val} = \mathrm{val}' + a_i \\
&\text{(R)}\quad d(i) = \max\Big(\max_{p \le i-1} S(p, i-1),\ \max(\ldots) + a_i\Big) = \max\big(k(i-1),\ d(i-1) + a_i\big)
\end{aligned}$$
$k$ is DP-06. $\blacksquare$

### DP-208 Longest valid parentheses substring

**Definition.** $L(i)$ = length of the longest balanced substring ending at $i$ ($0$ if none).

**Recurrence.** $L(i) = 0$ if $s_i = \texttt{(}$. Otherwise, with $j = i - L(i-1) - 1$:
$$L(i) = \begin{cases} L(i-2) + 2 & s_{i-1} = \texttt{(} \\ L(i-1) + 2 + L(j - 1) & s_{i-1} = \texttt{)},\ j \ge 1,\ s_j = \texttt{(} \\ 0 & \text{otherwise} \end{cases}$$

**Proof.** Let $V = s_{p..i}$ be the longest balanced string ending at $i$, and let $j^*$ be the position of the `(` matched with $s_i$.
$$\begin{aligned}
&(1)\quad s_{j^*+1..i-1} \text{ is balanced, and } s_{p..j^*-1} \text{ is balanced (either may be empty).} \\
&(2)\quad \textbf{Claim: } s_{j^*+1..i-1} \text{ is the longest balanced string ending at } i-1, \text{ so } j^* = i - L(i-1) - 1. \\
&\qquad \text{Suppose a longer balanced } W \text{ ends at } i-1. \text{ Then } W \text{ contains position } j^*. \\
&\qquad \text{Define depth}(x) = \#\texttt{(} - \#\texttt{)} \text{ in } s_{j^*..x}. \text{ We have depth}(j^*) = 1, \\
&\qquad \text{and depth}(x) \ge 1 \text{ for } j^* \le x \le i-1 \text{ (the inner string is balanced, so its prefix depths are } \ge 0). \\
&\qquad \text{But } W \text{ balanced with } j^* \text{ inside it forces some suffix of } W \text{ starting at } j^* \text{ to have total depth} \le 0. \\
&\qquad \text{Contradiction.} \\
&(3)\quad \text{Maximality of } V \text{ forces } s_{p..j^*-1} \text{ to be the longest balanced string ending at } j^* - 1, \text{ of length } L(j^*-1). \\
&(4)\quad \lvert V\rvert = L(j^*-1) + 2 + L(i-1). \\
&\qquad \text{When } s_{i-1} = \texttt{(}, \text{ we have } L(i-1) = 0 \text{ and } j^* = i - 1, \text{ which is the first case.}
\end{aligned}$$
$\blacksquare$

### DP-209 Delete-and-earn

**Reduction.** Taking value $v$ earns $v$ for each copy and forbids $v \pm 1$. Let $g(v) = v \cdot \#\{t : a_t = v\}$.

**Recurrence.**
$$R(v) = \max\big(R(v-1),\ R(v-2) + g(v)\big)$$

**Proof.**
$$\begin{aligned}
&(1)\quad \text{The chosen values form a set } V \text{ with no two consecutive integers. Once } v \in V, \text{ taking every copy} \\
&\qquad \text{only adds } g(v) \ge 0 \text{ (values are positive). So: payoff} = \sum_{v \in V} g(v). \\
&(2)\quad \text{This is DP-04 on the line } 1, 2, \dots, \max a \text{ with weights } g(v), \text{ whose proof applies verbatim.}
\end{aligned}$$
$\blacksquare$

### DP-210 Partition into blocks of length $\le k$, each scored by max × length

**Recurrence.**
$$f(i) = \max_{1 \le \ell \le \min(k, i)} \Big(f(i - \ell) + \ell \cdot \max_{i - \ell < t \le i} a_t\Big), \qquad f(0) = 0$$

**Cost:** $O(nk)$, computing the block max incrementally as $\ell$ grows.

**Proof.**
$$\begin{aligned}
&\text{(P)}\quad \text{partitions of } 1..i \text{ split by the length } \ell \text{ of the last block} \\
&\text{(B)}\quad \text{removing the last block is a bijection onto partitions of } 1..i-\ell; \quad \mathrm{val} = \mathrm{val}' + \ell \cdot \max(\text{block}) \\
&\text{(R)}\quad \text{Theorem 0.2 with } (\max, +).
\end{aligned}$$
$\blacksquare$

### DP-211 Number of strictly increasing subsequences of length $\ell$

**Recurrence.**
$$C(i, \ell) = [\ell = 1] + \sum_{j < i,\ a_j < a_i} C(j, \ell - 1)$$

**Answer:** $\sum_i C(i, \ell)$. **Cost:** $O(n^2 \ell)$, or $O(n \ell \lg n)$ with a Fenwick tree per length over compressed values.

**Proof.**
$$\begin{aligned}
&\text{(P)}\quad \mathcal C_{i,\ell} = [\ell = 1]\{(i)\} \;\uplus \biguplus_{j < i,\ a_j < a_i} \{\sigma \cdot i : \sigma \in \mathcal C_{j, \ell - 1}\} \\
&\text{(B)}\quad \sigma \cdot i \mapsto \sigma \text{ is a bijection; the parts are disjoint because the second-to-last index is unique} \\
&\text{(R)}\quad \lvert \mathcal C_{i,\ell}\rvert = [\ell = 1] + \sum_j \lvert \mathcal C_{j, \ell - 1}\rvert
\end{aligned}$$
$\blacksquare$

### DP-212 Text justification (minimum total badness)

**Definition.** Words have widths $w_1..w_n$, line width $W$, and a line holding words $j+1..i$ has slack $\beta(j,i) = W - \big(\sum_{t=j+1}^{i} w_t + (i - j - 1)\big)$. Its badness is $\beta^2$ if $\beta \ge 0$, and $\infty$ otherwise.

**Recurrence.**
$$J(i) = \min_{0 \le j < i} \big(J(j) + \mathrm{bad}(j, i)\big), \qquad J(0) = 0$$
For the "last line is free" convention, the answer is $\min_{j : \beta(j, n) \ge 0} J(j)$.

**Proof.**
$$\begin{aligned}
&\text{(P)}\quad \text{line breakings of words } 1..i \text{ split by the start } j+1 \text{ of the last line} \\
&\text{(B)}\quad \text{dropping the last line is a bijection onto breakings of } 1..j; \quad \text{cost} = \text{cost}' + \mathrm{bad}(j, i) \\
&\text{(R)}\quad \text{Theorem 0.2 with } (\min, +).
\end{aligned}$$
Greedy line filling isn't optimal for squared badness, because $\beta^2$ is convex: balancing slack across lines lowers the sum. $\blacksquare$

### DP-213 Segmented least squares

**Definition.** $e(i,j)$ = least-squares error of the best single line through points $i..j$; each segment costs $C$.

**Recurrence.**
$$\mathrm{OPT}(j) = \min_{1 \le i \le j} \big(e(i,j) + C + \mathrm{OPT}(i - 1)\big), \qquad \mathrm{OPT}(0) = 0$$

**Cost:** $O(n^2)$ after precomputing all $e(i,j)$ in $O(n^2)$ with prefix sums of $x$, $y$, $x^2$, $xy$, $y^2$.

**Proof.**
$$\begin{aligned}
&\text{(P)}\quad \text{segmentations of } 1..j \text{ split by the first point } i \text{ of the last segment} \\
&\text{(B)}\quad \text{remove the last segment}; \quad \text{cost} = \text{cost}' + e(i,j) + C \\
&\text{(R)}\quad \text{Theorem 0.2 with } (\min, +).
\end{aligned}$$
$e(i,j)$ is independent of the rest, because each segment is fitted separately. $\blacksquare$

### DP-214 Paint fence (no three consecutive posts the same colour)

**Definition.** $s(i)$ / $d(i)$ = valid colourings of posts $1..i$ in which post $i$ has the **same** / a **different** colour from post $i-1$.

**Recurrence.**
$$s(i) = d(i-1), \qquad d(i) = (k-1)\big(s(i-1) + d(i-1)\big), \qquad s(1) = 0,\ d(1) = k$$

**Answer:** $s(n) + d(n)$.

**Proof.**
$$\begin{aligned}
&\text{(B}_s\text{)}\quad \text{colour}(i) = \text{colour}(i-1) \text{ is valid iff colour}(i-1) \ne \text{colour}(i-2). \\
&\qquad \text{Deleting post } i \text{ is therefore a bijection } \mathcal S_i \to \mathcal D_{i-1}, \text{ so } s(i) = d(i-1). \\
&\text{(B}_d\text{)}\quad \mathcal D_i \cong (\mathcal S_{i-1} \uplus \mathcal D_{i-1}) \times \{k - 1 \text{ colours} \ne \text{colour}(i-1)\}, \text{ and a different colour can never create a triple.} \\
&\text{(R)}\quad \text{the product rule gives } d(i) = (k-1)\big(s(i-1) + d(i-1)\big).
\end{aligned}$$
$\blacksquare$

### DP-215 Minimum swaps to make two sequences strictly increasing

**Definition.** $\kappa(i)$ / $\varsigma(i)$ = minimum number of swaps among positions $1..i$ that make both prefixes strictly increasing, with position $i$ **not swapped** / **swapped**.

**Recurrence.** Let $c_1 \equiv a_{i-1} < a_i \wedge b_{i-1} < b_i$ and $c_2 \equiv a_{i-1} < b_i \wedge b_{i-1} < a_i$. Then
$$\kappa(i) = \min\big(c_1\,?\,\kappa(i-1) : \infty,\ \ c_2\,?\,\varsigma(i-1) : \infty\big)$$
$$\varsigma(i) = 1 + \min\big(c_1\,?\,\varsigma(i-1) : \infty,\ \ c_2\,?\,\kappa(i-1) : \infty\big)$$

**Proof.**
$$\begin{aligned}
&(1)\quad \text{Strict increase is a conjunction of adjacent conditions: } \bigwedge_i \big(x_{i-1} < x_i \wedge y_{i-1} < y_i\big), \\
&\qquad \text{so validity at } i \text{ depends only on the swap states of } i-1 \text{ and } i. \\
&(2)\quad \text{The four (prev, cur) swap combinations need exactly } c_1 \text{ (both or neither swapped) or } c_2 \text{ (exactly one swapped).} \\
&(3)\quad \text{Theorem 0.2 over the previous swap state, with cost } + [\text{cur swapped}].
\end{aligned}$$
$\blacksquare$

### DP-216 Integer break (maximum product of at least two parts)

**Recurrence.**
$$B(n) = \max_{1 \le k < n} k \cdot \max\big(n - k,\ B(n - k)\big), \qquad B(2) = 1$$

**Proof.**
$$\begin{aligned}
&\text{(P)}\quad \text{partitions of } n \text{ into } \ge 2 \text{ parts split by their first part } k \\
&\text{(B)}\quad \text{the rest is a single part } (n-k) \text{ or a partition of } n - k \text{ into } \ge 2 \text{ parts}; \quad \text{product} = k \times \text{rest} \\
&\text{(R)}\quad \max_{\text{rest}} k \cdot \mathrm{prod} = k \cdot \max\big(n - k,\ B(n-k)\big), \text{ using } k > 0 \text{ (multiplication by } k \text{ is monotone)}
\end{aligned}$$
**Closed form (for $n \ge 5$):** use as many 3s as possible. Replacing a part $p \ge 5$ by $(2, p-2)$ gives $2(p - 2) > p$, and $3 \cdot 3 > 2 \cdot 2 \cdot 2$. $\blacksquare$

### DP-217 Perfect squares (fewest squares summing to $n$)

**Recurrence.**
$$Q(n) = 1 + \min_{1 \le j,\ j^2 \le n} Q(n - j^2), \qquad Q(0) = 0$$

**Cost:** $O(n\sqrt n)$. Lagrange's four-square theorem gives $Q(n) \le 4$.

**Proof.** This is DP-13 with the coin set $\{j^2\}$. The same "remove one coin" covering argument applies, with $(\min, +)$ being idempotent. $\blacksquare$

### DP-218 Ugly numbers (only prime factors 2, 3, 5)

**Recurrence.** $u_1 = 1$, and
$$u_{m+1} = \min\big(2u_{p_2},\ 3u_{p_3},\ 5u_{p_5}\big)$$
where $p_f = \min\{p : f \cdot u_p > u_m\}$. Each pointer advances when its candidate is used.

**Proof.**
$$\begin{aligned}
&(1)\quad \text{Every ugly } x > 1 \text{ satisfies } x = f \cdot y \text{ with } y \text{ ugly, } y < x, \text{ for some } f \in \{2,3,5\} \text{ dividing } x. \\
&(2)\quad \text{Hence } u_{m+1} = \min\{f \cdot y : f \in \{2,3,5\},\ y \text{ ugly},\ f \cdot y > u_m\}, \text{ and every such } y \text{ is among } u_1..u_m. \\
&(3)\quad \text{For fixed } f, \text{ the map } p \mapsto f u_p \text{ is increasing, so the smallest } f u_p > u_m \text{ is at } p_f. \\
&\qquad p_f \text{ is non-decreasing in } m, \text{ so the pointers never move back: } O(n) \text{ total.}
\end{aligned}$$
$\blacksquare$

### DP-219 Number of arithmetic slices (length $\ge 3$, contiguous)

**Recurrence.**
$$A(i) = \begin{cases} A(i-1) + 1 & a_i - a_{i-1} = a_{i-1} - a_{i-2} \\ 0 & \text{otherwise} \end{cases}, \qquad \text{total} = \sum_i A(i)$$

**Proof.**
$$\begin{aligned}
&(1)\quad \text{A slice } [p, i] \text{ with } p \le i - 2 \text{ is arithmetic} \iff [p, i-1] \text{ is arithmetic (or } p = i-2\text{), and the last three terms form an AP.} \\
&(2)\quad \text{So the slices ending at } i \text{ are } \{[p, i] : [p, i-1] \text{ a slice ending at } i-1\} \uplus \{[i-2, i]\} \text{ when the AP condition holds,} \\
&\qquad \text{and there are none otherwise. Counting gives } A(i) = A(i-1) + 1. \\
&(3)\quad \text{Each slice has a unique end index, so the total is } \sum_i A(i).
\end{aligned}$$
$\blacksquare$
