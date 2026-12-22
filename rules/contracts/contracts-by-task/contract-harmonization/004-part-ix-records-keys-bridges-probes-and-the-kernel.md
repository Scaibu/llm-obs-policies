## Part IX: Records, Keys, Bridges, Probes and the Kernel

Each kind of progress has one record, every idempotent operation has one key template, bridges stay free of logic, probes check only what no request can live without, and the kernel stays types-only.

### IX.1 One record per kind of progress (H-80, MUST)

**Before.** Structure BL-02 kept workflow progress in `<feature>.operation_ledger`. Integration IV.4 kept vendor operation records (`requested → confirmed`, `pending_confirmation`) in an operations table. Orchestration O-44 made the engine history the only writer of process state.

**After.**

| Progress of | Recorded in | Written by | Holds |
| --- | --- | --- | --- |
| A process instance | Engine history (platform store) | Engine only | Pinned versions, decisions, step outcomes, signals, timers |
| One effectful call to a vendor or another package | `<feature>.operation_ledger` | The feature's service, in its `UnitOfWork`, before the call | Operation ID, idempotency key, parameters digest, state (`requested`, `pending_confirmation`, `confirmed`, `failed`, `reversed`), external reference |
| An in-feature workflow (role 09) | `<feature>.operation_ledger` rows with `workflow_run_id` | The feature's service | Step progress and idempotency key (BL-02 kept for in-feature workflows only) |
| A provided step's first result | `<feature>.step_results` | M-04 step 8 and the step's `UnitOfWork` | Step key, outcome class, output |

A step that calls a vendor writes both: an `operation_ledger` row (so the vendor lookup and reconciliation work as Integration requires) and a `step_results` row (so the engine's redelivery is absorbed).

### IX.2 One idempotency key template (H-81, MUST, non-waivable)

**Before.** Orchestration: `{process}:{instanceId}:{stepId}` "with tenant included". Integration: `{tenant}:{operation_id}:{step}`.

**After.**

| Scope | Template |
| --- | --- |
| Process step | `<tenant>:<process>:<instance-id>:<step-id>` |
| Fan-out item | `<step key>:i:<item-key>` |
| Loop iteration | `<step key>:n:<iteration>` |
| Compensation | `<step key>:compensate` |
| Re-dispatch after an instance migration (Orchestration O-93) | `<step key>:m:<migration-id>` |
| Lookup | the key of the step looked up |
| Outcome step | `<tenant>:<process>:<instance-id>:outcome:<outcome>` |
| Visible stage | `<tenant>:<process>:<instance-id>:stage:<stage>` |
| Request-path operation (no process) | `<tenant>:<feature>:<operation-id>` |
| Vendor call inside either | `<parent key>:v:<integration-id>:<call-ordinal>`, stored in `operation_ledger` before the call |
| HTTP `Idempotency-Key` (M-01 #10) | stored with principal and route, as Structure VI.1; the fingerprint includes `If-Match` (API IV) |

- Every part is an opaque identifier: no email, name or other personal data (Integration XV.1). No part contains `:`, and no ID equals a reserved segment (`i`, `n`, `v`, `m`, `outcome`, `stage`, `compensate`), so a key has exactly one reading (G.32).
- [HAR-004.01] The call ordinal is fixed by the code path, never by attempt count, so retries reuse the key.
- Keys are bound to a parameters digest; a reused key with different parameters is `invalid`, answered at the API as 422 IDEMPOTENCY\_KEY\_REUSED (Integration XV.1).
- When a vendor's key lifetime (`vendor.idempotency_key_lifetime`) is shorter than the time between attempts, the adapter looks up by external reference before any retry (I-43).

### IX.3 Bridges stay thin, including dual-run (H-82, MUST)

**Before.** Structure IV.3 and C.4: bridges translate and delegate; no rules, no retries, no IO beyond delegating. Integration II.5: the bridge owns the comparison, the switch flag, a fire-and-forget shadow call and the mismatch metric.

**After.**

- Comparison, shadow calls and the switch move into a generic resilience decorator, `src/infra/resilience/resilience.dual-run.[ext]`, configured from `integrations.yml` (`dual_run: { old, new, flag, compare_fields }`).
- The bridge delegates to whatever the composition root bound: the old provider, the new one, or the dual-run decorator wrapping both. It stays free of logic.
- [HAR-004.02] The decorator's shadow call has no side effects (Integration I-22), its own timeout, and never runs inside the caller's deadline budget.

### IX.4 Probes (H-83, MUST)

[HAR-004.03] **Before.** Structure C.3.6: api readiness requires "dependencies reachable". Integration I-170: vendors, partners and other packages never appear in a probe.

[HAR-004.04] **After.** Readiness per process role checks only dependencies declared `critical_for_readiness: true` in `.package-meta.yaml`. Allowed: the package's own database, the broker for worker roles, the engine for orchestration-worker, lock files. Never: vendors, partner APIs, other packages, optional dependencies, control dependencies that have a last-known-good fallback (I-172).

### IX.5 Kernel governance (H-84, MUST)

**Before.** Structure K-01: the kernel holds interfaces, pure types and generated event types only; a new type needs two real consumers. Orchestration added kernel orchestration types and generic fragments; Integration put conformance suites under `kernel/capabilities/<name>/conformance/` and named the file `<capability>.capability`.

**After.**

- `src/shared/kernel/orchestration/` holds types and interfaces only (Process, Stage, StepNode, Gate, Join, FailurePolicy, PolicyProfile, StepTask, StepOutcome, ProcessControl). These types are introduced by a contract of the set and are exempt from the two-consumer rule.
- Fragments are contracts (H-73); fragment code is infra. Neither lives in the kernel.
- Conformance suites live in `tests/kernel/capabilities/<capability>/conformance/`; they are test code, not kernel code.
- A capability file is named `<capability>.contract.[ext]` everywhere.

### IX.6 Audit (H-85, MUST)

**Before.** Structure M-01 #11 wrote access records to the `platform` schema or a local buffer, shipped asynchronously. Integration I-85 sent boundary audit records "through the outbox".

**After.**

| Audit record | Written by | Path to the retained sink |
| --- | --- | --- |
| Access (who called which route or step, outcome) | Middleware (M-01 #11, M-03 #10, M-04 #9) | `platform.access_audit` buffer → infra shipper lifecycle |
| State-changing boundary crossing (I-85) | The feature's service | The feature's outbox, event `<feature>.audit.<verb_past>.v<n>`, visibility `integration`, consumed by the audit sink |
| Operator actions on processes (O-112) | Engine | Engine history + `platform.access_audit` |

### IX.7 Vendor and package clients (H-86, MUST)

**Before.** Structure L-01: a feature may import from `src/infra/` only `infra/clients/*` generated SDK types. Integration XIII.2 placed hand-written vendor client construction and limiters in `src/infra/clients/<vendor>/`, used by feature adapters.

**After (replaces the feature row of Structure L-01).** A feature may import from `src/infra/`: generated client types in `clients/<package>/generated/`, and the client interface types exported by `clients/<vendor>/`. Instances always arrive by injection (G-05). Only that integration's owning feature may import `clients/<vendor>/` (Integration I-02); every other feature fails the import check.

## Part X: Runtime Interfaces Between Features and the Engine

Features talk to the engine only through one injected kernel interface, triggers and callbacks enter through infra, cross-package steps go through a remote step adapter, and an integration's kill switch or degradation mode reaches running processes in a declared way.

None of the three contracts covered these paths. Without them a feature that starts a process from its REST handler, or that completes a waiting step from a webhook, would have to import the engine client from `src/infra/`, which Structure L-01 forbids.

### X.1 ProcessControl (H-100, MUST)

Interface only, in `src/shared/kernel/orchestration/process-control.contract.[ext]`.

| Operation | Inputs | Returns |
| --- | --- | --- |
| `start` | `processId`, `businessKey`, `input`, `ctx` | An instance reference, or a `StartError` |
| `signal` | `instanceRef` or `stepKey`, `signalName`, `payload`, `ctx` | Accepted, or a `SignalError` |
| `query` | `instanceRef`, `queryName`, `ctx` | A view, or a `QueryError` |

[HAR-004.05] Implemented by `src/infra/orchestration/orchestration.engine-client.[ext]`. Injected into features through their module (role 15), never imported.

- A feature may call `start` only for processes it owns (`context.yml` `processes.owns`), and `query` only for its own processes' public queries. CI check XC-06.
- A provider may call `signal` with a step key it received in a task, to complete an asynchronous step (X.4). It may not signal anything else.
- Every call carries the caller's deadline, tenant and principal; Orchestration 12.2.1 checks (enabled, tenant, input, precondition, admission, version, providers) run inside `start` unchanged.
- `ProcessControl` calls are not ASK hops and not STEPs: they talk to infra.

### X.2 Triggers (H-101, MUST)

| Trigger | Entry | Deduplication | Owner |
| --- | --- | --- | --- |
| Command from a user | Owner's REST or gRPC handler (M-01) → owner service → `ProcessControl.start` | Business key (OC-01) | Owner feature |
| Event | `orchestration.triggers` lifecycle consumes the event with its own consumer group, inbox in `platform.trigger_inbox` | `event_id` then business key | Platform, declared in the process registry `trigger:` |
| Schedule | `orchestration.triggers` schedule, zoned and jittered (I-159, I-160), lease-held | Business key with the scheduled time | Platform |
| Parent process | Engine `startChild` | Child business key from parent key and step ID | Engine |

[HAR-004.06] An event trigger never runs feature code to decide whether to start; the start rule (Orchestration OC-08) does.

### X.3 Cross-package steps (H-102, MUST)

[HAR-004.07] **The gap.** Orchestration has one engine per package. Structure C.8 and L-05 require that extracting a feature into another package changes only `src/app/`, `src/infra/clients/` and `deploy/`. A process whose provider moved to another package must keep working without a definition change.

**After.**

| Step | What happens | Where |
| --- | --- | --- |
| 1 | The process definition uses `inventory.reserve@v1`. It does not change. | Process definition |
| 2 | The binding maps `inventory.reserve@v1` to local or to remote(`<package>`). | `src/app/step-bindings` |
| 3a | Local: the engine calls the feature's step handler. | `features/inventory/api/steps/v1/inventory.steps.handler` |
| 3b | Remote: the engine calls the remote step adapter. Timeouts, retries and breaker live here only (H-40). | `src/infra/clients/<package>/<package>.remote-steps.adapter` |
| 4 | Remote only: `<package>` serves `contracts/steps/inventory/v1` over its M-04-equivalent ingress, as a Class 2 integration (Integration Part III). | `<package>` |

- The remote step adapter is registered with the engine workers exactly like a local step handler.
- The serving package exposes the step contract as a published Class 2 contract, with consumer expectations (H-72) replayed in its CI.
- On-behalf-of claims (H-110) cross the package boundary narrowed in audience to the serving package (Integration I-81).

### X.4 Asynchronous completion and callbacks (H-103, MUST)

A step whose provider completes later (a vendor callback, a human elsewhere, a long job) declares `completion: asynchronous`.

1. The engine sends a task to the provider step handler. The handler calls the service, then the adapter, then the vendor. The vendor accepts and returns an external reference.
2. The step returns `succeeded(accepted, externalRef)`. The engine opens a condition gate on the step key, with timeout `step.deadline` (Orchestration O-32).
3. Two paths can close the gate:
   - Callback path: the vendor webhook passes M-03 and lands in `webhook_inbox`. The inbox lifecycle calls the service, which fetches before it processes (I-53) and then calls `ProcessControl.signal(stepKey, completed or failed)`.
   - Polling path: the engine dispatches the step's lookup at `polling.interval.<step>`.
4. The first accepted result closes the gate. The other is ignored (I-45, OC-39).

- The callback carries no process data to the engine beyond the step key, the outcome class and the declared output fields.
- The provider maps the completion to the H-31 table; a vendor reversal after completion starts the declared reversal process (OC-41).

### X.5 Kill switches, degradation and maintenance (H-104, MUST)

Integration I-06, I-15 and I-187 govern one integration; Orchestration O-26 and O-63 govern processes. Their interplay on a step:

| Integration state on the step's path (`integrations_used`) | Step returns | Engine does |
| --- | --- | --- |
| Kill switch off, mode fail-closed | `unavailable` with `attemptsExhausted`, reason `disabled` | Resolves to `pause` regardless of profile; no retries spent; resumes when the switch returns |
| Mode fail-open | Allowed only when `side_effect: none`; output marked `degraded: true`, a field the contract declares | Continues; routing rules may read `degraded` |
| Mode serve-stale | Allowed only for read steps whose contract declares `max_staleness` | Continues |
| Mode queue-for-later | Allowed only when `completion: asynchronous`; returns accepted | Waits at the condition gate (X.4) |
| Mode disable-capability | As kill switch off | `pause`, or `alternate` when declared |
| Vendor maintenance window (I-187) | — | No dispatch of the step during the window; gate time counts against `step.deadline`; the critical-path check uses the declared window |
| Process kill switch off (O-26) | — | No new starts; running instances follow `kill_behaviour` |

- A step contract's allowed degradation is checked against every `integrations_used` entry's mode. A mismatch (for example fail-open on an external-effect step) fails XC-07.

### X.6 Status for users (H-105, MUST)

- A user-visible process status is served by the owner feature: its REST handler calls `ProcessControl.query` for the public view (Orchestration O-22), or reads its own `process_outcome` and stage records written by outcome steps (H-50).
- [HAR-004.08] Status lists across many instances (dashboards, "my orders") read the owner's own records, never the engine store, so the engine is not on a list endpoint's path.

## Part XI: Identity, Tenancy and Data of Processes

[HAR-004.09] A process acts for the principal who started it through a signed, narrowed claim, never through a live user token; its state and history are a registered data copy with tenant isolation, data classes, retention and erasure like any other copy.

### XI.1 Acting on behalf of a principal (H-110, MUST, non-waivable)

**The conflict.** Integration I-81 requires the user's identity to travel as a verifiable token and forbids accepting a user ID in a body field. A process can run for days; a user's token expires in minutes, and storing it in process state would put a secret in history (Orchestration O-82).

**After.**

- At `start`, the engine records the verified principal (subject, tenant, roles, scopes, auth time) from the M-01 chain into the instance, not the token.
- For each task, the engine's token service issues an **on-behalf-of claim**: signed by the platform, audience = the provider feature (or serving package), subject and tenant from the instance, scopes narrowed to the step contract's declared scopes, lifetime = the task deadline, bound to the step key.
- M-04 step 7 verifies the claim and builds the kernel `Principal` with `actor = engine`, `onBehalfOf = <subject>`. Services authorize both, as I-81 requires.
- [HAR-004.10] Processes started by an event or a schedule run as a declared **service principal** for that process (registry `principal:`), never as an invented user.

### XI.2 Authorizing steps (H-111, MUST)

- Starting a process is authorized once, at `start`, against the process contract's declared start permission (kernel `Authorizer`).
- A step is authorized if: the task comes from the engine identity, the step is in the pinned definition, and the on-behalf-of claim is valid. The provider still enforces its own resource-level rules in its service (Structure M-01 #9 note).
- [HAR-004.11] A step that must re-check a permission that can be revoked during a long process (access grants, payment authority) declares `reauthorize: true`; its handler calls the kernel `Authorizer` with the on-behalf-of principal. A revocation yields `rejected` and the process's policy applies.
- Signals and operator actions are authorized per signal contract and console action (Orchestration O-22, O-112), with the same Authorizer.

### XI.3 Tenant isolation of the engine (H-112, MUST, non-waivable)

- Tenant is part of instance identity, every key (H-81), every signal, every task and every history query (Orchestration O-83, Integration I-158).
- The engine store is infra-owned state. When it lives in the package's database it lives in its own schema `orchestration`, owned by role `svc_orchestration`, with row-level tenant policies; `svc_orchestration` has no grants on any feature schema, and no feature role has grants on `orchestration`. The grants test (Structure VII.1) covers it.
- Database roles, harmonized (fixes Structure VII.1 vs C.1):

| Role | Owns or may use | Never |
| --- | --- | --- |
| `svc_<feature>` | Its own schema | Any other schema |
| `svc_platform` | `platform` schema: idempotency records, access-audit buffer, trigger inbox, scheduler leases | Feature schemas |
| `svc_outbox_relay` | Read and mark rows in every `<feature>.outbox` | Any other table |
| `svc_orchestration` | `orchestration` schema: histories, timers, locks, manual items | Feature schemas, `platform` business data |

- Feature roles are applied per transaction on one shared pool (Structure VII.1); the step handler's transaction uses the provider's role.

### XI.4 Data in process state and history (H-113, MUST, non-waivable)

- Process state and history are a **data copy** under Integration I-75: each process registry entry lists `data_classes` for state and history, `process.retention`, and its erasure method.
- [HAR-004.12] Personal data enters state only when a later step needs it, minimized to declared fields (Orchestration O-82); it is encrypted per subject where history keeps it, so erasure is crypto-shredding (Structure D-09). Secret data never enters state, inputs, outputs, signals, history, test fixtures or the replay corpus.
- Replay corpora (Orchestration O-92) hold scrubbed histories only; a corpus file with a personal or secret field fails XC-08.
- Large data goes to object storage by reference (O-81, I-180, I-166); the reference's access control and retention match the process.

### XI.5 Restore and failover with processes (H-114, MUST)

Integration I-174 and I-175 and Orchestration OC-66 describe restore and failover separately. Together:

Restore or region failover runs in this order:

1. Hold: the engine pauses process dispatch, and integrations pause outbound effects (I-175 step 1).
2. Reconcile integrations that have `has_external_state: true`: compare `operation_ledger` with the vendor (I-174).
3. Reconcile engine histories with provider `step_results`. A step recorded as dispatched that has a provider result is recorded as done. A provider result with no history becomes a manual item.
4. Verify credentials, egress IPs, webhook URLs and engine endpoints for the active region (I-176).
5. Release, integration by integration: the engine resumes the steps whose integrations passed steps 2 to 4, and no step runs twice (same keys, new fencing tokens).

If a step is incomplete for an integration, its effects, and the dispatch that depends on them, stay held. If step 3 is incomplete, all dispatch stays held.

