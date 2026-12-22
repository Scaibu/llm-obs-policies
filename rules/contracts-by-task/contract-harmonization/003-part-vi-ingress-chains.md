## Part VI: Ingress Chains

The set has four ingress chains, each a fixed ordered list in `src/infra/middleware/`; every ingress route or consumer declares which chain it uses, and a startup self-test proves each chain's order.

### VI.1 Chain selection (H-60, MUST)

**Before.** Structure VI said every ingress passes M-01 (HTTP and gRPC) or M-02 (events), and a middleware may be omitted only for the whole package (`.package-meta.yaml` `middleware_omissions`). Webhooks have no bearer token or client certificate, so M-01 layer 6 rejects them with 401; Integration V.2 requires signature verification on the raw body before any middleware reads it. Orchestration O-99 said step handlers run "the same middleware chain", which did not exist.

**After.**

| Chain | Ingress | Declared by | Principal comes from |
| --- | --- | --- | --- |
| M-01 Request | User and partner HTTP and gRPC routes (Integration V.6 partners included) | `context.yml` `ingress.rest` / `ingress.grpc` | Verified token or client certificate |
| M-02 Event | Broker consumers | `context.yml` `events.consumes` | Event envelope fields set by the producer |
| M-03 Webhook | Inbound vendor and partner callbacks | `context.yml` `ingress.webhooks` + `integrations.yml` class `inbound` | Verified signature: the vendor as principal, no user |
| M-04 Step task | Engine tasks to a provider's step handler | `context.yml` `steps.provides` | Engine workload identity + on-behalf-of claim (H-110) |

- [HAR-003.01] Omissions are per chain and per route, declared in `context.yml` `ingress.<kind>.omit: [{ middleware, reason }]`, never package-wide. Security middleware (authentication, tenant, signature, fencing token) is never omissible.
- `.package-meta.yaml` `middleware_omissions` is removed (Part XII).

### VI.2 M-03 Webhook chain (H-61, MUST)

| Order | Step | Responsibility | Fails with |
| --- | --- | --- | --- |
| 1 | Recover | Never crash; map to Problem Details; nothing internal leaks | 500 [HAR-003.02] |
| 2 | Trace | Start a root span; vendor trace headers recorded as attributes only | — |
| 3 | Deadline | `webhook.vendor_ack_timeout` minus margin | 503 |
| 4 | Limits | Body size, header size, decompression ratio (Integration I-147) | 413 |
| 5 | Per-vendor rate limit | Separate from user limits (Integration V.2) | 429 |
| 6 | Signature | Over the raw body bytes, constant-time compare, two active secrets (I-51, I-144) | 401 |
| 7 | Timestamp | Signed timestamp within `webhook.timestamp_tolerance` | 401 |
| 8 | Tenant | Resolved from the verified vendor account mapping (registry or external ID map), never from the payload | 403 [HAR-003.03] |
| 9 | Inbox store | Insert into `<feature>.webhook_inbox`; duplicate key acknowledged | 200 or 5xx on storage failure |
| 10 | Access audit | Who (vendor), route, outcome, trace ID (Structure M-01 #11 rules) | — |

Then: return 2xx. The webhook handler does no business work; the inbox lifecycle does (Integration V.1 worker path).

### VI.3 M-04 Step task chain (H-62, MUST)

| Order | Step | Responsibility | Outcome on failure |
| --- | --- | --- | --- |
| 1 | Recover | Any uncaught failure becomes class `invalid` with full detail in logs and span only | `invalid` |
| 2 | Trace | Continue `task.traceparent`; one span per attempt (Orchestration O-111) | — |
| 3 | Deadline | Bind `task.deadline`; reject when already passed | `deadline` |
| 4 | Workload authentication | Only the engine's workload identity may deliver tasks | task refused, alert |
| 5 | Contract version | The task's pinned step contract major version is served by this handler | `invalid` + alert both owners (OC-22) |
| 6 | Fencing token | Reject a token lower than the highest seen for the lock key (I-150) | `lost` |
| 7 | Tenant and principal | Tenant from the task envelope; principal from the on-behalf-of claim (H-110); never from the step input | `invalid` + security alert on mismatch (OC-72) [HAR-003.04] |
| 8 | Step idempotency | Look up `step_results` by task key; a stored result is returned without running the step | stored outcome |
| 9 | Access audit | Caller workload, on-behalf-of subject, step, outcome, trace ID | — |

Then: step handler (role 02, `steps` protocol) → schema → service, whose `UnitOfWork` writes the step result row together with the effect.

- Rate limiting is not in M-04: capacity is controlled by engine queues and per-class concurrency (Orchestration O-42), and by the provider's bulkhead.
- Route authorization is replaced by the process contract: the step is authorized if the process that dispatched it was authorized at start and the step is listed in that pinned definition (H-111).

### VI.4 Self-test and evidence (H-63, MUST)

- The composition root's `verify` phase (Structure C.6) asserts the order of all four chains, for every role that mounts them.
- Each chain has a test per failure row above. Results are release evidence (Integration I-188).

## Part VII: Step Contracts, Step Handlers and Fragments

A provider offers work to processes only through a published step contract and a thin step handler; reusable pieces of process graphs are published as data, so no process owner ever imports provider code.

### VII.1 Step contracts are published contracts (H-70, MUST)

- Location: `contracts/steps/<provider>/v<n>/<step>.step.yaml` (Orchestration O-20), declared in `.package-meta.yaml` `subsystems.contracts: [steps]`.
- Step contracts follow Structure G-03 (contract-first): a new step or a breaking change merges in a contract-only PR before the implementation.
- Every step contract declares the fields of Orchestration 3.1, with these harmonized values:

```yaml
name: <provider>.<step>
majorVersion: <n>
status: active                         # active | deprecated
sunset: <yyyy-mm-dd>                   # when deprecated
owner: "@<team>"
input:  { schema: <path>, tenant: required }
output: { schema: <path> }
failure_classes: [<subset of H-31 classes>]
idempotency: "<H-81 template>"
side_effect: none | internal | external
completion: synchronous | asynchronous  # asynchronous: success means accepted; completion arrives by signal (H-104)
compensation: "<provider>.<step>-compensate@v<n> | forward-only | not-needed"
lookup: "<provider>.<step>-lookup@v<n> | none"    # required when side_effect != none
latency_class: instant | short | long-running | human
deadline: { default: <parameter key>, max: <parameter key> }
concurrency_key: "<template> | none"
capacity: { per_tenant: <parameter key>, total: <parameter key> }
data_classes: { input: [...], output: [...] }
integrations_used: ["<integrations.yml id>"]      # vendors this step reaches (H-103)
conformance_suite: <path>
```

- `integrations_used` links a step to the integrations it crosses, so the registry can derive the process's full dependency set, degradation modes and kill switches.

### VII.2 The step handler (H-71, MUST)

- A step handler is role 02 with protocol `steps`: `src/features/<provider>/api/steps/v<n>/<provider>.steps.handler.[ext]`, one file per contract major version (Structure Invariant C).
- It contains: input validation through the feature's schema (role 03), one call to the feature's own service per step, result mapping with the H-31 table, and nothing else.
- Compensation and lookup are steps too, with their own contracts and methods in the same handler.
- [HAR-003.05] It never calls another step, another feature, the engine, the broker or an adapter directly.
- Its module (role 15) returns it through `Module.steps()` (H-79); the composition root registers it with the engine workers of the process roles that `context.yml` `steps.provides[].roles` lists.

### VII.3 Consumer expectations (H-72, MUST)

**Before.** Orchestration O-25 and Integration I-32 both require consumer-driven contract tests but name no location.

**After.**

- The process owner writes what it relies on for each step it uses: `contracts/processes/<owner>/v<n>/expectations/<provider>.<step>.v<m>.yaml` (inputs sent, output fields read, failure classes handled, behaviour on a repeated key, lookup behaviour).
- `CODEOWNERS` gives the file to the owner. The provider's CI collects every expectation file naming its step and replays them against its build. A failure blocks the provider's merge and deploy.
- The deploy gate checks the version being deployed against the expectation files of the process versions currently running in that environment (`versions_running`), not only the latest.

### VII.4 Fragments are data (H-73, MUST)

**Before.** Orchestration O-76: business fragments live in the providing feature and are exported through its `index`. Structure X-05 does not allow that export, and G-02 forbids any feature but `src/app/` from importing another feature's `index`.

**After.**

- A fragment is a declarative, parameterized graph published as a contract: generic fragments at `contracts/fragments/platform/v<n>/<fragment>.fragment.yaml`, business fragments at `contracts/fragments/<provider>/v<n>/<fragment>.fragment.yaml`.
- The validator (`resolveFragments`) expands it into step nodes; the process owner references it by name and version and imports nothing.
- [HAR-003.06] Fragment code (expansion logic, if a fragment cannot be expressed as data) lives in `src/infra/orchestration/fragments/`, owned by the platform, never in the kernel and never in a feature.
- A fragment uses only step contracts that exist; its own tests are an expansion test and the conformance of every step it references.

### VII.5 Contract compatibility for steps, processes and fragments (H-74a, MUST)

Integration Part X applies to step, process, fragment and signal contracts, with Orchestration O-24 additions. In one table:

| Change | Compatible | Breaking |
| --- | --- | --- |
| Add optional input or output field | yes | — |
| Add required input field | — | new major [HAR-003.07] |
| Add a failure class the step can return | — | new major; every user declares a policy first |
| Change side-effect class, completion, idempotency, compensation, lookup, latency class | — | new major |
| Change which PortError kind an error maps to | — | new major (H-33) |
| Add an outcome or caller-visible stage to a process | — | new process contract major |
| Add a fragment parameter with a default | yes | — |

Old majors are served beside new ones until Orchestration O-95 allows retirement.

## Part VIII: Placement

Every artifact the three contracts require now has exactly one place in the package tree and one role in the closed file set, so the structure checks, the integration checks and the orchestration checks read the same paths.

### VIII.1 Package tree (H-74, MUST)

Only the paths that change or are added are marked; everything else is Structure II.2 as it stands. `NEW` = added by this contract, `MOVED` = path changed.

All paths are relative to `<package>/`. Status: NEW = added by this contract, MOVED = path changed, Unchanged = as the contract named in the Rule column.

| Path | Holds | Status | Rule |
| --- | --- | --- | --- |
| `.package-meta.yaml` | Package metadata | Unchanged | Structure II.2 |
| `integrations.yml` | Registry of integrations and processes | Unchanged | Integration XIII, Orchestration III.7 |
| `integration-policy.yml` (repository root) | Organization parameters | Unchanged | H-06 |
| `contracts/openapi/`, `proto/`, `graphql/`, `asyncapi/`, `problems/` | API contracts | Unchanged | Structure II.2 |
| `contracts/steps/<provider>/v<n>/<step>.step.yaml` | Step contracts | NEW | H-70 |
| `contracts/processes/<owner>/v<n>/<process>.process.yaml` | Process contracts | NEW | Orchestration O-21 |
| `contracts/processes/<owner>/v<n>/<process>.signals.yaml` | Process signal contracts | NEW | Orchestration O-22 |
| `contracts/processes/<owner>/v<n>/expectations/<provider>.<step>.v<m>.yaml` | Consumer expectations | NEW | H-72 |
| `contracts/fragments/<platform or provider>/v<n>/<fragment>.fragment.yaml` | Fragments | NEW | H-73 |
| `contracts/data/<owner>/v<n>/<dataset>.contract.yaml` | Data contracts | NEW | Integration VII.1 |
| `database/`, `messaging/`, `config/` | Schema, topics, configuration | Unchanged | Structure II.2 |
| `docs/runbooks/<integration-or-process-id>.md` | Runbooks | NEW | I-123, O-113 |
| `docs/exit/<integration-id>.md` | Exit plans | NEW | I-48 |
| `docs/processes/<owner>.<process>.coverage.md` | Generated coverage report | NEW | O-71 |
| `src/cmd/<role>/main.[ext]` | Entry points; roles: api, worker, orchestration-worker, migrate | Unchanged | H-77 |
| `src/app/modules.[ext]`, `process-roles.[ext]`, `capability-bindings.[ext]` | Composition | Unchanged | Structure II.2 |
| `src/app/bridges/<consumer>__<provider>.bridge.[ext]` | Bridges | Unchanged | Structure II.2 |
| `src/app/step-bindings.[ext]` | Step contract to local handler or remote step adapter | NEW | H-102 |
| `src/api/` | Shared ingress plumbing | Unchanged | Structure II.2 |
| `src/features/<feature>/` | Feature code | Unchanged | VIII.2 |
| `src/infra/config/`, `db/`, `messaging/`, `observability/`, `resilience/` | Infrastructure | Unchanged | Structure II.2 |
| `src/infra/middleware/` | Ingress chains M-01 to M-04 | Unchanged | Part VI |
| `src/infra/orchestration/` | Engine wiring only, no process logic | NEW | O-101 |
| `src/infra/orchestration/orchestration.engine-client.[ext]` | Implements kernel ProcessControl | NEW | H-100 |
| `src/infra/orchestration/orchestration.workers.[ext]` | Lifecycle per priority-class queue | NEW | O-101 |
| `src/infra/orchestration/orchestration.triggers.[ext]` | Event and schedule triggers | NEW | H-101 |
| `src/infra/orchestration/orchestration.leases.[ext]` | Locks and fencing tokens (platform schema) | NEW | O-101 |
| `src/infra/orchestration/fragments/` | Fragment expansion code, when not data | NEW | H-73 |
| `src/infra/clients/<package>/<package>.remote.adapter.[ext]` (plus `generated/`) | Remote adapter | Unchanged | Structure C.8 |
| `src/infra/clients/<package>/<package>.remote-steps.adapter.[ext]` | Remote step adapter | NEW | H-102 |
| `src/infra/clients/<vendor>/<vendor>.client.[ext]` and `<vendor>.limiter.[ext]` | Vendor transport only | NEW | I-30, I-44 |
| `src/shared/kernel/` | Kernel, with PortError per H-30 | Unchanged | Structure X.1 |
| `src/shared/kernel/orchestration/` | Types only: Process, Stage, StepNode, Gate, Join, FailurePolicy, StepTask, StepOutcome, ProcessControl | NEW | H-84 |
| `src/shared/kernel/capabilities/<capability>/<capability>.contract.[ext]` | Capability contracts | Unchanged | Structure X.1 |
| `src/shared/errors/`, `types/`, `constants/`, `utils/` | Shared support code | Unchanged | Structure II.2 |
| `tests/kernel/capabilities/<capability>/conformance/` | Capability conformance tests | MOVED from the kernel | H-84 |
| `deploy/`, `scripts/` | Deployment; egress, secrets and alerts are generated | Unchanged | Structure II.2, I-131 |

### VIII.2 Feature roles: the closed file set (H-75, MUST)

**Before.** Structure V.3 had roles 01 to 19 and Invariants A to G. Orchestration placed `<owner>.<process>.process` and `.diagram.md` in `domain/workflows/` and step handlers at `api/workflow/v1/handlers/<provider>.step.handler`; Integration placed webhook handlers at `api/webhooks/v<n>/`. None of these was in the closed set.

**After.** Roles 01 to 19 stay. These change or are added:

| Step | Role | Path (relative to `src/features/<feature>/`) | Tier | Trigger |
| --- | --- | --- | --- | --- |
| 02 | handler | `api/<protocol>/v<n>/<feature>.<protocol>.handler`, protocol one of `rest`, `grpc`, `graphql`, `events`, `webhooks`, `steps` | C\* | One per declared ingress protocol (Invariant C) |
| 02w | webhook handler | `api/webhooks/v<n>/<feature>.<vendor>.webhooks.handler` | X | `integrations.yml` class `inbound` owned by this feature |
| 02s | step handler | `api/steps/v<n>/<feature>.steps.handler` | X | `context.yml` `steps.provides` not empty |
| 15 | module | `<feature>.module` | C | Returns also `steps()` and `processes()` (H-79) |
| 19 | generated | `generated/` incl. `generated/<feature>.<process>.diagram.md` | X | Code generators and process diagrams |
| 20 | process | `orchestration/<feature>.<process>.process` | X | `context.yml` `processes.owns` not empty |

Invariant E (workflows per process) now reads: one `domain/workflows/<feature>.<process>.workflow` per **in-feature** process (H-20). Invariant H is added: **processes per business outcome**, one role-20 file per owned process.

### VIII.3 What a feature that orchestrates looks like (H-76, MUST)

A feature may exist mainly to own processes (for example `checkout` orchestrating `inventory`, `payment`, `shipping`). It is a normal feature, not a special kind:

- It owns the business outcome, so it owns an entity: at least the outcome record written by its outcome step (H-50), in its own schema.
- It has Tier C roles like any feature, role 20 for each process, role 07 for routing tables, role 02s for its own steps (at least `record-outcome`).
- Structure F-06's "feature with one entity, no rules, no events: fold it" does not apply to it while it owns at least one process.
- New size signal (F-06 table): **processes owned > `feature_max_processes`** suggests splitting by business outcome.

### VIII.4 Migrations (H-76a, MUST)

**Before.** Integration XIII.2a: `{seq}_operations.up.sql`, `{seq}_webhook_inbox.up.sql`, up files only.

**After.** Structure V.7 governs: `<yyyymmddhhmmss>_<logical-description>.up.[ext]` and `.down.``[ext] (or a declared irreversible marker with its reason`). The tables this contract requires, per feature that needs them:

| Table | Needed when | Rule |
| --- | --- | --- |
| `outbox`, `processed_events` | feature produces or consumes events | Structure D-03, D-04 |
| `operation_ledger` | feature makes effectful calls to vendors or other packages | H-80 |
| `external_id_map` | feature links its entities to external IDs | Integration I-143 |
| `webhook_inbox` | feature owns an inbound integration | H-53 |
| `step_results` | feature provides steps with side effects | H-53 |
| `process_outcome` | feature owns processes | H-50 |

### VIII.5 Process roles (H-77, MUST)

- `.package-meta.yaml` `process_roles` gains `orchestration-worker` when `subsystems.orchestration: true`.
- It runs the engine worker lifecycles per priority-class queue and the step handlers that `context.yml` `steps.provides[].roles` lists. It scales on queue backlog age; readiness requires the engine reachable and lock files matching (Structure C.3.6 row added).
- In development every role may run in one process, as Structure C.3.6 already allows.

### VIII.6 Test tiers (H-78, MUST)

**Before.** Structure Invariant F: rules, machine, workflow, integration, schema, architecture, port-conformance; the atlas also used events-handler and repository conformance. Integration added failure-injection, webhook and tenant-isolation; Orchestration added routing, policy completeness, replay and step conformance.

**After.** One closed list, `tests/<feature>.<tier>.test.[ext]`:

| Tier | Required when | From |
| --- | --- | --- |
| `architecture` | always | Structure |
| `rules`, `machine`, `workflow`, `schema` | the role exists | Structure |
| `port-conformance` | a port exists | Structure, Integration I-110 |
| `integration` | persistence or broker used | Structure |
| `events-handler` | events consumed (duplicate and out-of-order cases mandatory) | Structure atlas, D-04 |
| `failure-injection` | any integration or provided step | Integration IX.2, Orchestration OC catalog |
| `webhook` | role 02w exists | Integration V |
| `tenant-isolation` | tenant-scoped data or credentials | Integration I-156 |
| `step-conformance` | role 02s exists | Orchestration O-25 |
| `process` | role 20 exists: validation, routing rows, policy matrix, replay corpus | Orchestration XV.1 |

### VIII.7 Module and context.yml (H-79, MUST)

Kernel `Module` gains two members:

```text
interface Module
    name()           -> text
    routes()         -> list of Route
    eventHandlers()  -> list of (eventType, majorVersion, Handler)
    lifecycles()     -> list of Lifecycle
    migrations()     -> list of Migration
    topics()         -> list of Topic
    provides()       -> list of (capabilityName, Implementation)
    steps()          -> list of (stepContractName, majorVersion, StepHandler)        NEW
    processes()      -> list of (processId, version, ProcessDefinition)              NEW
end interface

rule composeModules(modules):
    for each module in modules:
        for each (name, major, handler) in module.steps():
            require a published step contract exists for (name, major)
            require module is the declared provider of that contract
            require no other module registers (name, major)
        for each (id, version, definition) in module.processes():
            require a published process contract exists for (id, version)
            require module is the declared owner of that process
            require definition passes validation (graph, joins, deadlines)
    register all handlers with the process roles that run them
```

`context.yml` (Structure XI.1) gains:

```yaml
steps:
  provides:
    - contract: <feature>.<step>@v<n>
      roles: [orchestration-worker]
processes:
  owns: ["<feature>.<process>"]          # full entry lives in integrations.yml processes:
  uses_steps: ["<provider>.<step>@v<n>"] # generated from the definitions
ingress:
  rest: <contract path>
  webhooks: ["<integrations.yml id>"]
  omit: []                               # per chain, per route (H-60)
```

Source of truth: `context.yml` says what a feature provides and owns; `integrations.yml` holds each integration's and each process's full entry. XC-05 fails when they disagree.

