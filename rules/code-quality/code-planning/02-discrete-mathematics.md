# Discrete Mathematics for Planning

> Sets write the specification, relations identify the problem family, graphs model structure, number theory governs hashing and partitioning, and probability sizes keys, tables and sketches. Each section ends with the planning decision it drives.

---

## 1. Sets

### 1.1 Operations and cardinalities

| Operation | Notation | Cardinality |
|---|---|---|
| Union | $A \cup B$ | $\lvert A\rvert + \lvert B\rvert - \lvert A \cap B\rvert$ |
| Intersection | $A \cap B$ | $\le \min(\lvert A\rvert, \lvert B\rvert)$ |
| Difference | $A \setminus B$ | $\lvert A\rvert - \lvert A \cap B\rvert$ |
| Symmetric difference | $A \,\triangle\, B$ | $\lvert A\rvert + \lvert B\rvert - 2\lvert A \cap B\rvert$ |
| Cartesian product | $A \times B$ | $\lvert A\rvert \cdot \lvert B\rvert$ |
| Power set | $\mathcal{P}(A)$ | $2^{\lvert A\rvert}$ |
| Set-builder | $\{x \in U \mid P(x)\}$ | — |

### 1.2 Set laws (mirror the Boolean laws of [Logic and Truth Tables](../02-logic-and-decisions/01-logic-and-truth-tables.md))

| Law | Equation |
|---|---|
| De Morgan | $\overline{A \cup B} = \bar A \cap \bar B$; $\overline{A \cap B} = \bar A \cup \bar B$ |
| Distributive | $A \cap (B \cup C) = (A \cap B) \cup (A \cap C)$ |
| Absorption | $A \cup (A \cap B) = A$ |
| Difference | $A \setminus B = A \cap \bar B$ |
| Subset | $A \subseteq B \iff A \cap B = A \iff A \cup B = B$ |

**Correspondence:** $\cup \leftrightarrow \vee$, $\cap \leftrightarrow \wedge$, complement $\leftrightarrow \neg$, $\subseteq \leftrightarrow \Rightarrow$. A specification written with sets can be checked with a truth table, and vice versa.

### 1.3 Specification patterns with sets

| Specification | Set equation |
|---|---|
| Output covers the input | $\bigcup \text{out} = \bigcup \text{in}$ |
| Nothing lost, nothing invented | $\text{out} = \text{in}$ (as multisets for duplicates) |
| Partition of $X$ into blocks $B_i$ | $\bigcup_i B_i = X \;\wedge\; B_i \cap B_j = \emptyset\ (i \ne j) \;\wedge\; B_i \ne \emptyset$ |
| Dedup output | $\text{out} = \{x \mid x \in \text{in}\}$ and $\lvert\text{out}\rvert = \lvert \text{set}(\text{in})\rvert$ |
| Filter | $\text{out} = \{x \in \text{in} \mid P(x)\}$ |

---

## 2. Relations

### 2.1 Properties (relation $R$ on set $X$)

| Property | Definition | Matrix view ($M_{ij} = [x_i R x_j]$) |
|---|---|---|
| Reflexive | $\forall x : x R x$ | Diagonal all 1 |
| Irreflexive | $\forall x : \neg(x R x)$ | Diagonal all 0 |
| Symmetric | $x R y \Rightarrow y R x$ | $M = M^\top$ |
| Antisymmetric | $x R y \wedge y R x \Rightarrow x = y$ | $M_{ij} \wedge M_{ji} \Rightarrow i = j$ |
| Asymmetric | $x R y \Rightarrow \neg(y R x)$ | antisymmetric + irreflexive |
| Transitive | $x R y \wedge y R z \Rightarrow x R z$ | $M^2 \le M$ (Boolean product) |
| Total (connex) | $\forall x, y : x R y \vee y R x$ | $M \vee M^\top = J$ (all ones) |

### 2.2 Relation types → algorithm families

| Type | Properties | Structure | Algorithm family |
|---|---|---|---|
| Equivalence | reflexive, symmetric, transitive | Partition into classes | Hashing, union–find, grouping, dedupe |
| Partial order | reflexive, antisymmetric, transitive | DAG (Hasse diagram) | Topological sort, scheduling, dependency resolution |
| Strict partial order | irreflexive, transitive | DAG | Same as partial order |
| Total order | partial order + total | Chain | Sorting, binary search, merging |
| Strict weak order | irreflexive, transitive, incomparability transitive | Ordered equivalence classes | **Required by comparators** for correct sorting |
| Similarity / overlap | reflexive, symmetric, **not** transitive | Graph | Connected components (transitive closure) |

### 2.3 The transitivity test

$$\text{Is } x R y \wedge y R z \Rightarrow x R z \text{ for all } x, y, z?$$

| Answer | Consequence |
|---|---|
| Yes, and symmetric | Equivalence: group by a canonical key in $O(n)$ expected time |
| Yes, and antisymmetric | Order: sort or topologically sort |
| **No** | You need the transitive closure: graph components, union–find over pairs, or a sweep |

**Worked example:** interval overlap is not transitive. $[1,3]$ overlaps $[2,6]$ and $[2,6]$ overlaps $[5,9]$, but $[1,3]$ doesn't overlap $[5,9]$. So merging intervals computes the connected components of the overlap graph, and the sweep's growing $cur$ is exactly that closure.

### 2.4 Closures

| Closure | Equation | Algorithm | Cost |
|---|---|---|---|
| Reflexive | $R \cup \Delta$ | Add the diagonal | $O(n)$ |
| Symmetric | $R \cup R^{-1}$ | Add reverse edges | $O(\lvert R\rvert)$ |
| Transitive | $R^+ = \bigcup_{k \ge 1} R^k$ | Warshall / BFS from each node | $O(n^3)$ / $O(n(n + m))$ |
| Equivalence closure | $(R \cup R^{-1} \cup \Delta)^+$ | Union–find | $O(m\,\alpha(n))$ |

**Warshall recurrence:**

$$M^{(k)}_{ij} = M^{(k-1)}_{ij} \vee \big(M^{(k-1)}_{ik} \wedge M^{(k-1)}_{kj}\big)$$

### 2.5 Counting relations on an $n$-set

| Kind | Count |
|---|---|
| All relations | $2^{n^2}$ |
| Reflexive | $2^{n(n-1)}$ |
| Symmetric | $2^{n(n+1)/2}$ |
| Antisymmetric | $2^{n}\, 3^{n(n-1)/2}$ |
| Equivalence relations | $B_n$ (Bell number) |
| Total orders | $n!$ |

### 2.6 Strict weak order: the comparator contract

A comparator `less(a,b)` must satisfy:

| Axiom | Equation |
|---|---|
| Irreflexivity | $\neg(a < a)$ |
| Transitivity | $a < b \wedge b < c \Rightarrow a < c$ |
| Transitivity of incomparability | $a \sim b \wedge b \sim c \Rightarrow a \sim c$, where $a \sim b \equiv \neg(a<b) \wedge \neg(b<a)$ |

Violations (for example, `a.x <= b.x` used as `<`, or a fuzzy float tolerance) cause sorts to produce wrong orders or crash, depending on the library.

---

## 3. Partial orders

| Concept | Definition / theorem |
|---|---|
| Chain | Subset where every pair is comparable |
| Antichain | Subset where no pair is comparable |
| Height $h$ | Length of the longest chain, which is the **critical path** |
| Width $w$ | Size of the largest antichain, which is the **maximum parallelism** |
| Dilworth | Minimum number of chains to cover $= w$ |
| Mirsky | Minimum number of antichains to cover $= h$ |
| Topological order exists | $\iff$ the relation's graph is a DAG |
| Number of linear extensions | Between 1 and $n!$ |

**Planning use (scheduling):** with unlimited workers, the makespan is at least $h$; with $p$ workers, it's at least $\max(h, \lceil n/p\rceil)$ for unit-time tasks.

---

## 4. Functions

| Kind | Definition | Count from $A$ ($\lvert A\rvert = m$) to $B$ ($\lvert B\rvert = n$) |
|---|---|---|
| Any function | each $a$ maps to one $b$ | $n^m$ |
| Injective | $f(a) = f(a') \Rightarrow a = a'$ | $n^{\underline{m}}$ (0 if $m > n$) |
| Surjective | $\forall b\, \exists a : f(a) = b$ | $n!\,S(m,n)$ |
| Bijective | injective and surjective | $n!$ if $m = n$, else 0 |

| Planning consequence | Statement |
|---|---|
| Pigeonhole | If $m > n$, no function $A \to B$ is injective: **collisions are certain** |
| Inverses | Only bijections have inverses: an encoding must be bijective to be decodable |
| Composition | $(g \circ f)$ is injective if both are; surjective if both are |

---

## 5. Graphs

### 5.1 Structural equations

| Fact | Equation |
|---|---|
| Handshake lemma | $\sum_{v} \deg(v) = 2\lvert E\rvert$ |
| Max edges (simple, undirected) | $\lvert E\rvert \le \binom{n}{2} = \frac{n(n-1)}{2}$ |
| Max edges (directed, no loops) | $n(n-1)$ |
| Tree | connected and $\lvert E\rvert = n - 1$ (and acyclic) |
| Forest with $c$ components | $\lvert E\rvert = n - c$ |
| Labeled trees (Cayley) | $n^{n-2}$ |
| Planar (Euler) | $V - E + F = 2$; $E \le 3V - 6$ for $V \ge 3$ |
| Bipartite | $\iff$ no odd cycle |
| Walks of length $k$ | $(A^k)_{ij}$ counts walks $i \to j$ |
| Density | $\rho = \frac{\lvert E\rvert}{n(n-1)/2}$ |

### 5.2 Modelling checklist (table)

| Question | Options | Decide |
|---|---|---|
| What are the vertices? | entities, states, positions | |
| What are the edges? | relations, transitions, dependencies | |
| Directed? | yes / no | |
| Weighted? | none / non-negative / may be negative | |
| Cycles possible? | DAG / general | |
| Dense or sparse? | $\lvert E\rvert \approx n^2$ vs $\lvert E\rvert \approx n$ | |

### 5.3 Representation cost

| Representation | Space | Edge query | Iterate neighbours | Use when |
|---|---|---|---|---|
| Adjacency matrix | $\Theta(n^2)$ | $O(1)$ | $\Theta(n)$ | Dense, small $n$ |
| Adjacency list | $\Theta(n + m)$ | $O(\deg)$ | $O(\deg)$ | Sparse (most real graphs) |
| Edge list | $\Theta(m)$ | $O(m)$ | $O(m)$ | Kruskal, streaming |

### 5.4 Question → algorithm → cost table

| Question | Algorithm | Cost | Precondition |
|---|---|---|---|
| Reachable? | BFS / DFS | $O(n + m)$ | — |
| Fewest edges | BFS | $O(n + m)$ | Unweighted |
| Cheapest path | Dijkstra (binary heap) | $O((n + m)\lg n)$ | Weights $\ge 0$ |
| Cheapest path, negative weights | Bellman–Ford | $O(nm)$ | No negative cycle |
| All pairs | Floyd–Warshall | $O(n^3)$ | No negative cycle |
| Dependency order | Topological sort | $O(n + m)$ | DAG |
| Groups | Components / union–find | $O(n + m)$ / $O(m\,\alpha(n))$ | — |
| Cheapest connection | Kruskal / Prim | $O(m \lg m)$ / $O(m \lg n)$ | Undirected |
| Max throughput | Max flow (Edmonds–Karp) | $O(nm^2)$ | Capacities |
| Pairing | Bipartite matching (Hopcroft–Karp) | $O(m\sqrt{n})$ | Bipartite |
| Strongly connected parts | Tarjan / Kosaraju | $O(n + m)$ | Directed |

**Recurrence equations behind them:**

$$\text{Dijkstra/Bellman–Ford relaxation: } d[v] \leftarrow \min(d[v],\, d[u] + w(u,v))$$

$$\text{Floyd–Warshall: } d^{(k)}_{ij} = \min\big(d^{(k-1)}_{ij},\; d^{(k-1)}_{ik} + d^{(k-1)}_{kj}\big)$$

---

## 6. Number theory

| Concept | Equation | Planning use |
|---|---|---|
| Division | $a = qb + r$, $0 \le r < b$ | Partitioning, bucketing |
| Congruence | $a \equiv b \pmod m \iff m \mid (a - b)$ | Hashing, cyclic schedules |
| Modular arithmetic | $(a \pm b) \bmod m$, $(ab) \bmod m$ reduce operands first | Overflow-free counting |
| GCD (Euclid) | $\gcd(a, b) = \gcd(b, a \bmod b)$; $O(\lg \min(a,b))$ steps | Periods, fractions |
| Bézout | $\exists x,y : ax + by = \gcd(a,b)$ | Modular inverse |
| Modular inverse | exists $\iff \gcd(a, m) = 1$ | Division mod $m$ |
| Fermat | $a^{p-1} \equiv 1 \pmod p$ for prime $p \nmid a$; so $a^{-1} \equiv a^{p-2}$ | Fast inverse mod prime |
| LCM | $\mathrm{lcm}(a,b) = \frac{ab}{\gcd(a,b)}$ | When periodic events coincide |
| CRT | System $x \equiv a_i \pmod{m_i}$, pairwise coprime $m_i$, has a unique solution mod $\prod m_i$ | Combining residues |
| Fast exponentiation | $a^n$ in $O(\lg n)$ multiplications | Modular powers, matrix powers |

### 6.1 Rehashing cost (modulo vs. consistent hashing)

Changing the partition count from $n$ to $n + 1$:

| Scheme | Fraction of keys that move |
|---|---|
| $h(k) \bmod n$ | $1 - \frac{1}{n+1} = \frac{n}{n+1}$ (almost all) |
| Consistent hashing | $\approx \frac{1}{n+1}$ (only the new node's share) |

**Derivation (modulo):** a key stays iff $h \bmod n = h \bmod (n+1)$, which holds iff $h \bmod n(n+1) < n$. That's $n$ residues out of $n(n+1)$, a fraction of $\frac{1}{n+1}$.

---

## 7. Discrete probability

### 7.1 Core equations

| Concept | Equation |
|---|---|
| Complement | $P(\bar A) = 1 - P(A)$ |
| Union | $P(A \cup B) = P(A) + P(B) - P(A \cap B)$ |
| Union bound | $P\big(\bigcup A_i\big) \le \sum P(A_i)$ |
| Conditional | $P(A \mid B) = \frac{P(A \cap B)}{P(B)}$ |
| Independence | $P(A \cap B) = P(A)P(B)$ |
| Bayes | $P(A \mid B) = \frac{P(B \mid A) P(A)}{P(B)}$ |
| Total probability | $P(B) = \sum_i P(B \mid A_i) P(A_i)$ |
| Expectation linearity | $E[\sum X_i] = \sum E[X_i]$ (**no independence needed**) |
| Indicator | $E[\mathbb{1}_A] = P(A)$ |
| Variance | $\mathrm{Var}(X) = E[X^2] - E[X]^2$ |
| Variance of a sum (independent) | $\mathrm{Var}(\sum X_i) = \sum \mathrm{Var}(X_i)$ |

### 7.2 Distributions used in planning

| Distribution | Models | Mean | Variance |
|---|---|---|---|
| Bernoulli($p$) | One trial | $p$ | $p(1-p)$ |
| Binomial($n,p$) | Successes in $n$ trials | $np$ | $np(1-p)$ |
| Geometric($p$) | Trials until first success | $1/p$ | $(1-p)/p^2$ |
| Poisson($\lambda$) | Rare events per interval | $\lambda$ | $\lambda$ |
| Uniform$\{1..n\}$ | Hash slot | $\frac{n+1}{2}$ | $\frac{n^2-1}{12}$ |

### 7.3 Tail bounds

| Bound | Equation | Needs |
|---|---|---|
| Markov | $P(X \ge a) \le \frac{E[X]}{a}$ | $X \ge 0$ |
| Chebyshev | $P(\lvert X - \mu\rvert \ge k\sigma) \le \frac{1}{k^2}$ | Finite variance |
| Chernoff (upper) | $P(X \ge (1+\delta)\mu) \le e^{-\delta^2 \mu / 3}$, $0 < \delta \le 1$ | Sum of independent Bernoullis |
| Chernoff (lower) | $P(X \le (1-\delta)\mu) \le e^{-\delta^2 \mu / 2}$ | Same |

---

## 8. Hashing and probabilistic-structure sizing (the "tables" of systems)

### 8.1 Collisions and keys

| Question | Equation |
|---|---|
| $P(\text{any collision})$, $m$ keys in $N$ slots | $\approx 1 - e^{-m(m-1)/(2N)}$ |
| Keys for a 50% collision chance | $m \approx 1.177\sqrt{N}$ |
| Expected colliding pairs | $\binom{m}{2}/N$ |
| Key bits for collision probability $\le \varepsilon$ at $m$ keys | $b \ge \lg\frac{m^2}{2\varepsilon}$ |

| Key width | $N$ | 50% collision at $m \approx$ |
|---|---|---|
| 32 bits | $4.3 \times 10^9$ | 77,000 |
| 64 bits | $1.8 \times 10^{19}$ | $5.1 \times 10^9$ |
| 128 bits | $3.4 \times 10^{38}$ | $2.2 \times 10^{19}$ |

### 8.2 Hash tables

Load factor $\alpha = n/m$.

| Scheme | Unsuccessful search (expected probes) | Successful search |
|---|---|---|
| Separate chaining | $1 + \alpha$ | $1 + \alpha/2$ |
| Open addressing (uniform hashing) | $\le \frac{1}{1-\alpha}$ | $\le \frac{1}{\alpha}\ln\frac{1}{1-\alpha}$ |
| Linear probing | $\approx \frac{1}{2}\left(1 + \frac{1}{(1-\alpha)^2}\right)$ | $\approx \frac{1}{2}\left(1 + \frac{1}{1-\alpha}\right)$ |

| $\alpha$ | Linear probing, unsuccessful | Linear probing, successful |
|---|---|---|
| 0.50 | 2.5 | 1.5 |
| 0.75 | 8.5 | 2.5 |
| 0.90 | 50.5 | 5.5 |

**Planning rule:** keep open-addressing tables at $\alpha \le 0.7$.

### 8.3 Balls into bins (load balancing)

| Quantity | Equation |
|---|---|
| Expected load per bin | $n/m$ |
| Expected empty bins | $m(1 - 1/m)^n \approx m e^{-n/m}$ |
| Max load, $n$ balls in $n$ bins | $\Theta\!\left(\frac{\ln n}{\ln \ln n}\right)$ w.h.p. |
| Max load with two random choices | $\frac{\ln\ln n}{\ln 2} + O(1)$ |
| Coupon collector (hit every bin) | $n H_n \approx n \ln n$ |

### 8.4 Sketches

| Structure | Parameters | Equation |
|---|---|---|
| Bloom filter: false positives | $m$ bits, $n$ items, $k$ hashes | $p \approx \left(1 - e^{-kn/m}\right)^k$ |
| Bloom: optimal $k$ | — | $k^* = \frac{m}{n}\ln 2$ |
| Bloom: bits for target $p$ | — | $m = -\frac{n \ln p}{(\ln 2)^2} \approx 1.44\, n \lg\frac{1}{p}$ |
| Count-Min: dimensions | width $w$, depth $d$ | $w = \lceil e/\varepsilon\rceil$, $d = \lceil \ln(1/\delta)\rceil$ |
| Count-Min: error | — | $\hat f \le f + \varepsilon N$ with probability $\ge 1 - \delta$ |
| HyperLogLog: standard error | $m$ registers | $\approx \frac{1.04}{\sqrt{m}}$ |

| Bloom target $p$ | Bits per item | $k^*$ |
|---|---|---|
| 1% | 9.6 | 7 |
| 0.1% | 14.4 | 10 |
| 0.01% | 19.2 | 13 |

---

## 9. Information

| Quantity | Equation | Use |
|---|---|---|
| Bits to distinguish $N$ outcomes | $\lceil \lg N\rceil$ | ID width, comparison lower bounds |
| Entropy | $H = -\sum p_i \lg p_i$ | Compression, decision-tree bounds |
| Bits to encode a $k$-subset of $[n]$ | $\left\lceil \lg \binom{n}{k}\right\rceil$ | Compact encodings |

---

## 10. Discrete-math review checklist

| Check | Question |
|---|---|
| Spec in set notation | Is the post-condition a set or multiset equation? |
| Relation classified | Reflexive / symmetric / transitive / antisymmetric checked? |
| Transitivity | If not transitive, is the closure computed? |
| Comparator | Does it satisfy the strict-weak-order axioms? |
| Graph model | Vertices, edges, direction, weights, cycles decided? |
| Hash and key sizes | Collision probability $\le$ target at the expected key count? |
| Load factor | $\alpha$ within the scheme's safe range? |
| Repartitioning | Fraction of keys moved when resizing acceptable? |
