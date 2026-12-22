## Part VIII: Partitioning and Sharding

Partitioning splits a table inside one database; sharding spreads tenants across databases. Both keep a tenant's consistency boundary on one node, route by a directory rather than arithmetic, and move data without changing its identity.

> [DAT-003.14] **Owner decision (2026-12-22).** Partitioning is used for scale. Where a value must be unique across partitions and does not include the partition key, keep it in a small unpartitioned key table, written in the same transaction as the row.

### VIII.1 Partitioning inside a database (DC-80, MUST)

- A table is partitioned when Appendix M-163 says its size exceeds what maintenance (vacuum, index rebuild, backup restore) can handle within the declared window, or when retention is enforced by dropping old data.
- The partition key is part of every primary and unique key.
- Time partitions are created ahead of need by a lifecycle (Structure Contract L-04), with lead time from Appendix M-166. A row that would land in a default partition is an incident: default partitions are either absent or monitored to stay empty, because rows in them block later partition creation.
- [DAT-003.01] Retention on partitioned tables is a partition drop, never a mass `DELETE`.

> [DAT-003.18] **Binding correction.** Request-path queries on a partitioned table MUST filter on the partition key so that partitions are pruned; a query plan that touches all partitions fails review.

> [DAT-003.19] **Binding correction.** Application roles have no DDL and the migrator does not run at runtime, so scheduled partition creation and expiry (L-04) MUST go through a `SECURITY DEFINER` function owned by the migrator that can only create and detach partitions of declared tables.

### VIII.2 Shard key (DC-81, MUST)

- The shard key is `tenant_id` unless a measured reason declares otherwise. Every request is tenant-scoped (Part VII), so a tenant's rows co-locate and every transaction stays on one shard.
- A tenant too large for one shard (Appendix M-161) is first moved up a tier (dedicated database or cell). Only if one database cannot hold it either does an entity group get a compound shard key `(tenant_id, {aggregate_id})`, declared in the field contract, and then every table in that consistency boundary uses the same compound key.
- The shard key is immutable (DC-21), present in every table of the entity group, and leads every primary key, unique key and foreign key.

### VIII.3 Co-location and transactions (DC-82, DC-83, MUST)

- **DC-82** All tables of one consistency boundary (types guide D7) share the shard key, so their foreign keys, constraints and transactions are local to one shard.
- **DC-83** Distributed transactions across shards are forbidden. A process that touches several shards is a saga (Integration Contract III.7).

### VIII.4 Routing, uniqueness and reference data (DC-84 to DC-87, MUST)

- **DC-84 Directory routing.** Requests are routed through the placement map (VII.5). Hash-modulo routing is forbidden: changing the shard count would move almost every tenant. Consistent hashing is allowed only behind the directory, as the default placement for new tenants, with per-tenant overrides.
- **DC-85 No cross-shard queries on request paths.** Lists, searches and reports that span tenants or shards run on exports or search projections (Integration Contract VII). Operational scatter-gather queries are bounded, audited and run with a platform role.
- **DC-86 Global uniqueness.** A database enforces uniqueness only within one shard. A value that must be unique across tenants (for example a globally unique handle or a public share token) is reserved in a global uniqueness registry, in one dedicated database, before the entity is created on its shard; the creation saga releases the reservation if the entity is not created. Uniqueness scoped to a tenant stays a normal shard-local constraint.
- **DC-87 Reference data on every shard.** Global reference tables (DC-75) are replicated to every shard, read-only, carrying a version; a shard serving a stale version beyond its declared staleness stops accepting writes that depend on it.

> [DAT-003.15] **Binding correction.** Under DC-88: (1) stop workflow starts and drain or cancel the tenant's running processes before the write freeze (Harmonization HE-40); (2) compare checksums in chunks before the freeze and recheck only the chunks changed since, so verification fits inside the freeze; (3) a schema migration wave and a tenant move MUST NOT run on the same source or target at the same time.

### VIII.5 Moving a tenant between shards, tiers or regions (DC-88, MUST)

```text
TENANT MOVE ─ owned by the platform; one move per tenant at a time
│
├── 1  PREPARE      target schema at the same migration version as the source
│                   target region allowed by the tenant's residency (DC-78)
├── 2  COPY         consistent snapshot of every feature's rows for the tenant
├── 3  STREAM       change capture from source to target until lag ≤ move.catchup_lag
│                   (Appendix M-167); idempotent apply, ordered per aggregate
├── 4  FENCE        placement.status = moving; fencing_epoch + 1
│                   source rejects writes carrying the old epoch
│                   write freeze duration ≤ move.max_freeze (Appendix M-167)
├── 5  DRAIN        final changes applied; source outbox drained or moved with its rows
│                   inbox and idempotency records move with the tenant (Measurement M-107, M-109)
├── 6  VERIFY       per table: row counts equal; checksums equal; FLOW_CHECK_* = 0 on target
│                   └── any mismatch ──► STOP: unfence, keep source, open an incident
├── 7  SWITCH       placement.shard = target; placement_version + 1; status = active
│                   routers re-read placement on version mismatch (DC-77)
├── 8  HOLD         source kept read-only for move.rollback_window
└── 9  RETIRE       source rows deleted with proof (Part XIII); placement history kept
```

Every step is idempotent and resumable from the move's operation record. A move that crosses regions is also a residency event and is recorded in the tenant's audit trail.

### VIII.6 Capacity and skew (DC-89, MUST)

Shard count, per-shard headroom, and the skew between shards are computed with Appendix M-164 and M-165 from measured per-tenant size and load, and recomputed on the triggers in Measurement Part XIV. New tenants are placed on the shard with the most headroom in their allowed regions.

## Part IX: Replicas, Read Consistency and Failover

[DAT-003.02] Every read declares how fresh it must be; a replica serves it only when its measured lag proves that freshness. Each tenant has exactly one writable copy at any moment, and failover never creates a second one.

### IX.1 Read consistency levels (DC-90, MUST)

Each read path in the field contract (`access_patterns.reads`) declares one level. The default is `strong`.

| Level | Guarantee | Served by | Required for |
| --- | --- | --- | --- |
| strong | Sees every committed write | Primary only | Authorization decisions, balances before a debit, uniqueness-dependent decisions, any read followed by a write that depends on it |
| session | Sees the caller's own earlier writes | Replica whose replay position ≥ the caller's last commit position, else primary | User-facing reads right after the user's own change |
| bounded | At most `max_staleness` old | Replica with measured lag ≤ bound (Appendix M-168), else primary | Lists, dashboards, projections, search |

### IX.2 Read routing

```text
READ with declared level
│
├── strong ─────────────────────────────────────────────────► PRIMARY
│
├── session
│     └── caller carries commit_position from its last write (opaque token)
│           ├── some replica replayed ≥ commit_position ───────► that REPLICA
│           └── none ─────────────────────────────────────────► PRIMARY
│
└── bounded(max_staleness)
      └── replicas with measured lag ≤ max_staleness − Q_q(t_query)   (M-168)
            ├── one or more ──────────────────────────────────► least-loaded REPLICA
            └── none ─────────────────────────────────────────► PRIMARY
                  └── primary over its read budget ──► shed per declared priority (Integration IX.4)
```

### IX.3 Replica rules (DC-91 to DC-94, MUST)

- **DC-91 Lag is measured, not assumed.** Replay lag in seconds is measured continuously per replica (Measurement M-100 applied to replication). A replica whose lag measurement is missing is treated as infinitely stale.
- **DC-92 Replicas are read-only by the database**, not by convention. Application roles on replicas cannot write; writes always go to the tenant's primary.
- **DC-93 Replay conflicts are declared.** Long queries on a replica either delay replay (raising lag) or are cancelled by the database. Each replica pool declares which it allows. Request-serving replicas cancel long queries and set a statement timeout below the replay-delay limit; analytic work uses separate replicas or exports.
- **DC-94 Commit positions are opaque.** The session token is issued by the data layer and never parsed by clients; its format may change with the database.

> [DAT-003.20] **Binding correction.** The DC-94 session token MUST identify the shard and the database timeline its position belongs to, one position per shard written. A token from another timeline after failover is served from the primary, never compared.

### IX.4 Durability and failover (DC-95, DC-96, MUST)

- **DC-95 Durability per data class.** Each entity declares its required RPO (Measurement M-121). Entities that may lose no committed write (ledgers, audit records) are written with synchronous replication to at least one standby; the added commit latency is measured and included in the route budget (Measurement M-41). Other entities may use asynchronous replication with their measured RPO.
- **DC-96 Single writer through failover.** Promotion of a standby requires that the old primary is fenced first (demoted, network-isolated, or its storage revoked), so two primaries never accept writes. Clients reconnect through the endpoint mechanism with DNS and connection lifetimes per Integration Contract I-67 and I-149. A transaction in flight during failover has an unknown outcome and is resolved by its idempotency key, never by blind resubmission.

### IX.5 Multi-region (DC-97, MUST)

- Every tenant has one home region that holds its only writable copy. Other regions hold read-only replicas, used for bounded reads and disaster recovery, within the tenant's residency (DC-78).
- [DAT-003.03] Multi-primary writes for the same tenant are forbidden. Merging concurrent writes cannot preserve unique constraints, foreign keys or ledger invariants.
- Moving a tenant's home region is a tenant move (VIII.5). A regional failover is an emergency tenant move with the reconciliation of Integration Contract XVII.3.

### IX.6 Other read copies (DC-98, MUST)

[DAT-003.04] Caches, search indexes and projections are replicas too. They follow the same staleness declaration (`bounded` with their `max_staleness`), are never used for `strong` reads, and can be rebuilt from the source (DC-57).

## Part IX-A: Caching

[DAT-003.05] The database is the only durable source of truth; caches carry read load so the database can be sized for writes, cache misses and recovery, never for every read. A cache may be lost at any moment without losing data, and may never make a read staler than its declared bound.

### IX-A.1 Division of labour (DC-150, MUST)

```text
                 ┌────────────────────────────────────────────────────────────┐
READS  ─────────►│ L1 in-process cache   tiny, short TTL, per instance        │── hit ──► response
                 └──────────────┬─────────────────────────────────────────────┘
                                │ miss
                 ┌──────────────▼─────────────────────────────────────────────┐
                 │ L2 shared cache       tenant-keyed, versioned values       │── hit ──► response
                 └──────────────┬─────────────────────────────────────────────┘
                                │ miss (single-flight per key, DC-155)
                 ┌──────────────▼─────────────────────────────────────────────┐
                 │ replica (bounded reads, Part IX) or primary (strong)       │──► fill L2 then L1
                 └────────────────────────────────────────────────────────────┘

WRITES ─────────► PRIMARY only ─ commit ═► outbox event ═► invalidator ═► version tombstone in L2
                                                                 ═► broadcast L1 eviction
```

- [DAT-003.06] Writes never go to a cache first. Write-behind caching is forbidden for every table, because an acknowledged write could be lost with the cache. Write-through is forbidden for critical tables (DC-15).
- [DAT-003.07] Invalidation happens after commit, driven by the outbox (Structure Contract VII.3) or change capture, never inside the transaction: a transaction that rolls back must not have touched the cache.

### IX-A.2 What may be cached (DC-151, MUST)

Each entity declares a cache policy in its field contract:

```yaml
cache:
  allowed: <true | false>
  reads: [<read path names declared bounded>]     # never strong reads (Part IX.1)
  ttl: <parameter key>                             # Measurement M-118
  negative_ttl: <parameter key>                    # for "not found", bounded by creation visibility
  tiers: [<l1>, <l2>]
  key: "{feature}:{entity}:{tenant_id}:{id}:s<schema_version>:n<norm_version>"
  invalidation: <outbox event types>
```

[DAT-003.08] Forbidden in caches: `strong` reads (authorization decisions, balances before debits), secrets, data whose class the cache store is not approved for, and anything whose staleness bound is shorter than the measured invalidation lag.

> [DAT-003.16] **Binding correction.** DC-153 holds only while the version tombstone survives its TTL. Tombstones MUST be kept where memory pressure cannot evict them early (no `allkeys-*` eviction policy on that store). If that cannot be guaranteed, the fill path MUST check the version against the database.

### IX-A.3 Correctness rules (DC-152 to DC-155, MUST)

- **DC-152 Keys** contain feature, entity, tenant, identifier, schema version and normalizer version. A key without a tenant is rejected by the cache client (Integration Contract I-158).
- **DC-153 Versioned values.** Every cached value carries the entity's `version` (DC-62). Invalidation never deletes a key: it writes a tombstone carrying the new version, with a short TTL. A fill writes only if the cache holds nothing, or holds a value or tombstone with an older version (atomic compare-and-set). This closes the stale-fill race in IX-A.5: a slow reader can no longer overwrite a newer state with an old one.
- **DC-154 TTL always.** Every entry has a TTL from Measurement M-118, with jitter (M-119). Invalidation reduces staleness; TTL bounds it when an invalidation is lost.
- **DC-155 Stampede protection.** Misses on the same key are coalesced (single-flight within a process; a short lease across processes for expensive keys). Hot keys use probabilistic early recomputation: a reader refreshes early when `now − δ·β·ln(rand()) ≥ expiry`, where δ is the last recomputation time ([Vattani et al., VLDB 2015](https://cseweb.ucsd.edu/~avattani/papers/cache_stampede.pdf); [summary](https://upstash.com/kb/thundering-herd-problem-cache-stampede.md)).

### IX-A.4 Capacity and failure (DC-156 to DC-159, MUST)

- **DC-156 Required hit ratio.** The cache must achieve the hit ratio computed by E-66 so that miss traffic plus writes fit the database's capacity. The ratio is measured per key family, not assumed.
- **DC-157 Surviving cache loss.** The design states which holds: the database can absorb all reads at peak without the cache (E-77), or a declared degraded mode applies when the cache is lost (serve from L1 only, shed low-priority reads, read-only mode). Recovery warms the cache at a rate limited by E-73.
- **DC-158 Cache is never on the write path.** Cache timeouts are short (Measurement M-42); a cache failure falls back to the database within the bulkhead limit (Measurement M-65), and never fails or delays a write.
- **DC-159 Hot keys** are detected by per-key request rate and served from L1 replicas of the key; a key whose rate exceeds one cache node's measured capacity is split or replicated.

### IX-A.5 Known race: stale fill after invalidation

&#91;embedded content: stale cache fill · race between a slow reader and an invalidation\]

The reader's database read (step 2) happens before the writer's commit (step 3), but its cache fill (step 5) happens after the invalidation (step 4). With plain deletes the cache then serves the old version until its TTL expires; with version tombstones the late fill is refused.

### IX-A.6 Security and privacy (DC-160, MUST)

[DAT-003.09] Cache connections use TLS and authentication; tenants never share a key namespace; personal data is cached only when the store is approved for its class; erasure (Part XIII.3 step 3) deletes cached copies by key and confirms.

### IX-A.7 Verification (DC-161, MUST)

A sampler compares cached values with the database for random keys; the sample size for detecting a stale-value rate above the declared maximum comes from Measurement M-05. Hit ratio, stale-sample rate, invalidation lag and eviction rate are exported per key family.

## Part X: Ingress, Staging, Quarantine and Error Mapping

[DAT-003.10] Input is parsed strictly into typed values or rejected with field-level reasons; bulk and external data lands in staging, is promoted by one idempotent upsert, and anything invalid is quarantined with an owner, never dropped.

### X.1 Strict parse (DC-100, DC-101, MUST)

- **DC-100** `fromApi` returns a `Result`. Failure is a typed `ValidationError` with field paths, never a thrown exception and never a silently fixed value. Unknown fields are rejected; missing required fields are rejected; there is no implicit coercion (`"5"` is not `5`, `""` is not null).
- **DC-101** Normalization at ingress uses only the declared normalizers (Part IV), in the declared order, and the canonical value is what is stored.

> [DAT-003.17] **Binding correction.** Quarantined raw payloads are personal-data copies: they MUST be in the field registry and covered by retention and erasure (DC-131, DC-132). Replaying a quarantined record MUST NOT overwrite newer data: compare the source version or event time first, and keep it in quarantine when that order cannot be established.

### X.2 Staging for external and bulk data (DC-102, DC-103, MUST)

```text
PARTNER FILE │ IMPORT │ WEBHOOK │ QUEUE
│
├── 1  LAND        {feature}.staging_{source}
│                  tenant_id from the verified integration binding (DC-103), never from the payload
│                  source, received_at, payload_hash, raw payload
│                  UNIQUE (tenant_id, source, payload_hash) ──► duplicate delivery = no-op
├── 2  VALIDATE    same generated schema as the API path (DC-104)
│      ├── valid ──► 3
│      └── invalid ──► {feature}.quarantine_{source}
│                      reason, field paths, normalizer version, received_at
│                      owner alerted on age and count (Measurement M-100 applied to quarantine)
├── 3  PROMOTE     one upsert on the declared natural key (DC-106)
└── 4  RECORD      staging row marked promoted with the target id; retained per Part XIII

QUARANTINE ──► fix at source or fix the contract ──► replay from staging, idempotently
```

- **DC-102** Every external or bulk source has a staging table and a quarantine table in the owning feature's schema. Rejected data is never deleted unread; quarantine has an owner, an age alert and a replay procedure.
- **DC-103** The tenant of external data is the tenant bound to the verified credential, signature or channel it arrived on (Integration Contract I-156). A `tenant_id` field inside the payload is validated against that binding and rejected on mismatch.

### X.3 One definition of valid (DC-104, MUST)

Ingress schemas and domain types are generated from the field contract or migration, or tested against the database by the round-trip and negative tests of Part XIV. A hand-written duplicate rule that can drift fails CI.

### X.4 Constraint error mapping (DC-105, MUST)

```text
SQLSTATE class 23 (integrity) + constraint name
│
├── registry entry exists ──► domain error kind + stable Problem Details type
│     {table}_{col}_ck   ──► VALIDATION.{RULE}          kind rejected ─► 422 RULE_VIOLATED
│     {table}_{key}_uk   ──► CONFLICT.DUPLICATE_{KEY}   kind conflict ─► 409 DUPLICATE_RESOURCE
│     {table}_{ref}_fk   ──► VALIDATION.UNKNOWN_{REF}  kind rejected ─► 422; CONFLICT.IN_USE on delete, kind conflict ─► 409
│     {table}_{rule}_ex  ──► CONFLICT.OVERLAP_{RULE}     kind rejected ─► 422 RULE_VIOLATED (API III-A.5 owns the status)
│
└── no entry ──► INTERNAL error; never exposed raw; CI fails for any constraint without an entry
```

[DAT-003.11] Business code never inspects database error text; it receives only the mapped domain error (Structure Contract E-01).

### X.5 Upserts (DC-106, MUST)

- The conflict target is exactly one declared unique constraint.
- [DAT-003.12] An update on conflict applies only when the incoming record is newer by the entity's version or the source's sequence (Measurement M-126); an older record is acknowledged and ignored, never written over newer data.
- [DAT-003.13] An upsert never clears a column the incoming record does not carry; absent is not null (DC-30).

