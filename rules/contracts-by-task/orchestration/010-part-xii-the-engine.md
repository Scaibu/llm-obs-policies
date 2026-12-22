#### 12.2.12 Version management

```text
version management
├── registerVersion(definition) → Result                                   runs validateDefinition at registration (O-35)
├── workerCoverage(runningVersions) → ok | Gap                             every version with running instances is served (O-90, O-95)
├── migrateInstances(selection, plan, approvals) → Report                  (O-93)
│   ├── atSafePoint(instance) → bool                                       no step running, no lock held
│   ├── mapState(instance, plan) → State
│   └── stopAfterBatch(report) → continue | stop
├── shadowCompare(newVersion, liveHistories) → Mismatch[]                  (O-94, I-22) no steps are dispatched
└── retireVersion(version) → Result                                        only at zero running instances and no replay need (O-95)
```

#### 12.2.13 Registry, catalog and coverage generation

```text
registry and catalog                                                       ◄ GEN
├── exportRunningVersions() → map of process to versions                   written to the registry entry
├── generateCatalog(registry, definitions) → Catalog                       who provides, who uses, versions, policies
├── renderCoverageReport(process) → docs/processes/{owner}.{process}.coverage.md   (O-71) each check: engine, validator or policy
└── renderDiagram(graph) → diagram beside the definition                   (4.6)
```

### 12.3 Provider step handler (O-99, MUST)

Each provider exposes its step contracts through a step handler: a thin ingress surface, like the REST or event handlers, that receives tasks from the engine and calls the provider's own service. It contains no business logic.

```text
api/steps/v{n}/{provider}.steps.handler
├── registerSteps(worker) → void                                           (one registration per step contract version)
└── handle{Step}(task, ctx) → StepOutcome
    ├── withSpan("handler.step.{provider}.{step}", ctx, INTERNAL, fn)      [trace][kernel]
    │   ├── continueTrace(task.traceparent)                                [trace]
    │   ├── ensureDeadline(task.deadline)                                  [error][kernel]
    │   ├── ensureFencingToken(task.token)                                 (OC-23)   [error]
    │   ├── schema.validate{Step}Input(task.input)                         [cross]
    │   ├── withIdempotencyKey(ctx, task.key)                              [kernel]
    │   ├── startHeartbeat(task, step.heartbeat_interval)                  (long-running only)
    │   └── service.{operation}(input, ctx)                                [cross]
    ├── toStepOutcome(result) → StepOutcome
    │   ├── ok ──► succeeded + schema.toStepOutput(entity)
    │   └── err ──► mapDomainErrorToFailureClass(err)                      (O-61)   [error]
    ├── (error path)
    │   └── unexpected throw ──► recordErrorOnce ──► transient or invalid per classification   [error]
    └── completeStep(ctx, step, class)                                     [metric][log]

handle{Step}Compensation(task, ctx) → StepOutcome                          (same frame; calls the compensating operation)
handle{Step}Lookup(task, ctx) → StepOutcome                                (read-only; reports happened | notHappened)
```

The step handler is a new ingress kind beside REST, gRPC, events, CLI and internal handlers. It runs the same middleware chain (trace, error, context, auth with the engine's workload identity) as every other ingress.

### 12.4 What happens, step by step

This section follows one instance through the engine so that the whole behaviour can be read in order. The process is the *illustrative* provisioning process of 4.7. Function names are those of 12.2 and 12.3.

```mermaid
sequenceDiagram
    participant C as Caller
    participant API as Control API
    participant SCH as Scheduler
    participant H as History
    participant DSP as Dispatcher
    participant Q as Class queue
    participant W as Step handler
    participant P as Provider service
    C->>API: startProcess
    API->>API: enable, tenant, input, precondition, admission, version, providers
    API->>H: createInstance, pin versions, persist started
    H->>SCH: onEvent(Started)
    loop until terminal
        SCH->>SCH: applyEventToState, deadline, readySet, orderReady, ensureTimeLeft, decide
        SCH->>H: commitDecisions
        SCH->>DSP: dispatchStep
        DSP->>DSP: locks, input, key, token, deadline, queue
        DSP->>H: recordDispatch
        DSP->>Q: enqueue
        Q->>W: task
        W->>P: operation with the same key
        P-->>W: Result
        W-->>DSP: StepOutcome with failure class
        DSP->>DSP: onStepResult: current attempt, output, postcondition, classify, resolvePolicy, applyAction
        DSP->>H: appendEvent(outcome)
        H->>SCH: onEvent(StepResult)
    end
    SCH->>SCH: complete
    SCH-->>C: outcome step; the owner feature appends the event to its outbox (H-50)
```

#### 12.4.1 A normal run

1. **Start.** The caller invokes `startProcess`. Inside one span the engine checks, in this order, that the process is enabled (OC-04), the tenant is active (OC-03), the input is valid (OC-02), the start precondition holds (OC-08), the start rate allows it (OC-07), and every provider step contract is active (OC-06). It resolves the version for this tenant and percentage (OC-05).
2. **Create.** `createInstance` looks up the business key (OC-01). If an instance exists, the caller receives it or a rejection, as the process contract declares. Otherwise the engine pins the definition, fragment, profile and step contract versions (O-90), persists the started event and counts the start.
3. **First cycle.** The scheduler receives `Started`. It applies the event, checks the deadline, and builds the ready set. Steps without predecessors pass `dependenciesSatisfied`, `conditionHolds`, `gatesOpen`, `joinsComplete` and `prerequisitesCompleted`. `orderReady` ranks them; `ensureTimeLeft` confirms they can finish; `decide` returns `DispatchStep` decisions, which are persisted.
4. **Dispatch.** For each decision, `dispatchStep` acquires locks in global key order, builds the input from the declared mapping, checks its size, composes the idempotency key with the tenant, mints the fencing token, computes the deadline, picks the class queue, applies the tenant's fair share, records the dispatch, and enqueues the task.
5. **Handle.** A worker serving the pinned version receives the task. The provider's step handler continues the trace, checks the deadline and fencing token, validates the input, binds the key, starts heartbeats if the step is long-running, and calls the provider's service.
6. **Result.** The handler maps the service result to a failure class (`succeeded` here) and returns it. `onStepResult` ignores stale attempts (OC-36), validates the output against the contract (OC-34), checks the postcondition (OC-35), classifies, and records the outcome under the step's namespace. It releases the locks.
7. **Next cycle.** The recorded outcome is a new event. The scheduler builds the ready set again; joins pass when their rule is met; gates open or wait; the cycle repeats until `Complete`.
8. **Complete.** `complete` builds the output, confirms every compensation (if any), dispatches `<owner>.record-outcome` with key `…:outcome:<outcome>` so the owner feature appends the terminal event to its own outbox (Harmonization H-50), releases everything the instance holds, notifies a parent if one exists, schedules retention and counts the outcome.

#### 12.4.2 A step times out after sending

1. The handler's call to the provider times out after the request was sent. The handler returns class `unknown`.
2. `resolvePolicy` returns `resolve` (platform default). `ensureAllowed` confirms the step contract declares a lookup.
3. `resolveUnknown` dispatches the lookup with the **same** idempotency key.
4. If the lookup reports `happened`, the engine records `succeeded` and continues. If `notHappened`, it retries with the same key. If it cannot be determined, it creates a manual item and waits (O-54).

#### 12.4.3 A step fails before the pivot

1. The provider returns `rejected` for a step in the provision stage. `resolvePolicy` returns `compensate(process)`.
2. `compensate` freezes forward progress, cancels running siblings, builds the plan (excluding steps after the pivot, resolving unknown outcomes, dropping steps a person handled) and orders it in reverse dependency.
3. Each compensation is dispatched with the `:compensate` key and the same locks. Transient failures retry under `compensation.retry.*`. A permanent failure creates a manual item and, for money, access or provisioning, an S1 incident.
4. When every compensation is confirmed, the instance ends as `rejected` or `compensated`. Otherwise it ends as `failed` with the list of what remains.

#### 12.4.4 A worker or the engine fails mid-run

1. A worker dies mid-step. Heartbeats stop (or the lease cannot be renewed). `heartbeatWatch` reports `lost`; the policy `retry` reschedules the step with the same key and a higher fencing token. A late effect from the dead worker is rejected by the token (OC-23).
2. The engine restarts or fails over. For each running instance, `rebuildState` replays the history through the pinned definition. `detectNondeterminism` confirms the replayed decisions match the history. Timers resume; nothing already completed runs again. A divergence pauses the instance and alerts (OC-65).

### 12.5 References for Part XII

| Function group | Rules | Checks | Integration Contract |
| --- | --- | --- | --- |
| Control API (12.2.1) | [O-69](#77-pause-resume-cancel-and-terminate-o-69-must), [O-83](#part-x-data-between-steps), [O-90](#111-version-pinning-o-90-must), [O-94](#115-shadow-and-gradual-rollout-o-94-must) | OC-01 to OC-08, OC-38, OC-39, OC-44, OC-58, OC-60, OC-72, OC-73 | I-172, I-179, I-158 [ORC-010.01] |
| Scheduler (12.2.2) | [O-30](#41-dependency-kinds-o-30-must) to [O-33](#44-priority-o-33-must), [O-44](#54-single-writer-of-process-state-o-44-must), [O-45](#55-determinism-o-45-must), [O-68](#76-compensation-o-66-to-o-68-must) | OC-09 to OC-17, OC-53, OC-59, OC-69 | I-151 [ORC-010.02] |
| Dispatcher (12.2.3) | [O-33](#44-priority-o-33-must), [O-34](#45-mutual-exclusion-and-per-key-order-o-34-must), [O-41](#52-fan-out-over-collections-o-41-must), [O-64](#75-idempotency-keys-for-steps-o-64-must), [O-80](#part-x-data-between-steps) | OC-12, OC-13, OC-18 to OC-24, OC-34 to OC-36, OC-74 | I-150, I-157, I-158 [ORC-010.03] |
| Policy actions (12.2.4) | [O-54](#65-escalation-to-people-o-54-must), [O-62](#74-policy-resolution-and-completeness-o-62-must), [O-63](#73-policy-actions-o-63-must) | OC-28 to OC-32, OC-55, OC-56 | I-153 [ORC-010.04] |
| Compensation runner (12.2.5) | O-66 to O-68 | OC-45 to OC-52 | I-152 |
| Timers, gates, supervision (12.2.6) | [O-32](#43-gates-o-32-must), [O-45](#55-determinism-o-45-must), [O-70](#78-process-deadline-and-stuck-detection-o-70-must) | OC-37, OC-42, OC-54, OC-55, OC-57, OC-64 | I-45 [ORC-010.05] |
| History, state, inbox (12.2.7) | [O-23](#34-process-state-schema-o-23-must), [O-91](#112-deterministic-replay-o-91-must) | OC-38, OC-39, OC-65, OC-69 | none [ORC-010.06] |
| Manual items, sub-processes (12.2.8, 12.2.9) | [O-52](#63-composition-only-through-the-process-o-52-must), [O-54](#65-escalation-to-people-o-54-must) | OC-43, OC-52, OC-59, OC-60 | none [ORC-010.07] |
| Locks, queues, workers (12.2.10, 12.2.11) | [O-33](#44-priority-o-33-must), [O-34](#45-mutual-exclusion-and-per-key-order-o-34-must) | OC-12, OC-13, OC-21, OC-22, OC-23, OC-67 | I-150, I-157 [ORC-010.08] |
| Version management, catalog (12.2.12, 12.2.13) | [O-71](#810-coverage-o-71-must), [O-90](#111-version-pinning-o-90-must) to [O-95](#116-retiring-versions-o-95-must) | OC-65, OC-73 | I-22 [ORC-010.09] |

---

## Part XIII: Placement in the Package Tree

[ORC-010.10] Where process definitions, contracts, step handlers, kernel types, engine wiring and tests live in the package tree is defined by the Structure Contract and the Integration Contract, and is not repeated here. This part lists only what this contract adds to the list of forbidden constructs.

### 13.1 What never appears (O-101, MUST)

```text
FORBIDDEN ─ CI fails on any match                                         RULE
│
├── a process definition importing another feature's service, adapter or types     O-00, O-52
├── a process definition or routing rule performing I/O, reading the clock,
│   generating random values or reading live configuration                           O-45
├── a step handler calling another feature or another step                          O-52
├── a step contract without failure classes, idempotency or compensation decision   O-20
├── a step used by a process without a registry binding                             O-26
├── an effect before the pivot without a compensation                               O-66
├── a (step, failure class) pair without a resolved policy                          O-62
├── a gate without a timeout                                                        O-32
├── a loop or fan-out without a bound                                               O-41, O-53
├── process logic in src/infra/orchestration/ (only wiring lives there)             O-00
├── business fragments in src/shared/kernel/orchestration/fragments/                O-76
├── secrets or personal data in state, inputs, outputs, signals or fixtures         O-82
└── a process definition edited in place while instances run on its version         O-91
```

---

## Part XIV: Observability and Operations

### 14.1 Signals per process (O-110, MUST)

[ORC-010.11] Labels are bounded: process, version, step, class, priority, outcome. Instance ids, tenant ids and business keys never appear as metric labels; they live in traces, logs and the console.

- `process.started{process, version, priority}` and `process.completed{process, version, outcome}`
- `process.duration{process, outcome}` histogram, and `process.running{process, version}` gauge
- `process.oldest_running_age{process}` and `process.stuck{process}`
- `process.step.duration{process, step}` and `process.step.outcomes{process, step, class}`
- `process.policy.actions{process, action}` (retries, pauses, escalations, compensations)
- `process.compensation{process, outcome}`
- `process.manual.depth{process}` and `process.manual.oldest_age{process}`
- `orchestration.queue.backlog_age{queue, priority}`
- [ORC-010.12] `orchestration.nondeterminism{process, version}` (must stay at zero)
- `process.deadline_exceeded{process}`

### 14.2 Traces (O-111, MUST)

- One trace per instance; the instance id is the correlation id. Every step attempt is a span under it, with attributes `process`, `version`, `step`, `attempt`, `class`.
- Waits longer than a request (gates, timers, human tasks) end the current span and continue with a span link, so traces stay readable for long-running instances.
- The provider's service spans are children of the step handler span, so one trace shows the whole path from start to the provider's database.

### 14.3 Console (O-112, MUST)

The operator console shows, for any instance: its graph with each step's state, its history, its locks and gates, its pending timers, its manual items, and the actions allowed in its current state.

```text
operator actions (every action authorized, audited, and recorded in the instance history)
├── retryStep(instance, step, reason) → Result               (only after a terminal failure; same idempotency key)
├── skipStep(instance, step, reason) → Result                (optional steps only)
├── resolveManualItem(item, decision, evidence) → Result     (decision delivered as a signal)
├── pause · resume · cancel(instance, reason) → Result
├── terminate(instance, reason, approvals) → Result          (two-person)
├── migrateInstances(selection, plan, approvals) → Report    (O-93; two-person)
└── replay(instance, toVersion) → Report                     (read-only diagnostic)
```

### 14.4 Alerts and runbooks (O-113, MUST)

- Alerts on SLO burn for success rate and duration per process; on stuck instances; on manual items older than `manual.response_deadline`; on compensation failures; on queue backlog age per priority; on any nondeterminism.
- Each process has a runbook covering: reading an instance's position, safe retry and skip, pausing a process type during a provider incident, resolving manual items, and the escalation path for failed compensations.

---

