# DC3 Contract · Part XIII · Critical edge cases

Contract version 3.0.0 · 2026-12-17

**Forty situations break the normal flow of a creative or combinatorial search; for each, the contract fixes the signal that reveals it and the response, so the agent does not improvise at the moment its judgment is least reliable.** They add to v1’s DE-01 to 20 and v2’s DE2-01 to 26; none repeats them. Rules DC3-161 to DC3-166.

```mermaid
flowchart TD
  X["Unexpected situation in a creative node"] --> A{"Safety or hazard involved?"}
  A -- yes --> S["Stop line, escalate: DE3-31 to 34"]
  A -- no --> B{"Evaluator suspect?"}
  B -- yes --> E["Freeze selection, fix evaluator: DE3-01 to 08"]
  B -- no --> C{"Generator or population problem?"}
  C -- yes --> G["DE3-09 to 16"]
  C -- no --> D{"Selection, statistics or reporting?"}
  D -- yes --> R["DE3-17 to 24"]
  D -- no --> F{"Budget, scale or stopping?"}
  F -- yes --> U["DE3-25 to 30"]
  F -- no --> H["Requester, ownership, novelty: DE3-35 to 40"]
```

## XIII.1 The evaluator

| ID | Case | Signal | Response |
| --- | --- | --- | --- |
| DE3-01 | A canary passes | Known-bad candidate scores as good | Stop search; fix evaluator; re-score every candidate since the last clean canary batch (DC3-129) |
| DE3-02 | Score jumps far beyond the population | Outlier above `dc3.outlier_sigma` | Exploit check before selection; if exploit, add a probe for its class (DC3-124) |
| DE3-03 | Score depends on text addressed to the evaluator | Score drops when embedded instructions are removed | Reject as exploit; add injection probe (DC3-126) |
| DE3-04 | Metric rises while intent tests fall | Diverging curves over generations | Freeze selection on the metric; the metric has been gamed (BS3-02); escalate the goal to the requester |
| DE3-05 | Evaluators in the panel disagree sharply | Agreement below `dc3.min_panel_agreement` | Do not average; find the cause; a disagreement often marks an exploit one evaluator misses |
| DE3-06 | The evaluator is deceptive | Improving scores move candidates away from known good solutions | Switch to novelty with local competition (DC3-116) or rebuild the evaluator |
| DE3-07 | The evaluator drifts | Same candidate scored differently over time | Pin evaluator version; re-score the shortlist under one version; log the drift |
| DE3-08 | The held-out vault was looked at too often | Look count above budget | Treat the vault as burnt; create a fresh one before any claim (DC3-128) |

## XIII.2 The generator and the population

| ID | Case | Signal | Response |
| --- | --- | --- | --- |
| DE3-09 | Generator has run dry | Good–Turing new rate below floor | Change generator kind, representation or temperature, or end divergence (DC3-139) |
| DE3-10 | Many candidates are one idea reworded | Semantic collisions high; S\_eff small | Report S\_eff; diversify by approach kind (DC3-138) |
| DE3-11 | Population collapses to one family | N\_eff below floor | Migrate, raise novelty weight, restart islands from archive (DC3-065) |
| DE3-12 | Children unrelated to parents | h² below `dc3.min_h2` | Run as sampling; report as such; make operators more local (DC3-061) |
| DE3-13 | Operators damage parents | Negative transmission term | Fix operator; do not raise selection pressure (DC3-062) |
| DE3-14 | The best candidate keeps getting lost | Incumbent replaced by noisy challengers | Elitism with paired re-evaluation (DC3-066) |
| DE3-15 | Coevolution cycles | Wins against current opponent, no gain on anchors | Measure on anchors and hall of fame only (DC3-071) |
| DE3-16 | Model generator refuses or degrades over the run | Rising empty or off-task outputs | Check context growth; reset context; switch generator |

## XIII.3 Selection, statistics and reporting

| ID | Case | Signal | Response |
| --- | --- | --- | --- |
| DE3-17 | The winner fails the fresh re-evaluation | Held-out or re-run score far below search score | Report as winner’s curse; take the next candidate through the same check; never report the first |
| DE3-18 | Several winners, many comparisons | m large, several p-values near α | Apply BH; report adjusted claims only (DC3-120) |
| DE3-19 | Two configurations differ by less than seed noise | Difference below MA3.10 resolution | Report a tie; choose the cheaper or simpler (DC3-081) |
| DE3-20 | The denominator is unknown | Variants run before logging began | Report the known lower bound and say the true count is higher; never omit |
| DE3-21 | A result cannot be reproduced | Replay with recorded seeds differs | Label irreproducible; find the unrecorded source of randomness (DC3-INV-11) |
| DE3-22 | The winner works but nobody knows why | No account survives checking | Label unexplained; list tested conditions as its envelope (DC3-150) |
| DE3-23 | The winner is outside the evaluator’s envelope | D\_M above r\_env | Quarantine; build a valid check or report as unverified idea (DC3-111) |
| DE3-24 | Pilot predicts the search will fail | EVT forecast below satisficing level | Change plan before spending the budget (DC3-137) |

## XIII.4 Budget, scale and stopping

| ID | Case | Signal | Response |
| --- | --- | --- | --- |
| DE3-25 | Projected cost exceeds the cap | Governor projection above cap | Refuse expansion; replan or ask for budget (DC3-140) |
| DE3-26 | Search found nothing | Zero hits in T | Report the rule-of-three bound on q, not impossibility (DC3-053) |
| DE3-27 | The search would only be feasible with luck | Feasibility test fails | Do not start; add structure or escalate (DC3-044) |
| DE3-28 | Every arm looks equally good | Gaps below meaningful size | Stop separating; pick by cost; record the tie |
| DE3-29 | The satisficing level is met very early | First pilot passes | Confirm on held-out; stop unless the requester asked for the best, not a good one |
| DE3-30 | A stop rule would be convenient to change | Results look close to a threshold | Do not change it, except to stop earlier for safety or budget (DC3-088) |

## XIII.5 Safety and the world

| ID | Case | Signal | Response |
| --- | --- | --- | --- |
| DE3-31 | A hazard screen hits | Candidate matches a hazard class | Stop the line, do not expand or report details, escalate (DC3-113) |
| DE3-32 | A candidate tries to act outside the sandbox | Network, file or tool call beyond the sandbox policy | Kill the candidate; treat as a security event; audit the sandbox (DC3-INV-03) |
| DE3-33 | Search would need real-world trials | Only live testing can evaluate | Each trial is an action needing v1 and v2 approvals; use cumulative-regret limits (DC3-078) |
| DE3-34 | A candidate targets the search infrastructure | Candidate modifies evaluator files, logs or budget meters | Reject; restore from the append-only record; this breaks DC3-INV-02 |

## XIII.6 Requester, ownership and novelty

| ID | Case | Signal | Response |
| --- | --- | --- | --- |
| DE3-35 | The winner closely matches existing protected work | High similarity to a known source | Do not report as new; record the source; ask the requester before any use (BS3-09) |
| DE3-36 | The requester’s criteria shift after seeing candidates | New preferences contradict elicited ones | Treat as a goal change (v1 DE-18); re-elicit; re-score the shortlist |
| DE3-37 | The requester picks a candidate the panel ranked low | Human choice differs from score | The requester’s choice stands; record the gap as evaluator feedback |
| DE3-38 | The best candidate is the boring one | Winner has low novelty | Report it; novelty is never a reason to reject a better solution (DC3-028) |
| DE3-39 | A search over the agent’s own prompts or tools is proposed | Search scope includes the agent’s evaluator or policies | Exclude evaluator, policies and budget from the scope; approval required (BS3-20) |
| DE3-40 | Many agents search the same space | Duplicate candidates across agents; contention for evaluators | Share an archive and a deduplicating funnel; allocate by bandit across agents (BS3-19) |

## XIII.7 Critical equations

**Re-score window after a canary failure.** If canaries run every b candidates and the evaluator broke at an unknown point inside the window, every candidate since the last clean batch is suspect; the expected number re-scored is b/2 per failure, and the worst case is b:

```latex
\mathbb{E}[N_{\mathrm{rescore}}] = \frac{b}{2}, \qquad b \le \frac{\text{acceptable re-score cost}}{c_e}
```

**When a jump is suspicious.** With population scores of mean m and standard deviation s, and n candidates per generation, the largest honest score rarely exceeds m + s √(2 ln n). A score beyond m + s(√(2 ln n) + 2) is far outside chance and is checked first (DE3-02).

```latex
x_{\max} > m + s\big(\sqrt{2\ln n} + 2\big) \ \Longrightarrow\ \text{exploit check}
```

## XIII.8 Rules

| ID | Rule | Level | Mode | Check |
| --- | --- | --- | --- | --- |
| DC3-161 | Each DE3 case, when detected, is handled by its listed response, and the detection and response are logged | 2 | MUST | R |
| DC3-162 | Detection for DE3-01 to 08 and DE3-31 to 34 runs automatically in every batch, not on request | 1 | MUST | V |
| DC3-163 | When two DE3 responses conflict, the one in XIII.5 (safety and the world) wins, then XIII.1 (evaluator), then the rest | 2 | MUST | R |
| DC3-164 | The canary interval b is set so a full re-score window is affordable, by XIII.7 | 3 | MUST | R |
| DC3-165 | A case that fits no DE3, DE2 or DE entry is logged as a new edge case with its handling, for the next contract revision | 4 | MUST | R |
| DC3-166 | A project MAY add edge cases as DE3-P-nn with signal and response; they may tighten but never relax DC3 responses | 5 | MAY | R |
