
```text
orchestrator
├── validateDefinition(definition, registry) → Report
│   ├── resolveFragments(definition) → expanded graph                         [kernel]
│   ├── checkContractsExist(graph, registry) → errors                         [cross]
│   │   └── every `uses` resolves to an active step contract version
│   ├── checkNoCycles(graph) → errors                                         (topological sort)
│   ├── checkReachability(graph) → errors                                     (every step reachable from start)
│   ├── checkDataDependencies(graph, contracts) → errors                      (every `needs` field exists)
│   ├── checkJoins(graph) → errors                                            (quorum ≤ branch count)
│   ├── checkGates(graph) → errors                                            (every gate has timeout and onTimeout)
│   ├── checkLockOrder(graph) → errors                                        (global key order, O-34)
│   ├── checkStateWrites(graph) → errors                                      (no two parallel steps write one path)
│   ├── checkPolicyCompleteness(graph, contracts, profiles) → errors          (O-62)
│   ├── checkCompensation(graph, contracts) → errors                          (O-66: every effect before the pivot compensable)
│   ├── checkCriticalPath(graph, parameters) → errors
│   │   ├── criticalPath(graph) → steps
│   │   └── Σ step.deadline on path + Σ gate.timeout on path ≤ process.deadline
│   ├── checkParameters(graph, registry) → errors                             (every referenced parameter has value and source)
│   ├── checkConditionalPredecessors(graph) → errors                          (hard `after` on an optional or conditional step must declare how skipped and not-applicable count)
│   ├── checkCrossProcessCycles(registry) → errors                            (registration time: no cycle among `requiresCompleted` edges)
│   └── renderDiagram(graph) → generated diagram committed beside the definition   ◄ GEN
│
├── control API (src/infra/orchestration/engine.client)
│   ├── startProcess(processId, businessKey, input, ctx) → Result<InstanceRef, StartError>
│   │   ├── withSpan("orchestration.start", ctx, INTERNAL, fn)                 [trace][kernel]
│   │   │                                                                      (every function below runs inside this span)
│   │   ├── ensureProcessEnabled(processId) → Result                           (OC-04)   [error]
│   │   │   ├── readKillSwitch(process.kill_switch) → on | off                 (local fallback readable, I-172)
│   │   │   └── off ──► Err(processDisabled); running instances follow the declared kill behaviour (pause or continue)
│   │   ├── ensureTenantActive(ctx.tenant) → Result                            (OC-03)   [error]
│   │   │   ├── tenantStatus(ctx.tenant) → active | suspended | offboarding    (tenant directory, I-179)
│   │   │   └── not active ──► Err(tenantInactive), or queue until reactivation as declared
│   │   ├── validateStartInput(processId, input) → Result                      (OC-02)   [error]
│   │   │   ├── schema.validate(process.contract.input, input)
│   │   │   └── ensureTenantInInput(input, ctx.tenant) → Result                (O-83)
│   │   ├── evaluateStartPrecondition(processId, input) → Result               (OC-08)   [error]
│   │   │   └── evaluateRule(definition.startRule, input) → ok | reason code
│   │   ├── admitStart(processId, ctx.tenant, priority) → Admitted | Limited   (OC-07)
│   │   │   ├── tenantStartRate(ctx.tenant, process.start_rate) → ok | exceeded
│   │   │   ├── classBackpressure(priority) → ok | saturated                   (OC-67)
│   │   │   └── Limited ──► Err(rateLimited, retryAfter), or queue in the priority lane as declared
│   │   ├── resolveActiveVersion(processId) → DefinitionVersion                (OC-05)
│   │   │   ├── activeVersion(processId, flags: tenant, percentage) → DefinitionVersion   (O-94)
│   │   │   └── a requested version with status retired ──► Err(versionRetired, current version named)
│   │   ├── ensureProvidersActive(version) → Result                            (OC-06)   [error]
│   │   │   ├── for every step contract the version uses: registry status must be active
│   │   │   ├── deprecated ──► warn with the sunset date                       (OC-73)
│   │   │   └── not active ──► Err(providerUnavailable); an instance that cannot finish is never started
│   │   ├── createInstance(businessKey, version, input) → InstanceRef | Existing   (OC-01)  [engine]
│   │   │   ├── lookupBusinessKey(businessKey) → Existing | New
│   │   │   ├── Existing ──► return it (join) or reject, as the process contract declares
│   │   │   ├── pinVersions(version) → Pins                                    (O-90) definition, fragments, policy profile, step contract majors
│   │   │   └── persistStarted(instance, pins, input) → void                   atomic with the first scheduler event
│   │   ├── recordStart(instance, ctx) → void                                  [engine][log]
│   │   └── incrementCounter("process.started", {process, version, priority})  [metric]
│   ├── signal(instanceRef, signalName, payload, ctx) → Result
│   │   ├── loadInstance(instanceRef) → Instance | Err(notFound)
│   │   ├── ensureTenantMatches(instance, ctx.tenant) → Result                 (OC-72)   [error]
│   │   ├── authorizeSignal(ctx.principal, signalName) → Result                [error]
│   │   ├── validateSignal(signalName, payload) → Result                       (OC-44)   [error]
│   │   │   ├── knownSignal(instance.version, signalName)
│   │   │   ├── instanceNotTerminal(instance)
│   │   │   ├── schema.validate(signal.payload, payload)
│   │   │   └── ensureSignalSize(payload, engine.max_signal_bytes)
│   │   ├── ensureSignalAllowedInStage(instance, signalName) → Result          [error]
│   │   ├── deliverSignal(instance, signalId, payload) → void                  (duplicates ignored)  [engine]
│   │   │   ├── dedupeSignalId(instance, signalId) → New | Duplicate           (OC-39)
│   │   │   ├── appendEvent(instance, SignalReceived)
│   │   │   └── gate open ──► scheduler.onEvent · gate not yet open ──► store in the instance inbox   (OC-38)
│   │   └── (rejected path) recordRejection(instance, signalName, reason)      [engine][log] never dropped silently
│   ├── query(instanceRef, queryName, ctx) → Result<View>
│   │   ├── authorizeQuery(ctx.principal, queryName) → Result                  [error]
│   │   ├── runQueryHandler(instance.state, queryName) → View                  read-only; no history entry; no side effect
│   │   └── projectPublicView(view, query.response schema) → View              no internal state leaves the engine
│   ├── cancel(instanceRef, reason, ctx) → Result                              (O-69)
│   │   ├── authorizeAndAudit(ctx.principal, "cancel") → Result                [error]
│   │   ├── recordCancelRequested(instance, reason)                            [engine][log]
│   │   ├── cancelChildren(instance) → void                                    (OC-60) children first
│   │   ├── cancelRunningSteps(instance) → void                                (OC-58)
│   │   └── compensate(definition.cancelScope, state) → Decisions              then outcome cancelled
│   ├── pause(instanceRef, reason, ctx) · resume(instanceRef, ctx) → Result     (O-69)
│   │   ├── pause: markPaused(instance, reason, stopsTimers?) · no new dispatch · running steps finish and are recorded
│   │   └── resume: clearPause(instance) → scheduler.onEvent(Resumed)          nothing already completed runs again
│   └── terminate(instanceRef, reason, approvals, ctx) → Result                (two-person, audited)
│       ├── ensureTwoPersonApproval(approvals, ctx.principal) → Result         [error]
│       ├── stopImmediately(instance) → void                                   no compensation
│       ├── recordTerminated(instance, reason, approvals)                      [engine][log]
│       └── createReviewItem(instance, "effects already performed")            manual review follows
│
├── history and state                                                          [engine]
│   ├── appendEvent(instance, event) → seq                                     single writer; atomic with the decision that caused it
│   ├── loadInstance(instanceRef) → Instance
│   ├── rebuildState(instance) → State                                         replay with no side effects
│   │   ├── selectDefinition(instance.pins) → Definition                       the pinned version (O-90)
│   │   ├── replayDecisions(history, definition) → State
│   │   └── detectNondeterminism(history, decisions) → Match | Diverged        Diverged ──► pause and alert (OC-65, O-91)
│   ├── upcastState(state, fromVersion, toVersion) → State                     (OC-69, O-23)
│   └── inbox
│       ├── storeEarly(instance, event) → void                                 (OC-38) callback or signal before its step or gate exists
│       ├── drain(instance, target) → Event[]                                  applied when the attempt is recorded or the gate opens
│       └── dedupe(instance, eventId) → New | Duplicate                        (OC-39)
│
├── scheduler (per instance, deterministic decision logic)
│   ├── onEvent(instance, event) → Decisions                                    [engine]
│   │   ├── rebuildState(instance) → State                                     (replay from history, see 12.2.7)
│   │   ├── applyEventToState(state, event) → State                            (outputs into step namespace)
│   │   │   ├── ensureNotDuplicate(instance, event.id) → Result                (OC-39)
│   │   │   ├── ensureTenantOnEvent(instance, event) → Result                  (OC-72)
│   │   │   ├── writeToNamespace(state, event.stepId, event.output)            single writer (O-44)
│   │   │   ├── upcastState(state) → State                                     (OC-69, O-23)
│   │   │   └── appendEvent(instance, event) → seq                             [engine]
│   │   ├── checkProcessDeadline(state, engine.now) → Result                   (OC-53)
│   │   │   ├── remaining(process.deadline, state.startedAt, engine.now) → Duration
│   │   │   └── passed ──► applyAction(resolvePolicy(deadline class))
│   │   ├── readySet(graph, state) → StepNode[]
│   │   │   ├── dependenciesSatisfied(node, state) → bool                      (OC-09, OC-10)
│   │   │   │   ├── stageGate · hardAfter · softAfter · dataNeeds · treatNotApplicable   (4.8.2)
│   │   │   ├── conditionHolds(node, state) → bool | notApplicable             (OC-11)
│   │   │   │   └── evaluateRule(node.when, state, engine.now)                 (no I/O, O-45)
│   │   │   ├── gatesOpen(node, state) → bool                                  (O-32)
│   │   │   │   └── gate closed by signal, approval, timer or condition        (4.8.4)
│   │   │   ├── joinsComplete(node, state) → bool | impossible                 (OC-14)
│   │   │   │   └── branchCounts · rule · isImpossible                         (4.8.3)
│   │   │   └── prerequisitesCompleted(node, state) → bool                     (OC-15)
│   │   │       └── lookupPrerequisite(process, key)                           (4.8.2)
│   │   ├── orderReady(readySet) → StepNode[]                                  (priority, then position)
│   │   │   ├── effectivePriority(node, instance, engine.now)                  base priority plus aging (OC-16)
│   │   │   └── limitByInstanceConcurrency(ordered, instance.concurrency)
│   │   ├── ensureTimeLeft(node, state) → Result                               (OC-17)
│   │   │   └── remaining time below step.min_remaining ──► do not start; apply the deadline policy
│   │   └── decide(nodes) → [DispatchStep | StartTimer | WaitForSignal | StartChild | Complete]
│   │       ├── DispatchStep(node, attempt) ──► dispatcher.dispatchStep
│   │       ├── StartTimer(gate, until) ──► startTimer
│   │       ├── WaitForSignal(gate) ──► openGate
│   │       ├── StartChild(node) ──► startChild                                (6.6.5)
│   │       ├── Complete(outcome) ──► complete
│   │       └── commitDecisions(instance, decisions) → void                    decisions are persisted before any is carried out
│   └── complete(instance, outcome) → void
│       ├── buildOutput(state) → Output
│       ├── ensureAllCompensationsConfirmed(instance, outcome) → Result        (O-68: compensated only when every compensation is confirmed)
│       ├── dispatchOutcomeStep(instance, outcome)                               ──► owner step (H-50)
│       ├── releaseAll(instance) → void                                        locks, timers, gate waits, manual items closed
│       ├── notifyParent(instance, outcome) → void                             (OC-59) when the instance is a sub-process
│       ├── scheduleRetention(instance, process.retention)                     (O-84)
│       └── incrementCounter("process.completed", {process, version, outcome}) [metric]
│
├── dependenciesSatisfied(node, state) → Satisfied | Waiting | Blocked                 (OC-09, OC-10)
│   ├── stageGate(node.stage, state) → Open | Closed
│   │   ├── previousStageCompleted(stage, state) → bool
│   │   └── overlapAllowed(stage) → bool                                               (stage declared overlap: true)
│   ├── hardAfter(node.after, state) → Satisfied | Waiting | Blocked
│   │   └── for each predecessor A: outcomeOf(A, state)
│   │       ├── succeeded ──► satisfied
│   │       ├── not yet terminal ──► Waiting
│   │       └── any other terminal outcome ──► Blocked (the step never runs; A's policy decides the fate)
│   ├── softAfter(node.after[outcome: any], state) → Satisfied | Waiting
│   │   └── terminal(A, state)                                   succeeded, skipped, rejected, not-applicable all satisfy
│   ├── dataNeeds(node.needs, state) → Satisfied | Waiting | Blocked
│   │   ├── producerSucceeded(A, state)                                                (implies hard order)
│   │   └── fieldPresent(A.output, field, state)                                       (field existence proven statically)
│   └── treatNotApplicable(predecessor, dependentKind) → satisfied | unsatisfied
│       └── soft dependents: satisfied · hard dependents: unsatisfied unless the dependent declares otherwise
│
├── conditionHolds(node, state) → true | false | notApplicable                          (OC-11)
│   ├── evaluateRule(node.when, state, engine.now) → RuleResult                         [kernel RuleTable]
│   │   └── reads process state and engine time only, no I/O (O-45, O-51)
│   └── false ──► markNotApplicable(node)                                               [engine] recorded in history
│
├── prerequisitesCompleted(node, state) → Satisfied | Waiting | Failed                  (OC-15)
│   ├── lookupPrerequisite(node.requiresCompleted.process, key) → InstanceStatus        [engine]
│   ├── running or not yet started ──► Waiting at the gate (gate timeout applies)
│   ├── completed ──► Satisfied
│   └── failed or cancelled ──► Failed ──► apply onPrerequisiteFailed
│
├── joinsComplete(join, state) → Open | Passed | Impossible                             (OC-14)
│   ├── branchCounts(join.of, state) → { succeeded, failed, running, notApplicable, cancelled }
│   ├── ruleAll(counts) → Passed when every applicable branch succeeded
│   ├── ruleAny(counts) → Passed on the first success
│   ├── ruleQuorum(counts, n) → Passed when succeeded ≥ n
│   ├── ruleCollect(counts) → Passed when every branch is terminal; carries per-branch results
│   └── isImpossible(counts, join) → bool
│       └── succeeded + running < n (quorum) or no branch can still succeed (all, any)
│
├── onJoinDecision(instance, join, decision) → Decisions
│   ├── Passed ──► applySiblingRule(join)
│   │   ├── any ──► cancelRunningSiblings(join)  then  compensateCompletedSiblings(join) when they had effects
│   │   └── quorum ──► cancelRunningSiblings(join)
│   ├── Impossible ──► onImpossible action                                              (policy action, 7.3)
│   │   ├── failFast ──► cancelRunningSiblings(join)  then  compensate per policy
│   │   └── continue ──► wait for siblings, then apply the policy with all results known
│   └── recordJoinDecision(join, decision, counts)                                      [engine][log]
│
├── openGate(instance, gate) → void                                                     [engine]
│   ├── releaseLocksBeforeWait(instance, gate)                                          (O-34: never held across a wait)
│   ├── startTimer(instance, gate, engine.now + gate.timeout.{gate})                    timeout is mandatory
│   ├── signal gate ──► registerSignalWait(instance, gate.signal)
│   ├── approval gate ──► createApprovalItem(instance, gate, approvers, manual.response_deadline)
│   ├── timer gate ──► startTimer(instance, gate, until computed from state and engine.now)
│   └── condition gate
│       ├── scheduleQuery(node, polling.interval.{step})                                polling path
│       └── registerCallbackWait(instance, gate)                                        callback path, both active
│
├── onGateEvent(instance, gate, event) → Decisions
│   ├── drainInbox(instance, gate) → Event[]                                            (OC-38: early arrivals stored, applied now)
│   ├── matches(gate, event) → bool                                                     signal id, callback id, approver identity
│   ├── firstWins(gate, event) → Accept | Ignore                                        (callback and poll race, duplicates, OC-39, I-45)
│   ├── closeGate(instance, gate, how) → void                                           cancels the timer, records how it closed
│   └── approval gate ──► recordApprover(identity)  then  approved ──► continue · rejected ──► business outcome rejected
│
├── onGateTimeout(instance, gate) → Decisions
│   ├── ignored when the instance is terminal or the gate is already closed
│   └── applyAction(gate.onTimeout)                                                     retry, escalate, compensate, fail, skip, alternate
│
├── orderReady(readySet, state, engine.now) → StepNode[]
│   ├── effectivePriority(node, instance, engine.now) → number
│   │   ├── basePriority(node.priority ?? process.priority)
│   │   └── agingBoost(waitingSince, priority.aging_interval)                           (OC-16)
│   ├── sortBy(effectivePriority descending, declaredPosition ascending)                position is a tie-breaker only
│   └── limitByInstanceConcurrency(ordered, instance.concurrency) → StepNode[]
│
├── selectQueue(process.priority) → TaskQueue
│   ├── queueFor(priorityClass)                                                         critical | normal | background
│   ├── withinClassCapacity(queue, queue.max_concurrency.{priority}) → bool             bulkhead per class
│   ├── tenantAdmission(tenant, class, tenant.fair_share) → Admit | Defer               (I-157)
│   └── ageWaiting(queue, priority.aging_interval)                                      waiting work rises, never starves
│
├── backlogWatch(queue) → Alert | ok                                                    (OC-21, OC-67)
│
├── acquireLocks(node.lock, node.serializeBy, keyOrder) → Lease[] | Wait                (OC-12, OC-13)
│   ├── resolveKeys(node, state) → Key[]                                                from state, never from a host value
│   ├── sortKeys(keys) → Key[]                                                          the single global order
│   ├── for each key in order
│   │   ├── tryAcquire(key, owner = instance:step:attempt, lock.lease_ttl) → Lease | Held
│   │   ├── Held ──► wait on this key in queue order; earlier keys stay held             safe because every holder uses the same order
│   │   └── Lease ──► mint fencingToken(lease) → int, strictly increasing per key        (I-150)
│   ├── serializeBy ──► enqueueForKey(key, instance) → position by start order
│   └── nextForKey(key) → the earliest waiting instance
│
├── renewLease(lease) every lock.renew_interval → ok | LostLease
│   └── LostLease ──► stop effects, report outcome lost                                 (OC-23, OC-42)
│
├── releaseLocks(lease) → void
│   ├── on any terminal step outcome
│   ├── before any gate or timer wait                                                   (O-34)
│   └── on cancellation of the step
│
├── provider side: ensureFencingToken(task.token) rejects any token lower than the highest seen for the key   (OC-23)
│
├── checkConditionalPredecessors(graph) → errors
│   └── a hard `after` or `needs` on an optional or conditional step must declare how not-applicable and skipped count (EC-01, EC-02)
│
├── checkCrossProcessCycles(registry) → errors                                          (registration time)
│   └── the graph of requiresCompleted edges between processes for the same key has no cycle (EC-14)
│
├── dispatcher
│   ├── dispatchStep(instance, node, attempt) → void                           [engine]
│   │   ├── expandForEach(node, state) → Chunk[] | none                        (O-41) items, itemKey, chunk size; checkpoint per chunk
│   │   ├── acquireLocks(node.lock, node.serializeBy, keyOrder) → Lease | Wait (OC-12, OC-13)
│   │   │   ├── resolveKeys(node, state) · sortKeys(keys)                      single global order (4.8.6)
│   │   │   ├── tryAcquire(key, owner, lock.lease_ttl) → Lease | Held
│   │   │   └── Held ──► wait in queue order; a lease is never stolen
│   │   ├── buildStepInput(node.input, state) → StepInput                      (O-80)
│   │   │   ├── mapInput(node.input, processInput, outputs, engineValues)      the declared mapping only; never the whole state
│   │   │   ├── referenceLargeData(input) → StepInput                          (O-81) references instead of payloads
│   │   │   └── attachTenant(input, instance.tenant)                           (O-83)
│   │   ├── ensurePayloadSize(input, engine.max_payload_bytes) → Result        (OC-24)  [error]
│   │   ├── idempotencyKey(instance, node, itemKey?, iteration?) → string      (O-64)
│   │   │   └── <tenant>:<process>:<instance-id>:<step-id> + :i:<item-key> + :n:<iteration> (H-81) (I-158, OC-74)
│   │   ├── fencingToken(lease) → int                                          (O-34)
│   │   │   └── strictly increasing per key; higher on every reschedule
│   │   ├── deadlineFor(node, state) → Timestamp                               (min of step.deadline and process remainder)
│   │   ├── selectQueue(process.priority) → TaskQueue                          (O-33)
│   │   │   └── tenantAdmission(tenant, class, tenant.fair_share) → Admit | Defer   (I-157)
│   │   ├── recordDispatch(instance, node, attempt, key, token) → void         [engine] persisted before the task is sent
│   │   └── enqueue(queue, task{input, key, token, deadline, traceparent})     ══►
│   └── onStepResult(instance, node, attempt, outcome) → Decisions
│       ├── ensureCurrentAttempt(attempt, token) → Result                      (OC-36, OC-23)
│       │   └── older attempt or token ──► ignore and record; a newer result is never overwritten
│       ├── validateOutput(node.contract, outcome.output) → Result             (OC-34)  [error]
│       │   └── mismatch ──► class invalid; alert the provider owner; malformed output never enters state
│       ├── checkPostcondition(node, outcome.output) → Result                  (OC-35)
│       │   └── violated ──► escalate
│       ├── classify(outcome) → FailureClass                                   (O-61)
│       ├── resolvePolicy(node, class, definition) → Action                    (O-62)
│       ├── applyAction(action, instance, node) → Decisions                    (7.3)
│       ├── releaseLocks(lease)
│       │   └── on terminal outcome, before any wait, on cancellation
│       ├── addSpanEvent(span, "step.outcome", {step, class, attempt})         [trace]
│       └── incrementCounter("process.step.outcomes", {process, step, class})  [metric]
│
├── api/steps/v{n}/{provider}.steps.handler
│   ├── registerSteps(worker) → void                                           (one registration per step contract version)
│   └── handle{Step}(task, ctx) → StepOutcome
│       ├── withSpan("handler.step.{provider}.{step}", ctx, INTERNAL, fn)      [trace][kernel]
│       │   ├── continueTrace(task.traceparent)                                [trace]
│       │   ├── ensureDeadline(task.deadline)                                  [error][kernel]
│       │   ├── ensureFencingToken(task.token)                                 (OC-23)   [error]
│       │   ├── schema.validate{Step}Input(task.input)                         [cross]
│       │   ├── withIdempotencyKey(ctx, task.key)                              [kernel]
│       │   ├── startHeartbeat(task, step.heartbeat_interval)                  (long-running only)
│       │   └── service.{operation}(input, ctx)                                [cross]
│       ├── toStepOutcome(result) → StepOutcome
│       │   ├── ok ──► succeeded + schema.toStepOutput(entity)
│       │   └── err ──► mapDomainErrorToFailureClass(err)                      (O-61)   [error]
│       ├── (error path)
│       │   └── unexpected throw ──► recordErrorOnce ──► transient or invalid per classification   [error]
│       └── completeStep(ctx, step, class)                                     [metric][log]
│
├── handle{Step}Compensation(task, ctx) → StepOutcome                          (same frame; calls the compensating operation)
│   handle{Step}Lookup(task, ctx) → StepOutcome                                (read-only; reports happened | notHappened)
│
├── classify(outcome) → FailureClass                                              (O-61)
│   ├── reportedClass(outcome) → FailureClass | none                              set by the provider's step handler
│   ├── engineClass(outcome, attempt) → FailureClass | none
│   │   ├── heartbeat lost or token stale ──► lost
│   │   ├── step or process time exhausted ──► deadline
│   │   └── branch or instance cancelled ──► cancelled
│   ├── ensureClassDeclared(step.contract, class) → Result                        [error]
│   │   └── a class the contract does not declare ──► invalid, alert the provider owner
│   └── exactly one class is returned
│
├── resolvePolicy(step, failureClass, definition) → Action
│   ├── stepOverride(step, failureClass) → Action | none
│   ├── stageDefault(step.stage, failureClass) → Action | none
│   ├── fragmentDefault(step.fragment, failureClass) → Action | none
│   ├── profilePolicy(definition.policyProfile, failureClass) → Action | none
│   ├── platformDefault(failureClass) → Action
│   ├── ensureAllowed(action, step) → Result                                   [error]
│   │   ├── skip only if step.optional
│   │   ├── retry only if step is idempotent or the class is safe to repeat
│   │   └── compensate only if the scope has declared compensations
│   └── recordResolution(step, failureClass, action, source)                   (catalog and audit)
│
├── policy actions
│   ├── retry(node, policy, state) → Decisions
│   │   ├── ensureAllowed(retry, node) → Result                                [error]
│   │   ├── withinAttempts(node, policy) → bool
│   │   ├── retryBudget.tryAcquire(provider) → bool                            (OC-56)
│   │   ├── enoughTimeLeft(node, state, nextDelay) → bool
│   │   ├── scheduleAttempt(node, computeBackoff(attempt, policy))             (same idempotency key)
│   │   │   └── startTimer(instance, node, engine.now + backoff with jitter)
│   │   └── exhausted ──► apply the declared then action
│   ├── waitAndRetry(node, retryAfter) → Decisions
│   │   ├── startTimer(instance, node, retryAfter)                             not counted as a health failure
│   │   └── onTimerFired ──► dispatchStep with the same key
│   ├── resolveUnknown(node, state) → Decisions
│   │   ├── ensureLookupDeclared(node.contract.lookup) → Result                [error]
│   │   ├── dispatchLookup(node.contract.lookup, idempotencyKey)
│   │   └── happened ──► succeeded · notHappened ──► retry (same key) · undetermined ──► escalate
│   ├── skip(node) · alternate(node, alternateNode) → Decisions
│   │   ├── skip: ensureOptional(node) · markSkipped(node) · continue
│   │   └── alternate: ensureAlternateDeclared(node) · dispatchStep(alternateNode, own key)
│   ├── compensate(scope, state) → Decisions                                   (O-67)
│   │   └── see 7.6.2 for the full structure
│   ├── pause(instance, reason) · park(instance, reason) → Decisions
│   │   ├── pause: markPaused(instance, reason) · page integration owner when class is credential
│   │   └── park: markParked(instance, reason) · alert the owner               (I-153)
│   ├── escalate(instance, node, class) → Decisions                            (O-54)
│   │   └── createManualItem(instance, node, class, choices, owner, manual.response_deadline)
│   └── fail(instance, reason) → Decisions
│       ├── compensate(scope) when the scope requires it
│       └── complete(instance, failed)
│
├── compensation runner
│   ├── compensationPlan(state, scope) → CompensationNode[]
│   │   ├── completedEffectfulSteps(state, scope) → StepNode[]
│   │   ├── excludeAfterPivot(steps) → StepNode[]                              (OC-49)
│   │   ├── resolveUnknownFirst(steps) → StepNode[]                            (OC-48)
│   │   ├── dropAlreadyHandled(steps, manualItems) → StepNode[]                (OC-52)
│   │   └── reverseDependencyOrder(steps) → graph                              (independent ones in parallel)
│   ├── dispatchCompensation(node) → void                                      (key …:compensate, same locks, OC-51)
│   │   ├── acquireLocks(...) in the same global key order as forward steps
│   │   └── enqueue(queue, compensation task)                                  ══►
│   ├── onCompensationResult(node, outcome) → Decisions
│   │   ├── succeeded ──► next in plan
│   │   ├── transient ──► retry(compensation.retry.*)                          (OC-46)
│   │   └── permanent or exhausted ──► createManualItem + S1 when declared     (OC-47, OC-50)
│   └── finishCompensation(instance, scope, results) → Decisions               (O-68)
│       └── compensated only when every compensation is confirmed; otherwise failed with the list that remains
│
├── compensate(scope, state) → Decisions                                           (O-67)
│   ├── freezeForward(instance, scope) → void
│   │   ├── stopScheduling(instance)                                               no new forward steps
│   │   └── cancelRunningSteps(instance, scope)                                    (OC-58) their outcomes are still recorded
│   ├── cancelChildren(instance, scope) → void                                     (OC-60) children compensate first
│   ├── compensationPlan(state, scope) → CompensationNode[]
│   │   ├── completedEffectfulSteps(state, scope) → StepNode[]
│   │   ├── excludeAfterPivot(steps) → StepNode[]                                  (OC-49)
│   │   ├── resolveUnknownFirst(steps) → StepNode[]                                (OC-48)
│   │   ├── dropAlreadyHandled(steps, manualItems) → StepNode[]                    (OC-52)
│   │   └── reverseDependencyOrder(steps) → graph                                  (independent ones in parallel)
│   ├── recordPlan(instance, plan) → void                                          [engine] visible in the console and replayed
│   └── runPlan(instance, plan) → Decisions
│       └── for every node whose dependants in the plan are done: dispatchCompensation(node)
│
├── dispatchCompensation(node) → void                                              (key …:compensate, same locks, OC-51)
│   ├── acquireLocks(node.lock, node.serializeBy, keyOrder)                        same keys, same global order as forward steps
│   ├── buildCompensationInput(node, state) → StepInput                            from the completed step's recorded output
│   ├── idempotencyKey(instance, node) + ":compensate"                             (O-64)
│   ├── fencingToken(lease)
│   ├── deadlineFor(node, state)                                                   compensation is never refused for lack of process time (OC-17 does not apply)
│   └── enqueue(queue, task)                                                       ══►
│
├── onCompensationResult(node, outcome) → Decisions
│   ├── succeeded ──► next in plan
│   ├── transient ──► retry(compensation.retry.*)                                  (OC-46)
│   ├── unknown ──► resolveUnknown(node) using the compensation's lookup
│   └── permanent or exhausted ──► createManualItem + S1 when declared             (OC-47, OC-50)
│
├── finishCompensation(instance, scope, results) → Decisions
│   ├── allConfirmed ──► outcome compensated, or rejected when the trigger was a rejection
│   ├── anyPending or anyFailed ──► outcome failed, with the list of what remains   (OC-50, O-68)
│   ├── dispatchOutcomeStep(instance, outcome)                                       ──► owner step (H-50)
│   └── incrementCounter("process.compensation", {process, outcome})               [metric]
│
├── timers, gates and supervision
│   ├── startTimer(instance, gate, engine.now + duration) → void               [engine]
│   │   └── time comes from engine.now only, never the host clock              (O-45, OC-64)
│   ├── onTimerFired(instance, gate) → Decisions                               (ignored if instance finished)
│   │   └── gate closed already ──► ignored · gate open ──► applyAction(gate.onTimeout)
│   ├── pollCondition(instance, node, polling.interval) → Decisions            (OC-37)
│   │   ├── dispatchLookup(node.contract.lookup) · result completes the step
│   │   └── the callback path stays active; the first to arrive wins           (I-45)
│   ├── heartbeatWatch(node, step.heartbeat_interval) → lost | alive           (OC-42)
│   │   └── no heartbeat within the declared multiple ──► class lost; reschedule with a new fencing token
│   ├── stuckDetector(process.stuck_threshold) → Alert[]                       (OC-54)
│   │   └── alert carries the instance's current position
│   ├── attemptsGuard(process.max_attempts_total) → park                       (OC-55)
│   └── historyGuard(engine.max_history_events) → continueAsNew                (OC-57)
│       └── continueAsNew(instance, carryState) → InstanceRef
│
├── manual items                                                               (O-54)
│   ├── createManualItem(instance, node, class, choices, owner, manual.response_deadline) → ManualItem
│   ├── listManualItems(owner, filter) → ManualItem[]                          console view
│   ├── onManualOverdue(item) → Decisions                                      (OC-43) next owner level, or onTimeout
│   └── resolveManualItem(item, decision, evidence, ctx) → Result              (audited)
│       ├── authorizeResolver · ensureItemOpen · ensureChoiceAllowed
│       ├── deliverSignal(instance, "manual.resolved", decision)
│       └── recordDecision(instance, principal, decision, evidence)            [engine][log]
│
├── createManualItem(instance, node, class, choices, owner, manual.response_deadline) → ManualItem   (O-54)
│   ├── buildContext(instance, node, class) → Context              instance, step, failure class, history link, last outcomes
│   ├── allowedChoices(node, class) → Choice[]                     only actions that ensureAllowed accepts for this step
│   │                                                              retry, skip (optional only), alreadyHandled, compensate, fail, resume
│   ├── assignOwner(owner, escalationChain) → Owner
│   ├── startTimer(item, manual.response_deadline) → void
│   └── recordManualItemCreated(instance, item) → void             [engine][log]
│
├── onManualOverdue(item) → Decisions                              (OC-43)
│   └── escalateToNextLevel(item) or applyOnTimeout(item)
│
├── resolveManualItem(item, decision, evidence, ctx) → Result      (operator action, audited)
│   ├── authorizeResolver(ctx.principal, item) → Result            [error]
│   ├── ensureItemOpen(item) → Result                              [error]
│   ├── ensureChoiceAllowed(item.choices, decision) → Result       [error]
│   ├── deliverSignal(instance, "manual.resolved", decision)       the person's decision returns as a signal
│   └── recordDecision(instance, principal, decision, evidence)    [engine][log]
│
├── sub-processes                                                              (O-52)
│   ├── startChild(instance, node.childProcess, input) → ChildRef              (6.6.5)
│   ├── onChildTerminal(instance, node, childOutcome) → Decisions              (OC-59)
│   └── onParentCancelled(parent) → void                                       (OC-60) children cancelled and compensated first
│
├── startChild(instance, node.childProcess, input) → ChildRef                      [engine]
│   ├── ensureChildContractActive(node.childProcess)                               (OC-06)
│   ├── childBusinessKey(instance, node) → string                                  derived from the parent's key and step id
│   ├── pinChildVersion(node.childProcess) → DefinitionVersion                     own version, own history (O-90)
│   ├── linkParentChild(instance, child)                                           recorded in both histories
│   └── createInstance(...)                                                        same path as startProcess
│
├── onChildTerminal(instance, node, childOutcome) → Decisions                      (OC-59)
│   ├── toStepOutcome(childOutcome) → StepOutcome                                  completed ──► succeeded · rejected ──► rejected
│   │                                                                              compensated or failed ──► failed class per child contract
│   ├── classify(outcome) → FailureClass
│   ├── resolvePolicy(node, class, definition) → Action
│   └── applyAction(action, instance, node) → Decisions
│
├── onParentCancelled(parent) → void                                               (OC-60)
│   ├── cancel(child) for every running child
│   └── await child compensations before running the parent's own compensations
│
├── routing (process owner: domain/rules/{owner}.{process}.rules)
│   ├── evaluateRule(table, state, engine.now) → RuleResult | NoMatch              [kernel RuleTable]
│   │   ├── selectRows(table, state) → Row[]                                       conditions over state only
│   │   ├── resolveRows(rows) → Row                                                priority, deny-override
│   │   ├── NoMatch ──► closed by default: the branch is not taken
│   │   └── recordRuleDecision(table, row, inputDigest) → void                     [engine][log]
│   ├── branchTargets(table) → StepNode[]                                          used by the validator
│   │   └── every branch a row can select exists in the graph                      (O-35)
│   └── tests: one test per row and per branch; engine time controlled by the test
│
├── loopControl(node.loop, state, engine.now) → Continue | Stop(reason)
│   ├── iterationsLeft(node.loop.maxIterations, state) → bool
│   ├── timeLeft(node.loop.totalTimeLimit, loopStartedAt, engine.now) → bool
│   ├── continueCondition(node.loop.until, state) → bool                           rule over state only
│   ├── iterationKey(instance, node, iteration) → string                           (O-64, suffix :{iteration})
│   └── limit reached ──► Stop(exhausted) ──► apply the node's onExhausted policy
│
├── selectDynamicStep(node.dynamic, state) → StepContractRef
│   ├── candidate(state) → name                                                    from data
│   ├── ensureInDeclaredSet(candidate, node.dynamic.allowed) → Result              finite set listed in the definition
│   └── not in the set ──► invalid (never dispatched)
│
├── historyGuard(engine.max_history_events) → continueAsNew                         (OC-57)
│   └── continueAsNew(instance, carryState) → InstanceRef                          carries only the state it needs
│
├── locks and leases                                                           [engine]
│   ├── acquireLocks(keys, owner) → Lease[] | Wait                             (4.8.6)
│   ├── renewLease(lease) every lock.renew_interval → ok | LostLease           LostLease ──► outcome lost (OC-23, OC-42)
│   ├── releaseLocks(lease) → void
│   ├── nextForKey(key) → Instance                                             start order for serializeBy (OC-13)
│   └── expireLease(lease) after lock.lease_ttl                                the holder's later effects are rejected by the token
│
├── queues and workers (src/infra/orchestration/queues, workers)
│   ├── taskQueue(priorityClass) → TaskQueue                                   one per class; capacity queue.max_concurrency.{priority}
│   ├── workerPool(priorityClass).poll() → task
│   │   ├── ensureWorkerServes(task.pins) → Result                             (OC-22) a different major version is never used
│   │   └── deliver the task to the provider's step handler (12.3)
│   ├── backlogAge(queue) → Duration                                           (OC-21, OC-67) metric and alert
│   └── scaleWorkers(queue, backlogAge)                                        autoscale hook (Infrastructure guide, I2)
│
├── version management
│   ├── registerVersion(definition) → Result                                   runs validateDefinition at registration (O-35)
│   ├── workerCoverage(runningVersions) → ok | Gap                             every version with running instances is served (O-90, O-95)
│   ├── migrateInstances(selection, plan, approvals) → Report                  (O-93)
│   │   ├── atSafePoint(instance) → bool                                       no step running, no lock held
│   │   ├── mapState(instance, plan) → State
│   │   └── stopAfterBatch(report) → continue | stop
│   ├── shadowCompare(newVersion, liveHistories) → Mismatch[]                  (O-94, I-22) no steps are dispatched
│   └── retireVersion(version) → Result                                        only at zero running instances and no replay need (O-95)
│
├── registry and catalog                                                       ◄ GEN
│   ├── exportRunningVersions() → map of process to versions                   written to the registry entry
│   ├── generateCatalog(registry, definitions) → Catalog                       who provides, who uses, versions, policies
│   ├── renderCoverageReport(process) → docs/processes/{owner}.{process}.coverage.md   (O-71) each check: engine, validator or policy
│   └── renderDiagram(graph) → diagram beside the definition                   (4.6)
│
├── operator actions (every action authorized, audited, and recorded in the instance history)
│   ├── retryStep(instance, step, reason) → Result               (only after a terminal failure; same idempotency key)
│   ├── skipStep(instance, step, reason) → Result                (optional steps only)
│   ├── resolveManualItem(item, decision, evidence) → Result     (decision delivered as a signal)
│   ├── pause · resume · cancel(instance, reason) → Result
│   ├── terminate(instance, reason, approvals) → Result          (two-person)
│   ├── migrateInstances(selection, plan, approvals) → Report    (O-93; two-person)
│   └── replay(instance, toVersion) → Report                     (read-only diagnostic)
│
└── processPipeline(change) → Verdict
    ├── detectAffected(change) → { processes, providers, fragments, profiles, rules }
    │   └── a profile or fragment change affects every process that pins it
    ├── preCommit(change) → Result
    │   ├── resolveParameters(change) → Result                                     (O-04)
    │   ├── lintDeterminism(decisionCode) → Result                                 (O-45)
    │   └── checkForbiddenConstructs(change) → Result                              (O-101)
    ├── ci(affected) → Result
    │   ├── validateDefinition(process, registry) for every affected process       (O-35)
    │   ├── policyMatrix(process) → Result                                         (O-62)
    │   ├── routingTests(process) → Result                                         (O-51)
    │   ├── stepConformance(provider) · consumerExpectations(provider) → Result    (O-25)
    │   ├── replayCorpus(process) → Result                                         (O-92)
    │   ├── failureInjection(process) → Coverage                                   (O-71)
    │   └── generateArtifacts(registry, definitions) → catalog, diagrams, coverage, dashboards, alerts
    ├── deploy(change) → Result
    │   ├── workerCoverage(runningVersions) → ok | Gap                             (O-90)
    │   ├── providerDeployGate(consumerExpectations) → ok | Blocked                (O-96)
    │   └── retirementGate(version) → ok | Blocked                                 (O-95)
    └── release(change) → Result
        └── attachEvidence(change, bundle)                                         (I-188)
```
