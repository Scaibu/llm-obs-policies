### 4.6 Static validation of the graph (O-35, MUST)

Every definition is validated in CI and again at registration. Any failure blocks the merge.

```text
validateDefinition(definition, registry) → Report
├── resolveFragments(definition) → expanded graph                         [kernel]
├── checkContractsExist(graph, registry) → errors                         [cross]
│   └── every `uses` resolves to an active step contract version
├── checkNoCycles(graph) → errors                                         (topological sort)
├── checkReachability(graph) → errors                                     (every step reachable from start)
├── checkDataDependencies(graph, contracts) → errors                      (every `needs` field exists)
├── checkJoins(graph) → errors                                            (quorum ≤ branch count)
├── checkGates(graph) → errors                                            (every gate has timeout and onTimeout)
├── checkLockOrder(graph) → errors                                        (global key order, O-34)
├── checkStateWrites(graph) → errors                                      (no two parallel steps write one path)
├── checkPolicyCompleteness(graph, contracts, profiles) → errors          (O-62)
├── checkCompensation(graph, contracts) → errors                          (O-66: every effect before the pivot compensable)
├── checkCriticalPath(graph, parameters) → errors
│   ├── criticalPath(graph) → steps
│   └── Σ step.deadline on path + Σ gate.timeout on path ≤ process.deadline
├── checkParameters(graph, registry) → errors                             (every referenced parameter has value and source)
├── checkConditionalPredecessors(graph) → errors                          (hard `after` on an optional or conditional step must declare how skipped and not-applicable count)
├── checkCrossProcessCycles(registry) → errors                            (registration time: no cycle among `requiresCompleted` edges)
└── renderDiagram(graph) → generated diagram committed beside the definition   ◄ GEN
```

### 4.7 Illustrative process

*Illustrative only:* a tenant environment provisioning process, showing hard order, parallel branches, a join, a lock, a conditional approval gate and a pivot.

```mermaid
flowchart TD
    S(["start: tenant environment request"]) --> V["validate request<br/>(stage: prepare)"]
    V --> Q["reserve quota<br/>lock: tenant"]
    Q --> N["create namespace"]
    Q --> C["create cloud project"]
    N --> J{"join: all"}
    C --> J
    J --> R["configure access<br/>needs: namespace, project"]
    R --> G{"production?"}
    G -- "yes" --> A["approval gate<br/>timeout: gate.timeout.approval"]
    G -- "no" --> P
    A -- "approved" --> P["register with GitOps<br/>PIVOT: forward-only after this"]
    A -- "rejected" --> X["compensate: release access,<br/>project, namespace, quota"]
    P --> ACT["activate environment"]
    ACT --> NT["notify owner<br/>after: any outcome"]
    NT --> E(["completed"])
```

The same process as a definition structure (*illustrative*):

```text
process {owner}.provision-environment@v1
├── defaults        policyProfile: provisioning-standard · priority: critical · deadline: process.deadline
├── businessKey     {tenant}:{environment}
├── stage prepare
│   ├── validate-request    uses {owner}.validate-environment@v1
│   └── reserve-quota       uses quota.reserve@v2        after [validate-request]  lock {tenant}:quota
├── stage provision         compensationScope: true
│   ├── create-namespace    uses cluster.create-namespace@v1   after [reserve-quota]
│   ├── create-project      uses cloud.create-project@v3       after [reserve-quota]
│   ├── join-infra          join all [create-namespace, create-project]
│   └── configure-access    uses access.bind-roles@v2          needs [create-namespace.output.namespaceId,
│                                                                     create-project.output.projectId]
├── stage approve
│   └── approval            gate approval   when rules.isProduction   timeout gate.timeout.approval
│                                           onTimeout escalate · onReject compensate(scope: provision)
├── stage activate
│   ├── register-gitops     uses gitops.register-environment@v1   pivot: true
│   └── activate            uses {owner}.activate-environment@v1  after [register-gitops]
└── stage finish
    └── notify-owner        uses notification.send@v1   after [{step: activate, outcome: any}]   optional
```

### 4.8 Function structure and internal connections (realizes O-30 to O-35)

Sections 4.1 to 4.5 describe five mechanisms: dependencies, joins, gates, priority and locks. They are not independent. One scheduler cycle runs them in a fixed order, and each one hands a typed result to the next. This section gives the function structure of each mechanism and then shows how they connect. The engine functions named here are the same ones listed in Part XII; where Part XII shows one line, this section shows what is inside it.

#### 4.8.1 One scheduler cycle: the order in which the mechanisms run

```mermaid
flowchart TD
    EV["Event arrives<br/>step result, timer, signal, start"] --> AP["applyEventToState<br/>single writer, step namespace"]
    AP --> DL{"checkProcessDeadline<br/>deadline passed?"}
    DL -- "yes" --> DC["apply deadline class<br/>to the whole instance"]
    DL -- "no" --> RS["readySet<br/>for every node not yet started"]
    RS --> D1["1 dependenciesSatisfied<br/>after, needs, stage order"]
    D1 --> D2["2 conditionHolds<br/>when rule over state"]
    D2 --> D3["3 gatesOpen<br/>signal, approval, timer, condition"]
    D3 --> D4["4 joinsComplete<br/>all, any, quorum, collect"]
    D4 --> D5["5 prerequisitesCompleted<br/>requiresCompleted"]
    D5 --> OR["orderReady<br/>effective priority, then position"]
    OR --> TL["ensureTimeLeft<br/>step.min_remaining"]
    TL --> DEC["decide<br/>DispatchStep, StartTimer, WaitForSignal,<br/>StartChild, Complete"]
    DEC --> DS["dispatchStep"]
    DS --> LK["acquireLocks<br/>lock, serializeBy, global key order"]
    LK -- "Lease" --> ENQ["enqueue on class queue<br/>key, fencing token, deadline"]
    LK -- "Wait" --> WQ["wait in key order<br/>no lease stolen"]
```

The order is part of the contract (O-30 to O-35):

- Readiness is decided **before** locks. A step that is ready but waiting for a lock is still ready; it is not blocked. This keeps lock waits visible as waits (OC-12, OC-13) and not as graph errors.
- [ORC-004.01] Conditions are evaluated **after** dependencies, so a rule never runs for a step whose predecessors have not finished.
- Gates, joins and prerequisites are evaluated **before** priority, so priority only orders steps that are genuinely able to start.
- [ORC-004.02] Time is checked **after** ordering and **before** dispatch, so a step that cannot finish in time is never started.
- [ORC-004.03] Locks are acquired **inside** dispatch, so a lease exists only for a step that is about to run, never for a step that is merely waiting for its turn in the ready set.

#### 4.8.2 Dependencies (4.1, O-30)

```text
dependenciesSatisfied(node, state) → Satisfied | Waiting | Blocked                 (OC-09, OC-10)
├── stageGate(node.stage, state) → Open | Closed
│   ├── previousStageCompleted(stage, state) → bool
│   └── overlapAllowed(stage) → bool                                               (stage declared overlap: true)
├── hardAfter(node.after, state) → Satisfied | Waiting | Blocked
│   └── for each predecessor A: outcomeOf(A, state)
│       ├── succeeded ──► satisfied
│       ├── not yet terminal ──► Waiting
│       └── any other terminal outcome ──► Blocked (the step never runs; A's policy decides the fate)
├── softAfter(node.after[outcome: any], state) → Satisfied | Waiting
│   └── terminal(A, state)                                   succeeded, skipped, rejected, not-applicable all satisfy
├── dataNeeds(node.needs, state) → Satisfied | Waiting | Blocked
│   ├── producerSucceeded(A, state)                                                (implies hard order)
│   └── fieldPresent(A.output, field, state)                                       (field existence proven statically)
└── treatNotApplicable(predecessor, dependentKind) → satisfied | unsatisfied
    └── soft dependents: satisfied · hard dependents: unsatisfied unless the dependent declares otherwise

conditionHolds(node, state) → true | false | notApplicable                          (OC-11)
├── evaluateRule(node.when, state, engine.now) → RuleResult                         [kernel RuleTable]
│   └── reads process state and engine time only, no I/O (O-45, O-51)
└── false ──► markNotApplicable(node)                                               [engine] recorded in history

prerequisitesCompleted(node, state) → Satisfied | Waiting | Failed                  (OC-15)
├── lookupPrerequisite(node.requiresCompleted.process, key) → InstanceStatus        [engine]
├── running or not yet started ──► Waiting at the gate (gate timeout applies)
├── completed ──► Satisfied
└── failed or cancelled ──► Failed ──► apply onPrerequisiteFailed
```

#### 4.8.3 Joins (4.2, O-31, and the sibling rules of 5.1, O-40)

```text
joinsComplete(join, state) → Open | Passed | Impossible                             (OC-14)
├── branchCounts(join.of, state) → { succeeded, failed, running, notApplicable, cancelled }
├── ruleAll(counts) → Passed when every applicable branch succeeded
├── ruleAny(counts) → Passed on the first success
├── ruleQuorum(counts, n) → Passed when succeeded ≥ n
├── ruleCollect(counts) → Passed when every branch is terminal; carries per-branch results
└── isImpossible(counts, join) → bool
    └── succeeded + running < n (quorum) or no branch can still succeed (all, any)

onJoinDecision(instance, join, decision) → Decisions
├── Passed ──► applySiblingRule(join)
│   ├── any ──► cancelRunningSiblings(join)  then  compensateCompletedSiblings(join) when they had effects
│   └── quorum ──► cancelRunningSiblings(join)
├── Impossible ──► onImpossible action                                              (policy action, 7.3)
│   ├── failFast ──► cancelRunningSiblings(join)  then  compensate per policy
│   └── continue ──► wait for siblings, then apply the policy with all results known
└── recordJoinDecision(join, decision, counts)                                      [engine][log]
```

A branch marked `not-applicable` is counted as `notApplicable`. It is neither a success nor a failure: `all` ignores it, and `quorum(n)` counts only applicable branches. The validator rejects a quorum that could exceed the number of applicable branches (checkJoins).

#### 4.8.4 Gates (4.3, O-32)

```text
openGate(instance, gate) → void                                                     [engine]
├── releaseLocksBeforeWait(instance, gate)                                          (O-34: never held across a wait)
├── startTimer(instance, gate, engine.now + gate.timeout.{gate})                    timeout is mandatory
├── signal gate ──► registerSignalWait(instance, gate.signal)
├── approval gate ──► createApprovalItem(instance, gate, approvers, manual.response_deadline)
├── timer gate ──► startTimer(instance, gate, until computed from state and engine.now)
└── condition gate
    ├── scheduleQuery(node, polling.interval.{step})                                polling path
    └── registerCallbackWait(instance, gate)                                        callback path, both active

onGateEvent(instance, gate, event) → Decisions
├── drainInbox(instance, gate) → Event[]                                            (OC-38: early arrivals stored, applied now)
├── matches(gate, event) → bool                                                     signal id, callback id, approver identity
├── firstWins(gate, event) → Accept | Ignore                                        (callback and poll race, duplicates, OC-39, I-45)
├── closeGate(instance, gate, how) → void                                           cancels the timer, records how it closed
└── approval gate ──► recordApprover(identity)  then  approved ──► continue · rejected ──► business outcome rejected

onGateTimeout(instance, gate) → Decisions
├── ignored when the instance is terminal or the gate is already closed
└── applyAction(gate.onTimeout)                                                     retry, escalate, compensate, fail, skip, alternate
```

#### 4.8.5 Priority (4.4, O-33)

```text
orderReady(readySet, state, engine.now) → StepNode[]
├── effectivePriority(node, instance, engine.now) → number
│   ├── basePriority(node.priority ?? process.priority)
│   └── agingBoost(waitingSince, priority.aging_interval)                           (OC-16)
├── sortBy(effectivePriority descending, declaredPosition ascending)                position is a tie-breaker only
└── limitByInstanceConcurrency(ordered, instance.concurrency) → StepNode[]

selectQueue(process.priority) → TaskQueue
├── queueFor(priorityClass)                                                         critical | normal | background
├── withinClassCapacity(queue, queue.max_concurrency.{priority}) → bool             bulkhead per class
├── tenantAdmission(tenant, class, tenant.fair_share) → Admit | Defer               (I-157)
└── ageWaiting(queue, priority.aging_interval)                                      waiting work rises, never starves

backlogWatch(queue) → Alert | ok                                                    (OC-21, OC-67)
```

#### 4.8.6 Mutual exclusion and per-key order (4.5, O-34)

```text
acquireLocks(node.lock, node.serializeBy, keyOrder) → Lease[] | Wait                (OC-12, OC-13)
├── resolveKeys(node, state) → Key[]                                                from state, never from a host value
├── sortKeys(keys) → Key[]                                                          the single global order
├── for each key in order
│   ├── tryAcquire(key, owner = instance:step:attempt, lock.lease_ttl) → Lease | Held
│   ├── Held ──► wait on this key in queue order; earlier keys stay held             safe because every holder uses the same order
│   └── Lease ──► mint fencingToken(lease) → int, strictly increasing per key        (I-150)
├── serializeBy ──► enqueueForKey(key, instance) → position by start order
└── nextForKey(key) → the earliest waiting instance

renewLease(lease) every lock.renew_interval → ok | LostLease
└── LostLease ──► stop effects, report outcome lost                                 (OC-23, OC-42)

releaseLocks(lease) → void
├── on any terminal step outcome
├── before any gate or timer wait                                                   (O-34)
└── on cancellation of the step

provider side: ensureFencingToken(task.token) rejects any token lower than the highest seen for the key   (OC-23)
```

#### 4.8.7 Validator checks that connect the mechanisms

`validateDefinition` (4.6) is the static counterpart of the cycle in 4.8.1. Two checks are added here because the edge cases in 4.10 need them:

```text
checkConditionalPredecessors(graph) → errors
└── a hard `after` or `needs` on an optional or conditional step must declare how not-applicable and skipped count (EC-01, EC-02)

checkCrossProcessCycles(registry) → errors                                          (registration time)
└── the graph of requiresCompleted edges between processes for the same key has no cycle (EC-14)
```

#### 4.8.8 How the mechanisms hand data to each other

- **Dependencies to conditions.** Produces the set of nodes whose predecessors are all terminal. Consumed by `conditionHolds`. Contract: node states in process state.
- **Conditions to gates.** Produces nodes that are applicable (not `not-applicable`). Consumed by `gatesOpen`. Contract: a recorded `not-applicable` mark in history.
- **Gates to joins.** Produces nodes whose gates are open and the recorded way each gate closed. Consumed by `joinsComplete`, which reads gate outcomes as branch outcomes.
- **Joins to prerequisites.** Produces nodes at which every join has passed, with per-branch results. Consumed by `prerequisitesCompleted`.
- **Prerequisites to priority.** Produces the final ready set. Consumed by `orderReady`, which assigns effective priority.
- **Priority to time.** Produces an ordered list limited by instance concurrency. Consumed by `ensureTimeLeft`, which rejects steps that cannot finish.
- **Time to dispatch.** Produces `DispatchStep` decisions with a deadline equal to the minimum of the step deadline and the process remainder (`deadlineFor`).
- **Dispatch to locks.** Produces the keys. `acquireLocks` returns leases and fencing tokens, or a wait.
- **Locks to the queue.** Produces a task with `{input, key, token, deadline, traceparent}`. `selectQueue` picks the class queue; `tenantAdmission` decides whether it goes now.
- **Queue to the provider.** The step handler checks the token, deadline and key (Part XII.3). A stale token yields outcome `lost`, which re-enters the cycle at the top.

### 4.9 Invariants of ordering, concurrency and priority

[ORC-004.04] Twenty statements that must hold at every moment for every instance. Each names the function or check that guarantees it. The Integration Contract column shows only identifiers this contract already cites; a dash means the invariant is specific to orchestration. Link targets for the Integration Contract are textual identifiers because that document lives outside this folder.

| ID | Invariant | Guaranteed by | Rules and checks | Integration Contract |
| --- | --- | --- | --- | --- |
| IV-01 | The graph is acyclic and every step is reachable from the start. | `checkNoCycles`, `checkReachability` | [O-35](#46-static-validation-of-the-graph-o-35-must) | none |
| IV-02 | Ordering exists only as declared dependency kinds; never as code position, sleeps, polling loops or shared flags. | Forbidden-construct checks; `validateDefinition` | [O-30](#41-dependency-kinds-o-30-must), [O-101](#131-what-never-appears-o-101-must) | none |
| IV-03 | A hard `after` step starts only after every predecessor has succeeded, and a stage starts only after the previous stage completed unless `overlap: true`. | `hardAfter`, `stageGate` | [O-30](#41-dependency-kinds-o-30-must), OC-09 | none |
| IV-04 | A soft `after` step starts only after every predecessor reached a terminal outcome. | `softAfter` | [O-30](#41-dependency-kinds-o-30-must), OC-10 | none |
| IV-05 | A `needs` field exists in the producer's output contract, and `needs` implies hard order. | `checkDataDependencies`, `dataNeeds` | [O-30](#41-dependency-kinds-o-30-must), [O-80](#part-x-data-between-steps) | none |
| IV-06 | A step input is built only from its declared mapping; a step never reads the whole state. | `buildStepInput`; state-write and mapping lint | [O-80](#part-x-data-between-steps), [O-44](#54-single-writer-of-process-state-o-44-must) | none |
| IV-07 | A false condition marks the step `not-applicable`, recorded in history. It is never a failure and never a silent skip. | `conditionHolds`, `markNotApplicable` | [O-30](#41-dependency-kinds-o-30-must), OC-11 | none |
| IV-08 | Every join declares a rule; a quorum never exceeds the applicable branch count; an impossible quorum fails at once. | `checkJoins`, `isImpossible` | [O-31](#42-joins-o-31-must), OC-14 | none |
| IV-09 | Parallel branches always meet at a join or at the end of a stage. | `checkJoins` | [O-40](#51-parallel-branches-o-40-must) | none |
| IV-10 | Every gate has `gate.timeout.{gate}` and an `onTimeout` action. | `checkGates`, `openGate` | [O-32](#43-gates-o-32-must), OC-43 | none |
| IV-11 | Gate time comes from engine time only; when a callback and a poll can both end a wait, the first wins and the rest are ignored. | `startTimer`, `firstWins` | [O-32](#43-gates-o-32-must), [O-45](#55-determinism-o-45-must), OC-37, OC-39, OC-64 | I-45 |
| IV-12 | Priority never changes correctness; the same inputs give the same outcome under any priority assignment. | Priority-independence test; `orderReady` is the only reader of priority | [O-33](#44-priority-o-33-must) | none |
| IV-13 | Capacity is isolated: a lower class cannot consume capacity reserved for a higher class, and within a class no tenant exceeds its fair share while others wait. | Per-class queues; `tenantAdmission` | [O-33](#44-priority-o-33-must), [O-42](#53-concurrency-limits-o-42-must), OC-18, OC-21 | I-157 |
| IV-14 | Waiting work gains priority over time; no ready step waits without bound. | `agingBoost`, `backlogWatch` | [O-33](#44-priority-o-33-must), OC-16, OC-67 | none |
| IV-15 | Locks are always acquired in the single global key order. | `checkLockOrder`, `sortKeys` | [O-34](#45-mutual-exclusion-and-per-key-order-o-34-must), OC-12 | I-150 |
| IV-16 | Every effect under a lock carries the fencing token, and the provider rejects any token lower than the highest it has seen. | `fencingToken`, `ensureFencingToken` | [O-34](#45-mutual-exclusion-and-per-key-order-o-34-must), OC-23, OC-63 | I-150 |
| IV-17 | A lock is never held across a gate or a long timer; waiting releases it and the state is re-checked on re-acquire. | `releaseLocksBeforeWait`, `releaseLocks` | [O-34](#45-mutual-exclusion-and-per-key-order-o-34-must) | I-150 |
| IV-18 | Instances sharing a `serializeBy` key run that step one at a time, in the start order of the instances waiting for it. | `enqueueForKey`, `nextForKey` | [O-30](#41-dependency-kinds-o-30-must), OC-13 | none |
| IV-19 | No step starts unless it can finish: the critical path fits `process.deadline`, and a step's deadline is the minimum of its own and the process remainder. | `checkCriticalPath`, `ensureTimeLeft`, `deadlineFor` | [O-35](#46-static-validation-of-the-graph-o-35-must), [O-70](#78-process-deadline-and-stuck-detection-o-70-must), OC-17, OC-53 | I-151 |
| IV-20 | The scheduler is deterministic: the ready set is a pure function of the graph, the process state and engine time. The same history gives the same decisions. | Determinism lint; replay tests; nondeterminism detection | [O-45](#55-determinism-o-45-must), [O-91](#112-deterministic-replay-o-91-must), [O-92](#113-replay-tests-o-92-must), OC-65 | none |

