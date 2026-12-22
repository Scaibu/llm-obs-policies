## Part II: Workflow, Process and Where Complex Logic Lives

Work that crosses features with compensation, deadlines, waiting or operator control is a `Process` on the engine; `Workflow<Ctx>` is only for steps inside one feature; complex logic is split between routing (process owner) and business truth (provider).

### II.1 The boundary test (H-20, MUST)

[HAR-002.01] **Before.** Structure X-09 and IV.10, and Integration I-151, I-73, I-177, I-178 and III.8, built cross-feature sagas, backfills, onboarding and offboarding as `Workflow<Ctx>` in `domain/workflows/`, run by a lifecycle. Orchestration O-01 and O-11 required a `Process` for the same work, and its architecture test fails `Workflow<Ctx>` used across features. Every saga failed one contract's CI.

**After.**

| Tool | Use when ALL hold | Lives in | Runs on |
| --- | --- | --- | --- |
| Service call | One feature, one request, no sequence worth naming | `service/` | Request or event handler |
| `Workflow<Ctx>` | One feature only; finishes inside one request or one lifecycle tick; no waiting for people, timers or callbacks; no compensation of another feature; no operator pause or skip | `domain/workflows/<feature>.<process>.workflow` (role 09) | Caller's request, or a lifecycle (role 16) |
| `Process` | ANY of: crosses features or packages; compensates another feature; has a deadline, SLO or queryable status; waits for people, timers or callbacks; operators must pause, retry or skip | `orchestration/<feature>.<process>.process` (role 20, H-75) | Orchestration engine (`src/infra/orchestration/`) [HAR-002.02] |
| `StateMachine` | The allowed lifecycle of one entity | `domain/machines/` (role 08) | Called by the service; a process may drive it, never replace it [HAR-002.03] |
| TELL only | Others may react; no required order or outcome | outbox | Broker [HAR-002.04] |

[HAR-002.05] A single-feature job that must be pausable by operators, or that waits for a vendor callback, is a `Process` with one owner and steps all provided by that feature. It still never imports anything.

### II.2 Sagas are processes (H-21, MUST)

- Every multi-feature or multi-package business process with compensation is a `Process`. "Saga" is the name of the pattern; the engine is its only runner.
- The process owner is the feature that owns the business outcome (Orchestration O-00). Several teams sharing one outcome name one owner; the others provide steps.
- A cross-package saga (Integration III.7) is a `Process` in the owning package; steps in other packages are reached through a step contract served by that package and a generated client in `src/infra/clients/<package>/` (STEP over Class 2).
- These Integration items become processes: tenant onboarding (I-177), tenant offboarding (I-178), throttled pausable backfills and replays (I-73), vendor operations that wait for a callback (I-45 completion), cloud resource provisioning (III.8). Their deadlines are `process.deadline` and `step.deadline` (I-151 keeps its meaning under these names).
- Vendor reconciliation that only compares and raises discrepancies, inbox processing and polling fallback stay lifecycles (role 16) running in-feature workflows.

### II.3 Where a process lives (H-22, MUST)

| Role | Path | Holds |
| --- | --- | --- |
| 20 | `src/features/<owner>/orchestration/<owner>.<process>.process.[ext]` | The process definition (data or engine code) |
| 07 | `src/features/<owner>/domain/rules/<owner>.<process>.rules.[ext]` | Routing decision tables over process state |
| 19 | `src/features/<owner>/generated/<owner>.<process>.diagram.md` | Diagram rendered from the definition |

- [HAR-002.06] The definition is outside `domain/`, so an engine whose definitions are code (Orchestration OQ-07) may use its SDK there without breaking BL-03 or L-01. Only `orchestration/` may import the engine's definition SDK; `domain/` and `service/` never do.
- Versions of a definition are registered by the module (role 15) through `Module.processes()`; no lifecycle is used for registration. The Orchestration registry field `lifecycle:` is removed (Part X).

### II.4 Recurring and long-running work (H-23, MUST)

| Work | Tool | Why |
| --- | --- | --- |
| Consumer, outbox relay, inbox processor | Lifecycle (role 16) | Continuous, no business order |
| Scheduled job inside one feature, idempotent, no operator control | Lifecycle + in-feature workflow | Structure L-04 is enough |
| Scheduled job that crosses features, or that operators pause or retry | Process started by a schedule trigger | Needs history, compensation, console |
| Projection rebuild | Lifecycle (on demand) | Reads only the consumer's own schema |

### II.5 Complex logic placement (H-24, MUST)

The orchestrator decides what runs next; features decide what is true.

| Logic | Lives in | Test |
| --- | --- | --- |
| Order, joins, gates, deadlines, policies | Process definition (role 20) | Data, validated by `validateDefinition` |
| Branch conditions ("high risk needs review") | Owner's rule table (role 07) over process state and engine time only | One test per row |
| Data a branch needs from another feature | A step that fetches it; the branch reads the step's output | Never an ASK inside a rule [HAR-002.07] |
| Whether an entity may change (eligibility, limits, pricing, validity) | Provider's service and rules | Still needed when the feature is called without the process |
| What a provider error means | Provider's step handler maps it with the H-31 table | One class per outcome |
| What to do about a failure class | Policy profile + overrides | Completeness matrix |
| Anything too uncertain to automate | Manual item (Orchestration O-54) | The process never guesses [HAR-002.08] |

A rule table that grows past what process state can answer is a signal that a provider is missing a step, not that the process should read more.

## Part III: One Error Vocabulary

Every boundary in the set uses one kernel `PortError` with nine kinds, and one table maps each kind to its orchestration failure class, its HTTP and gRPC status and its retry behaviour.

### III.1 Kernel PortError (H-30, MUST, non-waivable)

**Before.** Three vocabularies:

| Contract | Section | Kinds it lists |
| --- | --- | --- |
| Structure | X.1 PortError | `not_found`, `conflict`, `unavailable`, `rejected`, `internal` (5) |
| Integration | IV.3 | `unavailable`, `throttled`, `rejected` (means a vendor 4xx validation error), `credential_failure`, `unknown` (5) |
| Orchestration | 7.2 | `rejected` (means a business refusal), `invalid`, `conflict`, `transient`, `throttled`, `unknown`, `credential`, `deadline`, `lost`, `cancelled`, `notFound` (11) |

Three lists disagree: `rejected` means two different things, and the same idea has two names (`credential_failure` and `credential`, `not_found` and `notFound`).

The same word `rejected` meant a validation error in Integration and a business refusal in Orchestration. A vendor 400 mapped by I-42 to `rejected` resolved to `compensate(process)` and ended the instance as a business rejection.

**After (replaces Structure X.1 `PortError`, Integration IV.3 vendor mapping, Orchestration 7.2 "Domain errors mapped" column).**

| Field | Type | Rule |
| --- | --- | --- |
| `kind` | One of `not_found`, `conflict`, `unavailable`, `throttled`, `unknown`, `credential`, `invalid`, `rejected`, `internal` | Required; these nine are the only kinds |
| `cause` | Opaque | Never sent across a boundary [HAR-002.09] |
| `retryable` | Boolean | Derived from `kind` (III.2), never set by hand [HAR-002.10] |
| `retryAfter` | Duration, optional | Only for `throttled` |
| `reason` | Stable reason code, optional | Only for `rejected` and `invalid` |

This is a breaking kernel change (Structure K-01) and ships in Structure 4.0.0 with the adoption plan of Part XII.

### III.2 The one mapping table (H-31, MUST, non-waivable)

| PortError kind | Meaning | Typical sources | Orchestration class | HTTP | gRPC | Adapter retry | Engine action (default) |
| --- | --- | --- | --- | --- | --- | --- | --- |
| `not_found` | A resource the operation needs does not exist | 404 from a provider or vendor; missing row | `notFound` | 404 | NOT\_FOUND | never | `escalate` [HAR-002.11] |
| `conflict` | Concurrent change; a fresh read may succeed | 409; version mismatch | `conflict` | 409; 412 for a stale `If-Match` (API 0.3) | ABORTED | never (service decides) | `retry`, then `escalate` [HAR-002.12] |
| `unavailable` | Dependency down or failing | connect refused, DNS, 5xx, circuit open | `transient` | 503 | UNAVAILABLE | yes, within budget (H-40) | `retry` after adapter exhausted, then `pause` |
| `throttled` | Rate or quota limit | 429, vendor quota error | `throttled` | 503 when a dependency limits us; 429 when we limit the caller | RESOURCE\_EXHAUSTED | wait `retryAfter`, never trips breaker | `waitAndRetry`, then `escalate` [HAR-002.13] |
| `unknown` | Sent, outcome unknown | timeout after send, connection reset after write | `unknown` | 202 + operation (API Part IV) | DEADLINE\_EXCEEDED | reads only; writes go to lookup | `resolve` (lookup, same key) |
| `credential` | Our identity toward the dependency failed | 401 or 403 from a vendor; expired token | `credential` | 503 | UNAVAILABLE | never | `pause` + page integration owner [HAR-002.14] |
| `invalid` | Our input was wrong: a bug or contract mismatch | vendor 400 or 422 validation; schema failure; unknown enum we sent; idempotency key reused with different parameters | `invalid` | 400 (our caller's input; 422 IDEMPOTENCY\_KEY\_REUSED for a reused key, and 422 RULE\_VIOLATED when a vendor refuses a value the caller supplied, API III-A.6) or 500 (our bug) | INVALID\_ARGUMENT or INTERNAL | never | `fail` + alert process owner [HAR-002.15] |
| `rejected` | A business rule refused; final and valid | provider rule denial; vendor business decline (card declined) | `rejected` | 422 | FAILED\_PRECONDITION | never | `compensate(process)`, outcome `rejected` [HAR-002.16] |
| `internal` | Unexpected failure in our code | uncaught failure of any kind | `invalid` | 500 | INTERNAL | never | `fail` + alert [HAR-002.17] |

The engine raises three classes no provider returns: `deadline`, `lost`, `cancelled` (Orchestration 7.2).

### III.3 Rules for using the table (H-32, MUST)

- **Adapters** map every vendor status, error code and enum to one `PortError` kind in the ACL. An unknown vendor status maps to `unknown`, is counted, and is queued for reconciliation (Integration I-42 unchanged in intent).
- **A vendor business decline is `rejected`; a vendor validation error is `invalid`.** The adapter decides which by the vendor's documented error type, listed in the adapter's mapping table (I-112).
- **Services** convert `PortError` and rule denials into domain errors declared in `contracts/<feature>.types`, each tagged with exactly one kind from the table (Structure E-01 service boundary). BL-04 is satisfied by this tag.
- **Handlers** (REST, gRPC, events, webhooks, steps) map the tagged kind with the table: REST and gRPC to Problem Details and status codes; step handlers to the orchestration class. No handler invents a mapping.
- Structure VIII.1 status-mapping line, Integration IV.3 bullets, and the Orchestration 7.2 "Domain errors mapped" column are replaced by a reference to III.2.
- The "canonical domain errors of the Feature Files guide" (Orchestration 7.2) are the kinds of III.2.

### III.4 Changing the vocabulary (H-33, MUST)

- Adding a kind is a MAJOR change to the kernel and to every step contract that declares classes (Orchestration O-24).
- Changing which kind an existing error maps to is a breaking behaviour change (Integration II.6) and ships as a new step contract major version or behind a flag with shadow comparison.
- A step contract declares the subset of classes it can return; returning an undeclared class yields `invalid` and alerts the provider owner (Orchestration `ensureClassDeclared`).

## Part IV: Retry Ownership

Immediate retries belong to the adapter nearest the dependency; the engine re-dispatches a step only for the classes listed here and only after the adapter has finished; both spend one budget per provider.

### IV.1 Who retries what (H-40, MUST, non-waivable)

**Before.** Structure R-01 and Integration I-14: retries in exactly one layer, the adapter. Orchestration O-63: the engine retries steps by `step.retry.*` and compensations by `compensation.retry.*`. A step whose provider adapter retries 3 times, re-dispatched 3 times by the engine, produced up to 9 calls to one dependency.

**After (replaces the last retry bullet of Structure R-01, Integration I-14, and adds to Orchestration O-63).**

| Layer | May retry | Classes | Key | Limit |
| --- | --- | --- | --- | --- |
| Adapter (feature `infrastructure/adapters/`, or `src/infra/clients/<package>/` remote adapter) | Yes: the only immediate retries | `unavailable`, `throttled` (after `retryAfter`), timeouts on idempotent reads | Same key every attempt | `retry.max_attempts` <= `retry.max_attempts_cap`, inside the call's deadline |
| Engine (orchestration) | Yes: durable re-dispatch of a step | `lost`; `conflict`; `unknown` after lookup says "not happened"; `throttled` after `retryAfter` (`waitAndRetry`); `transient` only when the adapter reported `attemptsExhausted` | Same step key (H-81); new fencing token on `lost` | `step.retry.max_attempts` <= cap; `step.min_remaining` |
| Engine compensation runner | Yes | Same rules, on the compensation key | `<step key>:compensate` | `compensation.retry.max_attempts` <= cap |
| Service, handler, step handler, bridge, generated client, process definition, routing rule, middleware | Never | — | — | — [HAR-002.18] |

Re-running a local transaction is not a dependency retry and stays allowed: after `VersionConflict` (Core Domain DM-46) and after a serialization failure or deadlock (API III-A.5).

- The adapter returns `unavailable` with `attemptsExhausted: true` when it stops. The step handler passes the flag in the step outcome. Without the flag the engine treats `transient` as already retried and goes to the policy's `then` action.
- Each dispatch's deadline covers all adapter attempts; the step deadline over all engine dispatches is G.19. Formula per dispatch, checked by `checkCriticalPath`:

```latex
\text{dispatch.deadline} \geq \text{retry.max\_attempts} \times \text{timeout.request} + \sum \text{backoff}
```

- [HAR-002.19] Maximum calls to one dependency for one step, at worst: adapter attempts × engine attempts. Both are declared; CI computes the product and fails when it exceeds `retry.amplification_cap` (a policy parameter with a source). For a step with a compensation the bound is adapter attempts × (engine attempts + compensation attempts). An engine re-dispatch's first call is a retry against the shared budget of H-41, never a fresh first call (G.31).

### IV.2 One budget per provider (H-41, MUST)

- `retry.budget_ratio.<dependency>` (adapter) and `step.retry.budget_ratio.<provider>` (engine) are one parameter: `retry.budget_ratio.<provider>`. Both layers acquire from the same budget.
- When the budget is spent, the adapter fails fast with `unavailable` and `attemptsExhausted`; the engine applies `pause` to affected instances (Orchestration OC-56).
- [HAR-002.20] Throttling never counts as a health failure and never opens a circuit breaker (Integration I-44).

### IV.3 Deadlines across the two layers (H-42, MUST)

Each level sits inside the one above it.

| Level | Deadline | Value | Where it is set or enforced |
| --- | --- | --- | --- |
| 1. Process | `process.deadline` | As declared | Process definition |
| 2. Step | `step.deadline.<step>` | The smaller of the declared value and the process remainder | Engine: `deadlineFor` |
| 3. Task | `task.deadline` | Carried to the step handler | M-04 step 3 |
| 4. Service operation | Inherits the task deadline | Same as the task | Service |
| 5. Adapter call | Timeout no longer than the remaining task deadline | Remaining task deadline | Structure R-02, Integration I-04 |
| 6. Attempt n | No attempt starts when the remaining time is below the dependency p50 | Remaining time | Adapter |

- For a request path (no process), Integration IX.5 budgets apply unchanged.
- For a step, the step deadline plays the role of `route.deadline`; `budget.vendor` lives inside it.
- [HAR-002.21] Compensation is never refused for lack of process time (Orchestration 7.6.2), but every compensation attempt still has its own `step.deadline`.

## Part V: Events, Outbox and Process Outcomes

[HAR-002.22] Every event in the set is written by the feature that owns it, inside that feature's own transaction; the engine never writes an outbox, and every process outcome is published by an outcome step run by the owner feature.

### V.1 The engine never writes an outbox (H-50, MUST, non-waivable)

[HAR-002.23] **Before.** Orchestration `complete` and `finishCompensation` called `emitTerminalEvent(instance, outcome) ══► outbox`. The engine's history store and the owner feature's schema are two stores, so the terminal state and its event could disagree after a crash (a dual write, forbidden by Structure G-09 and D-03). Structure D-01 also forbids business events in the `platform` schema.

**After.**

- Every process whose contract declares `events_emitted` has a reserved **outcome step**: `<owner>.record-outcome@v<n>`, provided by the owner feature.
- The engine dispatches it once per terminal outcome (completed, rejected, compensated, failed, cancelled), and for every stage that the process contract declares visible.
- The owner's step handler runs it like any step: one `UnitOfWork` that saves the outcome record in the owner's schema and appends the event to the owner's outbox.
- Its key is `<instance key>:outcome:<outcome>` or `<instance key>:stage:<stage>` (H-81), so redelivery writes once.

`engine.complete(instance, outcome)` runs these steps in order:

1. [HAR-002.24] The state becomes `completing(outcome)`. This is recorded in history and is not yet terminal. Once entered, the outcome never changes; a later cancel or signal is recorded and ignored.
2. The engine dispatches `<owner>.record-outcome` with key `…:outcome:<outcome>`. The owner's step handler calls the owner service, which in one unit of work saves `process_outcome` and appends `<owner>.<process>.<outcome>.v<n>` to the outbox.
3. If that step succeeds, the state becomes `<outcome>` (terminal). The engine releases all holds, notifies the parent, and schedules retention.
4. If that step fails, the engine retries by policy (`transient`, `lost`), then raises a manual item. The state stays `completing`.

- `completing` is a new instance state. An instance in `completing` holds no locks and runs no forward steps; the console shows it; the stuck detector covers it.
- Compensations run before the outcome step; `ensureAllCompensationsConfirmed` (Orchestration O-68) is checked before `completing(compensated)` is entered.

### V.2 Event names and ownership (H-51, MUST)

- Process outcome events follow Structure X-07 naming with the process as the entity: `<owner>.<process>.<outcome-past-tense>.v<n>` (`completed`, `rejected`, `compensated`, `failed`, `cancelled`, or `<stage>-reached`).
- Their schemas live in `contracts/asyncapi/<owner>/v<n>/` and in the owner's `context.yml` `events.produces`, like every other event.
- [HAR-002.25] Providers emit their own facts from their own steps (`<provider>.<entity>.<verb_past>.v<n>`) in the step's transaction. A process never emits a provider's event.

### V.3 Event visibility (H-52, MUST)

[HAR-002.26] **Before.** Structure had one kind of event, consumable by any feature in the package. Integration I-35 required other packages to consume only integration events: stable, versioned, minimal.

**After.** Every produced event declares its visibility in `context.yml`:

```yaml
events:
  produces:
    - type: <feature>.<entity>.<verb_past>.v1
      visibility: internal          # internal | integration
      schema: contracts/asyncapi/<feature>/v1/<entity>.<verb_past>.json
      retention: <duration>
```

| Visibility | Consumers | Compatibility mode | Change rules |
| --- | --- | --- | --- |
| `internal` | Features of the same package only | At least backward; full transitive when retained or replayed | Structure X-07 |
| `integration` | Any package, through its own consumer group | Full transitive | Structure X-07 + Integration Part X; consumer contracts (I-32) |

- A consumer in another package subscribing to an `internal` event fails the broker ACL generated from the registry (Integration I-182).
- Process outcome events are `integration` when the process contract has callers outside the package; otherwise `internal`.

### V.4 Inboxes (H-53, MUST)

There are three inbox tables with three purposes. They are not interchangeable.

| Table | Owner | Holds | Key | Written by |
| --- | --- | --- | --- | --- |
| `<feature>.processed_events` | consuming feature | IDs of broker events applied | `event_id` | Event ingress chain M-02 step 6, in the handler's transaction |
| `<feature>.webhook_inbox` | feature owning the inbound integration | Raw verified webhook payloads waiting for processing | `(tenant, vendor, vendor_event_id)` | Webhook chain M-03 step 7 |
| `<feature>.step_results` | provider feature | Result of the first completed attempt of each step key | step key (H-81) | Step chain M-04 step 7, in the step's transaction |

- `step_results` gives Orchestration O-64 its storage: a repeated key returns the stored result without repeating the effect.
- Retention of each table exceeds its longest redelivery window (Structure D-04): broker redelivery plus DLQ replay for `processed_events`; vendor retry window for `webhook_inbox`; `process.retention` of every process using the step for `step_results`.

### V.5 Ordering and versions across engine and broker (H-54, MUST)

- [HAR-002.27] An instance never orders work by event arrival. It orders by its graph; data from events reaches it only as a signal or a step output.
- [HAR-002.28] A step that reads an entity another step changed reads it from its provider, never from an event payload or projection, when the process cannot tolerate staleness; it may read a projection only when the process contract declares that step's `max_staleness`.
- [HAR-002.29] Aggregate versions (Structure D-05) travel in step outputs when a later step or a consumer must discard stale data.

