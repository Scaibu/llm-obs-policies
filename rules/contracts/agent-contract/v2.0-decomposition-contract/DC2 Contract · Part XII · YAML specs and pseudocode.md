# DC2 Contract · Part XII · YAML specs and pseudocode

Dec 17, 2026 · @Chief

**Every guard in Parts I to XI becomes a record an agent writes and a function an agent runs, so that a checker can tell from the record alone whether the guard was applied.** Version 1’s schemas (Part XIII) and pseudocode (Part XIV) stay in force; the schemas here extend them and never redefine a v1 field. Rules DC2-127 to DC2-134. Part of the Decomposition Contract v2.0.

Every v2 record carries `contract: "DC2/2.0"` and the id of the v1 record it extends (`extends:`). A field marked *required* is checked by the invariant checker (Part X); a missing required field is a broken record, not an empty value.

## XII.1 Hardness card

Written for every non-trivial node after v1 reduction and before the split (DC2-002, DC2-003).

```yaml
hardness_card:
  contract: "DC2/2.0"
  extends: problem_card/<node_id>          # v1 Part XIII problem_card
  node_id: n-042                           # required
  scored_at: 2026-12-17T10:30:00Z          # required
  uncertainty_type: ambiguity              # risk | ambiguity | knightian (DC2-007)
  reversibility: R2                        # R0..R3 of the riskiest step (III.2)
  criticality:
    birnbaum: 0.71                         # I E2
    loss_share: 0.34                       # I E4
  indicators:                              # h_k and theta_k (I E1)
    H1_decision:   {h: 0.12, theta_ref: dc2.decision_critical, ratio: 1.6}
    H2_iteration:  {h: 5,    theta_ref: dc2.hard_passes,          ratio: 1.67}
    H3_bottleneck: {h: 0.31, theta_ref: dc2.bottleneck_threshold, ratio: 0.62}
    H4_merge:      {h: 2,    theta_ref: dc2.hard_merge_terms,     ratio: 0.67}
    H5_sensitivity:{h: 4.0,  theta_ref: dc2.sensitivity_flag,     ratio: 0.4}
  constrainedness: 0.97                    # kappa, search nodes only (II E5)
  hardness: 1.67                           # max ratio, required
  hard: true                               # hardness >= 1, required
  fired: [H1_decision, H2_iteration]       # required when hard
  knightian: false                         # H0 flag
  guards: [decision_gate, guarded_reasoning]   # guards that the fired indicators switch on
  evidence: [L-118, L-121]                 # ledger entries behind each score
  rescore_on: [input_change, split, merge_plan_change]
```

## XII.2 Decision record and gate

Written before any decision on a hard node; the gate block is required when D(d) exceeds `dc2.decision_critical` (DC2-023 to DC2-036).

```yaml
decision_record:
  contract: "DC2/2.0"
  decision_id: d-007
  node_id: n-042
  question: "Which storage model for the event log?"
  options: [append_only, mutable_rows, hybrid]          # at least 2; 3 when R2 or R3
  information_at_time: [L-118, L-121, L-130]            # DC2-112
  criticality:
    delta_U: 40                                         # spread of option values, loss units
    r: 0.75                                             # reversibility weight R0=0 ... R3=1
    phi: 0.6                                            # fragility, sigma_in / flip distance, capped at 1
    q: 0.5                                              # share of value at stake that is uncertain
    D: 9.0                                              # product (III E1)
  critical: true
  flip_distance: {input: write_rate, delta: 0.18, sigma_in: 0.11, margin_sigma: 1.6}
  option_value_of_waiting: 2.5                          # III E3
  gate:
    criteria_registered_at: 2026-12-17T10:40:00Z        # before any evaluation is read
    criteria:
      - "p95 write latency under 20 ms at 3x load"
      - "replay of 30 days finishes in under 1 hour"
    evaluators:                                          # >= dc2.gate_evaluators, blind to each other
      - {id: ev-1, kind: fresh_re_solve, verdict: append_only, confidence: 0.7}
      - {id: ev-2, kind: independent_agent, verdict: append_only, confidence: 0.65}
    steelman: {option: mutable_rows, strongest_case: "simpler GDPR deletion", answered_by: L-133}
    pre_mortem: ["replay time grows past budget", "compaction bug loses events"]
    status: closed                                       # open | closed | escalated
  choice: append_only
  reason: "meets both criteria with margin; deletion via crypto-shredding"
  approval: null                                         # required when reversibility is R3
  review_after: {event: "load doubles", or_date: 2027-03-01}
```

## XII.3 Reasoning trace and ledger extension

The v1 ledger entry (v1 Part XIII `ledger_entry`) gets three fields so that echo, anchoring and drift are visible (Part IV).

```yaml
ledger_entry_dc2:
  extends: ledger_entry/<id>
  origin: external            # external | own_output | fresh_re_solve | test
  counts_as_evidence: true    # false whenever origin is own_output (DC2-037)
  independence_group: g-4     # entries in one group share a source; n_eff is computed per group

reasoning_trace:
  contract: "DC2/2.0"
  question_id: q-019
  node_id: n-042
  hypotheses:                 # never fewer than dc2.min_live_hypotheses while open
    - {id: h1, statement: "race in cache refresh", status: live, posterior: 0.45}
    - {id: h2, statement: "clock skew between nodes", status: live, posterior: 0.35}
    - {id: h3, statement: "bad input batch", status: live, posterior: 0.20}
  anchor:
    first_value: 0.6
    first_value_source: own_output
    weight_on_anchor: 0.18    # <= dc2.anchor_weight_max
  passes:
    - pass: 1
      new_evidence: [L-140]
      confidence: 0.55
      similarity_to_previous: null
    - pass: 2
      new_evidence: []
      confidence: 0.55        # unchanged: no new evidence (DC2-INV-05)
      similarity_to_previous: 0.93   # above dc2.rumination_similarity, flags rumination
  empty_passes_in_a_row: 1    # <= dc2.max_passes_without_evidence (DC2-INV-16)
  fresh_re_solves:
    - {at_pass: 2, from: hardness_card, verdict: h1, agrees_with_trajectory: true}
  confidence_cap: 0.8         # dc2.confidence_cap_no_evidence while no external evidence
  status: open                # open | closed | reported_open
```

## XII.4 Bottleneck plan

Required for a node whose B(v) exceeds `dc2.bottleneck_threshold` (DC2-053 to DC2-066).

```yaml
bottleneck_plan:
  contract: "DC2/2.0"
  node_id: n-017
  bottleneck_index: 0.82
  criticality_index: {value: 0.91, samples: 400, se: 0.014}
  duration: {p50_h: 6, p90_h: 30, tail_index: 1.4, hazard: decreasing}
  marginal_value: 120                 # V E8, in root value units
  fallback: {kind: crude_solution, value_loss: 35, ready: true}
  timebox_h: 12                       # dc2.timebox_factor x p50
  restart: {schedule: luby, base_unit_min: 20}
  hedge:
    methods:                          # <= dc2.hedge_max, diverse
      - {id: m1, algorithm: cdcl_sat, representation: boolean, seed: 11}
      - {id: m2, algorithm: local_search, representation: integer, seed: 7}
    cancel_on: first_verified
    fence_losers: true                # v1 DC-101
  dependents:
    - {node: n-021, gets: bound_contract, interface: iface/size-bound@v1}
    - {node: n-022, gets: stub, interface: iface/plan@v0-stub}
  buffers: {chain_h: 9.5, feeding_h: 4.0}   # V E7
  shared_resources: [{name: verifier, utilisation: 0.72, limit_ref: dc2.max_utilization}]
```

## XII.5 Hard merge spec

Extends v1 `merge_spec` for a merge that Part VI calls hard (DC2-067 to DC2-082).

```yaml
hard_merge_spec:
  contract: "DC2/2.0"
  extends: merge_spec/<id>
  merge_node_id: m-003                 # a hard merge is a node (DC2-INV-08)
  inputs: [n-030, n-031, n-032]
  coupling:
    graph: [[n-030, n-031, budget], [n-031, n-032, schema]]
    treewidth: 2
    cross_terms: 4
  order_sensitivity: {associativity_defect: 0.0, commutativity_defect: 0.12}
  declared_order: [n-030, n-031, n-032] # required when a defect is above 0
  strategy: price_coordination          # recut | single_owner | price_coordination |
                                        # alternating_projection | coupling_order | search | three_way
  price:
    shared_constraint: "sum(cost_i) <= 100"
    step_size: 0.05
    max_rounds_ref: dc2.max_negotiation_rounds
    stop: {gap_below: 0.01}
  aggregation_checks: [simpson, condorcet, convexity, ecological]   # VI.5
  rehearsal: {inputs: snapshot-2026-12-17, passed: true}
  rollback_units: [[n-030], [n-031, n-032]]
  budget_h: 6
```

## XII.6 Sensitivity report and firebreaks

Required for every hard result (DC2-INV-11) and for every plan with a feedback loop or a hub (DC2-083 to DC2-098).

```yaml
sensitivity_report:
  contract: "DC2/2.0"
  result_of: n-042
  method: perturbation                  # perturbation | jacobian | morris | sobol
  runs: 5                               # >= dc2.perturbation_runs
  scale: 0.05                           # dc2.perturbation_scale, relative
  inputs:
    - {name: write_rate, condition_number: 3.2, total_sobol: 0.41}
    - {name: retention_days, condition_number: 14.0, total_sobol: 0.37, flagged: true}
  output_range: {low: 410, high: 455, unit: GB}
  claim_kind: predictable_to_horizon     # DC2-107
  horizon: {value: 90, unit: days}
  declared_accidents: [{kind: seed, value: 11}, {kind: tie_break, rule: lowest_id}]

firebreak_spec:
  contract: "DC2/2.0"
  plan_id: p-9
  reproduction_number: {R: 0.62, limit_ref: dc2.cascade_R_max}
  loops:
    - {id: L1, nodes: [n-5, n-8, n-5], gain_product: 1.3, action: damp, damping: 0.6}
  hubs: [{node: n-2, degree: 7}]         # degree >= dc2.hub_degree
  breakers:
    - {on: n-2, opens_after_failures_ref: dc2.breaker_failures, half_open_after_min: 10}
  bulkheads: [[n-5, n-8], [n-9, n-11]]
  rate_limits: [{edge: [n-2, n-9], max_per_min: 30}]
```

## XII.7 The dc2 parameter registry

The registry extends v1’s `dc.*` registry (v1 Part XIII). Defaults are starting points to be calibrated (DT2-11); a value outside its range needs a v1 waiver. The registry is checked for consistency at load (E1).

```yaml
parameter_registry_dc2:
  # Part I: hardness
  dc2.decision_critical:          {default: "0.05 x root value at stake", range: "0.01..0.2 x root", unit: loss}
  dc2.hard_passes:                {default: 3,    range: 2..10,     unit: passes}
  dc2.bottleneck_threshold:       {default: 0.5,  range: 0.2..1.0}
  dc2.hard_merge_terms:           {default: 3,    range: 1..10,     unit: cross_terms}
  dc2.sensitivity_flag:           {default: 10,   range: 3..100,    unit: condition_number}
  dc2.loss_share:                 {default: 0.8,  range: 0.5..0.95}
  # Part II: first principles
  dc2.impossibility_budget_fraction: {default: 0.05, range: 0.01..0.2}
  dc2.kappa_band:                 {default: 0.2,  range: 0.05..0.5}
  # Part III: decisions
  dc2.gate_evaluators:            {default: 2,    range: 2..5}
  dc2.flip_margin_sigma:          {default: 2,    range: 1..4}
  # Part IV: iterated reasoning
  dc2.max_passes_without_evidence: {default: 3,   range: 1..5}
  dc2.min_live_hypotheses:        {default: 3,    range: 2..7}
  dc2.anchor_weight_max:          {default: 0.3,  range: 0.0..0.5}
  dc2.confidence_cap_no_evidence: {default: 0.8,  range: 0.6..0.9}
  dc2.rumination_similarity:      {default: 0.9,  range: 0.8..0.98}
  # Part V: bottlenecks
  dc2.timebox_factor:             {default: 2,    range: 1.5..4}
  dc2.hedge_max:                  {default: 3,    range: 2..5}
  dc2.max_utilization:            {default: 0.8,  range: 0.5..0.9}
  # Part VI: merges
  dc2.max_negotiation_rounds:     {default: 5,    range: 3..20, note: "derive from VIII E8 where a rate exists"}
  # Part VII: sensitivity and cascades
  dc2.perturbation_runs:          {default: 5,    range: 3..50}
  dc2.perturbation_scale:         {default: 0.05, range: 0.01..0.2}
  dc2.loop_gain_max:              {default: 0.9,  range: 0.5..0.99}
  dc2.cascade_R_max:              {default: 0.5,  range: 0.2..0.9}
  dc2.breaker_failures:           {default: 3,    range: 1..10}
  dc2.gsa_min_inputs:             {default: 5,    range: 3..20}
  dc2.hub_degree:                 {default: 5,    range: 3..20}
```

## XII.8 Pseudocode

The functions below are reference semantics. An implementation may differ in form but must keep each function’s postcondition (DC2-134). Calls to v1 functions (v1 Part XIV) are written `v1.name`.

**Assess hardness.**

```python
def assess_hardness(node, registry, ledger):
    h = {
        "H1_decision":    max((D(d) for d in node.planned_decisions), default=0),
        "H2_iteration":   node.expected_passes,
        "H3_bottleneck":  bottleneck_index(node),           # V E1
        "H4_merge":       node.merge_cross_terms,           # VI E1
        "H5_sensitivity": path_gain_to_root(node),          # VII E3
    }
    theta = registry.thresholds()                           # XII.7
    ratios = {k: h[k] / theta[k] for k in h}
    card = HardnessCard(node.id, indicators=h, ratios=ratios,
                        hardness=max(ratios.values()),
                        knightian=node.uncertainty_type == "knightian")
    card.hard = card.hardness >= 1                   # I E1, DC2-003; H0 sharpens guards, DC2-007
    card.fired = [k for k, r in ratios.items() if r >= 1]
    card.guards = guards_for(card.fired)                    # I.5
    ledger.record(card)
    return card
# post: card.hard == (max ratio >= 1); every fired indicator has a guard
```

**Decision gate.**

```python
def decide(decision, node, registry, ledger):
    rec = DecisionRecord.from_(decision, info=ledger.snapshot())
    rec.D = decision.delta_U * decision.r * decision.phi * decision.q    # III E1
    if rec.D <= registry["dc2.decision_critical"]:
        return v1.choose(decision, rec)
    rec.gate.criteria = write_criteria(decision)            # registered before evaluation
    ledger.seal(rec.gate.criteria)
    evals = [evaluate_blind(decision, rec.gate.criteria, kind=k)
             for k in evaluator_kinds(registry["dc2.gate_evaluators"])]  # one fresh re-solve
    rec.steelman = steelman(least_favoured(evals), decision) # DP2-03
    rec.pre_mortem = pre_mortem(decision)
    if decision.reversibility == "R3":
        rec.approval = request_approval(decision, rec)      # DC2-INV-02, blocks
        if not rec.approval: return escalate(rec)
    if disagree(evals) or flip_margin(decision) < registry["dc2.flip_margin_sigma"]:
        return buy_information_or_stage(decision, rec)      # III.3, III.4
    rec.choice, rec.gate.status = consensus(evals), "closed"
    ledger.record(rec)
    return rec.choice
# post: no executed decision with D above threshold lacks a closed gate
```

**Guarded reasoning.**

```python
def guarded_reasoning(question, card, registry, ledger):
    trace = ReasoningTrace(question, hypotheses=generate_hypotheses(question,
                           k=registry["dc2.min_live_hypotheses"]))
    empty = 0
    while trace.open():
        new = gather_external_evidence(trace)               # tests chosen by IX E3
        if not new:
            empty += 1
            if empty > registry["dc2.max_passes_without_evidence"]:
                return trace.report_open()                  # DC2-INV-16
        else:
            empty = 0
            ledger.add(new, counts_as_evidence=True)
        trace.update(posteriors_from_ledger(ledger))        # own outputs are not evidence
        trace.confidence = min(trace.confidence,
                               registry["dc2.confidence_cap_no_evidence"]
                               if not trace.has_external_evidence() else 1.0)
        if trace.similarity_to_previous() > registry["dc2.rumination_similarity"]:
            fresh = fresh_re_solve(card)                    # sees the card only
            trace.compare(fresh)
        if trace.leader_is_unique() and trace.fresh_agrees():
            trace.close()
    return trace
# post: confidence rose only on passes with new ledger entries
```

**Solve a bottleneck.**

```python
def solve_bottleneck(node, plan, registry):
    publish_bound_or_stub(node, plan.dependents)            # V.6
    deadline = now() + registry["dc2.timebox_factor"] * plan.duration.p50
    if plan.duration.hazard == "decreasing":
        runs = [luby_restarts(node, method=m, base=plan.restart.base_unit)
                for m in plan.hedge.methods[:registry["dc2.hedge_max"]]]
        result = first_verified(runs, until=deadline)       # cancels and fences losers
    else:
        result = run_with_checkpoints(node, until=deadline)
    if result is None:
        return timebox_decision(node, plan)                 # continue, fallback, or escalate
    v1.verify(result, strength=node.card.verification)       # never lowered (DC2-064)
    recompute_bottlenecks(node.root)                        # DC2-063
    return result
```

**Hard merge by price coordination.**

```python
def hard_merge_price(children, shared, spec, registry):
    lam = spec.price.initial or 0.0
    rounds = min(spec.max_rounds_from_rate(), registry["dc2.max_negotiation_rounds"])
    for t in range(rounds):
        proposals = [c.solve(price=lam) for c in children]  # each child alone, priced
        g = shared.violation(proposals)                     # positive when over the limit
        if abs(g) <= spec.price.stop.gap_below:
            merged = combine(proposals, order=spec.declared_order)
            check_aggregation(merged, spec.aggregation_checks)
            return merged
        lam = max(0.0, lam + spec.price.step_size * g)      # E4
    return fallback_strategy(children, spec)                # recut or single owner
```

**Propagate sensitivity and watch for cascades.**

```python
def sensitivity(node, registry):
    base = node.run()
    outs = [node.run(perturb(node.inputs, registry["dc2.perturbation_scale"]))
            for _ in range(registry["dc2.perturbation_runs"])]
    report = SensitivityReport(base, outs)
    for x in node.inputs:
        report.flag(x, condition_number(node, x) >= registry["dc2.sensitivity_flag"])
    if len(node.inputs) >= registry["dc2.gsa_min_inputs"]:
        report.global_ = morris_then_sobol(node)            # VII.8
    return report

def cascade_monitor(plan, registry):
    if reproduction_number(plan) >= registry["dc2.cascade_R_max"]:
        add_firebreaks(plan, start_at=hubs(plan, registry["dc2.hub_degree"]))
    for loop in plan.loops():
        if loop.gain_product() >= registry["dc2.loop_gain_max"]:
            loop.add_damping_or_breaker()
    for edge in plan.edges():
        edge.breaker.trip_after(registry["dc2.breaker_failures"])
```

## XII.9 Diagrams and critical equations

**Which records a hard node writes.**

```mermaid
flowchart TD
  P["v1 problem_card"] --> HC["hardness_card"]
  HC -->|H1 fired| DR["decision_record with gate"]
  HC -->|H2 fired| RT["reasoning_trace"]
  HC -->|H3 fired| BP["bottleneck_plan"]
  HC -->|H4 fired| HM["hard_merge_spec"]
  HC -->|H5 fired| SR["sensitivity_report"]
  SR --> FB["firebreak_spec when loops or hubs exist"]
  DR --> L["v1 ledger with DC2 fields"]
  RT --> L
  BP --> L
  HM --> L
  SR --> L
  L --> C["Invariant checker (Part X)"]
```

**Order of calls on one hard node.**

```mermaid
sequenceDiagram
  participant A as Agent
  participant G as Gate service
  participant L as Ledger
  participant C as Checker
  A->>L: hardness_card
  L->>C: check DC2-INV-01
  A->>A: guarded_reasoning per open question
  A->>G: decision_record (criteria sealed)
  G->>G: blind evaluations, steelman, pre-mortem
  G-->>A: closed or escalated
  A->>A: solve or solve_bottleneck
  A->>A: sensitivity and cascade_monitor
  A->>L: result with sensitivity_report
  L->>C: check DC2-INV-02 to 16
```

**E1 Registry consistency.** Some parameters bound others, and a registry that breaks these relations cannot satisfy its own invariants. The checker rejects it at load:

```latex
0 < \rho_{\max} < 1, \quad 0 < g_{\max} < 1, \quad 0 < R_{\max} < 1, \quad c_{\mathrm{cap}} < 1, \quad w_{\mathrm{anchor}} < \tfrac{1}{2}, \quad k_{\mathrm{hyp}} \ge 2, \quad n_{\mathrm{eval}} \ge 2, \quad f_{\mathrm{timebox}} > 1
```

**E2 What the guards cost.** The overhead of v2 on a root is the sum of the guard costs on hard nodes plus one card per non-trivial node. It must stay below the expected loss the guards prevent; otherwise the thresholds are too low (DC2-133):

```latex
\Omega = \frac{\sum_{v} c_{\mathrm{card}} + \sum_{v:\,\mathrm{hard}(v)} \sum_{g \in \mathrm{guards}(v)} c_g}{C_{\mathrm{base}}}, \qquad \sum_{v:\,\mathrm{hard}(v)} \Delta \mathbb{E}[\mathrm{loss}_v] \ \ge\ \Omega \cdot C_{\mathrm{base}}
```

**E3 Guarded reasoning terminates.** Each question has at most m external evidence events within its budget, and between two events at most p empty passes are allowed, so the number of passes is bounded whatever the agent believes:

```latex
\#\mathrm{passes}(q) \ \le\ (m + 1)(p + 1), \qquad p = \texttt{dc2.max\_passes\_without\_evidence}
```

**E4 Price update converges.** For a concave dual with Lipschitz gradient constant L, the projected price step converges when the step size is below 2/L; with a constant step η the dual gap after t rounds is bounded as shown:

```latex
\lambda_{t+1} = \max\big(0,\ \lambda_t + \eta\, g(x(\lambda_t))\big), \qquad 0 < \eta < \frac{2}{L}, \qquad d^{*} - d(\lambda_t) \le \frac{\|\lambda_0 - \lambda^{*}\|^2}{2\eta t}
```

**E5 Hedge cost is bounded.** With k methods cancelled at the first verified result, the compute spent is k times the time to first success, so the expected cost is never more than k times that of the fastest method alone, and under heavy tails it is often less than one long run:

```latex
\mathbb{E}[\mathrm{cost}_{\mathrm{hedge}}] = k\,\mathbb{E}\big[\min_i T_i\big] \ \le\ k \min_i \mathbb{E}[T_i]
```

**E6 False trips of a breaker.** A breaker that opens after f failures in a window of n calls, on a healthy edge with failure probability p, opens by mistake with the binomial tail below. The threshold f is chosen so this is small at the edge’s normal p:

```latex
P_{\mathrm{false\ trip}} = \sum_{j = f}^{n} \binom{n}{j} p^{j} (1 - p)^{n - j}, \qquad f = \texttt{dc2.breaker\_failures}
```

## XII.10 Rules

| ID | Rule | Level | Mode | Check |
| --- | --- | --- | --- | --- |
| DC2-127 | Every non-trivial node has a hardness card in the schema of XII.1 before it is split, and every hard node’s card names its fired indicators and the guards they switch on | 2 | MUST | V |
| DC2-128 | Every decision on a hard node has a decision record (XII.2). A decision with D(d) above `dc2.decision_critical` has a gate block with criteria sealed before any evaluation was read | 2 | MUST | V |
| DC2-129 | Every reasoning pass on a hard question is appended to its reasoning trace (XII.3), with its new evidence or an explicit empty list; entries of origin own\_output never count as evidence | 2 | MUST | V |
| DC2-130 | A node with B(v) above `dc2.bottleneck_threshold` has a bottleneck plan (XII.4) with time-box, fallback and dependents’ interfaces before work on it starts | 3 | MUST | R |
| DC2-131 | A hard merge has a hard merge spec (XII.5) naming its strategy, its declared order where order matters, and its rollback units | 2 | MUST | R |
| DC2-132 | Every hard result has a sensitivity report (XII.6); every plan with a loop of gain above `dc2.loop_gain_max` or a node of degree at least `dc2.hub_degree` has a firebreak spec | 2 | MUST | V |
| DC2-133 | Every v2 threshold is read from the `dc2.*` registry. The registry passes E1 at load; a value outside its range needs a v1 waiver; when E2 shows guards costing more than they prevent, the thresholds are recalibrated, not ignored | 2 | MUST | A |
| DC2-134 | An implementation MAY differ from the pseudocode of XII.8 in form, provided it keeps each function’s stated postcondition and writes the same records | 5 | MAY | A |
