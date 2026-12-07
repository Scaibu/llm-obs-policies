# Algebra and Analysis

> Analysis turns the pseudocode into a cost equation. Algebra tells you which operations can be split, reordered, retried, or windowed. That is what decides whether a design can be parallel, streaming, or incremental at all.

---

## 1. Asymptotic notation

### 1.1 Definitions

| Notation | Definition | Reads as |
|---|---|---|
| $f = O(g)$ | $\exists c > 0, n_0 : \forall n \ge n_0,\ f(n) \le c\,g(n)$ | upper bound |
| $f = \Omega(g)$ | $\exists c > 0, n_0 : \forall n \ge n_0,\ f(n) \ge c\,g(n)$ | lower bound |
| $f = \Theta(g)$ | $f = O(g) \wedge f = \Omega(g)$ | tight bound |
| $f = o(g)$ | $\forall c > 0\ \exists n_0 : \forall n \ge n_0,\ f(n) < c\,g(n)$ | strictly smaller |
| $f = \omega(g)$ | $g = o(f)$ | strictly larger |

### 1.2 The limit test

$$L = \lim_{n \to \infty} \frac{f(n)}{g(n)}$$

| $L$ | Conclusion |
|---|---|
| $0$ | $f = o(g)$, hence $f = O(g)$ |
| $0 < L < \infty$ | $f = \Theta(g)$ |
| $\infty$ | $f = \omega(g)$, hence $f = \Omega(g)$ |

### 1.3 Growth hierarchy

$$1 \prec \lg^* n \prec \lg\lg n \prec \lg n \prec (\lg n)^k \prec n^{\varepsilon} \prec n \prec n \lg n \prec n^2 \prec n^3 \prec 2^n \prec 3^n \prec n! \prec n^n$$

### 1.4 Rules

| Rule | Equation |
|---|---|
| Sum | $O(f) + O(g) = O(\max(f, g))$ |
| Product | $O(f)\cdot O(g) = O(fg)$ |
| Constants | $O(cf) = O(f)$ |
| Log base | $\log_a n = \Theta(\log_b n)$ (bases differ by a constant factor) |
| Polynomial | $\sum_{i=0}^{d} a_i n^i = \Theta(n^d)$ for $a_d > 0$ |

---

## 2. Logarithms and exponents

| Identity | Equation |
|---|---|
| Product | $\log(ab) = \log a + \log b$ |
| Quotient | $\log(a/b) = \log a - \log b$ |
| Power | $\log(a^k) = k \log a$ |
| Change of base | $\log_b a = \frac{\ln a}{\ln b}$ |
| Swap | $a^{\log_b c} = c^{\log_b a}$ |
| Inverse | $b^{\log_b a} = a$ |
| Factorial | $\lg n! = \Theta(n \lg n)$ |
| Iterated log | $\lg^* n = \min\{k : \lg^{(k)} n \le 1\}$ |

**Halvings to reach 1:** $\lceil \lg n \rceil$. This is the depth of binary search, balanced trees, and divide-and-conquer recursion.

---

## 3. Line-cost analysis (the CLRS cost table)

### 3.1 Equation

$$T(n) = \sum_{\text{line } i} c_i \cdot t_i$$

- $c_i$ is the constant cost of line $i$;
- $t_i$ is the number of times line $i$ executes (which may depend on the input).

### 3.2 Template table

| Line | Statement | Cost | Times (best) | Times (worst) |
|---|---|---|---|---|
| 1 | | $c_1$ | | |
| … | | | | |
| | **Total** | | $T_{\text{best}}(n)$ | $T_{\text{worst}}(n)$ |

### 3.3 Rules for the "times" column

| Construct | Times |
|---|---|
| Statement before the loops | 1 |
| `for i = a to b` header | $b - a + 2$ (the final test fails) |
| Loop body | $b - a + 1$ |
| Nested loop with dependent bound, $j = 1..i$, $i = 1..n$ | $\sum_{i=1}^{n} i = \frac{n(n+1)}{2}$ |
| `while` loop | Variant bound $V_0$ ([The 10-Phase Planning Method](../01-foundations/01-planning-method.md) §7.1) |
| Data-dependent branch | Introduce a symbol ($k$, $t_j$) and bound it |

### 3.4 Worked example: MERGE-INTERVALS

| Line | Statement | Cost | Times |
|---|---|---|---|
| 1 | if $n = 0$ | $c_1$ | 1 |
| 3 | sort $A$ | $\Theta(n\lg n)$ | 1 |
| 4–5 | init $L$, $cur$ | $c_4$ | 1 |
| 6 | for $i \leftarrow 2$ to $n$ | $c_6$ | $n$ |
| 7 | if overlap | $c_7$ | $n - 1$ |
| 8 | extend | $c_8$ | $k$ |
| 9–10 | append, replace | $c_9$ | $n - 1 - k$ |
| 11–12 | final append, return | $c_{11}$ | 1 |

$$T(n) = \Theta(n \lg n) + c_6 n + c_7(n-1) + c_8 k + c_9(n-1-k) + O(1) = \Theta(n\lg n)$$

The result is independent of $k$, because $0 \le k \le n - 1$.

---

## 4. Summations

### 4.1 Closed forms

| Sum | Closed form | Order | Arises from |
|---|---|---|---|
| $\sum_{i=1}^{n} 1$ | $n$ | $\Theta(n)$ | Single loop |
| $\sum_{i=1}^{n} i$ | $\frac{n(n+1)}{2}$ | $\Theta(n^2)$ | Triangular nested loop |
| $\sum_{i=1}^{n} i^2$ | $\frac{n(n+1)(2n+1)}{6}$ | $\Theta(n^3)$ | Triple triangular loop |
| $\sum_{i=1}^{n} i^3$ | $\left(\frac{n(n+1)}{2}\right)^2$ | $\Theta(n^4)$ | |
| $\sum_{i=1}^{n} i^k$ | — | $\Theta(n^{k+1})$ | General polynomial |
| $\sum_{i=0}^{k} x^i$ | $\frac{x^{k+1} - 1}{x - 1}$ | $\Theta(x^k)$ for $x > 1$ | Geometric growth |
| $\sum_{i=0}^{k} 2^i$ | $2^{k+1} - 1$ | $\Theta(2^k)$ | Doubling arrays, tree levels |
| $\sum_{i=0}^{\infty} x^i$ | $\frac{1}{1 - x}$ for $\lvert x\rvert < 1$ | $\Theta(1)$ | Halving work per level |
| $\sum_{i=0}^{\infty} i x^i$ | $\frac{x}{(1-x)^2}$ for $\lvert x\rvert < 1$ | $\Theta(1)$ | Heap construction |
| $\sum_{i=0}^{k} i\, 2^i$ | $(k-1)2^{k+1} + 2$ | $\Theta(k 2^k)$ | |
| $\sum_{i=1}^{n} \frac{1}{i}$ | $H_n = \ln n + \gamma + O(1/n)$ | $\Theta(\lg n)$ | Randomised analyses |
| $\sum_{i=1}^{n} \lg i$ | $\lg n!$ | $\Theta(n \lg n)$ | Sorting bound, heap inserts |
| $\sum_{i=1}^{\lg n} \frac{n}{2^i}$ | $< n$ | $\Theta(n)$ | Shrinking recursion |

($\gamma \approx 0.5772$ is the Euler–Mascheroni constant.)

### 4.2 Integral bounds (for sums without a closed form)

For monotonically increasing $f$:

$$\int_{a-1}^{b} f(x)\,dx \;\le\; \sum_{i=a}^{b} f(i) \;\le\; \int_{a}^{b+1} f(x)\,dx$$

For decreasing $f$, the inequalities reverse.

### 4.3 Worked example: heap construction is linear

At height $h$ there are at most $\lceil n / 2^{h+1}\rceil$ nodes, and each costs $O(h)$ to sift down:

$$\sum_{h=0}^{\lg n} \frac{n}{2^{h+1}}\, O(h) = O\!\left(n \sum_{h=0}^{\infty} \frac{h}{2^h}\right) = O(n \cdot 2) = O(n)$$

---

## 5. Recurrences

### 5.1 Master theorem

$$T(n) = a\,T(n/b) + f(n), \qquad a \ge 1,\ b > 1, \qquad \text{critical exponent } c^* = \log_b a$$

| Case | Condition | Result |
|---|---|---|
| 1 (leaves dominate) | $f(n) = O(n^{c^* - \varepsilon})$ for some $\varepsilon > 0$ | $T(n) = \Theta(n^{c^*})$ |
| 2 (balanced) | $f(n) = \Theta(n^{c^*} \lg^k n)$, $k \ge 0$ | $T(n) = \Theta(n^{c^*} \lg^{k+1} n)$ |
| 3 (root dominates) | $f(n) = \Omega(n^{c^* + \varepsilon})$ and $a f(n/b) \le \delta f(n)$ for some $\delta < 1$ | $T(n) = \Theta(f(n))$ |

### 5.2 Recursion-tree equation

$$T(n) = \sum_{j=0}^{\log_b n - 1} a^j f\!\left(\frac{n}{b^j}\right) + \Theta\!\left(n^{\log_b a}\right)$$

(cost per level × number of levels, plus the leaves).

### 5.3 Akra–Bazzi (unequal splits)

$$T(x) = g(x) + \sum_{i=1}^{k} a_i T(b_i x), \qquad \text{find } p \text{ with } \sum_i a_i b_i^{\,p} = 1$$

$$T(x) = \Theta\!\left(x^p\left(1 + \int_1^x \frac{g(u)}{u^{p+1}}\,du\right)\right)$$

### 5.4 Linear recurrences (characteristic equation)

For $T(n) = c_1 T(n-1) + \cdots + c_k T(n-k)$, solve $r^k = c_1 r^{k-1} + \cdots + c_k$. With distinct roots $r_i$:

$$T(n) = \sum_i \alpha_i r_i^{\,n}$$

**Example (Fibonacci):** $r^2 = r + 1$ gives $\varphi = \frac{1+\sqrt5}{2}$, so $F_n = \frac{\varphi^n - \psi^n}{\sqrt 5} = \Theta(\varphi^n) \approx \Theta(1.618^n)$.

### 5.5 Recurrence reference table

| Recurrence | Solution | Algorithm |
|---|---|---|
| $T(n) = T(n/2) + O(1)$ | $\Theta(\lg n)$ | Binary search |
| $T(n) = T(n/2) + O(n)$ | $\Theta(n)$ | Prune-and-search |
| $T(n) = 2T(n/2) + O(1)$ | $\Theta(n)$ | Tree traversal |
| $T(n) = 2T(n/2) + O(n)$ | $\Theta(n \lg n)$ | Mergesort |
| $T(n) = 2T(n/2) + O(n \lg n)$ | $\Theta(n \lg^2 n)$ | Naive closest pair |
| $T(n) = 3T(n/2) + O(n)$ | $\Theta(n^{\lg 3}) \approx n^{1.585}$ | Karatsuba |
| $T(n) = 7T(n/2) + O(n^2)$ | $\Theta(n^{\lg 7}) \approx n^{2.807}$ | Strassen |
| $T(n) = T(n/5) + T(7n/10) + O(n)$ | $\Theta(n)$ | Median of medians |
| $T(n) = T(n/3) + T(2n/3) + O(n)$ | $\Theta(n \lg n)$ | Unbalanced split |
| $T(n) = T(n-1) + O(1)$ | $\Theta(n)$ | Linear recursion |
| $T(n) = T(n-1) + O(n)$ | $\Theta(n^2)$ | Worst-case quicksort, selection sort |
| $T(n) = 2T(n-1) + O(1)$ | $\Theta(2^n)$ | Towers of Hanoi, naive subsets |
| $T(n) = T(n-1) + T(n-2) + O(1)$ | $\Theta(\varphi^n)$ | Naive Fibonacci |
| $T(n) = n\,T(n-1) + O(1)$ | $\Theta(n!)$ | Naive permutations |
| $T(n) = T(\sqrt n) + O(1)$ | $\Theta(\lg\lg n)$ | van Emde Boas |
| $T(n) = n - 1 + \frac{2}{n}\sum_{k=0}^{n-1} T(k)$ | $2n\ln n \approx 1.386\,n\lg n$ | Average quicksort |

---

## 6. Amortised analysis

### 6.1 Three methods

| Method | Equation | Use when |
|---|---|---|
| Aggregate | amortised $= \frac{1}{m}\sum_{i=1}^{m} c_i$ | Total cost is easy to bound |
| Accounting | Charge $\hat c_i$; require credit $\sum_{i=1}^{k}(\hat c_i - c_i) \ge 0$ for all $k$ | Specific operations "pre-pay" for later ones |
| Potential | $\hat c_i = c_i + \Phi(D_i) - \Phi(D_{i-1})$, with $\Phi(D_i) \ge \Phi(D_0)$ | General data structures |

**Potential telescoping:**

$$\sum_{i=1}^{m} \hat c_i = \sum_{i=1}^{m} c_i + \Phi(D_m) - \Phi(D_0) \;\ge\; \sum_{i=1}^{m} c_i$$

### 6.2 Dynamic array (doubling)

| Quantity | Equation |
|---|---|
| Copy cost over $n$ appends | $\sum_{j=0}^{\lfloor \lg n\rfloor} 2^j < 2n$ |
| Total cost | $< n + 2n = 3n$ |
| Potential | $\Phi = 2\cdot\text{num} - \text{size}$ |
| Amortised per append | $\hat c = 3 = O(1)$ |
| Growth factor $g$ | Copy total $< \frac{g}{g-1} n$; for $g = 1.5$, $< 3n$ |
| Shrink policy | Halve when the array is $\frac{1}{4}$ full (not $\frac{1}{2}$, which thrashes) |

### 6.3 Amortised costs of common structures

| Structure / operation | Amortised cost |
|---|---|
| Dynamic array append | $O(1)$ |
| Binary counter increment | $O(1)$ (total bit flips $< 2n$) |
| Two-stack queue | $O(1)$ |
| Union–find (rank + path compression) | $O(\alpha(n))$ |
| Splay tree access | $O(\lg n)$ |
| Fibonacci heap decrease-key | $O(1)$ |

---

## 7. Algebraic structures

### 7.1 The hierarchy

| Structure | Laws |
|---|---|
| Magma | closed binary operation $\cdot$ |
| Semigroup | + associativity |
| Monoid | + identity $e$ |
| Group | + inverses $a^{-1}$ |
| Abelian group | + commutativity |
| Semilattice | associative + commutative + idempotent |
| Lattice | two semilattice operations (meet $\wedge$, join $\vee$) with absorption |
| Semiring | $(\oplus, \otimes)$: $\oplus$ commutative monoid, $\otimes$ monoid, $\otimes$ distributes over $\oplus$, $0$ annihilates |
| Ring | semiring + additive inverses |
| Field | ring + multiplicative inverses for all non-zero elements |

### 7.2 Property → capability table

| Property | Law | Enables |
|---|---|---|
| Associative | $(a \cdot b)\cdot c = a \cdot (b \cdot c)$ | Split anywhere: parallel reduce, tree aggregation, partial pre-aggregation, prefix sums |
| Identity | $e \cdot a = a \cdot e = a$ | Empty partitions; initial accumulator |
| Commutative | $a \cdot b = b \cdot a$ | Order-independent combining (out-of-order and shuffled inputs) |
| Idempotent | $a \cdot a = a$ | Duplicate-safe: retries, at-least-once delivery, gossip |
| Inverse | $a \cdot a^{-1} = e$ | Subtract the outgoing element: $O(1)$ sliding windows, undo |
| Distributive | $a \otimes (b \oplus c) = (a \otimes b) \oplus (a \otimes c)$ | Factoring computations; dynamic programming over semirings |

**Homomorphism:** $h(a \cdot b) = h(a) \star h(b)$. If the quantity you need is a homomorphic image of a monoid, you can compute it on parts and combine. This is the algebraic basis of MapReduce combiners and mergeable sketches.

### 7.3 Aggregation classification table

| Class | Definition | Examples | Partial state |
|---|---|---|---|
| **Distributive** | $F(X \cup Y) = G(F(X), F(Y))$ | count, sum, min, max | The value itself |
| **Algebraic** | Computable from a fixed-size tuple of distributive aggregates | avg, variance, std-dev, top-k (approximate) | $(n, \sum x, \sum x^2)$, … |
| **Holistic** | No fixed-size partial state | median, exact quantiles, mode, exact distinct count | Full data, or a sketch (approximate) |

| Aggregation | Structure | Idempotent | Invertible | Consequence |
|---|---|---|---|---|
| sum, count | Abelian group | No | Yes | Parallel; $O(1)$ sliding window; **not** retry-safe |
| min, max | Semilattice | Yes | No | Retry-safe; sliding window needs a monotonic deque or two stacks |
| set union | Semilattice | Yes | No | Retry-safe; CRDT merge |
| average | Not a monoid | — | — | Carry $(\sum x, n)$ and divide at the end |
| variance | Algebraic | No | Yes (via sums) | Carry $(n, \bar x, M_2)$ |
| HyperLogLog | Semilattice (register-wise max) | Yes | No | Mergeable, retry-safe distinct count |
| Count-Min | Commutative monoid (cell-wise +) | No | Yes | Mergeable; retries inflate counts |
| median | Holistic | — | — | Needs exact data or a quantile sketch |

### 7.4 Mergeable variance (Chan et al.)

Partial state $(n, \bar x, M_2)$ with $M_2 = \sum (x_i - \bar x)^2$. To merge parts $a$ and $b$:

$$n = n_a + n_b, \qquad \delta = \bar x_b - \bar x_a$$

$$\bar x = \bar x_a + \delta\,\frac{n_b}{n}, \qquad M_2 = M_{2,a} + M_{2,b} + \delta^2\,\frac{n_a n_b}{n}$$

$$s^2 = \frac{M_2}{n - 1} \;\; \text{(sample variance)}$$

**Why not $\sum x^2 - n\bar x^2$:** it subtracts two large, nearly equal numbers, which causes catastrophic cancellation in floating point.

### 7.5 Sliding-window aggregation

| Operation's algebra | Technique | Cost per slide |
|---|---|---|
| Group (invertible) | Add incoming, subtract outgoing | $O(1)$ |
| Semilattice (min/max) | Monotonic deque | $O(1)$ amortised |
| Any monoid | Two-stack queue (front stack stores suffix aggregates) | $O(1)$ amortised |
| Any monoid, arbitrary ranges | Segment tree | $O(\lg w)$ |
| Holistic | Sketch or order-statistic tree | $O(\lg w)$ or approximate |

---

## 8. Semirings: one algorithm, many problems

Matrix "multiplication" over a semiring $(\oplus, \otimes)$:

$$(A \otimes B)_{ij} = \bigoplus_{k} A_{ik} \otimes B_{kj}$$

The closure $A^* = I \oplus A \oplus A^2 \oplus \cdots$ answers a path problem, computed by the Floyd–Warshall pattern:

$$d_{ij} \leftarrow d_{ij} \oplus (d_{ik} \otimes d_{kj})$$

| Semiring $(\oplus, \otimes, \bar 0, \bar 1)$ | Path problem solved |
|---|---|
| $(\min, +, \infty, 0)$ | Shortest paths |
| $(\max, +, -\infty, 0)$ | Longest paths (DAG) / critical path |
| $(\vee, \wedge, 0, 1)$ | Reachability (transitive closure) |
| $(\max, \min, -\infty, \infty)$ | Widest / bottleneck path |
| $(+, \times, 0, 1)$ | Number of paths (DAG) |
| $(\max, \times, 0, 1)$ | Most reliable path (probabilities) |

**Planning rule:** if your DP recurrence has the shape "combine over choices ($\oplus$) of extend-by-one-step ($\otimes$)", identify the semiring. Known algorithms and their proofs then transfer directly.

---

## 9. Linear algebra for recurrences

A linear recurrence of order $k$ becomes a matrix power:

$$\begin{pmatrix} F_{n+1} \\ F_n \end{pmatrix} = \begin{pmatrix} 1 & 1 \\ 1 & 0 \end{pmatrix}^{n} \begin{pmatrix} 1 \\ 0 \end{pmatrix}$$

| Method | Cost for the $n$-th term (order $k$) |
|---|---|
| Iterate the recurrence | $O(nk)$ |
| Matrix power by repeated squaring | $O(k^3 \lg n)$ |
| Generalises to | Counting walks of length $n$ ($A^n$), linear DP transitions, Markov chains ($\pi_n = \pi_0 P^n$) |

---

## 10. Analysis review checklist

| Check | Equation / question |
|---|---|
| Cost table filled | $T(n) = \sum c_i t_i$ with every $t_i$ bounded |
| Summations closed | Each nested-loop sum reduced to a closed form or $\Theta$ |
| Recurrence solved | Master / Akra–Bazzi / recursion tree applied, with the case stated |
| Amortisation justified | Potential $\Phi \ge \Phi_0$ shown |
| Aggregation classified | Distributive / algebraic / holistic; idempotent? invertible? |
| Merge formula numerically stable | No subtraction of large near-equal sums |
| Semiring recognised | Reuse an existing algorithm if the recurrence has $\oplus/\otimes$ shape |
