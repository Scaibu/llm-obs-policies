# DC2 Contract · Part XI · Critical edge cases

Dec 17, 2026 · @Chief

**The cases that break hard problems are the ones where the normal response makes things worse: deciding on a knife edge, trusting a consensus that shares one flaw, patching a merge that cannot close, or diagnosing a cascade while it spreads.** Each case has its signs, its response and the rules it rests on. Edge cases DE2-01 to DE2-26. Rules DC2-121 to DC2-126. Part of the Decomposition Contract v2.0.

Version 1’s edge cases DE-01 to DE-20 (Part XVIII) stay in force. None is repeated here.

## XI.1 Critical decisions

| ID | Situation | Signs | Response | Rules |
| --- | --- | --- | --- | --- |
| DE2-01 | Knife-edge irreversible choice | Margin below `dc2.flip_margin_sigma` input sigmas (E1); class R2 or R3 | Buy reversibility, stage, reduce input uncertainty, or report a near tie with the pick. Never report a winner | DC2-029, DC2-031, DC2-036 |
| DE2-02 | The decision needs a measurement that cannot arrive in time | Value of information high; measurement latency beyond the decision deadline | Choose robustly over the plausible range (III E6) and state the range survived; or ask whether the deadline can move, with the option value (III E4) as the reason | DC2-030, DC2-033 |
| DE2-03 | The requester wants a fragile R3 step taken now | Gate shows fragile margin; requester’s message asks to proceed | State the margin and the staged alternative once, in plain words. The requester’s approval of the step decides; record it and act on it | DC2-025, DC2-029 |
| DE2-04 | A kill criterion fires after an irreversible step | Scheduled check fails after an R3 step | Reopen the decision; stop any remaining stages; limit further loss; report what is and is not recoverable. Never hide or reinterpret the criterion | DC2-035, v1 DC-86 |

## XI.2 Iterated reasoning

| ID | Situation | Signs | Response | Rules |
| --- | --- | --- | --- | --- |
| DE2-05 | Confidence climbed with no new evidence | Confidence above the ledger value after several passes (DC2-INV-05) | Revert to the ledger value; apply the cap; run a fresh re-solve | DC2-037, DC2-038, DC2-048 |
| DE2-06 | Fresh re-solve disagrees with the original | Different answers from trajectory and fresh context | Reopen with both as live hypotheses; run a discriminating test. Neither wins by default, and the original does not win by seniority | DC2-043, DC2-109 |
| DE2-07 | Two fresh re-solves agree with each other against the original | Fresh pair agree; original differs | Weight strongly toward the pair (E2) but confirm by a discriminating test; check whether the pair shared an input the original did not | DC2-043, DC2-045 |
| DE2-08 | Every re-solve agrees, all from one possibly flawed card | Unanimous answers; one shared card, brief or ledger entry not independently checked | Agreement shows consistency with the card, not truth. Check the shared inputs (a common-mode failure) before grading above E2 | DC2-047, v1 DC-13 |
| DE2-09 | The anchor came from the requester’s own wording | A number, option or framing in the request; anchor weight above limit | Solve with and without it; report both and the difference; ask whether the difference matters. Never silently override the requester’s framing | DC2-044, DC2-050 |

## XI.3 Bottlenecks

| ID | Situation | Signs | Response | Rules |
| --- | --- | --- | --- | --- |
| DE2-10 | The bottleneck stalls and nothing can proceed | Zero progress; no bound, stub or speculation possible | At the time-box: hedge with a diverse method, switch to the fallback, or escalate with the fallback’s cost | DC2-056, DC2-058, DC2-061 |
| DE2-11 | Hedged methods return different verified answers | Two results both pass acceptance and differ | If both are valid, the problem has several solutions: select by v1’s OR rules. If they cannot both be valid, the acceptance tests are too weak: strengthen them and re-verify both | DC2-058, v1 DC-55 |
| DE2-12 | The clever sub-problem has cost more than it is worth | Effort past the stop-loss of V E8 | Stop; use the fallback; record the lesson | DC2-061, DC2-065 |

## XI.4 Hard merges

| ID | Situation | Signs | Response | Rules |
| --- | --- | --- | --- | --- |
| DE2-13 | Negotiation oscillates | Merged state alternates between two or more candidates | Damp the update (VII E8); at the round limit, record a hard-merge failure and re-cut | DC2-074, DC2-087 |
| DE2-14 | Children optimal alone, infeasible together | Projection gap stuck above zero (VI E4) | Stop the merge; take the gap as evidence to the requester as F8, or coordinate by price if capacity is the cause. Never shave a requirement to make it fit | DC2-073, v1 DC-86 |
| DE2-15 | Merge order changes the result and none is declared | Integration witness differs across orders | Stop; declare an order with its reason, or change to an order-free operator; rerun the witness | DC2-078, DC2-080 |
| DE2-16 | The pooled result reverses every group (Simpson) | Group and pooled comparisons disagree | Report both; name the variable that differs in size across groups; the requester’s question decides which level answers it | DC2-075 |

## XI.5 Sensitivity and cascades

| ID | Situation | Signs | Response | Rules |
| --- | --- | --- | --- | --- |
| DE2-17 | A tiny input change flips the root result | Perturbation runs give different root outcomes | Report the result as sensitive with its range; find the amplifying path (VII E3); add a firebreak or reformulate; treat any decision on it as fragile | DC2-083, DC2-085, DC2-029 |
| DE2-18 | Same inputs, different results between runs | Results vary with seed, order, threads or float mode | Find and declare the source; make it deterministic; report seed sensitivity if it remains | DC2-090 |
| DE2-19 | A failure cascade is spreading now | Failures in successive generations; estimated R at or above 1 (E4) | Contain first: open breakers, isolate bulkheads, stop new work into the affected subtree; then restore from the last verified state; then diagnose | DC2-089, DC2-123 |
| DE2-20 | A replanning loop grows each round | Each replan larger or further from the last | Rate-limit and damp; freeze the plan at the last stable version; escalate if growth continues | DC2-087 |
| DE2-21 | Undoing the input does not restore the state | Hysteresis observed after a threshold was crossed | Treat the crossing as R2 or R3 after the fact; report; restore from a backup if one exists; add the threshold to the record | DC2-093 |

## XI.6 Foundations

| ID | Situation | Signs | Response | Rules |
| --- | --- | --- | --- | --- |
| DE2-22 | The optimised metric improves while the goal check worsens | Proxy and independent goal check diverge (E5) | Stop optimising the metric; report the divergence and both values to the requester | DC2-110 |
| DE2-23 | An event lies outside every modelled scenario | Observed event had model probability zero or surprise above the limit (E3) | The model is invalid: stop using its probabilities; switch to robust and reversible choices; re-reduce from first principles (Part II); rescore every affected card | DC2-007, DC2-004 |
| DE2-24 | A failure cannot be attributed | A test of a conjunction failed; no discriminating test yet | Mark every assumption in the conjunction contested; design a discriminating test; backtrack only past what the test isolates | DC2-108 |
| DE2-25 | An impossibility proof appears mid-solve | A proof or invariant conflict found after work began | Stop solving; check the proof independently; escalate as F8 with it; keep verified partial work | DC2-011, DC2-020 |
| DE2-26 | A path to ruin is discovered in the plan | Non-zero probability of an unrecoverable loss on some path | Block every step on that path; escalate for approval or a plan without it | DC2-103, DC2-INV-14 |

## XI.7 Diagrams and critical equations

**Triage when several cases fire.**

```mermaid
flowchart TD
  A["Edge-case signs at a transition"] --> B{"Live cascade or ruin path?"}
  B -- yes --> C["Contain first: breakers, bulkheads, block steps"]
  B -- no --> D{"Irreversible step involved?"}
  C --> D
  D -- yes --> E["Gate or reopen the decision"]
  D -- no --> F{"Belief or result unreliable?"}
  E --> F
  F -- yes --> G["Revert to ledger; fresh re-solve; sensitivity"]
  F -- no --> H["Schedule or merge response"]
  G --> H
  H --> I["Log each DE2 id with evidence and response"]
```

**E1 A near tie.** Two options with estimated values Uₐ and Uᵦ, spreads σₐ and σᵦ and correlation ρ are a near tie when their difference is within k standard deviations of the difference:

```latex
\sigma_{\Delta} = \sqrt{\sigma_a^2 + \sigma_b^2 - 2\rho\,\sigma_a\sigma_b}, \qquad \text{near tie} \iff |U_a - U_b| < k\,\sigma_\Delta, \quad k = \texttt{dc2.flip\_margin\_sigma}
```

**E2 Two fresh against one.** On a yes-or-no question, with prior π that the original is wrong and independent fresh re-solves each wrong with probability q, two fresh re-solves that agree with each other against the original make the original wrong with probability shown. With π = 0.5 and q = 0.2 it is about 0.94; with a shared flaw (DE2-08) the independence fails and this number means nothing:

```latex
P(\text{orig wrong} \mid \text{two fresh agree against it}) = \frac{\pi(1 - q)^2}{\pi(1 - q)^2 + (1 - \pi)\,q^2}
```

**E3 Surprise.** The surprise of an observed event e under the model M is its negative log probability. An event the model gave zero probability has infinite surprise and invalidates the model, not the event:

```latex
s(e) = -\log_2 P_M(e), \qquad s(e) > s_{\max} \ \vee\ P_M(e) = 0 \ \Longrightarrow\ M \text{ invalid for this node}
```

**E4 Is a live cascade growing?** With Fₖ failures in generation k, the ratio of successive generations estimates R; the cascade is growing while the estimate stays at or above 1:

```latex
\hat{R}_k = \frac{F_{k+1}}{F_k}, \qquad \bar{R} = \frac{\sum_{k} F_{k+1}}{\sum_k F_k}, \qquad \bar{R} \ge 1 \Rightarrow \text{contain now}
```

**E5 Proxy divergence.** Over a moving window, the correlation between changes in the optimised proxy P and an independent goal check V falls when the proxy stops measuring the goal. A negative or small value triggers DE2-22:

```latex
\rho_t = \operatorname{corr}_{[t - w, t]}\big(\Delta P, \Delta V\big), \qquad \rho_t < \rho_{\min} \ \vee\ \big(\Delta P > 0 \wedge \Delta V < 0\big) \Rightarrow \text{DE2-22}
```

## XI.8 Rules

| ID | Rule | Level | Mode | Check |
| --- | --- | --- | --- | --- |
| DC2-121 | When the signs of a DE2 case appear, the agent applies its response and logs the case ID with the evidence and the response taken | 2 | MUST | R |
| DC2-122 | The signs of the DE2 cases are checked at every state transition of a hard node, together with the invariants (Part X) | 3 | MUST | R |
| DC2-123 | For a live cascade (DE2-19) and a ruin path (DE2-26), containment comes before diagnosis | 1 | MUST | A |
| DC2-124 | No edge case is resolved by relaxing the goal, a requirement, a test or a verification strength (v1 DC-86) | 1 | MUST | A |
| DC2-125 | When several cases fire at once they are handled in the order of the triage diagram, then by level, then by expected loss (Part I E4) | 3 | MUST | R |
| DC2-126 | A project MAY add its own edge cases with IDs DE2-P-nn, each with signs, a response and the rules it rests on | 5 | MAY | R |
