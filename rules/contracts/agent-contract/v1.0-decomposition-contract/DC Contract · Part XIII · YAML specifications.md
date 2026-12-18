# DC Contract · Part XIII · YAML specifications

Dec 17, 2026 · @Chief

This part gives the record formats that every other part refers to. An agent that decomposes a problem writes these records; a verifier, an auditor or another agent reads them. Records are the only memory a decomposition has, so a step that leaves no record did not happen. Labels are Y.n. Rule IDs are DC-125 to DC-129. Every number in these records that is a limit or a default is a parameter from the registry in Y.9 (H-06), never a constant typed into a record.

## Y.0 How the records link

```mermaid
erDiagram
  PROBLEM_CARD ||--o| DECOMPOSITION_RECORD : "is split by"
  DECOMPOSITION_RECORD ||--|{ PROBLEM_CARD : "creates children"
  DECOMPOSITION_RECORD ||--o{ INTERFACE : "declares"
  DECOMPOSITION_RECORD ||--|| MERGE_SPEC : "is closed by"
  PROBLEM_CARD ||--o{ RESULT_ENVELOPE : "is answered by"
  PROBLEM_CARD ||--o| BRIEF : "is delegated with"
  PROBLEM_CARD ||--o{ LEDGER_ENTRY : "rests on"
  RESULT_ENVELOPE ||--o{ LEDGER_ENTRY : "cites"
  WAIVER }o--|| PROBLEM_CARD : "relaxes a rule for"
  PARAMETER_REGISTRY ||--o{ PROBLEM_CARD : "sets limits for"
```

## Y.1 Problem card

The card is the problem object P = (S₀, G, C, B, O) of I.2 written down. No work starts on a problem without one.

```yaml
problem_card:
  id: DCN-0007                 # unique, stable across retries (IX.9 E7)
  parent: DCN-0002             # null for the root
  requester: owner-of-the-root # a person or a parent node, never "unknown"
  state: carded                # lifecycle state of I.6
  statement: >
    One paragraph in plain words: what is wanted and why.
  initial_state:               # S0: what is true now, each line a ledger id
    - L-0031
    - L-0032
  goal:                        # G: tests that decide success
    - id: G1
      test: "Output passes acceptance suite AS-7 on the frozen inputs"
  constraints:                 # C: must hold for any acceptable solution
    - id: C1
      text: "No change to the public interface IF-3"
      owner_child: DCN-0009    # every constraint is owned by one child (III.4)
  budget:                      # B, in the units of Y.9
    cost: 40
    wall_time: 6h
    reserve_fraction: dc.merge_reserve_fraction
  outputs:                     # O: what is handed back, by type
    - name: report
      type: result_envelope
  required_grade: E3           # VI.10 E8
  assumptions: [L-0040]        # open assumptions this card relies on
  load_bearing: [L-0040]       # those that would change the action (X.8 E8)
  depth: 2                     # must stay below dc.max_depth
  backtracks_used: 0           # counted against dc.max_backtracks
  created: 2026-12-17T10:00:00+05:30
```

## Y.2 Acceptance tests and solve witness

Written in VI.1 before any solving step, and completed when the node is verified.

```yaml
acceptance:
  node: DCN-0007
  written_before_solving: true
  groups:                      # VI.2
    goal_cases:      [T1, T2, T3]
    constraint_checks: [T4]
    interface_checks:  [T5]
    edge_cases:        [T6, T7]
witness:
  node: DCN-0007
  method: work_backwards        # VI.3
  steps_taken: 9
  stuck_events: 0               # counted against dc.stuck_steps
  verification:
    level: V2                   # V0..V3
    verifier: agent-b           # not the solver for V2 and above
    blind_to_solution_path: true
    results: {T1: pass, T2: pass, T3: pass, T4: pass, T5: pass, T6: pass, T7: pass}
  grade_awarded: E3
  uncovered_claims: []          # claims no test touched (VI.10 E7)
```

## Y.3 Decomposition record

```yaml
decomposition:
  parent: DCN-0002
  logical_form: AND             # AND, OR, case, induction, witness, inversion (L.3)
  seam: "Data model vs presentation"
  seam_gain_estimate: 3.1       # > 0 required (III.3, MA.2)
  children: [DCN-0007, DCN-0008, DCN-0009]   # count within dc.min_children..dc.max_children
  coverage:
    goals:       {G1: DCN-0007, G2: DCN-0008}
    constraints: {C1: DCN-0009}
    exclusive: true
    scope_creep: none
  obligations:                  # L.1
    soundness: "AS-7 on merged output follows from child suites plus IF-3"
    coverage:  "Every G and C above has exactly one owner"
    interface: "Post of 0007 implies Pre of 0008 (IF-3)"
  graph:
    edges: [[DCN-0007, DCN-0008]]
    acyclic: true
    critical_path: [DCN-0007, DCN-0008]
  merge_spec: MS-0002
  alternatives_considered: 2    # at least dc.min_candidate_approaches
```

## Y.4 Interface

```yaml
interface:
  id: IF-3
  version: 1.2.0                # compatible change only within a major (IV.7 E3)
  producer: DCN-0007
  receivers: [DCN-0008]
  schema:
    type: object
    fields:
      records: {type: list, item: Record, max_items: 10000}
      generated_at: {type: timestamp}
  guarantees: ["records sorted by key", "no duplicate keys"]   # Post
  assumptions: ["keys are ASCII"]                              # Pre on the producer's input
  golden_example: ex/IF-3-golden.json
  items: 2                      # at most dc.atom_max_interface_items for an atom
  owner: DCN-0002
```

## Y.5 Merge spec

```yaml
merge_spec:
  id: MS-0002
  parent: DCN-0002
  operator: composition         # union, composition, conjunction, assembly, fold, selection, synthesis
  order: [DCN-0007, DCN-0008, DCN-0009]
  algebra:
    associative: true
    commutative: false
    idempotent: false
  cross_terms:                  # VII.7 E5
    - between: [DCN-0007, DCN-0009]
      test: T-X1
  conflict_policy: stop_and_ask # or a named rule from VII
  inputs_must_be: verified      # DC-INV-04
  stubs_allowed: false          # DC-INV-05
  reserve: dc.merge_reserve_fraction
```

## Y.6 Brief

```yaml
brief:
  node: DCN-0008
  from: orchestrator-a
  to: agent-c
  depth: 1                      # below dc.max_delegation_depth
  goal: "Build the presentation layer from IF-3 records"
  acceptance: [T1, T2, T5]
  interfaces: [IF-3]
  constraints: [C2]
  budget: {cost: 10, wall_time: 2h}
  timeout: dc.delegate_timeout
  ledger_extract: [L-0031, L-0040]   # only what the child needs
  not_allowed: ["change IF-3", "contact anyone outside this run"]
  stop_and_ask_when: ["a constraint cannot be met", "the budget will run out"]
  return_format: result_envelope
  idempotency_key: sha256-of(node, version, inputs)
```

## Y.7 Result envelope

```yaml
result_envelope:
  node: DCN-0008
  status: verified              # verified, failed, escalated, partial
  outputs: {presentation: out/pres.bundle}
  grade: E3
  witness: W-0008
  claims:
    - {text: "All 7 tests pass", grade: E3, ledger: L-0101}
  open_assumptions: []
  cost_used: {cost: 8, wall_time: 1.5h}
  failures: []                  # F1..F10 of VIII.1, with evidence, if any
  taint: []
  notes_for_merge: "Uses IF-3 1.2.0"
```

## Y.8 Ledger entry

```yaml
ledger_entry:
  id: L-0040
  claim: "The upstream feed delivers at most 10,000 records per run"
  state: assumed                # unknown, assumed, tested, established, falsified, quarantined
  grade: E1
  source: "Feed owner's documentation, read 2026-12-17"
  refuting_test: "Count records over the last 30 runs"
  load_bearing: true
  ttl: dc.fact_ttl
  derived_from: []
  used_by: [DCN-0007]
```

## Y.9 Parameter registry

Every parameter used anywhere in this contract, with its default and its admissible range (MA.10). A run may change a value inside its range by recording the change; a value outside the range needs a waiver (Y.10).

```yaml
parameter_registry:
  dc.trivial_max_steps:          {default: 3,    range: [1, 10],      used_in: [I, III]}
  dc.fact_ttl:                   {default: 7d,   range: [1h, 90d],    used_in: [II, X]}
  dc.reduction_budget_fraction:  {default: 0.10, range: [0.02, 0.30], used_in: [II]}
  dc.min_candidate_approaches:   {default: 2,    range: [2, 5],       used_in: [II, III]}
  dc.min_children:               {default: 2,    range: [2, 2],       used_in: [III]}
  dc.max_children:               {default: 7,    range: [3, 12],      used_in: [III]}
  dc.max_depth:                  {default: 5,    range: [2, 8],       used_in: [III, IX]}
  dc.atom_budget:                {default: 1h,   range: [5m, 1d],     used_in: [III]}
  dc.atom_max_interface_items:   {default: 10,   range: [3, 20],      used_in: [III, IV]}
  dc.max_fixpoint_rounds:        {default: 5,    range: [2, 20],      used_in: [V]}
  dc.max_parallel:               {default: 4,    range: [1, 64],      used_in: [V, IX]}
  dc.skeleton_min_stages:        {default: 3,    range: [2, 6],       used_in: [V]}
  dc.replan_factor:              {default: 1.5,  range: [1.2, 3.0],   used_in: [V]}
  dc.stuck_steps:                {default: 5,    range: [2, 20],      used_in: [VI]}
  dc.merge_reserve_fraction:     {default: 0.15, range: [0.05, 0.40], used_in: [I, VII]}
  dc.max_retries:                {default: 2,    range: [0, 5],       used_in: [VIII]}
  dc.max_backtracks:             {default: 3,    range: [0, 10],      used_in: [I, VIII]}
  dc.delegate_timeout:           {default: 3x_estimate, range: [1.5x, 10x], used_in: [IX]}
  dc.max_delegation_depth:       {default: 2,    range: [1, 4],       used_in: [IX]}
  dc.calibration_tolerance:      {default: 0.10, range: [0.02, 0.20], used_in: [X, XV]}
```

## Y.10 Waiver

Follows H-03: a waiver has an owner and an expiry, relaxes one rule for one scope, and never relaxes a level 1 rule.

```yaml
waiver:
  id: W-DC-0003
  rule: DC-34                  # the rule relaxed
  scope: DCN-0002 and its children
  reason: "The problem cannot be split below depth 5 without losing the seam"
  owner: owner-of-the-root      # a person, never an agent
  granted: 2026-12-17
  expires: 2026-12-24
  compensating_check: "Extra V2 review of every depth-5 node"
```

## Y.11 Diagrams and critical equations

**When a record is valid.** A record is well formed when it parses, every field has its type, and every reference resolves.

```mermaid
flowchart LR
  R[Record written] --> P{Parses}
  P -- no --> X[Reject]
  P -- yes --> T{Fields have their types}
  T -- no --> X
  T -- yes --> F{Every id it names exists}
  F -- no --> X
  F -- yes --> L{Every limit is a registry parameter in range}
  L -- no --> W{Waiver in force}
  W -- no --> X
  W -- yes --> A[Accept]
  L -- yes --> A
```

**E1 Well-formedness.** For a record r with schema Σ and the set of ids in the run, Ids:

```latex
\mathrm{valid}(r) \iff r \models \Sigma \;\wedge\; \mathrm{refs}(r) \subseteq \mathrm{Ids} \;\wedge\; \forall \theta \in \mathrm{params}(r): \theta \in [\theta_{\min}, \theta_{\max}] \vee \mathrm{waived}(\theta)
```

**E2 Coverage written as maps.** The goal and constraint maps of Y.3 are total functions onto the children:

```latex
\mathrm{own}: G \cup C \to \{P_1, \dots, P_n\} \ \text{is total}, \qquad \mathrm{exclusive} \iff |\mathrm{own}^{-1}(g)| = 1 \ \forall g
```

**E3 Idempotency key.** Two runs of the same node with the same inputs get the same key, so a retried delegation is recognized and not done twice:

```latex
k(v) = H\big(\mathrm{id}(v) \,\|\, \mathrm{version}(v) \,\|\, H(\mathrm{inputs}(v))\big)
```

**E4 Budget arithmetic on the cards.** Children’s budgets plus the merge reserve never exceed the parent’s:

```latex
\sum_{i=1}^{n} B_i + \rho\, B_P \le B_P, \qquad \rho = \texttt{dc.merge\_reserve\_fraction}
```

**E5 Parameter in range.**

```latex
\theta_{\text{run}} \in [\theta_{\min}, \theta_{\max}] \;\vee\; \exists w \in \mathrm{Waivers}: \mathrm{rule}(w) \ni \theta \wedge t_{\text{now}} < \mathrm{expires}(w)
```

## Y.12 Rules

| ID | Rule | Level | Mode | Check |
| --- | --- | --- | --- | --- |
| DC-125 | Every node has a problem card (Y.1) before any work on it, and acceptance tests (Y.2) before its first solving step. | 2 | MUST | R |
| DC-126 | Every split writes a decomposition record (Y.3) and a merge spec (Y.5) before any child is scheduled. | 2 | MUST | R |
| DC-127 | Every delegation sends a brief (Y.6) and every child returns a result envelope (Y.7); free-form replies are not merged. | 2 | MUST | V |
| DC-128 | Every limit, threshold or default in a record is a parameter from the registry (Y.9), inside its range or covered by a waiver (Y.10) in force. | 3 | MUST | V, A |
| DC-129 | A waiver names a person as owner, an expiry and a compensating check, and never relaxes a level 1 rule. | 1 | MUST | A |
