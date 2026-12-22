## Part VII: Failure Handling

### 7.1 Why hand-written checks fail at this scale (O-60)

A process with twenty steps, each able to fail in a dozen ways, has hundreds of failure paths. Writing each one as an `if` branch produces a definition nobody can review, with gaps nobody can find. This contract replaces hand-written branches with three things:

1. **A fixed set of failure classes** that every step outcome maps to (Part VII.2).
2. **A fixed set of policy actions** (Part VII.3).
3. **A policy matrix** that assigns an action to every (step, failure class) pair, built from reusable profiles and checked for completeness by CI (Part VII.4).

[ORC-007.01] The sixty-plus situations that a large process must handle (Part VIII) are then not sixty code paths; they are rows that resolve to a small number of well-tested actions.

### 7.2 Failure classes (O-61, MUST)

Every step outcome is mapped by the provider's step handler to exactly one class. The mapping from the kernel `PortError` kinds (Harmonization H-31) is fixed. The `credential`, `unknown`, `deadline`, `lost` and `cancelled` classes are raised by the step handler or the engine rather than mapped from a domain error.

| Class | Meaning | PortError kind (Harmonization H-31) | Retried | Carries | Platform default action | Checks | Integration Contract |
| --- | --- | --- | --- | --- | --- | --- | --- |
| `succeeded` | The step did what it promised. | ok | not applicable | output | Record output in the step namespace; continue. | OC-25, OC-34 | none |
| `rejected` | A business rule refused. Final. A valid business outcome. | `rejected` | never | reason code | `compensate(process)`, then outcome `rejected`. | OC-26 | none [ORC-007.02] |
| `invalid` | The input was wrong. A bug in the process or a contract mismatch. | `invalid`, `internal` | never | none | `fail` and alert the process owner. | OC-27, OC-34, OC-72 | none [ORC-007.03] |
| `conflict` | A concurrent change. A retry after a fresh read may succeed. | `conflict` | yes, same key | none | `retry`, then `escalate`. | OC-28 | none |
| `transient` | The provider or its dependency is temporarily unavailable. | `unavailable` | only when the adapter reported `attemptsExhausted` (H-40) | none | `retry`, then `pause`. | OC-19, OC-29, OC-56 | none |
| `throttled` | Rate or quota limit. | `throttled` | after the retry-after time | retry-after time | `waitAndRetry`, then `escalate`. | OC-20, OC-31 | none |
| `unknown` | The call timed out or the connection dropped after the request was sent. The effect may or may not have happened. | raised by the handler or engine | never blindly; looked up first | none | `resolve`. | OC-30, OC-48, OC-70 | I-43 [ORC-007.04] |
| `credential` | Authentication or permission failure toward a dependency. Retrying cannot help; someone must act. | raised by the handler | no | none | `pause` and page the integration owner. | OC-32 | none [ORC-007.05] |
| `deadline` | The step's or the process's time ran out. | raised by the engine | no | none | `compensate(process)`, then outcome `failed`. | OC-17, OC-53 | I-151 |
| `lost` | The worker died, the lease or fencing token became stale, or heartbeats stopped. | raised by the engine | yes, new fencing token | none | `retry`, rescheduled with a new fencing token. | OC-23, OC-42, OC-61, OC-63 | I-150 |
| `cancelled` | The step was stopped because the instance or its branch was cancelled. | raised by the engine | no | none | `compensate(branch)`. | OC-40, OC-58, OC-60 | none |
| `notFound` | A resource the step needed does not exist. Final for this attempt; often a sign of ordering or data errors. | `not_found` | no | none | `escalate`. | OC-09 | none |

[ORC-007.06] Providers never invent classes. Adding a class to a step contract is a breaking change (O-24).

The classification itself is a function with one entry and one exit:

```text
classify(outcome) → FailureClass                                              (O-61)
├── reportedClass(outcome) → FailureClass | none                              set by the provider's step handler
├── engineClass(outcome, attempt) → FailureClass | none
│   ├── heartbeat lost or token stale ──► lost
│   ├── step or process time exhausted ──► deadline
│   └── branch or instance cancelled ──► cancelled
├── ensureClassDeclared(step.contract, class) → Result                        [error]
│   └── a class the contract does not declare ──► invalid, alert the provider owner
└── exactly one class is returned
```

### 7.3 Policy actions (O-63, MUST)

Every (step, failure class) pair resolves to exactly one of these actions:

| Action | When it is used | What it does | Allowed only if | Parameters | Ends in | Checks |
| --- | --- | --- | --- | --- | --- | --- |
| `retry(policy)` | `conflict`, `lost`, and `transient` only when the outcome carries `attemptsExhausted` (Harmonization H-40; otherwise the `then` action) | Retries the step with the same idempotency key, using `step.retry.max_attempts` and `step.retry.backoff` with jitter, within the retry budget and only while `step.min_remaining` time is left. After the last attempt a declared `then` action applies. | the step is idempotent, or the class is safe to repeat | `step.retry.max_attempts`, `step.retry.backoff`, `step.retry.budget_ratio`, `step.min_remaining` | next attempt, or the `then` action | OC-28, OC-29, OC-56, OC-61 |
| `waitAndRetry` | `throttled` | Waits until the retry-after time, then retries. Never counted as a health failure. | none | retry-after from the outcome | next attempt | OC-20, OC-31 [ORC-007.07] |
| `resolve` | `unknown` | Calls the step's unknown-outcome lookup. If the effect happened, records success. If it did not, retries with the **same** key. If it cannot be determined, escalates. | the step contract declares a lookup | lookup step ref | succeeded, retry, or escalate | OC-30, OC-48 |
| `skip` | any class on an optional step | Marks the step skipped and continues. | the step is declared `optional` | none | next ready step | OC-09, OC-10 |
| `alternate(step)` | any class where a degraded path or second provider is declared | Runs a declared alternative step (another provider, a degraded path) instead. | an alternative is declared in the definition | alternate step ref | the alternate's outcome | none |
| `compensate(scope)` | `rejected`, `deadline`, `cancelled` | Stops forward progress and runs compensations for the declared scope: this step, its stage, or the whole process (7.6). | the scope has declared compensations | `step`, `stage` or `process` | outcome `compensated` or `failed` | OC-46 to OC-52 |
| `pause(reason)` | `credential`, platform incidents, `transient` after retries | Stops scheduling new steps for this instance until an operator or a signal resumes it. | none | reason | resumed instance | OC-32, OC-56 |
| `escalate` | `unknown` undetermined, `notFound`, failed compensation | Creates a manual item (6.5) and waits for the decision. | none | owner, `manual.response_deadline` | the person's decision | OC-35, OC-43 |
| `fail` | `invalid` | Ends the instance as `failed`, after compensation if the scope requires it. | none | reason | terminal `failed` | OC-27 |
| `park` | poison instances, attempts exhausted | Stops the instance in a holding state without compensation and alerts the owner. | none | reason | held instance | OC-55, OC-68 |

Integration Contract reference for `park`: I-153. For compensation that fails: I-152.

### 7.4 Policy resolution and completeness (O-62, MUST)

The action for a pair is resolved in this order; the first declared value wins:

| Order | Level | Declared in | Applies to |
| --- | --- | --- | --- |
| 1 | Step-level override | the step node in the definition | that step and class only |
| 2 | Stage-level default | the stage in the definition | every step in the stage |
| 3 | Fragment default | the fragment, when the step came from a fragment | every step the fragment expanded |
| 4 | Policy profile | the process's chosen profile | every step without a more specific value |
| 5 | Platform default profile | the platform | the last resort; always defined |

```text
resolvePolicy(step, failureClass, definition) → Action
├── stepOverride(step, failureClass) → Action | none
├── stageDefault(step.stage, failureClass) → Action | none
├── fragmentDefault(step.fragment, failureClass) → Action | none
├── profilePolicy(definition.policyProfile, failureClass) → Action | none
├── platformDefault(failureClass) → Action
├── ensureAllowed(action, step) → Result                                   [error]
│   ├── skip only if step.optional
│   ├── retry only if step is idempotent or the class is safe to repeat
│   └── compensate only if the scope has declared compensations
└── recordResolution(step, failureClass, action, source)                   (catalog and audit)
```

What `ensureAllowed` rejects:

| Action | Rejected when | Why |
| --- | --- | --- |
| `skip` | the step is not `optional` | A required step cannot be omitted. [ORC-007.08] |
| `retry` | the step has an effect, is not idempotent by key, and the class is not safe to repeat | A repeat could duplicate the effect. |
| `resolve` | the step contract declares no unknown-outcome lookup | There is no way to find out what happened. |
| `alternate` | no alternative step is declared | The process may not invent a path. |
| `compensate` | the scope has no declared compensation, or the scope lies after the pivot | Nothing exists to run, or compensation across the pivot is forbidden (OC-49). [ORC-007.09] |

[ORC-007.10] **Completeness check.** At validation time the engine computes the full matrix: every step in the definition multiplied by every failure class its contract declares. Each cell must resolve to an allowed action. An empty or disallowed cell fails CI. This is what guarantees that every failure path has been decided before the process runs, however many steps and checks there are.

An *illustrative* slice of that matrix, for steps of the process in 4.7, resolved through the platform default profile (the declared classes depend on each contract):

| Step (illustrative) | Class declared by the contract | Resolved action | Source of the value |
| --- | --- | --- | --- |
| `reserve-quota` | `rejected` | `compensate(process)`, outcome `rejected` | platform default |
| `reserve-quota` | `conflict` | `retry`, then `escalate` | platform default |
| `create-namespace` | `transient` | `retry`, then `pause` | profile `provisioning-standard` |
| `create-namespace` | `unknown` | `resolve` | platform default |
| `create-project` | `throttled` | `waitAndRetry`, then `escalate` | platform default |
| `register-gitops` (after the pivot) | `transient` | `retry`, then `escalate`, never `compensate` | step override [ORC-007.11] |
| `notify-owner` (optional) | `transient` | `skip` | step override |

Platform default profile (each action is still subject to `ensureAllowed`):

| Class | Default action | Then |
| --- | --- | --- |
| `rejected` | `compensate(process)` | outcome `rejected` |
| `invalid` | `fail` | alert the process owner (it is a bug) |
| `conflict` | `retry` | `escalate` |
| `transient` | `retry` | `pause` |
| `throttled` | `waitAndRetry` | `escalate` |
| `unknown` | `resolve` | not applicable |
| `credential` | `pause` | page the integration owner |
| `deadline` | `compensate(process)` | outcome `failed` |
| `lost` | `retry` | rescheduled with a new fencing token |
| `cancelled` | `compensate(branch)` | not applicable |
| `notFound` | `escalate` | not applicable |

### 7.5 Idempotency keys for steps (O-64, MUST)

- Every step attempt carries the key `<tenant>:<process>:<instance-id>:<step-id>` (plus `:i:<item-key>` in fan-outs and `:n:<iteration>` in loops; templates: Harmonization H-81). The key is the same for every retry of that step, and different for every distinct step.
- The tenant is part of every key (Integration Contract I-158). Keys contain only opaque identifiers.
- A provider receiving a repeated key returns the stored result of the first completed attempt, without repeating the effect.
- Compensation steps have their own keys (`<step key>:compensate`), so compensations are idempotent too.

How the key is composed:

| Situation | Key | Rule |
| --- | --- | --- |
| A single step | `<tenant>:<process>:<instance-id>:<step-id>` | [O-64](#75-idempotency-keys-for-steps-o-64-must) [ORC-007.12] |
| One item of a fan-out | `<step key>:i:<item-key>` | [O-41](#52-fan-out-over-collections-o-41-must) [ORC-007.13] |
| One iteration of a loop | `<step key>:n:<iteration>` | [O-53](#64-bounded-loops-and-dynamic-steps-o-53-must) [ORC-007.14] |
| A compensation | `<step key>:compensate` | O-66 to O-68 |
| An unknown-outcome lookup | the key of the step being looked up | [O-63](#73-policy-actions-o-63-must) [ORC-007.15] |
| A signal | the signal id, unique per instance | [O-22](#33-signal-and-query-contracts-o-22-must) [ORC-007.16] |

Every key also carries the tenant (Integration Contract I-158). A key template that omits process, instance or tenant fails CI (OC-74).

### 7.6 Compensation (O-66 to O-68, MUST)

**O-66, declaration.** Every step with an internal or external side effect that runs **before** the pivot step declares a compensating step contract. Steps after the pivot are forward-only: their failures are handled by retry, alternate or escalation, never by compensation. The validator rejects an effect before the pivot without a compensation.

**O-67, execution.** Compensation runs in reverse dependency order over the steps that completed, using the transitive closure of the dependency graph, so removing a step without an effect never drops an order between the steps around it. A step whose compensation became a manual item is not done; steps it depends on wait for it. Compensations with no dependency between them run concurrently. A step whose outcome is `unknown` is resolved first (Part VII.3); it is compensated only if its effect happened.

**O-68, failure.** Compensations are retried with `compensation.retry.max_attempts` and `compensation.retry.backoff`. A compensation that still fails creates a manual item with full context; for money, access and provisioning processes it is an S1 incident (Integration Contract I-152). The instance ends as `failed`, never as `compensated`, until every compensation is confirmed.

```mermaid
flowchart LR
    subgraph FWD["Forward"]
        A["Step A<br/>compensable"] --> B["Step B<br/>compensable"]
        B --> C["Step C<br/>compensable"]
        C --> P["Pivot step<br/>forward-only after"]
        P --> D["Step D<br/>retry or escalate only"]
    end
    C -- "fails before pivot" --> CB["Compensate B"]
    CB --> CA["Compensate A"]
    CA --> OUT["outcome: compensated"]
    D -- "fails after pivot" --> RT["retry, alternate,<br/>or escalate"]
```

#### 7.6.1 What happens to each completed step

For every step that completed before compensation started, the engine decides exactly one thing:

| Condition of the completed step | Decision | Check |
| --- | --- | --- |
| It had no side effect (class `none`) | Nothing to compensate. | O-66 |
| It ran after the pivot | Never compensated; the failure is handled forward. | OC-49 [ORC-007.17] |
| Its outcome is `unknown` | Resolve first. Compensate only if the effect happened. | OC-48 |
| A person resolved it as "already handled" | Recorded; the compensation is skipped. | OC-52 |
| It has an effect, ran before the pivot and succeeded | Compensate, in reverse dependency order. | O-67 |
| Its compensation needs a resource another instance holds | Acquire the same lock keys in the same global order, then compensate. | OC-51 |
| It was a sub-process that completed | Compensate through the child's own compensation, before the parent's steps. | OC-60 |

```mermaid
flowchart TD
    S["Completed step"] --> E{"Has an effect?"}
    E -- "no" --> N1["nothing to do"]
    E -- "yes" --> PV{"After the pivot?"}
    PV -- "yes" --> N2["never compensate<br/>handle forward, OC-49"]
    PV -- "no" --> UK{"Outcome unknown?"}
    UK -- "yes" --> RS["resolve first, OC-48"]
    RS -- "did not happen" --> N3["nothing to compensate"]
    RS -- "happened" --> MH
    UK -- "no" --> MH{"Marked already handled<br/>by a person?"}
    MH -- "yes" --> N4["record and skip, OC-52"]
    MH -- "no" --> CP["add to the plan<br/>reverse dependency order"]
```

#### 7.6.2 Function structure

```text
compensate(scope, state) → Decisions                                           (O-67)
├── freezeForward(instance, scope) → void
│   ├── stopScheduling(instance)                                               no new forward steps
│   └── cancelRunningSteps(instance, scope)                                    (OC-58) their outcomes are still recorded
├── cancelChildren(instance, scope) → void                                     (OC-60) children compensate first
├── compensationPlan(state, scope) → CompensationNode[]
│   ├── completedEffectfulSteps(state, scope) → StepNode[]
│   ├── excludeAfterPivot(steps) → StepNode[]                                  (OC-49)
│   ├── resolveUnknownFirst(steps) → StepNode[]                                (OC-48)
│   ├── dropAlreadyHandled(steps, manualItems) → StepNode[]                    (OC-52)
│   └── reverseDependencyOrder(steps) → graph                                  (independent ones in parallel)
├── recordPlan(instance, plan) → void                                          [engine] visible in the console and replayed
└── runPlan(instance, plan) → Decisions
    └── for every node whose dependants in the plan are done: dispatchCompensation(node)

dispatchCompensation(node) → void                                              (key …:compensate, same locks, OC-51)
├── acquireLocks(node.lock, node.serializeBy, keyOrder)                        same keys, same global order as forward steps
├── buildCompensationInput(node, state) → StepInput                            from the completed step's recorded output
├── idempotencyKey(instance, node) + ":compensate"                             (O-64)
├── fencingToken(lease)
├── deadlineFor(node, state)                                                   compensation is never refused for lack of process time (OC-17 does not apply)
└── enqueue(queue, task)                                                       ══►

onCompensationResult(node, outcome) → Decisions
├── succeeded ──► next in plan
├── transient ──► retry(compensation.retry.*)                                  (OC-46)
├── unknown ──► resolveUnknown(node) using the compensation's lookup
└── permanent or exhausted ──► createManualItem + S1 when declared             (OC-47, OC-50)

finishCompensation(instance, scope, results) → Decisions
├── allConfirmed ──► outcome compensated, or rejected when the trigger was a rejection
├── anyPending or anyFailed ──► outcome failed, with the list of what remains   (OC-50, O-68)
├── dispatchOutcomeStep(instance, outcome)                                       ──► owner step (H-50)
└── incrementCounter("process.compensation", {process, outcome})               [metric]
```

#### 7.6.3 A compensation run, in order

```mermaid
sequenceDiagram
    participant SCH as Scheduler
    participant CR as Compensation runner
    participant DSP as Dispatcher
    participant PV as Provider handler
    participant MI as Manual items
    SCH->>CR: compensate(scope, state)
    CR->>CR: freezeForward and cancelChildren
    CR->>CR: compensationPlan (exclude pivot, resolve unknown, drop handled)
    CR->>DSP: dispatchCompensation(node 1)
    DSP->>PV: task (key with :compensate, same locks, fencing token)
    PV-->>DSP: succeeded
    DSP->>CR: onCompensationResult
    CR->>DSP: dispatchCompensation(node 2)
    DSP->>PV: task
    PV-->>DSP: transient
    DSP->>CR: onCompensationResult
    CR->>DSP: retry with compensation.retry.backoff
    DSP->>PV: task (same key)
    PV-->>DSP: permanent failure
    CR->>MI: createManualItem and raise S1 when declared
    CR->>SCH: finishCompensation, outcome failed with the remaining list
```

#### 7.6.4 States of an instance during compensation

```mermaid
stateDiagram-v2
    [*] --> Forward
    Forward --> Compensating: policy action compensate
    Compensating --> Compensated: every compensation confirmed
    Compensating --> ManualPending: a compensation failed permanently
    ManualPending --> Compensating: person resolves and compensation resumes
    ManualPending --> Failed: person resolves as handled outside the process
    Compensated --> [*]
    Failed --> [*]
```

Compensation is a business action that counteracts a completed step (a refund, a release, a revoke). It is not an undo, and its own failure is a first-class case: the instance reports exactly which compensations remain, so a person can finish them without reading the history.

### 7.7 Pause, resume, cancel and terminate (O-69, MUST)

- **Pause:** no new steps start; running steps finish and their outcomes are recorded. Timers keep counting toward deadlines unless the pause reason is declared to stop them.
- **Resume:** scheduling continues from the recorded state; nothing already completed runs again.
- **Cancel:** running steps receive cancellation; completed steps are compensated according to the definition; the instance ends as `cancelled`. Cancellation is a signal with authorization and audit.
- **Terminate:** stops the instance immediately without compensation. An operator action only, two-person approved, audited, and followed by a manual review of effects already performed.
- [ORC-007.18] Cancellation of a parent cancels its running sub-processes; a sub-process never outlives a cancelled parent.

### 7.8 Process deadline and stuck detection (O-70, MUST)

- Every instance has `process.deadline` (Integration Contract I-151). When it passes, the `deadline` class applies to the whole instance.
- An instance with no recorded progress for `process.stuck_threshold` raises a stuck alert with its current position, even if no deadline has passed yet.
- An instance that has made `process.max_attempts_total` attempts across all steps is parked, so a process that keeps retrying different steps does not run forever.

### 7.9 References for Part VII

| Topic | Rules | Checks | Part XII functions | Integration Contract |
| --- | --- | --- | --- | --- |
| Failure classes | [O-61](#72-failure-classes-o-61-must), [O-24](#35-compatibility-rules-o-24-must) | OC-25 to OC-36, OC-70 | `classify` | I-43 [ORC-007.19] |
| Policy actions | [O-63](#73-policy-actions-o-63-must) | OC-28 to OC-32, OC-46 to OC-56 | `applyAction`, policy action functions | I-152, I-153 [ORC-007.20] |
| Policy resolution and completeness | [O-62](#74-policy-resolution-and-completeness-o-62-must) | OC-45, OC-73 | `resolvePolicy`, `ensureAllowed` | none [ORC-007.21] |
| Idempotency keys | [O-64](#75-idempotency-keys-for-steps-o-64-must) | OC-61, OC-63, OC-74 | `idempotencyKey` | I-43, I-158 [ORC-007.22] |
| Compensation | O-66 to O-68 | OC-45 to OC-52 | `compensate`, `compensationPlan`, `dispatchCompensation`, `onCompensationResult` | I-152 |
| Pause, resume, cancel, terminate | [O-69](#77-pause-resume-cancel-and-terminate-o-69-must) | OC-58, OC-60 | `cancel`, `pause`, `resume`, `terminate` | none [ORC-007.23] |
| Deadline and stuck detection | [O-70](#78-process-deadline-and-stuck-detection-o-70-must) | OC-53, OC-54, OC-55 | `checkProcessDeadline`, `stuckDetector`, `attemptsGuard` | I-151, I-153 [ORC-007.24] |

---

