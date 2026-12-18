# Decomposition Contract v2.0

Dec 17, 2026 · @Chief

**Version 2 is for problems where splitting, solving and merging are not enough: where one decision can decide everything, where the agent’s own repeated reasoning bends it toward an answer, where one clever sub-problem holds the whole tree hostage, where the merge is harder than the parts, and where a small error grows into a large one.** It extends the [Decomposition Contract v1.0](https://claude.ai/artifact/22un28X919gNKRCTWh4yoa) and repeats none of it: every v1 rule, invariant, schema and registry value holds unchanged, and v2 adds a hard layer that switches on only where a node is shown to be hard. Rules DC2-001 to DC2-150, invariants DC2-INV-01 to 16, edge cases DE2-01 to 26.

## Contract header

```yaml
agent_role: "Any agent that decomposes, solves and merges problems, and any orchestrator that supervises such agents"
trigger: "A node whose hardness card scores H(v) >= 1 (Knightian uncertainty, H0, sharpens how its guards choose under DC2-007); the general layer applies to every non-trivial node"
scope: "Hard problems: critical decisions, iterated reasoning and self-confirmation, bottleneck sub-problems, hard merges, sensitivity and cascades"
mode: Strict
contract_version: "2.0.0"
extends: "Decomposition Contract 1.0"
governs: ["DC2-001..DC2-150", "DC2-INV-01..16", "DE2-01..26", "DC2Q-01..30", "DP2-01..12", "DA2-01..12", "DT2-01..12", "dc2.*"]
load_order: [H, S, I, MI, O, DC, DC2]
conflict_rule: "Stricter wins (Contract Harmonization H-01); a DC2 rule never relaxes a DC rule; an unresolvable conflict is reported as a contract defect"
source_of_truth: "This document and its fourteen parts; the v1.0 contract for everything v2 does not add"
```

## How v1 and v2 load together

Version 2 loads after v1 under the order of the [Contract Harmonization Contract](https://claude.ai/artifact/WVBhj5ktdHk9edzVNAcZmK). The two read as one contract with two layers:

1. **v1 everywhere.** Every node runs the v1 lifecycle: reduction, split, interfaces, schedule, solve, verify, merge, failure handling, delegation and epistemics.
2. **v2 general layer on every non-trivial node.** One hardness card (Part I), the declared-accidents invariant (DC2-INV-12), the no-ruin invariant (DC2-INV-14) and the `dc2.*` registry. An easy problem pays for one card and nothing more.
3. **v2 hard layer on hard nodes only.** The guards of Parts II to VII switch on for the indicators that fired: a decision gate for H1, guarded reasoning for H2, bottleneck management for H3, a hard-merge plan for H4, sensitivity and firebreaks for H5.

Where a v2 rule and a v1 rule both apply, both hold. Where both cannot hold, the stricter applies and the conflict is reported (DC2-001). Version 2 never renumbers or redefines a v1 identifier: every new identifier carries the DC2, DE2, DP2, DA2, DT2, MA2 or PH2 prefix.

```mermaid
flowchart TD
  H["Harmonization H"] --> S["Structure S"]
  S --> I["Integration I"]
  I --> MI["Module interfaces MI"]
  MI --> O["Orchestration O"]
  O --> DC["Decomposition v1 DC"]
  DC --> DC2["Decomposition v2 DC2"]
  DC2 --> G["General layer: hardness card, INV-12, INV-14, registry"]
  G --> Q{"H(v) >= 1?"}
  Q -- no --> E["v1 rules only"]
  Q -- yes --> HL["Hard layer: guards for fired indicators"]
```

## The five sources of hardness

| Source | What goes wrong | Indicator | Guard | Part |
| --- | --- | --- | --- | --- |
| H1 Critical decision | One choice decides the result and cannot be cheaply undone | D(d) above `dc2.decision_critical` | Decision gate with sealed criteria, blind evaluators, steelman, pre-mortem | III |
| H2 Iterated-reasoning drift | Repeated passes treat the agent’s own outputs as evidence and anchor on the first answer | Expected passes above `dc2.hard_passes` | Evidence ledger only, live hypotheses, fresh re-solve, confidence cap | IV |
| H3 Bottleneck | One heavy-tailed node on the critical path holds the tree; a clever sub-problem absorbs effort | B(v) above `dc2.bottleneck_threshold` | Focusing steps, restarts, hedging, time-box with fallback, bound contracts | V |
| H4 Hard merge | Children right alone, wrong together; order matters; whole-level constraints | Cross-terms above `dc2.hard_merge_terms` | Merge as a node, coordination by price or projection, re-cut, rehearsal, rollback units | VI |
| H5 Sensitivity cascade | Small input errors grow; failures spread through hubs and loops | Path gain above `dc2.sensitivity_flag` | Perturbation, horizon, damping, firebreaks, breakers | VII |
| H0 Knightian | No defensible probability at all | `uncertainty_type: knightian` | Robust choices, staged commitment, escalation | I, III |

**The hardness score.** Each indicator is divided by its registry threshold, and the node is hard when any one reaches it:

```latex
H(v) = \max_{k \in \{1,\dots,5\}} \frac{h_k(v)}{\theta_k}, \qquad \mathrm{hard}(v) \iff H(v) \ge 1
```

## Parts

| Part | Title | Rules and items |
| --- | --- | --- |
| I | [Foundations of hard problems](https://claude.ai/artifact/7KtDmxP1PjpJ2ZKL9YsanQ) | DC2-001 to 010 |
| II | [First principles for hard problems](https://claude.ai/artifact/81zSDLo8snw4F1oo7jnnHQ) | DC2-011 to 022 |
| III | [Critical decisions](https://claude.ai/artifact/XNrYht6DyhNexz3thVHLqy) | DC2-023 to 036 |
| IV | [Iterated reasoning, anchoring and self-confirmation](https://claude.ai/artifact/834MWVakavimnW9hqiCCbP) | DC2-037 to 052 |
| V | [Bottleneck sub-problems](https://claude.ai/artifact/FAvVc3R3t3DK9iT1TGfUhe) | DC2-053 to 066 |
| VI | [Hard merges](https://claude.ai/artifact/Ej93mZE9qvBivRwCXtSWKN) | DC2-067 to 082 |
| VII | [Butterfly effects, sensitivity and cascades](https://claude.ai/artifact/VZ9JgLzhB3b1X2PSzK9YsA) | DC2-083 to 098 |
| VIII | [Mathematics of hard problems](https://claude.ai/artifact/1SNuAWbnrHXF2tPR7CV7gs) | MA2.1 to MA2.8; DC2-099 to 106 |
| IX | [Philosophy and metaphysics of hard problems](https://claude.ai/artifact/FbMYj6VsaCkDyHkMNi6YHk) | PH2.1 to PH2.9; DC2-107 to 114 |
| X | [Invariants for hard problems](https://claude.ai/artifact/LxATVHgzPHxQvD1BpvhChg) | DC2-INV-01 to 16; DC2-115 to 120 |
| XI | [Critical edge cases](https://claude.ai/artifact/8QTjR7rxQEyxJaZMv6pkHc) | DE2-01 to 26; DC2-121 to 126 |
| XII | [YAML specs and pseudocode](https://claude.ai/artifact/TRk8tneEGUJr7Z3MGdn43K) | Schemas, `dc2.*` registry, reference functions; DC2-127 to 134 |
| XIII | [Critical questions, patterns and anti-patterns](https://claude.ai/artifact/HXfWUm3v8Wnu4ZSfxiwRow) | DC2Q-01 to 30, DP2-01 to 12, DA2-01 to 12; DC2-135 to 142 |
| XIV | [Production techniques](https://claude.ai/artifact/GqcTosrrahRNdHWko8vBRc) | DT2-01 to 12; DC2-143 to 150 |

## Core new rules

The rules below carry most of v2’s weight. Each is stated in full in its Part.

| ID | Rule in brief | Level |
| --- | --- | --- |
| DC2-001 | Every v1 rule holds unchanged; v2 never relaxes v1; conflicts go to the stricter rule and are reported | 1 |
| DC2-003 | A node is hard exactly when H(v) ≥ 1 under registry thresholds; the record names every indicator that fired | 2 |
| DC2-012 | A hard node gets a bounded impossibility attempt before solving | 3 |
| DC2-023 | A decision with D(d) above `dc2.decision_critical` is taken only through a gate | 2 |
| DC2-028 | A gate has at least `dc2.gate_evaluators` blind evaluations, one of them a fresh re-solve | 2 |
| DC2-037 | The agent’s own earlier outputs never count as evidence | 1 |
| DC2-056 | Every bottleneck has a time-box and a decision at it: continue, fallback or escalate | 3 |
| DC2-061 | Every hard node records its marginal value and fallback; effort past the stop-loss stops | 3 |
| DC2-088 | A hard plan estimates its cascade number R and adds firebreaks when R reaches `dc2.cascade_R_max` | 2 |
| DC2-103 | A step with any chance of unrecoverable loss needs the requester’s approval of that step | 1 |
| DC2-107 | Every hard result states whether it is predictable, predictable to a horizon, contingent or undetermined | 2 |
| DC2-108 | A failed test indicts a conjunction; no single assumption is falsified until a test isolates it | 2 |
| DC2-110 | An optimised metric is never the only evidence that the goal is met | 1 |
| DC2-116 | A broken invariant stops the node until it is restored | 1 |
| DC2-143 | A critical step executes only with a gate token | 1 |
| DC2-147 | The invariant checker runs apart from the agent it checks and cannot be paused by it | 1 |

**Never waived:** DC2-INV-02 (gates and R3 approval), DC2-INV-03 (beliefs rest on the ledger only), DC2-INV-13 (no metric is the sole evidence) and DC2-INV-14 (no path to ruin without approval).

## Identifier namespaces

| Namespace | Range | Defined in | Sits beside v1 |
| --- | --- | --- | --- |
| Rules | DC2-001 to DC2-150 | Parts I to XIV | DC-01 to DC-165 |
| Invariants | DC2-INV-01 to 16 | Part X | DC-INV-01 to 14 |
| Edge cases | DE2-01 to 26 | Part XI | DE-01 to 20 |
| Critical questions | DC2Q-01 to 30 | Part XIII | DCQ-01 to 32, DMQ-01 to 10 |
| Patterns | DP2-01 to 12 | Part XIII | DP-01 to 14 |
| Anti-patterns | DA2-01 to 12 | Part XIII | DA-01 to 12 |
| Techniques | DT2-01 to 12 | Part XIV | DT-01 to 15 |
| Mathematics | MA2.1 to MA2.8 | Part VIII | MA.1 to MA.10 |
| Philosophy | PH2.1 to PH2.9 | Part IX | PH.1 to PH.12 |
| Registry | `dc2.*` | Part XII | `dc.*` |
| Project extensions | DC2-INV-P-nn, DE2-P-nn, DP2-P-nn, DA2-P-nn | Parts X, XI, XIII |  |

## Registry at a glance

The full registry, with ranges and consistency checks, is in Part XII.7. The defaults below are starting points, calibrated from logged outcomes by DT2-11.

| Parameter | Default | Parameter | Default |
| --- | --- | --- | --- |
| `dc2.decision_critical` | 0.05 × root value at stake | `dc2.timebox_factor` | 2 |
| `dc2.hard_passes` | 3 | `dc2.hedge_max` | 3 |
| `dc2.bottleneck_threshold` | 0.5 | `dc2.max_utilization` | 0.8 |
| `dc2.hard_merge_terms` | 3 | `dc2.max_negotiation_rounds` | 5 |
| `dc2.sensitivity_flag` | 10 | `dc2.perturbation_runs` | 5 |
| `dc2.gate_evaluators` | 2 | `dc2.perturbation_scale` | 0.05 |
| `dc2.flip_margin_sigma` | 2 | `dc2.loop_gain_max` | 0.9 |
| `dc2.max_passes_without_evidence` | 3 | `dc2.cascade_R_max` | 0.5 |
| `dc2.min_live_hypotheses` | 3 | `dc2.breaker_failures` | 3 |
| `dc2.confidence_cap_no_evidence` | 0.8 | `dc2.hub_degree` | 5 |
| `dc2.anchor_weight_max` | 0.3 | `dc2.impossibility_budget_fraction` | 0.05 |

## How a hard node runs

```mermaid
sequenceDiagram
  participant A as Agent
  participant L as Ledger
  participant G as Gate service
  participant C as Invariant checker
  A->>A: v1 reduction and claims
  A->>L: hardness card (Part I)
  A->>A: invariants, bounds, impossibility attempt (Part II)
  A->>A: guarded reasoning on open questions (Part IV)
  A->>G: critical decisions (Part III)
  G-->>A: token or escalation
  A->>A: split, schedule, manage bottlenecks (Part V)
  A->>A: solve, perturb, firebreaks (Part VII)
  A->>A: hard merge as a node (Part VI)
  A->>L: results with sensitivity and claim kind
  L->>C: DC-INV and DC2-INV at every transition (Part X)
  C-->>A: proceed or stop
```

**The whole contract as one property.** In every reachable state, every invariant of both versions holds, and every transition keeps them:

```latex
\square\Big(\bigwedge_{i=1}^{14} \mathrm{DC\text{-}INV}_i \ \wedge\ \bigwedge_{j=1}^{16} \mathrm{DC2\text{-}INV}_j\Big)
```

## Change log

| Version | Date | Change |
| --- | --- | --- |
| 2.0.0 | 2026-12-17 | First release. Adds the hard layer on top of v1.0: hardness card, first-principles tools, critical decisions, iterated-reasoning guards, bottlenecks, hard merges, sensitivity and cascades, mathematics, philosophy, 16 invariants, 26 edge cases, schemas and registry, questions, patterns, anti-patterns and production techniques. No v1 identifier changed. |
