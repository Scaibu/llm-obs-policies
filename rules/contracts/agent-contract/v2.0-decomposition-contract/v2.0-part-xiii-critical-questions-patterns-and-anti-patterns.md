# DC2 Contract · Part XIII · Critical questions, patterns and anti-patterns

Dec 17, 2026 · @Chief

**On a hard problem the right question asked at the right moment is worth more than another pass of reasoning; this Part lists the questions, the moves that work and the moves that quietly fail.** Version 1’s questions (DCQ-01 to 32, DMQ-01 to 10), patterns (DP-01 to 14) and anti-patterns (DA-01 to 12) stay in force; nothing here repeats them. Questions DC2Q-01 to DC2Q-30, patterns DP2-01 to DP2-12, anti-patterns DA2-01 to DA2-12. Rules DC2-135 to DC2-142. Part of the Decomposition Contract v2.0.

## XIII.1 Critical questions

Each question is asked at the moment named and answered in the record. A question whose answer is “unknown” is a finding, not a blank.

### Before splitting (hardness)

| ID | Question | When | Leads to |
| --- | --- | --- | --- |
| DC2Q-01 | Which one decision, node, merge or input could decide the whole result? | Card | I E2, E4 |
| DC2Q-02 | Which indicator fired, and what guard does it switch on? | Card | DC2-127 |
| DC2Q-03 | Is the uncertainty risk, ambiguity or Knightian, and how much evidence weighs behind the number? | Card | DC2-007, IX E8 |
| DC2Q-04 | What quantity does every allowed move preserve, and does the goal respect it? | Reduction | II E1 |
| DC2Q-05 | What would a proof that this is impossible look like, and where does it break? | Reduction | II.4 |
| DC2Q-06 | What are the lower and upper bounds on the answer and on the cost of finding it? | Reduction | II.3 |

### Before deciding

| ID | Question | When | Leads to |
| --- | --- | --- | --- |
| DC2Q-07 | If this is wrong, who can undo it, how fast and at what cost? | Every decision | III.2 |
| DC2Q-08 | How small a change in which input would flip the choice? | Every decision | III E3 |
| DC2Q-09 | What do we lose by waiting one step, and what could we learn in that step? | Critical decision | III E4 |
| DC2Q-10 | What result would make me choose differently, written before I look? | Gate | III.5 |
| DC2Q-11 | What is the strongest case for the option I lean against? | Gate | DP2-03 |
| DC2Q-12 | It is a year later and this failed: what is the most likely story? | Gate | III.5, DC2-136 |
| DC2Q-13 | Does this decision close options for every later decision in the sequence? | Sequences | III.8, III E8 |

### While reasoning

| ID | Question | When | Leads to |
| --- | --- | --- | --- |
| DC2Q-14 | What new external evidence entered since my last pass? | Every pass | DC2-INV-05 |
| DC2Q-15 | Am I adjusting from my first number instead of deriving it again? | Every estimate | IV.2 |
| DC2Q-16 | Which of my sources share an origin, and how many independent ones do I really have? | Before closing | IV E6 |
| DC2Q-17 | Which test would separate my live hypotheses, rather than support my favourite? | Every open question | IX E3 |
| DC2Q-18 | Would a fresh solve from the card alone reach the same answer? | Before closing | IV.5 |
| DC2Q-19 | Is my confidence rising because of evidence or because of repetition? | Every pass | IV.6 |

### On bottlenecks

| ID | Question | When | Leads to |
| --- | --- | --- | --- |
| DC2Q-20 | In what share of plausible runs is this node on the critical path? | Schedule | V E2 |
| DC2Q-21 | Does a long-running attempt get closer to finishing, or is a fresh start better? | Bottleneck | V E9 |
| DC2Q-22 | What does the root lose if this node gets a crude answer? | Split; time-box | V E8 |
| DC2Q-23 | What can the dependents start on now: a bound, a stub or a guess? | Bottleneck | V.6 |

### On merges

| ID | Question | When | Leads to |
| --- | --- | --- | --- |
| DC2Q-24 | Does the order of combining change the result? | Before merge | VI.2 |
| DC2Q-25 | Does a whole-level constraint bind several children at once? | Split | VI.4, PH2.7 |
| DC2Q-26 | Could each part be right and the whole wrong (Simpson, Condorcet, averaging)? | Before merge | VI.5 |
| DC2Q-27 | Which merged pieces can be undone separately? | Merge plan | VI.7 |

### On sensitivity and cascades

| ID | Question | When | Leads to |
| --- | --- | --- | --- |
| DC2Q-28 | Which input, changed by 5%, changes the answer most? | Before verification | VII.8 |
| DC2Q-29 | Where does a loop feed an output back into its own input, and what is its gain? | Plan commit | VII E8 |
| DC2Q-30 | If this node fails, how many others fail with it, and what stops the spread? | Plan commit | VII E6, E7 |

## XIII.2 Patterns

Each pattern is a move that works on hard problems, with the conditions under which it applies and the cost it pays.

| ID | Pattern | Use when | Move | Cost |
| --- | --- | --- | --- | --- |
| DP2-01 | Staged commitment | A critical decision can be split into a reversible first step and an irreversible later one | Commit the reversible part now; set the date and the evidence for the rest | Time to the full commitment |
| DP2-02 | Buy the option | Waiting has value (III E4) but stalls dependents | Pay a small cost to keep both options open (a feature flag, a reserved slot, a dual write) | The option’s price |
| DP2-03 | Steelman the option leaned against | Any gate | Write the strongest case for the runner-up, as its best advocate would; answer it or change the choice | One evaluation |
| DP2-04 | Fresh re-solve | Several passes on one question, or before closing a hard question | Solve again from the card alone, with no access to the trajectory, and compare | One solve |
| DP2-05 | Strong inference | Several live hypotheses | List them, design the test that would exclude some, pre-register predictions, run, update | Test design |
| DP2-06 | Outside view first | Estimating time, cost or chance of success | Start from the base rate of the reference class, then adjust for specifics; record both | Finding the class |
| DP2-07 | Hedge with diversity | A bottleneck with a decreasing hazard rate | Run up to `dc2.hedge_max` different methods; keep the first verified result | k times compute while running |
| DP2-08 | Restart on schedule | A heavy-tailed search with no good cutoff known | Restart on a Luby schedule with fresh seed or order | Lost partial work |
| DP2-09 | Bound contract | Dependents wait on a bottleneck | Publish a bound or type of the output first, as a versioned interface | Risk the bound is wrong |
| DP2-10 | Coordinate by price | A shared constraint binds several children | Give each child a price for the shared resource; adjust it until the constraint holds | Negotiation rounds |
| DP2-11 | Re-cut instead of merge | A merge is hard because the seam cuts strong coupling | Move the seam so the coupled parts share one owner; redo the split | Rework of the split |
| DP2-12 | Firebreak | A hub or loop can spread failure | Add a breaker, bulkhead, rate limit or damping at the seam | Throughput at the seam |

## XIII.3 Anti-patterns

Each anti-pattern is a move that looks reasonable and quietly fails on hard problems. The signature is how to recognise it in the record.

| ID | Anti-pattern | Signature | Why it fails | Remedy |
| --- | --- | --- | --- | --- |
| DA2-01 | Echo chamber | Confidence rises over passes with no new ledger entries | Own outputs counted as evidence (IV.1) | DC2-INV-03, DP2-04 |
| DA2-02 | Anchored estimate | Later estimates stay within a few percent of the first, whatever the evidence | Adjustment from the anchor is too small (IV.2) | Re-derive; cap anchor weight |
| DA2-03 | Ruling hypothesis | One hypothesis live; tests chosen that it predicts | Confirmation, not discrimination (PH2.5) | DC2-INV-04, DP2-05 |
| DA2-04 | Fragile winner | Chosen option wins by less than the noise in its inputs | Choice flips under small error (III E3) | Gate; buy information |
| DA2-05 | Clever-problem sink | Effort on one node grows while the root’s value does not | Interest drives effort, not value (V.8) | Value ceiling, time-box |
| DA2-06 | Straggler blindness | Parent estimated from children’s mean time | The parent waits for the slowest (VIII E2) | Expected maximum; hedge |
| DA2-07 | Average the answers | Conflicting child results averaged into one | The average may satisfy no child’s constraints (VI.5) | Coordinate or select |
| DA2-08 | Silent merge order | Results combined in arrival order | Order changes the result when merge is not associative or commutative | Declare order (DC2-INV-08) |
| DA2-09 | Metric worship | Optimised metric is the only acceptance test | Goodhart: selection finds the noise (IX E4) | DC2-INV-13 |
| DA2-10 | Forecast past the horizon | A point prediction beyond the predictability horizon | Errors grow exponentially (VII E4) | Scenarios; state the horizon |
| DA2-11 | Unbroken feedback loop | An output feeds its input with loop gain near or above 1 | Small errors grow without limit (VII E8) | Damping; breaker |
| DA2-12 | Ruin for expected value | A repeated step with positive mean and a chance of total loss | Time average is minus infinity (VIII E6) | DC2-INV-14; Kelly sizing |

## XIII.4 Choosing a pattern

```mermaid
flowchart TD
  A["Hard node: which indicator fired?"] --> H1{"H1 critical decision"}
  A --> H2{"H2 repeated reasoning"}
  A --> H3{"H3 bottleneck"}
  A --> H4{"H4 hard merge"}
  A --> H5{"H5 sensitivity"}
  H1 --> D1["Can it be staged? DP2-01"]
  D1 -- no --> D2["Can the option be bought? DP2-02"]
  D2 --> D3["Gate with steelman DP2-03"]
  H2 --> R1["Strong inference DP2-05"]
  R1 --> R2["Fresh re-solve DP2-04"]
  H3 --> B1{"Hazard decreasing?"}
  B1 -- yes --> B2["Hedge DP2-07 and restart DP2-08"]
  B1 -- no --> B3["Checkpoint; bound contract DP2-09"]
  B2 --> B3
  H4 --> M1{"Coupling across the seam strong?"}
  M1 -- yes --> M2["Re-cut DP2-11"]
  M1 -- no --> M3["Coordinate by price DP2-10"]
  H5 --> S1["Firebreak DP2-12"]
```

**Anti-pattern detection from the record.**

```mermaid
flowchart LR
  T["reasoning_trace"] --> E1["confidence up, no new evidence: DA2-01"]
  T --> E2["estimates within anchor band: DA2-02"]
  T --> E3["one live hypothesis: DA2-03"]
  DR["decision_record"] --> E4["margin below noise: DA2-04"]
  BP["bottleneck_plan"] --> E5["effort over value ceiling: DA2-05"]
  MS["hard_merge_spec"] --> E7["mean of conflicting results: DA2-07"]
  MS --> E8["no declared order with defect: DA2-08"]
  SR["sensitivity_report"] --> E10["horizon exceeded: DA2-10"]
  FS["firebreak_spec"] --> E11["loop gain over limit: DA2-11"]
```

## XIII.5 Critical equations

**E1 Outside view with a validity cap (complements IV E6).** When the variances that IV E6 needs cannot be estimated, the agent still starts from the reference-class rate p₀, and caps the weight w on this case’s evidence by how well such evidence predicted outcomes in the past (its validity r), never by how vivid it is:

```latex
\hat{p} = p_0 + w\,(p_{\mathrm{case}} - p_0), \qquad w = r_{\mathrm{evidence,\ outcome}} \in [0, 1]
```

**E2 Choosing a pattern by net gain.** For a hard node with fired indicators F, each candidate pattern p of XIII.2 removes some expected loss ΔLₖ(p) on indicator k at a cost cₚ (its Cost column). The agent applies the pattern with the largest net gain, and none when no gain is positive (XIII.4):

```latex
p^{*} = \arg\max_{p}\ \Big[\sum_{k \in F} \Delta L_k(p) - c_p\Big], \qquad \text{apply } p^{*} \iff \sum_{k \in F} \Delta L_k(p^{*}) > c_{p^{*}}
```

**E3 Checking a bound contract (DP2-09).** Each child i promises an output inside a box Bᵢ = \[lᵢ, uᵢ\]. The parent’s constraint g(y) ≤ 0 is safe to merge without seeing the exact outputs only if it holds over the whole product of boxes; when g is monotone in each output, checking the 2ⁿ corners (or the one worst corner) is enough:

```latex
\max_{y \in B_1 \times \cdots \times B_n} g(y) \ \le\ 0 \ \Rightarrow\ \text{merge is safe for every promised output}
```

**E4 Detecting an echo chamber.** Over a window of passes, the rise in stated confidence explained by new evidence is compared with the observed rise. A residual far above zero is DA2-01:

```latex
\Delta c_{\mathrm{obs}} = c_{t} - c_{t-w}, \qquad \Delta c_{\mathrm{ev}} = \Phi(\pi_0, \mathcal{L}_t) - \Phi(\pi_0, \mathcal{L}_{t-w}), \qquad \mathrm{echo} = \Delta c_{\mathrm{obs}} - \Delta c_{\mathrm{ev}} > 0
```

**E5 Detecting an anchor.** If later estimates x₁ to xₙ regress on the first value x₀ with slope β near 1 while the evidence moved, the estimates are anchored:

```latex
x_i = \alpha + \beta\,x_0 + \gamma\, e_i + \epsilon_i, \qquad \beta \ge 1 - \texttt{dc2.anchor\_weight\_max} \ \wedge\ \gamma \approx 0 \Rightarrow \text{DA2-02}
```

**E6 Detecting the clever-problem sink.** Effort spent on node v grows faster than the expected contribution of v to the root:

```latex
\frac{d\,\mathrm{effort}_v}{dt} > 0 \ \wedge\ \frac{d}{dt}\Big[P(\mathrm{success}_v)\cdot \mathrm{MV}(v)\Big] \approx 0 \ \Rightarrow\ \text{DA2-05}
```

## XIII.6 Rules

| ID | Rule | Level | Mode | Check |
| --- | --- | --- | --- | --- |
| DC2-135 | For each hard node, the critical questions for its fired indicators are answered in the record at the moments XIII.1 names; “unknown” is recorded as an answer with its consequence | 3 | MUST | R |
| DC2-136 | Every gate adds a pre-mortem (DC2Q-12) to the steelman of III.5 step 3, and the closing record states how the chosen option answers the strongest failure story and the steelman, or why it accepts them | 2 | MUST | R |
| DC2-137 | After the remedy for an anti-pattern is applied, the signature that found it (XIII.3, E4 to E6) is run again and recorded; the node resumes only when the signature no longer fires or the remaining match is shown to be false | 3 | MUST | R |
| DC2-138 | The checker scans the records for the anti-pattern signatures of XIII.3 (E4 to E6 where they apply); a match stops the node until the remedy is applied or the match is shown to be false | 2 | MUST | V |
| DC2-139 | A pattern applied is recorded with its ID and the condition that made it apply; a pattern applied outside its condition is a defect | 4 | MUST | R |
| DC2-140 | Results that conflict are never averaged unless the merge spec shows the average satisfies every child’s constraints (DA2-07) | 2 | MUST | V |
| DC2-141 | A project MAY add patterns DP2-P-nn and anti-patterns DA2-P-nn, each with condition, move or signature, and cost or remedy | 5 | MAY | R |
| DC2-142 | The agent MAY skip a critical question whose indicator did not fire, recording that it was skipped and why | 5 | MAY | R |
