# Package & Feature Structure Contract v4.0

Nov 27, 2026 · @Chief

## Header and Version

Version 3.0 merges the Package Folder Structure rule and the Feature Structure Contract 2.1 into one source of truth, resolves their eight contradictions, and adds the missing cross-feature, data-ownership and enforcement invariants. It is a breaking change for projects on 2.1; see Appendix B.

```yaml
---
agent_role: "Lead Systems Architect & Package/Feature Structure Compliance Enforcer"
trigger: "ON_REFERENCE | ON_CONTEXT_LOAD | ON_PACKAGE_CREATION | ON_FEATURE_CREATION"
scope: "All polyglot packages, services and features (backend and frontend): creation, refactoring, code generation, maintenance"
mode: "Strict. MUST rules block; SHOULD rules warn; MAY rules inform"
contract_version: "4.0.0"
governed_by: "Contract Harmonization Contract 1.0.0"
supersedes: ["Feature Structure Contract 2.1", "Package Folder Structure and Sequential Scaffolding Order (unversioned)"]
source_of_truth_per_feature: "src/features/<feature>/context.yml"
---
```

[STR-001.01] **How to read this contract.** Every rule has an ID (for example `G-04`, `X-02`), a level (MUST, SHOULD, MAY), a one-line reason, and the check that enforces it (Part XII). A rule needs an automated or required-review check (Harmonization H-04). When two rules seem to conflict, Part 0 decides which wins.

### What changed from 2.1

| Area | 2.1 | 3.0 | Why |
| --- | --- | --- | --- |
| Documents | Two files, overlapping, with a duplicated guardrail block | One contract; package and feature rules are Parts II and V | Two sources drifted and contradicted each other |
| Cross-feature calls | Not covered; `index` exported the domain service | Features never import features; `index` exports the Module only (Part IV) | Feature-to-feature imports are the first thing that breaks a modular monolith [STR-001.02] |
| Routers and handlers | Central `src/api/rest/v1/` and feature-local `api/` both allowed | Feature-local only; `src/api/` holds shared ingress plumbing | Central folders become merge hotspots at hundreds of features |
| Driver adapters | `src/infra/` and feature `infrastructure/adapters/` both claimed them | Clients and pools in `src/infra/`; repository adapters in the feature | Removes contradiction G4 vs Invariant A |
| Middleware | `src/shared/middleware/` (violates pure-shared rule) | `src/infra/middleware/` | Middleware performs IO |
| Data | Package-level migrations, no ownership | One schema and one DB role per feature; feature-local migrations | Shared tables are invisible coupling |
| Events | Kafka adapter beside a UnitOfWork (dual write) | Transactional outbox is mandatory for state-change events | DB commit and broker produce are not atomic |
| Background work | No slot | `module` and `lifecycle` roles; only the composition root starts work | Hidden tickers in constructors |
| Generated code | Forbidden by the closed file set | `generated/` slot, never hand-edited | SDKs, proto stubs and sqlc are required elsewhere in the contract [STR-001.03] |
| Comments | Zero inline comments | Directives and `WHY:` comments allowed | Strict reading deleted `//go:generate`, `# noqa` |
| Errors | `try/catch` at every boundary | Explicit error boundary per language profile | Go and Rust have no try/catch |
| Tracing | Span in every layer, including pure rules | Spans at ingress, service operations and IO only | Trace cost at high volume; keeps rules pure |
| Scaffolding | Every subsystem plus `.gitkeep` always | Only subsystems declared in `.package-meta.yaml` | Contradicted the non-assumption rule |
| Enforcement | Prose only | Every MUST maps to a CI check (Part XII) | Unenforced rules decay [STR-001.04] |

### Agent Quick Card

Load this card on every action; open a Part only when the card points to it or a check fails.

**Before any change**

1. Read `.package-meta.yaml` and the target feature's `context.yml` (Part XI).
2. Declare first, then build: a new role, port, adapter, lifecycle, topic, event or capability goes into `context.yml` in the same change.
3. Create packages and features only with the CLI (Part XI.2).
4. [STR-001.05] Run `check`; never propose a change with failing MUST checks.
5. If a rule and the request conflict, stop and ask (Part 0.2).

**Where code may depend (Part III)**

```text
main/cmd ─► app ─► features ─► shared ;  infra ─► shared ;  features ✗─► other features
only app/ (bridges, capability bindings, module list) may name two features
```

**How features talk (Part IV)**

```text
need answer before changing anything?  no ─► TELL (outbox event)
                                        yes ─► tolerate staleness? ─► SHARE (own projection)
                                                  no ─► 3+ consumers? ─► kernel capability : consumer port + bridge
```

[STR-001.06] **Never**

- Import another feature, read its tables, or publish to the broker outside the outbox (G-02, G-08, G-09).
- Start goroutines, threads, timers or connections in constructors, `service/` or `domain/` (G-11).
- Retry outside an adapter, or retry a non-idempotent call without a key (R-01).
- Read environment variables outside `src/infra/config/` (G-07).
- Create files outside roles 01–19 and Invariants A–G, or name files by order (F-04, F-05).
- Leave a placeholder unsubstituted (G-14).

**Always**

- Deadline on every outbound call; identity and tenant only from middleware (P1-1, P1-2).
- State change + event in one transaction; consumers deduplicate by event ID (P1-3, P2-2).
- Migrations compatible with the previous release (P4-2).
- Errors typed and mapped once per boundary; spans at ingress, service and IO only (Part VIII).

**Feature file shape (Part V.3):** `src/features/<feature>/` = `context.yml` · `index` · `<feature>.module` · `api/` · `contracts/` · `service/` · `domain/` · `infrastructure/` · `database/` · `messaging/` · `generated/` · `tests/`.

## Part 0: Normative Language, Precedence and Exceptions

Rules are binding only at the level they state, conflicts resolve by a fixed precedence, and every exception is a recorded, expiring waiver.

### 0.1 Levels (RFC 2119)

| Level | Meaning | CI behaviour |
| --- | --- | --- |
| MUST / MUST NOT | Invariant. Violating it breaks correctness, security, data integrity or extractability | Build fails [STR-001.07] |
| SHOULD / SHOULD NOT | Default. Deviate only with a written reason in `context.yml` (`deviations:`) | Warning, reviewed in PR |
| MAY | Permitted option | None |

### 0.2 Precedence when rules appear to conflict

[STR-001.08] Precedence for the whole contract set is rule H-01 of the Contract Harmonization Contract v1.0 (`v1.0-contract-harmonization-contract.md`). If a real conflict remains, the agent MUST stop and ask; it MUST NOT pick one silently.

### 0.3 The non-assumption invariant (G-00)

- [STR-001.09] Agents and engineers MUST NOT invent requirements, files, subsystems or dependencies that were not requested or declared in `context.yml` / `.package-meta.yaml`.
- [STR-001.10] Before hand-writing parsing, math, retry, scheduling, migration or query-generation logic, they MUST check for an established production library and use it.
- "Declared" beats "possible": a Tier X role or package subsystem exists only when its trigger is declared.

### 0.4 Exception process (waivers)

Strict rules with no exception path get bypassed silently. Exceptions are therefore explicit:

- A waiver lives in the feature's `context.yml` under `waivers:`; its fields and approvers are those of Harmonization H-03.
- [STR-001.11] CI reads waivers: a waived MUST becomes a warning until `expires`, then fails again.
- [STR-001.12] Waivers MUST NOT be granted for Part VII data rules (ownership, outbox, PII) or for G-01 cross-package isolation.
- Existing violations at adoption time are recorded once in a generated `violations.todo.yml` (ratchet). The file may only shrink; any new violation fails CI.

### 0.5 Versioning of this contract

- [STR-001.13] MAJOR: a MUST is added, removed or tightened, or a path moves.
- MINOR: a SHOULD or MAY is added; a clarification changes behaviour of a check.
- PATCH: wording only.
- Every project pins the version in `.package-meta.yaml` (`structure_contract: 4.0.0`). Upgrades are explicit PRs.

### 0.6 Placeholder grammar (G-14, MUST)

- [STR-001.14] `<name>` marks a placeholder: `<feature>`, `<provider>`, `<consumer>`, `<capability>`, `<entity>`, `<package>`, `<process>`, `[ext]`. Agents MUST substitute every placeholder before creating a file, folder, table, topic or identifier.
- `{name}` in older text (for example `{role}`, `{process}`, `{tier}`, `{protocol}`) means exactly the same as `<name>`. New text uses `<name>` only.
- `<feature>` is always the canonical feature name from `context.yml` `feature:`, transformed only by the language profile (Appendix A: lowercase, hyphen or underscore form).
- [STR-001.15] A literal `<`, `>`, `{` or `}` MUST NOT appear in any generated file, folder, table, topic or symbol name. The architecture test fails on one.
- Placeholders in examples are not requirements: a placeholder line describes a shape, and only declared roles (Part V.3, Tier X) are created.

## Part I: Universal Guardrails

These guardrails (G-00 to G-13 below, G-14 in Part 0.6) apply to every package and feature in every language; each one is enforced by the check named in Part XII.

| ID | Level | Rule | Reason |
| --- | --- | --- | --- |
| G-00 | MUST | Non-assumption and existing-library rule (Part 0.3) | Unrequested code is unowned code |
| G-01 | MUST NOT | A package imports another package's source. Inter-package calls go through published, versioned contracts and generated clients in `src/infra/clients/` | Packages deploy and version independently |
| G-02 | MUST NOT | A feature imports another feature's code. Only `src/app/` and `src/main` may reference more than one feature (Part IV) | Keeps features deletable and extractable |
| G-03 | MUST | Contract-first for contract changes: a change that adds or alters an external contract (OpenAPI, GraphQL SDL, Proto, AsyncAPI, event schema) merges the contract in a contract-only PR before implementation. Changes that leave contracts unchanged need no contract PR | Consumers agree before producers build; bug fixes are not blocked |
| G-04 | MUST | One contract format per endpoint. A feature MAY expose several protocols (Part V, Invariant C), each with its own contract | No speculative contract generation |
| G-05 | MUST | Connection pools, broker clients, driver SDK setup and external API clients live in `src/infra/`. Feature repository adapters live in `features/<feature>/infrastructure/adapters/` and receive those clients by injection; they MUST NOT open raw connections | One owner per connection; features stay testable |
| G-06 | MUST | `src/shared/` contains zero business logic, zero mutable state, zero IO. Middleware, telemetry exporters and anything with IO live in `src/infra/` | Shared code must be safe to import from anywhere |
| G-07 | MUST | Configuration is validated against `config/env.schema` by `src/infra/config/` before boot. Features receive typed config objects; they MUST NOT read the environment directly | Fail at boot, not at 3 a.m. |
| G-08 | MUST | Each feature owns its data: its own database schema, its own DB role, its own migrations. No cross-feature joins, reads or writes (Part VII) | Shared tables are the coupling static checks cannot see |
| G-09 | MUST | A state change and the event announcing it are written in one transaction via the outbox (Part VII) | DB commit and broker produce are not atomic |
| G-10 | MUST | Every event handler, consumer and retried operation is idempotent (Part VII) | All delivery and retry is at-least-once |
| G-11 | MUST NOT | A constructor, `init`, import or module load starts goroutines, threads, timers, consumers or connections. Long-running work implements `Lifecycle` and is started only by the composition root (Part III) | Tests stay hermetic; deployment decides what runs where |
| G-12 | MUST | Comments follow the comment rule: header docblock carries the blueprint; inside bodies only tool directives and `WHY:` comments are allowed (Part VIII.5) | Strict 2.1 reading deleted compiler directives |
| G-13 | MUST | Scaffolding and workspace indexing run through the local CLI only (Part XI); never through an HTTP API | Reproducible, offline, auditable scaffolding |

### Removed from 2.1

- **Mandatory `.gitkeep` in every directory** is removed. Directories exist when their subsystem is declared (Part II). `.gitkeep` MAY be used for a declared but still empty directory.
- **"No implementation change before a contract PR"** is narrowed to contract-changing work (G-03).

## Part II: Package Structure and Scaffolding Order

A package contains only the subsystems its `.package-meta.yaml` declares, scaffolded in the order manifest → contracts → config → src core → data → messaging → features → deploy → scripts.

### II.1 The package manifest decides what exists (P-01, MUST)

```yaml
# .package-meta.yaml
name: <package>
language: <go | python | typescript | rust | java | csharp>
structure_contract: 4.0.0
subsystems:
  contracts: [openapi, asyncapi]         # declared formats only
  database: [postgres]
  messaging: [kafka]
  deploy: [docker, helm, argocd]
  frontend: false
process_roles: [api, worker, migrate]
features_registry: src/app/modules
middleware_omissions: []                 # VI.1: { middleware, reason } only when justified
thresholds:                              # tunable defaults (V.8, VII.3); change with a reason
  outbox_cdc_schema_count: 50
  outbox_cdc_db_cpu_share: 0.05
  outbox_lag_p99_seconds: 5
  outbox_cdc_events_per_second: 2000
  feature_max_sub_services: 5
  feature_max_machines: 3
  feature_max_event_types: 10
  feature_cochange_merge_ratio: 0.7
  ask_max_depth: 2                       # X-06; lowering is allowed, raising needs an ADR
owners: "@<team>"
```

[STR-001.16] Cypher migrations, Terraform, GraphQL, Kustomize overlays and every other optional subsystem are created only when listed. The scaffolder reads this file; agents MUST NOT add a subsystem without changing it first.

### II.2 Package layout

```text
<package>/
├── .package-meta.yaml              # (P-01) declared subsystems, contract version, owners
├── go.mod | pyproject.toml | package.json | Cargo.toml
├── CODEOWNERS                      # one owner per feature directory
├── contracts/                      # PUBLISHED wire contracts (consumed by others)
│   ├── openapi/<feature>/v1/       # declared formats only
│   ├── proto/<feature>/v1/
│   ├── graphql/<feature>/v1/
│   └── asyncapi/<feature>/v1/      # event schemas, one versioned schema per event type
├── config/
│   ├── env.schema                  # every env variable, typed, with defaults
│   └── defaults.yaml
├── database/                       # package-level, declarative, no runtime code
│   ├── topology.yaml               # replication, quorum, per-feature schema list (generated)
│   ├── roles.sql                   # one DB role per feature (generated from context.yml)
│   └── schema.lock                 # checksum of all applied migrations (generated)
├── messaging/                      # package-level, declarative
│   ├── policies/                   # DLQ and retry policies
│   └── topics.lock                 # checksum of provisioned topics (generated)
├── src/
│   ├── main.[ext]                  # composition root (Part III)
│   ├── app/                        # module registry + wiring helpers (Part III)
│   ├── api/                        # shared ingress plumbing only: server, mounting, versioning
│   ├── features/<feature>/         # Part V (backend) / Part IX (frontend)
│   ├── infra/                      # IO owners
│   │   ├── config/                 # loads and validates config/env.schema
│   │   ├── db/                     # pools, UnitOfWork impl, migration runner
│   │   ├── messaging/              # producers, consumers, outbox relay
│   │   ├── middleware/             # trace, error, auth, tenant, deadline, idempotency, rate limit
│   │   ├── resilience/             # R-01 decorators: tracing, cache, breaker, bulkhead, retry, timeout
│   │   ├── observability/          # tracer, meter, logger setup
│   │   └── clients/{package}/      # generated SDKs for other packages (G-01)
│   │       └── generated/
│   └── shared/                     # pure: zero IO, zero state, zero business logic
│       ├── kernel/                 # Part X generic types and cross-feature contracts
│       ├── errors/  types/  constants/  utils/
├── deploy/                         # declared targets only
│   ├── docker/  helm/  k8s/  argocd/  terraform/
│   ├── topology/network_map.yaml   # sibling services: hostnames, ports, protocols
│   └── release/                    # deploy.sh, rollback.sh
└── scripts/
    ├── run/  migrate/  test/  generate/
```

### II.3 Key changes from the 2.1 layout

- **Database runtime moved.** `database/engine/` (connection, transaction, executor, runner) is now `src/infra/db/`. `database/` holds declarative assets only (fixes the G-05 contradiction).
- **Migrations moved into features.** Each feature owns `features/<feature>/database/migrations/` (Part VII). The package-level `schema.lock` aggregates them.
- **Topic manifests moved into features.** Each feature declares the topics it produces in `features/<feature>/messaging/topics.yaml`. The package-level `topics.lock` aggregates them.
- **Seeds** live with the feature that owns the data: `features/<feature>/database/seeds/`.
- **`src/api/` shrank.** It no longer holds feature routers or handlers, only the server, route mounting and API-version plumbing. Feature routes live in the feature (Part V).

### II.4 Mandatory scaffolding order (P-02, MUST)

| Step | Create | Gate before next step |
| --- | --- | --- |
| 1 | `.package-meta.yaml`, language manifest, `CODEOWNERS` | Subsystems and owners declared |
| 2 | `contracts/` for declared formats | Contract lint passes (Part XII) |
| 3 | `config/env.schema` | Schema validates |
| 4 | `src/main`, `src/app/`, `src/infra/` (declared parts), `src/shared/kernel/` | Empty app boots and shuts down cleanly |
| 5 | `database/` (if declared) | Migration runner connects |
| 6 | `messaging/` (if declared) | Broker reachable in dev compose |
| 7 | Features, one at a time, via `scaffold-feature` (Part XI) | Architecture tests pass |
| 8 | `deploy/` for declared targets | Manifests render |
| 9 | `scripts/` | `scripts/test/*` run green |

Why this order: declarations first, so nothing is assumed; contracts before code (G-03); a bootable empty core before features, so wiring problems surface before business logic exists; deployment last, because it depends on ports, config and health endpoints.

## Part III: Layering and Dependency Direction

Dependencies point only downward through five layers, and only the composition root knows every feature.

### III.1 The layers (L-01, MUST)

```text
Layer 4   src/main.[ext]  |  src/cmd/{role}/main.[ext]     composition roots: build, wire, start, stop
              │
Layer 3   src/app/                                        module registry, cross-feature bridges
              │
Layer 2   src/features/{a}    src/features/{b}   ...        business capability, isolated islands
              │        ✗ never ↔ each other ✗
Layer 1   src/infra/                                      IO owners: db, messaging, middleware, clients
              │
Layer 0   src/shared/  (kernel, errors, types, utils)     pure contracts and generic types
```

| From ↓ may import → | shared | infra | features | app | main |
| --- | --- | --- | --- | --- | --- |
| shared | itself only | no | no | no | no |
| infra | yes | itself | no | no | no |
| a feature | yes | only `infra/clients/*` generated SDK types | **only itself** | no | no |
| app | yes | yes | yes, each feature's `index` only | itself | no |
| main / cmd | yes | yes | no (goes through app) | yes | — |

[STR-001.17] Feature adapters MAY import third-party driver libraries for types and query execution (for example a Postgres or Kafka client library). They MUST receive connections and clients by injection (G-05).

### III.2 The composition root (L-02, MUST)

- `src/main.[ext]` is the default single entry point and follows the main-file lifecycle rule (`07-main-file.md`).
- [STR-001.18] When one package runs in several process roles (API server, worker, migrator), each role gets `src/cmd/{role}/main.[ext]`. Every role uses the same registry and selects modules by role, never by copy-pasted wiring.
- A composition root MAY: load config, build infra clients, build modules from the registry, mount routes, register consumers, start and stop lifecycles, expose health endpoints.
- [STR-001.19] A composition root MUST NOT contain business rules, SQL, request handling, or conditionals on feature internals.

### III.3 The module registry (L-03, MUST)

- `src/app/modules.[ext]` holds one explicit, ordered list of enabled modules. Adding a feature means one line in this list.
- [STR-001.20] Implicit self-registration (`init()` side effects, decorators that register on import, classpath scanning) is forbidden. The list must be readable in a PR diff.
- At 100+ features the registry MAY be generated from `features/*/context.yml` by `scripts/generate/`; the generated file is committed and diffable.
- When manual wiring of dependencies becomes the bottleneck, the package MAY adopt compile-time DI (Go: Wire; JVM: Dagger; TS: explicit factories). Runtime-reflection DI containers SHOULD NOT be used.

### III.4 Lifecycle (L-04, MUST)

[STR-001.21] Everything that runs continuously (consumers, outbox relay, schedulers, workflow runners, cache warmers) implements the kernel `Lifecycle` contract (Part X) and is returned by a module, never started by it.

- Start order: infra lifecycles, then module lifecycles in registry order. Stop order: exact reverse.
- [STR-001.22] `Start` MUST return after the component is ready or fail; it MUST NOT block forever.
- [STR-001.23] `Stop` MUST honour a deadline, drain in-flight work, commit consumer offsets, and be safe to call twice.
- A module declares in `context.yml` which process roles run each lifecycle (`roles: [worker]`), so the same code can run in the API process during development and in a dedicated worker in production.

### III.5 Extraction test (L-05, SHOULD, checked quarterly)

A package is healthy when, for any feature X:

1. Deleting `features/X` and its registry line leaves every other feature compiling.
2. No `service/` or `domain/` file starts concurrency or timers.
3. X can run as its own deployment by adding a `cmd/X` root and swapping in remote adapters in `src/app/`, with no change to other features' business code.

