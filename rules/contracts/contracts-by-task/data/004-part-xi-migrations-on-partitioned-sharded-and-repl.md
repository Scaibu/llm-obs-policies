## Part XI: Migrations on Partitioned, Sharded and Replicated Data

[DAT-004.01] A schema change is a release that rolls through shards in waves, never breaks the previous application version, never outruns replica replay, and never enforces a rule before existing data has been proven to satisfy it.

### XI.1 Shape of every change (DC-110, DC-111, MUST)

- **DC-110 Expand, migrate, contract** (Integration Contract X.1), with the earliest contract release computed by Measurement M-152. No destructive change in one release.
- **DC-111 Constraints on populated tables** are added `NOT VALID`, the named violation-count query is run until it returns zero on every shard, then `VALIDATE CONSTRAINT` runs. A constraint left `NOT VALID` past its declared deadline fails CI.

### XI.2 Every migration ships with (DC-113, MUST)

```text
migration {yyyymmddhhmmss}_{description}
├── up                     with lock_timeout and statement_timeout from Measurement M-46
├── down                   or a header line: forward-only, with the reason
├── data check             query proving the data satisfies the change (0 violations)
├── lock impact            which locks, on which tables, for how long (measured on a production-shaped copy)
├── replica impact         expected WAL volume and replay lag (XI.4)
├── backfill plan          if any: batch size, throttle, resume key, post-check (DC-112)
└── compatibility          works with application versions N and N−1 (readers before writers)
```

CI runs every migration on a production-shaped dataset (Data Contract 1.0 §9.6). Passing on an empty database proves nothing.

### XI.3 Rollout across shards (DC-114, MUST)

```text
WAVE 0   one canary shard (internal tenants)
│        └── verify: data checks = 0, error rates (Measurement M-132), replica lag within bound
WAVE 1   a declared fraction of shards
│        └── same verification
WAVE n   remaining shards
│
├── each shard records schema_version; the router knows which version each shard runs
├── any failed verification ──► STOP the rollout; shards already migrated stay on version N
│                               (the change is backward compatible by DC-110)
└── tenant moves (VIII.5) require source and target at the same schema_version;
    moves pause while a wave is in progress on either shard
```

### XI.4 Backfills and replicas (DC-112, DC-115, MUST)

- **DC-112** Backfills are batched, resumable from a stored key, idempotent and verified by a post-check. Their rate is the minimum of the capacity throttle (Measurement M-81) and the replica-lag throttle (Appendix M-169): the backfill pauses whenever any replica that serves `bounded` reads would exceed its lag bound.
- **DC-115** Schema changes interact with replication:
  - Long exclusive locks on the primary are replayed on replicas and block reads there.
  - Table rewrites generate large replication volume; their lag impact is measured on the production-shaped copy before rollout.
  - When logical replication or change capture is used (tenant moves, exports), schema changes are applied to the receiving side first. During a move, schema changes for the moving tenant's shards are frozen.

### XI.5 Normalizer upgrades (DC-116, MUST)

A new normalizer version (DC-48) follows key guide R38 on every shard: add the new canonical column, compute it in resumable batches, run the collision scan per tenant (`GROUP BY tenant_id, new_key HAVING count(*) > 1`), resolve each collision with a recorded decision, shadow-compare old and new lookups on live traffic, switch reads, switch writes, then drop the old column.

### XI.6 Writing a migration file (DC-117, MUST)

```text
src/features/{feature}/database/
├── migrations/
│   ├── {yyyymmddhhmmss}_{verb}_{object}.up.sql          one concern per file; timestamp prefix (Structure V.7)
│   ├── {yyyymmddhhmmss}_{verb}_{object}.down.sql        or the header line: -- forward-only: <reason>
│   ├── {yyyymmddhhmmss}_{verb}_{object}.check.sql       data check: returns violating rows, must return none
│   └── {yyyymmddhhmmss}_{verb}_{object}.meta.yaml       transactional: true|false, locks, replica impact,
│                                             backfill: none|workflow ref, waves, author, reviewers
├── reference/                                reference seeds, applied as migrations (XI.9)
│   └── {yyyymmddhhmmss}_{table}.ref.sql
└── seeds/                                    environment seeds, NEVER applied in production (XI.9)
    ├── dev/
    └── test/
```

- [DAT-004.02] One concern per file: never mix DDL for different tables, and never mix schema change with data backfill.
- A file is immutable once applied anywhere beyond a developer machine; fixes are new files.
- Every `up` starts by setting `lock_timeout` and `statement_timeout` from Measurement M-46, so a migration waiting for a lock fails fast instead of queueing every query behind it (XVI.5, issue P-01).
- [DAT-004.03] Statements that cannot run in a transaction block are isolated in files marked `transactional: false` and must be safe to re-run (XI.8).
- [DAT-004.04] Schema-qualified names everywhere; never rely on `search_path` inside migrations (Part XIII-A).

> [DAT-004.15] **Binding correction.** The two index rows below do not work on a partitioned parent table: PostgreSQL rejects `CONCURRENTLY` there. Use: `CREATE [UNIQUE] INDEX ... ON ONLY parent`, then `CREATE [UNIQUE] INDEX CONCURRENTLY` on every partition, then `ALTER INDEX parent_index ATTACH PARTITION child_index` for each. A partitioned table also rejects `ADD CONSTRAINT ... USING INDEX`: keep the unique index, under the constraint's registry name (DC-105), as the constraint.

### XI.7 Lock-safe recipes (DC-118, MUST)

[DAT-004.05] In PostgreSQL, `ALTER TABLE` takes an ACCESS EXCLUSIVE lock unless the subform says otherwise ([docs](https://postgresql.org/docs/%EF%BC%99.6/sql-altertable.html)). Every change below uses the recipe in the right column; the left column is forbidden on populated tables.

| Change | Forbidden form | Required recipe |
| --- | --- | --- |
| Add a required column | `ADD COLUMN … NOT NULL` with a computed backfill in one step | Release 1: add nullable (or with a constant default). Backfill workflow. Add `CHECK (col IS NOT NULL) NOT VALID`, then `VALIDATE`, then `SET NOT NULL`, then drop the helper check. [DAT-004.06] |
| Add a foreign key | `ADD FOREIGN KEY` validated immediately | `ADD CONSTRAINT … NOT VALID`, run the violation query, then `VALIDATE CONSTRAINT`. Adding a foreign key takes a SHARE ROW EXCLUSIVE lock on both tables ([docs](https://postgresql.org/docs/%EF%BC%99.6/sql-altertable.html)); validation runs under a SHARE UPDATE EXCLUSIVE lock that allows reads and writes ([source](https://www.oreilly.com/library/view/postgresql-10-administration/9781788474924/fc841030-490e-44f0-b336-e9d8a14751be.xhtml)). |
| Add a CHECK | `ADD CHECK` validated immediately | Same NOT VALID, fix, VALIDATE sequence. |
| Add a unique constraint | `ADD UNIQUE` (builds the index under a strong lock) | `CREATE UNIQUE INDEX CONCURRENTLY`, then `ADD CONSTRAINT … UNIQUE USING INDEX` ([docs](https://manpages.debian.org/stretch/postgresql-client-9.6/ALTER_TABLE.7.en.html)). |
| Create or drop an index | `CREATE INDEX` / `DROP INDEX` without CONCURRENTLY | `CONCURRENTLY`, in a non-transactional file; it cannot run inside a transaction block, and a failed build leaves an INVALID index ([source](https://dev.to/mickelsamuel/create-index-concurrently-the-complete-postgresql-guide-b7m)). Verify validity after; drop and rebuild invalid ones. |
| Change a column's type | `ALTER COLUMN … TYPE` on a large table (rewrites it) | New column, dual write, backfill, switch reads, drop old column in a later release (DC-110). |
| Rename a column or table | `RENAME` in the same release as code changes | Expand and contract: new name added, both kept in sync, readers moved, old removed later. |
| Drop a column or table | Drop while any code version still reads it | Release N stops all reads and writes; release N+1 drops. |
| Add a lookup value | Editing an enum type in place | Insert into the lookup table through a reference seed (XI.9). |
| Mass update or delete | One statement over the whole table | Batched by key, throttled by min(Measurement M-81, Appendix M-169), resumable, verified. |
| Attach a partition | Attach and let the database scan | Add a CHECK matching the partition bound `NOT VALID`, `VALIDATE`, then attach, so the scan is skipped. |

### XI.8 Migration runner (DC-119, MUST)

```text
RUNNER ─ one per shard; same binary in every environment
│
├── 1  take an advisory lock for the shard ──► another runner holds it ──► STOP
├── 2  compare applied files with schema.lock checksums ──► any mismatch ──► STOP (file edited after apply)
├── 3  for each pending file in sequence order
│      ├── transactional: true   run up in one transaction
│      │     └── lock_timeout hit ──► rollback, back off with jitter, retry within budget
│      ├── transactional: false  run each statement alone, then verify catalog state
│      │     └── e.g. an index exists AND is valid; an IF NOT EXISTS that skipped over an
│      │         invalid leftover is a failure, not a success (source: XVI.5 P-06)
│      ├── run .check.sql ──► rows returned ──► STOP; the wave halts (XI.3)
│      └── record file, checksum, duration, locks waited, rows touched, operator
├── 4  refuse to run seeds/ when environment = production
└── 5  never run down files in production automatically; a down is a reviewed, forward migration
```

### XI.9 Reference seeds, environment seeds, factories, fixtures and snapshots (DC-119a, MUST)

| Artifact | What it is | Rules |
| --- | --- | --- |
| Reference seed | Rows that the schema needs to function: status codes, transitions, currencies, roles | Applied as migrations in every environment, including production. Idempotent upsert by natural code. A code is never deleted or reused once referenced; it is retired with a flag. Versioned with the schema. [DAT-004.07] |
| Environment seed | Demo and development data | Lives in `seeds/dev` or `seeds/test`. The runner refuses to load it in production. Created only through factories, in synthetic tenants whose IDs are reserved for non-production. |
| Factory | Code that builds valid entities for tests and seeds | Generated from the field contract. Produces only states the constraints allow; every invariant holds. Requires an explicit tenant. Deterministic for a given random seed. Has invalid variants used only by negative tests. Inserts go through the same constraints as production writes, never by disabling triggers or constraints. [DAT-004.08] |
| Fixture | Small, named data sets for specific tests | Stored as factory calls or as SQL kept at the current schema version. When the schema changes, fixtures are upgraded by running the migrations over them, never hand-edited to match. [DAT-004.09] |
| Production-shaped snapshot | Large data set for migration and scale tests | Built from production by a masking pipeline driven by each column's `data_class`: personal and secret values replaced, while row counts, value distributions, skew, null rates, foreign keys and tenant sizes are preserved. Access restricted; refreshed on a declared interval; never contains real personal data. [DAT-004.10] |

Data backfills are workflows (role 09) run by lifecycles, not migration files. A migration file may contain a backfill only when the check query proves it touches fewer rows than a declared small-table limit.

## Part XII: Continuous Integrity Checks and Reconciliation

Every invariant that a constraint cannot express is checked on a schedule, on every shard, with replica lag accounted for; any hit means a missing or weak constraint, and the fix is a constraint plus a negative test.

### XII.1 Invariant queries (DC-120, MUST)

[DAT-004.11] Each entity declares `FLOW_CHECK_{ENTITY}_{INVARIANT}` queries that return violating rows (never a count only, so each violation can be investigated). Required categories:

| Category | What it finds | Required for |
| --- | --- | --- |
| Orphan reference | Cross-feature references whose target no longer exists (DC-52) | Every cross-feature reference |
| State and data disagreement | A status without the data it requires, or data without its status | Every lifecycle entity |
| Derived copy drift | Stored counters, balances or projections that differ from their source (DC-57) | Every derived copy |
| Ledger balance | Stored balances that differ from the sum of entries | Every ledger (DC-65) |
| Canonical duplicates | Rows equal by canonical key across normalizer versions | Every normalized key during a migration (DC-116) |
| Directory consistency | Directory entries without rows, and rows without directory entries, in both directions | Every entity in the directory (II.3) |
| Placement consistency | Rows on a shard for tenants whose placement says another shard (left behind by a move) | Every sharded entity (VIII.5) |
| Tenant reference | Rows of tenants whose `tenant_ref.status` is offboarded | Every tenant-scoped entity (DC-71) |

> [DAT-004.17] **Binding correction.** The primary fallback for invariant checks applies only while the primary is inside its own load budget. If replicas lag because the primary is loaded, skip the check and alert; never add the scan to the primary.

### XII.2 Running checks (DC-121 to DC-123, MUST)

```text
SCHEDULER (lifecycle, worker role) ─ interval from Measurement M-111
│
└── for each shard, for each FLOW_CHECK_*
      ├── 1  choose a replica with lag ≤ check.max_replica_lag; record the lag
      │      └── none available ──► run on primary within its declared check budget, or skip and alert
      ├── 2  run the query with a statement timeout; record duration and row count
      ├── 3  for each violating row: re-read it on the PRIMARY by key (single tenant)
      │      ├── still violating ──► confirmed violation
      │      └── fixed by now ─────► replica lag artifact; counted, not alerted
      ├── 4  confirmed violations > 0 ──► alert the owner, open an integrity incident
      └── 5  store results as evidence (Integration Contract I-188)
```

- **DC-121** Replica results are confirmed on the primary before alerting, because lag can show violations that are already fixed or hide new ones.
- **DC-122** The interval follows Measurement M-111 from the declared maximum time a violation may go unnoticed.
- **DC-123** A confirmed violation is fixed by adding or tightening a constraint, with a negative test, plus a data repair recorded with its reason. Patching readers is forbidden (DC-04).

### XII.3 Reconciliation across stores (DC-124, MUST)

- Projections against their sources, the directory against the shards, search indexes against the database, and our records against vendors (Integration Contract I-45) are reconciled on schedule.
- When a full comparison is infeasible within the interval, a random sample is compared. The sample size that detects a discrepancy rate of at least p\_max with confidence 1 − α comes from Measurement M-05:

```latex
n \ge \frac{\ln \alpha}{\ln(1 - p_{max})}
```

Any discrepancy found in a sample triggers a full comparison for that tenant.

## Part XIII: Privacy, Retention and Deletion

Every column is classified, every entity has a retention period with a legal or business source, and every deletion reaches every copy (shards, replicas, projections, caches, search, exports, vendors and backups) with proof.

### XIII.1 Classification and minimization (DC-130, MUST)

- Every column declares `data_class` (DC-11). Personal and secret data are stored only when a declared purpose needs them (types guide D65).
- [DAT-004.12] Personal and secret values are never identifiers, keys, partition keys, shard keys or part of an idempotency key, because keys end up in logs, URLs, indexes and backups.
- [DAT-004.13] Secrets are never stored in the model: credentials are references to the secret manager, payment instruments are vendor tokens (D67).
- [DAT-004.14] Personal fields that must survive in immutable stores (event logs, ledgers, backups) are encrypted with a per-subject key so they can be crypto-shredded (Integration Contract VII.6).

### XIII.2 Retention (DC-131, MUST)

- Each entity declares `retention.period` with its source (regulation, contract or decision record) and the mechanism: partition drop (VIII.1) or a batched delete lifecycle.
- Retention jobs are idempotent, throttled (Measurement M-81 and Appendix M-169), skip legal holds, and record evidence of what was removed.

> [DAT-004.18] **Binding correction.** Destroying a key erases data only if no copy of that key survives. The key store's own backups MUST expire destroyed keys within `erasure.deadline`. Data that must be erasable per subject MUST NOT be encrypted under a key shared with data held under legal hold.

### XIII.3 Erasure across copies (DC-132, DC-133, MUST)

```text
ERASURE REQUEST for subject S in tenant T ─ saga owned by the feature declared as owner of erasure requests
│
├── 0  legal hold on S or T? ──► yes ──► STOP: record, notify, retry after hold release (DC-133)
├── 1  each owning feature deletes or shreds S's rows on T's shard (primary)
│        └── replicas follow by replication; completion = replay position ≥ deletion commit
├── 2  each feature emits {feature}.subject.erased.v{n}
│        └── features holding projections of S delete them (DC-57) and confirm
├── 3  caches invalidated by key; search documents deleted; confirmations recorded
├── 4  exports and warehouses: rows deleted or pseudonymized per data contract (Integration VII.6)
├── 5  vendors holding S's data: deletion requested with proof (Integration XVII.4)
├── 6  immutable stores (event logs, ledgers, backups): S's encryption key destroyed
│        └── backups that cannot be shredded expire within erasure.deadline (Appendix M-170)
└── 7  erasure complete ONLY when every registered copy has proof
         └── any copy without proof by erasure.deadline ──► alert owner; incident
```

- **DC-132** The list of copies comes from the registries (field contracts, projections, integrations), never from memory. A copy not in a registry is itself a violation.
- **DC-133** Legal holds override deletion, retention and erasure, and are checked at each step, not only at the start.

> [DAT-004.16] **Owner decision (2026-12-22).** Ledger records are kept when a tenant is offboarded: they MUST NOT be deleted, so the tenant reference they need stays too, marked inactive. This overrides DC-134 for ledger tables. Personal data in them is removed only by key destruction (DC-130).

### XIII.4 Tenant offboarding (DC-134, MUST)

- Offboarding (Integration Contract I-178) deletes the tenant's rows in every feature and shard. `tenant_ref` with `ON DELETE RESTRICT` (DC-71) guarantees the order: a feature's tenant reference can only be removed after its rows are gone.
- Dedicated-tier tenants are offboarded by dropping their database after verification. Pooled-tier tenants are deleted in throttled batches per feature.
- Backups containing the tenant follow step 6: tenant-level encryption keys are destroyed, or backups expire within the declared deadline.
- The placement record is retired, and kept as history per Measurement M-146.

