## Part XIII-A: Database Security

Every connection is authenticated, encrypted and least-privileged; every privilege is granted by migration and audited; no service ever runs as an owner or superuser; and the database defends itself against injection, path hijacking and resource abuse even when application code is wrong.

### XIII-A.1 Role model (DC-170, MUST)

| Role | Can | Cannot | Used by |
| --- | --- | --- | --- |
| `{feature}_owner` | Own the feature's objects | Log in | Nobody; ownership only |
| `{feature}_migrator` | DDL on its own schema; grant on its own objects | Log in outside the migration pipeline; touch other schemas | Migration runner (XI.8) |
| `{feature}_app` | DML on its own tables through RLS | DDL; `BYPASSRLS`; other schemas; `UPDATE`/`DELETE` on ledgers | Request-serving code |
| `{feature}_reader` | `SELECT` on declared read paths, on replicas | Write anything | Bounded and session reads |
| `{feature}_support` | Read one tenant per session, with a reason | Write; cross-tenant reads | Support tooling (DC-76) |
| `cdc_{feature}` | Replication and `SELECT` on the outbox only | Read business tables | Outbox relay, change capture |
| `backup` | Physical backup and archive | Log in interactively | Backup system |
| `platform_breakglass` | Elevated, time-limited | Exist outside an open incident | Break-glass only (Integration Contract 0.5) |

Structure and Harmonization H-112 name the login roles: `svc_<feature>` is the login that holds `{feature}_app`, and `svc_outbox_relay` holds the `cdc_{feature}` grants.

[DAT-005.01] Superuser is never used by any service, job or migration in any environment above development.

### XIII-A.2 Privileges (DC-171, MUST)

- `REVOKE ALL ON SCHEMA public FROM PUBLIC` and `REVOKE CREATE` on every schema from every role except its migrator.
- [DAT-005.02] Default privileges for objects created by the migrator grant exactly what the role model allows, so new tables are never accidentally readable.
- Sensitive columns (data class `secret`, and `personal` where declared) use column privileges or are exposed only through views that omit them.
- Grants exist only in migrations. A grant made by hand is detected by the drift check (DC-176) and reverted.

### XIII-A.3 search\_path and functions (DC-172, MUST)

- Every role has a fixed `search_path`; migrations and functions use schema-qualified names.
- Functions are `SECURITY INVOKER` by default. A `SECURITY DEFINER` function sets `search_path` to trusted schemas with `pg_temp` last, because otherwise a caller can create objects that mask the ones the function uses ([PostgreSQL docs](https://postgresql.org/docs/8/sql-createfunction.html)). This applies even to SQL-standard function bodies, which can still call code that resolves names through the path ([pgsql-docs thread](https://postgresql.org/message-id/AM9PR01MB8268FB1629B5AAF1680E0594FE5C9%40AM9PR01MB8268.eurprd01.prod.exchangelabs.com)).
- [DAT-005.03] Only extensions on the platform's allow-list may be installed; untrusted procedural languages are forbidden.

### XIII-A.4 Injection (DC-173, MUST)

- [DAT-005.04] Every value reaches SQL as a bound parameter. Building SQL by concatenating values is forbidden in every language and every tool.
- Dynamic identifiers (sort column, table of a partition) come only from a declared allow-list and are quoted as identifiers (`format('%I', …)` or the driver's identifier quoting).
- Raw-SQL escape hatches in ORMs are allowed only in `queries/` (Structure Contract role 12) and reviewed like migrations.

### XIII-A.5 Transport and authentication (DC-174, MUST)

- TLS on every connection with full certificate and host-name verification; plaintext listeners disabled.
- Password authentication uses SCRAM; md5 is deprecated as of PostgreSQL 18 ([release notes](https://postgresql.org/about/news/postgresql-18-released-3142/)). Workload identity or short-lived credentials are preferred (Integration Contract I-80).
- Databases have no public network endpoints; administrative access goes through audited bastions.

### XIII-A.6 Encryption at rest and backups (DC-175, MUST)

- Storage, backups, WAL archives and snapshots are encrypted; backup keys are separate from database keys and held in the key management service.
- Columns that need deletion by key destruction use envelope encryption with per-subject or per-tenant keys (DC-130, Integration Contract I-173).
- Access to backups, replicas and snapshots is granted with the same rules as the primary; a restore is an audited operation.

### XIII-A.7 Auditing and drift (DC-176, MUST)

- DDL, role and grant changes, privileged sessions and break-glass use are logged to an append-only store outside the database.
- A scheduled drift check compares live roles, grants, RLS policies, functions and extensions with what migrations declare; any difference is an S1 security incident (Integration Contract 0.5).

### XIII-A.8 Leakage through operations (DC-177, MUST)

- [DAT-005.05] Statement logging never records parameter values for statements touching classified columns; error messages returned to clients never include SQL or values (Part X.4).
- [DAT-005.06] APIs never use `SELECT *`; each query names the columns its read path declares.
- [DAT-005.07] Non-production environments never contain production personal data (XI.9).

### XIII-A.9 Resource limits per role (DC-178, MUST)

Each role has a connection limit, `statement_timeout`, `lock_timeout` and `idle_in_transaction_session_timeout` derived from Measurement M-46 and M-68. Idle transactions are killed because they hold locks and stop vacuum from cleaning up, which leads to the issues P-02 and P-03 in XVI.5.

### XIII-A.10 Threat register

| Threat | Control |
| --- | --- |
| Stolen application credential | Least-privilege role, RLS, network isolation, short-lived credentials, anomaly alerts on query volume |
| Cross-tenant read through a bug | Forced RLS, transaction-scoped tenant context, tenancy tests (DC-72, DC-73, DC-141) |
| SQL injection | Bound parameters only, identifier allow-lists (DC-173) |
| Privilege escalation through functions | SECURITY INVOKER default, pinned search\_path, extension allow-list (DC-172) |
| Data exposure through backups or snapshots | Encryption, separate keys, same access rules, audited restores (DC-175) |
| Silent privilege drift | Grants only in migrations, drift check (DC-171, DC-176) |
| Denial of service from expensive queries | Per-role timeouts and connection limits, bulkheads (DC-178) |
| Secrets in logs | Parameter logging off for classified columns (DC-177) |

## Part XIV: Testing

Every rule in this contract has a test that tries to break it through every write path, including the paths that bypass the application, and the tenancy, sharding and replica rules are tested by rehearsing the operations that break them in production.

### XIV.1 Required test tiers (DC-140, MUST)

| Tier | What it proves | Rule source |
| --- | --- | --- |
| Constraint negative tests | One per named constraint: inserting a violating row directly (bypassing the application) fails with exactly that constraint name | DC-50, Data Contract 1.0 §7.3 |
| Round-trip property tests | `fromApi` ──► persist ──► load ──► `toApi` returns an equal value for generated valid inputs, including edge values (maximum numbers, empty collections, Unicode, time zones, DST boundaries) | DC-104, types guide Part 8 |
| Valid and invalid generators | A generator of only valid instances and one of only invalid instances exists for every entity; invalid ones are always rejected | DC-02 |
| State parity | The code state machine equals the `{entity}_transition` table | DC-60 |
| Normalizer properties | Idempotence, totality, equal and not-equal pairs, metamorphic, golden vectors in every language, mutation testing of each step | DC-40 to DC-43, key guide Part 8 |
| Compatibility | Old writer with new reader, new writer with old reader; unknown fields and enum values; missing optional fields | DC-35, Integration Contract III.2 |
| Migration | Every migration on production-shaped data, with measured lock time, replica lag, rollback or forward-only proof | DC-113, DC-115 |
| Concurrency | Two writers on one version: exactly one succeeds, the other gets a conflict; N duplicate requests create one row | DC-61, DC-62, DC-27 |
| Scale | The largest tenant, the largest fan-out and the largest row from the measured volumes load and query within their budgets | DC-58, types guide D68 |

### XIV.2 Tenancy tests (DC-141, MUST)

- With tenant A's context, every read of tenant B's rows returns nothing and every write of a B row is rejected by the policy, for every tenant-scoped table.
- [DAT-005.08] A transaction without tenant context fails; it never sees rows.
- [DAT-005.09] Connection-reuse test: a pooled connection used for tenant A and then for tenant B never carries A's context into B's transaction.
- Application roles cannot bypass row-level security; an attempt to use a bypass role from request-serving code fails the architecture test.

### XIV.3 Sharding tests (DC-142, MUST)

- Router tests: every request path resolves its shard from the placement map before its first query; paths with only a public identifier go through the directory.
- [DAT-005.10] A full tenant-move rehearsal on a production-shaped copy runs all nine steps of VIII.5, including a forced failure at the verify step that must leave the source authoritative.
- A write carrying an old fencing epoch or placement version is rejected by the target and the source.
- Lint rejects queries without the shard key on sharded tables in request-serving code.

### XIV.4 Replica and failover tests (DC-143, MUST)

- Session consistency: a write followed by a session read returns the written value, with replicas artificially lagged.
- Bounded reads fall back to the primary when every replica exceeds its bound.
- Failover drill: the old primary is fenced before promotion; no write is accepted by two primaries; in-flight transactions are resolved by idempotency keys; measured RPO and RTO are recorded as evidence (Measurement M-121, M-123).

### XIV.5 Deletion tests (DC-144, MUST)

An erasure and a tenant offboarding are rehearsed end to end; every registered copy reports proof, and a deliberately unregistered copy is detected as a violation.

## Part XV: Enforcement Matrix

Each rule maps to a check that blocks merge, deploy, a migration wave or a tenant move; rules marked REVIEW have no reliable automatic check and are enforced by the two-person review of Integration Contract Part 0.5.

| Rules | Check | How | Runs |
| --- | --- | --- | --- |
| DC-10, DC-11, DC-12 | Field contract completeness | Every column and invariant declared with all required attributes and an enforcer | Pre-commit, CI [DAT-005.11] |
| DC-13, DC-104 | Generated artifacts current | Regenerate types, schemas, error map and test stubs; diff must be empty | CI [DAT-005.12] |
| DC-20 to DC-24 | Identifier roles and immutability | Schema lint for the five roles, `UNIQUE (tenant_id, id)`, immutability triggers, no sequences on sharded tables | CI |
| DC-25, DC-28 | No location in identifiers; routing before query | Schema and code lint; router tests (DC-142) | CI |
| DC-30 to DC-39 | Column rules | Schema lint: nullable reasons, forbidden types (floats for exact values, `timestamp` without zone), bounded text checks, enum enforcement, jsonb checks, DOMAIN reuse | CI [DAT-005.13] |
| DC-32 | Money | Lint: amount columns are `bigint` with a currency column and currency foreign key | CI |
| DC-40 to DC-49 | Normalizers | Declaration present; inline normalization lint; golden vectors in every language; collation lint on identity columns | CI |
| DC-50 | Named constraints | Catalog check: no auto-generated constraint names | CI, migration |
| DC-51, DC-53 to DC-56 | Relationship rules | Catalog check: composite tenant-safe foreign keys, explicit delete rules, indexed foreign keys, no id arrays, polymorphic CHECKs | CI, migration |
| DC-52 | No cross-feature foreign keys | Catalog check: no foreign key crosses schemas; grants test (Structure Contract D-01) | CI |
| DC-57, DC-120 | Derived copies checked | Every derived copy and invariant has a `FLOW_CHECK_*` query | CI |
| DC-60, DC-61 | Lifecycles | Transition tables and triggers present; parity test | CI |
| DC-65 | Ledgers append-only | Grants check: no UPDATE or DELETE for application roles; trigger present | CI, migration |
| DC-70 to DC-74 | Tenant isolation | Catalog check: RLS enabled and forced on every tenant-scoped table; policy shape; role attributes; tenancy tests (DC-141) | CI, migration |
| DC-77, DC-88 | Placement and moves | Move rehearsal (DC-142); epoch and version rejection tests | CI, before each move |
| DC-78 | Residency | Placement, replica topology and backup destinations validated against allowed regions | Before placement, before topology change |
| DC-80 to DC-87 | Partitioning and sharding | Catalog check: partition and shard keys in every unique key; no default-partition rows; lint for queries without shard key; no distributed transactions | CI, scheduled |
| DC-90 to DC-98 | Replicas | Every read path declares a level; routing tests (DC-143); replica read-only check; failover drill evidence | CI, game day |
| DC-100 to DC-106 | Ingress and errors | Unknown-field and coercion tests; staging and quarantine tables present per source; error map covers every constraint | CI |
| DC-110 to DC-116 | Migrations | Migration bundle complete (XI.2); production-shaped run; wave verification; NOT VALID deadlines | CI, migration wave |
| DC-121 to DC-124 | Integrity runs | Scheduled runs with primary confirmation; evidence stored | Production |
| DC-130 to DC-134 | Privacy and deletion | Classification lint; retention declared; erasure and offboarding rehearsals (DC-144) | CI, scheduled |
| DC-02, DC-14 | Model correctness | REVIEW: invariants and entity nature checked with the domain owner | PR |

