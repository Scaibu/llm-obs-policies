# Contract Harmonization Contract v1.0

Dec 11, 2026 · @Chief

## Header and Scope

[HAR-001.01] This contract makes the Package & Feature Structure Contract 3.0.0, the Integration Contract 1.0.0 and the Orchestration Contract 1.0.0 one consistent set. With it, vertical features can be orchestrated with complex logic while every feature stays isolated and no integration breaks. Where the three disagree, this contract decides, and it lists the exact text each one must change (Part X).

```yaml
---
agent_role: "Contract Set Steward & Cross-Contract Compliance Enforcer"
trigger: "ON_CONTEXT_LOAD | ON_REFERENCE | ON_PACKAGE_CREATION | ON_FEATURE_CREATION | ON_INTEGRATION_CREATION | ON_PROCESS_CREATION | ON_CONTRACT_CHANGE"
scope: "Every package, feature, integration and process governed by any contract of the set"
mode: "Strict. MUST blocks merge and deploy; MAY informs; no SHOULD rules"
contract_version: "1.0.0"
governs:
  - "Package & Feature Structure Contract 3.0.0 -> 4.0.0"
  - "Integration Contract 1.0.0 -> 1.1.0"
  - "Orchestration Contract 1.0.0 -> 1.1.0"
load_order: ["harmonization", "structure", "integration", "orchestration"]
source_of_truth: "this file for cross-contract rules; each contract for its own subject"
---
```

[HAR-001.02] **How to read this contract.** Every rule has an ID prefixed `H-`, a level (MUST or MAY), the conflict it resolves, and the check that enforces it (Part XI). Rules that change another contract show **Before** (the text as it stands) and **After** (the text that replaces it). Placeholders use `<name>` only (Structure G-14).

[HAR-001.03] **The goal in one sentence.** Features never import each other; they meet only through published, versioned contracts (kernel capability, step contract, event, data contract), so any feature can change, be deleted or be extracted while every process and integration that uses it keeps working.

### Conflicts this contract resolves

| # | Conflict | Contracts | Resolved by |
| --- | --- | --- | --- |
| K-01 | Two ways to settle a conflict (fixed precedence vs "stricter wins") | S, I, O | H-01 |
| K-02 | SHOULD rules exist in S; I and O say none exist but adopt S levels | S, I, O | H-02 |
| K-03 | Waivers live in two places with different approvers | S, I | H-03 |
| K-04 | Rules enforced only by review are ADVISORY in S but non-waivable in I | S, I | H-04 |
| K-05 | Rule ID `C-01` means two different rules | S, O | H-05 |
| K-06 | S writes numbers into rules; I and O forbid numbers without a source | S, I, O | H-06 |
| K-07 | Cross-feature sagas are `Workflow<Ctx>` in S and I, but must be `Process` in O | S, I, O | H-20, H-21 |
| K-08 | Engine retries and adapter retries stack (two layers) | S, I, O | H-40, H-41 |
| K-09 | Engine writes process events outside the feature's transaction | S, O | H-50 |
| K-10 | "Exactly three channels" vs RECONCILE and engine steps | S, I, O | H-10, H-12 |
| K-11 | Business fragments exported through `index` and imported by another feature | S, O | H-73 |
| K-12 | Dual-run bridge holds comparison logic and IO | S, I | H-82 |
| K-13 | Three error vocabularies; `rejected` means two things | S, I, O | H-30, H-31 |
| K-14 | Webhooks cannot pass the HTTP middleware chain | S, I | H-60 |
| K-15 | Step handlers have no middleware chain | S, O | H-61 |
| K-16 | Progress recorded in three places | S, I, O | H-80 |
| K-17 | Two idempotency key formats | I, O | H-81 |
| K-18 | Readiness checks all dependencies vs never vendors | S, I | H-83 |
| K-19 | One kind of event vs internal and integration events | S, I | H-51 |
| K-20 | Code-defined processes would import an engine SDK into `domain/` | S, O | H-22, H-75 |
| K-21 | New contract folders not declared in the package layout | S, I, O | H-74 |
| K-22 | Process, step handler and webhook files outside the closed file set | S, I, O | H-75 |
| K-23 | `src/infra/orchestration/` missing; vendor clients not importable | S, I, O | H-74, H-86 |
| K-24 | Fragments and conformance suites in the kernel break kernel governance | S, I, O | H-84 |
| K-25 | Counter-numbered migrations | S, I | H-76a |
| K-26 | Engine workers have no declared process role | S, O | H-77 |
| K-27 | Contradictions inside single documents and broken references | S, I, O | Part X.4, X.5 |

### Agent Quick Card

**Before any change**

1. Load this contract first, then Structure, Integration, Orchestration (H-00).
2. Read `.package-meta.yaml`, `integrations.yml` and the target feature's `context.yml`.
3. Pick the channel with the H-11 flow. Pick `Workflow<Ctx>` or `Process` with the H-20 test.
4. Declare first (context.yml, integrations.yml, step or process contract), then build, in the same change.
5. If two rules still point in different directions, stop and ask (H-01).

[HAR-001.04] **Never**

- Import another feature's code, read its tables, or call its step handler directly (H-13).
- Retry in a service, handler, step handler, bridge, generated client or process definition outside the H-40 rules.
- Let the engine write to any outbox (H-50).
- Map a vendor validation error to `rejected` (H-31).
- Put a number in a rule or a definition without a declared parameter and source (H-06).

**Always**

- One error vocabulary: kernel `PortError` kinds and the H-31 table.
- One idempotency key template (H-81).
- Business truth in the provider feature; routing in the process owner's rule table (H-24).

## Part 0: The Contract Set

The four contracts are one rule system: one precedence order, one set of rule levels, one waiver record, one ID scheme and one parameter source.

### 0.1 Load order and supremacy (H-00, MUST)

- Agents load this contract first, then Structure, Integration and Orchestration, in that order.
- Where this contract and another contract of the set disagree, this contract wins. Where this contract is silent, each contract rules its own subject: Structure decides where code lives, Integration how code behaves at a boundary, Orchestration how many boundaries are crossed in a planned order.
- The API, Data, Observability, Core Domain, Security Scanning, Testing and Integration Measurement contracts are specializations: each rules its own subject (for example the API Contract owns wire status codes) and follows this contract on anything shared between contracts.
- A change to any contract of the set that contradicts this contract is rejected until this contract is changed in the same PR.

### 0.2 One precedence order (H-01, MUST)

**Before.** Structure 0.2 used a fixed order and stop-and-ask. Integration and Orchestration said "where two contracts speak, the stricter rule wins".

[HAR-001.05] **After.** One order for the whole set. A lower level never justifies breaking a higher one.

| Level | Rules at this level |
| --- | --- |
| 1 Security, data integrity, compliance | S Part VII, S VI auth chain, I Part VIII, I-12, I-140 to I-161, O-82, O-83 |
| 2 Isolation and dependency direction | S Parts III and IV, I-02, I-03, O-00, O-52, H-13 |
| 3 Behaviour at boundaries | I Parts I to VII and IX, O Parts IV, V, VII, H Parts III to VI |
| 4 Contracts and compatibility | S Part II, I Part X, O Part III and XI, H Part VII |
| 5 Structure and naming | S Parts V, IX, H Part VIII |
| 6 Style | comments, file naming, placeholders |

- Two rules at **different levels**: the higher level wins.
- Two rules at the **same level** that point the same way (one stricter): the stricter wins.
- [HAR-001.06] Two rules at the **same level** that point in different directions: the agent MUST stop and ask, and the answer becomes an amendment to this contract. It MUST NOT pick one silently.

### 0.3 One set of rule levels (H-02, MUST)

[HAR-001.07] **Before.** Structure had MUST, SHOULD and MAY. Integration and Orchestration said "no SHOULD rules" while adopting Structure's levels "unchanged".

**After.**

| Prefix | Levels allowed | SHOULD means |
| --- | --- | --- |
| Structure rules (G-, L-, X-, F-, M-, D-, E-, OT-, R-, C-, K-, S-, P-, BL-) | MUST, SHOULD, MAY | Warning in CI; deviation recorded in `context.yml` `deviations:` with a reason [HAR-001.08] |
| `I-`, `O-`, `H-` | MUST, MAY | Not used. A SHOULD found in these texts is read as MUST until it is fixed (Part X.4) [HAR-001.09] |

### 0.4 One waiver record (H-03, MUST)

**Before.** Structure kept waivers in `context.yml`, approved by the feature owner. Integration kept them in `integrations.yml`, approved by the architecture and security owners, bounded by policy.

**After.** One record, in the feature's `context.yml`. `integrations.yml` and process registry entries reference it by ID.

```yaml
waivers:
  - id: "<feature>-W<nnn>"
    rule: "<rule id>"
    reason: "<why compliance is not possible now>"
    owner: "@<team>"
    approvers: ["@<architecture-owner>", "@<security-owner>"]
    granted: "<yyyy-mm-dd>"
    expires: "<yyyy-mm-dd>"          # <= granted + policy.waiver.max_duration
    renewals: <n>                     # <= policy.waiver.max_renewals
    tracking: "<issue link>"
```

- [HAR-001.10] A waived MUST becomes a warning until `expires`, then fails CI again and blocks deploys of the package.
- **Non-waivable**: the union of Structure 0.4 (Part VII data rules, G-01), Integration 0.5 rule 3, Orchestration 0.4, and these: H-01, H-05, H-13, H-30, H-40, H-50, H-81.
- [HAR-001.11] The adoption ratchet (`violations.todo.yml`) applies only to code that existed before adoption; it never applies to non-waivable rules or to new features, integrations or processes.

### 0.5 What counts as enforcement (H-04, MUST)

**Before.** Structure XII: a rule without an automated check is ADVISORY. Integration XIV: some non-waivable rules (I-100, I-102, I-103) are enforced only by REVIEW.

**After.** A rule is enforced when it has one of these, named in Part XI:

- **AUTO**: a CI, pre-commit, deploy or runtime check that blocks.
- [HAR-001.12] **REVIEW**: a required PR-template field or checklist line, approved by the two people of Integration 0.5 rule 5, and retained as evidence (I-188).

[HAR-001.13] A rule with neither is a contract defect, tracked as an issue against this contract. It is never silently ADVISORY.

### 0.6 One ID namespace (H-05, MUST)

**Before.** Structure `C-01` is the comment rule. Orchestration `C-01` to `C-74` are checks (C-01 = duplicate start). Structure also uses `O-01` (tracing), which collides with Orchestration's `O-` prefix.

**After.**

| Prefix | Owner | Example |
| --- | --- | --- |
| `G- L- X- F- M- D- E- R- K- S- P- BL- C- UI-` | Structure | `C-01` comment rule |
| `OT-` | Structure (renamed from `O-` in Structure VIII.2) | `OT-01` tracing and metrics |
| `I-` | Integration | `I-43` |
| `O-` | Orchestration rules | `O-62` |
| `OC-` | Orchestration checks (renamed from `C-`) | `OC-01` duplicate start |
| `IV- EC- ER-` | Orchestration invariants and edge cases | `EC-09` |
| `P1- to P4-` | Structure runtime paths | `P2-2` |
| `H- HE- XC-` | This contract: rules, edge cases, cross-contract checks | `XC-01` |

A rule ID is unique across the set. CI check XC-01 fails on any duplicate.

Other contracts of the set keep their own prefixes (`AP- AG- API-EC- API-INV-` API, `DC-` Data, `OB-` Observability, `DM- DM-EC- DM-INV-` Core Domain, `SV- LV- CV- TC- MS-` Security, `TS- TS-EC- TS-INV-` Testing). Register, edge-case, check and measurement IDs that reuse a short prefix above (Data `C- E- P-`, Measurement `M-`, Register `D- O- T-`, Core Domain `P- D-`, Security `D-`, this contract's `K- M- D-` tables) are local to their document and are always cited with the document name, for example "Data C-15" or "Measurement M-01". An unqualified ID always means the owner in the table above.

### 0.7 Numbers are parameters (H-06, MUST)

[HAR-001.14] **Before.** Structure wrote numbers into rules (R-01 "at most 3 attempts", "10% of calls", X-07 "two releases or 30 days", X-06 depth 2, `thresholds:` without sources). Integration 0.6 and Orchestration 0.5: every number is a declared parameter with a source; agents never fill one from memory.

**After.**

- Every number used by any rule of the set is a parameter with `{ value, source }`, source one of `vendor_doc`, `regulation`, `measured`, `decision`.
- [HAR-001.15] Organization values live in `integration-policy.yml`. Package values in `.package-meta.yaml` `thresholds:` and `integrations.yml`. A narrower scope may tighten, never loosen.
- Structure's numbers become policy parameters with their current value as the `decision` default:

| Structure rule | Before | After (parameter in `integration-policy.yml`) |
| --- | --- | --- |
| R-01 | at most 3 attempts | `retry.max_attempts_cap: { value: 3, source: "decision: <ADR>" }`; every `retry.max_attempts` and `step.retry.max_attempts` <= cap |
| R-01 | retries <= 10% of calls (SHOULD) | `retry.budget_ratio_cap: { value: 0.1, source: "decision: <ADR>" }` |
| X-06 | depth 2 | `ask.max_depth: { value: 2, source: "decision: <ADR>" }`; raising needs an ADR |
| X-07 | two releases or 30 days | `event.dual_publish_min_releases`, `event.dual_publish_min_days` |
| II.1 `thresholds:` | bare numbers | each value becomes `{ value, source }` |

```yaml
# .package-meta.yaml, before
thresholds:
  outbox_lag_p99_seconds: 5
# after
thresholds:
  outbox_lag_p99_seconds: { value: 5, source: "decision: ADR-<nnn>" }
```

### 0.8 Placeholders and references (H-07, MUST)

- All texts of the set use `<name>` placeholders. `{name}` in Integration and Orchestration means the same until Part X replaces it.
- A reference to a document outside the set (for example `v2.0-api-contract.md`, `07-main-file.md`, "Feature Files guide", "Infrastructure guide I2") is valid only when the document is in the repository's rules folder. A missing reference fails XC-03.
- "Structure Contract Rule 0" means G-00.

### 0.9 Language agnosticism (H-08, MUST)

The normative text of every contract in the set names no programming language, framework, runtime, engine product, library or vendor tool. Rules speak of roles, boundaries, contracts, mechanisms and checks.

- [HAR-001.16] A file extension is always the placeholder `[ext]`. A tool is named by its kind ("import-boundary checker", "schema diff", "migration linter", "durable execution engine"), never by product.
- How a rule is realized in one language (visibility keywords, package layout, error idiom, test runner, check tool) belongs in a **realization profile**: a separate document outside the contract set. A profile may only tighten a rule, names the rules it realizes, and fails XC-04 if it contradicts one.
- Examples of real products in reference tables (for instance Integration XV.11, Structure XIII.5) are informative only and move to an appendix marked non-normative.
- Language-specific passages now in the set (Structure Appendix A, the Go notes in V.6, C.2 and XII.1, product names in Integration XIV and Orchestration OQ-01) move to realization profiles; Part XII lists each one.
- A rule whose only realization is language-specific (for example "compiler-enforced private boundary") is restated as the property it guarantees: "internals of a feature are unreachable from outside the feature, enforced by the build or by the import-boundary check".

## Part I: The Five Channels Between Features

Features reach each other through exactly five channels, and none of them is an import: each goes through a kernel contract, a bridge in `src/app/`, the broker, the engine or a controller.

### I.1 The channels (H-10, MUST)

**Before (Structure X-01).** "Features talk through exactly three channels (ASK, TELL, SHARE)." Integration I-00 added RECONCILE; Orchestration added engine-dispatched steps. Neither fitted the three.

**After (replaces X-01).**

| Channel | Use when | Mechanism | Caller depends on provider's | Declared in |
| --- | --- | --- | --- | --- |
| TELL (default) | Something happened; others may react | Event appended to the producer's outbox in the state change's transaction | Event schema only | `context.yml` `events.produces` / `consumes` |
| SHARE | A feature needs another feature's data to answer reads | Consumer's own projection, built from TELL events | Event schema + declared `max_staleness` | `context.yml` `projections` |
| ASK | The caller cannot change anything safely without the answer now | Kernel capability, or consumer port + bridge in `src/app/bridges/` | Capability or port contract + latency class | `context.yml` `asks` with reason |
| STEP | Ordered, compensated, waiting, deadline-bound or operable work across features (H-20) | Engine task to the provider's step handler, through a published step contract | Step contract only | Process registry entry (`integrations.yml` `processes:`) + provider `context.yml` `steps.provides` |
| RECONCILE | Infrastructure or platform desired state | Declarative state + one controller per field (Integration Part VI) | Resource schema + field ownership | `integrations.yml` class `control-plane` |

[HAR-001.17] Reading another feature's tables, calling another feature's code, and calling another feature's step handler without the engine are never channels.

### I.2 Choosing the channel (H-11, MUST)

| Step | Question | If yes | If no |
| --- | --- | --- | --- |
| 1 | Does the work change infrastructure state? | **RECONCILE** | Go to step 2 |
| 2 | Does it span features in a declared order, need compensation, have a deadline or queryable status, wait for people, timers or callbacks, or need pause, retry or skip by operators? (Orchestration O-01) | **STEP** (a Process) | Go to step 3 |
| 3 | Does the caller need an answer before it may change anything? | Go to step 4 | **TELL** |
| 4 | May the answer be up to `max_staleness` old? | **SHARE** | Go to step 5 |
| 5 | Do 3 or more features need the same check? | **ASK** through a kernel capability | **ASK** through a consumer port plus bridge |

Take the steps in order and stop at the first one that gives a channel.

### I.3 STEP and the ASK depth limit (H-12, MUST)

- A STEP is not an ASK hop. The engine is infra; the call chain restarts at the provider's step handler with depth 0.
- Inside a step handler, the provider's own ASKs count toward `ask.max_depth` from 0 (Structure X-06a).
- [HAR-001.18] A step handler never ASKs the process owner, and a process definition never ASKs anything: routing rules read only process state and engine time (Orchestration O-45, O-51).
- Cycles between processes (`requiresCompleted`) and cycles in the ASK graph are checked separately (Orchestration `checkCrossProcessCycles`, Structure X-06).

### I.4 Isolation invariants (H-13, MUST, non-waivable)

These hold at every moment. Each has a check in Part XI.

| ID | Invariant | Check |
| --- | --- | --- |
| H-13a | No file under `src/features/<a>/` imports anything under `src/features/<b>/`. Tests included | Import rules + dependency-closure test (Structure XII.1) |
| H-13b | A process definition imports only `src/shared/kernel/` types; it references providers by step contract name and version | Import rules on `orchestration/` role path |
| H-13c | The only artifacts two features share are published contracts: kernel capability, step contract, process contract, event schema, data contract | XC-02 contract-reference check |
| H-13d | A provider's step handler calls only its own service. It never calls another step, feature or process | Step handler architecture test (Orchestration O-99) |
| H-13e | Deleting `src/features/<x>/` and its registry lines breaks only `src/app/`, process registry bindings that use `<x>` steps, and nothing else | Extraction test (Structure L-05), run per feature |
| H-13f | No feature's database role can read another feature's schema; the engine's role can read no feature schema | Grants test (Structure VII.1) |

Why this is enough: a process owner depends on a provider only through a versioned step contract, and the provider's CI replays the owner's expectations before every deploy (H-72). A provider can change its code freely; it cannot change the contract without a new major version that runs beside the old one.

