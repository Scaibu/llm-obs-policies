### C.5 Outbox and inbox sequence, with failure paths

Every crash point below ends in either "nothing happened" or "it happened and the event will be delivered at least once"; no point loses an event or applies it twice. Checkpoints have logical names so they can be referenced in runbooks and alerts.

```text
 client        <provider>.service      <provider> schema        outbox relay        broker         <consumer> handler     <consumer> schema
   │                  │                       │                      │                 │                   │                     │
   │ unsafe request ─►│                       │                      │                 │                   │                     │
   │ Idempotency-Key  │ BEGIN ───────────────►│                      │                 │                   │                     │
   │                  │ write <entity> ──────►│                      │                 │                   │                     │
   │                  │ outbox.append ───────►│                      │                 │                   │                     │
   │                  │ COMMIT ──────────────►│ ◄ ⟨state-committed⟩  │                 │                   │                     │
   │ ◄── response ────│ (stored by idempotency middleware)           │                 │                   │                     │
   │                  │                       │◄─ claim (SKIP LOCKED)│                 │                   │                     │
   │                  │                       │                      │ produce ───────►│ ◄ ⟨event-in-broker⟩                     │
   │                  │                       │◄─ mark published ────│ ◄ ⟨outbox-marked⟩                   │                     │
   │                  │                       │                      │                 │ deliver ─────────►│ BEGIN ─────────────►│
   │                  │                       │                      │                 │                   │ inbox insert ──────►│ ◄ ⟨inbox-claimed⟩
   │                  │                       │                      │                 │                   │ version check       │
   │                  │                       │                      │                 │                   │ apply change ──────►│
   │                  │                       │                      │                 │                   │ COMMIT ────────────►│ ◄ ⟨consumer-committed⟩
   │                  │                       │                      │                 │◄─ ack / offset ───│ ◄ ⟨offset-committed⟩│
```

| Crash point | State after the crash | Recovery | Result |
| --- | --- | --- | --- |
| Before ⟨state-committed⟩ | Transaction rolled back, no outbox row | Client retries with the same Idempotency-Key | Clean retry; nothing to deduplicate |
| After ⟨state-committed⟩, before the response | Change and outbox row committed | Client retries; idempotency middleware returns the stored response | Exactly one change |
| After ⟨state-committed⟩, relay down | Outbox row waits unpublished | Relay restarts and claims it; outbox-lag alert fired meanwhile | Delayed, never lost [STR-007.01] |
| After ⟨event-in-broker⟩, before ⟨outbox-marked⟩ | Event in broker; row still unpublished | Relay publishes the same row again | Duplicate in broker, absorbed at ⟨inbox-claimed⟩ |
| After ⟨inbox-claimed⟩, before ⟨consumer-committed⟩ | Consumer transaction rolled back, inbox row gone with it | Broker redelivers | Processed normally on redelivery |
| After ⟨consumer-committed⟩, before ⟨offset-committed⟩ | Change committed, offset not | Broker redelivers; inbox already holds the event ID | Acknowledged and skipped |
| Event older than stored aggregate version | Projection already newer | Version check discards it | Stale data never overwrites newer data [STR-007.02] |
| Handler fails on every attempt | Retry policy exhausted | Message moves to `<consumer-group>.dlq` with reason and traceId; owner alerted | Fixed, then replayed; inbox keeps the replay idempotent |

**Outbox table shape (per feature schema)**

```text
<feature>.outbox
├── id                 unique, time-ordered
├── aggregate_type     <entity>
├── aggregate_id       broker partition key
├── aggregate_version  monotonically increasing per aggregate
├── event_type         <feature>.<entity>.<verb_past>.v{n}
├── schema_version     v{n}
├── payload            validated against contracts/asyncapi
├── headers            traceparent · tenant_id · principal · causation_id · hop_count
├── occurred_at
└── published_at       null until ⟨outbox-marked⟩

<feature>.processed_events
├── event_id           primary key (the deduplication key)
├── event_type
├── processed_at
└── retention          > max consumer lag + DLQ replay window
```

### C.6 Composition root lifecycle: boot and shutdown

Boot constructs everything bottom-up before starting anything, and shutdown stops in exact reverse; phases have logical names so logs, metrics and runbooks refer to them the same way.

```text
BOOT  src/cmd/<role>/main                                     any failure → exit non-zero, pod not ready
│
├─ load-config ─────────── infra/config validates env.schema           ✗ unknown or invalid variable
├─ init-observability ──── tracer · meter · logger · sampling          (so every later phase is traced)
├─ build-infra ─────────── db pool · producer · consumer host ·
│                          clients/<other-package> · resilience compose
│                          CONSTRUCT ONLY: no connections opened yet, no goroutines
├─ build-modules ───────── for each entry in app/modules (in list order):
│                            <feature>.module(deps) returns
│                              routes · event handlers · lifecycles · migrations ·
│                              topics · provided capabilities
│                          pure construction (G-11)
├─ bind-capabilities ───── app/capability-bindings: <capability> → <provider>
│                          ✗ zero or several providers in this role (X-02)
├─ bind-bridges ────────── app/bridges: <consumer>.<need>.port ← <provider> exposes
├─ verify ──────────────── middleware chain order self-test (M-01)
│                          schema.lock matches database   (migrate role already ran)
│                          topics.lock matches broker
│                          context.yml declarations match built modules
├─ start-infra ─────────── open pools · connect producer · start outbox relay (worker role)
├─ start-lifecycles ────── module lifecycles for THIS role, in registry order
│                          each start() returns ready or error within its timeout
├─ open-ingress ────────── mount routes (api) · join consumer groups (worker)
└─ report-ready ────────── /readyz = every Lifecycle.ready() is true


SHUTDOWN  SIGTERM · total budget = terminationGracePeriodSeconds − safety margin
│
├─ report-not-ready ────── /readyz false → load balancer stops new traffic
├─ close-ingress ───────── api: stop accepting, drain in-flight requests (deadline-bound)
│                          worker: stop fetching, finish current batch
├─ stop-lifecycles ─────── REVERSE registry order
│                          commit consumer offsets · release leases · persist progress
├─ stop-infra ──────────── outbox relay finishes its claimed rows
├─ flush-observability ─── export remaining spans · metrics · logs
├─ close-clients ───────── producer flush and close · db pool close
└─ exit ────────────────── 0 when drained · non-zero when budget exceeded
                           (unfinished work is redelivered: at-least-once everywhere)
```

| Phase | Owner | Timeout source | On failure |
| --- | --- | --- | --- |
| load-config → build-modules | Composition root | Process start timeout | Exit; deployment marks pod failed |
| verify | Composition root | Fixed, short | Exit; prevents serving against wrong schema or topics |
| start-infra, start-lifecycles | Each Lifecycle | Per-lifecycle start timeout from config | Stop already-started lifecycles in reverse, then exit |
| close-ingress → close-clients | Composition root + each Lifecycle | Shared shutdown budget | Log remaining work with traceIds, exit non-zero |

### C.7 Frontend package, feature and shell

The frontend is its own package: features register into the app shell through their `index`, reach the backend only through generated clients, and talk to each other only through typed shell events.

```text
<frontend-package>/
├── .package-meta.yaml                         subsystems: { frontend: true, deploy: [...] }
├── <language manifest>   <lockfile>
├── CODEOWNERS
├── <boundary lint config>
├── src/
│   ├── main.[ext]                             composition root: build shell, register features
│   ├── app/
│   │   ├── features.[ext]                     explicit ordered list of feature entries (L-03)
│   │   └── shell/
│   │       ├── shell.router.[ext]             routes built from each feature's ShellRoute
│   │       ├── shell.event-bus.[ext]          typed ShellEvent<T> bus (UI-03)
│   │       ├── shell.capabilities.[ext]       loads the user's capabilities from the backend (UI-06)
│   │       └── shell.error-boundary.[ext]     last-resort UI error boundary, shows traceId
│   ├── infra/
│   │   ├── http/
│   │   │   └── http.transport.[ext]           traceparent · auth · deadline · retries only safe or keyed requests (UI-04)
│   │   ├── clients/
│   │   │   └── <backend-package>/generated/   from that package's published contracts
│   │   └── observability/
│   │       └── observability.web-vitals.[ext]
│   ├── shared/
│   │   ├── client-kernel/                     State<T> · Controller<S> · Model · ApiPort<T> · ShellRoute · ShellEvent<T>
│   │   └── ui/                                design-system components, no feature logic
│   └── features/
│       └── <feature>/
│           ├── context.yml                    (07) contracts consumed · routes · shell events in/out
│           ├── index.[ext]                    (08) ShellRoute + registration only
│           ├── ui/
│           │   ├── <feature>.view.[ext]               (01) page-level view
│           │   └── <feature>.<part>.view.[ext]        (01) Invariant UI-A sub-views
│           ├── controller/
│           │   └── <feature>.controller.[ext]         (02) actions · error boundary · state mutation
│           ├── state/
│           │   └── <feature>.state.[ext]              (03) exactly one state container
│           ├── models/
│           │   └── <feature>.model.[ext]              (04) immutable entities
│           ├── adapter/
│           │   └── <feature>.adapter.[ext]            (05) generated client → models
│           └── tests/
│               ├── <feature>.controller.test.[ext]    (06)
│               ├── <feature>.state.test.[ext]         (06)
│               ├── <feature>.view.test.[ext]          (06)
│               └── <feature>.architecture.test.[ext]  (06)
└── deploy/ …
```

**Flow inside one feature and between features**

```text
 user gesture
     │
     ▼
 <feature>.view ── dispatch(action) ──► <feature>.controller
     ▲                                     │            │
     │ re-render                           │ mutate     │ call
     │                                     ▼            ▼
     └──────────── change ───────── <feature>.state   <feature>.adapter ─► generated client ─► backend
                                                        │
                                                        └─► <feature>.model (mapped result)

 <feature-a>.controller ── publish ShellEvent ──► shell.event-bus ──► <feature-b>.controller
 <feature-a> ──import──► <feature-b>                                        ✗ UI-03
 <feature>.view ──fetch──► backend                                         ✗ UI-02 (adapter only)
```

### C.8 Feature extraction: before and after

Moving `<provider>` into its own deployable package changes files only in `src/app/`, `src/infra/clients/` and `deploy/` of the original package; `<consumer>` business code is untouched, which is the L-05 test in practice.

```text
BEFORE ─ one package

<package>/src/
├── app/
│   ├── modules                          [<provider>.module, <consumer>.module]
│   ├── capability-bindings              <capability> → <provider> (in-process)
│   └── bridges/<consumer>__<provider>.bridge     calls <provider> index
├── features/<provider>/                 ◄── moves out
└── features/<consumer>/


AFTER ─ two packages

<new-package>/                                    created with scaffold-package
├── .package-meta.yaml
├── contracts/
│   ├── openapi|proto/<provider>/v1/              moved; now consumed across packages
│   ├── proto/<capability>/v1/<capability>.proto  NEW: remote form of the kernel capability
│   └── asyncapi/<provider>/v1/                   moved; topic and event names unchanged
├── src/
│   ├── cmd/{api,worker,migrate}/
│   ├── app/modules                               [<provider>.module]
│   └── features/<provider>/                      moved as-is; its schema moves with it
└── deploy/ …                                     own release cycle

<package>/                                         CHANGED paths only
├── src/app/
│   ├── modules                                   [<consumer>.module]               (one entry removed)
│   ├── capability-bindings                       <capability> → clients/<new-package> remote adapter
│   └── bridges/<consumer>__<provider>.bridge     now delegates to clients/<new-package>
├── src/infra/clients/<new-package>/
│   ├── <new-package>.remote.adapter              timeouts · retries · breaker live HERE only (R-01)
│   └── generated/                                from <new-package> contracts
├── deploy/topology/network_map.yaml              adds <new-package> host and port
└── src/features/<consumer>/                      UNCHANGED: same kernel contract, same port,
                                                  same event subscription
```

**Extraction sequence**

```text
prepare ──► publish contracts of <provider> from the original package (no behaviour change)
   │
copy ─────► create <new-package>, move features/<provider> and its contracts
   │
data ─────► move schema <provider> to the new database (logical replication or dump + catch-up)
   │        keep writes in the old location until cut-over
   │
dual-run ─► new package consumes the same topics; old package still serves
   │
cut-over ─► flip capability-bindings and bridges to the remote adapter (config-gated)
   │        stop old <provider> module, keep it deployable for rollback
   │
clean-up ─► after a full release cycle, delete features/<provider> from the original package
```

[STR-007.03] **Preconditions (all must already hold)**

```text
✓ no feature imports <provider>                         G-02
✓ <provider> data lives only in its own schema            G-08
✓ <provider> events go through its outbox, versioned      G-09 · X-07
✓ every caller of <provider> goes through kernel or bridge   X-02 · X-03
✓ security capabilities fail closed on remote errors      XIII.1
✓ remote adapter is the only place with retries           R-01
```

---

## Part XVI: Business-Logic Core Invariants (`BL-01`–`BL-05`) & API Alignment

These five invariants close the gap between boundary contracts (API, Data, Integration, Observability) and the feature core (`domain/`, `service/`), and incorporate Appendix `A.2-4` and `A.2-5` from `v2.0-api-contract.md`.

| ID | Rule | Enforced In |
| --- | --- | --- |
| **BL-01** | Every lifecycle entity defines an explicit transition map in `domain/machines/`; terminal states have zero outbound transitions | `domain/machines` + unit tests |
| **BL-02** | Multi-step workflows persist step progress + idempotency key in `<feature>.operation_ledger` and define forward-retry or compensation on `PARTIAL` failure | `domain/workflows` + `service/` |
| **BL-03** | `domain/` and `service/` are deterministic and transport-free: no transport or database driver imports, no direct system clock calls and no spawned concurrency (`G-11`); inject `ClockPort` and `IDGeneratorPort` | `<feature>.architecture.test` |
| **BL-04** | `domain/` and `service/` return members of the feature's `DomainError` union (Core Domain DM-50), each tagged with a `PortError` kind (Harmonization H-32), only—never raw HTTP status codes, SQL errors, or unmapped vendor strings | `<feature>.architecture.test` + error mapping tests |
| **BL-05** | Aggregate writes increment `version` and persist domain events atomically in `<feature>.outbox` within the same DB transaction (`G-09`) | repository + port conformance tests |

- **A.2-4 (OpenAPI & Arazzo):** `contracts/openapi/<feature>/v<n>/workflows/` is an allowed contract location for Arazzo workflow specs alongside `openapi.yaml`.
- **A.2-5 (Success Envelope `meta`):** Section VI.4's success envelope carries `statusCode` and `meta` fields (`traceId`, `requestId`, `correlationId`, `causationId`, `timestamp`, `executionTimeMs`, `apiVersion`, `page`, `next`) as specified in `v2.0-api-contract.md` Part III.1.