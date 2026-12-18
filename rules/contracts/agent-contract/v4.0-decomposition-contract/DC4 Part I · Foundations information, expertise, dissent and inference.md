# DC4 Contract · Part I · Foundations: information, expertise, dissent and inference

Contract version 4.1.0 · 2026-12-18

**Every answer is the product of the information an agent holds, the inferences it draws from it, and the judgment that selects one answer among candidates. Versions 1 to 3 split, guard and search, but silently assume the facts are right, the right minds are present, inference is sound and the selector never discards the true answer; version 4 removes those four assumptions.** This part defines the epistemic card, the five wrongs, the knowledge position of a node, the epistemic loop and the error budget on which every later part of v4 builds, in Rules DC4-001 to DC4-012, and DC4-249 to DC4-252 added in 4.1.

## I.1 What v4 adds, and how the four versions load

Version 1 handles size, version 2 hardness at a point, version 3 generation and selection. Version 4 handles knowing: what must be known, who knows it, how sure anyone can be, and how a correct answer the majority rejects survives until it is tested.

| Item | v1 | v2 | v3 | v4 |
| --- | --- | --- | --- | --- |
| Rules | DC-01 to DC-165 | DC2-001 to DC2-150 | DC3-001 to DC3-210 | DC4-001 to DC4-248 |
| Invariants | DC-INV-01 to 14 | DC2-INV-01 to 16 | DC3-INV-01 to 18 | DC4-INV-01 to 18 |
| Edge cases, blind spots | DE-01 to 20 | DE2-01 to 26 | DE3-01 to 40, BS3-01 to 24 | DE4-01 to 40, BS4-01 to 24 |
| Registry | `dc.*` | `dc2.*` | `dc3.*` | `dc4.*` |

v4 also adds questions DC4Q-01 to 30, patterns DP4-01 to 14, anti-patterns DA4-01 to 14, techniques DT4-01 to 12, mathematics MA4.1 to 12 and philosophy PH4.1 to 10. Load order is `[H, S, I, MI, O, DC, DC2, DC3, DC4]`. When rules of several versions apply, all hold. When they cannot all hold, the stricter wins under H-01 and the conflict is reported as a contract defect (DC4-001).

```mermaid
flowchart TD
  DC["v1 DC: size, split, solve, merge"] --> DC2["v2 DC2: hardness at a point"]
  DC2 --> DC3["v3 DC3: generation, search, selection"]
  DC3 --> DC4["v4 DC4: information, expertise, dissent, inference"]
  DC4 --> N["Non-trivial node"]
  N --> HC["Hardness card, v2"]
  N --> SC["Search card, v3"]
  N --> EC["Epistemic card K1 to K5, v4"]
  HC --> G["v2 gates and v3 panels apply as before"]
  SC --> G
  EC --> Q{"K of v at least 1?"}
  Q -- no --> R["v1 to v3 rules only, card kept in the record"]
  Q -- yes --> L["Epistemic layer and loop, I.6"]
  L --> K1["K1 information gap: Parts II, III, IV"]
  L --> K2["K2 expertise gap: Parts VIII, IX"]
  L --> K3["K3 contested answer: Parts X, XI"]
  L --> K4["K4 inference-heavy: Parts V, VI, VII"]
  L --> K5["K5 degraded information: Parts IV, V, XVI"]
  L --> H{"K at least 3, or a v2 critical decision?"}
  H -- yes --> V["Evidence ledger checked by an independent verifier"]
  H -- no --> W["Ledger kept, record checks only"]
```

## I.2 The four hidden assumptions and the five wrongs

| Assumption in v1 to v3 | Where it hides | Wrong it causes when false | v4 response |
| --- | --- | --- | --- |
| The facts on the card are right and complete | v1 II.4 treats unknowns as already listed | Wrong information | II, III, IV |
| The assigned agents are competent | v1 IX assigns by plan shape, not competence | Wrong people | VIII, IX |
| Inference from true facts is sound | v1 L.2 names kinds of reasoning, gives no error rates | Wrong inference | V, VI, VII |
| The selector rejects only wrong answers | v3 IX guards acceptance of exploits, not rejection of a true outlier | Wrong rejection, wrong acceptance | X, XI |

| Wrong | Definition | Typical cause | Primary invariants |
| --- | --- | --- | --- |
| Wrong information | A load-bearing fact is false, stale, missing or counted twice | One source, circular reporting, stale model memory | DC4-INV-01, 02 |
| Wrong inference | True facts, false conclusion | Base-rate neglect, correlation read as cause, long chains | DC4-INV-03, 04 |
| Wrong people | Expert absent, wrong expert, expert ignored or obeyed blindly | Delegation by availability, credential over record | DC4-INV-05, 06, 17 |
| Wrong rejection | A correct answer is dismissed | Consensus prior, correlated majority, no mechanism yet | DC4-INV-07, 15 |
| Wrong acceptance | A crank claim or a confident error is accepted | Fluency, authority, sycophancy to the requester | DC4-INV-08, 16 |

Wrong rejection and wrong acceptance are the two error rates of one selector: at fixed test power, lowering one raises the other (Part X sets the threshold). Versions 1 to 3 priced only wrong acceptance, so a system built on them drifts toward consensus: every rejection of an unusual answer looks safe and its cost is never booked.

**E1 Expected loss of the five wrongs.** Avoidable loss sums each wrong’s chance times its cost; the layer pays when the reduction it buys exceeds its price:

```latex
L(v) = \sum_{w \in W} p_w(v)\, C_w(v), \qquad W = \{\mathrm{info}, \mathrm{inf}, \mathrm{people}, \mathrm{rej}, \mathrm{acc}\}, \qquad \text{run layer} \iff \sum_{w \in W} \big(p_w^{\mathrm{off}} - p_w^{\mathrm{on}}\big) C_w \ \ge\ \mathrm{cost}_{\mathrm{epi}}(v)
```

The agent books C\_rej as carefully as C\_acc; when the correct answer would be a breakthrough, C\_rej dominates and the heterodox floor of Part X is cheap insurance.

## I.3 The epistemic card

Every non-trivial node carries an epistemic card beside its hardness and search cards. Each indicator is 0 or 1, decidable from the record.

| Code | Indicator | Fires when | Example |
| --- | --- | --- | --- |
| K1 | Information gap | A load-bearing requirement (Part II) is open, or held below the grade it needs (v1 X.3) | A vendor’s current rate limit, unchecked this quarter |
| K2 | Expertise gap | No assigned agent has at least `dc4.expert_min_track` resolved domain claims with posterior reliability at least `dc4.expert_min_reliability` | A legal question held by coding agents |
| K3 | Contested answer | A live candidate contradicts consensus, a strong prior (below 0.1 or above 0.9), an authority or the requester’s belief | The best hypothesis rejects the requester’s favoured cause |
| K4 | Inference-heavy | The answer is a cause, diagnosis, attribution, forecast or intent, or its derivation has more than one inferential step | “Why did conversion fall in March?” |
| K5 | Degraded information | A load-bearing source is past its half-life, single-channel, of unknown independence, or open content that may carry injected text | Three posts quoting one press release |

**E2 The trigger.** The card’s score is the count of indicators that fired; the layer is on at one, and heavy at three or on a v2-critical decision:

```latex
K(v) = \sum_{k=1}^{5} K_k(v), \qquad \mathrm{epistemic}(v) \iff K(v) \ge 1, \qquad \mathrm{heavy}(v) \iff K(v) \ge 3 \ \lor\ \big(K(v) \ge 1 \land D(d) > \texttt{dc2.decision\_critical}\big)
```

A sum of flags, not a weighted score, because each indicator opens a different failure channel whose guards do nothing for the others (routing in I.1). The threshold is one because an indicator fires only when a wrong has non-negligible probability on a load-bearing claim, and one channel’s guards cost far less than the loss they prevent (E1, E7).

## I.4 First principles: information, inference, judgment

An answer is right only if the information is right, the inference valid, and the selection picks what the inference supports. Write ε\_I = P(a load-bearing fact is wrong), ε\_N = P(the inference fails, given right facts), ε\_S = P(the selection fails, given right facts and valid inference).

**E3 The error identity.** The chance of a correct answer factorises over the three legs, and by the union bound the error is at most the sum of the leg errors:

```latex
P(\mathrm{correct}) = (1 - \varepsilon_I)(1 - \varepsilon_N)(1 - \varepsilon_S), \qquad P(\mathrm{wrong}) = 1 - P(\mathrm{correct}) \ \le\ \varepsilon_I + \varepsilon_N + \varepsilon_S
```

The agent holds a total error budget ε and splits it across the legs before work starts. An answer right by luck through a wrong inference is scored as an inference failure, because it will not transfer.

**E4 Optimal split of the error budget.** If halving a leg’s error costs a constant k\_j (each bit of reliability costs the same), the cost of leg j is k\_j ln(1/ε\_j); minimising total cost subject to the budget gives each leg an error share proportional to its price:

```latex
\min_{\varepsilon_I, \varepsilon_N, \varepsilon_S} \sum_{j} k_j \ln\frac{1}{\varepsilon_j} \ \ \text{s.t.}\ \ \sum_j \varepsilon_j = \varepsilon \quad \Longrightarrow \quad -\frac{k_j}{\varepsilon_j} + \lambda = 0 \quad \Longrightarrow \quad \varepsilon_j^{*} = \varepsilon \, \frac{k_j}{\sum_i k_i}
```

Worked case: ε = 0.05, costly information (k\_I = 3: field data, consults), cheap inference and selection (k\_N = k\_S = 1: a second derivation, a held-out check). Then ε\_I = 0.03, ε\_N = 0.01, ε\_S = 0.01. Tolerate error where reliability is dearest, buy tight checks where they are cheap. A plan that spends everything on facts and then infers once, unchecked, violates this split.

## I.5 The knowledge position of a node

Every load-bearing claim keeps its knowledge position: holder (agent, person, source), type (observed, inferred, testimony or assumed, DC4-INV-12), credence (a probability, never 0 or 1, within `dc4.prior_floor`), grade (v1 X.3), source and retrieval time (DC4-INV-01), and the state of v1 X.1.

In the epistemic logic of Fagin, Halpern, Moses and Vardi (Reasoning About Knowledge, 1995), a group G has **distributed knowledge** of φ when φ follows from the pooled information of its members, even if no member knows φ alone.

**E5 Distributed knowledge.** With K\_i the accessibility relation of agent i, φ is distributed knowledge of G at world w when it holds in every world that no member can rule out:

```latex
(M, w) \models D_G\,\varphi \iff \forall w' : \Big( (w, w') \in \bigcap_{i \in G} \mathcal{K}_i \Big) \Rightarrow (M, w') \models \varphi
```

Two consequences follow. First, a group can hold the answer as distributed knowledge and still miss it: in the hidden-profile experiments of Stasser and Titus (1985), groups discussed mostly shared information, under-used what one member alone held, and chose worse than their pooled information supported. So every member posts its load-bearing private items to the ledger before seeing others’ conclusions (DC4-INV-11), and the agent computes the union. Second, if φ is not distributed knowledge of G, no discussion, vote or re-plan inside G can produce it; only acquisition (Parts III, IV) or a new member who holds it (Part VIII) can. This is the stuck team in formal shape: neither leader nor generalists know, and their union lacks the answer. K1 and K2 detect it; Part IX unsticks it.

## I.6 The epistemic loop

Every load-bearing claim passes seven stages; a stage may send it back, none may be skipped.

```mermaid
flowchart LR
  N["Need: requirement map, Part II"] --> A["Acquire: value-gated, Parts III and IV"]
  A --> V["Vet: provenance, independence, freshness, Part IV"]
  V --> I["Infer: log-odds, causal rung, calibration, Parts V to VII"]
  I --> D["Decide: sufficiency test and v2 gate, Part III"]
  D --> F["Defend: dissent kept, severe test, Parts X and XI"]
  F --> L["Learn: score confidences, update reputations, Parts VII and VIII"]
  L --> N
  I -->|"new gap found"| N
  F -->|"severe test failed"| I
  D -->|"no progress for dc4.stuck_window rounds"| X["Consult an expert or escalate, Parts VIII and IX"]
  X --> A
```

| Stage | Artefact | Gate before the next stage |
| --- | --- | --- |
| Need | Requirement map with flip tests | Decision frame and Type III check (Part II) |
| Acquire | Source records | Value exceeds `dc4.voi_margin` times cost; action gates passed (DC4-INV-09) |
| Vet | Evidence items with dependence groups | Provenance complete; content held as data (DC4-INV-13) |
| Infer | Prior, likelihood ratios, posterior, rung | DC4-INV-03, DC4-INV-04 |
| Decide | Decision with residual uncertainty | Sufficiency test of Part III, or fragility reported |
| Defend | Dissent records, severe tests | DC4-INV-07, DC4-INV-16 |
| Learn | Scored forecasts, expert records | DC4-INV-14 |

## I.7 Chains of facts and inferences

**E6 Chain reliability.** A conclusion on k facts of reliability r\_i and m steps of validity s\_j is right with at most the product, and each factor group must fit its error-budget leg:

```latex
P(\mathrm{chain}) = \prod_{i=1}^{k} r_i \prod_{j=1}^{m} s_j, \qquad \prod_{i=1}^{k} r_i \ \ge\ 1 - \varepsilon_I, \qquad \prod_{j=1}^{m} s_j \ \ge\ 1 - \varepsilon_N
```

Worked case: five facts at 0.95 and four steps at 0.9 give 0.774 × 0.656 = 0.51, a coin toss built from plausible links. There are two remedies. Re-grounding replaces a stretch of inference with an observation (measurement, test, primary record), resetting it to the observation’s reliability; it is mandatory after `dc4.max_inference_chain` steps. Redundancy adds an independent route: two routes of reliability P give 1 − (1 − P)^2 only if their errors are independent (v1 MA.4). Two derivations by one model from the same facts are not independent.

## I.8 The price of the layer

**E7 Cost of the epistemic layer.** A fixed floor (the card); once on, a map, ledger and report, each fired channel’s guards, and metered acquisition and consults under registry caps:

```latex
\mathrm{cost}_{\mathrm{epi}}(v) = c_{\mathrm{card}} + \mathbb{1}[K(v) \ge 1]\big(c_{\mathrm{map}} + c_{\mathrm{ledger}} + c_{\mathrm{rep}}\big) + \sum_{k=1}^{5} K_k(v)\, c_k + c_{\mathrm{acq}} + c_{\mathrm{cons}}, \quad c_{\mathrm{acq}} \le \texttt{dc4.max\_info\_share}\cdot B_v, \quad c_{\mathrm{cons}} \le \texttt{dc4.consult\_budget\_share}\cdot B_v
```

The acquisition cap holds until a decision checkpoint (Part III), the consult cap for the node (Part VIII). Both are metered apart from solving spend, so a node can neither hide an unbounded fact search inside solving nor starve its information leg to look efficient.

## I.15 Rules

| ID | Rule | Level | Mode | Check |
| --- | --- | --- | --- | --- |
| DC4-001 | Every v1, v2 and v3 rule and invariant holds unchanged and v4 relaxes none; a conflict goes to the stricter rule and is reported as a contract defect | 1 | MUST | A |
| DC4-002 | Every non-trivial node carries an epistemic card with K1 to K5 beside its hardness card and search card, and each indicator cites the record entries that set its value | 3 | MUST | R |
| DC4-003 | The epistemic layer is required exactly when K(v) is at least 1 (E2); the card is rescored when evidence, candidates, agents or the decision frame change, and an indicator is cleared only by a rescore citing the evidence that removed its condition | 2 | MUST | R |
| DC4-004 | Each fired indicator activates the parts routed to it in I.1; a heavy node (E2) has its evidence ledger checked by an independent verifier before its decision | 2 | MUST | V |
| DC4-005 | At an epistemic node the agent writes a total error budget and its split into information, inference and selection legs (E3, E4) before acquiring, with the reason for the split | 3 | MUST | R |
| DC4-006 | Every load-bearing claim records its knowledge position: holder, type, credence within `dc4.prior_floor`, grade, source, retrieval time and v1 X.1 state | 2 | MUST | R |
| DC4-007 | Before aggregation across agents, each posts its load-bearing private items to the ledger before seeing others’ conclusions; a conclusion that follows only from the pooled items is flagged as distributed knowledge and verified | 2 | MUST | V |
| DC4-008 | A load-bearing claim passes need, acquire, vet and infer before it supports a decision; a stage that sends it back is recorded, and no stage is skipped | 2 | MUST | R |
| DC4-009 | A chain longer than `dc4.max_inference_chain`, or whose E6 product is below its error-budget leg, is re-grounded in observation or matched by an independent derivation before bearing load; same-model rederivation does not count | 2 | MUST | V |
| DC4-010 | The report of an epistemic node states, for each of the five wrongs, what checked it, the result and the residual risk | 2 | MUST | A |
| DC4-011 | Acquisition and consult spend are metered apart from solving spend and stay within the caps of E7; crossing a cap requires a recorded checkpoint decision | 3 | MUST | R |
| DC4-012 | The agent MAY run the layer at a node with K(v) equal to 0 when E1 shows the avoidable loss exceeds its cost, as when it suspects a missed indicator, recording both numbers | 5 | MAY | R |
| DC4-249 | Every epistemic node records its joint card state: the escalation level of E8 from all three cards, each coupled pair of I.12.1 that fired with its extra duty met or open, and every card conflict with the step of the I.12.2 order that settled it; a conflict no step settles goes to the decision owner | 2 | MUST | R |
| DC4-250 | A parent’s epistemic indicators are at least the largest held by its load-bearing children (E11); the parent card lists each inherited flag with its child id and cannot clear it while the child holds it | 2 | MUST | R |
| DC4-251 | An indicator whose value changes twice within dc4.stuck\_window rounds is pinned at 1 (E12) until the node closes or a verifier records that the cause of the change is fixed | 3 | MUST | R |
| DC4-252 | When the escalation level rises, every acceptance, rejection and decision made at the node since the level last stood that high is re-examined under the new level’s duties before the next decision; when it falls, no ledger, dissent record or pin is deleted | 2 | MUST | V |
