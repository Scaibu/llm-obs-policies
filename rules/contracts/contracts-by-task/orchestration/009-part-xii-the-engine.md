### 12.2 Engine responsibilities (O-98, MUST)

[ORC-009.01] The engine, through its configuration and the platform's wrappers in `src/infra/orchestration/`, provides every function below. Process owners never implement them. The trees are grouped by responsibility. The first six groups keep the original function lines unchanged and add the steps inside each one; the remaining groups describe the parts of the engine that those functions depend on. Section 12.4 then walks one instance through all of them in order.

#### 12.2.1 Control API

```text
control API (src/infra/orchestration/engine.client)
├── startProcess(processId, businessKey, input, ctx) → Result<InstanceRef, StartError>
│   ├── withSpan("orchestration.start", ctx, INTERNAL, fn)                 [trace][kernel]
│   │                                                                      (every function below runs inside this span)
│   ├── ensureProcessEnabled(processId) → Result                           (OC-04)   [error]
│   │   ├── readKillSwitch(process.kill_switch) → on | off                 (local fallback readable, I-172)
│   │   └── off ──► Err(processDisabled); running instances follow the declared kill behaviour (pause or continue)
│   ├── ensureTenantActive(ctx.tenant) → Result                            (OC-03)   [error]
│   │   ├── tenantStatus(ctx.tenant) → active | suspended | offboarding    (tenant directory, I-179)
│   │   └── not active ──► Err(tenantInactive), or queue until reactivation as declared
│   ├── validateStartInput(processId, input) → Result                      (OC-02)   [error]
│   │   ├── schema.validate(process.contract.input, input)
│   │   └── ensureTenantInInput(input, ctx.tenant) → Result                (O-83)
│   ├── evaluateStartPrecondition(processId, input) → Result               (OC-08)   [error]
│   │   └── evaluateRule(definition.startRule, input) → ok | reason code
│   ├── admitStart(processId, ctx.tenant, priority) → Admitted | Limited   (OC-07)
│   │   ├── tenantStartRate(ctx.tenant, process.start_rate) → ok | exceeded
│   │   ├── classBackpressure(priority) → ok | saturated                   (OC-67)
│   │   └── Limited ──► Err(rateLimited, retryAfter), or queue in the priority lane as declared
│   ├── resolveActiveVersion(processId) → DefinitionVersion                (OC-05)
│   │   ├── activeVersion(processId, flags: tenant, percentage) → DefinitionVersion   (O-94)
│   │   └── a requested version with status retired ──► Err(versionRetired, current version named)
│   ├── ensureProvidersActive(version) → Result                            (OC-06)   [error]
│   │   ├── for every step contract the version uses: registry status must be active
│   │   ├── deprecated ──► warn with the sunset date                       (OC-73)
│   │   └── not active ──► Err(providerUnavailable); an instance that cannot finish is never started
│   ├── createInstance(businessKey, version, input) → InstanceRef | Existing   (OC-01)  [engine]
│   │   ├── lookupBusinessKey(businessKey) → Existing | New
│   │   ├── Existing ──► return it (join) or reject, as the process contract declares
│   │   ├── pinVersions(version) → Pins                                    (O-90) definition, fragments, policy profile, step contract majors
│   │   └── persistStarted(instance, pins, input) → void                   atomic with the first scheduler event
│   ├── recordStart(instance, ctx) → void                                  [engine][log]
│   └── incrementCounter("process.started", {process, version, priority})  [metric]
├── signal(instanceRef, signalName, payload, ctx) → Result
│   ├── loadInstance(instanceRef) → Instance | Err(notFound)
│   ├── ensureTenantMatches(instance, ctx.tenant) → Result                 (OC-72)   [error]
│   ├── authorizeSignal(ctx.principal, signalName) → Result                [error]
│   ├── validateSignal(signalName, payload) → Result                       (OC-44)   [error]
│   │   ├── knownSignal(instance.version, signalName)
│   │   ├── instanceNotTerminal(instance)
│   │   ├── schema.validate(signal.payload, payload)
│   │   └── ensureSignalSize(payload, engine.max_signal_bytes)
│   ├── ensureSignalAllowedInStage(instance, signalName) → Result          [error]
│   ├── deliverSignal(instance, signalId, payload) → void                  (duplicates ignored)  [engine]
│   │   ├── dedupeSignalId(instance, signalId) → New | Duplicate           (OC-39)
│   │   ├── appendEvent(instance, SignalReceived)
│   │   └── gate open ──► scheduler.onEvent · gate not yet open ──► store in the instance inbox   (OC-38)
│   └── (rejected path) recordRejection(instance, signalName, reason)      [engine][log] never dropped silently
├── query(instanceRef, queryName, ctx) → Result<View>
│   ├── authorizeQuery(ctx.principal, queryName) → Result                  [error]
│   ├── runQueryHandler(instance.state, queryName) → View                  read-only; no history entry; no side effect
│   └── projectPublicView(view, query.response schema) → View              no internal state leaves the engine
├── cancel(instanceRef, reason, ctx) → Result                              (O-69)
│   ├── authorizeAndAudit(ctx.principal, "cancel") → Result                [error]
│   ├── recordCancelRequested(instance, reason)                            [engine][log]
│   ├── cancelChildren(instance) → void                                    (OC-60) children first
│   ├── cancelRunningSteps(instance) → void                                (OC-58)
│   └── compensate(definition.cancelScope, state) → Decisions              then outcome cancelled
├── pause(instanceRef, reason, ctx) · resume(instanceRef, ctx) → Result     (O-69)
│   ├── pause: markPaused(instance, reason, stopsTimers?) · no new dispatch · running steps finish and are recorded
│   └── resume: clearPause(instance) → scheduler.onEvent(Resumed)          nothing already completed runs again
└── terminate(instanceRef, reason, approvals, ctx) → Result                (two-person, audited)
    ├── ensureTwoPersonApproval(approvals, ctx.principal) → Result         [error]
    ├── stopImmediately(instance) → void                                   no compensation
    ├── recordTerminated(instance, reason, approvals)                      [engine][log]
    └── createReviewItem(instance, "effects already performed")            manual review follows
```

#### 12.2.2 Scheduler

```text
scheduler (per instance, deterministic decision logic)
├── onEvent(instance, event) → Decisions                                    [engine]
│   ├── rebuildState(instance) → State                                     (replay from history, see 12.2.7)
│   ├── applyEventToState(state, event) → State                            (outputs into step namespace)
│   │   ├── ensureNotDuplicate(instance, event.id) → Result                (OC-39)
│   │   ├── ensureTenantOnEvent(instance, event) → Result                  (OC-72)
│   │   ├── writeToNamespace(state, event.stepId, event.output)            single writer (O-44)
│   │   ├── upcastState(state) → State                                     (OC-69, O-23)
│   │   └── appendEvent(instance, event) → seq                             [engine]
│   ├── checkProcessDeadline(state, engine.now) → Result                   (OC-53)
│   │   ├── remaining(process.deadline, state.startedAt, engine.now) → Duration
│   │   └── passed ──► applyAction(resolvePolicy(deadline class))
│   ├── readySet(graph, state) → StepNode[]
│   │   ├── dependenciesSatisfied(node, state) → bool                      (OC-09, OC-10)
│   │   │   ├── stageGate · hardAfter · softAfter · dataNeeds · treatNotApplicable   (4.8.2)
│   │   ├── conditionHolds(node, state) → bool | notApplicable             (OC-11)
│   │   │   └── evaluateRule(node.when, state, engine.now)                 (no I/O, O-45)
│   │   ├── gatesOpen(node, state) → bool                                  (O-32)
│   │   │   └── gate closed by signal, approval, timer or condition        (4.8.4)
│   │   ├── joinsComplete(node, state) → bool | impossible                 (OC-14)
│   │   │   └── branchCounts · rule · isImpossible                         (4.8.3)
│   │   └── prerequisitesCompleted(node, state) → bool                     (OC-15)
│   │       └── lookupPrerequisite(process, key)                           (4.8.2)
│   ├── orderReady(readySet) → StepNode[]                                  (priority, then position)
│   │   ├── effectivePriority(node, instance, engine.now)                  base priority plus aging (OC-16)
│   │   └── limitByInstanceConcurrency(ordered, instance.concurrency)
│   ├── ensureTimeLeft(node, state) → Result                               (OC-17)
│   │   └── remaining time below step.min_remaining ──► do not start; apply the deadline policy
│   └── decide(nodes) → [DispatchStep | StartTimer | WaitForSignal | StartChild | Complete]
│       ├── DispatchStep(node, attempt) ──► dispatcher.dispatchStep
│       ├── StartTimer(gate, until) ──► startTimer
│       ├── WaitForSignal(gate) ──► openGate
│       ├── StartChild(node) ──► startChild                                (6.6.5)
│       ├── Complete(outcome) ──► complete
│       └── commitDecisions(instance, decisions) → void                    decisions are persisted before any is carried out
└── complete(instance, outcome) → void
    ├── buildOutput(state) → Output
    ├── ensureAllCompensationsConfirmed(instance, outcome) → Result        (O-68: compensated only when every compensation is confirmed)
    ├── dispatchOutcomeStep(instance, outcome)                               ──► owner step (H-50)
    ├── releaseAll(instance) → void                                        locks, timers, gate waits, manual items closed
    ├── notifyParent(instance, outcome) → void                             (OC-59) when the instance is a sub-process
    ├── scheduleRetention(instance, process.retention)                     (O-84)
    └── incrementCounter("process.completed", {process, version, outcome}) [metric]
```

#### 12.2.3 Dispatcher

```text
dispatcher
├── dispatchStep(instance, node, attempt) → void                           [engine]
│   ├── expandForEach(node, state) → Chunk[] | none                        (O-41) items, itemKey, chunk size; checkpoint per chunk
│   ├── acquireLocks(node.lock, node.serializeBy, keyOrder) → Lease | Wait (OC-12, OC-13)
│   │   ├── resolveKeys(node, state) · sortKeys(keys)                      single global order (4.8.6)
│   │   ├── tryAcquire(key, owner, lock.lease_ttl) → Lease | Held
│   │   └── Held ──► wait in queue order; a lease is never stolen
│   ├── buildStepInput(node.input, state) → StepInput                      (O-80)
│   │   ├── mapInput(node.input, processInput, outputs, engineValues)      the declared mapping only; never the whole state
│   │   ├── referenceLargeData(input) → StepInput                          (O-81) references instead of payloads
│   │   └── attachTenant(input, instance.tenant)                           (O-83)
│   ├── ensurePayloadSize(input, engine.max_payload_bytes) → Result        (OC-24)  [error]
│   ├── idempotencyKey(instance, node, itemKey?, iteration?) → string      (O-64)
│   │   └── <tenant>:<process>:<instance-id>:<step-id> + :i:<item-key> + :n:<iteration> (H-81) (I-158, OC-74)
│   ├── fencingToken(lease) → int                                          (O-34)
│   │   └── strictly increasing per key; higher on every reschedule
│   ├── deadlineFor(node, state) → Timestamp                               (min of step.deadline and process remainder)
│   ├── selectQueue(process.priority) → TaskQueue                          (O-33)
│   │   └── tenantAdmission(tenant, class, tenant.fair_share) → Admit | Defer   (I-157)
│   ├── recordDispatch(instance, node, attempt, key, token) → void         [engine] persisted before the task is sent
│   └── enqueue(queue, task{input, key, token, deadline, traceparent})     ══►
└── onStepResult(instance, node, attempt, outcome) → Decisions
    ├── ensureCurrentAttempt(attempt, token) → Result                      (OC-36, OC-23)
    │   └── older attempt or token ──► ignore and record; a newer result is never overwritten
    ├── validateOutput(node.contract, outcome.output) → Result             (OC-34)  [error]
    │   └── mismatch ──► class invalid; alert the provider owner; malformed output never enters state
    ├── checkPostcondition(node, outcome.output) → Result                  (OC-35)
    │   └── violated ──► escalate
    ├── classify(outcome) → FailureClass                                   (O-61)
    ├── resolvePolicy(node, class, definition) → Action                    (O-62)
    ├── applyAction(action, instance, node) → Decisions                    (7.3)
    ├── releaseLocks(lease)
    │   └── on terminal outcome, before any wait, on cancellation
    ├── addSpanEvent(span, "step.outcome", {step, class, attempt})         [trace]
    └── incrementCounter("process.step.outcomes", {process, step, class})  [metric]
```

#### 12.2.4 Policy actions

```text
policy actions
├── retry(node, policy, state) → Decisions
│   ├── ensureAllowed(retry, node) → Result                                [error]
│   ├── withinAttempts(node, policy) → bool
│   ├── retryBudget.tryAcquire(provider) → bool                            (OC-56)
│   ├── enoughTimeLeft(node, state, nextDelay) → bool
│   ├── scheduleAttempt(node, computeBackoff(attempt, policy))             (same idempotency key)
│   │   └── startTimer(instance, node, engine.now + backoff with jitter)
│   └── exhausted ──► apply the declared then action
├── waitAndRetry(node, retryAfter) → Decisions
│   ├── startTimer(instance, node, retryAfter)                             not counted as a health failure
│   └── onTimerFired ──► dispatchStep with the same key
├── resolveUnknown(node, state) → Decisions
│   ├── ensureLookupDeclared(node.contract.lookup) → Result                [error]
│   ├── dispatchLookup(node.contract.lookup, idempotencyKey)
│   └── happened ──► succeeded · notHappened ──► retry (same key) · undetermined ──► escalate
├── skip(node) · alternate(node, alternateNode) → Decisions
│   ├── skip: ensureOptional(node) · markSkipped(node) · continue
│   └── alternate: ensureAlternateDeclared(node) · dispatchStep(alternateNode, own key)
├── compensate(scope, state) → Decisions                                   (O-67)
│   └── see 7.6.2 for the full structure
├── pause(instance, reason) · park(instance, reason) → Decisions
│   ├── pause: markPaused(instance, reason) · page integration owner when class is credential
│   └── park: markParked(instance, reason) · alert the owner               (I-153)
├── escalate(instance, node, class) → Decisions                            (O-54)
│   └── createManualItem(instance, node, class, choices, owner, manual.response_deadline)
└── fail(instance, reason) → Decisions
    ├── compensate(scope) when the scope requires it
    └── complete(instance, failed)
```

#### 12.2.5 Compensation runner

```text
compensation runner
├── compensationPlan(state, scope) → CompensationNode[]
│   ├── completedEffectfulSteps(state, scope) → StepNode[]
│   ├── excludeAfterPivot(steps) → StepNode[]                              (OC-49)
│   ├── resolveUnknownFirst(steps) → StepNode[]                            (OC-48)
│   ├── dropAlreadyHandled(steps, manualItems) → StepNode[]                (OC-52)
│   └── reverseDependencyOrder(steps) → graph                              (independent ones in parallel)
├── dispatchCompensation(node) → void                                      (key …:compensate, same locks, OC-51)
│   ├── acquireLocks(...) in the same global key order as forward steps
│   └── enqueue(queue, compensation task)                                  ══►
├── onCompensationResult(node, outcome) → Decisions
│   ├── succeeded ──► next in plan
│   ├── transient ──► retry(compensation.retry.*)                          (OC-46)
│   └── permanent or exhausted ──► createManualItem + S1 when declared     (OC-47, OC-50)
└── finishCompensation(instance, scope, results) → Decisions               (O-68)
    └── compensated only when every compensation is confirmed; otherwise failed with the list that remains
```

#### 12.2.6 Timers, gates and supervision

```text
timers, gates and supervision
├── startTimer(instance, gate, engine.now + duration) → void               [engine]
│   └── time comes from engine.now only, never the host clock              (O-45, OC-64)
├── onTimerFired(instance, gate) → Decisions                               (ignored if instance finished)
│   └── gate closed already ──► ignored · gate open ──► applyAction(gate.onTimeout)
├── pollCondition(instance, node, polling.interval) → Decisions            (OC-37)
│   ├── dispatchLookup(node.contract.lookup) · result completes the step
│   └── the callback path stays active; the first to arrive wins           (I-45)
├── heartbeatWatch(node, step.heartbeat_interval) → lost | alive           (OC-42)
│   └── no heartbeat within the declared multiple ──► class lost; reschedule with a new fencing token
├── stuckDetector(process.stuck_threshold) → Alert[]                       (OC-54)
│   └── alert carries the instance's current position
├── attemptsGuard(process.max_attempts_total) → park                       (OC-55)
└── historyGuard(engine.max_history_events) → continueAsNew                (OC-57)
    └── continueAsNew(instance, carryState) → InstanceRef
```

#### 12.2.7 History, state and the inbox

```text
history and state                                                          [engine]
├── appendEvent(instance, event) → seq                                     single writer; atomic with the decision that caused it
├── loadInstance(instanceRef) → Instance
├── rebuildState(instance) → State                                         replay with no side effects
│   ├── selectDefinition(instance.pins) → Definition                       the pinned version (O-90)
│   ├── replayDecisions(history, definition) → State
│   └── detectNondeterminism(history, decisions) → Match | Diverged        Diverged ──► pause and alert (OC-65, O-91)
├── upcastState(state, fromVersion, toVersion) → State                     (OC-69, O-23)
└── inbox
    ├── storeEarly(instance, event) → void                                 (OC-38) callback or signal before its step or gate exists
    ├── drain(instance, target) → Event[]                                  applied when the attempt is recorded or the gate opens
    └── dedupe(instance, eventId) → New | Duplicate                        (OC-39)
```

#### 12.2.8 Manual items

```text
manual items                                                               (O-54)
├── createManualItem(instance, node, class, choices, owner, manual.response_deadline) → ManualItem
├── listManualItems(owner, filter) → ManualItem[]                          console view
├── onManualOverdue(item) → Decisions                                      (OC-43) next owner level, or onTimeout
└── resolveManualItem(item, decision, evidence, ctx) → Result              (audited)
    ├── authorizeResolver · ensureItemOpen · ensureChoiceAllowed
    ├── deliverSignal(instance, "manual.resolved", decision)
    └── recordDecision(instance, principal, decision, evidence)            [engine][log]
```

#### 12.2.9 Sub-processes

```text
sub-processes                                                              (O-52)
├── startChild(instance, node.childProcess, input) → ChildRef              (6.6.5)
├── onChildTerminal(instance, node, childOutcome) → Decisions              (OC-59)
└── onParentCancelled(parent) → void                                       (OC-60) children cancelled and compensated first
```

#### 12.2.10 Locks and leases

```text
locks and leases                                                           [engine]
├── acquireLocks(keys, owner) → Lease[] | Wait                             (4.8.6)
├── renewLease(lease) every lock.renew_interval → ok | LostLease           LostLease ──► outcome lost (OC-23, OC-42)
├── releaseLocks(lease) → void
├── nextForKey(key) → Instance                                             start order for serializeBy (OC-13)
└── expireLease(lease) after lock.lease_ttl                                the holder's later effects are rejected by the token
```

#### 12.2.11 Queues and workers

```text
queues and workers (src/infra/orchestration/queues, workers)
├── taskQueue(priorityClass) → TaskQueue                                   one per class; capacity queue.max_concurrency.{priority}
├── workerPool(priorityClass).poll() → task
│   ├── ensureWorkerServes(task.pins) → Result                             (OC-22) a different major version is never used
│   └── deliver the task to the provider's step handler (12.3)
├── backlogAge(queue) → Duration                                           (OC-21, OC-67) metric and alert
└── scaleWorkers(queue, backlogAge)                                        autoscale hook (Infrastructure guide, I2)
```

