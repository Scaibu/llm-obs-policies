## Part VIII: The Check Catalog

[ORC-008.01] These are the situations a large process must handle. Each has an ID, how it is detected, and the default handling. Most resolve through the failure classes and policies of Part VII; the rest are checks the engine or the validator performs. Process owners do not write code for these; they declare policies, and CI proves every row is covered for every process (O-71).

### 8.1 Admission and start

| ID | Check | Detect | Handle | Rules | Integration Contract |
| --- | --- | --- | --- | --- | --- |
| OC-01 | Duplicate start | an instance with the same business key is running or recently completed. | return the existing instance (join), or reject, as the process contract declares. | O-21 | none |
| OC-02 | Invalid start input | input fails the process contract schema. | reject before any instance is created. | O-21 | none |
| OC-03 | Tenant suspended or offboarding | tenant status from the tenant directory. | reject, or queue until reactivation, as declared (Integration Contract I-179). | O-83 | I-179 |
| OC-04 | Process disabled | the process kill switch is off. | reject new starts; running instances follow the declared kill behaviour (pause or continue). | O-26 | none |
| OC-05 | Retired definition version requested | the start names a version with status `retired`. | reject with the current version named. | O-90, O-95 | none |
| OC-06 | Required provider unavailable at start | a step contract used by the definition is not active in the registry. | reject the start; never start an instance that cannot finish. | O-26 | none |
| OC-07 | Start rate exceeded | `process.start_rate` for the tenant. | reject with retry-after, or queue in the priority lane. | O-04 | none |
| OC-08 | Start precondition false | the definition's start rule over input. | reject with the rule's reason code. | O-51 | none |

### 8.2 Ordering and graph

| ID | Check | Detect | Handle | Rules | Integration Contract |
| --- | --- | --- | --- | --- | --- |
| OC-09 | Hard dependency not satisfied | a predecessor ended other than `succeeded`. | the dependent never runs; the predecessor's policy decides the instance's fate. | O-30 | none |
| OC-10 | Soft dependency reached | predecessor in any terminal state. | dependent becomes ready. | O-30 | none |
| OC-11 | Condition false | `when` rule evaluates false. | step marked `not-applicable`; dependents follow O-30. | O-30, O-51 | none |
| OC-12 | Lock held by another instance | lease on the resource key is active. | wait in key order; never steal the lock. | O-34 | I-150 |
| OC-13 | Per-key serialization busy | another instance holds the `serializeBy` key. | wait in start order. | O-30, O-34 | I-150 |
| OC-14 | Quorum became impossible | remaining branches cannot reach n. | join fails at once; cancel the remaining branches. | O-31 | none |
| OC-15 | Cross-process prerequisite not completed | `requiresCompleted` instance still running or failed. | wait at the gate until completed; on its failure apply `onPrerequisiteFailed`. | O-30 | none |
| OC-16 | Starvation | ready work waiting longer than `priority.aging_interval` multiples. | priority ages upward; alert if waiting continues. | O-33 | none |

### 8.3 Step dispatch

| ID | Check | Detect | Handle | Rules | Integration Contract |
| --- | --- | --- | --- | --- | --- |
| OC-17 | Not enough time left | remaining process deadline below `step.min_remaining`. | do not start the step; apply the `deadline` policy. | O-70 | I-151 |
| OC-18 | Concurrency limit reached | any limit in O-42. | wait in queue. | O-42 | I-157 |
| OC-19 | Provider circuit open | provider's breaker state. | wait until half-open, counted as `transient` without spending retry attempts. | O-63 | none |
| OC-20 | Provider rate limit | provider returns `throttled`. | `waitAndRetry`. | O-63 | none |
| OC-21 | No worker capacity for the queue | queue backlog age rising. | wait; alert on backlog age; autoscale workers (Infrastructure guide, I2). | O-33 | I-157 |
| OC-22 | Step contract version mismatch | the provider no longer serves the pinned major version. | never dispatch to a different major version; `pause` and alert both owners. | O-90, O-96 | none |
| OC-23 | Stale fencing token | lease epoch lower than current. | provider rejects; outcome `lost`; rescheduled with a new token. | O-34 | I-150 |
| OC-24 | Step input too large | input exceeds `engine.max_payload_bytes`. | rejected at validation where static; at runtime `invalid` (pass a reference instead, O-81). | O-81 | none |

### 8.4 Step outcomes

| ID | Check | Detect | Handle | Rules | Integration Contract |
| --- | --- | --- | --- | --- | --- |
| OC-25 | Success | Reported outcome or event; no separate detection | Record output in the step's namespace; validate output against the contract (OC-34). | O-44 | none |
| OC-26 | Business rejection | Reported outcome or event; no separate detection | Class `rejected`; policy decides (default compensate and end as `rejected`). | O-61, O-63 | none |
| OC-27 | Invalid input sent by the process | Reported outcome or event; no separate detection | Class `invalid`; fail and alert the process owner. | O-61 | none |
| OC-28 | Conflict | Reported outcome or event; no separate detection | Class `conflict`; retry with the same key. | O-63 | none |
| OC-29 | Provider dependency down | Reported outcome or event; no separate detection | Class `transient`; retry within budget, then pause. | O-63 | none |
| OC-30 | Timeout after sending | Reported outcome or event; no separate detection | Class `unknown`; `resolve` through the lookup step. | O-63, O-64 | I-43 |
| OC-31 | Throttled | Reported outcome or event; no separate detection | Class `throttled`; `waitAndRetry`. | O-63 | none |
| OC-32 | Credential failure | Reported outcome or event; no separate detection | Class `credential`; pause the instance and page the integration owner. | O-63 | none |
| OC-33 | Partial success in a batch step | Reported outcome or event; no separate detection | Per-item results recorded; failed items handled by `onItemFailure`; succeeded items never repeated. | O-41 | none |
| OC-34 | Output does not match the contract | schema validation of the output. | `invalid`; alert the provider owner; never let malformed output into state. | O-25 | none |
| OC-35 | Output violates a declared postcondition | postcondition rule on the step node. | `escalate`. | O-54 | none |
| OC-36 | Late outcome for a superseded attempt | attempt number or fencing token older than current. | ignore and record; never overwrite a newer result. | O-34, O-64 | none |

### 8.5 Long-running work and callbacks

| ID | Check | Detect | Handle | Rules | Integration Contract |
| --- | --- | --- | --- | --- | --- |
| OC-37 | Callback never arrives | polling fallback at `polling.interval.{step}` and `gate.timeout.{gate}`. | the polling result completes the step; at timeout apply `onTimeout`. | O-32 | I-45 |
| OC-38 | Callback arrives before the step is recorded as started | no matching attempt yet. | store in the instance inbox; apply when the attempt is recorded. | O-22, O-32 | none |
| OC-39 | Duplicate callback | callback id already applied. | ignore. | O-22 | none |
| OC-40 | Callback after cancellation | instance or branch cancelled. | record; if it reports an effect, run that step's compensation. | O-67 | none |
| OC-41 | Reversal after completion (refund, revoked certificate, deleted resource). | reconciliation or reversal event. | start the declared reversal process; the original instance stays completed with a link. | O-52 | none |
| OC-42 | Heartbeats stop on a long-running step | no heartbeat within `step.heartbeat_interval` multiples. | class `lost`; reschedule with a new fencing token. | O-20, O-34 | none |
| OC-43 | Human decision overdue | `manual.response_deadline` or approval `gate.timeout`. | escalate to the next owner level, or apply `onTimeout`. | O-54 | none |
| OC-44 | Signal invalid, unknown or for a finished instance | signal contract validation and instance state. | reject with a reason, recorded. | O-22 | none |

### 8.6 Compensation

| ID | Check | Detect | Handle | Rules | Integration Contract |
| --- | --- | --- | --- | --- | --- |
| OC-45 | Effect before the pivot without compensation | static validation. | CI fails (O-66). | O-66 | none |
| OC-46 | Compensation fails transiently | Reported outcome or event; no separate detection | retry with `compensation.retry.*`. | O-68 | none |
| OC-47 | Compensation fails permanently | Reported outcome or event; no separate detection | manual item; S1 for money, access and provisioning; instance `failed`. | O-68 | I-152 |
| OC-48 | Compensating a step with unknown outcome | Reported outcome or event; no separate detection | `resolve` first; compensate only if the effect happened. | O-67 | none |
| OC-49 | Compensation needed after the pivot | failure in a forward-only step. | never compensate across the pivot; retry, alternate or escalate. | O-66 | none |
| OC-50 | Partial compensation | some compensations succeeded, some did not. | record which; manual item lists exactly what remains. | O-68 | none |
| OC-51 | Concurrent compensations touching the same resource | shared lock key. | compensations acquire the same locks as forward steps, in key order. | O-34, O-67 | none |
| OC-52 | Operator fixed the problem manually during compensation | manual item resolved with outcome "already handled". | record and skip that compensation; never repeat a manual fix. | O-54 | none |

### 8.7 Process level

| ID | Check | Detect | Handle | Rules | Integration Contract |
| --- | --- | --- | --- | --- | --- |
| OC-53 | Process deadline passed | Reported outcome or event; no separate detection | `deadline` class on the instance (O-70). | O-70 | I-151 |
| OC-54 | No progress for the stuck threshold | Reported outcome or event; no separate detection | stuck alert with current position. | O-70 | none |
| OC-55 | Total attempts exhausted | Reported outcome or event; no separate detection | park (O-70). | O-70 | I-153 |
| OC-56 | Retry budget exhausted for a provider | provider-wide budget. | stop retrying; `pause` affected instances; alert. | O-63 | none |
| OC-57 | History close to the engine limit | event count against `engine.max_history_events`. | continue as new before the limit (O-53). | O-53 | none |
| OC-58 | Cancellation requested while a step is running | Reported outcome or event; no separate detection | cancellation sent to the step; its outcome is still recorded; compensation follows. | O-69 | none |
| OC-59 | Sub-process failed | Reported outcome or event; no separate detection | the parent receives the child's outcome as a step outcome and applies its policy. | O-52 | none |
| OC-60 | Parent cancelled with children running | Reported outcome or event; no separate detection | children are cancelled; their compensations run before the parent's. | O-52, O-69 | none |

### 8.8 Engine and infrastructure

| ID | Check | Detect | Handle | Rules | Integration Contract |
| --- | --- | --- | --- | --- | --- |
| OC-61 | Worker crashes mid-step | Reported outcome or event; no separate detection | class `lost`; the step is redelivered with the same idempotency key. | O-64 | I-43 |
| OC-62 | Engine state store unavailable | Reported outcome or event; no separate detection | no new decisions are made; nothing is lost; starts are rejected with retry-after; alert. | O-98 | none |
| OC-63 | Step executed twice after failover | Reported outcome or event; no separate detection | absorbed by the idempotency key and fencing token. | O-34, O-64 | I-43 |
| OC-64 | Clock skew between hosts | Reported outcome or event; no separate detection | timers use engine time only (O-45). | O-45 | none |
| OC-65 | Deploy changes decision logic for running instances | replay test and engine nondeterminism detection. | CI blocks; at runtime the instance is paused, never corrupted (O-91). | O-91 | none |
| OC-66 | Region failover | Reported outcome or event; no separate detection | instances resume from replicated history; post-failover reconciliation for steps with external effects before resuming (Integration Contract I-175). | O-90 | I-175 |
| OC-67 | Queue backlog growing | Reported outcome or event; no separate detection | backpressure on starts for that priority class; alert on backlog age. | O-33 | none |
| OC-68 | Poison instance (fails the same way on every resume). | Reported outcome or event; no separate detection | park after `process.max_attempts_total`; others continue. | O-70 | I-153 |

### 8.9 Data and contracts

| ID | Check | Detect | Handle | Rules | Integration Contract |
| --- | --- | --- | --- | --- | --- |
| OC-69 | State schema version older than current | Reported outcome or event; no separate detection | upcast on load (O-23). | O-23 | none |
| OC-70 | Unknown enum value in step output | Reported outcome or event; no separate detection | mapped to `unknown` by the provider's ACL; policy decides; never crashes the instance. | O-61 | none |
| OC-71 | Personal or secret data in state | data-class check on state schema and outputs. | CI fails; at runtime the field is rejected (O-82). | O-82 | none |
| OC-72 | Tenant mismatch | step output or signal tenant differs from instance tenant. | `invalid`; security alert. | O-83 | I-158 |
| OC-73 | Deprecated step contract in use | registry status. | warning in CI with the sunset date; blocking after the sunset date. | O-24 | none |
| OC-74 | Idempotency key collision across tenants or processes | key template check. | CI fails; keys always include process, instance and tenant (O-64). | O-64 | I-158 |

### 8.10 Coverage (O-71, MUST)

- Every process has a generated coverage report: for each check above, how it is handled for that process (engine-level, validator-level, or by which policy).
- A check that cannot happen for a process (for example OC-38 for a process without callbacks) is marked not applicable by the validator, with the reason.
- Failure-injection tests (Part XV.1) exercise every check marked as applicable.

---

## Part IX: Reusability

With fifty features and dozens of processes, the same shapes recur: approve then act, provision with rollback, notify after any outcome, fan out with a quorum. Reuse is achieved through four kinds of building block, and through composition only.

### 9.1 The step library (O-75, MUST)

- Step contracts are the primary unit of reuse. A capability used by several processes is one step contract, provided once.
- The catalog lists every step with its providers, versions, failure classes, compensation and the processes using it.
- [ORC-008.02] A process needing a capability that almost matches an existing step asks the provider to extend the contract (expand, Part III.5). Creating a near-duplicate step is forbidden.

### 9.2 Fragments (O-76, MUST)

A fragment is a parameterized piece of a graph that expands into step nodes at validation time.

- **Generic fragments** carry no business meaning (approval gate with escalation, timed wait with reminder, fan-out with quorum, poll until condition). They live in the kernel (`src/shared/kernel/orchestration/fragments/`) and are owned by the platform.
- **Business fragments** carry a feature's meaning (reserve and release quota, create and bind access). They live in the providing feature and are published as contracts (Harmonization H-73), so the feature that owns the capability owns the fragment that uses it.
- Fragments are versioned. A process pins a fragment version; upgrading is a definition change (Part XI).
- Fragments declare their own policy defaults, which processes may override per step.

```text
fragment {provider}.{fragment}@v{n}
├── params           typed parameters (step ids prefix, timeouts as parameter keys, priorities)
├── expand(params) → StepNode[]
├── entry · exit     the nodes other steps depend on and are depended on by
├── policies         defaults for its steps
├── compensation     declared for every effect inside it
└── tests            expansion test + conformance against its step contracts
```

### 9.3 Policy profiles (O-77, MUST)

- Named, versioned sets of failure policies (for example `provisioning-standard`, `payments-strict`, `notifications-best-effort`), maintained by the platform and reviewed by the owners of each domain that uses them.
- [ORC-008.03] A process chooses one profile and overrides only what differs. Copying a profile's contents into a definition is forbidden; override the specific cells instead.
- Changing a profile is a change to every process using it: CI runs the policy completeness check and replay tests for all of them.

### 9.4 Process templates (O-78, MAY)

When several processes share the same skeleton and differ only in a few steps or parameters, a template MAY define the skeleton with typed parameters. Each concrete process is still its own definition, owner, registry entry and version.

### 9.5 Composition rules (O-79, MUST)

- [ORC-008.04] Reuse is by composition: step contracts, fragments, sub-processes, profiles. Inheritance between process definitions (a process "extending" another and overriding parts) is forbidden, because a change to the parent silently changes every child.
- [ORC-008.05] A fragment never reaches into the state of the process that uses it, except through its declared parameters and outputs.
- Choose a **fragment** when the steps belong in the parent's history and compensation scope; choose a **sub-process** when they need their own owner, version, history limit or independent retry.

---

## Part X: Data Between Steps

- **O-80, explicit mapping.** A step's input is built only by its declared `input` mapping from process input, earlier outputs and engine values. A step never reads the whole state.
- **O-81, references over payloads.** State and step inputs hold identifiers and small values. Anything that could approach `engine.max_payload_bytes` is stored in object storage by the step that produced it, and passed as a reference with access control and retention matching the process (Integration Contract I-180).
- **O-82, data classes.** Personal data appears in state only when a later step needs it, is minimized to the needed fields, and is encrypted where the engine stores history. Secrets never appear in state, inputs, outputs, signals or history.
- **O-83, tenancy.** The tenant is part of the instance identity, every step input, every key and every signal. A step output or signal for another tenant is rejected (OC-72).
- **O-84, retention.** Histories are kept for `process.retention`, then deleted or archived with personal data removed. Deletion requests for a subject reach process histories through the same erasure flow as other copies (Integration Contract I-75).

---

## Part XI: Versioning and Changing Running Processes

Processes live for minutes, days or months. Code is deployed several times a day. The two only coexist safely if running instances keep the definition they started with, and every change is proven against real histories before it ships.

### 11.1 Version pinning (O-90, MUST)

- An instance is pinned at start to one definition version, one version of each fragment it uses, one policy profile version and one major version of each step contract.
- New instances start on the newest active version. Running instances finish on their pinned version unless explicitly migrated (11.4).
- Every deployed worker can serve every definition version that still has running instances. A version is removed from workers only when the engine reports zero running instances on it (O-95).

### 11.2 Deterministic replay (O-91, MUST)

- [ORC-008.06] Any change to decision logic (conditions, mappings, order, joins, policies) is a new definition version, never an edit of the running version.
- In engines whose definitions are code, changes inside a running version are allowed only behind the engine's versioning markers, so that old histories replay through the old branch and new instances take the new one.
- [ORC-008.07] The engine's nondeterminism detection is enabled. An instance that fails replay is paused and alerted, never allowed to continue on a mismatched path (OC-65).

### 11.3 Replay tests (O-92, MUST)

- A corpus of recorded histories (scrubbed of personal data and secrets) is kept for every active definition version, covering each terminal outcome and each applicable check of Part VIII.
- Every change to a definition, fragment, policy profile or routing rule replays the whole corpus in CI. Any divergence blocks the merge.

### 11.4 Migrating running instances (O-93, MUST)

Migrating in-flight instances to a new version is an exceptional operation, not a routine one.

- Allowed only at a safe point: between steps, with no step running and no lock held.
- Requires a migration plan: mapping of old state to new state, which old steps count as completed in the new graph, and what happens to instances that cannot be mapped.
- [ORC-008.08] A step already dispatched keeps its key and its recorded input; migration never changes either. A step whose input must change is compensated under its old key and dispatched again under `<step key>:m:<migration-id>` (Harmonization H-81).
- Tested by replaying the corpus to the safe point, migrating, and completing on the new version.
- Executed per tenant or per batch through an audited operator action, with the ability to stop.

### 11.5 Shadow and gradual rollout (O-94, MUST)

- A new definition version with behaviour changes first runs in shadow (Integration Contract I-22): its routing decisions are computed against live histories and compared with the old version's, without dispatching any steps. Mismatches are classified before promotion against declared `shadow.promotion_criteria`.
- Promotion goes through flags scoped by tenant, then a percentage of new instances, then all new instances (Integration Contract I-104).
- Rollback means new instances start on the previous version again. Instances already started on the new version keep running on it, so the new version stays deployable until they finish.

### 11.6 Retiring versions (O-95, MUST)

- A definition version is retired when the engine reports zero running instances on it and no retained history needs it for replay.
- A step contract major version is retired only when no running instance is pinned to a definition that uses it (O-24).
- A fragment or profile version is retired only when no active definition version pins it.

### 11.7 Step contract changes from the provider side (O-96, MUST)

- Providers change step contracts by expand and contract (Integration Contract Part X): new major version beside the old; processes migrate by releasing new definition versions; the old major version stays served until O-95 allows its removal.
- A provider deploy is blocked when any consumer expectation (O-25) fails against it.
- [ORC-008.09] A provider never changes the behaviour of an existing major version in a way that changes a failure class, side effect, idempotency or compensation; that is a new major version.

---

## Part XII: The Engine

### 12.1 Build or adopt (O-97, MUST)

Durable execution (persisted decisions, replay, timers that survive restarts, worker leasing, history) is hard to build correctly and easy to build almost correctly. Structure Contract G-00 applies: an established durable execution engine is adopted unless an architecture decision record documents why none fits. This contract is written against engine concepts, not one product; the registry records which engine is used and how each concept maps to it.

