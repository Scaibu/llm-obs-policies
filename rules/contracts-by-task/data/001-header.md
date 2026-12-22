# Data Contract v2.0

Nov 30, 2026 · @Chief

## Header and Scope

This contract governs how data is shaped, identified, constrained, owned, isolated by tenant, distributed across shards and replicas, changed and verified. It replaces Data Contract 1.0 and turns the guides on types, data models and key conditions into enforceable rules.

```yaml
---
agent_role: "Data Integrity Enforcer"
trigger: "ON_REFERENCE | ON_SCHEMA_CHANGE | ON_MIGRATION | ON_INGRESS_CHANGE | ON_TENANCY_CHANGE | ON_TOPOLOGY_CHANGE"
scope: "Entities, columns, identifiers, keys, constraints, tenancy, partitions, shards, replicas, migrations, ingress, integrity checks, retention"
mode: "Zero-compromise. Reject, never repair. MUST blocks merge and deploy; no SHOULD rules"
contract_version: "2.0.0"
supersedes: ["Data Contract 1.0"]
rationale_companions: ["Writing Types and Data Models (D1–D68)", "Writing Key Conditions (R1–R44)"]
companions: ["Package & Feature Structure Contract 4.0.0", "Integration Contract 1.1.0", "Integration Measurement Contract 1.0.0"]
source_of_truth_per_entity: "src/features/{f}/context.yml → entities:"
---
```

[DAT-001.01] **How the documents relate.** The two guides explain *why*; this contract states *what must hold*, with rule IDs (DC-xx) that reference the guide rules they enforce (D-xx, R-xx). Every number this contract needs is a declared parameter derived by a formula in the Integration Measurement Contract or in this contract's Appendix. Rule levels, waivers and the zero-compromise policy of Integration Contract Part 0.5 apply unchanged.

### Contradictions in 1.0 resolved by 2.0

| # | Data Contract 1.0 said | Conflicts with | 2.0 rule |
| --- | --- | --- | --- |
| 1 | A foreign key to another feature's `(tenant_id, id)` is allowed (3A.7) | Structure Contract G-08 and D-01: no cross-feature foreign keys; a feature's DB role cannot touch another schema | Cross-feature references are opaque IDs plus a local projection or an orphan check; never a foreign key (DC-52) [DAT-001.02] |
| 2 | `tenant_id` has an FK to `tenants(id)` | The same rule: `tenants` belongs to the tenant-lifecycle feature | Each feature keeps a local `tenant_ref` projection fed by tenant lifecycle events, and its tables reference that (DC-71) |
| 3 | Money as `numeric(p,s)`, example `numeric(18,2)` | Integration Contract I-140: integer minor units plus currency; a fixed scale of 2 is wrong for currencies with 0 or 3 decimals | Money is `bigint` minor units plus `currency`, with the exponent from a currency table (DC-32) |
| 4 | Invariant checks run on a replica | Replica lag can report violations that are already fixed, or miss fresh ones | Checks record the replica's lag and re-verify hits on the primary before alerting (DC-121) |
| 5 | Hashed keys use 128 bits or more (key guide R31) | Measurement Contract M-125 derives bit length | Bit length from M-125 with declared collision probability (DC-45) |
| 6 | Large integers "as strings where needed" (types guide D16) | Integration Contract I-142 makes it mandatory | Mandatory for every JSON contract (DC-26) |
| 7 | Nothing on tenancy models, sharding or replicas | Integration Contract I-156 to I-158 (tenant isolation), Structure Contract D-01 (one schema per feature) | Parts VII, VIII and IX |

### What is new in 2.0

- Tenancy models and their selection, tenant routing, isolation proofs, tenant moves (Part VII).
- Partitioning and sharding: shard key, routing, global uniqueness, rebalancing, cross-shard rules (Part VIII).
- Replicas: read consistency levels, lag-bounded reads, failover, multi-region write ownership (Part IX).
- Measurement formulas for tenant placement, shard sizing, skew and replica lag (Appendix).
- An enforcement matrix and an edge-case register (Parts XV, XVI).

* Strict authoring procedure, canonical DDL order and review checklist for critical tables (Part I-A).
* Migration file rules, lock-safe recipes, the migration runner, and reference seeds, environment seeds, factories, fixtures and production-shaped snapshots (Part XI.6 to XI.9).
* Caching as a read-load layer in front of a durable database, with invalidation, stampede and stale-fill rules (Part IX-A).
* Database security: role model, privileges, search\_path, injection, transport, encryption, auditing and a threat register (Part XIII-A).
* Production issues, data corruption sources and an invariant register, with diagrams (Part XVI.5 to XVI.7).
* Eighty equations for performance, durability, availability, partitioning and caching (Appendix B), and how forty of them connect (Appendix C).

## Part 0: Principles

[DAT-001.03] The set of states the data can represent must equal the set of valid states, and every rule that defines "valid" lives at the lowest layer that can reject a violation: the database.

### 0.1 The three gates (DC-01, MUST)

```text
INPUT ─────────────────────────────────────────────────────────────────────────► STORED ROW
  │                                                                                ▲
  ├── GATE 1  INGRESS   schema (R03): strict parse, normalize, reject unknown ─────┤
  │           fails ──► typed ValidationError with field paths; nothing written    │
  │                                                                                │
  ├── GATE 2  DOMAIN    types (R04), rules (R07), machine (R08):                   │
  │           illegal states unrepresentable; transitions validated ───────────────┤
  │           fails ──► domain error; nothing written                              │
  │                                                                                │
  └── GATE 3  STORAGE   named constraints, FKs, CHECK, EXCLUDE, triggers ──────────┘
              fails ──► SQLSTATE 23xxx ──► mapped by constraint name (Part X.4)

RULE  every rule MUST exist at gate 3; it MAY also exist at gates 1 and 2
RULE  gates 1 and 2 are generated from, or tested against, gate 3 (DC-104)
```

Corrupt data found later is a failure of gate 3, not of its reader.

### 0.2 Principles (DC-02 to DC-05, MUST)

- **DC-02 Representable equals valid** (types guide 1.1). Every gap between what the schema can hold and what the domain allows is closed by a type, a constraint or a state machine, never by defensive reads.
- **DC-03 Reject, never repair.** Invalid input is rejected with a reason. Nothing is silently coerced, truncated, defaulted or dropped (types guide D14, key guide R8, R23).
- **DC-04 Readers trust the contract.** Code never "handles" impossible data. A reader that meets impossible data raises an integrity incident; the fix is a constraint plus a negative test (Part XII).
- **DC-05 One owner, one writer, one truth.** Every fact has exactly one owning feature, one authoritative store and one canonical representation; every other copy is a declared, rebuildable projection (types guide D44, D45; Structure Contract D-01).

### 0.3 Where numbers come from

No limit, size, interval or threshold in this contract is a fixed value. Each one is a parameter declared with its source (Integration Contract Part 0.6) and derived by a formula: the Integration Measurement Contract for general parameters, and this contract's Appendix (M-160 onward) for tenancy, sharding and replicas.

## Part I: Entity Field Contract

Every entity is declared in its feature's `context.yml` before any migration, type or query exists; migrations, domain types, ingress schemas and error maps are generated from or tested against this declaration.

### I.1 Rules (DC-10 to DC-14, MUST)

- **DC-10 Declare first.** A migration, type or query that references an undeclared entity or column fails CI.
- **DC-11 Complete columns.** Every column declares type, nullability (with a reason when nullable), default, normalization, named constraints, mutability and data class. A column missing any of these is rejected in review and by CI.
- **DC-12 Every invariant has an enforcer.** Each invariant names the constraint, trigger, state-machine table or `FLOW_CHECK_*` query that enforces it. An invariant without an enforcer fails CI.
- **DC-13 Single source of shape.** Domain types, ingress schemas, contract schemas and constraint-error maps are generated from this declaration (or the migration it generates). Hand-written parallel definitions fail CI (DC-104).
- **DC-14 Nature decides rules.** Each entity declares its nature, which selects the rule set: `entity` (identity and lifecycle), `value` (immutable, no identity), `ledger` (append-only, Part VI.3), `lookup` (natural code key), `projection` (derived copy with rebuild path, Part V.4).

### I.2 Schema

```yaml
# src/features/{feature}/context.yml
entities:
  - entity: "{entity}"
    owner_feature: "{feature}"
    nature: <entity | value | ledger | lookup | projection>
    schema: "{feature schema}"                    # Structure Contract D-01
    tenancy: <tenant-scoped | global-reference>   # Part VII
    distribution: <local | sharded | replicated-reference>   # Part VIII
    shard_key: <column list>                      # required when sharded
    partitioning: { method: <none | range | list | hash>, key: <column>, unit: <declared> }
    history: <current-only | temporal | event-log | ledger>  # Part VI
    consistency_boundary: "{aggregate root}"
    access_patterns:
      reads:
        - { name: <name>, key: <columns>, filter: <columns>, order: <columns>, rate: <measurement record ref> }
      writes:
        - { name: <name>, rate: <measurement record ref>, concurrency: <optimistic | conditional | serialized> }
    volume:
      rows: <measurement record ref>              # now and at the planning horizon
      max_row_bytes: <measurement record ref>
      max_fanout: { relation: <name>, value: <measurement record ref> }
    retention: { period: <declared, source>, erasure: <hard-delete | crypto-shred> }   # Part XIII
    replica_reads: <never | bounded-staleness | session>  # Part IX
    fields:
      - name: <column>
        type: <type or DOMAIN>
        null: <no | yes: "<business reason>">
        default: <none | expression>
        normalize: <none | normalizer id + version>      # Part IV
        constraints: [<constraint names>]
        mutability: <immutable | mutable | append-only>
        data_class: <public | internal | personal | secret>
    invariants:
      - text: <plain-language rule>
        enforced_by: <constraint name | trigger name | {entity}_transition | FLOW_CHECK_{ENTITY}_{INVARIANT}>
    state_machine: "{entity}_transition"           # when the entity has a lifecycle
    owner: <team>
```

### I.3 What the declaration generates

```text
context.yml  entities:
│
├── ◄ GEN migration skeleton      tables, columns, named constraints, indexes, RLS policies, grants
├── ◄ GEN domain types            (R04) one type per entity and DOMAIN
├── ◄ GEN ingress schema          (R03) fromApi / toApi with the declared normalizers
├── ◄ GEN error map               constraint name ──► domain error (Part X.4)
├── ◄ GEN invariant check stubs   FLOW_CHECK_* signatures (Part XII)
└── ◄ GEN contract tests          one negative test per constraint (Part XIV)
```

## Part I-A: Writing Critical Tables

A critical table is one whose wrong, lost or leaked row causes money loss, a security breach, a compliance failure or an unrecoverable business state. Critical tables are written by a fixed procedure, in a fixed order, and reviewed against a fixed checklist; no step may be skipped or reordered.

### I-A.1 Classification (DC-15, MUST)

An entity is `criticality: critical` in its field contract when any of these holds; otherwise `standard`. The classification is reviewed by the domain owner and the architecture owner (two-person rule).

```text
CRITICAL if the table holds any of:
├── money, balances, ledgers, invoices, payouts, quotas
├── identity, credentials references, roles, permissions, policy decisions
├── audit records or any record retained for compliance
├── tenant placement, directory, uniqueness registry (Parts II, VII, VIII)
├── provisioning state that drives external systems (clusters, cloud resources)
└── personal data of data class personal or secret
```

### I-A.2 Authoring order (DC-16, MUST)

```text
1  FIELD CONTRACT        context.yml entity declared completely (Part I); criticality: critical
2  INVARIANTS            every invariant written in plain words with its enforcer (DC-12)
3  NEGATIVE TESTS FIRST  one failing test per future constraint (Part XIV); they must fail now
4  DDL                   in the canonical order of I-A.3, generated skeleton completed by hand
5  SECURITY              grants, RLS policies, column privileges (Part XIII-A)
6  ERROR MAP             every constraint name mapped (Part X.4)
7  INTEGRITY CHECKS      FLOW_CHECK_* for invariants a constraint cannot express (Part XII)
8  MIGRATION BUNDLE      up, down or forward-only reason, data check, lock and replica impact (XI.2)
9  REVIEW                checklist I-A.5 signed by two reviewers, one of them the data owner
10 PRODUCTION-SHAPED RUN migration and tests on production-shaped data; evidence attached
```

### I-A.3 Canonical DDL order (DC-17, MUST)

Every `CREATE TABLE` for a critical table contains its parts in this order, so reviewers always find each part in the same place:

```sql
CREATE TABLE {schema}.{table} (
  -- 1 identity (Part II)
  tenant_id       uuid        NOT NULL,
  id              uuid        NOT NULL DEFAULT <uuidv7 generator>,
  public_id       text        NOT NULL,
  -- 2 natural key and references
  source          text        NOT NULL,
  external_id     text        NOT NULL,
  -- 3 business columns, each with its DOMAIN or exact type (Part III)
  status          text        NOT NULL,
  amount_minor    bigint      NOT NULL,
  currency        char(3)     NOT NULL,
  -- 4 lifecycle timestamps (Part VI)
  -- 5 trace and audit
  correlation_id  uuid        NOT NULL,
  created_at      timestamptz NOT NULL,
  updated_at      timestamptz NOT NULL,
  created_by      text        NOT NULL,
  version         bigint      NOT NULL DEFAULT 1,
  -- 6 keys
  CONSTRAINT {table}_pk            PRIMARY KEY (tenant_id, id),
  CONSTRAINT {table}_public_id_uk  UNIQUE (tenant_id, public_id),
  CONSTRAINT {table}_natural_uk    UNIQUE (tenant_id, source, external_id),
  -- 7 references (tenant-safe, explicit delete rule)
  CONSTRAINT {table}_tenant_fk     FOREIGN KEY (tenant_id) REFERENCES {schema}.tenant_ref (tenant_id) ON DELETE RESTRICT,
  CONSTRAINT {table}_status_fk     FOREIGN KEY (status) REFERENCES {schema}.{table}_status (code),
  CONSTRAINT {table}_currency_fk   FOREIGN KEY (currency) REFERENCES {schema}.currency (code),
  -- 8 checks (single-column, then cross-column)
  CONSTRAINT {table}_amount_sign_ck CHECK (amount_minor >= 0),
  CONSTRAINT {table}_external_id_len_ck CHECK (char_length(external_id) BETWEEN <min> AND <max>)
);
-- 9 indexes (one per declared access pattern; foreign keys covered)
-- 10 triggers: immutability (DC-21), updated_at and version (DC-62, DC-63), transitions (DC-60)
-- 11 row-level security (DC-72) and grants (Part XIII-A)
-- 12 comments: COMMENT ON TABLE / COLUMN with the field contract reference
```

Placeholders in `<...>` and `{...}` are filled from the field contract; nothing in this template is a default value.

### I-A.4 Extra rules for critical tables (DC-18, MUST)

- No `ON DELETE CASCADE` into or out of a critical table. Deletion is an explicit, audited workflow.
- No `jsonb` for any business field; extension data only, schema-validated (DC-37).
- Durability class requires synchronous replication to at least one standby (DC-95); RPO declared as zero.
- [DAT-001.04] Every write goes through a stored conditional update or the owning service; ad-hoc SQL writes in production are forbidden outside break-glass (Integration Contract 0.5).
- [DAT-001.05] Row history is kept (temporal, event-log or ledger model, DC-64); `current-only` is not allowed.
- Every column is covered by a negative test or an explicit statement why none can exist.
- Changes to a critical table require the full migration bundle and a canary wave (XI.3) even for additive changes.

### I-A.5 Review checklist (DC-19, MUST)

- [ ] Field contract complete; criticality justified; invariants listed with enforcers
- [ ] Identity roles present; composite tenant-safe keys; immutability triggers
- [ ] Exact types; money as minor units with currency; no floats; bounded text; no magic values
- [ ] Every constraint named; every name in the error map
- [ ] Indexes match declared access patterns; every foreign key indexed; no unused index
- [ ] RLS enabled and forced; grants least-privilege; no CASCADE
- [ ] History model declared and implemented
- [ ] Negative tests written first and passing now; round-trip and concurrency tests passing
- [ ] Migration bundle complete; run on production-shaped data; lock and replica impact measured
- [ ] Durability class, RPO and backup coverage verified

## Part II: Identifier Contract

[DAT-001.06] Identifiers give every row a stable address from each direction it is reached; they never model relationships (constraints do), never serve two roles, and never depend on where the row is stored.

### II.1 The five roles (DC-20, MUST)

| # | Column | Role | Rules |
| --- | --- | --- | --- |
| 1 | `id` | Internal surrogate primary key | Time-ordered UUID (UUIDv7, RFC 9562), generated by the database or one shared generator. Never exposed outside the owning feature. Immutable. [DAT-001.07] |
| 2 | `public_id` | External opaque address | Entity prefix plus random part from a cryptographically secure generator; bit length from Measurement M-125. Never derived from `id` (a UUIDv7 reveals creation time). The only identifier in APIs, URLs, events for external readers and logs. Immutable. [DAT-001.08] |
| 3 | `tenant_id` | Ownership scope, isolation key, default shard key | Taken from verified identity only (Structure Contract M-01 step 7), never from a request body. Leads every unique key and index. Part of every composite reference. Immutable. [DAT-001.09] |
| 4 | `source` + `external_id` | Natural key from an upstream system | `UNIQUE (tenant_id, source, external_id)`. Normalized by the declared normalizer (Part IV). The upsert conflict target. |
| 5 | `correlation_id` | Causation trace | Set once at the request or event origin, copied to everything it causes. Immutable, not unique, no foreign key. Events also carry `causation_id` (Integration Contract XV.1). |

Optional roles, only when declared with a reason: `parent_id` and `root_id` for hierarchies (Part V.3), `request_id` for per-request idempotency when it differs from `correlation_id`. Dropping a mandatory role for an entity requires a written reason in its field contract (for example an internal-only table has no `public_id`).

### II.2 Rules (DC-21 to DC-28, MUST)

- **DC-21 Immutability by trigger.** An update that changes `id`, `public_id`, `tenant_id` or `correlation_id` raises.
- **DC-22 Composite uniqueness enables composite references.** Every tenant-scoped table declares `UNIQUE (tenant_id, id)`.
- **DC-23 One role per identifier.** No public ID as join key, no external ID as reference target, no identifier derived from mutable business data (types guide D24), no identifier built by concatenating parts into a string (key guide 4.5).
- **DC-24 No sequences for distributed entities.** Sharded or multi-writer tables never use database sequences: shard-local sequences collide when shards merge or rows move, and sequences leak volume. Lookup tables with natural codes are exempt.
- **DC-25 Identifiers do not encode location.** No shard number, region or partition inside any identifier. Location is resolved by routing (II.3), so data can move without changing its identity.
- **DC-26 Large integers as strings** in every JSON contract when they can exceed 2^53 (Integration Contract I-142).
- **DC-27 Generation is idempotent with the request.** An entity created from a retried request receives the same `id` and `public_id`, because creation is keyed by the idempotency key (Integration Contract I-43) and the keys are generated once and stored before effects.
- **DC-28 Routing key available before the first query.** Every read and write path knows the shard key (normally `tenant_id` from verified identity) before it queries. A path that only has a `public_id` goes through the directory (II.3).

> [DAT-001.10] **Binding correction.** A request that already has a verified tenant MUST NOT depend on the `public_id` directory, so a new entity is readable at once. The directory is for requests with no tenant; when it is filled through the outbox, a lookup inside the declared lag returns a retryable answer, not a final 404.

> [DAT-001.11] **Binding correction.** Where DC-27 generates `id` and `public_id` before the insert, the application MUST supply them; a column `DEFAULT` applies only when no key was generated in advance.

### II.3 Routing by identifier

```text
REQUEST arrives with verified identity
│
├── tenant_id known (normal path)
│     └──► router: tenant_id ──► placement map ──► {cell / shard / schema}
│            └──► query: WHERE tenant_id = $1 AND public_id = $2
│
├── only public_id known (shared links, partner callbacks, support tools)
│     └──► directory lookup: public_id ──► (tenant_id, entity)
│            ├── found ──► authorize caller for that tenant ──► normal path
│            └── not found ──► 404 with the same timing as "forbidden" (key guide R44)
│
└── neither ──► STOP: reject; never scan shards to find a row
```

The directory is a global, replicated reference table owned by the platform, written in the same transaction as the entity (or through the owning feature's outbox when it lives in another store), and covered by an orphan check in both directions (Part XII).

