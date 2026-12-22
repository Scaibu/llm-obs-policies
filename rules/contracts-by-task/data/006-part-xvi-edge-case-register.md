## Part XVI: Edge-Case Register

These are the data situations that most often cause silent corruption or cross-tenant exposure; each has a decided resolution so nobody improvises during an incident.

### XVI.1 Tenancy

| Situation | Resolution | Rules |
| --- | --- | --- |
| A pooled connection still carries the previous request's tenant | Tenant context is transaction-scoped only; connection-reuse test | DC-73, DC-141 |
| A background job must process all tenants | Iterate tenants; one transaction per tenant with that tenant's context; never a bypass role | DC-73, DC-74 [DAT-006.01] |
| Payload claims a different tenant than its credential | Reject on mismatch | DC-103 |
| Tenant suspended while a saga is running | Writes for the tenant are rejected; the saga pauses or compensates per its declared policy | DC-71 |
| Two tenants must merge (acquisition) | Migration saga: rows copied into the surviving tenant with new identifiers, an old-to-new mapping table, directory aliases so old public IDs resolve; the old tenant is offboarded afterwards. `tenant_id` is never updated in place | DC-21, DC-88, DC-134 [DAT-006.02] |
| One tenant must split | Same saga in reverse: rows for the new tenant copied with new identifiers and aliases | DC-21, DC-88 [DAT-006.03] |
| A tenant outgrows the pooled tier | Tier move after Appendix M-161 or M-162 crosses its declared limit | DC-70, DC-88 |

### XVI.2 Sharding and placement

| Situation | Resolution | Rules |
| --- | --- | --- |
| A router serves a stale placement after a move | Writes carry placement version and epoch; the old shard rejects them; the router re-reads | DC-77, DC-88 |
| A move fails between copy and switch | Resume from the operation record; the source stays authoritative until step 7 | DC-88 |
| Rows are left behind on the old shard | Placement-consistency check finds them; deletion with proof | DC-120 |
| Two tenants claim the same global handle at once on different shards | The global uniqueness registry decides; the loser's creation saga fails cleanly | DC-86 |
| A report needs data across all tenants | Served from exports or search projections, never from shards | DC-85 [DAT-006.04] |
| Shards hold different versions of a reference table | Writes that depend on it stop on shards beyond the declared staleness | DC-87 |
| A whole shard is lost | Restore, then reconciliation before effects resume (Integration Contract XVII.3) | DC-95 |

### XVI.3 Replicas

| Situation | Resolution | Rules |
| --- | --- | --- |
| A user does not see their own change | Session reads with a commit-position token | DC-90 |
| An authorization check reads from a replica and misses a revocation | Authorization reads are `strong`; lint forbids replica routing for them | DC-90 |
| Replica lag spikes during a migration or backfill | The backfill throttle pauses on lag; bounded reads fall back to the primary | DC-112 |
| Long analytic queries on a replica are cancelled | Analytic work runs on separate replicas or exports | DC-93 |
| Failover happens during a write | Outcome unknown; resolved by idempotency key | DC-96 |
| The old primary keeps accepting writes after failover | Fencing before promotion; drill evidence | DC-96 |
| An integrity check on a lagging replica reports a fixed violation | Confirmation on the primary before alerting | DC-121 |

### XVI.4 Keys, model and migrations

| Situation | Resolution | Rules |
| --- | --- | --- |
| A normalizer upgrade merges previously distinct keys | Collision scan per tenant; recorded decision per collision | DC-48, DC-116 |
| Two languages canonicalize differently | Golden vectors in every language block the build | DC-41 |
| A database or library upgrade changes collation results | Identity columns use binary collation; collation-dependent indexes are rebuilt and verified before traffic | DC-44 |
| An old reader meets a new enum value | Treated as unknown and counted, never mapped to a default | DC-35 [DAT-006.05] |
| A soft-deleted row blocks re-creation | Partial unique index over live rows | DC-66 |
| A ledger entry was wrong | A correcting entry references it; nothing is edited | DC-65 |
| A time-ordered internal ID reveals creation time | Internal IDs never leave the feature; public IDs are random | DC-20 [DAT-006.06] |
| A constraint stays NOT VALID indefinitely | Deadline enforced by CI | DC-111 |
| A schema change hits a shard during a tenant move | Changes for those shards are frozen during the move | DC-115 |
| Two branches add migrations with the same `<yyyymmddhhmmss>` prefix | CI checks that version prefixes are unique across the feature's migrations on the merge result; the second PR fails and is renamed. The runner never applies two files under one version. Test: migration lint, Testing Contract tier 1 | Harmonization H-76a [DAT-006.07] |
| A migration merges with a timestamp older than one already applied (long-lived branch) | The runner refuses to apply an unapplied version older than the newest applied one and fails the deploy; it never skips it silently. The author re-stamps it, and it still passes the run-twice and previous-release checks. Test: `<feature>.integration.test` migration run on a database with a newer version applied | H-76a, DM-108 [DAT-006.08] |
| The previous release reads a row or state value the current release introduced | It treats the value as unknown: reads it, keeps it on write, never maps it to a default and never transitions out of it; the expand release that can read the value ships before the release that writes it. Test: `<feature>.integration.test`, previous release on new data (TS-43) | DC-35, Core Domain DM-108 [DAT-006.09] |

### XVI.5 Production issues that stop or slow the database

> [DAT-006.12] **Binding correction.** P-03 also covers MultiXact ID and member wraparound, which foreign-key and row share locks consume: monitor its age and alert the same way as transaction ID age.

| ID | Issue | How it happens | Prevention and detection |
| --- | --- | --- | --- |
| P-01 | Lock queue pile-up | A DDL statement waits for a strong lock behind one long query; every later query on the table queues behind the waiting DDL, so a cheap migration stops all traffic (diagram below) | `lock_timeout` on every migration (XI.6); retry with backoff; kill long queries before DDL windows; alert on lock-wait chains |
| P-02 | Long or idle transactions | An open transaction holds locks and keeps old row versions alive, so vacuum cannot clean them; tables bloat and queries slow | `idle_in_transaction_session_timeout` per role (DC-178); alert on oldest transaction age |
| P-03 | Transaction ID wraparound protection | Transaction IDs are 32-bit; tables must be vacuumed before roughly two billion transactions pass ([docs](https://www.postgresql.org/docs/15/routine-vacuuming.html)). Long transactions, abandoned replication slots and orphaned prepared transactions block freezing until the database stops accepting writes ([Google Cloud](https://cloud.google.com/sql/docs/postgres/txid-wraparound)) | Monitor transaction age per database and table; E-21 time-to-limit alert; never disable autovacuum on busy tables |
| P-04 | Disk filled by retained WAL | An abandoned replication slot or a stalled archiver keeps every WAL file; the disk fills and the primary stops | Cap WAL retained by slots; alert on slot lag and archive failures; E-30 |
| P-05 | Connection exhaustion | Autoscaling adds replicas, each with a full pool | Measurement M-68 at maximum replica count; pooler in front of the database |
| P-06 | Invalid index left behind | A failed `CREATE INDEX CONCURRENTLY` leaves an INVALID index; re-running with `IF NOT EXISTS` silently does nothing because validity is not checked ([source](https://dev.to/mickelsamuel/create-index-concurrently-the-complete-postgresql-guide-b7m), [example](https://github.com/open-metadata/OpenMetadata/pull/30032)) | Runner verifies index validity after every concurrent build (XI.8); drop and rebuild invalid indexes |
| P-07 | Operating system collation change | A C library upgrade changes text sort order; existing indexes become wrong: unique constraints stop catching duplicates, foreign keys answer wrongly, rows sit in the wrong range partition ([Percona](https://percona.com/blog/ten-ways-a-glibc-change-can-break-your-postgresql-cluster), [Atlassian](https://jira.atlassian.com/browse/BSERV-12304)) | Identity and uniqueness columns use a deterministic, version-stable collation (DC-44); index integrity checks after any OS image change; rebuild before allowing writes |
| P-08 | Identifier overflow | A 32-bit key reaches its maximum | No 32-bit identifiers (Part II); range checks on counters |
| P-09 | Replica query cancellation and lag | Replay conflicts cancel replica queries or delay replay | DC-93; dedicated analytic replicas |
| P-10 | Two primaries | Failover without fencing | DC-96; fencing drill evidence |
| P-11 | Plans go bad after bulk changes | Statistics are stale after a large backfill or load | Analyze after every backfill batch set; plan regression checks on critical queries |
| P-12 | Deadlocks | Two transactions lock the same rows in different orders | Lock rows in a declared key order; a deadlock is re-run inside the unit of work within `api.tx.retry_budget`, then surfaced as `unavailable` (API III-A.5) |
| P-13 | Unbounded queries | A list without a limit or an N+1 loop over a large fan-out | Keyset pagination (Structure Contract D-07); fan-out bounds (DC-58); query cost limits per role |

&#91;embedded content: P-01 lock queue pile-up · one waiting DDL statement\]

The ALTER itself may take milliseconds once it gets its lock; the outage comes from the wait, because the database queues every later request behind the waiting exclusive lock.

### XVI.6 Data corruption sources

> [DAT-006.13] **Binding correction.** Where C-02 uses SERIALIZABLE, the whole transaction MUST be retried on SQLSTATE 40001, a bounded number of times with all preconditions rechecked (Core Domain DM-46); when attempts run out, return a retryable conflict, never INTERNAL.

| ID | Corruption | Mechanism | Rule that prevents it |
| --- | --- | --- | --- |
| C-01 | Lost update | Read, modify in code, write back without a version check | DC-61, DC-62 |
| C-02 | Write skew | Two transactions each read an overlapping set and write different rows; each is valid alone, together they break an invariant. Snapshot isolation (PostgreSQL REPEATABLE READ) allows it (diagram below) | Invariants across rows run under SERIALIZABLE, or are enforced by a constraint (EXCLUDE, UNIQUE) or an explicit lock on the rows that define the invariant |
| C-03 | Dual write | Database commit and broker publish are separate | Outbox (Structure Contract VII.3) |
| C-04 | Backfill overwrites newer data | A batch reads old values and writes after the application changed the row | Backfill updates carry `WHERE version = <read version>` and skip on mismatch |
| C-05 | Mass write without predicate | `UPDATE` or `DELETE` missing its key condition | Write paths go through conditional statements in `queries/`; break-glass SQL requires an expected row count asserted before commit |
| C-06 | Silent type corruption | Floats for money, timestamps without zone, replaced encoding errors, truncated text | DC-31 to DC-34 |
| C-07 | Cascading deletion | A delete cascades through relationships nobody reviewed | No CASCADE on critical tables (DC-18); CASCADE listed in field contracts |
| C-08 | Clock-ordered overwrite | "Last write wins" by timestamp across nodes | Versions and sequences decide order, never clocks (Measurement M-126) |
| C-09 | Stale or poisoned cache | Late fill after invalidation; wrong tenant in key | DC-152, DC-153 |
| C-10 | Storage corruption | Torn pages, failing disks, firmware bugs | Data checksums on (default for new clusters since PostgreSQL 18, [release notes](https://www.postgresql.org/docs/current/release-18.html)); index integrity checks; verified backups (E-31) |
| C-11 | Lost writes after failover | Promotion of an asynchronous replica | DC-95 durability class; reconciliation (Integration Contract XVII.3) |
| C-12 | Merged identities | Normalizer change maps distinct keys together | DC-116 collision procedure |
| C-13 | Row written to the wrong tenant | Application bug sets the wrong tenant | RLS `WITH CHECK` (DC-72); tenant from verified identity only |
| C-14 | Restore into the wrong place | Backup restored over the wrong environment or tenant | Audited restores; environment and tenant identity checked before restore |
| C-15 | Idempotency key reused with different data | A client reuses a key for a different request | Key bound to a payload hash; mismatch rejected (Structure Contract M-01 step 10) |

&#91;embedded content: C-02 write skew · snapshot isolation lets both commits through\]

Neither transaction overwrote the other's row, so version checks (C-01) do not catch it. Only serializable isolation, explicit row locks or a database constraint can.

### XVI.7 Invariant register (must hold at all times)

```text
INV-01  every tenant-scoped row has tenant_id = its tenant_ref row, and RLS forbids any other
INV-02  every row has exactly one owning feature; only that feature's role can write it
INV-03  no foreign key crosses a feature schema
INV-04  every identity value is immutable after insert
INV-05  every natural key is unique per tenant under its canonical form and normalizer version
INV-06  every state change follows an allowed transition and increments version
INV-07  every ledger is append-only, and stored balances equal the sum of entries per currency
INV-08  every state change that others must know about has an outbox row in the same transaction
INV-09  every tenant has exactly one writable home copy; every write carries the current fencing epoch
INV-10  every cached value is no older than its declared bound and never newer-overwritten by older
INV-11  every derived copy can be rebuilt from its source and matches it within its staleness bound
INV-12  every constraint is named, validated and mapped to a domain error
INV-13  every erasure reaches every registered copy, with proof, within the declared deadline
INV-14  every role holds only the privileges its migrations grant
```

Each invariant maps to the constraints, checks and tests listed in Parts I to XV; a broken invariant is an S1 incident.

## Appendix: Formulas for Tenancy, Sharding and Replicas

These formulas extend the Integration Measurement Contract (M-160 to M-170) and follow its rules: every input MEASURED, DOCUMENTED or DECLARED with a source, validity conditions checked, rounding toward safety.

### A.1 Tenant size and placement

**M-160 Tenant usage vector.** For each resource r (storage bytes, write rate, read rate, connections, replication volume), measured per tenant t at peak (Measurement M-V3):

```latex
\mathbf{u}_t = \big(u_{t,1}, \dots, u_{t,R}\big)
```

**M-161 Tenant share of a shard.** C\_r = shard capacity for resource r at the maximum safe utilization (Measurement M-71). A tenant's share is its largest share across resources; above the DECLARED limit s\_max it moves up a tier (DC-70):

```latex
s_t = \max_{r} \frac{u_{t,r}}{C_r} \;\le\; s_{max}
```

**M-162 Noisy-neighbour impact.** Compare the latency quantile of the other tenants on the same shard during tenant t's peak windows with windows where t is quiet (windows aligned by time of day; M-08 stationarity applies). I\_max DECLARED:

```latex
I_t = \frac{Q_q\big(L_{others} \mid t\ \text{peak}\big)}{Q_q\big(L_{others} \mid t\ \text{quiet}\big)} - 1 \;\le\; I_{max}
```

Use the M-02 upper bound for the numerator and the empirical quantile for the denominator, so noise does not trigger a move.

### A.2 Partitions and shards

**M-163 Partition size.** T\_maint(x) = measured time of the slowest maintenance task (vacuum, index rebuild, restore) on a partition of size x; W\_maint = DECLARED maintenance window. The partition unit is the largest unit whose measured maintenance fits:

```latex
x_{unit} = \max\{ x : Q_q\big(T_{maint}(x)\big) \le W_{maint} \}
```

**M-164 Shard count.** g = growth over the planning horizon (Measurement M-72). For every resource, and with no tenant above s\_max:

```latex
N_{shards} = \max_{r} \left\lceil \frac{(1+g) \sum_{t} u_{t,r}}{C_r} \right\rceil
```

[DAT-006.10] This is the lower bound; packing tenants into shards may need more, because tenants cannot be split. Placement uses the measured result of the packing, never just this bound.

**M-165 Skew between shards.** For each resource, the ratio of the busiest shard to the mean; above the DECLARED limit k\_max, rebalance by moving tenants (DC-88):

```latex
k_r = \frac{\max_{s} U_{s,r}}{\frac{1}{N}\sum_{s} U_{s,r}} \;\le\; k_{max}
```

**M-166 Partition creation lead time.** Partitions must exist before data arrives, with time to notice and fix a failed creation job:

```latex
T_{lead} \ge Q_q(T_{notice}) + Q_q(T_{fix}) + \Delta_{partition}
```

### A.3 Tenant moves

**M-167 Catch-up threshold and write freeze.** During the freeze, the changes still in flight must be applied and the fence verified within the DECLARED maximum freeze T\_freeze,max (derived from the route's unavailability budget, Measurement M-16a). With λ\_t = tenant's peak change rate and μ\_apply = measured apply rate on the target:

```latex
\frac{\lambda_{t}\, \ell^{*}}{\mu_{apply}} + Q_q(T_{fence}) \le T_{freeze,max} \quad\Longrightarrow\quad \ell^{*} \le \frac{\big(T_{freeze,max} - Q_q(T_{fence})\big)\,\mu_{apply}}{\lambda_{t}}
```

ℓ\* is `move.catchup_lag`: the freeze starts only when replication lag is at or below it. Writes rejected or queued during the freeze count against the tenant's error budget:

```latex
N_{frozen} = \lambda_{t}\, T_{freeze}
```

`move.rollback_window` is at least the measured time to detect a post-move problem from previous moves; with no history, it is DECLARED with an ADR.

### A.4 Replicas

**M-168 Replica eligibility for a bounded read** (IX.2), with ℓ\_r = measured lag of replica r:

```latex
\ell_r + Q_q(t_{query}) \le \text{max\_staleness}
```

**M-169 Replica-safe backfill rate.** Replicas must replay the write-ahead log faster than it is produced. With μ\_replay = measured replay throughput (bytes per second), W\_live = measured peak log generation from live traffic, w\_row = measured log bytes per backfilled row:

```latex
r_{backfill} \le \frac{\mu_{replay} - W_{live}}{w_{row}}
```

The backfill also pauses whenever any replica serving bounded reads fails M-168. The applied rate is the minimum of M-169 and Measurement M-81.

### A.5 Deletion

**M-170 Erasure deadline against backups.** erasure.deadline is DOCUMENTED from regulation. A backup that cannot be crypto-shredded must expire before the deadline, after the erasure pipeline has run:

```latex
R_{backup} \le \texttt{erasure.deadline} - Q_q(T_{erasure\ pipeline})
```

[DAT-006.11] If this fails for any backup class, personal data in that class must be encrypted with per-subject or per-tenant keys so that erasure becomes key destruction (DC-130).

### A.6 Parameter index

| Parameter | Formula or source |
| --- | --- |
| tier share limit s\_max, impact limit I\_max, skew limit k\_max | DECLARED (ADR); evaluated by M-161, M-162, M-165 |
| partition unit, creation lead time | M-163, M-166 |
| shard count | M-164 plus measured packing |
| move.catchup\_lag, move.max\_freeze | M-167 |
| move.rollback\_window | Measured detection time from previous moves, else DECLARED |
| placement cache TTL | Measurement M-118 |
| check.max\_replica\_lag | Smallest `max_staleness` among the checked entities' bounded reads (M-168) |
| backfill and retention rates | min(M-169, Measurement M-81) |
| erasure.deadline, backup retention | DOCUMENTED; checked by M-170 |
| RPO, RTO per data class | Measurement M-121, M-123 |
| NOT VALID deadline | DECLARED per constraint; bounded by Measurement M-144 for its rule class |
| text bounds, fan-out bounds, max row size | Measured largest instance (types guide D4) plus DECLARED growth |

## Appendix B: Equation Catalogue

Eighty equations for performance, durability, availability, partitioning and caching. Each entry gives the formula, where every variable comes from (MEASURED, DOCUMENTED or DECLARED, as in Measurement M-R2), and one short line on why, when and how to use it, followed by its main limit. Where an equation already exists in the Measurement Contract, its M-number is shown.

