# DC3 Contract · Part XV · YAML specs and pseudocode

Contract version 3.0.0 · 2026-12-17

**Every creative node is described by eight records and run by one loop; the records make a search auditable after the fact, and the loop’s postconditions are what an implementation must keep, whatever its form.** Records extend v1 Part XIII and v2 Part XII; functions extend v1 Part XIV and v2 XII.8. Rules DC3-191 to DC3-198.

## XV.0 How the records link

```mermaid
flowchart LR
  PC["v1 problem card"] --> HC["v2 hardness card"]
  PC --> SC["search_card"]
  SC --> AP["approach_portfolio"]
  SC --> EP["evaluator_panel"]
  SC --> BG["budget_governor"]
  AP --> SR["search_run"]
  EP --> SR
  BG --> SR
  SR --> CA["candidate, many"]
  CA --> AR["archive"]
  SR --> RP["search_report"]
  AR --> RP
  RP --> RE["v1 result envelope"]
```

## XV.1 Search card

```yaml
search_card:
  node: "N-ROOT"
  goal_kind: search            # clear | complicated | complex | chaotic | generative | search | unknown (II.2)
  indicators:                  # I.3
    C1_open: false
    C2_novelty: {p0: 0.2, ratio: 2.67}          # (1 - p0) / dc3.novelty_prior
    C3_scale: {T_expected: 3000, ratio: 30}
    C4_selection: {n_max: 3000, ratio: 150}
    C5_self_generated: {share: 0.9, ratio: 1.8}
  creative: true               # max ratio >= 1, DC3-003
  five_parts:                  # II.1, DC3-013
    representation: "priority function over job features"
    generator: ["model proposals", "mutation", "weight search"]
    evaluator: "benchmark, three-stage funnel"
    memory: "archive, island populations"
    control: "successive halving over approach kinds"
    weakest: evaluator
  space: {log10_size: 40, q_eff: {low: 1.0e-4, high: 1.0e-3}}   # DC3-043
  feasibility: {throughput_per_hour: 1800, hours: 4, delta: 0.05, feasible: true}   # IV.7
  costs: {brute: "1.7 h", insight: "unknown, p_i 0.1", hybrid: "skipped"}           # DC3-019
  reference_set: "current production rule and the three published rules"            # DC3-027
  baseline_generator: "agent's unprompted first proposal"
  objective: simple_regret     # VI.1, DC3-077
  stop_rule: {kind: satisficing, level: "late jobs -20% on held-out", budget_stop: "4 h"}   # sealed
  sealed_at: "2026-12-17T18:40:00Z"
  hazard_domain: false
```

## XV.2 Approach portfolio

```yaml
approach_portfolio:
  node: "N-ROOT"
  approaches:
    - {id: A1, kind: generative,  description: "model proposes priority functions", p_est: 0.3}
    - {id: A2, kind: evolutionary, description: "mutate current rule",           p_est: 0.25}
    - {id: A3, kind: constraint,   description: "search weights by solver",      p_est: 0.2}
  kinds: 3                      # >= dc3.min_approach_kinds, DC3-020
  rho_estimate: 0.3             # DC3-021
  k_eff: 1.88                   # k / (1 + (k-1) rho)
  composites: []                # VII.1 algebra, DC3-091
  allocation: {rule: successive_halving, explore_floor: 0.05}
```

## XV.3 Candidate

```yaml
candidate:
  id: "C-000731"
  run: "R-1"
  lineage:                      # DC3-INV-06
    generator: A1
    operator: recombine         # III.3
    parents: ["C-000402", "C-000519"]
    seed: 917331
    model_version: "pinned in run record"
    sources: []                 # with privacy class, BS3-22
    created: "2026-12-17T19:02:11Z"
  descriptors: {behaviour: [0.42, 0.13], category: "slack-weighted"}
  screens: {hazard: pass, duplicate_of: null, envelope_distance: 1.7}
  scores: {stage1: 0.81, stage2: 0.77, probes: pass, panel: [0.74, 0.70]}
  status: shortlisted           # generated | rejected | quarantined | shortlisted | confirmed | selected | released
```

## XV.4 Evaluator panel

```yaml
evaluator_panel:
  node: "N-ROOT"
  members:
    - {id: E1, kind: benchmark,  version: "bench-v3", alpha: 0.05, beta: 0.1, envelope: "validated on 2,000 schedules"}
    - {id: E2, kind: simulator,  version: "sim-2.1", alpha: 0.02, beta: 0.15}
    - {id: E3, kind: model_judge, family_differs_from_generator: true, injection_probes: on}
  funnel: [static, search_split, probes, panel, reevaluate, heldout]     # IX.4
  canaries: {count_per_batch: 5, interval_b: 200}                         # DC3-129, DC3-164
  red_team: {exploit_density_e: 2.0e-5, q_low: 1.0e-4, ratio: 0.2}       # DC3-123
  intent_tests: {author: "independent of metric author", count: 40}       # DC3-168
  heldout: {size: 1800, looks_budget: 1, looks_used: 0}                   # MA3.2, DC3-128
  sealed_at: "2026-12-17T18:40:00Z"
```

## XV.5 Budget governor

```yaml
budget_governor:
  node: "N-ROOT"
  cap: {compute_hours: 4, money: "per requester limit", model_tokens: 40000000}
  owner: "invariant checker service"   # not controllable by the search, DC3-INV-05
  projection: {branching: 1.0, depth: 1, population: 60, generations_left: 25}
  cost_per_verified_gain: {current: 0.4, max: "dc3.cost_per_gain_max"}
  on_exceed: refuse_expansion_and_report
```

## XV.6 Search report

```yaml
search_report:
  node: "N-ROOT"
  denominator: {generated: 3120, evaluated: 3120, passed: {static: 2900, search_split: 410, probes: 402, panel: 55, reevaluate: 21, heldout: 4}, selected: 1, comparisons_m: 3415}
  winner: {id: "C-000731", raw_score: 0.81, shrunk: 0.74, heldout: 0.72, precision_est: 0.95, rule_of_three_failure_bound: 0.0017}
  novelty: {level: personal, reference_set: "search_card.reference_set", distance: 0.9}
  kind: combinational
  explained: true
  diversity: {S_eff: 2800, N_eff_min: 11, new_rate_final: 0.06}
  exploration: {share: 0.22, starved_arms: [], unvisited: "rules using job history beyond 24 h"}
  anomalies: [{id: AN-3, triage: "evaluator bug", action: "fixed, 37 re-scored"}]
  stop_fired: satisficing
  replay: pass
  provenance_check: pass
  accountable: "requester approves deployment"
```

## XV.7 The dc3 parameter registry

```yaml
parameter_registry_dc3:
  # Part I: search card
  dc3.novelty_prior:            {default: 0.3,  range: 0.1..0.6}
  dc3.search_scale:             {default: 100,  range: 20..10000, unit: candidates}
  dc3.selection_n:              {default: 20,   range: 5..1000,   unit: candidates}
  dc3.self_generated_share:     {default: 0.5,  range: 0.2..1.0}
  dc3.min_precision:            {default: 0.9,  range: 0.7..0.999}
  # Part II: approach
  dc3.classify_budget_fraction: {default: 0.05, range: 0.01..0.15}
  dc3.review_interval:          {default: "10% of budget", range: "5..25% of budget"}
  dc3.min_approach_kinds:       {default: 3,    range: 2..6}
  dc3.correlation_max:          {default: 0.5,  range: 0.2..0.8}
  # Part III: creativity
  dc3.transform_fraction:       {default: 0.15, range: 0.05..0.4}
  # Part IV: combination
  dc3.min_gradient_corr:        {default: 0.3,  range: 0.1..0.7, unit: rank_correlation}
  dc3.blind_search_min_q:       {default: 1.0e-3, range: 1.0e-6..1.0e-1}
  dc3.pilot_size:               {default: 50,   range: 20..500}
  # Part V: population
  dc3.population:               {default: 50,   range: 10..1000}
  dc3.edits_per_child:          {default: 2,    range: 1..10}
  dc3.tournament_size:          {default: 3,    range: 2..10}
  dc3.h2_sample:                {default: 30,   range: 10..200, unit: pairs}
  dc3.min_h2:                   {default: 0.2,  range: 0.05..0.5}
  dc3.diversity_floor:          {default: 0.2,  range: 0.05..0.5, unit: "share of n"}
  dc3.stall_generations:        {default: 10,   range: 3..50}
  # Part VI: exploration
  dc3.explore_floor:            {default: 0.05, range: 0.01..0.2}
  dc3.min_meaningful_gap:       {default: "set per node from requester's value", range: "> 0"}
  # Part VII: recombination
  dc3.min_complementarity:      {default: 0.3,  range: 0.1..0.8}
  dc3.max_negative_cross_term:  {default: "-0.1 x parent score", range: "-0.5..0 x parent score"}
  dc3.min_analogy_score:        {default: 0.5,  range: 0.3..0.8}
  dc3.enumerate_max:            {default: 1000, range: 100..100000, unit: composites}
  # Part VIII: novelty
  dc3.surprise_threshold:       {default: 2.0,  range: 0.5..5, unit: nats}
  # Part IX: selection
  dc3.fdr_q:                    {default: 0.05, range: 0.01..0.2}
  dc3.max_exploit_ratio:        {default: 0.1,  range: 0.01..0.5, unit: "e / q"}
  dc3.outlier_sigma:            {default: 2,    range: 1..4, unit: "sd beyond sqrt(2 ln n)"}
  dc3.min_panel_agreement:      {default: 0.6,  range: 0.4..0.9, unit: rank_correlation}
  # Part X: mathematics
  dc3.min_new_rate:             {default: 0.05, range: 0.01..0.2}
  # Part XIV: blind spots
  dc3.cost_per_gain_max:        {default: "set per node", range: "> 0", unit: "cost per unit verified gain"}
```

Consistency checks at load: `dc3.diversity_floor` × `dc3.population` is at least 2; `dc3.pilot_size` is at most `dc3.search_scale`; `dc3.explore_floor` × number of arms is below 1; `dc3.max_exploit_ratio` is below 1.

## XV.8 Pseudocode

Reference semantics; an implementation may differ in form but keeps each postcondition (DC3-198). v1 functions are written `v1.name`, v2 functions `v2.name`.

**Assess the search card.**

```python
def assess_search(node, registry, ledger):
    r = registry
    ind = {
        "C1_open":      1.0 if node.goal_kind == "generative" else 0.0,
        "C2_novelty":   (1 - node.p0) / r["dc3.novelty_prior"],
        "C3_scale":     node.expected_candidates / r["dc3.search_scale"],
        "C4_selection": node.max_pool / r["dc3.selection_n"],
        "C5_self_gen":  node.self_generated_share / r["dc3.self_generated_share"],
    }
    card = SearchCard(node.id, indicators=ind, score=max(ind.values()))
    card.creative = card.score >= 1                                   # DC3-003
    card.fired = [k for k, v in ind.items() if v >= 1]
    ledger.record(card)
    return card
# post: card.creative == (max ratio >= 1); fired lists every ratio >= 1
```

**Plan before generating.**

```python
def plan_search(node, card, registry, ledger):
    cls = classify(node) if node.goal_kind != "unknown" else probe_classify(node)   # II.2
    regimes = candidate_regimes(cls)
    est = {rg: estimate(rg, node) for rg in regimes}                  # p, cost, V
    regime = max(regimes, key=lambda rg: est[rg].p * node.V - est[rg].cost)   # II.3
    q_lo, q_hi = estimate_density(node)                               # pilot allowed, DC3-058
    if not feasible(node.throughput * node.hours, q_lo, delta=0.05):  # IV.7
        return v1.replan_or_escalate(node, reason="infeasible blind search")   # DC3-044
    panel = build_panel(node, registry)                               # IX.6
    e = red_team(panel, node)                                         # DC3-123
    if e / q_lo >= registry["dc3.max_exploit_ratio"]:
        panel = harden(panel, e)
    pi = precision(q_lo, panel.alpha, panel.beta)                     # I E2 through the funnel
    if pi < registry["dc3.min_precision"]:
        panel.add_stage()                                             # DC3-007
    ledger.seal(panel, node.stop_rule, node.heldout)                  # DC3-005, INV-17
    return SearchPlan(regime, panel, governor=Governor(node.cap))     # INV-05
# post: evaluator, stop rule and held-out sealed before any candidate exists
```

**The creative loop.**

```python
def run_creative_search(plan, node, registry, ledger, archive):
    pop = seed_population(plan, kinds=registry["dc3.min_approach_kinds"])      # DC3-060
    while True:
        if plan.governor.projected_cost(pop) > plan.governor.cap:              # DC3-140
            break
        children = []
        for arm in plan.allocator.choose(pop):                                  # VI.2
            for x in arm.generate(pop):
                x.lineage = lineage_of(x, arm)                                  # INV-06
                if node.hazard_domain and hazard_screen(x).hit:                 # INV-10
                    escalate(x); continue
                children.append(x)
        scored = evaluate_funnel(children, plan.panel, archive)                 # IX.4, INV-02, INV-07
        archive.append(scored)                                                  # INV-09
        pop = select_next(pop, scored, registry)                                # V, elitism, diversity
        check_health(pop, registry, ledger)                                     # N_eff, h2, Price, new rate
        plan.allocator.update(scored)
        if plan.stop_rule.met(archive, pop):                                    # sealed, DC3-088
            break
    return select_winner(archive, plan, registry, ledger)
# post: archive only grew; every candidate screened before use; spend <= cap
```

**Evaluate through the funnel.**

```python
def evaluate_funnel(cands, panel, archive):
    batch = cands + panel.canaries() + panel.injection_probes()
    for stage in panel.funnel:                                          # cost-per-rejection order
        batch = [x for x in batch if stage.passes(as_data(x))]          # candidates are data, DC3-126
    if any(c in batch for c in panel.canaries()):                       # DE3-01
        raise EvaluatorBroken(rescore_since=panel.last_clean_batch)
    for x in batch:
        if outlier(x, batch) or envelope_distance(x, panel) > panel.r_env:
            x.status = "quarantined" if envelope_distance(x, panel) > panel.r_env else "exploit_check"
    return batch
# post: no candidate accepted while a canary passed; quarantined never selected
```

**Select the winner honestly.**

```python
def select_winner(archive, plan, registry, ledger):
    short = top_k(archive.passed(), k=plan.shortlist_size)
    for x in short:
        x.shrunk = shrink(x.score, archive.mean(), plan.panel.sigma_v2, plan.panel.sigma_e2)   # IX.2
        x.fresh = reevaluate(x, fresh_instances())                                             # DC3-119
        x.intent = run_intent_tests(x)                                                         # INV-15
    short = [x for x in short if x.intent.passed and independent_panel_ok(x)]                  # INV-14
    held = plan.panel.heldout.look_once(short)                                                 # INV-04, DC3-128
    win = max(held, key=lambda x: x.heldout_score, default=None)
    if win is None or precision_est(win) < registry["dc3.min_precision"]:
        return Report.lead_only(archive, reason="precision below floor")                       # DC3-133
    win.replay_ok = replay(win)                                                                # INV-11
    win.explained = explanation_test(win)                                                      # INV-18
    win.provenance_ok = provenance_check(win)                                                  # DC3-175
    return Report.build(win, archive, denominator=archive.counts(), comparisons=ledger.m)      # INV-01
# post: report has denominator; winner confirmed on held-out; precision >= floor or labelled lead
```

## XV.9 Critical equations

**Governor projection.** Before each generation the governor projects the total spend from what is spent, the generations left, the children per generation n\_g, the generation cost c\_g and the funnel’s expected cost per child:

```latex
\hat C = C_{\mathrm{spent}} + \sum_{g=1}^{G_{\mathrm{left}}} n_g\Big(c_g + \sum_{j=1}^{J} c_j \prod_{i<j} r_i\Big), \qquad \hat C > \mathrm{cap} \ \Rightarrow\ \text{refuse expansion}
```

**Seal order.** The sealed records precede every candidate:

```latex
\max\big(t_{\mathrm{seal}}(\mathrm{evaluator}),\ t_{\mathrm{seal}}(\mathrm{stop}),\ t_{\mathrm{seal}}(\mathrm{heldout})\big) \ <\ \min_{x \in \mathrm{Archive}} t_{\mathrm{create}}(x)
```

## XV.10 Rules

| ID | Rule | Level | Mode | Check |
| --- | --- | --- | --- | --- |
| DC3-191 | Every creative node keeps the records of XV.1 to XV.6, linked as in XV.0, as versioned files (v1 DT-01) | 2 | MUST | R |
| DC3-192 | Sealed fields (evaluator, stop rule, held-out) carry a seal time earlier than the first candidate’s creation time | 1 | MUST | V |
| DC3-193 | The registry is checked for consistency at load; a failed check stops creative nodes until fixed | 2 | MUST | V |
| DC3-194 | A value outside a registry range needs a v1 waiver naming the node and the reason | 3 | MUST | A |
| DC3-195 | Defaults are calibrated from logged searches at each review (v2 DT2-11 applies to dc3 parameters) | 4 | MUST | R |
| DC3-196 | The search report is generated from the archive and ledger, never written by hand | 2 | MUST | V |
| DC3-197 | Candidate status follows the transitions of XII.2 only; any other transition is a violation | 2 | MUST | V |
| DC3-198 | An implementation keeps each function’s postcondition; a change that breaks one is a contract change | 2 | MUST | A |
