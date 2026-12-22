### C.3 Runtime topology and the four runtime paths

At runtime one image runs as three process roles (api, worker, migrate) over two data planes (database, broker), and every piece of work travels exactly one of four paths: request, event, background or change. Each path has four invariants; breaking any one of them causes data loss, duplication, a security hole or an outage.

#### C.3.1 Topology overview

```text
                         Clients · <other-package> (generated SDKs)
                         traceparent · credentials · deadline · Idempotency-Key
                                          │
                                          ▼
┌─ PROCESS ROLE: api ──────────── src/cmd/api ─────── Deployment · scales on request rate
│
│   infra/middleware chain
│        │
│        ▼
│   <feature>.router ─► <feature>.handler ─► <feature>.service ─► ports ─► adapters
│                                                  │                         │
│                                    ASK ──────────┤                         │
│                         kernel <capability>  or  bridge ─► <provider>     │
│
│   lifecycles started: none (unless context.yml lists role api)
└──────────────────────────┬────────────────────────────────────────────────┬────────────
                           │ UnitOfWork: one transaction per feature        │ outbound IO
                           ▼                                                ▼ (infra/resilience)
┌─ DATA PLANE: database ────────────────────────────    ┌─ EXTERNAL ──────────────────────
│   schema <provider>   role svc_<provider>             │   third-party APIs
│     <entity> tables · outbox · processed_events       │   <other-package> via infra/clients
│   schema <consumer>   role svc_<consumer>             └─────────────────────────────────
│     <entity> tables · projections · outbox · processed_events
│   role svc_outbox_relay: read/update outbox tables only
│   ✗ svc_<consumer> on schema <provider>   ✗ svc_<provider> on schema <consumer>
└──────────┬──────────────────────────────────▲─────────────────────────────────────────
           │ claim unpublished outbox rows    │ consumer writes + inbox rows (one tx)
           ▼                                  │
┌─ PROCESS ROLE: worker ───────── src/cmd/worker ──── Deployment · scales on consumer lag
│
│   infra outbox relay ··················· publishes ─────────────────────┐
│   <feature> events-consumer lifecycle ·· consumes  ◄───────────────────┐│
│   <feature> <process>-scheduler ········ runs only while holding lease ││
│   <feature> projection-rebuild ········· on demand                     ││
└────────────────────────────────────────────────────────────────────────┼┼──────────────
                                                                         │▼
┌─ DATA PLANE: broker ──────────────────────────────────────────────────────────────────
│   <feature>.<entity>.events        key = aggregate_id · producer: <feature> only
│   <feature>.<consumer-group>.dlq   owner from CODEOWNERS · alert · replay script
└───────────────────────────────────────────────────────────────────────────────────────

┌─ PROCESS ROLE: migrate ──────── src/cmd/migrate ─── Job · pre-deploy hook · once per release
│   applies features/*/database/migrations per schema · verifies schema.lock and topics.lock
└───────────────────────────────────────────────────────────────────────────────────────

┌─ OBSERVABILITY PLANE (all roles) ─────────────────────────────────────────────────────
│   traces · metrics · structured logs ─► collector ─► retained sinks (compliance retention)
└───────────────────────────────────────────────────────────────────────────────────────
```

#### C.3.2 Path 1: request path (synchronous)

```text
client
  │
  ├─ recover ──────────── catches everything below; Problem Details out
  ├─ trace ────────────── traceId bound to logs and spans
  ├─ deadline ─────────── budget = min(caller deadline, route maximum)
  ├─ request-limits ───── body / header / decompression caps
  ├─ client-rate-limit ── per client before identity exists
  ├─ authentication ───── verified Principal
  ├─ tenant-resolution ── tenant from verified claims only
  ├─ principal-rate-limit
  ├─ route-authorization  coarse check via kernel <capability>
  ├─ idempotency ──────── replay stored response for repeated key
  ├─ access-audit ─────── who · route · outcome · traceId
  ▼
<feature>.router ─► handler ─► schema.fromApi ─► service
                                                   │
                    ┌──────────────────────────────┼──────────────────────────────┐
                    ▼                              ▼                              ▼
             rules / machine            UnitOfWork { repository writes      ASK (≤ depth 2)
             (pure, no IO)                           outbox.append(event) }  kernel or bridge
                                                   │
                                                   ▼
                                     schema.toApi ─► envelope / Problem Details ─► client
```

| ID | Invariant | Why it exists | What breaking it looks like |
| --- | --- | --- | --- |
| P1-1 | Every request carries a deadline before feature code runs, and every downstream call uses only the remaining budget | A slow dependency cannot hold threads, connections and locks forever | Pool exhaustion and cascading timeouts across features |
| P1-2 | Identity and tenant come only from middleware-verified credentials; feature code never reads raw identity headers or body fields | One trusted source of who and which tenant | Cross-tenant data access through a forged header |
| P1-3 | One request makes at most one transaction per feature, and the state change plus its events commit together; the request path never calls the broker | Atomicity without distributed transactions | Lost or phantom events after a crash (dual write) |
| P1-4 | Synchronous fan-out is bounded: ASK depth ≤ 2, retries only in adapters, security capabilities fail closed | Latency and failure stay bounded and predictable | Retry storms, a request that waits on a chain of features, access granted during an outage |

#### C.3.3 Path 2: event path (asynchronous)

```text
<provider>.service
   │ UnitOfWork { change · outbox.append }            commit = the only publish decision
   ▼
<provider> schema · outbox row (unpublished)
   │ claim: SELECT … FOR UPDATE SKIP LOCKED  (or CDC)
   ▼
infra outbox relay ── produce (key = aggregate_id) ─► broker topic <provider>.<entity>.events
   │ mark published after broker acknowledgement            │
   ▼                                                        ▼
outbox row published                        <consumer> events-consumer lifecycle
                                                            │ VI.2 chain: recover · trace · deadline
                                                            │            schema-version check · tenant
                                                            ▼
                                     UnitOfWork { inbox insert(event_id)  ── duplicate? ack and skip
                                                  version check           ── stale? ack and skip
                                                  apply change · own outbox.append }
                                                            │
                                         commit ─► acknowledge / commit offset
                                                            │
                              failure ─► retry policy ─► <consumer-group>.dlq (owner alerted)
```

| ID | Invariant | Why it exists | What breaking it looks like |
| --- | --- | --- | --- |
| P2-1 | Producers never publish directly: outbox → relay → broker, partition key = aggregate ID | The database commit is the single source of truth for "it happened" | Events for rolled-back changes, or committed changes with no event |
| P2-2 | Consumers record the event ID in their inbox in the same transaction as their change, and acknowledge only after commit | Delivery is at-least-once everywhere | Double-applied changes or silently skipped events |
| P2-3 | Ordering is guaranteed only per aggregate; consumers discard versions at or below what they hold | Partitions and redelivery reorder events across aggregates | Old state overwriting new state |
| P2-4 | Failures are bounded: policy retries, then the DLQ with an owner; unknown major schema versions go straight to the DLQ | A poison message must not stop a partition | One bad event blocking all later events for hours |

#### C.3.4 Path 3: background path (scheduled and long-running)

```text
composition root (src/cmd/worker)
   │ builds modules · reads context.yml lifecycles · filters by process role
   ▼
<feature>.<process>-scheduler lifecycle ── start() ─► ready
   │
   │ every tick:
   │   acquire lease  ─── not held? skip tick (another replica runs it)
   │   compute due work from stored state (not from "last tick time" in memory)
   │   claim items     ─── SKIP LOCKED / partition ownership
   │   for each item: <feature>.<process>.workflow step(s)
   │        └─ each step: UnitOfWork { change · outbox.append } · idempotent by item ID
   │   renew or release lease
   ▼
stop() on shutdown ── finish current item within budget ── release lease ── return
```

| ID | Invariant | Why it exists | What breaking it looks like |
| --- | --- | --- | --- |
| P3-1 | Only the composition root starts runners; each runner is a `Lifecycle` declared in `context.yml` with the process roles it runs in | What runs where is a deployment decision, visible in one place | Hidden goroutines or timers started by constructors, running in every replica and every test |
| P3-2 | Work has one effect despite many replicas: a lease or claimed items, plus idempotent steps | Replicas scale horizontally; schedulers fire everywhere | The same job running N times in parallel |
| P3-3 | Progress lives in the feature's schema, and missed runs catch up from stored state | Deploys, crashes and pauses must not lose work | Work silently skipped after a restart |
| P3-4 | `stop()` drains within its budget; unfinished work is redelivered, never dropped | Rolling deploys stop pods constantly | Half-processed batches and duplicated side effects |

#### C.3.5 Path 4: change path (contracts, migrations, rollout)

```text
contract-only PR ── lint + breaking-change check (oasdiff / buf / schema registry)
   │ merged
   ▼
implementation PR ── architecture tests · conformance tests · migration linter
   │ merged → one image built
   ▼
release
   ├─ 1 migrate Job      expand-only migrations, compatible with the running (N-1) code
   ├─ 2 api rollout      canary → full; readiness requires schema.lock + topics.lock match
   ├─ 3 worker rollout   consumers drain, new pods resume from committed offsets
   └─ 4 later release    contract step (drop old columns, stop dual-publish after sunset)

rollback = previous image only; schema stays (it is N-1 compatible by construction)
```

| ID | Invariant | Why it exists | What breaking it looks like |
| --- | --- | --- | --- |
| P4-1 | Contract changes merge before the code that uses them, and breaking changes are rejected by tooling | Consumers and producers deploy independently | A consumer crashes on a renamed field |
| P4-2 | Migrations run before new code and stay compatible with the previous release (expand, then contract later) | During a rollout both versions run at once | Old pods failing on a dropped column mid-deploy |
| P4-3 | One image, many process roles; each role rolls out and rolls back separately, without schema rollback | Image and schema versions must not be coupled | A rollback that needs a destructive down-migration |
| P4-4 | `schema.lock` and `topics.lock` must match the runtime before a pod reports ready | Code must never run against a schema or topic set it was not built for | Pods serving traffic against a half-migrated database |

#### C.3.6 Process-role deployment mapping

| Process role | Entry point | Kubernetes object | Scales on | Readiness requires | Shutdown budget |
| --- | --- | --- | --- | --- | --- |
| api | `src/cmd/api` | Deployment + Service + HPA + PDB | Request rate, p95 latency | Middleware self-test, lock files match, critical dependencies reachable (Harmonization H-83) | Longest route deadline + drain margin |
| worker | `src/cmd/worker` | Deployment + HPA (lag metric) + PDB | Consumer lag, outbox lag | Consumers joined, relay running, lock files match | Longest batch + offset commit margin |
| migrate | `src/cmd/migrate` | Job (pre-deploy hook) | — (runs once) | — | Migration `lock_timeout` + `statement_timeout` |

In development all roles MAY run in one process (`roles: [api, worker]`); in production they are separate objects so each scales and fails independently.

### C.4 Cross-feature channels

Every arrow between two features passes through the kernel, a bridge in `src/app/`, or the broker; no arrow goes straight from one feature folder to another.

**ASK through a kernel capability (shared, hot-path need, X-02)**

```text
 src/features/<consumer>             src/shared/kernel                 src/features/<provider>
 ┌─────────────────────────┐   ┌──────────────────────────────┐   ┌─────────────────────────────┐
 │ <consumer>.service      │   │ capabilities/<capability>/   │   │ <provider>.<capability>     │
 │   calls the contract    │──►│   <capability>.contract      │◄──│   .provider.service         │
 │   with kernel types     │   │   (interface + kernel types) │   │   implements the contract   │
 └─────────────────────────┘   └──────────────▲───────────────┘   │   exported by index         │
                                              │                   └─────────────────────────────┘
                               src/app/capability-bindings  ── the only code that names both
                               exactly one provider per capability per process role
```

**ASK through a consumer port and a bridge (need specific to one consumer, X-03)**

```text
 src/features/<consumer>                 src/app/bridges                        src/features/<provider>
 ┌─────────────────────────────┐   ┌───────────────────────────────────┐   ┌──────────────────────────┐
 │ infrastructure/ports/       │   │ <consumer>__<provider>.bridge     │   │ index                    │
 │   <consumer>.<need>.port    │◄──│   implements <consumer>'s port    │──►│   functions declared in  │
 │   consumer types only       │   │   translates types both ways      │   │   context.yml exposes:   │
 └──────────────▲──────────────┘   │   no rules · no retries · no IO   │   └──────────────────────────┘
                │ used by          │   beyond delegating               │
       <consumer>.service          └───────────────────────────────────┘
```

**TELL through the outbox (default channel, X-01, D-03)**

```text
 src/features/<provider>          src/infra/messaging         broker                     src/features/<consumer>
 ┌──────────────────────────┐   ┌─────────────────────┐   ┌──────────────────────┐   ┌──────────────────────────────┐
 │ <provider>.service       │   │ outbox relay        │   │ <provider>.<entity>  │   │ <consumer>.events.handler    │
 │ UnitOfWork {             │   │ Lifecycle (worker)  │   │   .events            │   │   VI.2 chain → inbox check   │
 │   save(<entity>)         │──►│ claims rows from    │──►│ key = aggregate_id   │──►│   → <consumer>.service       │
 │   outbox.append(event)   │   │ <provider>.outbox   │   │                      │   │   (own UnitOfWork)           │
 │ }                        │   └─────────────────────┘   └──────────────────────┘   └──────────────────────────────┘
 └──────────────────────────┘
   one transaction, one schema         at-least-once                                    idempotent by event_id
```

**SHARE through a projection (read copy, X-08)**

```text
 <provider> ── TELL ── <provider>.<entity>.*.v{n} ──► <consumer>.events.handler
                                                          │ upsert only if aggregate_version > stored
                                                          ▼
                                     <consumer> schema: <provider>_<entity>_projection
                                     declared max_staleness in <consumer>/context.yml
                                                          ▲
                    <consumer>.projection.<need>.adapter (implements <consumer>.<need>.port)
                                                          │
                    <consumer>.projection-rebuild.lifecycle (replay or provider snapshot)
```

**Choosing the channel**

```text
Does the caller need the answer BEFORE it may change anything?
├── no ──────────────────────────────────────────────► TELL (event via outbox)
└── yes
    ├── Can the answer be up to max_staleness old? ─── yes ──► SHARE (own projection)
    └── no
        ├── Do 3+ features need the same check? ─── yes ──► ASK via kernel capability
        └── no ─────────────────────────────────────────────► ASK via consumer port + bridge
```

[STR-006.01] **Forbidden shapes (CI fails)**

```text
 <consumer> ──import──► <provider>/service|domain|infrastructure    ✗ G-02  (compiler blocks in Go profile)
 <consumer> ──SQL─────► <provider> schema tables                    ✗ G-08  (grants test fails)
 <provider>.service ──produce──► broker directly                    ✗ G-09  (outbox only)
 A ─ASK─► B ─ASK─► C                                                ✗ X-06  (depth > 2: redesign as TELL + SHARE)
 A ─ASK─► B ─ASK─► A                                                ✗ X-06  (cycle)
 bridge ──retry / rule──► provider                                  ✗ R-01, X-03
 two providers for one <capability> in one process role             ✗ X-02
```

