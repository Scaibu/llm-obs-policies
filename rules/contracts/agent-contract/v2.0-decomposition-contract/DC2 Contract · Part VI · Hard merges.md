# DC2 Contract · Part VI · Hard merges

Dec 17, 2026 · @Chief

**Sometimes every child is right and the merge is still the hardest problem in the tree: the children couple through cross-terms that no child could see, and combining them is a search of its own.** A hard merge is planned as a node with its own card and budget, coordinated by structure rather than by patching, tested for order and aggregation paradoxes, and never allowed to average its way to a result. Rules DC2-067 to DC2-082. Part of the Decomposition Contract v2.0.

Version 1 gives the merge operators and their algebra (VII.1, MM.5), the merge specification, conflict order and integration witness (VII.2 to VII.4), emergent properties (VII.5), log-odds synthesis (VII E7), the pushout (VII E8), the merge reserve (DC-76) and incremental merges (DC-79). It forbids averaging conflicts (DC-72) and patching across an interface (DC-77). Version 2 handles merges whose difficulty is in the coupling itself.

## VI.1 When a merge is hard

A merge is hard when any of these holds:

- **Many cross-terms.** The parent’s constraints span many pairs or groups of children, so the merged result must satisfy far more than the union of the children’s tests.
- **Jointly infeasible optima.** Each child found the best answer to its own part, and no combination of those answers satisfies the shared constraints. Each child would have to give a little, and none can see how much.
- **Non-algebraic operator.** The operator is not associative or not commutative, so the order of merging changes the result.
- **Semantic conflicts.** The children do not write the same key, so v1’s write-set test (VII E3) finds nothing, yet their meanings clash: two modules each correct alone that deadlock together, two schedules that each fit and together double-book a resource.
- **Aggregation reversal.** Combining children’s statistics, rankings or preferences produces a whole that contradicts every part (VI.5).

The merge gets its own hardness card (Part I), and when it is hard it becomes a node (VI.3).

## VI.2 Measuring merge complexity

The merge’s difficulty is set by the structure of its cross-terms. Draw the coupling graph: one vertex per child, an edge where a cross-term links two children. The number of cross-terms bounds the work of checking (E1); the treewidth of the coupling graph bounds the work of searching for a joint fix (E2). A coupling graph that is a tree or a chain merges in time linear in the children; a dense one can be as hard as the original problem, which is a sign that the cut was wrong.

## VI.3 The merge as its own node

A hard merge gets a card, a hardness card, an acceptance test (the integration witness, v1 VII.4), a budget estimated like any node’s, and an owner. The v1 reserve (`dc.merge_reserve_fraction`) is a floor, not an estimate: when the merge’s own estimate exceeds the reserve, the parent’s budget is replanned before children start, not after they finish (DC2-069).

The merge is planned at split time. A cut whose merge would be harder than the problem it splits fails the seam test of v1 (III.3) on the net-saving clause, and is not made.

## VI.4 Strategies, in order

The agent tries these in order and records each one tried:

1. **Re-cut.** Move the coupling inside one child: merge the two most coupled children into one node, or cut along a different axis. This is the only strategy that removes the cross-terms rather than managing them.
2. **Single owner.** Give each shared object (a resource, a schema, a budget line, a name) exactly one owning child; other children request it through an interface. Shared writes become reads.
3. **Coordinate by price.** When children compete for a shared resource with capacity b, the parent sets a price λ on it. Each child solves its own problem including the price; the parent raises the price where demand exceeds capacity and lowers it where capacity is idle (E3). Children never see each other, only the price.
4. **Negotiate by projection.** When each child’s acceptable set is known, the parent alternates projecting a candidate onto each set (E4). If the sets intersect, this converges; if the distance stops shrinking above zero, the sets do not intersect, which is a proof that the children’s constraints cannot all hold together and goes to the requester as F8.
5. **Merge by coupling order.** Merge the most strongly coupled pair first, then the next, so the hardest conflicts are met while there is still budget, and record the order (E8).
6. **Merge as search.** Treat the merge as a constraint or optimisation problem whose variables are the children’s free choices, seeded with their solutions. Its own solve follows Parts V and VI.
7. **Three-way merge.** Where children changed a shared base, compare each against the base. A change by one child only is taken; changes by both to the same part are conflicts settled by v1 VII.3 (E9).

Negotiation (steps 3 and 4) runs for at most `dc2.max_negotiation_rounds` rounds. A negotiation that oscillates or stalls is a hard-merge failure and returns control by v1 Part VIII (DC2-074).

## VI.5 Aggregation paradoxes

Combining parts can reverse what every part says. The agent checks for these before it trusts a synthesis or fold:

- **Simpson’s reversal.** A rate that is higher for A than B in every group can be lower for A overall, because the groups have different sizes (E6). A merge of rates or proportions keeps the group structure and reports both levels.
- **Condorcet cycles.** Majority preferences from three or more children over three or more options can cycle: A over B, B over C, C over A (E7). Arrow’s theorem says no rule for merging rankings satisfies every fairness condition at once, so a ranking merge declares its rule and the rule’s known flaw (DC2-076).
- **Averaging non-convex solutions.** The average of two feasible solutions is feasible only when the feasible set is convex, and the average of two good solutions is good only when the objective is convex (E10). Averaging solutions is used only where both hold.
- **The ecological fallacy.** A property of the merged whole is not a property of each part, and a property of each part is not a property of the whole (v1 forbids the fallacies of composition and division; this is their numeric form).

## VI.6 Testing hard merges

- **Rehearse early.** The merge runs on stubs as soon as interfaces exist, before children finish (v1 V names merging early; here the rehearsal runs the cross-term checks, not only the plumbing).
- **Cover the pairs.** Interactions among k children with v variants each are tested with a covering array that includes every pair of variants at least once; its size grows with the logarithm of k, not with v to the power k (E9).
- **Permute.** For a merge declared commutative, the integration witness is run on at least two child orders, and the results must match (DC-69 checked, not assumed).
- **Perturb.** Small changes in one child’s output are fed through the merge to see whether the merged result moves smoothly or jumps (Part VII).

## VI.7 Rollback units

A hard merge is applied in units that can each be rolled back: one child or one coupled pair at a time, with the integration witness run after each. A failing unit is rolled back alone, and the merge reports which unit failed and on which cross-term (v1 DC-77 names the seam; here the unit and the term).

## VI.8 Diagrams and critical equations

**Choosing a strategy for a hard merge.**

```mermaid
flowchart TD
  A["Merge card: cross-terms and coupling graph"] --> B{"Merge harder than the problem it splits?"}
  B -- yes --> RC["Re-cut: move coupling inside a child"]
  B -- no --> C{"Shared objects?"}
  C -- yes --> SO["Single owner per shared object"]
  C -- no --> D{"Competition for capacity?"}
  SO --> D
  D -- yes --> PR["Coordinate by price"]
  D -- no --> E{"Acceptable sets known?"}
  E -- yes --> PJ["Alternating projections"]
  E -- no --> F["Merge by coupling order, or merge as search"]
  PR --> G{"Converged within round limit?"}
  PJ --> G
  G -- yes --> W["Integration witness per rollback unit"]
  G -- no, distance stuck above 0 --> X["Infeasible together: escalate F8"]
  G -- no, oscillating --> Y["Hard-merge failure: v1 Part VIII"]
  F --> W
  W --> P{"Aggregation paradox check passed?"}
  P -- yes --> Z["Merged"]
  P -- no --> Q["Report both levels; declare rule"]
```

**Price coordination.**

```mermaid
sequenceDiagram
  participant P as Parent
  participant C1 as Child 1
  participant C2 as Child 2
  P->>C1: price lambda on shared resource
  P->>C2: price lambda on shared resource
  C1-->>P: demand x1 at that price
  C2-->>P: demand x2 at that price
  P->>P: lambda rises if x1 + x2 exceeds capacity, falls if idle
  P->>C1: new price
  P->>C2: new price
  Note over P,C2: stop when total demand fits capacity and price is stable, or at the round limit
```

**E1 How many interactions a merge can hide.** Among n children, the pairwise cross-terms number up to n(n − 1)/2 and the interactions of every order up to 2ⁿ − n − 1. With a declared coupling graph Gᶜ only its edges and cliques need checks:

```latex
N_{\mathrm{pairs}} = \binom{n}{2}, \qquad N_{\mathrm{all}} = \sum_{k=2}^{n}\binom{n}{k} = 2^n - n - 1, \qquad N_{\mathrm{declared}} = |E(G_c)| + \#\{\text{cliques of size} \ge 3 \text{ in } G_c\}
```

**E2 Treewidth sets the cost of a joint fix.** A merge posed as a constraint problem over n child variables with domains of size d and a coupling graph of treewidth w can be solved by dynamic programming over a tree decomposition in time exponential only in w:

```latex
T_{\mathrm{merge}} = O\big(n \cdot d^{\,w+1}\big), \qquad w = 1 \text{ (tree) } \Rightarrow O(n d^2), \qquad w = n - 1 \text{ (clique) } \Rightarrow O(n d^{\,n})
```

**E3 Coordination by price (dual decomposition).** Children i minimise their own cost fᵢ plus the price of the shared resource they use, Aᵢxᵢ; the parent moves the price along the excess demand. With step sizes ηₖ that sum to infinity while their squares sum to a finite value, the prices converge for convex problems:

```latex
x_i^{(k)} = \arg\min_{x_i} \ f_i(x_i) + \lambda^{(k)\top} A_i x_i, \qquad \lambda^{(k+1)} = \Big[\lambda^{(k)} + \eta_k\Big(\sum_i A_i x_i^{(k)} - b\Big)\Big]_{+}, \qquad \sum_k \eta_k = \infty,\ \sum_k \eta_k^2 < \infty
```

**E4 Alternating projections.** For closed convex acceptable sets A and B with projections Pₐ and Pᵦ, the iterates converge to a point in both when they meet. When they do not meet, the gap converges to their distance, which is then a certificate that no merged result can satisfy both:

```latex
x_{k+1} = P_A\big(P_B(x_k)\big), \qquad A \cap B \ne \emptyset \Rightarrow x_k \to x^{*} \in A \cap B, \qquad A \cap B = \emptyset \Rightarrow \|P_B(x_k) - x_{k+1}\| \to \operatorname{dist}(A, B) > 0
```

**E5 When negotiation converges.** In best-response negotiation between two children, each answers the other’s last offer with responses r₁ and r₂. The negotiation is a contraction, and so converges to one agreement from any start, when the product of their sensitivities is below 1; above 1 it oscillates or diverges:

```latex
x_1^{(k+1)} = r_1\big(x_2^{(k)}\big),\ x_2^{(k+1)} = r_2\big(x_1^{(k+1)}\big), \qquad \mathrm{Lip}(r_1)\cdot\mathrm{Lip}(r_2) < 1 \Rightarrow \text{unique fixed point, error} \le (L_1L_2)^k\,e_0
```

**E6 Simpson’s reversal.** Success counts aᵢ of bᵢ for A and cᵢ of dᵢ for B in groups i = 1, 2. A wins in every group and loses overall when the group sizes are unbalanced:

```latex
\frac{a_1}{b_1} > \frac{c_1}{d_1}, \quad \frac{a_2}{b_2} > \frac{c_2}{d_2}, \quad \text{yet} \quad \frac{a_1 + a_2}{b_1 + b_2} < \frac{c_1 + c_2}{d_1 + d_2} \quad \text{is possible}
```

**E7 How often rankings cycle.** For three options and many independent voters with all rankings equally likely, the chance that majority preference has no winner is the Guilbaud number, close to 9%. It rises with the number of options:

```latex
P_{\mathrm{cycle}}(3) = \frac{1}{4} - \frac{3}{2\pi}\arcsin\frac{1}{3} \approx 0.0877
```

**E8 The cost of a missing law.** For an operator that is not associative, the associativity defect bounds how much grouping can change the result; for one that is not commutative, n children can be merged in up to n! orders. The record declares one order, or shows the defect is zero on the inputs:

```latex
\delta_{\mathrm{assoc}} = \max_{a,b,c}\ d\big((a \oplus b) \oplus c,\ a \oplus (b \oplus c)\big), \qquad \delta_{\mathrm{comm}} = \max_{a,b}\ d(a \oplus b,\ b \oplus a), \qquad \#\text{orders} \le n!
```

**E9 Three-way merge and pairwise coverage.** With base B and two children’s versions X and Y, each part p is resolved by the base; and a covering array for pairwise interactions among k children with v variants needs a number of tests growing with log k:

```latex
m(p) = \begin{cases} X(p) & Y(p) = B(p) \\ Y(p) & X(p) = B(p) \\ X(p) & X(p) = Y(p) \\ \text{conflict} & \text{otherwise} \end{cases} \qquad \mathrm{CAN}(2, k, v) = O\big(v^2 \log k\big)
```

**E10 Averaging is safe only under convexity.** For feasible set F and objective f, the average of two good feasible solutions is feasible and no worse than their average cost only when F is convex and f is convex (Jensen):

```latex
x_1, x_2 \in F,\ F \text{ convex} \Rightarrow \tfrac{x_1 + x_2}{2} \in F, \qquad f \text{ convex} \Rightarrow f\Big(\tfrac{x_1 + x_2}{2}\Big) \le \tfrac{f(x_1) + f(x_2)}{2}
```

## VI.9 Rules

| ID | Rule | Level | Mode | Check |
| --- | --- | --- | --- | --- |
| DC2-067 | Every merge on a hard node has a hardness card and a declared coupling graph of its cross-terms at split time (VI.2) | 2 | MUST | R |
| DC2-068 | A hard merge is a node with its own card, acceptance test, estimate, budget and owner (VI.3) | 2 | MUST | R |
| DC2-069 | When a merge’s estimate exceeds `dc.merge_reserve_fraction` of the parent’s budget, the parent is replanned before its children start | 3 | MUST | R |
| DC2-070 | A cut whose merge is estimated harder than the problem it splits is not made; re-cutting (VI.4 step 1) is tried first | 2 | MUST | R |
| DC2-071 | Merge strategies are tried in the order of VI.4, and the record shows each strategy tried and why it was left | 4 | MUST | R |
| DC2-072 | Every shared object in a hard merge has exactly one owning child; other children reach it through an interface | 2 | MUST | R |
| DC2-073 | When alternating projections or another feasibility method shows the children’s constraints cannot hold together (E4), the merge stops and the case goes to the requester as F8 with the evidence | 1 | MUST | A |
| DC2-074 | Negotiation runs at most `dc2.max_negotiation_rounds` rounds. Oscillation or stall is recorded as a hard-merge failure and returns control by v1 Part VIII | 3 | MUST | R |
| DC2-075 | A merge of rates, proportions or statistics keeps the group structure and reports both the group and the pooled result when they disagree (E6) | 2 | MUST | V |
| DC2-076 | A merge of rankings or preferences declares its aggregation rule and that rule’s known failure, and reports a majority cycle when one exists (E7) | 2 | MUST | R |
| DC2-077 | Solutions are averaged only when the feasible set and the objective are both convex (E10), and the record shows why | 2 | MUST | R |
| DC2-078 | A non-associative or non-commutative merge declares its order and, where the defect (E8) is non-zero on the inputs, the reason for that order | 2 | MUST | R |
| DC2-079 | A hard merge is rehearsed on stubs with its cross-term checks as soon as its interfaces exist (VI.6) | 3 | MUST | R |
| DC2-080 | The integration witness of a merge declared commutative runs on at least two child orders, and the results match | 2 | MUST | V |
| DC2-081 | A hard merge is applied in rollback units with the integration witness after each, and a failure names the unit and the cross-term that failed | 3 | MUST | R |
| DC2-082 | The agent MAY test a hard merge’s interactions with a pairwise covering array (E9) in place of all combinations, recording the array | 5 | MAY | R |
