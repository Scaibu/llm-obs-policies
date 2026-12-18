# DC Contract · Part VIII · Failure, backtracking and re-decomposition

Dec 17, 2026 · @Chief

**A failure is information about where the plan was wrong: the agent names it, sends control back to the lowest node that made the wrong call, throws away exactly what that call tainted, and repairs there.** It never hides a failure, retries forever or quietly lowers the goal. Rules DC-80 to DC-89. Part of the Decomposition Contract v1.0.

## VIII.1 Kinds of failure

| Code | Failure | Typical evidence |
| --- | --- | --- |
| F1 | An atom cannot be solved inside its budget | Budget spent; acceptance tests still failing |
| F2 | Verification keeps failing | Same tests fail after repeated changes; stuck signal (VI.8) |
| F3 | An assumption is falsified | Its ledger test fails |
| F4 | An interface is broken | Validation at the seam fails; a breaking change was needed |
| F5 | A merge fails | The operator cannot combine the results; a conflict cannot be settled |
| F6 | An emergent property fails | Integration witness fails although every child passed |
| F7 | The given state changed | A fact expired or an input was modified during the work |
| F8 | The goal is ill-posed | Two requirements contradict; the goal predicate cannot be evaluated |
| F9 | A parent’s budget is spent | Children consumed the reserve; the merge cannot run |
| F10 | An external blocker | A permission, a person’s decision or an outside system is missing |

## VIII.2 Where control returns

Control returns to the lowest node that owns the wrong decision. Going higher throws away good work; staying lower repeats the same mistake.

| Failure | Control returns to | Because |
| --- | --- | --- |
| F1, F2 | The atom’s parent | The atom was mis-sized or the method was wrong; the parent chose both |
| F3 | Every node that depends on the assumption, and the node that made it | The ledger lists them (DC-13) |
| F4 | The node that owns the interface: the parent that made the cut | The parent wrote the interface contract |
| F5, F6 | The parent whose merge failed | Its soundness argument or its seam was wrong |
| F7 | The lowest node whose given state contains the changed fact | Only its subtree read the fact |
| F8 | The requester | Only the requester can change the goal or a requirement |
| F9 | The parent of the parent whose budget ran out | That node set the budget |
| F10 | The requester or the named outside owner | Only they can unblock it |

## VIII.3 Repairs, in order

At the node where control lands, the agent tries the cheapest repair that addresses the failure. The order:

1. **Retry as is**, only when the failure is transient (a timeout, a flaky outside system) and the cause of transience is named, at most `dc.max_retries` times.
2. **Change method** inside the same decomposition (VI.3).
3. **Repair the interface**, following IV.5, and re-verify the consumers.
4. **Switch to the next alternative** of an OR node.
5. **Re-decompose**: discard the split and cut along a different seam or axis, keeping the node’s card.
6. **Relax an objective**: give up a preference, never a constraint, and record it.
7. **Escalate** to the parent; at the root, to the requester (VIII.5).

## VIII.4 What survives a backtrack

A backtrack invalidates the taint set and nothing else. The taint set of a failure is every result whose witness depends, directly or through the dependency graph, on the broken assumption, interface version or node.

```latex
\mathrm{Taint}(x) = \{\, v \in V : v \text{ is reachable from } x \text{ in } E \cup E_{\mathrm{assume}} \cup E_{\mathrm{iface}} \,\}
```

E assume links each assumption to the nodes that rely on it; E iface links each interface version to its consumers. Results outside the taint set keep their verified state. This is why the record keeps those links: without them an agent must either throw away everything (wasteful) or keep everything (unsafe).

## VIII.5 Escalation

An escalation is a decision request, not a status report. It contains, in this order:

1. What failed, in one sentence, with its failure code.
2. The evidence: the witness of the failure.
3. What was tried, with the result of each repair.
4. Two or three options, each with what it costs and what it gives up.
5. The agent’s pick and the one reason for it.

## VIII.6 Bounded search

Decomposition is a search over possible plans, and search without bounds thrashes. Each node may be re-decomposed or backtracked into at most `dc.max_backtracks` times before it escalates to its parent. The budget of a node includes the cost of its failed attempts; a node cannot reset its budget by re-decomposing.

## VIII.7 Learning from failure

Every failure that leads to a re-decomposition leaves a one-line lesson in the record: what the agent believed, what was true, and the cheap test that would have shown it earlier. Lessons that recur become entries in the pattern library (DT-14). This is the same ratchet the Harmonization contract applies to rules (H.8): the set of known mistakes only grows.

## VIII.8 Diagrams and critical equations

**From failure to recovery.**

```mermaid
flowchart TD
  FL[Failure observed] --> CL[Classify: F1 to F10 (VIII.1)]
  CL --> RT[Find the return point:<br/>lowest ancestor whose assumption<br/>or interface broke (VIII.2)]
  RT --> TS[Compute the taint set (VIII.4);<br/>tainted results lose verified]
  TS --> RP[Repair in the order of VIII.3]
  RP --> BD{Within dc.max_retries<br/>and dc.max_backtracks?}
  BD -- yes --> RS[Resume from the return point]
  BD -- no --> ES[Escalate with the format of VIII.5]
  RS --> LS[Write the lesson (VIII.7)]
  ES --> LS
```

**How a broken assumption spreads.**

```mermaid
flowchart LR
  A[Assumption a falsified] --> N1[Node using a]
  N1 --> N2[Node using N1's output]
  N1 --> M1[Merge above N1]
  N2 --> M1
  M1 --> R[Root]
  U[Unrelated sibling] --> R
  classDef taint stroke-width:3px,stroke-dasharray: 4 3;
  class N1,N2,M1,R taint
```

Dashed nodes are tainted; the unrelated sibling keeps its verified state.

**E1 Where control returns (VIII.2).** For a failure f at node v, control goes to the lowest ancestor (closest to v, v itself included) that owns what broke:

```latex
r(f) = \text{the deepest } a \in \mathrm{anc}^{*}(v) \text{ with } \mathrm{broken}(f) \in A(a) \cup I(a) \cup C(a)
```

Returning higher than r(f) throws away verified work; returning lower repairs the symptom and leaves the cause.

**E2 The taint set is a least fixed point (VIII.4).** Start from what used the broken item; add everything that consumed a tainted output; stop when nothing new is added:

```latex
T_0 = \{ x : \mathrm{broken}(f) \in \mathrm{uses}(x) \}, \qquad T_{k+1} = T_k \cup \{ y : \exists x \in T_k,\ (x \to y) \in E \cup T^{\uparrow} \}, \qquad \mathrm{Taint} = \bigcup_k T_k
```

T-up adds each merge above a tainted node. The sequence grows and the graph is finite, so it stops in at most |V| steps.

**E3 Retrying pays only for chance failures.** If one attempt succeeds with probability p and attempts are independent, the chance of success within R + 1 attempts and the expected number of attempts are:

```latex
P(\text{success within } R+1) = 1 - (1-p)^{R+1}, \qquad \mathbb{E}[\text{attempts}] = \frac{1}{p}, \qquad R = \texttt{dc.max\_retries}
```

When the failure is deterministic (p near 0 for this method), every retry is waste; the agent changes method instead.

**E4 The worst case is bounded (VIII.6).** With at most R retries and K backtracks per node, the total work of the tree is bounded by a constant factor of its planned work:

```latex
W_{\max} \le (1 + R)(1 + K) \sum_{v \in V} \hat c(v), \qquad K = \texttt{dc.max\_backtracks}
```

**E5 Continue, change or stop, without sunk cost.** Only the future counts. Spend already made appears on neither side:

```latex
\text{continue} \iff p_{\mathrm{cont}}\, V - c_{\mathrm{remaining}} \;\ge\; \max_{a \in \mathrm{alternatives}} \big(p_a V - c_a\big)
```

**E6 When to escalate (VIII.5).** Escalate when continuing alone is worth less than asking, counting the delay the question costs:

```latex
\text{escalate} \iff \max_{a} \big(p_a V - c_a\big) < p_{\mathrm{ask}}\, V - c_{\mathrm{ask}} - \lambda\, \Delta t_{\mathrm{wait}}
```

Some escalations are not a calculation: a failure condition met (DE-02), a goal or constraint that must change (DC-06), or a step only the requester may take.

**E7 Learning the estimate (VIII.7, DT-14).** Each finished node updates the correction factor k for its kind of work, so the next estimate is k times the raw one. With learning rate η between 0 and 1:

```latex
\ln k \leftarrow (1 - \eta) \ln k + \eta \ln \frac{c_{\mathrm{actual}}}{\hat c_{\mathrm{raw}}}, \qquad \hat c_{\mathrm{next}} = k \cdot \hat c_{\mathrm{raw}}
```

## VIII.9 Rules

| ID | Rule | Level | Mode | Check |
| --- | --- | --- | --- | --- |
| DC-80 | Every failure is recorded with its code from VIII.1 and its evidence | 3 | MUST | R |
| DC-81 | Control returns to the node given by VIII.2, not to the root by default and not to the failing atom for a blind retry | 3 | MUST | R |
| DC-82 | Repairs are tried in the order of VIII.3, and the record shows each repair tried and its result | 4 | MUST | R |
| DC-83 | A retry without change is allowed only for a failure with a named transient cause, at most `dc.max_retries` times | 3 | MUST | R |
| DC-84 | A backtrack invalidates exactly the taint set (VIII.4) and keeps every other verified result | 2 | MUST | R |
| DC-85 | A node is backtracked into at most `dc.max_backtracks` times; then it escalates to its parent. Failed attempts count against the node’s budget | 3 | MUST | R |
| DC-86 | A failure is never made to disappear by relaxing the goal or a constraint. Only the requester can relax either (DC-06) | 1 | MUST | A |
| DC-87 | An escalation follows VIII.5: failure, evidence, attempts, options with costs, pick | 3 | MUST | A |
| DC-88 | A failure that caused a re-decomposition leaves a one-line lesson in the record (VIII.7) | 5 | MUST | R |
| DC-89 | The agent MAY abandon a subtree early when no outcome of the remaining work can change the parent’s decision, recording the reason | 5 | MAY | R |
