# Algorithm Selection and Dynamic-Programming Tables

> Most selection happens in **modelling**: recognising which known problem yours really is. The rest is arithmetic: a budget equation that eliminates candidates, a property check that picks the paradigm, and a weighted decision matrix that breaks ties.

---

## 1. The selection pipeline

| Step | Question | Artifact | Governing equation |
|---|---|---|---|
| 1 | What exactly is the input and output? | Spec ([The 10-Phase Planning Method](../01-foundations/01-planning-method.md)) | $\{Pre\}\,A\,\{Post\}$ |
| 2 | Which known problem is this? | Model statement | Reduction to a catalogued problem |
| 3 | Is it tractable? | Hardness note | $A \le_p B$ |
| 4 | What complexity can we afford? | Budget table | $f(n_{\max}) = B$ |
| 5 | Which paradigm fits the structure? | Paradigm table | Property ⇒ proof obligation |
| 6 | Which candidate wins on secondary criteria? | Decision matrix | $S(a) = \sum_i w_i s_i(a)$ |
| 7 | Is it correct, and is it as fast as claimed? | Proof + analysis + benchmark | Chapters 01, 07 |

---

## 2. The complexity budget

### 2.1 Budget equation

$$B = r \cdot t \qquad (r \approx 10^8 \text{ simple operations per second; } t = \text{time limit in seconds})$$

$$n_{\max} = f^{-1}(B)$$

### 2.2 Budget table ($B = 10^8$)

| $f(n)$ | $n_{\max}$ | Typical algorithms |
|---|---|---|
| $n$ | $10^8$ | Scan, two pointers, counting |
| $n \lg n$ | $\approx 4.5 \times 10^6$ | Sort, heap, balanced tree, divide and conquer |
| $n\sqrt n$ | $\approx 2.2 \times 10^5$ | Square-root decomposition |
| $n^2$ | $10^4$ | Pairwise DP, simple graph algorithms on dense graphs |
| $n^2 \lg n$ | $\approx 3 \times 10^3$ | Pairwise + sort |
| $n^3$ | $\approx 460$ | Floyd–Warshall, interval DP, matrix chain |
| $n^4$ | $100$ | Naive 4-index DP |
| $n^2\, 2^n$ | $\approx 18$ | Held–Karp TSP |
| $n\, 2^n$ | $\approx 22$ | Bitmask DP |
| $2^n$ | $\approx 26$ | Subset enumeration |
| $3^n$ | $\approx 16$ | Submask enumeration |
| $n!$ | $\approx 11$ | Permutation search |

**Planning rule:** read $n$ from the specification, look up the allowed $f(n)$, and discard every candidate above it **before** designing anything.

### 2.3 Memory budget

$$\text{bytes} = \#\text{cells} \times \text{bytes per cell}$$

| Table | Cells | At 8 bytes/cell, $n = 10^4$ |
|---|---|---|
| $n$ | $10^4$ | 80 KB |
| $n^2$ | $10^8$ | 800 MB |
| $n \times W$ (knapsack, $W = 10^5$) | $10^9$ | 8 GB, which forces a rolling array |

---

## 3. Paradigm selection

### 3.1 Property → paradigm → proof obligation

| If the problem has… | Paradigm | Proof obligation | Typical cost equation |
|---|---|---|---|
| A safe local choice | Greedy | Exchange argument or "greedy stays ahead" | Sort + scan: $\Theta(n \lg n)$ |
| Independent subproblems of similar size | Divide and conquer | Recurrence + combine correctness | $T(n) = aT(n/b) + f(n)$ |
| Optimal substructure + overlapping subproblems | Dynamic programming | Recurrence correctness (induction on fill order) | $\#\text{states} \times \text{transition}$ |
| A monotone predicate over an ordered domain | Binary search on the answer | Monotonicity: $P(x) \Rightarrow P(x')$ for $x' \ge x$ | $\lg(\text{range}) \times \text{check}$ |
| Relations, dependencies, flows | Graph algorithm | Correct reduction to the graph problem | [Discrete Mathematics for Planning](../03-mathematics/02-discrete-mathematics.md) §5.4 |
| A search space with prunable branches | Backtracking / branch and bound | Pruning never removes the optimum | Knuth estimate ([Combinatorics: Counting for Planning](../03-mathematics/01-combinatorics.md) §9.2) |
| Expected-case benefit from randomness | Randomised algorithm | Expectation / tail bound | $E[T]$ via linearity |
| Data arriving as a stream with bounded memory | Streaming / sketch | Error bound $(\varepsilon, \delta)$ | Space $f(\varepsilon, \delta)$ |
| NP-hard | Approximation / heuristic / exact exponential / ILP | Approximation ratio or empirical gap | §6 |

### 3.2 Order in which to try paradigms

| Try | Because | Abandon when |
|---|---|---|
| 1. Greedy | Simplest, fastest | The exchange argument fails on a counterexample |
| 2. Divide and conquer | Clean recurrence | Subproblems overlap (wasted work), so switch to DP |
| 3. DP | General for optimal substructure | State space exceeds the budget |
| 4. Graph reduction | Reuses proven algorithms | No natural vertex/edge model |
| 5. Search / approximation | Last resort | — |

**Key signal:** a greedy counterexample is often exactly the case a DP state must distinguish.

---

## 4. Greedy correctness

### 4.1 Exchange-argument template

| Step | Statement |
|---|---|
| 1 | Let $G = (g_1, g_2, \dots)$ be the greedy solution and $O$ an optimal one |
| 2 | Let $i$ be the first index where they differ |
| 3 | Construct $O'$ by swapping $o_i$ for $g_i$ in $O$ |
| 4 | Show $O'$ is feasible and $\mathrm{cost}(O') \le \mathrm{cost}(O)$ |
| 5 | Repeat; this transforms $O$ into $G$ without loss, so $G$ is optimal |

### 4.2 "Greedy stays ahead" template

Define a measure $m_k$ after $k$ steps. Prove by induction that $m_k(G) \ge m_k(O)$ for all $k$, then conclude at the final step.

### 4.3 Matroids: when greedy is guaranteed optimal

A matroid $(E, \mathcal{I})$ satisfies:

| Axiom | Equation |
|---|---|
| Non-empty | $\emptyset \in \mathcal{I}$ |
| Hereditary | $B \in \mathcal{I},\ A \subseteq B \Rightarrow A \in \mathcal{I}$ |
| Exchange | $A, B \in \mathcal{I},\ \lvert A\rvert < \lvert B\rvert \Rightarrow \exists x \in B \setminus A : A \cup \{x\} \in \mathcal{I}$ |

**Rado–Edmonds theorem:** greedy (sort by weight, add if still independent) is optimal for **every** weight function **iff** the structure is a matroid.

| Problem | Matroid? | Greedy optimal? |
|---|---|---|
| Max-weight spanning forest | Graphic matroid | Yes (Kruskal) |
| Choose $k$ heaviest items | Uniform matroid | Yes |
| Unit-time jobs with deadlines | Scheduling matroid | Yes |
| 0/1 knapsack | No (exchange fails) | No, so use DP |
| Interval scheduling (max count) | Not a matroid, but greedy-by-finish-time is provably optimal | Yes, by exchange argument |

---

## 5. Dynamic-programming table design

### 5.1 The DP specification table (fill in before writing the recurrence)

| Field | Content | Equation / rule |
|---|---|---|
| **Cell meaning** | One precise sentence: "$T[i][j]$ = …" | If you can't write it, stop |
| **Dimensions** | Index ranges | $\#\text{states} = \prod_k \lvert \text{range}_k\rvert$ |
| **Recurrence** | How a cell combines others | $T[s] = \bigoplus_{c \in \text{choices}(s)} \big(\text{cost}(c) \otimes T[\text{prev}(s,c)]\big)$ |
| **Base cases** | Cells needing no recurrence | Must cover every dependency chain's end |
| **Fill order** | Order of computing cells | A topological order of the dependency DAG |
| **Answer cell** | Where the result lives | e.g. $T[n][m]$ or $\max_j T[n][j]$ |
| **Reconstruction** | How to recover the solution | Store the argmin/argmax choice table $C[s]$ |
| **Time** | — | $\#\text{states} \times \text{transition cost}$ |
| **Space** | — | $\#\text{states}$, or (rows kept) × (row width) when rolling |

### 5.2 Fill-order rules

| Dependency pattern | Fill order |
|---|---|
| $T[i][j]$ depends on $T[i-1][\cdot]$ and $T[i][j' < j]$ | Row-major: $i$ ascending, $j$ ascending |
| $T[i][j]$ depends on $T[i+1][\cdot]$ | $i$ descending |
| Interval $T[i][j]$ depends on shorter intervals | By length $\ell = j - i$ ascending |
| Subset $T[S]$ depends on $T[S \setminus \{x\}]$ | Increasing popcount, or increasing integer value of the bitmask |
| Tree DP: node depends on its children | Post-order |
| General | Topological order of the dependency DAG (a cycle means the recurrence is ill-defined) |

**Space rolling:** if row $i$ depends only on rows $i-1, \dots, i-k$, keep $k+1$ rows, so space $= O(k \cdot \text{width})$. Rolling destroys reconstruction unless you keep the choice table, or use Hirschberg's divide-and-conquer.

### 5.3 Classic DP reference table

| Problem | Cell meaning | Recurrence | States | Time |
|---|---|---|---|---|
| LCS | $c[i][j]$ = LCS length of $x_{1..i}, y_{1..j}$ | $c[i][j] = \begin{cases} c[i-1][j-1] + 1 & x_i = y_j \\ \max(c[i-1][j], c[i][j-1]) & \text{else} \end{cases}$ | $(m+1)(n+1)$ | $O(mn)$ |
| Edit distance | $D[i][j]$ = edits from $x_{1..i}$ to $y_{1..j}$ | $D[i][j] = \min\{D[i-1][j]+1,\ D[i][j-1]+1,\ D[i-1][j-1] + [x_i \ne y_j]\}$ | $(m+1)(n+1)$ | $O(mn)$ |
| 0/1 knapsack | $K[i][w]$ = best value using items $1..i$, capacity $w$ | $K[i][w] = \max(K[i-1][w],\ K[i-1][w - w_i] + v_i)$ | $(n+1)(W+1)$ | $O(nW)$ (pseudo-polynomial) |
| Coin change (count ways) | $W[v]$ = ways to make $v$ | $W[v] \mathrel{+}= W[v - c]$, iterating over coins in the outer loop | $V + 1$ | $O(mV)$ |
| Coin change (min coins) | $M[v]$ = fewest coins for $v$ | $M[v] = 1 + \min_{c \le v} M[v - c]$ | $V + 1$ | $O(mV)$ |
| LIS | $L[i]$ = longest increasing subsequence ending at $i$ | $L[i] = 1 + \max\{L[j] : j < i,\ a_j < a_i\}$ | $n$ | $O(n^2)$; $O(n \lg n)$ with patience sorting |
| Matrix chain | $m[i][j]$ = min multiplications for $A_i..A_j$ | $m[i][j] = \min_{i \le k < j} m[i][k] + m[k+1][j] + p_{i-1}p_k p_j$ | $n^2/2$ | $O(n^3)$ |
| TSP (Held–Karp) | $C[S][j]$ = cheapest path visiting $S$ ending at $j$ | $C[S][j] = \min_{i \in S \setminus \{j\}} C[S \setminus \{j\}][i] + d_{ij}$ | $n\,2^n$ | $O(n^2 2^n)$ |
| Shortest paths (Bellman–Ford) | $d_k[v]$ = shortest path using $\le k$ edges | $d_k[v] = \min(d_{k-1}[v],\ \min_{(u,v)} d_{k-1}[u] + w_{uv})$ | $nV$ | $O(nm)$ |

### 5.4 Worked DP table: LCS of $X = \text{ABCB}$, $Y = \text{BDCB}$

| | $\varepsilon$ | B | D | C | B |
|---|---|---|---|---|---|
| $\varepsilon$ | 0 | 0 | 0 | 0 | 0 |
| A | 0 | 0 | 0 | 0 | 0 |
| B | 0 | **1** ↖ | 1 ← | 1 ← | **1** ↖ |
| C | 0 | 1 ↑ | 1 ↑ | **2** ↖ | 2 ← |
| B | 0 | **1** ↖ | 1 ↑ | 2 ↑ | **3** ↖ |

Arrows are the choice table: ↖ = match (diagonal + 1), ↑ = from the row above, ← = from the left.

| Planning field | Value |
|---|---|
| Answer | $c[4][4] = 3$ |
| Reconstruction | Follow arrows back from $c[4][4]$: (4,4) ↖ emits B → (3,3) ↖ emits C → (2,2) ← → (2,1) ↖ emits B → stop at row 1. Read in reverse: **BCB** |
| States | $5 \times 5 = 25$ |
| Time / space | $O(mn)$ / $O(mn)$, or $O(\min(m,n))$ for the length only |

---

## 6. Hardness and approximation

### 6.1 Reductions

$$A \le_p B \quad \text{means: a polynomial algorithm for } B \text{ yields one for } A$$

| If you know… | And show… | You conclude… |
|---|---|---|
| $B$ is in P | $A \le_p B$ | $A$ is in P |
| $A$ is NP-hard | $A \le_p B$ | $B$ is NP-hard |

**Direction trap:** to prove *your* problem hard, reduce a **known hard** problem **to** yours, not the other way round.

### 6.2 Approximation ratio

$$\rho = \max_{\text{inputs}} \frac{\mathrm{ALG}}{\mathrm{OPT}} \;\;\text{(minimisation)}, \qquad \rho = \max_{\text{inputs}} \frac{\mathrm{OPT}}{\mathrm{ALG}} \;\;\text{(maximisation)}$$

| Problem | Best known polynomial guarantee | Method |
|---|---|---|
| Vertex cover | $2$ | Maximal matching |
| Set cover | $H_n \approx \ln n$ | Greedy |
| Metric TSP | $1.5$ | Christofides |
| Knapsack | $1 + \varepsilon$ in $O(n^2/\varepsilon)$-type time | FPTAS (value scaling) |
| Max-cut | $\approx 0.878$ | SDP (Goemans–Williamson) |
| Bin packing | $\frac{11}{9}\mathrm{OPT} + \frac{6}{9}$ | First-fit decreasing |

### 6.3 Options when the problem is NP-hard

| Option | When | Cost |
|---|---|---|
| Exact exponential (DP over subsets, branch and bound) | $n$ small (budget table) | $O^*(c^n)$ |
| Parameterised algorithm | Some parameter $k$ is small | $f(k)\cdot n^{O(1)}$ |
| Approximation | A guarantee is needed | $\rho$ |
| ILP / SAT solver | Moderate size, solver-friendly structure | Practically fast, no worst-case guarantee |
| Heuristic / local search | Large size, no guarantee needed | Empirical |
| Special structure | Input is a tree, planar, bounded-width, etc. | Often polynomial |

---

## 7. Lower bounds: when to stop optimising

| Problem | Lower bound | Model |
|---|---|---|
| Sorting | $\Omega(n \lg n)$ | Comparison |
| Search in sorted array | $\Omega(\lg n)$ | Comparison |
| Element distinctness | $\Omega(n \lg n)$ | Algebraic decision tree |
| Any problem that must read the whole input | $\Omega(n)$ | Any |
| Integer sorting, keys $< n^c$ | $O(n)$ possible (radix) | RAM, beyond comparisons |

**Planning rule:** if your algorithm already meets the lower bound for its model, further asymptotic work is wasted. Optimise constants, or change the model (hashing, radix, word-RAM tricks).

---

## 8. The selection decision matrix

### 8.1 Equation

$$S(a) = \sum_{i=1}^{k} w_i\, s_i(a), \qquad \sum_i w_i = 1, \qquad s_i(a) \in [1, 5]$$

### 8.2 Worked example: choosing a sort for a latency-sensitive service

| Criterion | Weight $w_i$ | Quicksort | Mergesort | Heapsort |
|---|---|---|---|---|
| Worst-case time | 0.3 | 2 | 5 | 5 |
| Extra memory | 0.2 | 4 | 2 | 5 |
| Stability | 0.1 | 1 | 5 | 1 |
| Implementation simplicity | 0.2 | 4 | 4 | 3 |
| Cache behaviour | 0.2 | 5 | 3 | 2 |
| **$S(a)$** | 1.0 | **3.3** | **3.8** | **3.6** |

### 8.3 Sensitivity analysis

Recompute after moving weight 0.1 from stability to memory (stability → 0.0, memory → 0.3):

| | Quicksort | Mergesort | Heapsort |
|---|---|---|---|
| $S(a)$ | 3.6 | 3.5 | **4.0** |

The winner flips from mergesort to heapsort. **So the decision really depends on whether stability is a requirement.** Resolve that in the spec's decision log before choosing.

**Flip-point equation:** moving weight $\Delta$ from criterion $j$ to criterion $i$ changes the score gap between $a$ and $b$ by

$$\Delta \big[(s_i(a) - s_i(b)) - (s_j(a) - s_j(b))\big]$$

The ranking flips when this change equals the current gap $S(a) - S(b)$.

### 8.4 Common secondary criteria

| Criterion | Measured as |
|---|---|
| Worst vs. average case | $T_{\text{worst}}$, $E[T]$; is the input adversarial? |
| Memory | Extra space as a function of $n$ |
| Stability | Equal keys keep their input order |
| In-place | $O(1)$ or $O(\lg n)$ extra space |
| Online / streaming | Can process input incrementally |
| Parallelism | Work $W$ and span $D$; speed-up $\le W/D$ |
| Cache behaviour | Sequential vs. random access |
| Numerical stability | Error growth |
| Implementation risk | Lines, edge cases, proof complexity |

**Work–span bound (Brent):**

$$T_p \le \frac{W}{p} + D$$

---

## 9. Selection review checklist

| Check | Equation / question |
|---|---|
| Model named | "This is an instance of …" |
| Hardness known | P / NP-hard; reduction direction correct |
| Budget respected | $f(n_{\max}) \le B$ and memory $\le$ limit |
| Paradigm justified | Proof obligation identified (exchange, recurrence, monotonicity, …) |
| DP spec complete | All 9 fields of the DP specification table filled |
| Lower bound compared | Is the algorithm already optimal in its model? |
| Tie-break documented | Decision matrix + sensitivity analysis |
