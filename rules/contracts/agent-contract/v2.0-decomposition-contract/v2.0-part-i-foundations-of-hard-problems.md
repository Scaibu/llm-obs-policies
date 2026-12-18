# DC2 Contract · Part I · Foundations of hard problems

Dec 17, 2026 · @Chief

**A hard problem is not a large easy problem: it is one where a single decision, a single node, a single merge or a single small error can decide the whole result, and where the agent’s own repeated reasoning becomes a source of error.** Version 2 finds those points and guards them, and adds nothing to nodes that do not need it. Rules DC2-001 to DC2-010. Part of the Decomposition Contract v2.0, which extends v1.0.

## I.1 What v2 adds, and how it loads with v1

Version 2 is an extension, not a replacement. Every rule of v1 (DC-01 to DC-165), every invariant (DC-INV-01 to DC-INV-14), every edge case (DE-01 to DE-20), question, pattern and technique stays in force exactly as written. Version 2 never repeats them: where it builds on one, it cites its ID.

| Item | v1 | v2 |
| --- | --- | --- |
| Rule IDs | DC-01 to DC-165 | DC2-001 to DC2-150 |
| Invariants | DC-INV-01 to 14 | DC2-INV-01 to 16 |
| Edge cases | DE-01 to 20 | DE2-01 to 26 |
| Critical questions | DCQ-01 to 32, DMQ-01 to 10 | DC2Q-01 to 30 |
| Patterns, anti-patterns | DP-01 to 14, DA-01 to 12 | DP2-01 to 12, DA2-01 to 12 |
| Production techniques | DT-01 to 15 | DT2-01 to 12 |
| Registry parameters | `dc.*` | `dc2.*` |
| Part labels | I to XXI, PH, MA, MM | I to XIV of v2, written with a 2 where they could be confused: PH2, MA2 |

Load order is `[H, S, I, MI, O, DC, DC2]`. DC2 is read after DC. When a DC rule and a DC2 rule both apply, both hold. When they cannot both hold, the stricter one wins under H-01, and the case is reported as a defect in the contract set (DC2-001).

**When v2 is active.** Version 2 has two layers. The general layer (this Part, the invariants that name all nodes, and the registry) applies to every non-trivial node. The hard layer (Parts III to VII and every rule marked *hard nodes*) applies only to a node whose hardness card says it is hard (I.3). An easy problem pays for one card and nothing else.

## I.2 Five sources of hardness

Version 1 handles size: a problem too big to solve in one piece is split until each piece is small. Version 2 handles the five things that make a problem hard even when every piece is small.

| Code | Source | What it looks like | Measured by | Part |
| --- | --- | --- | --- | --- |
| H1 | Critical decision | One choice decides most of the outcome and cannot be cheaply undone | Decision criticality (III E1), flip distance (III E3) | III |
| H2 | Iterated-reasoning drift | The agent reasons about the same question many times and its confidence rises with no new evidence; early guesses anchor later ones | Echo inflation (IV E1), entropy check (IV E2) | IV |
| H3 | Bottleneck node | One sub-problem, often the clever one, sits on the critical path with a heavy-tailed solve time and blocks everything behind it | Bottleneck index (V E1), criticality index (V E2) | V |
| H4 | Hard merge | Children are correct alone but couple so strongly that combining them is itself the hard problem | Interaction count (VI E1), cross-term density | VI |
| H5 | Sensitivity cascade | A small error, rounding, tie-break or default is amplified through the graph until it changes the root result | Condition number (VII E1), path gain (VII E3), reproduction number R (VII E6) | VII |

A sixth condition sharpens all five: **H0 deep uncertainty**, where no probability distribution over the relevant outcomes can be defended (Knightian uncertainty, PH2.3). Under H0 an expected value is not a valid basis for a choice (DC2-007).

## I.3 The hardness card

Every non-trivial node gets a hardness card after reduction (Part II of v1) and before it is split. The card scores each source and records which ones fired.

| Field | Meaning | Source |
| --- | --- | --- |
| `uncertainty_type` | `risk` (known distribution), `ambiguity` (a bounded family of distributions), `knightian` (none defensible) | DC2-007 |
| `reversibility` | R0 to R3 of the riskiest step in the node (III.2) | Part III |
| `criticality` | Birnbaum importance or expected loss share of the node in its root (E2, E4) | This Part |
| `decision_criticality` | Largest D(d) over the decisions the node will make | III E1 |
| `expected_passes` | How many reasoning passes the node is likely to need on one question | IV.6 |
| `bottleneck_index` | B(v) from V E1 | Part V |
| `merge_interactions` | Count of cross-terms the merge must satisfy | VI E1 |
| `sensitivity` | Estimated condition number or path gain from its inputs to the root | VII E1, E3 |
| `constrainedness` | κ from II E5 for search problems | Part II |
| `hard` | true when H(v) ≥ 1 (E1) | DC2-003 |
| `fired` | The indicators that made it hard | DC2-003 |

## I.4 Terms

| Term | Meaning |
| --- | --- |
| Hard node | A node whose hardness score is at least 1 (E1) |
| Criticality | How much the root’s chance of success depends on this node (E2) |
| Critical decision | A decision whose criticality D(d) exceeds `dc2.decision_critical` (III E1) |
| Reversibility class | R0 free to undo, R1 undo at a cost the agent can pay, R2 undo only by others or slowly, R3 cannot be undone (III.2) |
| Decision gate | A recorded stop before a critical decision, with pre-registered criteria and independent evaluation (III.5) |
| Trajectory | The ordered sequence of the agent’s own reasoning outputs on one question |
| Anchor | An early value or framing that later passes adjust from instead of re-deriving (IV.2) |
| Echo | The agent’s own earlier output treated as if it were new evidence (IV.1) |
| Fresh re-solve | Solving the question again from the card alone, with no access to the trajectory (IV.5) |
| Live hypothesis | A candidate answer not yet eliminated by a discriminating test (IV.5) |
| Bottleneck | A node with zero slack whose delay delays the root one for one (V.1) |
| Hedge | Running diverse methods on one node and taking the first verified result (V.4) |
| Cross-term | A constraint on the merged result that spans two or more children (v1 VII.5, VI E1 here) |
| Firebreak | A point in the graph where an error’s gain is forced below 1 (VII.6) |
| Path gain | The product of local sensitivities along a path in the graph (VII E3) |
| Predictability horizon | How far ahead a result can be trusted when errors grow exponentially (VII E5) |
| Ruin | A loss after which recovery is impossible: an absorbing bad state (MA2.7) |

## I.5 Lifecycle additions

Version 1’s lifecycle (I.4 of v1) is unchanged. Version 2 inserts one scoring step and three hard-only states.

```mermaid
stateDiagram-v2
  [*] --> carded
  carded --> reduced
  reduced --> scored: hardness card (DC2-002)
  scored --> ordinary: H(v) < 1
  scored --> hard: H(v) >= 1
  ordinary --> decomposed: v1 rules only
  hard --> guarded: guards chosen (DC2-006, DC2-008)
  guarded --> gated: critical decision reached
  gated --> guarded: gate closed with a decision record
  gated --> escalated: gate cannot close
  guarded --> decomposed
  decomposed --> rescored: input, plan or estimate changed
  rescored --> scored
  decomposed --> [*]
```

## I.6 Diagrams and critical equations

**Where each source of hardness is handled.**

```mermaid
flowchart TD
  N["Node after reduction"] --> HC["Hardness card"]
  HC --> Q{"H(v) >= 1?"}
  Q -- no --> V1["v1 rules only"]
  Q -- yes --> F["Fired indicators"]
  F --> H1["H1 critical decision: Part III gate"]
  F --> H2["H2 drift: Part IV evidence ledger and fresh re-solve"]
  F --> H3["H3 bottleneck: Part V time-box, hedge, restart"]
  F --> H4["H4 hard merge: Part VI merge as its own node"]
  F --> H5["H5 cascade: Part VII sensitivity and firebreaks"]
  F --> H0["H0 Knightian: robust and reversible choices only"]
```

**E1 The hardness score.** Each indicator hₖ is divided by its registry threshold θₖ. A node is hard when any one indicator reaches its threshold, so the score is a maximum, not a sum: one critical decision is enough to make a node hard, and many small concerns do not add up to one.

```latex
H(v) = \max_{k \in \{1,\dots,5\}} \frac{h_k(v)}{\theta_k}, \qquad \mathrm{hard}(v) \iff H(v) \ge 1
```

**E2 Criticality as Birnbaum importance.** Let G be the event that the root goal is met and Xᵥ the event that node v succeeds. The importance of v is how much the root’s chance of success moves between v succeeding and v failing. For a node on every success path of an AND tree it equals the chance that everything else succeeds; for one OR branch among several it is small.

```latex
I_B(v) = P(G \mid X_v) - P(G \mid \neg X_v) = \frac{\partial P(G)}{\partial p_v}
```

**E3 Global sensitivity of the root to a node.** Where the root’s value U depends on node outputs Xᵥ with uncertainty, the first-order Sobol index says what share of the variance of U is explained by v alone, and the total index adds every interaction v takes part in. A large gap between the two means v matters mostly through coupling, which is a sign of H4 or H5.

```latex
S_v = \frac{\operatorname{Var}\big(\mathbb{E}[U \mid X_v]\big)}{\operatorname{Var}(U)}, \qquad S_v^{T} = 1 - \frac{\operatorname{Var}\big(\mathbb{E}[U \mid X_{\sim v}]\big)}{\operatorname{Var}(U)}, \qquad S_v^T - S_v = \text{share through interactions}
```

**E4 Risk concentrates.** Let the expected loss at node v be its chance of being wrong times the loss to the root when it is: ℓ(v) = qᵥ·Lᵥ. In hard problems a few nodes carry most of the loss. The share carried by the top k nodes decides how many get guards:

```latex
\ell(v) = q_v L_v, \qquad \mathrm{share}(k) = \frac{\sum_{i=1}^{k} \ell_{(i)}}{\sum_{v} \ell(v)}, \qquad k^{*} = \min\{k : \mathrm{share}(k) \ge \texttt{dc2.loss\_share}\}
```

**E5 A guard pays when it removes more loss than it costs.** A guard g (a gate, a fresh re-solve, a hedge, a firebreak) lowers the chance of error at v from qᵥ to qᵥ′ at cost c(g):

```latex
\text{apply } g \text{ at } v \iff (q_v - q_v')\, L_v > c(g) \quad \text{or a MUST rule requires } g
```

**E6 Hardness is preserved upward.** If a child is hard because of H1 or H5, its parent cannot be easier on that axis: the parent’s decision criticality and sensitivity are at least the child’s scaled by how the child enters the parent. With αᵥ the weight of child v in the parent’s value:

```latex
h_{1,5}(\mathrm{parent}) \ge \max_{v \in \mathrm{children}} \alpha_v \, h_{1,5}(v)
```

So a hard leaf makes its ancestors at least partly hard, and rescoring runs upward (DC2-004).

## I.7 Rules

| ID | Rule | Level | Mode | Check |
| --- | --- | --- | --- | --- |
| DC2-001 | Every v1 rule, invariant and registry value holds unchanged on every node. A DC2 rule never relaxes a DC rule; where both cannot hold, the stricter applies and the conflict is reported as a contract defect | 1 | MUST | A |
| DC2-002 | Every non-trivial node gets a hardness card (I.3) after reduction and before it is split, and the card is kept in the decomposition record | 2 | MUST | R |
| DC2-003 | A node is hard exactly when H(v) ≥ 1 under E1 with thresholds from the `dc2.*` registry. The record names every indicator that fired | 2 | MUST | R |
| DC2-004 | The card is rescored when an input, the plan, an estimate or a child’s card changes, and rescoring propagates to ancestors (E6). A hard flag is cleared only by a rescore that shows H(v) < 1, never to save budget or time | 2 | MUST | R |
| DC2-005 | IDs follow the namespaces of I.1. A v1 ID is cited, never reused, renumbered or redefined | 6 | MUST | R |
| DC2-006 | For a hard root, nodes are ranked by expected loss (E4), and the top k\* receive the guards of Parts III to VII before any other node is guarded | 3 | MUST | R |
| DC2-007 | Each hard node states its uncertainty type. Expected-value choice is used only under `risk`; under `ambiguity` the agent uses minimax regret or robust satisficing (III E2, E6); under `knightian` it prefers reversible steps and option value (III.3) and states that no probability was used | 2 | MUST | R |
| DC2-008 | A guard that no MUST rule requires is applied only when E5 holds, and the record shows the estimate | 4 | MUST | R |
| DC2-009 | A hard node is delegated only with its hardness card in the brief, and the delegate returns an updated card with its result | 2 | MUST | R |
| DC2-010 | The agent MAY treat a node as hard when E1 says it is not, recording why | 5 | MAY | R |
