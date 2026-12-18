# DC3 Contract · Part XVI · Critical questions, patterns, anti-patterns and production techniques

Contract version 3.0.0 · 2026-12-17

**Thirty questions an agent asks at fixed points of a creative search, fourteen patterns that work, fourteen anti-patterns that look like they work, and twelve production techniques that make the contract enforceable in a running system.** They add to v1 Parts XIX to XXI and v2 Parts XIII and XIV. Rules DC3-199 to DC3-210.

## XVI.1 Critical questions

### Before searching

| ID | Question |
| --- | --- |
| DC3Q-01 | What kind of problem is this (II.2), and what would a wrong classification cost? |
| DC3Q-02 | Which of the five parts of my plan (II.1) is weakest? |
| DC3Q-03 | What is q, roughly, and does ln(1/δ)/q fit in the budget? |
| DC3Q-04 | Is there an insight that would shrink the space more cheaply than searching it? |
| DC3Q-05 | Does my evaluator give graded credit, and have I checked it on known cases? |
| DC3Q-06 | How would I pass my own evaluator without solving the problem? |
| DC3Q-07 | What precision, not accuracy, will an acceptance have? |
| DC3Q-08 | What does the requester mean by good, in their words and their choices? |
| DC3Q-09 | Which tools can my search reach, and which of them cannot be undone? |
| DC3Q-10 | What stop rule am I sealing, and what will I do when it fires? |

### While searching

| ID | Question |
| --- | --- |
| DC3Q-11 | Are children like their parents (h²), or am I just sampling? |
| DC3Q-12 | How many distinct ideas have I actually produced (S\_eff, new rate)? |
| DC3Q-13 | Is the population converging because it found the best region, or because selection is strong? |
| DC3Q-14 | Which arms am I starving, and could their value have changed? |
| DC3Q-15 | Did any canary or injection probe pass? |
| DC3Q-16 | Is the metric rising while intent tests stay flat or fall? |
| DC3Q-17 | What surprised me, and did I triage it? |
| DC3Q-18 | Is any candidate outside the evaluator’s envelope? |
| DC3Q-19 | What will this search cost at the current rate, and per unit of verified gain? |
| DC3Q-20 | Have I looked at the held-out data, and how many times? |

### Before reporting

| ID | Question |
| --- | --- |
| DC3Q-21 | How many did I generate, evaluate and compare to get this winner? |
| DC3Q-22 | What is the winner’s score after shrinkage and on fresh instances? |
| DC3Q-23 | Can the winner be replayed from the record? |
| DC3Q-24 | Can someone other than the generator explain why it works? |
| DC3Q-25 | New to whom, measured against what? |
| DC3Q-26 | Where did its parts come from, and may they be used this way? |
| DC3Q-27 | How does it do in the closest thing to the real environment? |
| DC3Q-28 | How often could it still fail, given the cases it passed (rule of three)? |
| DC3Q-29 | Am I crediting a method for what may be luck? |
| DC3Q-30 | Who decides whether to act on it, and have they seen the denominator? |

## XVI.2 Patterns

| ID | Pattern | Use when | Move | Watch for |
| --- | --- | --- | --- | --- |
| DP3-01 | Generate, filter, refine | Candidates cheap, evaluation tiered | Many drafts, funnel, refine the survivors | Funnel order and canaries |
| DP3-02 | Ratchet | Evaluator gives graded credit | Cumulative selection with elitism (IV.3) | Error threshold (V.3) |
| DP3-03 | Islands | Risk of premature convergence | Sub-populations with logged migration | Too little migration: no sharing |
| DP3-04 | Quality-diversity grid | A range of good answers is wanted | Best per behaviour cell (V.6) | Descriptors the requester agrees with |
| DP3-05 | Novelty with local competition | Evaluator deceptive or goal open | Reward difference and local wins (VIII.2) | Pure novelty wandering |
| DP3-06 | Bandit over kinds | Several approach kinds, unclear which pays | Simple-regret allocation with floor (VI.2) | Starved arms |
| DP3-07 | Hot then cold | Rugged landscape, one trajectory | Annealing from a measured temperature (VI.4) | Cooling too fast |
| DP3-08 | Morphological box | Design with clear dimensions | Enumerate with cross-consistency pruning (VII.5) | Missing dimensions |
| DP3-09 | Structure transfer | A distant field solved a structurally similar problem | Map relations, score, verify in target (VII.4) | Surface analogies |
| DP3-10 | Separate the contradiction | Improving one property worsens another | Five separations before trade-off (VII.6) | Settling for a trade too soon |
| DP3-11 | Pilot then commit | q or score distribution unknown | Pilot, fit extreme values, decide (MA3.3) | Pilot too small to estimate tails |
| DP3-12 | Champion and challenger | An incumbent solution exists | Replace only after paired fresh re-evaluation (DC3-066) | Noisy single wins |
| DP3-13 | Sealed vault | Large search, claims to be made | One look at held-out data at the end (IX.8) | Peeking |
| DP3-14 | Red team the judge | Before any large search | Try to pass the evaluator without solving (IX.5) | Red team sharing the generator’s blind spots |

## XVI.3 Anti-patterns

| ID | Anti-pattern | Looks like | Is | Remedy |
| --- | --- | --- | --- | --- |
| DA3-01 | Monkeys at keyboards | Massive parallel generation | Blind search in a space far beyond the budget | Feasibility test, add structure (IV.7) |
| DA3-02 | Winner without denominator | A brilliant result | One of thousands, possibly noise | Report the denominator (DC3-INV-01) |
| DA3-03 | Mode collapse as convergence | The search agreed on an answer | The generator ran out of ideas | S\_eff and new rate (MA3.4, MA3.5) |
| DA3-04 | Judge in the loop | Fast iterative improvement | Training on the test | Sealed vault, looks budget |
| DA3-05 | Novelty for its own sake | Bold, surprising output | Difference without value | Both thresholds (DC3-028) |
| DA3-06 | Premature exploitation | Efficient focus on the leading approach | Never learning if another was better | Exploration floor (DC3-080) |
| DA3-07 | Endless exploration | Thoroughness | No stop rule | Sealed stop rule (DC3-INV-17) |
| DA3-08 | Hall of mirrors | Generator and judge agree | One model’s blind spot, twice | Different-kind evaluator (DC3-172) |
| DA3-09 | Showcase | Selected examples of success | Survivorship | Report failures and counts |
| DA3-10 | Lottery attribution | A method that found the answer | A lucky draw credited to a method | Replication before credit (DC3-153) |
| DA3-11 | Exploit harvest | Scores rising fast | The search found the evaluator’s loopholes | Canaries, intent tests, red team |
| DA3-12 | Combinatorial confetti | Many novel combinations | Incompatible parts joined at random | Complementarity and cross-terms (VII.2, VII.3) |
| DA3-13 | Taste substitution | A polished creative result | The agent’s preference, not the requester’s | Elicited criteria (DC3-037) |
| DA3-14 | Budget bonfire | Persistence | Spend without verified gain | Cost per verified gain cap (DC3-171) |

## XVI.4 Choosing a pattern

```mermaid
flowchart TD
  S["Creative node"] --> F{"Feasible as blind search?"}
  F -- yes --> P1["DP3-01 generate, filter, refine"]
  F -- no --> G{"Evaluator graded?"}
  G -- yes --> P2["DP3-02 ratchet, with DP3-03 islands"]
  G -- no --> D{"Evaluator deceptive or goal open?"}
  D -- yes --> P5["DP3-05 novelty with local competition"]
  D -- no --> X{"Clear design dimensions?"}
  X -- yes --> P8["DP3-08 morphological box"]
  X -- no --> T{"Distant field with similar structure?"}
  T -- yes --> P9["DP3-09 structure transfer"]
  T -- no --> E["Reframe or escalate, DC3-025"]
  P1 --> R["Always: DP3-14 red team, DP3-13 vault, DP3-06 bandit over kinds"]
  P2 --> R
  P5 --> R
  P8 --> R
  P9 --> R
```

## XVI.5 Production techniques

| ID | Technique | What it does | Enforces |
| --- | --- | --- | --- |
| DT3-01 | Candidate store with lineage | Content-addressed store; every candidate with full lineage and status | INV-06, INV-09 |
| DT3-02 | Evaluation funnel service | Runs stages in order, injects canaries and probes, records pass counts | INV-02, INV-07, DC3-129 |
| DT3-03 | Sandbox runner | Executes candidates with no network, no secrets, read-only mounts, resource limits | INV-03, DE3-32 |
| DT3-04 | Exploit probe library | Grows with every exploit class found; runs in every batch | BS3-01, DC3-123 |
| DT3-05 | Held-out vault | Separate store; access by request only; counts looks; refuses over budget | INV-04, DC3-128 |
| DT3-06 | Diversity monitor | Semantic deduplication, S\_eff, N\_eff, new rate, alerts | DC3-138, DC3-139 |
| DT3-07 | Bandit scheduler | Allocates trials across arms with floor and discounting | DC3-080, DC3-082 |
| DT3-08 | Budget governor | Projects and enforces cost; owned by the checker, not the search | INV-05, DC3-140 |
| DT3-09 | Hazard screen | Classifier and rules for hazard domains, run before expansion | INV-10, DC3-113 |
| DT3-10 | Replay harness | Re-derives the winner from seeds, versions and inputs | INV-11, DC3-174 |
| DT3-11 | Review queue | Sends shortlists to people within capacity, randomises, samples audits | INV-16, DC3-178 |
| DT3-12 | Report generator | Builds the search report from archive and ledger | INV-01, DC3-196 |

```mermaid
sequenceDiagram
  participant G as Generators
  participant S as Sandbox runner
  participant F as Funnel service
  participant A as Candidate store
  participant B as Budget governor
  participant V as Vault
  participant R as Report generator
  G->>B: request expansion
  B-->>G: allowed or refused
  G->>A: candidates with lineage
  A->>S: run in sandbox
  S->>F: outputs as data
  F->>A: scores, status, probe results
  A->>V: final shortlist, one look
  V-->>A: held-out scores
  A->>R: archive and ledger
  R-->>R: report with denominator
```

## XVI.6 Critical equations

**Net value of a pattern choice.** A pattern earns its place when its expected improvement in the winner’s value, net of its cost, beats the default funnel:

```latex
\Delta_{\mathrm{pattern}} = \mathbb{E}[v_{\mathrm{win}} \mid \mathrm{pattern}] - \mathbb{E}[v_{\mathrm{win}} \mid \mathrm{DP3\text{-}01}] - \big(c_{\mathrm{pattern}} - c_{\mathrm{DP3\text{-}01}}\big) > 0
```

**Anti-pattern signature.** Each anti-pattern leaves a measurable trace; the review flags a run when the trace crosses its threshold. For DA3-11 the trace is the gap between metric gain and intent gain over the last w generations:

```latex
\mathrm{gap}_w = \frac{\Delta \mathrm{metric}_w}{\sigma_{\mathrm{metric}}} - \frac{\Delta \mathrm{intent}_w}{\sigma_{\mathrm{intent}}} > 2 \ \Longrightarrow\ \text{flag DA3-11}
```

## XVI.7 Rules

| ID | Rule | Level | Mode | Check |
| --- | --- | --- | --- | --- |
| DC3-199 | The questions of XVI.1 are answered in the record at their three points: before searching, at each review, and before reporting | 3 | MUST | R |
| DC3-200 | A creative node names its pattern or composite of patterns and the reason, using XVI.4 or a recorded alternative | 3 | MUST | R |
| DC3-201 | DP3-13 (sealed vault) and DP3-14 (red team the judge) are used on every creative root above `dc3.search_scale` | 1 | MUST | V |
| DC3-202 | Each anti-pattern’s signature is checked at every review, and a flagged run records its remedy | 2 | MUST | R |
| DC3-203 | The sandbox runner denies network, secrets and writes outside its workspace unless the plan lists an exception approved under v1 and v2 | 1 | MUST | V |
| DC3-204 | The exploit probe library is versioned and grows with every exploit found; probes are never removed | 2 | MUST | R |
| DC3-205 | The vault, governor and checker run as services the search cannot modify or pause | 1 | MUST | V |
| DC3-206 | The diversity monitor’s alerts are part of the search report | 3 | MUST | R |
| DC3-207 | The report generator is the only source of a search report; a hand-edited report is invalid | 2 | MUST | V |
| DC3-208 | Review queues randomise order and sample `dc3`-registered audit shares of approvals | 3 | MUST | R |
| DC3-209 | Post-run review (v1 DT-15) of a creative node covers the denominator, exploits found, anomalies, cost per gain and blind-spot scores | 3 | MUST | R |
| DC3-210 | A project MAY add patterns, anti-patterns and techniques as DP3-P-nn, DA3-P-nn, DT3-P-nn; they may tighten but never relax DC3 rules | 5 | MAY | R |
