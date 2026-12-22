## Part XII: Amendment Register

Each row is one edit to one contract, with the text as it stood and the text that replaced it. Applied on Dec 11, 2026: the files now carry Structure 4.0.0, Integration 1.1.0 and Orchestration 1.1.0 (file names unchanged).

### XII.1 Structure Contract 3.0.0 → 4.0.0

| Section | Before | After | Rule |
| --- | --- | --- | --- |
| Header | `contract_version: "3.0.0"` | `"4.0.0"`; `governed_by: "Contract Harmonization Contract 1.0.0"` | H-00 |
| 0.2 | Own precedence list | "Precedence for the whole set is Harmonization H-01." | H-01 |
| 0.4 | Waiver fields `rule, reason, owner, expires, tracking` | Add `id, approvers[architecture, security], granted, renewals`; limits from `policy.waiver.*` | H-03 |
| 0.6 | "New text uses `<name>` only" | unchanged; applies to the whole set | H-07 |
| new 0.7 | — | "The set is language-agnostic (H-08). Realization profiles are outside the set." | H-08 |
| II.1 `thresholds:` | bare numbers | `{ value, source }` each; add `feature_max_processes`; add `subsystems.orchestration`, `subsystems.contracts` gains `steps, processes, fragments, data`; remove `middleware_omissions`; add `critical_for_readiness` | H-06, H-60, H-83 |
| II.2 tree | no `orchestration/`, no step, process, fragment, data contracts | Harmonization VIII.1 tree | H-74 |
| III.1 L-01 table, feature row | "only `infra/clients/*` generated SDK types" | "generated client types in `clients/<package>/generated/`; interface types of `clients/<vendor>/` for the owning feature only; the kernel's `orchestration/` types" | H-86 |
| IV.1 X-01 | "exactly three channels" | Harmonization I.1 five-channel table | H-10 |
| IV.3 X-03 | bridges translate and delegate | add: "Dual-run is a resilience decorator bound in `src/app/`; the bridge never compares." | H-82 [HAR-005.01] |
| IV.5 X-05 | `index` exports Module, provided capabilities, `exposes` | unchanged; add: "Fragments are contracts (H-73), never `index` exports." | H-73 [HAR-005.02] |
| IV.6 X-06 | "MUST NOT exceed depth 2" | "MUST NOT exceed `ask.max_depth`; a STEP is not a hop (H-12)." | H-06, H-12 [HAR-005.03] |
| IV.7 X-07 | "two releases or 30 days" | `event.dual_publish_min_releases`, `event.dual_publish_min_days`; add `visibility` | H-06, H-52 |
| IV.9 X-09 | saga = `domain/workflows/<feature>.{process}.workflow` | "Multi-feature processes are `Process` instances on the engine (H-20, H-21); compensation per Orchestration O-66 to O-68." | H-21 |
| IV.10 | recurring provider work = workflow + lifecycle | "In-feature recurring work: workflow + lifecycle. Cross-feature or operable: Process (H-23)." | H-23 |
| V.3 role table | roles 01 to 19 | add 02w, 02s, role 20; module returns `steps()`, `processes()` | H-75, H-79 |
| V.4 | Invariants A to G; E = workflows per process | E = in-feature workflows; add H = processes per business outcome; F tier list = H-78 | H-75, H-78 |
| V.6 last line | Go-specific move under `internal/` | "Internals are unreachable from outside the feature, enforced by the build or the import-boundary check." | H-08 |
| V.8 F-06 | size signals | add `processes owned > feature_max_processes`; exempt process-owning features from the fold rule | H-76 |
| VI.1 M-01 | omission per package | omission per chain and route in `context.yml` | H-60 |
| VI new | — | M-03 webhook chain, M-04 step task chain | H-61, H-62 |
| VII.1 D-01 | `svc_platform` only | role table of H-112 incl. `svc_outbox_relay`, `svc_orchestration`; `orchestration` schema | H-112 |
| VII.4 D-04 | inbox = `processed_events` | three inbox tables of H-53 | H-53 |
| VIII.1 E-01 table | adapter `PortError` five kinds | nine kinds; mapping by H-31 | H-30, H-31 |
| VIII.1 status mapping line | own list | "Status mapping: Harmonization H-31." | H-31 |
| VIII.2 | rule ID `O-01` | renamed `OT-01` | H-05 |
| VIII.3 R-01 | "at most 3 attempts"; "10%"; "Retries exist in exactly one layer: the adapter" | `retry.max_attempts_cap`, `retry.budget_ratio_cap`; "Immediate retries only in adapters; engine re-dispatch only per H-40." | H-06, H-40 |
| X.1 kernel | `PortError` five kinds; `Module` six members | `PortError` per H-30; `Module` per H-79; add `orchestration/` types and `ProcessControl` | H-30, H-79, H-84, H-100 |
| X.3 K-01 | two-consumer rule for every new type | exemption for types introduced by a contract of the set | H-84 |
| XI.1 context.yml | no steps, processes, ingress kinds | add `steps`, `processes`, `ingress.webhooks`, `ingress.omit`, event `visibility` | H-79, H-52 |
| XII.1 tooling column | product names per language | mechanism names only; products move to realization profiles | H-08 |
| XII | "a rule without a check is ADVISORY" | "AUTO or REVIEW (H-04); neither is a contract defect" | H-04 |
| XIII.5 | reference practice with products | marked non-normative appendix | H-08 |
| Appendix A | language profiles | removed from the contract; becomes realization profiles | H-08 |
| C.1 | `network-map.yaml`; `svc_outbox_relay` without `svc_platform` | `network_map.yaml` everywhere (II.2 spelling); roles per H-112 | XII.4 below |
| C.2 Go profile delta | language-specific | removed | H-08 |
| C.3.6 api readiness | "dependencies reachable" | "declared critical dependencies (H-83)"; add `orchestration-worker` row | H-83, H-77 |
| VI.4 vs X.1 vs XVI A.2-5 | three envelope shapes | one: success `Envelope { success; statusCode; data; meta }`, `meta` fields of API Contract III.1; failures are bare RFC 9457 Problem Details, not wrapped | XII.4 below |
| XVI | refers to `v2.0-api-contract.md` | valid only if that file is in the rules folder (H-07); otherwise the `meta` list is copied here | H-07 |
| Part numbering | XIII jumps to XVI | renumber XVI as XIV | XII.4 below |

### XII.2 Integration Contract 1.0.0 → 1.1.0

| Section | Before | After | Rule |
| --- | --- | --- | --- |
| Header | `companion: "Package & Feature Structure Contract 3.0.0"` | `"4.0.0"`; `governed_by: Harmonization 1.0.0` | H-00 |
| Relation paragraph | "Where both contracts speak, the stricter rule wins." | "Conflicts resolve by Harmonization H-01." | H-01 |
| Notation | `{name}` placeholders | `<name>` | H-07 |
| 0.5 rule 4 | waivers recorded in the registry | recorded in `context.yml` (H-03); the registry references the waiver ID | H-03 |
| 0.5 rule 3 table | non-waivable list | add H-01, H-05, H-13, H-30, H-40, H-50, H-81, H-110, H-112, H-113 | H-03 |
| 0.1 Channel | ASK, TELL, SHARE, RECONCILE | add STEP | H-10 |
| II.5 I-23 | bridge owns comparison | dual-run decorator (H-82) | H-82 |
| III.7 I-36 | "sagas with an owning process manager" | "sagas are Orchestration processes in the owning package (H-21); remote steps per H-102" | H-21, H-102 |
| III.8 | cloud-resource saga as a workflow | Process | H-21 |
| IV.3 I-42 | four vendor error bullets | "Vendor outcomes map to kernel `PortError` by Harmonization H-31; validation errors are `invalid`, business declines `rejected`." | H-31 |
| IV.4 I-43 | key `{tenant}:{operation_id}:{step}` | H-81 templates | H-81 |
| IV.6 I-45 | completion by webhook and polling | add: "inside a process, completion reaches the engine as a signal on the step key (H-103)" | H-103 |
| VI.2 I-61 | "SHOULD force-apply" | "MUST force-apply their own fields" | H-02 [HAR-005.04] |
| VII.4 I-73 | backfills are workflows run by a lifecycle | "pausable or cross-feature backfills are processes (H-21); in-feature, non-operable ones stay workflows" | H-21 |
| VII.6 I-75 | last line ends "(Structure Contract VII.9).what is critic" | remove "what is critic"; add: "Process state and history are a listed copy (H-113)." | H-113 |
| VIII.3 I-82 | "Exceptions require a waiver with expiry" while I-82 is non-waivable | remove the waiver sentence | H-03 |
| IX.5 | budgets for request paths | add: "For steps, `step.deadline` plays the role of `route.deadline` (H-42)." | H-42 |
| XIII.2 | webhook handler `{owner}.{vendor}.webhook.handler`; capability file `.capability` | `<owner>.<vendor>.webhooks.handler`; `<capability>.contract` | H-75, H-84 |
| XIII.2a | `{seq}_*.up.sql`; conformance in kernel; `outbox-relay.[ext]` | timestamped up and down migrations; conformance under `tests/kernel/`; `messaging.outbox-relay.[ext]` | H-76a, H-84 |
| XIV, XV.11 | product names | mechanism names; products in a non-normative appendix | H-08 |
| XIV | REVIEW rows | kept; defined by H-04 | H-04 |
| XVII.1 I-170 | probes | unchanged; Structure C.3.6 aligned (H-83) | H-83 |
| XVII.3 | restore and failover | add step 3 of H-114 | H-114 |

### XII.3 Orchestration Contract 1.0.0 → 1.1.0

| Section | Before | After | Rule |
| --- | --- | --- | --- |
| Header | companions Integration 1.0.0, Structure 3.0.0; "the stricter rule wins" | Integration 1.1.0, Structure 4.0.0; H-01 | H-00, H-01 |
| Notation | `{name}` | `<name>` | H-07 |
| OQ-01, OQ-07, OQ-11 | name engine concepts with examples | unchanged; no product names | H-08 |
| OQ-04 | "attached Structure Contract is 2.1" | closed: Structure 4.0.0 | XII.4 below |
| 2.2 O-10 | kernel types beside `Workflow<Ctx>` | unchanged; add `StepTask`, `StepOutcome`, `ProcessControl`; types only | H-84, H-100 |
| 2.3 O-11 | tool table | replaced by H-20 table | H-20 |
| 3.1 O-20 | step contract fields | H-70 field list incl. `completion`, `integrations_used`, `reauthorize` | H-70, H-111 |
| 3.6 O-25 | consumer expectations, no location | H-72 location and deploy gate | H-72 |
| 3.7 registry | `definition: domain/workflows/{owner}.{process}.process`; `diagram` in workflows; `lifecycle:` field | `orchestration/<owner>.<process>.process`; `generated/<owner>.<process>.diagram.md`; remove `lifecycle:`; add `principal:`, `data_classes:`, `erasure:` | H-22, H-75, H-110, H-113 |
| 7.2 classes table | "Domain errors mapped" column | "Mapped from kernel PortError by H-31" | H-31 |
| 7.3 O-63 `retry` | engine retries steps | engine re-dispatch only per H-40; budget shared per H-41 | H-40, H-41 |
| 7.6.2, 12.2.2 | `emitTerminalEvent ══► outbox` | dispatch the outcome step; `completing` state (H-50) | H-50 |
| 9.2 O-76 | business fragments exported through `index` | fragments are contracts (H-73) | H-73 |
| VIII catalog | check IDs C-01 to C-74 | OC-01 to OC-74, every reference updated | H-05 |
| 12.1 O-97 | "Structure Contract Rule 0" | "Structure G-00" | H-07 |
| 12.2.11, OC-21 | "Infrastructure guide, I2" | Integration IX.4 (load shedding) and H-77 | H-07 |
| 12.3 O-99 | `api/workflow/v1/handlers/{provider}.step.handler`; "same middleware chain" | `api/steps/v<n>/<provider>.steps.handler`; chain M-04 (H-62) | H-62, H-75 |
| 7.2 | "Feature Files guide" | "kernel PortError kinds (H-30)" | H-07 |
| XIII O-101 | forbidden list | add: process definition outside `orchestration/`; engine SDK imported outside `orchestration/` and `src/infra/orchestration/`; engine writing an outbox | H-22, H-50 [HAR-005.05] |

### XII.4 Contradictions inside single documents

| Document | Contradiction | Fix |
| --- | --- | --- |
| Structure | Three response envelope shapes (VI.4, X.1, XVI A.2-5) | One shape (XII.1) |
| Structure | `network_map.yaml` (II.2) vs `network-map.yaml` (C.1) | `network_map.yaml` |
| Structure | `svc_platform` (VII.1) vs `svc_outbox_relay` (C.1) as if one role | Both exist with distinct grants (H-112) |
| Structure | Part XVI follows Part XIII | Renumber to XIV |
| Integration | "no SHOULD rules" vs I-61 SHOULD | MUST [HAR-005.06] |
| Integration | I-82 non-waivable vs "exceptions require a waiver" | Remove the waiver sentence |
| Integration | Stray text "what is critic" in VII.6 | Remove |
| Orchestration | OQ-04 says the Structure Contract is 2.1 | Closed |

### XII.5 References that must resolve

| Reference | In | Resolution |
| --- | --- | --- |
| `v2.0-api-contract.md` | Structure XVI | Add to the rules folder, or copy the referenced `meta` list into Structure |
| `07-main-file.md` | Structure III.2, B.2 | Add to the rules folder, or replace with Structure C.6 |
| "Feature Files guide" | Orchestration 7.2 | H-30 |
| "Infrastructure guide, I2" | Orchestration OC-21, 12.2.11 | Integration IX.4 and H-77 |
| "Structure Contract Rule 0" | Orchestration O-97 | G-00 |

XC-03 fails while any reference is unresolved.

## Part XIII: Enforcement

Every H- rule maps to an AUTO or REVIEW check below, and nine cross-contract checks keep the four documents consistent with each other as they change.

### XIII.1 Rule → check

| Rule | What is checked | Mechanism | Kind | Runs | Blocks |
| --- | --- | --- | --- | --- | --- |
| H-00, H-01 | Every contract in the rules folder pins the set versions; no contract claims another conflict-resolution rule | Header scan of the rules folder | AUTO | CI | merge |
| H-02 | No SHOULD in `I-`, `O-`, `H-` rule text | Text scan | AUTO | CI | merge |
| H-03 | Waivers only in `context.yml`, all fields present, approvers distinct from the author, non-waivable rules never waived, expiry within policy | Waiver validator in `check` | AUTO | pre-commit, CI | merge, deploy |
| H-04 | Every rule has a row in an enforcement table | Rule-ID to enforcement-table cross-reference | AUTO | CI on contract change | merge |
| H-05 | Rule IDs unique across the set | XC-01 | AUTO | CI on contract change | merge |
| H-06 | Every number in rule text is a parameter; every parameter has value and source; adapter attempts × engine attempts <= `retry.amplification_cap` | Parameter resolver | AUTO | pre-commit, CI | merge |
| H-07 | Placeholders `<name>`; references resolve | XC-03 | AUTO | CI | merge |
| H-08 | No language, framework, engine product or vendor tool names in normative text; profiles only tighten | Term deny-list scan of normative sections; XC-04 | AUTO + REVIEW | CI on contract change | merge |
| H-10, H-11 | Every cross-feature interaction is declared as one of the five channels | `check` reading `context.yml` and `integrations.yml` | AUTO | CI | merge |
| H-12 | ASK depth per request chain; STEP not counted | `graph-scan` | AUTO | CI | merge |
| H-13a to H-13f | Import boundaries, contract-only sharing, step handler purity, extraction, grants | Import-boundary check; dependency-closure test; step handler architecture test; scripted delete-and-build; grants test | AUTO | pre-commit, CI, nightly | merge |
| H-20, H-21 | No `Workflow<Ctx>` references another feature's contract or waits on a signal; every cross-feature compensation is in a Process | Architecture test on roles 09 and 20 | AUTO | CI | merge |
| H-22 | Engine definition SDK imported only in `orchestration/` and `src/infra/orchestration/` | Import-boundary check | AUTO | pre-commit, CI | merge |
| H-24 | Routing rules read only process state and engine time | Determinism lint + rule-table schema | AUTO | CI | merge |
| H-30 to H-32 | One `PortError`; adapters map every vendor outcome to a kind; handlers use the table; no `rejected` for vendor validation | Kernel type check; mapping-function and sandbox tests per adapter; handler mapping tests | AUTO | CI | merge |
| H-33 | Class or mapping changes ship as new majors | Step contract diff | AUTO | CI on contract PRs | merge |
| H-40 to H-42 | No retry construct outside adapters, remote adapters and the engine; `attemptsExhausted` set; budgets shared; step deadline covers attempts | Forbidden-construct scan; adapter decorator test; budget wiring test; `checkCriticalPath` | AUTO | CI | merge [HAR-005.07] |
| H-50 | No outbox write outside a feature's `UnitOfWork`; every process with `events_emitted` has an outcome step | Forbidden-construct scan on `src/infra/orchestration/`; registry check | AUTO | CI | merge |
| H-51, H-52 | Event names; `visibility` declared; other packages consume only `integration` events | `context.yml` lint; broker ACLs generated from the registry | AUTO | CI, admission | merge, deploy |
| H-53 | Each inbox table exists where needed, with its unique key and retention | Migration check | AUTO | CI | merge |
| H-60 to H-63 | Chain per ingress declared; four chains present and ordered; every failure row tested | Startup self-test; chain tests | AUTO | CI boot test | merge, deploy |
| H-70 to H-74a | Step, process, fragment contracts valid; contract-first; expectations replayed; fragments only as contracts; compatibility | Schema validation; contract-only PR check; expectation replay in provider CI; import check; contract diff | AUTO | CI, deploy | merge, provider deploy |
| H-74 to H-79 | Paths, roles, migrations, process roles, test tiers, module members, `context.yml` fields | Closed-file-set rule; naming rule; XC-05, XC-09 | AUTO | pre-commit, CI | merge |
| H-80, H-81 | Ledger row before every effectful call; one key template; no personal data in keys; parameters digest bound | Adapter conformance case; key-template lint | AUTO | CI | merge |
| H-82 | Bridges contain no comparison, flag read or metric emit | Bridge architecture test | AUTO | CI | merge |
| H-83 | Probes check only declared critical dependencies | Probe-definition lint | AUTO | CI | merge |
| H-84 | Kernel holds types only; no tests or fragment code in it | Kernel content scan | AUTO | CI | merge |
| H-85 | Each audit kind reaches its sink by its path | Audit path tests | AUTO | CI | merge |
| H-86 | Vendor client imports only by the owning feature | Import-boundary check | AUTO | pre-commit, CI | merge |
| H-100 | `start` only for owned processes; `signal` only with a received step key | XC-06 + runtime check in the engine client | AUTO | CI, runtime | merge |
| H-101 | Every trigger declared; event triggers dedupe by `event_id` then business key | Registry check; trigger tests | AUTO | CI | merge |
| H-102 | Every used step bound locally or remotely; remote steps have Class 2 entries | Binding check | AUTO | CI | merge, deploy |
| H-103, H-104 | Asynchronous steps have a lookup and a gate timeout; degradation modes compatible with side effects | XC-07 | AUTO | CI | merge |
| H-105 | No list endpoint reads the engine store | Call-graph check | AUTO | CI | merge |
| H-110, H-111 | Tasks carry a valid on-behalf-of claim; no user token in state; reauthorizing steps call the Authorizer | M-04 tests; state data-class check | AUTO | CI | merge |
| H-112 | Role grants per XI.3 | Grants test | AUTO | CI | merge |
| H-113 | Process data classes, retention and erasure declared; corpus scrubbed | Registry check; XC-08 | AUTO | CI | merge |
| H-114 | Restore and failover include history reconciliation | Restore drill evidence | REVIEW | game day | release |

### XIII.2 Cross-contract checks

These run on every change to any contract of the set, and on every change to `context.yml`, `integrations.yml`, `.package-meta.yaml` or `integration-policy.yml`.

| ID | Check | Fails when |
| --- | --- | --- |
| XC-01 | Rule ID uniqueness | An ID is defined twice anywhere in the set |
| XC-02 | Contract-only sharing | A feature references another feature by anything other than a published contract name and version |
| XC-03 | Reference resolution | A cited rule ID, section, path or external document does not exist |
| XC-04 | Profile conformance | A realization profile loosens or contradicts a rule it names |
| XC-05 | Declaration agreement | `context.yml`, `integrations.yml`, `.package-meta.yaml` and the files on disk disagree on a step, process, integration, lifecycle, topic, ingress or role |
| XC-06 | Process control scope | A feature starts or queries a process it does not own, or signals without a step key it received |
| XC-07 | Degradation compatibility | A step's side-effect class or completion is incompatible with the degradation mode of an integration it uses |
| XC-08 | Data in process artifacts | A replay corpus, fixture, state schema or signal schema holds an undeclared personal field or any secret field |
| XC-09 | Path coverage | A path named in any contract of the set is missing from the H-74 tree or the H-75 role table |

### XIII.3 Function structure of the set check

```text
contractSetCheck(change) → Verdict
├── loadSet(rulesFolder) → { harmonization, structure, integration, orchestration, profiles }
│   └── ensureVersionsPinned(set) → Result                              H-00
├── indexRules(set) → RuleIndex
│   ├── uniqueIds(index) → errors                                      XC-01
│   ├── levelsAllowed(index) → errors                                  H-02
│   └── enforcementCovered(index, enforcementTables) → errors           H-04
├── resolveReferences(set, repository) → errors                          XC-03
├── scanTerms(normativeText, denyList) → errors                          H-08
├── checkProfiles(profiles, index) → errors                              XC-04
├── checkPaths(set, pathModel) → errors                                  XC-09
└── for each package
    ├── checkDeclarations(contextFiles, registry, packageMeta, disk) → errors   XC-05
    ├── checkSharing(features) → errors                                         XC-02
    ├── checkProcessControl(callGraph, ownership) → errors                      XC-06
    ├── checkDegradation(stepContracts, integrations) → errors                 XC-07
    └── checkProcessData(corpora, fixtures, schemas) → errors                  XC-08
```

