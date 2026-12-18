# DC2 Contract · Part XIV · Production techniques

Dec 17, 2026 · @Chief

**A guard that lives only in a document is skipped under pressure; each technique here makes one v2 guard run by itself in a production system of agents, cheaply enough that nobody is tempted to turn it off.** Version 1’s techniques (DT-01 to DT-15) stay in force. Techniques DT2-01 to DT2-12. Rules DC2-143 to DC2-150. Part of the Decomposition Contract v2.0.

Each technique is given as: what it enforces, how it works, what it emits, and how it fails.

## XIV.1 The techniques

### DT2-01 Gate service

**Enforces** DC2-INV-02, DC2-128, DC2-136. **How.** Decisions above `dc2.decision_critical` cannot be executed by the solving agent directly: the executor accepts a step only with a token signed by the gate service. The service seals the criteria with a timestamp and hash before it dispatches evaluators, runs them with no shared context, collects the steelman and pre-mortem, and issues the token only when the gate closes. R3 steps need a second token from the requester’s approval channel. **Emits** `decision_record` with gate block. **Fails** when evaluators share a cache or a prompt prefix that carries the leader’s framing; the service therefore strips the trajectory from every evaluator’s input and logs the bytes each one saw.

### DT2-02 Fresh-context re-solve runner

**Enforces** DC2-INV-05, DP2-04. **How.** A runner starts a new agent instance with only the hardness card and the question, no trajectory, no earlier outputs and no memory of the run, and compares its answer with the trajectory’s. Disagreement opens the question again with both answers as live hypotheses. **Emits** `fresh_re_solves` entries in the trace. **Fails** when the card itself carries the conclusion (a card written after the answer); cards are frozen at scoring time and later edits are versioned.

### DT2-03 Trajectory diffing and drift alarms

**Enforces** DC2-INV-16, DA2-01, DA2-02. **How.** Every pass is embedded and compared with the previous one; similarity above `dc2.rumination_similarity` with no new ledger entry is an empty pass. Confidence changes are regressed on ledger changes (XIII E4) and estimates on the first value (XIII E5). Alarms stop the question. **Emits** drift alarms into the ledger. **Fails** with an embedding that ignores numbers; numeric fields are diffed separately.

### DT2-04 Perturbation harness

**Enforces** DC2-INV-11, DC2-132. **How.** Every hard node is runnable as a function of declared inputs, seeds and tie-breaks. The harness reruns it `dc2.perturbation_runs` times with inputs scaled by `dc2.perturbation_scale`, varies seeds and tie-break rules, and screens with Morris (VII E11) when there are at least `dc2.gsa_min_inputs` inputs. **Emits** `sensitivity_report`. **Fails** when a node reads an undeclared input (the clock, an environment variable); the harness runs the node in a sandbox that records every read and rejects undeclared ones (DC2-INV-12).

### DT2-05 Hedged runner with cancellation

**Enforces** DC2-058. **How.** The runner launches up to `dc2.hedge_max` methods from the bottleneck plan in separate workers, each with its own seed and representation, applies a Luby restart schedule inside each worker when the hazard is decreasing, and on the first result that passes verification cancels the rest and revokes their write tokens. **Emits** the winning result with the losers’ ids fenced. **Fails** when cancellation is cooperative and a loser keeps writing; writes are therefore gated by fencing tokens, not by goodwill.

### DT2-06 Bottleneck board and criticality sampler

**Enforces** DC2-053, DC2-054, DC2-063. **How.** A sampler draws durations from each node’s p50 and p90 (log-normal fit, or the node’s fitted tail), computes the longest path per draw, and keeps a running criticality index and bottleneck index for every node. The board shows the top nodes, buffer consumption per chain, and shared-resource utilisation against `dc2.max_utilization`. **Emits** updated `bottleneck_plan` entries. **Fails** with stale estimates; every node’s estimate is updated on each state change.

### DT2-07 Merge rehearsal

**Enforces** DC2-131, DC2-INV-08. **How.** Before a hard merge, the rehearsal combines snapshots of the children in every declared order and in a few shuffled orders, runs the aggregation checks (Simpson, Condorcet, convexity, ecological), checks the whole-level constraints, and rolls back each rollback unit once to prove it can. **Emits** `rehearsal` block in `hard_merge_spec`. **Fails** when snapshots differ from what will merge; the merge uses exactly the rehearsed versions or rehearses again.

### DT2-08 Circuit breakers, bulkheads and rate limits

**Enforces** DC2-INV-09, DC2-INV-10. **How.** Every edge out of a hub (degree at least `dc2.hub_degree`) and every edge in a loop with gain above `dc2.loop_gain_max` goes through a breaker that opens after `dc2.breaker_failures` failures in its window, half-opens after a cool-down, and closes on success. Bulkheads give groups of nodes separate worker pools and budgets. **Emits** `firebreak_spec` and breaker events. **Fails** when a breaker’s threshold is tuned on failure rates from a calm period; thresholds are checked against XII E6 each month.

### DT2-09 Sensitivity and invariant checks in CI

**Enforces** DC2-115, DC2-INV-12, DC2-INV-15. **How.** The contract’s checks run as tests: every change to a node’s code or inputs reruns the perturbation harness on a small budget, the bound checks, and the invariant checker on a replayed record. A change that widens the output range beyond the recorded band fails the build. **Emits** test results linked to ledger ids. **Fails** when the CI budget forces skipping; skipped checks are listed, never silent.

### DT2-10 Butterfly postmortem

**Enforces** DC2-112, DC2-108. **How.** After a large failure, the postmortem traces the causal chain back from the failure to the smallest change that would have prevented it, using the record and the perturbation harness to replay with that change. It reviews each decision against the information at the time (not the outcome), marks assumptions as contested rather than blaming one, and turns the finding into a registry change, a new edge case (DE2-P-nn) or a new invariant (DC2-INV-P-nn). **Emits** a postmortem record. **Fails** when it stops at the first plausible cause; it needs at least two candidate chains and a test that separates them.

### DT2-11 Calibration of thresholds

**Enforces** DC2-133. **How.** For each indicator, the system logs the score and the outcome (failure, overrun, rework) of every node. Thresholds are set so that the guards switch on where they reduce expected loss by more than they cost (XII E2), using the logged outcomes. Calibration runs on a fixed schedule and after any large failure. **Emits** a registry change set with evidence. **Fails** when outcomes are measured only on nodes that were guarded; a small random share of borderline nodes is guarded and unguarded alternately to measure the difference.

### DT2-12 Invariant checker as a separate service

**Enforces** DC2-115 to DC2-117. **How.** The checker reads the ledger, not the agent’s memory, and evaluates every DC and DC2 invariant at the transitions Part X lists, on its own schedule for running processes (X E2). It has its own credentials and cannot be paused by the agent it checks. **Emits** violation entries and stop signals. **Fails** when it shares a failure domain with the agents; it runs in a separate bulkhead and alerts when it cannot read the ledger.

## XIV.2 How the techniques fit together

```mermaid
flowchart TD
  subgraph Agents
    S["Solving agent"]
    F["Fresh re-solve runner DT2-02"]
    H["Hedged runner DT2-05"]
  end
  subgraph Guards
    G["Gate service DT2-01"]
    D["Drift alarms DT2-03"]
    P["Perturbation harness DT2-04"]
    R["Merge rehearsal DT2-07"]
    B["Breakers and bulkheads DT2-08"]
  end
  subgraph Oversight
    L["Ledger"]
    C["Invariant checker DT2-12"]
    BB["Bottleneck board DT2-06"]
    CI["CI checks DT2-09"]
    PM["Butterfly postmortem DT2-10"]
    CAL["Calibration DT2-11"]
  end
  S --> G
  S --> D
  S --> P
  S --> H
  F --> D
  G --> L
  D --> L
  P --> L
  H --> L
  R --> L
  B --> L
  L --> C
  L --> BB
  L --> CI
  C -->|stop| S
  PM --> CAL
  CAL -->|registry| G
  CAL -->|registry| B
```

**Lifecycle of a gate token.**

```mermaid
stateDiagram-v2
  [*] --> requested
  requested --> criteria_sealed
  criteria_sealed --> evaluating
  evaluating --> disagreement: evaluators differ
  disagreement --> evaluating: information bought
  evaluating --> awaiting_approval: R3
  awaiting_approval --> issued: approved
  awaiting_approval --> escalated: refused
  evaluating --> issued: closed, not R3
  issued --> consumed: step executed
  issued --> expired: inputs changed
  expired --> requested
  consumed --> [*]
  escalated --> [*]
```

## XIV.3 Critical equations

**E1 Gate throughput.** The gate service is a shared resource (V.7). With critical decisions arriving at rate λ and a mean gate time E\[S\] spread over m evaluator workers, its utilisation must stay at or below `dc2.max_utilization`, or gates become the bottleneck:

```latex
\rho_{\mathrm{gate}} = \frac{\lambda\, n_{\mathrm{eval}}\, \mathbb{E}[S_{\mathrm{eval}}]}{m} \ \le\ \rho_{\max}
```

**E2 Drift alarm error rates.** An alarm that fires when the empty-pass similarity exceeds s\* has a false-alarm rate α on genuine progress and a miss rate β on rumination. The threshold is set where the weighted cost is least, with cₐ the cost of a needless stop and cₘ the cost of a missed loop:

```latex
s^{*} = \arg\min_{s}\ \big[c_a\, \alpha(s)\, \pi_{\mathrm{progress}} + c_m\, \beta(s)\, \pi_{\mathrm{loop}}\big]
```

**E3 Perturbation budget.** With n runs, the spread of the output is estimated with a relative standard error that falls only as the square root of n; five runs give about a third, which is enough to flag an input but not to quote a precise band:

```latex
\mathrm{RSE}(\hat{\sigma}) \approx \frac{1}{\sqrt{2(n - 1)}}, \qquad n = 5 \Rightarrow \approx 0.35, \qquad n = 50 \Rightarrow \approx 0.10
```

**E4 Breaker availability.** A breaker that opens on a healthy edge with probability Pₑ per window (XII E6) and stays open for a cool-down τ of every window of length T costs this share of the edge’s availability; it is chosen to be small next to the failures it stops:

```latex
A_{\mathrm{lost}} \approx P_{\mathrm{false\ trip}} \cdot \frac{\tau}{T}
```

**E5 Calibrated threshold.** For indicator k, the threshold is the score above which guarding reduces expected loss by more than it costs, estimated from logged nodes with score h, guard cost cᵍ and loss with and without the guard:

```latex
\theta_k^{*} = \inf\Big\{ h:\ \mathbb{E}\big[\mathrm{loss} \mid h, \neg \mathrm{guard}\big] - \mathbb{E}\big[\mathrm{loss} \mid h, \mathrm{guard}\big] \ \ge\ c_g \Big\}
```

**E6 Checker independence.** If the agent and the checker fail independently with probabilities pₐ and p\_c, a violation passes undetected with probability pₐ p\_c; if they share a failure domain with correlation ρ the miss rate rises toward the larger of the two, which is why the checker runs apart (DT2-12):

```latex
P(\mathrm{miss}) = p_a\, p_c + \rho\,\sqrt{p_a(1 - p_a)\,p_c(1 - p_c)}
```

## XIV.4 Rules

| ID | Rule | Level | Mode | Check |
| --- | --- | --- | --- | --- |
| DC2-143 | A step whose decision is critical is executed only with a gate token (DT2-01); an executor that accepts the step without a valid token is a defect | 1 | MUST | V |
| DC2-144 | Fresh re-solves run with no access to the trajectory, earlier outputs or run memory, and the runner logs what the re-solver saw (DT2-02) | 2 | MUST | V |
| DC2-145 | Hard nodes run in a sandbox that records every input read; undeclared reads fail the node (DT2-04) | 2 | MUST | V |
| DC2-146 | Losing hedges are fenced by tokens, not by cooperative cancellation (DT2-05) | 2 | MUST | V |
| DC2-147 | The invariant checker reads the ledger, runs with its own credentials in a separate failure domain, and cannot be paused by the agent it checks (DT2-12) | 1 | MUST | A |
| DC2-148 | The gate service and every shared guard service are monitored for utilisation against `dc2.max_utilization` (E1) | 3 | MUST | R |
| DC2-149 | After any failure whose loss exceeds the root’s `dc2.decision_critical`, a butterfly postmortem (DT2-10) is run and its findings change the registry, the edge cases or the invariants | 3 | MUST | A |
| DC2-150 | Thresholds MAY be recalibrated from logged outcomes (DT2-11, E5) on a fixed schedule, with each change recorded with its evidence and checked against XII E1 | 5 | MAY | A |
