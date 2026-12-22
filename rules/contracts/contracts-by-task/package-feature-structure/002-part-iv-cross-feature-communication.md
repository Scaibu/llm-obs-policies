## Part IV: Cross-Feature Communication

[STR-002.01] Features talk only through declared channels, never by importing each other, so any feature can be deleted, replaced or extracted by changing only `src/app/`. In-feature design uses ASK, TELL and SHARE; STEP and RECONCILE are added by Harmonization H-10.

### IV.1 The channels (X-01, MUST; full five-channel table: Harmonization H-10)

| Channel | Use when | Mechanism | Coupling |
| --- | --- | --- | --- |
| ASK (synchronous) | The caller cannot proceed safely without the answer before any side effect (authorization, existence check that must not be stale) | Kernel capability contract or consumer port, satisfied in `src/app/` | Temporal: caller waits [STR-002.02] |
| TELL (asynchronous) | Something happened and others may react (audit, alerts, cache invalidation, projections, follow-up work) | Event written to the producer's outbox in the same transaction (Part VII) | None at runtime |
| SHARE (read copy) | A feature needs another feature's data to answer queries | Consumer builds its own projection in its own schema from TELL events | Staleness, declared |

[STR-002.03] Default is TELL. ASK requires a one-line justification in `context.yml` (`asks: … reason:`). Reading another feature's tables is never a channel (G-08).

### IV.2 Kernel capability contracts (X-02, MUST)

- A capability many features need on their hot path (authorization, identity, tenant resolution, feature flags, audit append) is an interface in `src/shared/kernel/capabilities/{name}/`.
- The interface contains only kernel types. No feature types, no driver types.
- Exactly one feature declares `provides: [<capability>]` in its `context.yml`. CI fails on zero or multiple providers in one process role. When the provider's module does not run in a process role whose features ask for the capability, that role binds a remote adapter from \`src/infra/clients/\` instead.
- [STR-002.04] Consumers import the kernel interface, never the provider.

### IV.3 Consumer ports and bridges (X-03, MUST)

- A need specific to one feature (for example "is this task lease allowed?") is a port the consumer owns: `features/<feature>/infrastructure/ports/<feature>.{capability}.port.[ext]`, using only the consumer's own types or kernel types.
- The port is satisfied by a bridge: `src/app/bridges/{consumer}__{provider}.bridge.[ext]`. A bridge adapts the provider's `index` exports or kernel capability to the consumer's port and translates types both ways.
- [STR-002.05] Bridges are the only code allowed to reference two features. Bridges MUST contain no business rules; they translate and delegate.

### IV.4 Promotion rule (X-04, SHOULD)

When three or more consumer ports describe the same capability, promote it to a kernel capability (Part IV.2) and delete the ports. This prevents five slightly different "permission checker" interfaces drifting apart.

### IV.5 What a feature's `index` exports (X-05, MUST)

| Exported | Not exported |
| --- | --- |
| `Module` constructor (routes, handlers, lifecycles, migrations, topics) | Services, repositories, rules, machines, workflows |
| Implementations of kernel capabilities it `provides` | Domain types and DTOs |
| Bridge-facing functions declared in `context.yml` `exposes:` | Adapters, queries, internal ports |

[STR-002.06] In languages with compiler-enforced visibility, internals MUST sit under a private boundary (Go: `features/<feature>/internal/`; Rust: `pub(crate)`; Java/Kotlin: JPMS module or `internal`; C#: `internal` + separate assembly). In Python and TypeScript, the import-rule check in Part XII is the boundary.

### IV.6 Synchronous call limits (X-06, MUST)

- [STR-002.07] ASK chains inside one package MUST NOT exceed `ask.max_depth`, default 2 (A asks B, B asks nothing further synchronously). Deeper chains are redesigned as TELL plus SHARE.
- [STR-002.08] Cycles in the ASK graph are forbidden. CI builds the graph from `context.yml` `asks:` and fails on cycles.
- [STR-002.09] Every ASK carries the caller's deadline. A bridge MUST NOT add retries; retry policy belongs to one layer only (Part VIII).

[STR-002.10] **What counts as a hop (X-06a, MUST).** A hop is one synchronous call from one feature's code into another feature's code, through a kernel capability or a bridge. Depth is the longest chain of nested hops inside one request; sibling calls made one after another do not add depth.

```text
route-authorization (middleware) ─► <provider>              depth 1
                                    └─► <other-capability>  depth 2   ✓ limit reached
<consumer>.service ─► <provider>                            depth 1   (new chain, sibling)
<consumer>.service ─► <provider> ─► <x> ─► <y>              depth 3   ✗ redesign as TELL + SHARE
```

Calls into `src/infra/` and to external systems are not hops, but they consume the same deadline (P1-1).

### IV.7 Events between features (X-07, MUST)

- [STR-002.11] The producer owns each event schema in `contracts/asyncapi/<feature>/v1/`. Consumers never shape a producer's schema.
- Event names are past-tense facts: `<feature>.{entity}.{verb_past}.v{n}` (for example `<feature>.<entity>.revoked.v1`).
- Within a version only additive, optional changes are allowed. A breaking change creates `v{n+1}`; the producer dual-publishes both versions for at least `event.dual_publish_min_releases` releases or `event.dual_publish_min_days` days, whichever is longer (Harmonization H-06).
- Compatibility is checked by tooling (schema registry mode `FULL_TRANSITIVE` for events that are retained or replayed; at least `BACKWARD` otherwise).
- Events carry `event_id`, `occurred_at`, `producer`, `schema_version`, `trace_id`, `tenant_id`, and an aggregate key used for ordering.

### IV.8 Projections (SHARE) (X-08, MUST)

- A consumer that needs another feature's data subscribes to its events and maintains a projection table in the consumer's own schema.
- `context.yml` declares `max_staleness` for each projection. If a use case cannot tolerate it, that use case is an ASK.
- [STR-002.12] Projections MUST be rebuildable from event history or a provider snapshot endpoint; the rebuild procedure is part of the consumer's workflows.

### IV.9 Cross-feature transactions (X-09, MUST NOT)

No transaction spans two features' schemas. Multi-feature business processes are sagas, built as orchestration Processes owned by the initiating feature (Harmonization H-20 to H-22), with steps each idempotent, each with a declared compensation.

### IV.10 Worked pattern: provider and consumer

```text
src/shared/kernel/capabilities/<capability>/   <capability>.contract (interface + kernel types only)
src/features/<provider>/                       context.yml provides: [<capability>]; emits <provider>.<entity>.<verb_past>.v1
src/features/<consumer>/
  infrastructure/ports/<consumer>.<need>.port  consumer-owned, feature-specific need
src/app/capability-bindings                    <capability> → <provider>
src/app/bridges/<consumer>__<provider>.bridge  implements <consumer>.<need>.port using <provider> exposes
src/app/modules                                [<provider>.module, <consumer>.module]
```

- [STR-002.13] `<consumer>` calls the kernel `<capability>` contract for the shared check and its own `<need>` port for its specific check. It never imports `<provider>`.
- Side effects of `<provider>` that others care about (audit, alerts, cache invalidation, follow-up work) are TELL events from `<provider>`'s outbox.
- Recurring work of `<provider>` is a workflow in its `domain/workflows/`, run by a `Lifecycle` that its module returns, with `roles: [worker]`.
- Extracting `<provider>` into its own package changes only `src/app/` bindings and bridges and adds a remote adapter in `src/infra/clients/` (C.8). `<consumer>` code is unchanged.

## Part V: Backend Feature Structure (Stateless Hexagonal Core)

A backend feature is a self-contained folder with a closed set of 19 roles: everything it needs to serve, persist, publish and run in the background lives inside it, and only its `index` is visible outside.

### V.1 Separation of paradigms (F-01, MUST NOT)

[STR-002.14] Backend hexagonal roles (`service`, `handler`, `queries`) and frontend triad roles (`state`, `controller`, `ui`) never share a feature folder. A capability with both sides has two features: `features/<feature>/` (backend package) and the frontend feature in the frontend package.

### V.2 Statelessness, precisely (F-02, MUST)

- `service`, `rules`, `machine` and `workflow` hold no mutable fields beyond injected dependencies. No in-memory state classes, no caches, no counters.
- [STR-002.15] Adapters MAY hold infrastructure state (circuit breaker windows, cache handles, pool references, rate-limit buckets). That state MUST be concurrency-safe and MUST be safe to lose on restart.
- [STR-002.16] Anything that must survive a restart lives in the feature's database schema or the broker.

### V.3 Role table and logical flow

Naming: `<feature>.{role}.[ext]` (`<feature>_{role}` for snake\_case languages). Tier C = always created. Tier X = created only when its trigger is declared in `context.yml`. All paths are relative to `src/features/<feature>/`.

| Step | Role | Path | Tier | Trigger / purpose |
| --- | --- | --- | --- | --- |
| 01 | router | `api/rest/v1/<feature>.router` | C\* | Mounts the feature's endpoints. \*Only when the feature has HTTP ingress |
| 02 | handler | `api/{protocol}/v1/<feature>.{protocol}.handler` | C\* | Parses input, opens the ingress span, maps results to envelopes. One file per protocol (Invariant C) |
| 03 | schema | `contracts/<feature>.schema` | C | Anti-corruption layer: `fromApi` validates and maps in, `toApi` maps out |
| 04 | types | `contracts/<feature>.types` | C | Domain models, input/output DTOs, domain error types (internal, not exported) |
| 05 | context | `context.yml` | C | Machine-readable declaration: ports, provides, asks, events, schema, roles, waivers (Part XI) |
| 06 | service | `service/<feature>.service` | C | Orchestrator: rules, machine, workflows, `UnitOfWork`, outbox writes, outbound ports |
| 07 | rules | `domain/rules/<feature>.rules` | X | Decision tables as data (priority, deny-override). Trigger: two or more business conditions decide an outcome |
| 08 | machine | `domain/machines/<feature>.machine` | X | Entity lifecycle with three or more states |
| 09 | workflow | `domain/workflows/<feature>.{process}.workflow` | X | Multi-step process inside one feature; cross-feature sagas are Processes (Harmonization H-21) |
| 10 | ports | `infrastructure/ports/<feature>.{target}.port` | C | Outbound contracts: repository, consumer ports for other features, external systems |
| 11 | adapters | `infrastructure/adapters/<feature>.{impl}.{target}.adapter` | C | Implementations of ports, wrapped in resilience decorators (Part VIII) |
| 12 | queries | `infrastructure/queries/<feature>.{engine}.queries` | X | Named, parameterized queries. Trigger: a persistence port exists |
| 13 | index | `index` (Go: package root) | C | Public surface: `Module`, provided capabilities, declared `exposes` (Part IV.5) |
| 14 | tests | `tests/<feature>.{tier}.test` | C | Tiers per Invariant F, plus mandatory `architecture` and `port-conformance` tiers |
| 15 | module | `<feature>.module` | C | Assembles the feature from injected infra: returns routes, handlers, lifecycles, migrations, topics, provided capabilities |
| 16 | lifecycle | `infrastructure/lifecycle/<feature>.{name}.lifecycle` | X | Long-running runner (consumer, scheduler, workflow runner) implementing kernel `Lifecycle` |
| 17 | migrations | `database/migrations/``<yyyymmddhhmmss>_<description>``.{up,down}.sql` (+ `seeds/`) | X | Schema changes for this feature's schema only. Trigger: persistence port exists |
| 18 | topics | `messaging/topics.yaml` | X | Topics this feature produces, with partitions, retention, keys. Trigger: feature emits events |
| 19 | generated | `generated/` | X | Output of code generators (sqlc, protoc, OpenAPI server stubs). Never hand-edited [STR-002.17] |

### V.4 Permitted multi-file invariants (F-03)

The default is exactly one file per role. These invariants allow more, and nothing else does:

- **A. Adapters per implementation.** One file per concrete adapter of a port: `<feature>.postgres.repository.adapter`, `<feature>.kafka.downstream.adapter`. All satisfy the same port and pass the same conformance suite against real infrastructure. No memory, fake, stub or mock adapter exists, in production or in tests.
- **B. Sub-services and sub-rules per sub-domain responsibility.** For example `authentication.service`, `authorization.service`, `token.service` with matching `domain/rules/*.rules`. Trigger: the responsibilities change for different reasons. If a sub-service is needed by another feature, that is a signal the feature should be split, not that the sub-service should be exported.
- **C. Handlers per ingress protocol.** `api/rest/v1/`, `api/events/v1/`, `api/grpc/v1/`, each with its own contract (G-04).
- **D. Queries per storage engine.** `<feature>.sql.queries`, `<feature>.vector.queries`, `<feature>.cache.queries`.
- **E. Workflows per process.** `<feature>.ingest.workflow`, `<feature>.reindex.workflow`, `<feature>.purge.workflow`.
- **F. Tests per pyramid tier.** `rules`, `machine`, `workflow`, `integration`, `schema`, plus `architecture` and `port-conformance` (Part XII).
- **G. Lifecycles per runner.** One file per long-running component: `<feature>.outbox-consumer.lifecycle`, `<feature>.prune-scheduler.lifecycle`.

### V.5 Closed file set (F-04, MUST)

- Only roles 01–19 and Invariants A–G may exist in a backend feature. No `helpers`, `utils`, `common`, `misc` or `temp` files.
- Logic that seems to need a helper belongs to an existing role: a mapping goes in `schema`, a decision in `rules`, a pure generic function in `src/shared/utils/` (only if it has no domain meaning), a query builder in `queries`.
- [STR-002.18] Agent scratch notes go in a git-ignored `.agent-notes.md`, never in `context.yml` or source.

### V.6 Canonical backend layout

```text
src/features/<feature>/
├── context.yml                                   # (05)
├── index.[ext]                                   # (13) public surface only
├── <feature>.module.[ext]                              # (15)
├── api/
│   ├── rest/v1/<feature>.router.[ext]                  # (01)
│   ├── rest/v1/<feature>.rest.handler.[ext]            # (02)
│   └── events/v1/<feature>.events.handler.[ext]        # (02) Invariant C
├── contracts/
│   ├── <feature>.types.[ext]                           # (04)
│   └── <feature>.schema.[ext]                          # (03)
├── service/<feature>.service.[ext]                     # (06)
├── domain/
│   ├── rules/<feature>.rules.[ext]                     # (07) X
│   ├── machines/<feature>.machine.[ext]                # (08) X
│   └── workflows/<feature>.{process}.workflow.[ext]    # (09) X
├── infrastructure/
│   ├── ports/<feature>.repository.port.[ext]           # (10)
│   ├── adapters/<feature>.postgres.repository.adapter.[ext]   # (11)
│   ├── queries/<feature>.sql.queries.[ext]             # (12) X
│   └── lifecycle/<feature>.{name}.lifecycle.[ext]      # (16) X
├── database/
│   ├── migrations/<yyyymmddhhmmss>_create-<feature>-schema.up.sql   # (17) X
│   ├── migrations/<yyyymmddhhmmss>_create-<feature>-schema.down.sql
│   └── seeds/dev.sql
├── messaging/topics.yaml                         # (18) X
├── generated/                                    # (19) X, never hand-edited
└── tests/
    ├── <feature>.rules.test.[ext]                      # (14)
    ├── <feature>.architecture.test.[ext]               # (14) mandatory
    └── <feature>.port-conformance.test.[ext]           # (14) mandatory when a port has 2+ adapters
```

In Go, everything except `index.go`, `<feature>.module.go`, `context.yml`, `database/`, `messaging/` and `generated/` moves under `internal/` so the compiler enforces the boundary (Appendix A).

### V.7 Naming (F-05, MUST)

- [STR-002.19] File and folder names are logical: they say what the thing is (`middleware.authentication`, `<feature>.events-consumer.lifecycle`), never where it sits in a sequence (`m01_`, `step3_`, `01-`).
- [STR-002.20] Order is declared in exactly one place per concern: the middleware chain file, the module registry, the resilience compose file, the lifecycle start order. Renaming or reordering never requires renaming files.
- [STR-002.21] Feature names are logical capability names, never team, project or customer names, so the contract reads the same in every project.
- [STR-002.22] **One exception: migrations.** Migration tools order files by a version prefix, so migrations are `<yyyymmddhhmmss>_<logical-description>.{up,down}.sql`. A timestamp, not a counter, so two branches never collide on the same number.

### V.8 Feature size signals (F-06, SHOULD)

Boundaries are the most expensive thing to get wrong, so size is checked by signals, not taste. Defaults live in `.package-meta.yaml` `thresholds:`; `check` warns when a signal fires, and the owner records the decision (split, merge, or keep with a reason) in `context.yml` `deviations:`.

| Signal | Default (a `thresholds:` parameter, source `decision: owner, 2026-12-11, recorded in this table`) | Suggests |
| --- | --- | --- |
| Sub-services under Invariant B | > 5 | Split: the feature holds several capabilities |
| Entity state machines | > 3 independent lifecycles | Split by lifecycle |
| Event types produced | > 10 | Split: too many reasons to change |
| Teams committing regularly (90 days) | > 1 | Split along team lines, or assign one owner |
| Two features ASK each other (both directions) | any | Merge, or turn one direction into TELL |
| Same pair joined by a saga in most of their operations | > 50% of operations | Merge: they are one consistency boundary |
| Two features always change in the same PR | > 70% of PRs (90 days) | Merge |
| Feature with one entity, no rules, no events | — | Fold into the feature that uses it, unless it is a planned extraction |

[STR-002.23] A signal is a prompt for a decision, never an automatic split. Split along how the code runs and changes, not along names (Part XIII.5, Shopify).

### V.9 Repair commands and overrides (F-07, MUST)

- Repair commands (Core Domain RC-01 to RC-10) are ordinary service methods (06) exposed through the feature's own router under `/ops/` routes. No new file kind.
- Each `/ops/` route requires the operator role in route authorization (M-01 step 9) and appears in the authorization matrix (Security VIII.3).
- Overrides (Core Domain DM-113) are rows in `<feature>.override`, created by the feature's migrations (17) and typed in `contracts/<feature>.types` (04); rules (07) read them.
- `context.yml` lists the repair commands a feature offers under `repair_commands:`.

## Part VI: Request Pipeline and Middleware Chain

[STR-002.24] Every ingress, HTTP, gRPC or event, passes the same ordered middleware chain from `src/infra/middleware/` before any feature code runs; features never re-implement cross-cutting concerns.

### VI.1 Mandatory HTTP/gRPC chain, outermost first (M-01, MUST)

| Order | Middleware | Responsibility | Fails with |
| --- | --- | --- | --- |
| 1 | Recover / Error | Catches panics and uncaught errors, maps to RFC 9457 Problem Details, never leaks stack traces, SQL or secrets | 500 problem+json [STR-002.25] |
| 2 | Trace | Extracts W3C `traceparent` / `tracestate` or starts a root span; binds `traceId` to the logger | — |
| 3 | Deadline | Sets `min(caller deadline, route maximum)` on the request context; propagates it downstream | 504 |
| 4 | Limits | Body size, header size, decompression ratio guard | 413 |
| 5 | Coarse rate limit | Per IP / client, before authentication, to protect the auth path | 429 |
| 6 | Authentication | Verifies token or mTLS identity; builds the kernel `Principal` | 401 |
| 7 | Tenant | Resolves tenant from verified claims only, never from request body or unverified headers | 403 [STR-002.26] |
| 8 | Fine rate limit | Per principal and tenant | 429 |
| 9 | Route authorization | Coarse check through kernel `Authorizer` (resource-level checks stay in the service) | 403 |
| 10 | Idempotency | For unsafe methods with `Idempotency-Key`: stores the response keyed by principal + route + key; replays it on retry; rejects same key with different body | 409 / 422 |
| 11 | Access audit | Writes an access record (who, route, outcome, traceId) to the \`platform\` schema or a durable local buffer, shipped asynchronously to the retained audit sink; never a synchronous call to an external sink on the request path | — [STR-002.27] |

Then: feature router (01) → handler (02) → schema (03) → service (06).

Order is fixed so that cheap rejections happen before expensive ones, identity exists before anything uses it, and errors from any later layer are still formatted by layer 1. A package MAY omit a middleware only by declaring it in `.package-meta.yaml` with a reason (for example an internal-only package with no tenants).

### VI.2 Event ingress chain (M-02, MUST)

| Order | Step | Responsibility |
| --- | --- | --- |
| 1 | Recover / Error | A failure never crashes the consumer loop; it routes to retry or DLQ per `messaging/policies/` [STR-002.28] |
| 2 | Trace | Continues the trace from event headers as a linked span |
| 3 | Deadline | Per-message processing budget |
| 4 | Schema | Validates `schema_version`; unknown major versions go to DLQ, not to the handler |
| 5 | Tenant and principal | From event envelope fields set by the producer, never inferred [STR-002.29] |
| 6 | Deduplication (inbox) | Records `event_id` in the consumer's `processed_events` table in the same transaction as the handler's writes; a duplicate is acknowledged and skipped |

Then: feature event handler (02, Invariant C) → schema → service.

### VI.3 Inbound flow (unchanged intent from 2.1, corrected locations)

```text
[Client / Producer]
      │  traceparent, deadline, credentials, Idempotency-Key
      ▼
[src/infra/middleware chain: VI.1 or VI.2]
      ▼
(01) router ─► (02) handler ─► (03) schema.fromApi ─► (04) types
      ▼
(06) service  ── child span ── UnitOfWork { (07) rules · (08) machine · (09) workflow
      │                                    repository writes + outbox append }
      ▼
(10) ports ─► (11) adapters [tracing · circuit breaker · retry · cache] ─► IO
```

### VI.4 Outbound response

- Success: the feature's envelope `{ success: true, statusCode, data, meta: { traceId } }` (further `meta` fields: API Contract III.1) produced by `schema.toApi`.
- Arazzo workflow files under `contracts/openapi/<feature>/v<n>/workflows/` are an allowed contract format (API Contract V-A).
- Decision records live in `docs/decisions/<number>-<slug>.md` at package level (Core Domain Part I-C).
- Failure: RFC 9457 Problem Details (`type`, `title`, `status`, `detail`, `instance`) with `traceId` as an extension member. Domain errors map to stable `type` URIs declared in `contracts/`.
- Every response carries `X-Trace-Id` (or the gRPC trailer equivalent).
- [STR-002.30] Internal error detail goes to logs and the span, never to the caller.

### VI.5 Edge cases

- **Deadline already expired on arrival:** reject at layer 3 without touching the service.
- **Client disconnects mid-request:** cancellation propagates through the context; the UnitOfWork rolls back unless commit already happened, in which case the outbox still publishes (the work is done; the idempotency record lets the client's retry see the result).
- [STR-002.31] **Long-running operations** (above the route deadline): return 202 with an operation resource; the work runs as a workflow under a lifecycle, never by extending HTTP timeouts.
- **Streaming endpoints** (SSE, WebSocket, gRPC streams): the deadline applies per message, authentication is re-validated on token expiry, and backpressure is mandatory.

