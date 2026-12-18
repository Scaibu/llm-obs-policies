# DC Contract · Part XIV · Critical pseudocode

Dec 17, 2026 · @Chief

This part writes the whole method as code an agent can follow step by step. The pseudocode is normative in what it checks and in what order; names of helpers and the language it is written in are not. Labels are PC.n. Rule IDs are DC-130 to DC-134. Records are those of XIII; parameters are those of Y.9; failure kinds F1 to F10 are those of VIII.

## PC.0 Call graph

```mermaid
flowchart TD
  S[solve P] --> R[reduce P]
  R --> A{atomic?}
  A -- yes --> SA[solve_atom]
  A -- no --> D[decompose]
  D --> SC[schedule]
  SC --> S2[solve each child, recursively or by delegate]
  S2 --> M[merge]
  SA --> V[verify]
  M --> V
  V -- pass --> Done[return result envelope]
  V -- fail --> B[backtrack]
  B --> R
  B --> E[escalate]
```

## PC.1 The main loop

```text
function solve(card P, depth d) -> result_envelope:
    require card_is_valid(P)                       # Y.11 E1
    require d < dc.max_depth                       # else DE-05 path
    loop:
        P := reduce(P)                             # PC.2, Part II
        if is_trivial(P) or is_atomic(P):          # III.5
            r := solve_atom(P)                     # PC.5
        else:
            D := decompose(P)                      # PC.3
            if D == NONE:                          # no seam with positive gain
                r := solve_atom_or_escalate(P)     # DE-05
            else:
                plan := schedule(D)                # PC.4
                results := run(plan, d + 1)        # PC.7 for delegated children
                r := merge(D.merge_spec, results)  # PC.6
        v := verify(P, r)                          # PC.5 verify part
        if v.pass:
            ledger.record(P, r, v.grade)
            return envelope(P, r, status = verified, grade = v.grade)
        action := backtrack(P, v.failure)          # PC.8
        if action == ESCALATE:
            return envelope(P, r, status = escalated, failure = v.failure)
        # otherwise loop with the revised card
```

## PC.2 Reduce to first principles

```text
function reduce(card P) -> card:
    spend at most dc.reduction_budget_fraction * P.budget
    for claim c in premises(P):
        classify c as fact, assumption, convention or belief    # II
        if c is fact and age(c) > dc.fact_ttl: c.state := assumed
        if c is assumption: ledger.add(c, refuting_test(c), load_bearing(c))
        if c is convention or belief and it constrains the approach:
            mark c as removable; note what changes if it is removed
    approaches := candidate_approaches(P)
    require |approaches| >= dc.min_candidate_approaches
    P.approach := argmax over approaches of expected_value(a) - cost(a)
    return P
```

## PC.3 Decompose

```text
function decompose(card P) -> decomposition or NONE:
    seams := find_seams(P)                         # low coupling cuts, III.3
    best := NONE
    for s in seams:
        children := split(P, s)
        if not (dc.min_children <= |children| <= dc.max_children): continue
        if not covers(children, P.goal, P.constraints): continue   # III.4
        if gain(P, s) <= 0: continue                # MA.2
        if best == NONE or gain(P, s) > gain(P, best.seam): best := record(P, s, children)
    if best == NONE: return NONE
    best.interfaces := declare_interfaces(best)    # IV, Y.4
    best.merge_spec := write_merge_spec(best)      # VII, Y.5
    assign budgets so that sum(child budgets) + reserve <= P.budget   # Y.11 E4
    return best
```

## PC.4 Schedule

```text
function schedule(decomposition D) -> plan:
    G := dependency_graph(D)
    if has_cycle(G):
        G := break_cycles(G)                       # V.2: fixed point, stub, or re-cut
    order := topological_order(G)                  # MM.3
    for v in order: slack(v) := latest_start(v) - earliest_start(v)
    key(v) := (on_critical_path(v), -slack(v), risk(v), -cost(v))   # V.9 E6
    return plan(order, key, width = dc.max_parallel)
```

## PC.5 Solve an atom and verify it

```text
function solve_atom(card P) -> result:
    tests := write_acceptance_tests(P)             # before any step, VI.1
    method := choose_method(P)                     # VI.3
    stuck := 0
    while not all_pass(tests) and within_budget(P):
        step := smallest_observable_step(method)
        observe(step)
        if progress(step): stuck := 0 else stuck := stuck + 1
        if stuck >= dc.stuck_steps:
            method := next_method(P, method)
            if method == NONE: return failure(F2)  # verification keeps failing, VI.8
            stuck := 0
    return result(P, witness)

function verify(card P, result r) -> verdict:
    level := level_for(P.required_grade)          # VI.10 E8
    checker := solver if level == V1 else independent_agent(blind = true)
    outcome := checker.run(P.acceptance, r)
    return verdict(pass = outcome.all_pass, grade = grade_of(level, outcome))
```

## PC.6 Merge

```text
function merge(merge_spec M, results R) -> result:
    for r in R:
        require r.status == verified               # DC-INV-04
        require not r.is_stub                      # DC-INV-05
        require r.interface_versions compatible with M
    conflicts := detect_conflicts(R)               # VII.7 E3
    if conflicts not empty:
        if M.conflict_policy == stop_and_ask: return failure(F5, conflicts)   # merge fails
        R := resolve(conflicts, M.conflict_policy)
    out := fold(M.operator, M.order, R)            # associative fold when allowed
    for t in M.cross_terms: require run(t, out) == pass
    return out
```

## PC.7 Delegate

```text
function delegate(card P, depth d) -> result_envelope:
    require d <= dc.max_delegation_depth
    if not worth_delegating(P): return solve(P, d)  # IX.9 E1
    b := brief(P)                                  # Y.6, sufficient by IX.9 E3
    key := idempotency_key(P)                      # Y.11 E3
    if cache.has(key): return cache.get(key)
    send(b) to agent chosen by trust and load
    env := wait_for(key, timeout = dc.delegate_timeout)
    if env == TIMEOUT:                             # IX.7: presumed failed
        cancel_or_fence(agent, key)                # before any reassignment
        return failure(presumed_failed, key)       # Part VIII decides retry or re-split
    require env matches Y.7 and env.node == P.id
    trust.update(agent, env)                        # IX.9 E4
    return env
```

## PC.8 Backtrack

```text
function backtrack(card P, failure f) -> action:
    taint := least_fixed_point(f.cause, derived_from)   # VIII.8 E2
    mark every node and claim in taint as tainted
    p := deepest ancestor whose premises are untainted  # return point, VIII.8 E1
    if retries(P, f.kind) < dc.max_retries and f.kind is transient: return RETRY
    if P.backtracks_used >= dc.max_backtracks: return ESCALATE
    if expected_value(continue from p) < expected_value(escalate): return ESCALATE   # no sunk cost
    P.backtracks_used := P.backtracks_used + 1
    revise card at p with what the failure taught
    return REDUCE_AGAIN
```

## PC.9 Diagrams and critical equations

**Node states as the code moves them.**

```mermaid
sequenceDiagram
  participant O as Orchestrator
  participant C as Child agent
  participant V as Verifier
  O->>O: reduce, decompose, schedule
  O->>C: brief with acceptance tests
  C->>C: solve_atom
  C-->>O: result envelope
  O->>V: verify, blind to solution path
  V-->>O: pass with grade or failure kind
  O->>O: merge or backtrack
```

**E1 Cost recurrence.** For a node with children P₁ to Pₙ, with reduction r, decomposition d, merge m and verification v costs:

```latex
T(P) = r(P) + d(P) + \sum_{i=1}^{n} T(P_i) + m(P) + v(P), \qquad T(\text{atom}) = r + s + v
```

**E2 Wall time with parallel children.** Bounded by the critical path, never below it:

```latex
W(P) = r(P) + d(P) + \max_{\text{paths } \pi} \sum_{i \in \pi} W(P_i) + m(P) + v(P)
```

**E3 Balanced tree total.** With branching factor b, depth k, and constant overhead h per internal node:

```latex
T = b^{k}\, T_{\text{atom}} + h \sum_{j=0}^{k-1} b^{j} = b^{k}\, T_{\text{atom}} + h\,\frac{b^{k}-1}{b-1}
```

The overhead term grows with the number of internal nodes, which is why atom dust (DA-02) costs more than it saves.

**E4 The loop terminates.** Each pass through PC.1 either returns or increases backtracks\_used or the retry count, both bounded, and each recursive call increases depth, bounded by dc.max\_depth:

```latex
\mu(P) = \big(\texttt{dc.max\_depth} - d,\; \texttt{dc.max\_backtracks} - b,\; \texttt{dc.max\_retries} - r\big) \in \mathbb{N}^3, \quad \mu \text{ decreases lexicographically}
```

The full argument is MM.2.

**E5 Stuck detection.** A method is abandoned when no progress is seen in a window:

```latex
\mathrm{stuck}(t) \iff \sum_{\tau = t - k + 1}^{t} \mathbb{1}[\mathrm{progress}(\tau)] = 0, \qquad k = \texttt{dc.stuck\_steps}
```

## PC.10 Rules

| ID | Rule | Level | Mode | Check |
| --- | --- | --- | --- | --- |
| DC-130 | An agent’s run follows the order of PC.1: reduce, then atom test or decompose, then schedule, solve, merge, verify, and backtrack on failure. A step may be empty but not skipped or reordered. | 2 | MUST | A |
| DC-131 | Acceptance tests are written before the first solving step of an atom (PC.5) and are not weakened after a failure without a recorded reason and a new review. | 2 | MUST | R, A |
| DC-132 | Merge refuses any input that is not verified, is a stub, or carries an incompatible interface version (PC.6). | 1 | MUST | V |
| DC-133 | Every recursion and loop in a run is bounded by depth, backtrack, retry and timeout parameters, so the run always ends in verified, failed or escalated (PC.9 E4). | 2 | MUST | A |
| DC-134 | A delegated child is called with an idempotency key, so a retry after a timeout cannot do the same work twice or merge it twice. | 2 | MUST | R |
