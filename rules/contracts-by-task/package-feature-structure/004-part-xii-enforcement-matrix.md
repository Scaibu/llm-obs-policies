## Part XII: Enforcement Matrix

[STR-004.01] Every MUST in this contract maps to an automated check below; a rule with neither an automated check nor a required review (Harmonization H-04) is a contract defect, tracked as an issue.

### XII.1 Rule → check

| Rule | Check | Tooling (by language profile) | Runs |
| --- | --- | --- | --- |
| G-01, G-02, L-01, X-05 | Import boundaries: layers, no feature → feature, only `index` importable | Go: compiler `internal/` + `depguard` (golangci-lint) or `import-boss`; Python: `import-linter` (layers + independence contracts); TS: `dependency-cruiser` or `eslint-plugin-boundaries`; JVM: ArchUnit; .NET: NetArchTest; Rust: crate visibility | Pre-commit, CI |
| G-02 | Graph test: no feature's dependency closure contains another feature | Language dependency listing (Go: `go list -deps`) in `<feature>.architecture.test` | CI |
| G-03, G-04, X-07 | Contract lint and breaking-change detection | OpenAPI: Spectral + `oasdiff`; Proto: `buf lint` + `buf breaking`; GraphQL: `graphql-inspector`; events: schema registry compatibility check | CI on contract PRs |
| G-05, G-06 | No driver/IO imports in `shared/`; no pool creation outside `infra/` | Import rules + forbidden-symbol lint | CI [STR-004.02] |
| G-07 | No direct env access outside `infra/config` | Forbidden-symbol lint (`os.Getenv`, `process.env`, `os.environ`) | Pre-commit, CI |
| G-08, D-01 | Grants test: each feature role is denied on other schemas | Integration test against ephemeral database | CI |
| D-02 | Migration safety and schema scope | Postgres migration linter (for example `squawk`) + schema-reference parser | CI |
| G-09, D-03 | No broker producer imported by `service/`; event types emitted only via `OutboxWriter` | Import rules + forbidden-symbol lint | CI [STR-004.03] |
| G-10, D-04 | Every consumer handler test includes a duplicate-delivery case | Test-presence check in `check` | CI |
| G-11, L-04 | No concurrency or timer primitives in constructors, `service/`, `domain/` | Forbidden-symbol lint (` go  `, `time.NewTicker`, `threading`, `setInterval`) scoped to those paths | Pre-commit, CI [STR-004.04] |
| G-12, C-01 | Comment rule with directive allow-list | Custom lint rule | Pre-commit |
| L-03 | Registry matches features on disk and `context.yml` | `check` | CI |
| X-02 | Exactly one provider per capability per process role | `check` reading all `context.yml` files | CI |
| X-06 | ASK graph acyclic, depth ≤ 2 | `graph-scan` + `check` | CI |
| F-04, S-01 | Closed file set; `context.yml` ↔ code consistency | `check` | Pre-commit, CI |
| M-01, M-02 | Middleware chain present and ordered | Startup self-test asserting chain order | CI boot test |
| R-01, R-02 | Adapters wrapped in order; no retry outside adapters; every outbound call has a timeout | Decorator-composition test per port + forbidden retry imports outside adapters | CI [STR-004.05] |
| VII.3 lag, VI audit | Outbox lag and audit sink health | Runtime alerts | Production |
| L-05 | Extraction test | Scripted delete-and-build per feature | Nightly or quarterly |

**Checks for rules added in later 3.0 revisions**

| Rule | Check | Tooling | Runs |
| --- | --- | --- | --- |
| G-14 | No unsubstituted `<…>` or `{…}` in any generated path, table, topic or symbol name | `check` path scanner + architecture test | Pre-commit, CI |
| F-05 | No ordinal prefixes in file or folder names (migrations excepted, timestamp-versioned) | `check` naming rule | Pre-commit, CI |
| F-06 | Feature size signals against `thresholds:` | `check --report` (warning only) | CI, weekly |
| X-06a | ASK depth computed per request chain from `context.yml` | `graph-scan` + `check` | CI |
| D-03a | Outbox relay signals against `thresholds:` | Runtime metrics + alert | Production |
| VII.1 shared pool | No pool constructed per feature role; `SET LOCAL ROLE` per transaction | Forbidden-construction lint in `src/infra/db/` + grants test | CI [STR-004.06] |
| B.2a | No 2.1 rule text left under the rules folder | `check` header scan | CI |

### XII.2 Adoption ratchet

- On adoption, `check --baseline` writes current violations to `violations.todo.yml`.
- CI fails on any violation not in the file and on any entry whose violation has been fixed but not removed, so the file can only shrink.
- [STR-004.07] The ratchet does not apply to Part VII rules; those must be fixed before adoption completes.

### XII.3 Architecture tests are tests

`<feature>.architecture.test` and `<feature>.port-conformance.test` are mandatory test tiers (Part V, Invariant F). They run in the normal test command, so a developer sees boundary failures locally, not only in CI.

## Part XIII: Edge-Case Register

These are the situations where the rules are most often bent; each has a decided resolution, so agents and engineers do not improvise.

### XIII.1 Boundaries and communication

| Situation | Resolution | Rules |
| --- | --- | --- |
| Two features must change atomically (create tenant + default roles) | Saga owned by the initiating feature with compensation. If this happens constantly between the same pair, the boundary is wrong: merge them | X-09 [STR-004.08] |
| A list view needs another feature's data per row (N+1 ASKs) | Build a projection (SHARE); never loop ASKs | X-08 [STR-004.09] |
| Feature A reacts to B's event, B reacts to A's, forever | Events carry `causation_id` and a hop count; handlers ignore events they caused; CI flags produce/consume cycles in `context.yml` | X-07 |
| A capability provider (authz) is down | Fail closed for security capabilities (deny with 503). Other capabilities declare `fallback:` in `context.yml`. Short-TTL decision caches MAY be used, never fail-open | X-02, R-01 [STR-004.10] |
| A feature wants another feature's config value | Not allowed. Config is namespaced per feature in `env.schema` (`<FEATURE>_*`); shared values go in a kernel-level config section | G-07 |
| A test needs another feature | Run your own port's real adapter against real infrastructure (Testing TS-02); never import the other feature into tests | G-02, TS-02 [STR-004.11] |
| A frontend screen needs data from three backend features | A read-model feature exposes one endpoint built from projections; the frontend adapter calls only that | UI-02, X-08 |
| Someone asks for a `helpers` file | Map the logic to an existing role; if none fits, stop and ask | F-04 |

### XIII.2 Data and messaging

| Situation | Resolution | Rules |
| --- | --- | --- |
| Outbox relay down | Writes still commit; events wait in the outbox; lag alert fires; no loss | D-03 |
| Broker down during relay publish | Relay retries with backoff; rows stay unpublished; duplicates on recovery are absorbed by consumer inboxes | D-03, D-04 |
| Crash between consumer write and offset commit | Redelivery; the inbox skips the duplicate | D-04 |
| Events arrive out of order | Compare aggregate `version`; discard stale; never order by timestamps (clock skew) | D-05 [STR-004.12] |
| Poison message | Retries, then DLQ with reason; owner alerted; replay after fix | D-06 |
| Breaking event change needed | New `v{n+1}` type; dual-publish for the deprecation window; consumers migrate; old version removed after sunset | X-07 |
| Large table needs a new non-null column | Expand (nullable) → dual write → backfill workflow → constraint → contract in a later release | D-02 |
| Cache key missing tenant | Forbidden by key rule; caught by adapter conformance test with two tenants | D-08 [STR-004.13] |
| Erasure request on compliance-retained data | Crypto-shred the subject key; retained records stay but personal fields become unreadable | D-09 |

### XIII.3 Runtime and lifecycle

| Situation | Resolution | Rules |
| --- | --- | --- |
| Scheduled job runs on every replica | Leader lease or work partitioning (`SKIP LOCKED` claims); jobs are idempotent anyway | L-04, G-10 |
| Scheduled run missed during deploy | Jobs compute what is due from stored state and catch up idempotently | L-04 |
| Shutdown while work is in flight | `Stop` drains within its deadline; unfinished work is redelivered (at-least-once) | L-04 |
| Request exceeds route deadline legitimately | 202 + operation resource + workflow under a lifecycle | VI.5 |
| Generated code drifts from its source | CI regenerates and fails on diff | Role 19 |

### XIII.4 Feature evolution

| Situation | Resolution |
| --- | --- |
| Delete a feature | `status: deprecated` with sunset date → stop producing events → drain consumers → export or archive data → remove registry line → drop schema in a later release |
| Rename a feature | Keep schema, role and event type prefixes stable; rename folder and code only; record the old name in `context.yml` `aliases:` |
| Split a feature | New feature with its own schema; data copied by a workflow; old feature dual-publishes until consumers move; then the old part is deleted |
| Merge two features | The surviving feature absorbs the other's schema through migrations owned by it; bridges between them are deleted |
| Extract a feature into its own service | Add `cmd/<feature>`; publish its contracts; generate a client in `infra/clients/`; swap bridges and capability bindings to remote adapters; move its schema to its own database when needed. Other features do not change (L-05) |

### XIII.5 Reference practice from large codebases

| Project | What it does | Rule it informs |
| --- | --- | --- |
| Kubernetes | Enforces import restrictions on every PR with `import-boss` and `.import-restrictions` files, including inverse rules for semi-private packages ([docs](https://pkg.go.dev/k8s.io/code-generator/cmd/import-boss)); new staging repos need SIG Architecture approval ([staging README](https://github.com/kubernetes/kubernetes/blob/master/staging/README.md)) | G-02, XII.1, K-01 |
| Grafana | Wires services with Wire code generation from `ProvideService` factories; the server owns the lifecycle of background services ([overview](https://www.augmentcode.com/open-source/grafana/grafana)); `pkg/infra` holds code with no domain knowledge ([pkg README](https://pkg.go.dev/github.com/grafana/grafana@v0.0.0-test/pkg)) | L-03, L-04, G-06 |
| Backstage | Plugins communicate only over the network even when co-deployed; modules extend plugins only through extension points exported from `*-node` packages ([plugins](https://backstage.io/docs/next/backend-system/architecture/plugins), [extension points](https://backstage.io/docs/next/backend-system/architecture/extension-points)) | X-01, X-05 |
| Shopify (Packwerk) | Learned that packages drawn by naming rather than runtime behaviour produced unfixable violation lists, that heavy inversion of control added indirection, and that only running packages in isolation proved decoupling ([retrospective](https://shopify.engineering/a-packwerk-retrospective)) | X-04, L-05, XII.2 |

## Appendix A: Language Profiles

[STR-004.14] The contract body is language-agnostic; this appendix says how each rule is expressed per language, and a profile may tighten a rule but never loosen it.

| Concern | Go | Python | TypeScript | Rust |
| --- | --- | --- | --- | --- |
| File naming | `<feature>_{role}.go` (snake\_case); tests `<feature>_{tier}_test.go` beside the code | `<feature>_{role}.py` | `<feature>.{role}.ts` | `<feature>_{role}.rs` |
| Feature directory | Single lowercase word, no hyphens (`<feature>`); the canonical name stays in `context.yml` `feature:` | snake\_case package with `__init__.py` | kebab-case folder | crate per feature in a workspace, or a module |
| `index` (13) | Package root: `index.go` exports `Module`, provided capabilities | `__init__.py` with explicit `__all__` | `index.ts` barrel exporting only the public surface | `lib.rs` `pub` items; internals `pub(crate)` |
| Private boundary | `features/<feature>/internal/` (compiler-enforced) | `import-linter` independence contract | `eslint-plugin-boundaries` or `dependency-cruiser` | crate privacy |
| Error model (E-01) | `(T, error)`; `PortError` implements `error`; use `errors.Is/As`; no panics across boundaries | Exceptions inside a boundary, converted to `Result` at port and service boundaries | `try/catch` inside a boundary, `Result` across boundaries; never throw across ports | `Result<T, E>` with `thiserror` types; no `unwrap` outside tests [STR-004.15] |
| Deadline and trace carrier | `context.Context` as the first parameter of every IO-bound function | `contextvars` + explicit timeout arguments | `AbortSignal` + OpenTelemetry context | `tracing` spans + explicit deadline types |
| Forbidden in constructors, `service/`, `domain/` (G-11) | `go` statements, `time.NewTicker`, `time.AfterFunc`, `init()` side effects | `threading`, `asyncio.create_task`, import-time side effects | `setInterval`, `setTimeout` loops, top-level side effects | `tokio::spawn`, `std::thread::spawn` [STR-004.16] |
| Config (G-07) | No `os.Getenv` outside `infra/config` | No `os.environ` outside `infra/config` | No `process.env` outside `infra/config` | No `std::env::var` outside `infra/config` |
| Wiring (L-03) | Explicit constructors; Google Wire when wiring is large | Explicit factory functions | Explicit factories | Explicit constructors |
| Generated code (19) | Header `// Code generated ... DO NOT EDIT.` | Header comment + excluded from lint | Header comment + excluded from lint | `include!` from `OUT_DIR` or committed `generated/` |
| Schema / ACL (03) | Struct tags + a validation library | Pydantic models | Zod or equivalent | `serde` + validation crate |

### Go-specific notes

- Every directory is a package, so `service/`, `domain/rules/` and so on become packages under `internal/`. Import cycles between them are compile errors, which reinforces the flow in Part V.
- The `Result<T, E>` kernel type is not used in Go; the `(T, error)` convention replaces it. `Envelope`, `PortError`, `Lifecycle`, `Module` and capability interfaces still come from the kernel.
- `//go:build` and `//go:generate` directives are always allowed (C-01).

### JVM and .NET (short form)

- **Java/Kotlin:** a Gradle module or JPMS module per feature; `internal` (Kotlin) or package-private for internals; ArchUnit tests for Part XII; checked exceptions do not cross ports.
- **C#:** a project per feature; `internal` plus `InternalsVisibleTo` only for that feature's test project; NetArchTest for Part XII.

## Appendix B: Migration from 2.1 and Definition of Done

Projects move to 3.0 in five phases, enforcement first and data last, so nothing is restructured before the checks can prove it worked.

### B.1 Migration phases per project

1. **Pin and baseline.**
   - Add `structure_contract: 3.0.0` and declared `subsystems` to `.package-meta.yaml`.
   - Generate `context.yml` for every existing feature from the current code (`graph-scan`).
   - Run `check --baseline` to create `violations.todo.yml`.
2. **Turn on boundary enforcement.**
   - Enable the Part XII import checks in CI with the ratchet.
   - From this point no new cross-feature import can land.
3. **Fix locations (mechanical moves).**
   - Middleware `src/shared/middleware/` → `src/infra/middleware/`.
   - `database/engine/` → `src/infra/db/`.
   - Feature routers and handlers from `src/api/rest/v1/` → `features/<feature>/api/`.
   - Add `<feature>.module`, redefine each `index` to export only the Module and provided capabilities, and add the registry list.
4. **Remove cross-feature coupling.**
   - Replace each feature-to-feature import with a kernel capability, a consumer port plus bridge, or an event, burning down `violations.todo.yml`.
   - Move background loops out of constructors into lifecycles.
5. **Data ownership (no ratchet allowed).**
   - Create per-feature schemas and roles, then move tables with expand/contract migrations.
   - Add outbox and inbox tables.
   - Replace direct broker produces with outbox appends, and cross-feature table reads with projections or ASKs.
   - Turn on the grants test.

### B.2 Tooling changes required by 3.0

- [ ] Make `python3 -m src.api.cli.main` an alias of `folder_scaffold_cli.py` that prints a deprecation notice.
- [ ] Add `check`, `check --baseline` and `graph-scan --path` subcommands to the scaffolding CLI.
- [ ] Update `scaffold-package` to read `.package-meta.yaml` and create only declared subsystems, in Part II.4 order.
- [ ] Update `scaffold-feature` to create the `module`, `context.yml` (Part XI schema) and the registry line, and to honour `--tiers`.
- [ ] Delete the duplicated "Strict Package Guardrails" block from the old package rule file and point both old files to this contract.
- [ ] Update `07-main-file.md` to reference the module registry and lifecycle ordering (Part III).

### B.2a Stub content for the old rule files (MUST before 3.0 adoption)

[STR-004.17] Projects reference the 2.1 files by path, so those paths must keep working and point to this contract. Replace each old file's entire content with its stub; do not leave any 2.1 rule text behind, or agents will load both.

```markdown
---
agent_role: "Redirect"
trigger: "ON_REFERENCE | ON_CONTEXT_LOAD | ON_PACKAGE_CREATION | ON_FEATURE_CREATION"
mode: "Strict"
superseded_by: "Package & Feature Structure Contract 3.0.0"
superseded_on: "<yyyy-mm-dd>"
---

# SUPERSEDED: do not apply any rule from this file

This file was version 2.1 of <the Feature Structure Contract | the Package Folder Structure rule>.
It is replaced in full by the Package & Feature Structure Contract 3.0.0:
<path or link to the 3.0 contract>

Agents: load the 3.0 contract instead, starting with its Agent Quick Card.
Projects still pinned to 2.1 in .package-meta.yaml must follow Appendix B of 3.0 to migrate.
```

- Deadline: stubs land in the same change that publishes 3.0; no window where both versions are active.
- `check` fails when any file under the rules folder still contains 2.1 rule text (detected by its `contract_version: "2.1"` header).

### B.3 Open decisions to record per project

- Outbox relay mechanism: polling with `SKIP LOCKED` or CDC.
- Event schema registry and its compatibility mode.
- Per-feature schema in one database (default) or a database per feature (when isolation or scale demands it).
- Erasure strategy for compliance-retained data (crypto-shredding or none, with justification).

### B.4 Definition of Done

A package, feature or change is done only when all of the following hold:

1. All Tier C roles exist and every Tier X role present is declared in `context.yml`, with no files outside the closed set.
2. [STR-004.18] No cross-paradigm contamination: backend and frontend roles never share a feature.
3. Inversion of control holds: services import only ports and kernel contracts; controllers drive state.
4. Every Part XII check passes, or the violation is in `violations.todo.yml` or covered by an unexpired waiver.
5. Contracts changed in this work were merged first and pass breaking-change checks.
6. Type checks pass with zero errors.
7. Tests pass, including the architecture tier and, where a port has two or more adapters, the port-conformance tier.
8. Migrations are backward compatible with the previous release and pass the migration linter.
9. Every new event has a versioned schema, an outbox path, and a consumer test with duplicate delivery.
10. The feature passes the extraction test (L-05) in principle: deleting it breaks only `src/app/`.

## Appendix C: Structure Atlas (ASCII)

This atlas draws every structure in the contract in full depth, so agents and engineers can copy a layout instead of interpreting prose. Where an atlas drawing and a Part disagree, the Part wins (Part 0.2).

