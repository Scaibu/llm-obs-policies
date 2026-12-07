# Phase 4 in Depth: Finding the Key Insight, Writing the Lemma, Building the Model

> Phase 4 is where the algorithm is actually *invented*. Everything before it (spec, examples, brute force) prepares the ground, and everything after it (state, invariant, pseudocode) is derivation. This chapter makes the inventive step **procedural**. You don't wait for inspiration: you run a fixed set of questions against the brute force's cost equation until one of them removes a factor.

---

## 0. Inputs and outputs of Phase 4

| Input (from earlier phases) | Output (to later phases) |
|---|---|
| Spec: $\{Pre\}\,A\,\{Post\}$ (Phase 1) | **Problem model**: the problem restated in mathematical objects |
| Example table (Phase 2) | **Key lemma**: hypothesis ⇒ localised claim, with a proof |
| Brute force + its cost equation (Phase 3) | **Algorithm skeleton**: the paradigm + the order of work |
| | **Target cost equation**: $T_{\text{new}}(n)$ checked against the budget |
| | **Insight card** (§7): a one-page record of all of the above |

---

## 1. What a "key insight" is, formally

### 1.1 The redundancy equation

Every brute force has a cost of the form

$$T_{\text{brute}}(n) = \underbrace{N_{\text{units}}}_{\text{things to decide}} \times \underbrace{K_{\text{candidates}}}_{\text{things checked per unit}} \times \underbrace{C_{\text{check}}}_{\text{cost per check}}$$

A key insight is a provable statement that shrinks one of the three factors:

| Factor shrunk | Typical insight | Example |
|---|---|---|
| $K_{\text{candidates}}$: $n \to 1$ | **Localisation**: after imposing structure, only a neighbour can matter | Sorted intervals: compare only with $cur$ |
| $K_{\text{candidates}}$: $n \to \lg n$ | **Monotonicity**: candidates are ordered and a predicate is monotone | Binary search |
| $C_{\text{check}}$: $n \to 1$ | **Precomputation / algebra**: reuse partial results | Prefix sums: $\sum A[i..j] = P[j] - P[i-1]$ |
| $N_{\text{units}}$: exponential → polynomial | **Overlapping subproblems**: many units share answers | DP over states |
| $N_{\text{units}} \cdot K$: $n^2 \to n$ | **Amortisation**: each element enters and leaves a structure once | Two pointers, monotonic stack |

**Planning rule:** write the brute force's cost as a product **before** looking for an insight. The factor you're attacking tells you which family of insights to try.

### 1.2 Insight as quantifier reduction

Brute-force correctness is usually stated with a quantifier over **all** candidates:

$$\text{result}(x) = \bigoplus_{y \in \text{All}(x)} f(x, y)$$

The insight replaces $\text{All}(x)$ with a much smaller set $\text{Rel}(x)$, and the lemma proves the replacement loses nothing:

$$\boxed{\;\forall x : \bigoplus_{y \in \text{All}(x)} f(x,y) = \bigoplus_{y \in \text{Rel}(x)} f(x,y), \qquad \lvert \text{Rel}(x)\rvert \ll \lvert \text{All}(x)\rvert\;}$$

| Problem | $\text{All}(x)$ | $\text{Rel}(x)$ | Lemma that justifies it |
|---|---|---|---|
| Merge intervals | All other intervals | Only $cur$ | Sorted ⇒ a gap ends all future interaction |
| Search in sorted array | All positions | The middle of the bracket | Monotone order ⇒ one comparison discards half |
| Max subarray | All $\binom{n}{2}$ subarrays | Best subarray ending at each $i$ | Optimal substructure on the right endpoint |
| Next greater element | All later elements | Top of a monotonic stack | Elements dominated by a later larger one are never answers |
| Closest pair (2D) | All pairs | ≤ 7 neighbours in the strip | Packing argument |

---

## 2. The discovery procedure

Run these steps in order. Each step either produces a candidate insight or eliminates a family of insights.

| Step | Action | Output |
|---|---|---|
| 1 | Write $T_{\text{brute}} = N \times K \times C$ | The factor to attack |
| 2 | **Instrument the brute force** on the example table: log which candidates actually affect the answer | Empirical $\text{Rel}(x)$ |
| 3 | Run the question bank (§3) against the factor | Candidate structural properties |
| 4 | Match against the pattern table (§4) | Candidate paradigm |
| 5 | State the candidate lemma (§5 template) | Lemma draft |
| 6 | Attack the lemma: counterexample search (§6) | Survives or dies |
| 7 | Prove the lemma | Proof |
| 8 | Derive the skeleton and $T_{\text{new}}$; check $T_{\text{new}}(n_{\max}) \le B$ | Insight card (§7) |

**Step 2 in detail.** For each unit (e.g., each interval), record which other candidates *changed the result*. If, on every example, only one or two candidates ever matter, and they always sit in the same relative position (the previous one, the top of a stack, the middle), you've found $\text{Rel}(x)$ empirically. The lemma just has to explain why.

---

## 3. The question bank

Ask each question of the problem, and write the answer in the "Reveals" column of your own copy of this table. Questions that get a non-trivial answer point to an insight.

### 3.1 Structure questions

| # | Question | Reveals | Insight family |
|---|---|---|---|
| Q1 | **If the input were sorted (by some key), what becomes local?** | An ordering that makes the relation neighbour-only | Sort + sweep, two pointers |
| Q2 | **Is there a predicate that's monotone in some parameter?** $P(x) \Rightarrow P(x')$ for $x' \ge x$ | A searchable answer space | Binary search on the answer |
| Q3 | **What is invariant / conserved?** (sum, parity, count, set of reachable states) | Impossibility proofs, shortcuts | Invariant / potential arguments |
| Q4 | **Can the answer for $n$ be built from the answer for $n - 1$?** | An inductive (incremental) algorithm | Induction-based design |
| Q5 | **If not, what *stronger* statement about $n-1$ would make $n$ easy?** | A strengthened hypothesis, i.e. an extra state variable | DP, Kadane-style state |
| Q6 | **Do subproblems repeat?** Count distinct subproblems vs. calls | Overlap | Memoisation / DP |
| Q7 | **Is there a choice that's always safe?** Test it against the examples | A greedy choice | Greedy + exchange proof |
| Q8 | **Can elements be discarded forever once something happens?** | Domination | Monotonic stack/queue, pruning |
| Q9 | **What does the operation's algebra allow?** (associative? inverse? idempotent?) | Decomposition / subtraction | Prefix sums, segment trees, sketches |
| Q10 | **Is the relation transitive?** | Grouping vs. closure | Hashing / union–find / components |

### 3.2 Transformation questions

| # | Question | Reveals |
|---|---|---|
| Q11 | **Can the objects be turned into events on a line?** (start = +1, end = −1) | A sweep line with a counter |
| Q12 | **Can the problem be drawn as a graph?** What are the vertices and edges? | A known graph algorithm |
| Q13 | **Can the decision version be solved quickly?** ("Is there an answer ≤ $L$?") | Optimise via binary search over $L$ |
| Q14 | **Can I work backwards from the output?** | Reverse processing, reverse DP |
| Q15 | **What's the complement?** Count/solve "not X" instead | Inclusion–exclusion, easier dual |
| Q16 | **Is there a dual problem?** (min-cut ↔ max-flow; cover ↔ packing) | A certificate / bound |
| Q17 | **What if I relax a constraint?** (allow fractions, drop integrality) | A bound, or a greedy that's optimal for the relaxation |

### 3.3 Bound questions

| # | Question | Reveals |
|---|---|---|
| Q18 | **Are the values bounded?** (keys $< U$) | Counting/radix sort, bitsets, $O(n + U)$ |
| Q19 | **Is the answer bounded?** (answer $\le k$ small) | Output-sensitive or parameterised algorithm |
| Q20 | **What is the smallest case I can't solve?** | Where the real difficulty is |
| Q21 | **Does pigeonhole force anything?** | Guaranteed collisions / repetitions |

---

## 4. Pattern table: problem features → insight → paradigm

| Feature you notice | Likely insight | Paradigm | Cost after |
|---|---|---|---|
| Intervals, overlaps, schedules | Sort by start (or end) ⇒ local interaction | Sweep / greedy | $\Theta(n \lg n)$ |
| "Contiguous subarray with property" | Prefix sums or best-ending-here | Prefix + hash, or Kadane | $\Theta(n)$ |
| "Minimise the maximum" / "maximise the minimum" | Feasibility is monotone in the threshold | Binary search on the answer | $O(n \lg R)$ |
| "Next / previous greater/smaller" | Dominated elements never matter | Monotonic stack | $\Theta(n)$ |
| "Window of size $k$" | Each element enters and leaves once | Sliding window / deque | $\Theta(n)$ |
| Pairs summing to a target | Inverse lookup: need $t - x$ | Hash set | $\Theta(n)$ expected |
| Choices with overlapping futures | Optimal substructure + overlap | DP | states × transitions |
| Dependencies / prerequisites | Partial order | Topological sort | $\Theta(n + m)$ |
| Equivalence / "same group" | Transitive + symmetric | Union–find / hashing | $\approx \Theta(m)$ |
| "Count arrangements" | Combinatorial identity | Formula / DP over counts | varies |
| Small $n$ (≤ 20) with subsets | Subset state | Bitmask DP | $O(2^n n)$ |
| Many range queries | Precompute an associative summary | Prefix sums / segment tree | $O(\lg n)$ per query |

---

## 5. Writing the lemma

### 5.1 Lemma template

| Part | Content | MERGE-INTERVALS |
|---|---|---|
| **Name** | What it enables | Locality lemma |
| **Hypothesis (structure imposed)** | The structure the algorithm creates | $A$ sorted by $s$; $cur$ = hull of the current run |
| **Trigger** | The observable condition | $A[i].s > cur.e$ |
| **Claim (localisation)** | What can be ignored or concluded | $\forall j \ge i : A[j] \cap cur = \emptyset$ |
| **Proof sketch** | The 1–3 line argument | $A[j].s \ge A[i].s > cur.e$ |
| **Consequence** | Skeleton + cost | Emit $cur$ when triggered; each element touched $O(1)$ times after sorting, so $\Theta(n \lg n)$ |

### 5.2 Lemma shapes and their proof techniques

| Lemma shape | Statement form | Proof technique |
|---|---|---|
| Localisation | $\text{trigger} \Rightarrow \forall y \notin \text{Rel} : y \text{ irrelevant}$ | Direct, using the imposed order |
| Monotonicity | $P(x) \Rightarrow P(x+1)$ | Direct / construction |
| Optimal substructure | Optimal solution restricted to a subproblem is optimal for it | Cut-and-paste (contradiction) |
| Greedy choice | Some optimal solution contains the greedy choice | Exchange argument |
| Domination | $y$ dominated by $z$ ⇒ $y$ is never the answer | Direct comparison |
| Conservation | $\Phi(\text{state})$ is unchanged by every move | Check each move type |
| Decomposition | $F(X \cup Y) = G(F(X), F(Y))$ | Algebraic identity |

### 5.3 Rules for a good lemma

| Rule | Why |
|---|---|
| The hypothesis must be something the algorithm **establishes** (sorting, a stack discipline) | Otherwise you can't use the lemma in the invariant |
| The trigger must be **cheap to test** ($O(1)$ or $O(\lg n)$) | Otherwise the saving is lost in the check |
| The claim must remove a **quantifier** or a **factor** from $T_{\text{brute}}$ | Otherwise it's a fact, not an insight |
| The proof must be **short** | A lemma needing a long proof is usually two lemmas, or wrong |

---

## 6. Attacking the lemma before trusting it

### 6.1 Counterexample search table

| Attack | Construct | Result |
|---|---|---|
| Boundary | Equality cases ($A[i].s = cur.e$) | Must agree with decision D2 (touching merges) |
| Containment | $A[j] \subset cur$ | Must not shrink $cur$ |
| Degenerate | Zero-length, empty, single element | Lemma still meaningful |
| Duplicates | Equal keys | Order among equals doesn't break the claim |
| Adversarial order | Inputs that defeat the trigger | Claim still holds |

### 6.2 Exhaustive small-case verification

Check the lemma (or the whole algorithm against the brute force) on **every** input up to a small size. The number of cases is computable in advance:

| Input space | Count |
|---|---|
| Intervals with integer endpoints in $[0, m]$ | $\binom{m+2}{2} = \frac{(m+1)(m+2)}{2}$ per interval |
| $n$ such intervals (ordered) | $\left(\frac{(m+1)(m+2)}{2}\right)^n$ |
| $m = 3$, $n = 3$ | $10^3 = 1{,}000$ cases |
| $m = 4$, $n = 4$ | $15^4 = 50{,}625$ cases |
| Arrays of length $n$ over values $\{0..v-1\}$ | $v^n$ |
| Permutations of length $n$ | $n!$ ($n = 8$: 40,320) |

**Small-scope hypothesis:** most counterexamples to a wrong lemma appear at small sizes. Exhaustively checking a small scope is far stronger evidence than random testing at large sizes (compare with [The 10-Phase Planning Method](01-planning-method.md) §10.2, where rare bugs need $m \ge \ln(1/\delta)/p$ random tests).

---

## 7. The insight card (the Phase 4 deliverable)

| Field | Content |
|---|---|
| Problem model | Mathematical restatement (§8) |
| Brute force | Algorithm + $T_{\text{brute}} = N \times K \times C$ |
| Factor attacked | Which of $N$, $K$, $C$ |
| Question that cracked it | From the question bank (§3) |
| Lemma | Template from §5.1 |
| Counterexample attacks | Table from §6.1, all survived |
| Small-scope check | Size verified exhaustively |
| Skeleton | Paradigm + order of work |
| Target cost | $T_{\text{new}}(n)$ and $T_{\text{new}}(n_{\max}) \le B$ |
| Lower bound | Matches? ([Algorithm Selection and Dynamic-Programming Tables](../04-algorithm-selection/01-algorithm-selection-and-dp-tables.md) §7) |

---

## 8. Problem modelling: from domain words to mathematics

### 8.1 Modelling procedure

| Step | Action | Output |
|---|---|---|
| 1 | Strip domain vocabulary ("meeting", "lease", "event") | Neutral nouns |
| 2 | Map each noun to a mathematical object (§8.2) | Objects |
| 3 | Map each relation to a mathematical relation; classify it ([Discrete Mathematics for Planning](../03-mathematics/02-discrete-mathematics.md) §2) | Relations + properties |
| 4 | Identify the question type (§8.3) | Decision / search / optimisation / counting / enumeration |
| 5 | Write the canonical statement (§8.4) | One-sentence model |
| 6 | Look it up: is it a catalogued problem? | Known algorithm or a reduction target |

### 8.2 Domain → object map

| Domain thing | Mathematical object |
|---|---|
| Time span, reservation, range | Interval $[s, e]$ on a line |
| Sequence of events / readings | Array / sequence $A[1..n]$ |
| Things with dependencies | DAG |
| Network, routes, relationships | Graph $G = (V, E)$, possibly weighted |
| Groups, "same as" | Equivalence relation / partition |
| Choices with limits | Subset of items with constraints |
| Text, keys, IDs | Strings over an alphabet |
| Assignments of tasks to resources | Function $f: \text{Tasks} \to \text{Resources}$ (twelvefold way) |
| Lifecycles, protocols | Finite-state machine $(S, \Sigma, \delta)$ |
| Rankings, priorities | Total or partial order |

### 8.3 Question types

| Type | Form | Typical difficulty |
|---|---|---|
| Decision | "Is there an $x$ with $P(x)$?" | Base case |
| Search | "Find an $x$ with $P(x)$" | Usually as hard as decision |
| Optimisation | "Find $x$ minimising $f(x)$ subject to $C$" | Often decision + binary search |
| Counting | "How many $x$ satisfy $P$?" | Can be much harder (#P) even when decision is easy |
| Enumeration | "List all $x$ with $P$" | Output size is a lower bound: $\Omega(\text{output})$ |

### 8.4 Canonical statement template

$$\textbf{Given } \langle\text{objects}\rangle,\ \textbf{find } \langle\text{output object}\rangle\ \textbf{that } \langle\text{optimises } f\rangle\ \textbf{subject to } \langle\text{constraints } C\rangle.$$

**Example:** given a multiset of closed intervals, find the coarsest partition into groups such that each group's union is an interval and distinct groups' unions are separated by a gap. That is: **find the connected components of the overlap graph**, and output each component's hull.

### 8.5 Reduction mechanics

To solve problem $A$ using a known algorithm for problem $B$:

$$x \xrightarrow{\;f\;} f(x) \xrightarrow{\;\text{solve } B\;} y \xrightarrow{\;g\;} g(y)$$

| Obligation | Equation |
|---|---|
| Correctness | $\forall x : g(\mathrm{Sol}_B(f(x))) \in \mathrm{Sol}_A(x)$ |
| Cost | $T_A(n) = T_f(n) + T_B(\lvert f(x)\rvert) + T_g(\lvert y\rvert)$ |
| Size blow-up | $\lvert f(x)\rvert$ must stay within the budget; e.g. $n$ intervals → overlap graph with up to $\binom{n}{2}$ edges |

**Planning consequence of the size blow-up:** reducing MERGE-INTERVALS to graph components is *correct* but costs $O(n^2)$ to build the edges. The locality lemma is what avoids materialising the graph, which is why the insight beats the reduction.

---

## 9. Worked insight cards

### 9.1 Maximum number of simultaneously overlapping intervals

| Field | Content |
|---|---|
| Model | Closed intervals on a line; find $\max_t \text{count}(t)$ |
| Brute force | For each start point, count the intervals containing it: $N = n$, $K = n$, $C = 1$, so $O(n^2)$ |
| Factor attacked | $K$ |
| Question | Q11: turn the objects into events on a line |
| Count equation | $\text{count}(t) = \lvert\{i : s_i \le t\}\rvert - \lvert\{i : e_i < t\}\rvert$ |
| Lemma | The maximum of $\text{count}(t)$ is attained at some start point $s_j$. *Proof:* $\text{count}$ only increases at start points; between consecutive starts it's non-increasing. |
| Tie decision | Closed intervals: at equal coordinates, process **starts before ends** (touching counts as overlapping) |
| Skeleton | Sort $2n$ events; running sum $c$; answer $= \max c$ |
| Target cost | $\Theta(n \lg n)$ |

### 9.2 Number of subarrays with sum exactly $k$

| Field | Content |
|---|---|
| Model | Array $A[1..n]$ of integers; count pairs $(i, j)$, $i \le j$, with $\sum_{t=i}^{j} A[t] = k$ |
| Brute force | All $\binom{n+1}{2}$ subarrays, each summed in $O(n)$: $O(n^3)$; or $O(n^2)$ with running sums |
| Factor attacked | $K$ (candidate start points per end point) |
| Question | Q9: what does the algebra allow? Addition has an **inverse** |
| Identity | $P[0] = 0$, $P[j] = \sum_{t=1}^{j} A[t]$, so $\sum_{t=i}^{j} A[t] = P[j] - P[i-1]$ |
| Lemma | Subarray $(i, j)$ qualifies iff $P[i-1] = P[j] - k$. So the number of qualifying subarrays ending at $j$ is $\lvert\{i' < j : P[i'] = P[j] - k\}\rvert$ |
| Skeleton | Scan $j$; keep a hash count of the prefix values seen; add $\text{cnt}[P[j] - k]$; then insert $P[j]$ |
| Target cost | $\Theta(n)$ expected |
| Algebraic limit | The trick needs an inverse. For **max** instead of sum (no inverse) it fails, so a different insight is needed (monotonic structures) |

### 9.3 Split an array into $k$ contiguous parts, minimising the largest part sum

| Field | Content |
|---|---|
| Model | Optimisation over $\binom{n-1}{k-1}$ ways to place cut points |
| Brute force | Enumerate the cut placements: exponential in $k$ |
| Factor attacked | $N$ (the candidate answers) |
| Question | Q13: is the decision version easy? "Can we split so every part is $\le L$?" |
| Decision lemma | Greedy (fill each part until adding the next element would exceed $L$) uses the minimum number of parts for threshold $L$. *Proof:* exchange argument |
| Monotonicity lemma | $\text{feasible}(L) \Rightarrow \text{feasible}(L+1)$ |
| Search range | $L \in [\max_i A[i],\ \sum_i A[i]]$ |
| Skeleton | Binary search on $L$ with the greedy check |
| Target cost | $O(n \lg \sum A)$ |

### 9.4 Maximum subarray sum

| Field | Content |
|---|---|
| Model | $\max_{1 \le i \le j \le n} \sum_{t=i}^{j} A[t]$ (non-empty) |
| Brute force | $O(n^2)$ with running sums |
| Factor attacked | $K$ (start points per end point) |
| Question | Q5: what **stronger** statement about $A[1..i-1]$ makes $i$ easy? |
| Strengthening | Also know $e_{i-1}$ = the best sum of a subarray **ending exactly at** $i-1$ |
| Lemma (substructure) | $e_i = \max(A[i],\ e_{i-1} + A[i])$, and the answer is $\max_i e_i$ |
| Skeleton | One scan maintaining $(e, m)$; full derivation in [Phase 6 in Depth: Deriving Code from the Invariant](04-invariant-to-code.md) §6 |
| Target cost | $\Theta(n)$ time, $O(1)$ space |

---

## 10. Failure modes in Phase 4

| Failure | Symptom | Prevention |
|---|---|---|
| Lemma verified only on the given examples | Breaks on equality or containment cases | Counterexample table (§6.1) + exhaustive small scope (§6.2) |
| Hypothesis not established by the algorithm | The lemma is true, but the code never makes the input sorted (or the stack monotone) | Rule 1 of §5.3; carry the hypothesis into the Phase 6 invariant |
| Trigger too expensive | Asymptotic gain lost | Rule 2 of §5.3; cost the trigger |
| Reduction blows up the input size | Correct but slow (materialised graph) | Check $\lvert f(x)\rvert$ in §8.5 |
| Wrong question type | Counting solved with a decision algorithm | Classify with §8.3 first |
| Algebraic trick used without the property | Prefix-subtraction applied to max/min | Classify the operation ([Algebra and Analysis](../03-mathematics/03-algebra-and-analysis.md) §7) |

---

## 11. Phase 4 checklist

| Check | Pass condition |
|---|---|
| Brute-force product written | $T_{\text{brute}} = N \times K \times C$ |
| Factor identified | One of $N$, $K$, $C$ named |
| Question bank run | Every question answered (even "no") |
| Model written | Canonical statement + objects + relations classified |
| Lemma in template form | Hypothesis, trigger, claim, proof, consequence |
| Lemma attacked | Counterexample table filled; exhaustive small scope passed |
| Budget met | $T_{\text{new}}(n_{\max}) \le B$ |
| Hand-off ready | Lemma hypothesis appears as a conjunct of the Phase 6 invariant |
