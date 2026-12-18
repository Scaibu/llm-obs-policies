# DC Contract · Part V · Dependency graph and scheduling

Dec 17, 2026 · @Chief

**Sub-problems are solved in an order the graph allows and the risk demands: nothing starts before what it needs is verified, and what could kill the plan is tried first.** Rules DC-45 to DC-54. Part of the Decomposition Contract v1.0.

## V.1 Two graphs

A decomposition record holds two graphs over the same nodes. Keeping them apart avoids the most common scheduling confusion.

| Graph | Edge means | Shape | Used for |
| --- | --- | --- | --- |
| Refinement graph T | “is a child of”: the target was cut out of the source | A tree, or a DAG when one sub-problem serves two parents | Soundness, coverage, backtracking (Parts III, VIII) |
| Dependency graph E | “needs an output of”: the target cannot start until the source is verified | A DAG (DC-46) | Ordering, parallelism, the frontier |

A child usually depends on siblings, not on its parent. A parent depends on all its children through the merge.

## V.2 Cycles

A dependency cycle means no order exists in which every node starts after what it needs. The proof is in MM.3. When a cycle appears, the agent breaks it in one of three ways and records which:

| Method | How | Fits when |
| --- | --- | --- |
| Fuse | Merge the nodes of the cycle into one node, then re-run the atomicity test or split it along a different seam | The cycle shows the seam was in the wrong place |
| Assume and verify | One node proceeds on an assumption about the other’s output, written in the ledger; the assumption is checked when the other output arrives | The coupling is weak and the assumption is likely true |
| Iterate to a fixed point | Both nodes run in rounds against a versioned interface until outputs stop changing, bounded by `dc.max_fixpoint_rounds` | The coupling is real and convergence is expected (MM.4) |

An iteration that does not converge within its bound is a failure of that method, and the agent falls back to fusing.

## V.3 The frontier

A node is ready when every node it depends on is verified (not merely reported done), its own card and interfaces are written, and its budget is reserved. The frontier is the set of ready nodes. Work is only ever taken from the frontier.

```latex
\mathrm{Ready}(v) \iff \forall u:\ (u \to v) \in E \Rightarrow \mathrm{state}(u) = \mathrm{verified}
\;\wedge\; \mathrm{carded}(v) \;\wedge\; \mathrm{reserved}(v)
```

## V.4 Choosing among ready nodes

When several nodes are ready, the agent takes them in this order. Each rule breaks ties left by the one above it.

1. **Kill tests first.** Tests of the failure conditions written under DC-17, and spikes that decide an approach.
2. **Highest value of information.** The node whose result would most change the rest of the plan (MA.8).
3. **Critical path.** The node on the longest remaining dependency path, because delaying it delays the end.
4. **Most unblocked.** The node whose output the most other nodes are waiting for.
5. **Cheapest.** The node with the smallest estimated cost.

This order puts learning before building. A plan that builds the easy, certain parts first and meets the hard unknown last spends its budget on work that may be thrown away.

## V.5 Parallelism

Parallel work shortens the time to done but not the total work, and it adds coordination cost. The agent runs at most `dc.max_parallel` nodes at once, and two nodes run in parallel only when they share no writable artifact (DC-24, DC-43). The speedup that parallel delegation can give is bounded by the length of the critical path (MA.5): a plan whose critical path is most of its work gains little from more agents.

## V.6 Walking skeleton

For a decomposition along the stage axis, the agent first builds the thinnest possible version of every stage and connects them end to end, verifying that a trivial input flows all the way through and produces a checkable output. Only then does it deepen any stage. The skeleton proves the interfaces before they carry weight, and it turns the final merge from one large event into a series of small ones.

## V.7 Merge early

An AND node merges as soon as all its children are verified, not at the end of the whole tree. Each merge runs its integration witness (VII.4). A failure found at a low merge costs one subtree; the same failure found at the root costs everything above it.

## V.8 Re-planning

The plan is re-examined, and the decomposition of the affected subtree may change, when any of these happen:

- A node’s real spend exceeds its estimate by the factor `dc.replan_factor`.
- An assumption in the ledger is falsified.
- An interface takes a breaking change (IV.5).
- A dependency not in the graph is discovered.
- The given state changes under the agent (a file changed, a fact expired).

Re-planning keeps every node’s card and every verified result that is still valid. It replaces only what the trigger invalidated.

## V.9 Diagrams and critical equations

**The two graphs.** Refinement edges (dashed) say where a node came from; dependency edges (solid) say what must be verified first. The critical path is drawn bold.

```mermaid
flowchart LR
  P((P root)) -.-> A[A: schema<br/>c=2]
  P -.-> B[B: parser<br/>c=3]
  P -.-> C[C: rules<br/>c=5]
  P -.-> D[D: report<br/>c=1]
  A ==> B
  A ==> C
  B --> D
  C ==> D
  classDef crit stroke-width:3px;
  class A,C,D crit
```

**Breaking a cycle (V.2).**

```mermaid
flowchart TD
  X{Cycle found in E} --> Q1{Does the cycle show<br/>the seam is wrong?}
  Q1 -- yes --> F[Fuse the nodes,<br/>re-split on a new seam]
  Q1 -- no --> Q2{Is the coupling weak and<br/>the assumption likely true?}
  Q2 -- yes --> AV[Assume and verify:<br/>ledger entry, check on arrival]
  Q2 -- no --> Q3{Is F a contraction<br/>on the shared state?}
  Q3 -- yes --> FP[Iterate to a fixed point,<br/>at most dc.max_fixpoint_rounds]
  Q3 -- no --> F
  FP -- did not converge --> F
```

**E1 Existence of an order.** A schedule exists exactly when the dependency graph has no cycle (proof in MM.3).

```latex
E \text{ acyclic} \iff \exists\, \pi : V \to \{1,\dots,|V|\} \text{ bijective with } (u \to v) \in E \Rightarrow \pi(u) < \pi(v)
```

**E2 Work, span and critical path.** With cost c(v) for each node, the total work T₁ and the span T∞ are:

```latex
L(v) = c(v) + \max_{u:\,(u \to v) \in E} L(u), \qquad T_\infty = \max_{v \in V} L(v), \qquad T_1 = \sum_{v \in V} c(v)
```

In the diagram, T₁ = 11 and the critical path is A, C, D, so T∞ = 8.

**E3 Slack.** Earliest start ES, latest start LS without delaying the end. A node is critical exactly when its slack is zero; those are the nodes rule 3 of V.4 favours.

```latex
ES(v) = \max_{u \to v}\big(ES(u) + c(u)\big), \quad LS(v) = \min_{v \to w} LS(w) - c(v), \quad \mathrm{slack}(v) = LS(v) - ES(v)
```

**E4 Speedup bound.** With p agents in parallel (Brent’s bound, MA.5):

```latex
\frac{T_1}{p} \;\le\; T_p \;\le\; \frac{T_1}{p} + T_\infty, \qquad S(p) = \frac{T_1}{T_p} \;\le\; \min\!\Big(p,\ \frac{T_1}{T_\infty}\Big)
```

In the diagram no number of agents can beat 11/8, about 1.4 times faster.

**E5 Coordination cost and the useful number of agents.** Each extra agent adds a coordination cost κ (briefing, verification, merge). Minimising the model gives the useful width, and `dc.max_parallel` must not exceed it:

```latex
T_p \approx \frac{T_1}{p} + T_\infty + \kappa\, p \quad\Longrightarrow\quad p^{*} = \sqrt{T_1 / \kappa}
```

**E6 Ordering key (V.4).** Ready nodes are sorted lexicographically, largest first. L↓(v) is the longest remaining path from v to the root merge, and fanout(v) counts the nodes waiting on v.

```latex
\mathrm{key}(v) = \big(\, \mathrm{kill}(v),\ \mathrm{VOI}(v),\ L^{\downarrow}(v),\ \mathrm{fanout}(v),\ -\hat c(v) \,\big), \qquad \mathrm{fanout}(v) = |\{w : (v \to w) \in E\}|
```

**E7 Fixed-point rounds.** If one round F of the coupled nodes is a contraction with factor q < 1 on a distance d, the error after k rounds and the rounds needed for tolerance ε are (MM.4):

```latex
d(x^{k}, x^{*}) \le \frac{q^{k}}{1-q}\, d(x^{1}, x^{0}), \qquad k \;\ge\; \frac{\ln\!\big(\varepsilon (1-q) / d(x^{1},x^{0})\big)}{\ln q}
```

If the k this demands exceeds `dc.max_fixpoint_rounds`, the agent fuses instead of iterating.

**E8 Re-plan trigger (V.8).**

```latex
\mathrm{replan}(v) \iff \mathrm{spent}(v) > \rho \cdot \hat c(v) \;\vee\; \exists a \in \mathrm{assume}(v): a \text{ falsified} \;\vee\; \Delta E \ne \varnothing, \qquad \rho = \texttt{dc.replan\_factor}
```

**E9 Why merge early (V.7).** A defect introduced at node v and first caught at the merge of an ancestor costs, in the worst case, the work of that ancestor’s whole subtree to redo, so expected rework falls as merges move down:

```latex
\mathbb{E}[\mathrm{rework}] = \sum_{v} p_v \cdot T_1\big(\mathrm{subtree}(\mathrm{catch}(v))\big), \qquad \mathrm{catch}(v) = \text{the lowest merge above } v
```

**E10 When speculation pays (DC-54).** Starting v before a dependency is verified, on an assumption that holds with probability p, saving time Δt worth λ per unit and wasting c\_spec if wrong:

```latex
\mathrm{EV}_{\mathrm{spec}} = p\,\lambda\,\Delta t - (1-p)\, c_{\mathrm{spec}} > 0 \iff p > \frac{c_{\mathrm{spec}}}{\lambda\,\Delta t + c_{\mathrm{spec}}}
```

## V.10 Rules

| ID | Rule | Level | Mode | Check |
| --- | --- | --- | --- | --- |
| DC-45 | Every dependency is an explicit edge in the record. A dependency discovered during solving is added at once and the frontier is recomputed | 3 | MUST | R |
| DC-46 | The dependency graph is acyclic. A cycle is broken by one of the methods of V.2, and the record names the method | 2 | MUST | R |
| DC-47 | A node starts only when it is ready (V.3): every dependency verified, card and interfaces written, budget reserved. DC-44 stubs and DC-54 speculation are the only exceptions | 2 | MUST | R |
| DC-48 | Ready nodes are taken in the order of V.4. A different order is allowed only with its reason written in the record | 4 | MUST | R |
| DC-49 | Kill tests and decisive spikes run before any work whose value depends on their outcome | 3 | MUST | R |
| DC-50 | At most `dc.max_parallel` nodes run at once, and nodes running in parallel share no writable artifact | 2 | MUST | R |
| DC-51 | Every AND node merges as soon as all its children are verified. Merges are never all deferred to the end | 3 | MUST | R |
| DC-52 | A stage-axis decomposition with at least `dc.skeleton_min_stages` stages builds and verifies a walking skeleton (V.6) before any stage is deepened | 4 | MUST | R |
| DC-53 | Any trigger of V.8 starts a re-plan of the affected subtree before more work is taken from it | 3 | MUST | R |
| DC-54 | The agent MAY start a node speculatively before a dependency is verified, when the work is reversible and marked speculative. Speculative results are discarded if the dependency’s verified output differs from what was assumed, and are never merged before that check | 5 | MAY | R |
