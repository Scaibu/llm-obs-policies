### C.1 Full package tree

A package with one capability provider feature and one consumer feature shows every package-level path; placeholders in angle brackets are replaced per project, and each feature's inside is expanded in C.2.

**Placeholder legend** (used throughout this atlas)

```text
<package>            package name                       e.g. the repository or service name
<feature>            any feature                        lowercase, logical, no ordinal prefix
<provider>           feature that provides a kernel capability or emits events others use
<consumer>           feature that asks a capability or consumes another feature's events
<capability>         kernel capability contract         e.g. an authorization or identity capability
<entity>             aggregate owned by a feature
<other-package>      another deployable package reached through a generated client
[ext]                language extension per Appendix A profile
```

```text
<package>/
├── .package-meta.yaml                     P-01  declared subsystems, contract version, process roles, owners
├── <language manifest>                    go.mod | pyproject.toml | package.json | Cargo.toml
├── <lockfile>
├── CODEOWNERS                             one owner per src/features/<feature>/ and per kernel path
├── <boundary lint config>                 import-rule config for Part XII (e.g. .golangci.yml, .importlinter)
├── violations.todo.yml                    XII.2 adoption ratchet; may only shrink
│
├── contracts/                             PUBLISHED wire contracts only (consumed outside the feature)
│   ├── openapi/
│   │   └── <feature>/v1/openapi.yaml      one per feature with REST ingress
│   ├── proto/
│   │   └── <feature>/v1/<service>.proto   only if gRPC is declared
│   ├── graphql/
│   │   └── <feature>/v1/schema.graphql    only if GraphQL is declared
│   ├── asyncapi/
│   │   └── <feature>/v1/
│   │       ├── asyncapi.yaml              channels the feature produces
│   │       └── <entity>.<verb_past>.json  one JSON Schema per event type and version
│   └── problems/
│       └── problem-types.yaml             stable Problem Details `type` URIs and their status codes
│
├── config/
│   ├── env.schema                         every variable, typed; per-feature namespace <FEATURE>_*
│   └── defaults.yaml                      non-secret defaults per environment
│
├── database/                              declarative, package-level, no runtime code
│   ├── topology.yaml                      replicas, quorum, schema list (generated from context.yml)
│   ├── roles.sql                          svc_<feature> per feature + svc_outbox_relay (generated)
│   ├── extensions.sql                     database extensions the package needs
│   └── schema.lock                        checksum of all feature migrations (generated)
│
├── messaging/                             declarative, package-level
│   ├── policies/
│   │   ├── retry.policy.yaml              attempts, backoff, jitter per consumer class
│   │   └── dead-letter.policy.yaml        DLQ naming, retention, owner lookup
│   └── topics.lock                        checksum of all feature topics.yaml (generated)
│
├── src/
│   ├── cmd/                               L-02 one composition root per process role
│   │   ├── api/main.[ext]                 serves HTTP / gRPC ingress
│   │   ├── worker/main.[ext]              runs consumers, outbox relay, schedulers
│   │   └── migrate/main.[ext]             applies feature migrations, verifies schema.lock
│   │
│   ├── app/                               Layer 3: the only code that knows more than one feature
│   │   ├── modules.[ext]                  L-03 explicit ordered list of feature modules
│   │   ├── process-roles.[ext]            role → routes, handlers, lifecycles to start
│   │   ├── capability-bindings.[ext]      <capability> → its single <provider>
│   │   └── bridges/
│   │       └── <consumer>__<provider>.bridge.[ext]   X-03 consumer port ← provider exposes
│   │
│   ├── api/                               shared ingress plumbing only, no feature routes
│   │   ├── server.[ext]                   HTTP / gRPC servers, graceful drain
│   │   ├── route-mounting.[ext]           mounts each Module's routes under /v{n}
│   │   └── health.[ext]                   /livez and /readyz from Lifecycle.ready()
│   │
│   ├── features/                          Layer 2: isolated islands (expanded in C.2)
│   │   ├── <provider>/
│   │   │   ├── context.yml
│   │   │   ├── index.[ext]
│   │   │   ├── <provider>.module.[ext]
│   │   │   └── api/ contracts/ service/ domain/ infrastructure/ database/ messaging/ generated/ tests/
│   │   └── <consumer>/
│   │       └── … same shape
│   │
│   ├── infra/                             Layer 1: every IO owner
│   │   ├── config/
│   │   │   ├── config.loader.[ext]        G-07 validates env.schema before boot
│   │   │   └── config.typed.[ext]         typed config objects handed to modules
│   │   ├── db/
│   │   │   ├── db.pool.[ext]              one shared pool; SET LOCAL ROLE per transaction
│   │   │   ├── db.unit-of-work.[ext]      kernel UnitOfWork implementation
│   │   │   ├── db.tenant-session.[ext]    sets the RLS tenant per transaction
│   │   │   └── db.migration-runner.[ext]
│   │   ├── messaging/
│   │   │   ├── messaging.producer.[ext]
│   │   │   ├── messaging.consumer-host.[ext]      runs the VI.2 event ingress chain
│   │   │   ├── messaging.outbox-writer.[ext]      kernel OutboxWriter implementation
│   │   │   ├── messaging.outbox-relay.[ext]       D-03 Lifecycle (SKIP LOCKED polling or CDC)
│   │   │   └── messaging.inbox.[ext]              D-04 processed-events helper
│   │   ├── middleware/                    VI.1; file names are logical, order lives in chain only
│   │   │   ├── middleware.chain.[ext]             declares order + startup self-test (M-01)
│   │   │   ├── middleware.recover.[ext]
│   │   │   ├── middleware.trace.[ext]
│   │   │   ├── middleware.deadline.[ext]
│   │   │   ├── middleware.request-limits.[ext]
│   │   │   ├── middleware.client-rate-limit.[ext]
│   │   │   ├── middleware.authentication.[ext]
│   │   │   ├── middleware.tenant-resolution.[ext]
│   │   │   ├── middleware.principal-rate-limit.[ext]
│   │   │   ├── middleware.route-authorization.[ext]
│   │   │   ├── middleware.idempotency.[ext]
│   │   │   └── middleware.access-audit.[ext]
│   │   ├── resilience/                    R-01 decorators; order lives in compose only
│   │   │   ├── resilience.compose.[ext]           tracing ∘ cache ∘ breaker ∘ bulkhead ∘ retry ∘ timeout
│   │   │   ├── resilience.tracing.[ext]   resilience.cache.[ext]   resilience.circuit-breaker.[ext]
│   │   │   └── resilience.bulkhead.[ext]  resilience.retry.[ext]   resilience.timeout.[ext]
│   │   ├── observability/
│   │   │   ├── observability.tracer.[ext]   observability.meter.[ext]
│   │   │   └── observability.logger.[ext]   observability.sampling.[ext]
│   │   └── clients/                       G-01 generated SDKs of OTHER packages
│   │       └── <other-package>/
│   │           ├── <other-package>.remote.adapter.[ext]   the one place with retries and timeouts
│   │           └── generated/
│   │
│   └── shared/                            Layer 0: pure (no IO, no state, no business logic)
│       ├── kernel/
│       │   ├── result  port-error  envelope  event-envelope
│       │   ├── unit-of-work  outbox-writer  repository
│       │   ├── rule-table  state-machine  workflow
│       │   ├── lifecycle  module  principal  clock  id-generator
│       │   ├── capabilities/
│       │   │   └── <capability>/<capability>.contract.[ext]   X-02 interface only
│       │   └── events/generated/          payload types generated from contracts/asyncapi
│       ├── errors/
│       ├── types/
│       ├── constants/
│       └── utils/                         generic pure functions with no domain meaning
│
├── deploy/                                declared targets only (P-01)
│   ├── docker/
│   │   ├── Dockerfile                     one image; process role chosen by entrypoint argument
│   │   └── compose/docker-compose.dev.yml
│   ├── helm/
│   │   ├── Chart.yaml   values.yaml
│   │   ├── env-values/values.{dev,staging,prod}.yaml
│   │   └── templates/
│   │       ├── deployment.api.yaml        one Deployment per long-running process role
│   │       ├── deployment.worker.yaml
│   │       ├── job.migrate.yaml           pre-deploy hook
│   │       └── service.yaml   hpa.yaml   pdb.yaml   configmap.yaml
│   ├── argocd/
│   │   ├── project.yaml   applicationset.yaml
│   │   └── applications/app.{dev,staging,prod}.yaml
│   ├── topology/network_map.yaml          sibling services: hosts, ports, protocols
│   └── release/deploy.sh   rollback.sh
│
└── scripts/
    ├── run/run.sh   run.prod.sh
    ├── migrate/migrate.sh   rollback.sh
    ├── test/test.unit.sh   test.integration.sh   test.architecture.sh
    └── generate/generate.contracts.sh   generate.clients.sh   generate.registry.sh
```

### C.2 One backend feature, fully expanded

Every role (01–19) and every permitted invariant (A–G) appears once below; a real feature contains only Tier C roles plus the Tier X roles its `context.yml` declares.

```text
src/features/<feature>/
│
├── context.yml                                        (05) declarations: provides, asks, events, ports, lifecycles
├── index.[ext]                                        (13) public surface: Module + provided capabilities only
├── <feature>.module.[ext]                             (15) assembles the feature from injected infra
│
├── api/                                               Invariant C: one folder per ingress protocol
│   ├── rest/v1/
│   │   ├── <feature>.router.[ext]                     (01) routes → handler methods
│   │   └── <feature>.rest.handler.[ext]               (02) parse, call service, map result/problem
│   ├── grpc/v1/
│   │   └── <feature>.grpc.handler.[ext]               (02) implements generated server interface
│   └── events/v1/
│       └── <feature>.events.handler.[ext]             (02) one method per consumed event type
│
├── contracts/                                         internal types (not the published wire contracts)
│   ├── <feature>.types.[ext]                          (04) entities, value objects, DTOs, domain errors
│   └── <feature>.schema.[ext]                         (03) fromApi validation + toApi mapping (ACL)
│
├── service/                                           Invariant B: one sub-service per responsibility
│   ├── <feature>.service.[ext]                        (06) default single orchestrator
│   ├── <feature>.<responsibility>.service.[ext]       (06) only when responsibilities change independently
│   └── <feature>.<capability>.provider.service.[ext]  (06) implements a kernel capability it provides
│
├── domain/
│   ├── rules/
│   │   ├── <feature>.rules.[ext]                      (07) X decision tables as data
│   │   └── <feature>.<responsibility>.rules.[ext]     (07) X Invariant B mirrored
│   ├── machines/
│   │   └── <feature>.<entity>.machine.[ext]           (08) X lifecycle with 3+ states
│   └── workflows/                                     Invariant E: one file per process
│       ├── <feature>.<process>.workflow.[ext]         (09) X multi-step process
│       └── (cross-feature sagas are Processes in orchestration/, Harmonization H-21)
│
├── infrastructure/
│   ├── ports/
│   │   ├── <feature>.repository.port.[ext]            (10) persistence contract
│   │   ├── <feature>.<external-system>.port.[ext]     (10) outbound to a third-party system
│   │   └── <feature>.<need>.port.[ext]                (10) consumer port satisfied by a bridge (X-03)
│   ├── adapters/                                      Invariant A: one file per implementation
│   │   ├── <feature>.postgres.repository.adapter.[ext]        (11)
│   │   ├── <feature>.<transport>.<external-system>.adapter.[ext]   (11) wrapped by infra/resilience
│   │   └── <feature>.projection.<need>.adapter.[ext]          (11) reads this feature's own projection
│   ├── queries/                                       Invariant D: one file per storage engine
│   │   ├── <feature>.sql.queries.[ext]                (12) X FLOW_<VERB>_<ENTITY>_<CRITERIA>
│   │   ├── <feature>.vector.queries.[ext]             (12) X
│   │   └── <feature>.cache.queries.[ext]              (12) X keys <feature>:<tenant>:…
│   └── lifecycle/                                     Invariant G: one file per runner
│       ├── <feature>.events-consumer.lifecycle.[ext]  (16) X roles: [worker]
│       ├── <feature>.<process>-scheduler.lifecycle.[ext]   (16) X schedule from context.yml
│       └── <feature>.projection-rebuild.lifecycle.[ext]    (16) X on-demand rebuild (X-08)
│
├── database/                                          (17) X owned by this feature only
│   ├── migrations/                                    version prefix required by migration tools (see V.7)
│   │   ├── <yyyymmddhhmmss>_create-<feature>-schema.up.sql       schema + grants to svc_<feature>
│   │   ├── <yyyymmddhhmmss>_create-<feature>-schema.down.sql
│   │   ├── <yyyymmddhhmmss>_create-<entity>-tables.up.sql        tables, tenant_id, RLS policies
│   │   ├── <yyyymmddhhmmss>_create-<entity>-tables.down.sql
│   │   ├── <yyyymmddhhmmss>_create-outbox-and-inbox.up.sql       outbox + processed_events
│   │   └── <yyyymmddhhmmss>_create-outbox-and-inbox.down.sql
│   └── seeds/
│       ├── development.sql
│       └── test.sql
│
├── messaging/
│   └── topics.yaml                                    (18) X topics produced: partitions, key, retention, owner
│
├── generated/                                         (19) X never hand-edited; regenerated in CI
│   ├── queries/                                       query code from queries/*.sql (e.g. sqlc)
│   └── server/                                        server interfaces from contracts/openapi|proto
│
└── tests/                                             Invariant F (Go profile: *_test files beside code)
    ├── <feature>.rules.test.[ext]                     pure decision tables
    ├── <feature>.machine.test.[ext]                   every transition and guard
    ├── <feature>.workflow.test.[ext]                  step order, failures, compensations
    ├── <feature>.schema.test.[ext]                    fromApi / toApi, fuzzing
    ├── <feature>.events-handler.test.[ext]            includes duplicate and out-of-order delivery
    ├── <feature>.integration.test.[ext]               real database / broker via containers
    ├── <feature>.repository.conformance.test.[ext]    one suite run against every repository adapter
    └── <feature>.architecture.test.[ext]              imports, closed file set, context.yml consistency
```

**Go profile delta.** Everything except `index.go`, `<feature>_module.go`, `context.yml`, `database/`, `messaging/` and `generated/` moves under `internal/`; file names use `<feature>_<role>.go`; tests sit beside the code they test as `*_test.go`; the architecture test sits at the feature root.

