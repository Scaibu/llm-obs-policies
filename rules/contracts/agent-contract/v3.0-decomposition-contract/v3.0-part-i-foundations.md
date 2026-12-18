# DC3 Contract · Part I · Foundations of creative and combinatorial problem solving

Contract version 3.0.0 · 2026-12-17

**Version 3 governs the problems that cannot be solved by splitting and guarding alone: problems where the answer is not yet known to anyone, where the agent must generate many candidates and select among them, and where the size of the search, the power of the selection and the creativity of the generator decide the result.** It extends v1.0 and v2.0 and repeats neither. Rules DC3-001 to DC3-012. Part of the Decomposition Contract v3.0.

## I.1 What v3 adds, and how the three versions load

Version 1 handles size. Version 2 handles hardness at a point: one decision, one bottleneck, one merge, one small error. Version 3 handles generation: the problem has no known method, the agent produces candidates, and a selector turns many cheap guesses into one trusted answer. Every v1 and v2 identifier stays in force as written; v3 cites them and never redefines them.

| Item | v1 | v2 | v3 |
| --- | --- | --- | --- |
| Rules | DC-01 to DC-165 | DC2-001 to DC2-150 | DC3-001 to DC3-210 |
| Invariants | DC-INV-01 to 14 | DC2-INV-01 to 16 | DC3-INV-01 to 18 |
| Edge cases | DE-01 to 20 | DE2-01 to 26 | DE3-01 to 40 |
| Blind spots | none | none | BS3-01 to 24 |
| Questions | DCQ-01 to 32, DMQ-01 to 10 | DC2Q-01 to 30 | DC3Q-01 to 30 |
| Patterns, anti-patterns | DP-01 to 14, DA-01 to 12 | DP2-01 to 12, DA2-01 to 12 | DP3-01 to 14, DA3-01 to 14 |
| Techniques | DT-01 to 15 | DT2-01 to 12 | DT3-01 to 12 |
| Mathematics, philosophy | MA.1 to 10, PH.1 to 12 | MA2.1 to 8, PH2.1 to 9 | MA3.1 to 10, PH3.1 to 10 |
| Registry | `dc.*` | `dc2.*` | `dc3.*` |

Load order is `[H, S, I, MI, O, DC, DC2, DC3]`. When rules of two versions both apply, all hold. When they cannot all hold, the stricter wins under H-01 and the conflict is reported as a contract defect (DC3-001).

```mermaid
flowchart TD
  DC["v1 DC: size, split, solve, merge"] --> DC2["v2 DC2: hardness at a point"]
  DC2 --> DC3["v3 DC3: generation, search, selection"]
  DC3 --> SC["Search card on every non-trivial node"]
  SC --> Q{"C of v at least 1?"}
  Q -- no --> R["v1 and v2 rules only"]
  Q -- yes --> CL["Creative layer: regime choice, portfolio, population, evaluator panel, budget governor"]
  CL --> BS["Blind-spot checks BS3 run on every creative node"]
```

## I.2 Generation as the missing third mode

An agent can produce an answer in three ways. It can **derive** it (deduction from what is known), **retrieve or adapt** it (a solved relative, v1 VI.3), or **generate and select** it (propose candidates the agent does not yet know to be right, then filter). Versions 1 and 2 assume the first two dominate. Version 3 makes the third explicit, because generate-and-select has its own failure modes: the selector can be fooled, the generator can collapse onto a few ideas, the search can grow without bound, and the winner can be an artifact of how many were tried.

| Mode | Where the information comes from | Main risk | Governed by |
| --- | --- | --- | --- |
| Derive | Premises and rules | A false premise | v1 Parts II, XII |
| Retrieve or adapt | A verified relative | A false analogy | v1 VI.3, L.4 |
| Generate and select | The selector’s bits, applied to many guesses | Selecting noise or exploits | v3 |

The central fact of v3: in generate-and-select, **all the information about the answer comes from the selector**. A generator proposes; only an evaluator distinguishes. The number of bits a search needs is fixed by the size of the space and the size of the target (MA3.2); those bits must be paid for by evaluations, and an evaluator that can be fooled pays in counterfeit.

## I.3 The search card

Every non-trivial node gets a search card beside v2’s hardness card. Five indicators decide whether the creative layer switches on.

| Code | Indicator | Measured by | Threshold |
| --- | --- | --- | --- |
| C1 Open goal | No single acceptance test; many answers acceptable (v1 DE-08) | `goal_kind: open` | flag |
| C2 Novelty demand | Prior that a known method solves it, p0 | 1 - p0 | `dc3.novelty_prior` |
| C3 Search scale | Candidates the plan expects to generate, T | T | `dc3.search_scale` |
| C4 Selection pressure | Largest pool any single choice is made from, n | n | `dc3.selection_n` |
| C5 Self-generated candidates | Candidates written by the agent or a model, not drawn from a verified source | share s of candidates | `dc3.self_generated_share` |

```latex
C(v) = \max\left( \mathbb{1}[\mathrm{open}],\ \frac{1 - p_0}{\theta_{\mathrm{nov}}},\ \frac{T}{\theta_{T}},\ \frac{n}{\theta_{n}},\ \frac{s}{\theta_{s}} \right), \qquad \mathrm{creative}(v) \iff C(v) \ge 1
```

A node can be both hard (v2) and creative (v3). The two cards are independent: a critical decision among generated candidates gets both a decision gate (DC2-023) and a selection panel (Part IX).

## I.4 Terms

| Term | Meaning |
| --- | --- |
| Candidate | One proposed solution, partial or whole, with a lineage record |
| Generator | Any process that produces candidates: a model, a mutation operator, a recombination, a person |
| Evaluator | Any process that assigns a score or a pass to a candidate; never the generator of that candidate (DC3-INV-14) |
| Search space S | The set the generator can reach; its size is the count of distinct candidates |
| Target set A | The candidates that meet the goal; density q = size of A divided by size of S |
| Selection | Choosing which candidates survive, reproduce or win |
| Population | The candidates alive at one step of an iterative search |
| Archive | Every candidate ever evaluated, append-only (DC3-INV-09) |
| Regime | The method family chosen for a node: derive, adapt, search, evolve, create (Part II) |
| Exploit | A candidate that scores well on the evaluator without meeting the goal |
| Denominator | The number of candidates generated and evaluated behind a reported result (DC3-INV-01) |
| Novelty | Distance of a candidate from a declared reference set (Part VIII) |

## I.5 Lifecycle additions

The v1 lifecycle and v2’s hard layer stay. v3 inserts four stages at a creative node.

```mermaid
flowchart LR
  A["v1 reduce and frame"] --> B["Search card"]
  B --> C["Regime choice, Part II"]
  C --> D["Budget and stop rule declared, Part VI"]
  D --> E["Generate: operators, Part III and V and VII"]
  E --> F["Evaluate: funnel and exploit probes, Part IX"]
  F --> G{"Stop rule met?"}
  G -- no --> E
  G -- yes --> H["Select with curse correction and held-out check"]
  H --> I["v1 verify and merge, v2 gate if critical"]
  I --> J["Search report with denominator"]
```

Three stages are fixed before the first candidate is generated, because each one changes meaning once results are visible: the evaluator and its thresholds, the stop rule, and the held-out set. Fixing them later lets the result shape the test.

## I.6 Critical equations

**E1 Density and the hit probability.** With target density q and T independent draws, the chance that at least one draw hits, and the draws needed for confidence 1 - δ:

```latex
P_{\mathrm{hit}}(T) = 1 - (1-q)^{T} \approx 1 - e^{-qT}, \qquad T_{\delta} = \frac{\ln(1/\delta)}{-\ln(1-q)} \approx \frac{\ln(1/\delta)}{q}
```

This is v1’s portfolio formula (DP-06) applied to candidates instead of approaches. Its use in v3 is the second form: **search is affordable only when the budget exceeds ln(1/δ)/q**. For q = 10^-6 and δ = 0.05, that is about 3 million candidates.

**E2 Precision of an accepted candidate.** An evaluator with false-accept rate α and miss rate β, applied to candidates of density q. The share of accepted candidates that are real:

```latex
\pi = \Pr(\mathrm{real} \mid \mathrm{accepted}) = \frac{q(1-\beta)}{q(1-\beta) + \alpha(1-q)}
```

When q is much smaller than α, π is close to q/α and almost every acceptance is false. This is the base-rate trap of search at scale (BS3-04).

**E3 The creative-layer cost floor.** A creative node pays for its card, its evaluator and its report even when the search is small:

```latex
\mathrm{cost}(v) = c_{\mathrm{card}} + c_{\mathrm{eval\,setup}} + T \cdot (c_{g} + c_{e}) + c_{\mathrm{report}}, \qquad T \cdot (c_g + c_e) \le B_v
```

## I.7 Rules

| ID | Rule | Level | Mode | Check |
| --- | --- | --- | --- | --- |
| DC3-001 | Every v1 and v2 rule holds unchanged; v3 never relaxes either; a conflict goes to the stricter rule and is reported as a contract defect | 1 | MUST | A |
| DC3-002 | Every non-trivial node carries a search card with the five indicators of I.3, beside its v2 hardness card | 3 | MUST | R |
| DC3-003 | A node is creative exactly when C(v) is at least 1 under registry thresholds; the card names every indicator that fired | 2 | MUST | R |
| DC3-004 | At a creative node the agent records which mode produced the answer (derive, adapt, generate and select); a generated answer is never reported as derived | 2 | MUST | A |
| DC3-005 | The evaluator, its thresholds, the stop rule and the held-out set are fixed and sealed in the ledger before the first candidate is generated | 1 | MUST | V |
| DC3-006 | Before search starts, the agent estimates q (or a range for it) and the trials T needed by E1; when T exceeds the budget, the plan changes regime or shrinks the space before searching | 2 | MUST | R |
| DC3-007 | Before search starts, the agent estimates the evaluator’s α and β and the precision π of E2; a plan whose predicted π is below `dc3.min_precision` adds an evaluation stage before searching | 1 | MUST | R |
| DC3-008 | Every creative node carries a budget cap and a cost meter enforced by a governor outside the search (DC3-INV-05) | 1 | MUST | V |
| DC3-009 | Every candidate has a lineage record: generator, operator, parents, seed, sources, time (DC3-INV-06) | 2 | MUST | R |
| DC3-010 | The search report of a creative node states the denominator: candidates generated, evaluated, passed at each stage and selected | 1 | MUST | A |
| DC3-011 | A node that is both hard and creative runs both layers; neither card exempts the node from the other’s guards | 2 | MUST | R |
| DC3-012 | The agent MAY skip the creative layer for a node with C(v) below 1 even when the goal is phrased as creative, and records why | 5 | MAY | R |
