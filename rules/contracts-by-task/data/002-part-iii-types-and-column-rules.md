> [DAT-002.31] **Binding correction.** Sub-minor-unit prices and metered quantities are rates, not money: store them as exact `numeric` with a declared scale, and convert to integer minor units once, at billing, with a declared rounding rule. Never use floating point.

> [DAT-002.32] **Binding correction.** After a database major upgrade or Unicode version change, revalidate every constraint and index that depends on normalization or collation before writes resume.

## Part III: Types and Column Rules

[DAT-002.01] Every column has exactly one meaning, an exact type, explicit units and a bounded range; absence is a deliberate, documented state, never a default.

### III.1 Nullability (DC-30, MUST)

- NOT NULL by default. A nullable column carries a written business reason in the field contract (types guide D20).
- [DAT-002.02] One meaning per null (D21). "Unknown", "not applicable" and "not yet" are separate states, modelled with a status column and a CHECK, never with one nullable field.
- No magic values (D22): no `-1`, `0`, `''`, `'N/A'`, `1970-01-01` or `9999-12-31` standing in for absence or infinity. Open-ended ranges use an unbounded range bound.

### III.2 Exact types (DC-31, MUST)

| Concept | Storage type | Rule |
| --- | --- | --- |
| Instant | `timestamptz`, stored in UTC | Precision declared per column; local meaning stored as a separate IANA zone column when it matters (D29) |
| Civil date | `date` | Never a midnight timestamp (D30) [DAT-002.03] |
| Duration | `interval` or integer with unit suffix (`_s`, `_ms`) | Unit in the name or the type (D18) |
| Interval of time | `tstzrange`, half-open `[)` | `CHECK (NOT isempty(col))`; overlap rules use EXCLUDE (Part V) |
| Boolean fact | `boolean NOT NULL` | Never nullable, never text flags; prefer a lifecycle timestamp when the moment matters (D33) [DAT-002.04] |
| Identifier | `uuid` | Part II |
| Quantity with unit | integer or `numeric` with unit suffix | Range CHECK on every column (D16) |
| Free or display text | `text` with bounds | III.4 |

[DAT-002.05] Floating-point types are forbidden for money, counts, identifiers and any value compared for equality (key guide 4.2).

### III.3 Money (DC-32, MUST)

- Amounts are `bigint` in minor units with a `char(3)` currency code (ISO 4217) in the same row (Integration Contract I-140).
- The currency's minor-unit exponent comes from a `currency` lookup table (code, exponent), so currencies with 0 or 3 decimal places are exact.
- Range checks state the sign rule explicitly (`CHECK (amount_minor >= 0)` only where negatives are invalid; ledgers use signed entries).
- [DAT-002.06] Rounding mode and rounding point are declared per operation in the domain rules; storage never rounds.
- Arithmetic across currencies requires a stored conversion record (rate, source, timestamp) referenced by the result.

### III.4 Text (DC-34, MUST)

```sql
CONSTRAINT {table}_{col}_len_ck     CHECK (char_length({col}) BETWEEN <min> AND <max>)
CONSTRAINT {table}_{col}_trim_ck    CHECK ({col} = btrim({col}))
CONSTRAINT {table}_{col}_nonempty_ck CHECK ({col} <> '')
CONSTRAINT {table}_{col}_nfc_ck     CHECK ({col} IS NFC NORMALIZED)        -- where the engine supports it
```

- Length bounds come from the field contract, with the unit stated (characters or bytes; key guide 4.1).
- [DAT-002.07] UTF-8 only; malformed input is rejected at ingress, never replaced (R12).
- No structured data in text: no JSON, delimited lists or composite identifiers in a text column (D15).
- [DAT-002.08] The empty string is never a stand-in for null.

### III.5 Enumerations (DC-35, MUST)

- A lookup table with a foreign key, or `CHECK (col IN (...))` for small stable sets (D19).
- [DAT-002.09] Persist stable codes, never ordinal positions. Never reuse a retired code for a new meaning.
- [DAT-002.10] Readers treat unknown codes as unknown (preserve, count, alert), never as a default meaning (Integration Contract I-42).

### III.6 Shapes that must not exist (DC-36, MUST)

- **Flag clusters** (D9): several booleans describing one lifecycle are replaced by one status from a closed set.
- **Tagged unions without enforcement** (D10): a discriminator plus a CHECK that exactly the fields of the active variant are present:

```sql
CONSTRAINT {table}_variant_ck CHECK (
  (kind = '<variant_a>' AND a_field IS NOT NULL AND b_field IS NULL) OR
  (kind = '<variant_b>' AND b_field IS NOT NULL AND a_field IS NULL)
)
```

- **Fields that live together stored independently** (D11): all present or all absent, enforced with `CHECK (num_nulls(f1, f2, f3) IN (0, 3))`.
- **Overloaded fields** (D50): one column, one meaning, for every row and every point in time.

### III.7 jsonb (DC-37, MUST)

- Core fields are real columns. jsonb holds only declared, optional extension data.
- [DAT-002.11] `CHECK (jsonb_typeof(col) = 'object')`, required-key CHECKs, a JSON Schema validation where the engine supports it, and a `schema_version` key inside the document (D54, D56).

### III.8 Reuse and derivation (DC-38, DC-39, MUST)

- **DC-38** A rule used by more than one column becomes a `DOMAIN` type (`money_minor_t`, `currency_t`, `email_canonical_t`) defined once.
- **DC-39** Derived values are generated columns or trigger-maintained columns with an invariant check (Part V.4). A separately written derived field is forbidden.

## Part IV: Keys and Normalization

Every key that decides "same or different" has a written equivalence spec, exactly one versioned normalizer, and a stored canonical form protected by a unique constraint; nothing else in the system compares raw keys.

### IV.1 Declaring a normalizer (DC-40, MUST)

```yaml
# context.yml
normalizers:
  - id: "{key-type}"                       # e.g. the key type's name, declared by you
    version: <integer>
    purpose: <identity | lookup | search | security>     # key guide R3
    spec: "Two raw values are the same key when ..."     # R1
    steps:                                   # R5: each step is one decision, in order
      - { name: <step>, reason: <why this merge is correct> }
    rejects:                                 # R8: inputs that cannot be canonicalized
      - <condition>
    equal_pairs:     [[<raw>, <raw>], ...]   # R2: the test oracle
    not_equal_pairs: [[<raw>, <raw>], ...]
    golden_vectors: tests/vectors/{key-type}.v<version>.json   # R33
    max_input_length: { value: <declared>, unit: <bytes | code points> }   # R11
```

### IV.2 Rules (DC-41 to DC-49, MUST)

- **DC-41 One owner per key type** (R14, R34). One module implements each normalizer; every write path, read path, batch job, admin tool and language binding calls it. Inline normalization anywhere else fails CI.
- **DC-42 Store raw, canonical and version** (R24, R25, R37). Columns `{key}_raw`, `{key}` (canonical) and `{key}_norm_version`. Uniqueness is a constraint on `(tenant_id, {key})`. The canonical column is indexed and compared directly; predicates never wrap a column in a function (R26).
- **DC-43 Pure, idempotent, total or rejecting** (R9, R10, R12, R13). No dependence on locale, clock, environment or defaults; `f(f(x)) = f(x)`; type-check, then normalize, then validate; an input that is empty after normalization is rejected.
- **DC-44 No collation as normalizer** (R27). Canonical identity columns use a deterministic binary collation. Nondeterministic or case-insensitive collations are forbidden on identity and uniqueness columns because engine and library upgrades can change their results.
- **DC-45 Hashed keys** (R31). Hashes are computed over the canonical serialization with a stable named algorithm; bit length from Measurement M-125 with the declared collision probability; language built-in hash functions are never persisted.
- **DC-46 No fuzzy identity** (key guide 1.1). Similarity matching is not transitive and never decides identity; it only produces suggestions.
- **DC-47 Security keys are exact** (R3, R43). Secrets and signatures are compared exactly in constant time, never normalized. Usernames and other keys that gate access add confusable detection and reserved-name lists, compared in canonical form.
- **DC-48 No in-place rule changes** (R39). A normalizer change is a new version, migrated with the collision procedure in Part XI.4.
- **DC-49 Canonical keys everywhere downstream** (R21, R32). Caches, allow-lists, dedupe sets and idempotency stores key on `tenant_id`, canonical value and normalizer version (Integration Contract I-158).

### IV.3 Where normalization sits

```text
raw input
│
├── 1  type check                       wrong type ──► reject (DC-03)
├── 2  length check on raw              > max_input_length ──► reject (R11)
├── 3  normalizer {key-type} v<n>       pure, idempotent (DC-43)
├── 4  validate canonical form          empty, forbidden characters, grammar ──► reject
├── 5  build canonical key type         only the normalizer can construct it (R15)
└── 6  store {key}_raw, {key}, {key}_norm_version
       └── UNIQUE (tenant_id, {key}) decides duplicates, never application code (R25)
```

## Part V: Constraints and Relationships

[DAT-002.12] Inside a feature's schema, relationships are enforced by named constraints that make cross-tenant and dangling references impossible; across features, references are opaque public identifiers kept honest by projections and orphan checks, never by foreign keys.

### V.1 Constraint basics (DC-50, MUST)

- Every table has a primary key. Every natural or business key has a UNIQUE constraint; every upsert's conflict target matches exactly one of them.
- Every constraint is named `{table}_{columns}_{kind}` with kind ∈ {`pk`, `uk`, `fk`, `ck`, `ex`}. Auto-generated names fail CI, because error mapping is keyed by name (Part X.4).
- Cross-column rules are CHECK constraints; overlap rules are EXCLUDE constraints.
- On partitioned or sharded tables, every primary and unique key includes the partition key and the shard key (Part VIII).

### V.2 References inside a feature (DC-51, DC-53 to DC-56, MUST)

- **DC-51 Tenant-safe foreign keys** with explicit delete behaviour, and an index whose leading columns match the foreign key:

```sql
CONSTRAINT {child}_{parent}_fk
  FOREIGN KEY (tenant_id, {parent}_id) REFERENCES {parent} (tenant_id, id) ON DELETE RESTRICT
```

`CASCADE` only for true ownership (lines of their document), listed in the field contract.

- **DC-53 Many-to-many** is a join table with composite primary key `(tenant_id, left_id, right_id)`, composite foreign keys on both sides and its own attributes. Arrays of identifiers are forbidden.
- **DC-54 Time-bound relationships** use a `tstzrange` validity with no overlap for the same pair:

```sql
CONSTRAINT {table}_validity_ex EXCLUDE USING gist
  (tenant_id WITH =, left_id WITH =, right_id WITH =, validity WITH &&)
```

- **DC-55 Hierarchies** use `parent_id` with a composite foreign key, `CHECK (parent_id <> id)`, `root_id` set on insert, cycle prevention by trigger or closure table (one model per entity, declared), and a declared maximum depth enforced in the same transaction.
- **DC-56 No generic polymorphic references.** One nullable foreign key per target type with `CHECK (num_nonnulls(a_id, b_id, c_id) = 1)`, or one join table per type.

### V.3 References across features (DC-52, MUST)

[DAT-002.13] Features own separate schemas and roles (Structure Contract D-01), so a database foreign key between them is impossible by design and forbidden by rule.

```text
FEATURE A  references an entity owned by FEATURE B
│
├── store B's public_id (never B's internal id, DC-20) ── column {b_entity}_public_id
│
├── need to validate existence at write time?
│     ├── yes ──► local projection a.{b_entity}_ref (SHARE, from B's events)
│     │           FK from A's table to a.{b_entity}_ref, tenant-safe (DC-51)
│     │           staleness bound: max_staleness (Measurement M-120)
│     └── needs a fresher answer than max_staleness ──► ASK B through a capability (Structure Contract X-01)
│
├── B deletes or archives the entity ══► B emits {b}.{entity}.deleted.v{n}
│     └── A applies its declared policy, idempotently:
│           nullify │ archive own rows │ delete own owned rows │ block via saga before B deletes
│
└── FLOW_CHECK_{A_ENTITY}_ORPHAN_{B_ENTITY} runs on schedule (Part XII)
```

The policy on target deletion is declared per reference in the field contract (`on_target_deleted:`). "Block" is only possible as a saga that B's deletion workflow calls before deleting (Integration Contract III.7).

### V.4 Derived copies (DC-57, MUST)

- Counters, latest-status copies, projections and denormalized fields are declared with nature `projection` or as derived columns, each with: source, maintenance mechanism (generated column, trigger in the same transaction, or event consumer), rebuild procedure, and staleness bound.
- Every derived copy has an invariant query proving it matches its source (types guide D45).

> [DAT-002.33] **Binding correction.** Moving a node in a hierarchy (DC-55) MUST lock the affected root or roots, in a fixed order, before checking cycles and depth, so two concurrent moves cannot form a cycle.

### V.5 Bounded relationships (DC-58, DC-59, MUST)

- **DC-58** Every one-to-many relationship declares its maximum fan-out (measured largest instance, types guide D35). Where the maximum can be exceeded, the child count is enforced in the parent's transaction or the relationship is paginated by design.
- **DC-59** Entities whose fan-out is unbounded by nature (events per account, messages per thread) are never embedded or loaded whole; they are partitioned (Part VIII) and read with keyset pagination.

## Part VI: State, Concurrency, History and Audit

Lifecycles are enforced by the database, concurrent writers are resolved by versions and conditional updates, and every fact whose past matters is kept as history rather than overwritten.

> [DAT-002.27] **Binding correction.** DC-61 and DC-62 together raise `version` by exactly one. The DC-62 trigger MUST set `NEW.version = OLD.version + 1`, never `NEW.version + 1`, so the `version = version + 1` in the DC-61 statement cannot count twice.

### VI.1 Lifecycle state (DC-60, DC-61, MUST)

- **DC-60** Allowed states live in a lookup table or CHECK. Allowed transitions live in `{entity}_transition (from_status, to_status)`; a trigger rejects any status change not listed. The code state machine (R08) is generated from that table or checked against it by a parity test.
- **DC-61** A transition is a conditional update, so two concurrent transitions cannot both succeed:

```sql
UPDATE {entity}
SET    status = $to, version = version + 1
WHERE  tenant_id = $tenant AND id = $id AND status = $from AND version = $expected_version
-- 0 rows affected ──► conflict: re-read and decide; never retry blindly
```

### VI.2 Concurrency (DC-62, MUST)

- Every mutable table has `version bigint NOT NULL`, incremented by trigger on every update.
- [DAT-002.14] Every update states the version it read. Zero affected rows is a version conflict surfaced to the caller (412 for a stale `If-Match`, API 0.3), never silently retried with a fresh read. Re-running the whole command with every precondition checked again (Core Domain DM-46) is not a silent retry.
- [DAT-002.15] Races on natural keys are resolved by unique constraints (Part IV), never by check-then-insert.

### VI.3 Audit columns (DC-63, MUST)

- [DAT-002.16] `created_at` and `updated_at` are maintained by triggers using the transaction's timestamp, never by application code.
- [DAT-002.17] Tables with traceability requirements add `created_by` and `updated_by`, filled from a session setting that the data layer sets from the verified principal at transaction start. Values supplied by clients are never accepted for these columns.

### VI.4 History (DC-64, MUST)

Each entity declares its history model in the field contract (types guide D32):

| Model | Use when | Structure |
| --- | --- | --- |
| current-only | The past is never asked about | Single row per entity [DAT-002.18] |
| temporal | "What was true at time t" must be answerable | History rows with `validity tstzrange`, EXCLUDE on overlap per entity; add `recorded_at` when corrections must be distinguished from real changes (bitemporal) [DAT-002.19] |
| event-log | Every change is a business fact | Append-only events; current state is a projection with a rebuild procedure |
| ledger | Money, inventory, quotas | VI.5 |

### VI.5 Ledgers (DC-65, MUST)

- Ledger tables are append-only: `UPDATE` and `DELETE` are revoked from every application role, and a trigger raises on any attempt (Data Contract 1.0 §4.4).
- Corrections are new entries that reference the entry they correct; nothing is edited.
- Balances are derived from entries. A stored balance is a derived copy (DC-57) with an invariant check that it equals the sum of its entries.
- Entries carry currency and integer minor units (DC-32); a balance is per currency.

> [DAT-002.30] **Binding correction.** A foreign key does not see `deleted_at`. Soft-deleting a parent MUST either be refused while live children exist or soft-delete them in the same transaction, and inserting or moving a child MUST lock the parent row and refuse a soft-deleted parent. Both are enforced in the database, with a negative test.

### VI.6 Soft delete (DC-66, MUST when used)

- One uniform column (`deleted_at timestamptz`) across all soft-deleted tables of a feature.
- Unique constraints become partial unique indexes over live rows only, so a deleted row does not block re-creation:

```sql
CREATE UNIQUE INDEX {table}_{key}_live_uk ON {table} (tenant_id, {key}) WHERE deleted_at IS NULL;
```

- Reads go through views or query helpers that exclude deleted rows by default.
- [DAT-002.20] Soft delete is never legal erasure; erasure follows Part XIII.

## Part VII: Tenancy

[DAT-002.21] Tenant isolation is enforced by the database for every query, the tenant's placement is a single versioned record, and a tenant's isolation tier is chosen from declared requirements and measured size, never by habit.

### VII.1 Isolation models (DC-70, MUST)

```text
TIER        WHERE A TENANT'S ROWS LIVE                      ISOLATION ENFORCED BY
├── pooled    shared tables in each feature schema            tenant_id in every key + row-level security
├── dedicated its own database (all feature schemas inside)   separate database, credentials, keys
└── cell      its own full stack (services + databases)        separate deployment, network, credentials

✗ schema-per-tenant   forbidden: features already own schemas (Structure Contract D-01);
                      features × tenants schemas multiply migrations and catalog size,
                      and a feature role spanning tenant schemas breaks per-feature grants
```

[DAT-002.22] Every feature MUST work unchanged in all three tiers: the same schema, the same `tenant_id` columns, the same row-level security. A tier changes where rows live, never how code reads them. This is what makes tenant moves possible (VIII.5).

**Tier selection** is recorded per tenant, with its inputs:

| Input | Kind | Effect |
| --- | --- | --- |
| Regulatory or contractual isolation (dedicated keys, separate storage, residency) | DECLARED from contract or regulation | Forces `dedicated` or `cell` |
| Tenant's share of a shard's capacity (Appendix M-161) | MEASURED | Above the declared share limit ──► move up a tier |
| Noisy-neighbour impact on other tenants (Appendix M-162) | MEASURED | Above the declared impact limit ──► move up a tier |
| Commercial tier | DECLARED | May force a tier; may never force a lower one than the rows above require [DAT-002.23] |

> [DAT-002.28] **Owner decision (2026-12-22).** Tenant IDs are generated unique IDs (UUIDv7, `uuid` columns), never names. The transaction setting is `app.current_tenant_id`; read `app.tenant_id` in DC-72 and DC-73 as that name. Existing text tenant columns move by expand, migrate, contract.

> [DAT-002.29] **Owner decision (2026-12-22).** Cross-tenant background work is allowed only through its own database role: `SET LOCAL ROLE svc_platform_worker`, and every cross-tenant policy MUST check `pg_has_role(current_user, 'svc_platform_worker', 'MEMBER')` as well as any setting such as `app.statement_scope` or `app.reaper_scan`. A setting alone MUST NOT grant access.

### VII.2 Pooled isolation (DC-71 to DC-74, MUST)

- **DC-71 Tenant existence in every feature.** Each feature keeps a local `tenant_ref (tenant_id, status)` projection fed by tenant lifecycle events (SHARE). Tenant-scoped tables reference it with a foreign key `ON DELETE RESTRICT`, so a tenant cannot disappear while a feature still holds its rows. Writes check `status = 'active'` (suspension, Integration Contract I-179).
- **DC-72 Row-level security on every tenant-scoped table**, enabled and forced, with both read and write policies:

```sql
ALTER TABLE {table} ENABLE ROW LEVEL SECURITY;
ALTER TABLE {table} FORCE ROW LEVEL SECURITY;
CREATE POLICY {table}_tenant_isolation ON {table}
  USING      (tenant_id = current_setting('app.tenant_id')::uuid)
  WITH CHECK (tenant_id = current_setting('app.tenant_id')::uuid);
```

- **DC-73 Tenant context per transaction.** The data layer sets the tenant with transaction scope (`SET LOCAL app.tenant_id = …`) from the verified principal at the start of every transaction. Session-scoped settings are forbidden because pooled connections would carry one tenant's context into another tenant's request. A transaction without the setting fails (the cast in the policy raises), it never sees all rows.
- **DC-74 Roles.** Application roles do not own tables and do not have `BYPASSRLS`. Migration and platform roles that bypass RLS are separate, audited, and never used by request-serving code.

### VII.3 Global and reference data (DC-75, MUST)

- Tables that are truly global (currency codes, country codes, platform-wide lookups) have no `tenant_id`, are read-only to features, and are declared `tenancy: global-reference`.
- [DAT-002.24] Tenant-specific configuration is tenant-scoped data, never a global table with a tenant column added later.

### VII.4 Cross-tenant access (DC-76, MUST)

- [DAT-002.25] Request-serving code never reads more than one tenant in a transaction.
- Support and operations access to a tenant uses a dedicated audited role, scoped to one tenant per session, with a recorded reason (Integration Contract I-85).
- [DAT-002.26] Cross-tenant analytics run only on exported, pseudonymized data (Integration Contract VII.3), never on production tables.

### VII.5 Placement map (DC-77, MUST)

```yaml
# platform placement record, one per tenant, versioned
tenant_id: <uuid>
tier: <pooled | dedicated | cell>
region: <declared; residency>
cell: <cell id>
shard: <shard id>                  # pooled and dedicated tiers within a cell
status: <active | moving | suspended | offboarding>
placement_version: <integer>        # increments on every move
fencing_epoch: <integer>            # Part VIII.5
```

- The placement map is the only source of a tenant's location. Routers cache it with a TTL derived by Measurement M-118 and re-read on a routing miss.
- Every write carries the `placement_version` it was routed with; the target rejects writes with an older version during and after a move (VIII.5).

### VII.6 Residency (DC-78, MUST)

A tenant's rows, replicas, backups, exports, caches, search indexes and logs containing its data stay in the regions its placement record allows. Replica topology (Part IX) and backup destinations are validated against the region list before a tenant is placed.

### VII.7 Per-tenant resource limits (DC-79, MUST)

Each tenant has declared limits on rows per entity (from the entity's fan-out bounds), storage, write rate and query cost, enforced by the data layer and measured continuously. Limits are inputs to tier selection (VII.1) and to fair-share rate limiting (Measurement M-79).

