# Orchestration Contract v1.1

How 34 to 50 large features are coordinated from one place: ordered and concurrent steps, priorities, failure handling for every step, reusable building blocks, and contracts that keep all of it from breaking when any feature changes.

```yaml
---
agent_role: "Process Orchestration Architect & Process Compliance Enforcer"
trigger: "ON_PROCESS_CREATION | ON_PROCESS_CHANGE | ON_STEP_CONTRACT_CHANGE | ON_REFERENCE"
scope: "Every multi-step process that spans more than one feature, package, vendor or request"
mode: "Zero-compromise. MUST blocks merge and deploy; MAY informs; no SHOULD rules"
contract_version: "1.1.0"
governed_by: "Contract Harmonization Contract 1.0.0"
companions:
  - "Integration Contract 1.1.0"
  - "Package & Feature Structure Contract 4.0.0"
source_of_truth: "process definitions (feature R09) + integrations.yml processes: section"
---
```

**Relation to the other contracts.** The Structure Contract decides *where code lives*. The Integration Contract decides *how code behaves at a boundary*. This contract decides *how many boundaries are crossed in a planned order, with planned failure behaviour*. Waivers, the ratchet, the zero-compromise policy (Integration Contract Part 0.5) and declared parameters (Integration Contract Part 0.6) apply here; rule levels follow Harmonization H-02 (no SHOULD). Conflicts resolve by the Contract Harmonization Contract v1.0, rule H-01.

[ORC-001.01] **How to read this contract.** Every rule has an ID prefixed `O-` and maps to an enforcement check in Part XV. Every rule is MUST unless labelled MAY. Function structures use the notation below; nothing in a structure is an example value unless it is labelled *illustrative*.

```text
NOTATION
├── {name}           placeholder declared in a process definition, step contract or registry
├── `param.key`      a declared parameter (Part 0.5); this contract supplies no default
├── name(in) → out   a function and what it returns; children are called in order
├── (error path)     functions that run only on failure
├── (rejected path)  functions that run when work is refused before it starts
├── [engine]         provided by the orchestration engine
├── [kernel]         provided by the shared kernel
├── [cross]          a call into another file, feature or package
├── [trace] [error] [log] [metric]   the concern a function serves
├── ──►              synchronous call or control flow
├── ══►              asynchronous dispatch, message or event
└── STOP             the flow ends; nothing further runs
```

---

## Open Questions

Read these first. Each is a decision this contract cannot make for you, and each blocks something specific. Until the first group is answered, the contract is a design, not an enforceable standard. Where a question has a default this contract currently assumes, the question says so, and the assumption is a guess until you confirm it.

"Blocks" names what cannot be finished or enforced before the answer. "Owner" is who decides.

### Q.1 Approvals and adoption

| ID | Question | Why it matters | Blocks | Owner | Related |
| --- | --- | --- | --- | --- | --- |
| OQ-01 | Which durable execution engine is adopted, and how do this contract's concepts map to it (instance, step, gate, signal, query, timer, continue as new, versioning markers, task queues)? | The contract is written against concepts. Fencing tokens, per-key serialization across instances, cross-process prerequisites and shadow comparison may need custom work depending on the engine. | Engine wiring, 12.2 implementation, replay and nondeterminism detection | platform | [O-97](#121-build-or-adopt-o-97-must), [12.2](#122-engine-responsibilities-o-98-must) |
| OQ-02 | Do you approve adding the `orchestration` kernel types beside the unchanged `Workflow<Ctx>`, and the step handler as a new ingress kind under Invariant C? | Both change the Structure Contract. Without approval no process or step handler can be written to this contract. | All definitions and step handlers | you | [O-10](#22-kernel-additions-o-10-must), [O-99](#123-provider-step-handler-o-99-must) |
| OQ-03 | Is the `processes:` registry section part of the Integration Contract, or does this contract stay a companion? | Decides who owns the registry schema and its CI check. | Registry validation, catalog generation | you | [O-26](#37-registry-entry-o-26-must) |
| OQ-04 | **Closed:** Structure Contract 4.0.0 is current (Harmonization XII.1, H-120). | Role numbers (R02, R03, R06, R07, R09, R16) are taken from 3.0. A mismatch changes file placement and invariants. | Structure references throughout | you | Part 0 header |
| OQ-05 | Which two existing processes are the pilot? | The first processes find the gaps in the contract. Choosing the two that hurt most gives real failure data before 34 to 50 features commit. | Rollout plan, first conformance suites | you | [Appendix A.1](#a1-new-process-design-review-before-code) |
| OQ-06 | How do existing flows move onto this contract: rewrite, wrap, or leave as choreography? | Existing event flows may satisfy Part 0.2 as choreography and should not be forced into processes. | Migration plan | process owners | [O-01](#02-orchestrate-or-choreograph-o-01-must) |

### Q.2 Engine and platform

| ID | Question | Why it matters | Blocks | Owner | Related |
| --- | --- | --- | --- | --- | --- |
| OQ-07 | Are definitions written as code, as declarative data, or both? | Code definitions need the engine's versioning markers to stay replayable; declarative data is easier to validate but limits expression. The validator in 4.6 assumes a definition can be expanded to a graph in either case. | Validator input format, determinism lint | platform | [O-45](#55-determinism-o-45-must), [O-91](#112-deterministic-replay-o-91-must) |
| OQ-08 | Does the chosen engine provide time skipping for tests, nondeterminism detection, and per-queue worker capacity? | The test layers assume all three. | 15.1 test layers | platform | [O-120](#151-test-layers-o-120-must) |
| OQ-09 | One engine cluster or one per region, and what is the failover model for instances? | Region failover (OC-66) requires reconciling external effects before resuming; the model decides how. | Region failover design, chaos tests | platform | [ER-15](#part-xvi-edge-case-register), OC-66 |
| OQ-10 | How is per-tenant fair share implemented: per-tenant queues, weighted admission in the dispatcher, or the engine's own fairness? | `tenantAdmission` is specified; its mechanism is not. | Fair share and starvation tests | platform | [O-33](#44-priority-o-33-must), IV-13 |
| OQ-11 | Where do lock leases live, and who guarantees monotonically increasing fencing tokens? | The engine may not provide them; a separate store may be needed, and providers must reject stale tokens. | Lock implementation, provider handlers | platform | [O-34](#45-mutual-exclusion-and-per-key-order-o-34-must), IV-16 |
| OQ-12 | Build or buy the operator console? | The console actions are specified in 14.3; the engine's own UI may cover only part of them. | Operator tooling, audit | platform | [O-112](#143-console-o-112-must) |
| OQ-13 | Where do generated artifacts (catalog, diagrams, coverage reports, dashboards, alerts) live, and in what language is the generator written? | Generated files must not be hand edited, so their location and generator must be fixed. | Generation pipeline | platform | [O-71](#810-coverage-o-71-must) |

### Q.3 Semantics this contract chose without your decision

| ID | Question | Why it matters | Blocks | Owner | Related |
| --- | --- | --- | --- | --- | --- |
| OQ-14 | A `not-applicable` branch counts as neither success nor failure at a join (`all` ignores it; `quorum(n)` counts applicable branches only). Confirm or change. | Changes which processes complete when a conditional branch is skipped. This is a guess. | Join validation and tests | you | [4.8.3](#483-joins-42-o-31-and-the-sibling-rules-of-51-o-40), EC-06 |
| OQ-15 | Instances sharing a `serializeBy` key are ordered only among those waiting for the step. Does any process need strict start order across all instances? | If yes, it must be modelled with `requiresCompleted`, which changes graph design. | Ordering of tenant-scoped processes | process owners | EC-11, IV-18 |
| OQ-16 | A critical step waits behind a running lower-priority step that holds a lock; no priority inheritance. Accept, or adopt inheritance? | Inheritance needs preemption or lease handover that most engines lack. | Lock design | platform | EC-26 |
| OQ-17 | A hard `after` on an optional or conditional step is rejected unless the dependent declares how skipped and not-applicable count. Is rejecting the right default, or should one meaning be fixed? | Affects every definition with optional steps. | `checkConditionalPredecessors` | platform | EC-01, EC-02 |
| OQ-18 | A compensation is never refused for lack of process time. Is that acceptable for processes whose deadline is a regulatory limit? | Compensation after the deadline may itself breach a regulation. | Deadline policy for regulated processes | process owners | [7.6.2](#762-function-structure), OC-17 |

### Q.4 Parameters and ownership

| ID | Question | Why it matters | Blocks | Owner | Related |
| --- | --- | --- | --- | --- | --- |
| OQ-19 | Who owns `integration-policy.yml` (organization defaults), and who may tighten per process? | Every duration, limit and threshold needs a source, and agents may not fill them from memory. | Every process registration | platform | [O-04](#05-declared-parameters-o-04-must) |
| OQ-20 | What are the priority classes, their capacity shares and aging behaviour? | The contract fixes three class names; capacity and aging values are parameters nobody has set. | Queue configuration, load tests | platform | [O-33](#44-priority-o-33-must) |
| OQ-21 | Who owns the platform default policy profile, and how are changes reviewed? | A change affects every process that does not override the cell, and CI reruns all of them. | Default profile, policy completeness | platform | [O-62](#74-policy-resolution-and-completeness-o-62-must), [O-77](#93-policy-profiles-o-77-must) |
| OQ-22 | When two or more teams share one business outcome, who is the process owner? | A process has one owner; shared outcomes otherwise become shared definitions that change under each other. | Ownership of cross-team processes | you | [O-00](#01-what-one-place-means-o-00-must) |
| OQ-23 | Are sub-process and fragment thresholds a rule or a judgement call? | 9.5 gives a test (own owner, version, history limit or retry); borderline cases need a tiebreaker. | Review of large definitions | platform | [O-79](#95-composition-rules-o-79-must) |

### Q.5 Operations and people

| ID | Question | Why it matters | Blocks | Owner | Related |
| --- | --- | --- | --- | --- | --- |
| OQ-24 | Where do people resolve manual items: the console, the ticketing system, or both? | Manual items carry full context and a deadline; the tool decides how the decision returns as a signal. | Manual item flow, overdue escalation | platform | [O-54](#65-escalation-to-people-o-54-must) |
| OQ-25 | What identity and authorization source decides who may send a signal, approve, or operate an instance? | Signals, approvals and operator actions are authorized and audited; the source must exist. | Signal and console authorization | platform | [O-22](#33-signal-and-query-contracts-o-22-must), [O-69](#77-pause-resume-cancel-and-terminate-o-69-must) |
| OQ-26 | How is the two-person approval for terminate and migrate implemented, and who may be the second person? | Both actions can leave effects unreconciled. | Terminate and migrate actions | platform | [O-69](#77-pause-resume-cancel-and-terminate-o-69-must), [O-93](#114-migrating-running-instances-o-93-must) |
| OQ-27 | Who declares an S1 incident for a failed compensation, and what is the response time? | The contract says money, access and provisioning failures are S1; it does not say who raises it. | Incident process | platform | [O-68](#76-compensation-o-66-to-o-68-must) |
| OQ-28 | How often are game days run, which provider outages are rehearsed, and who judges the result? | `gameday.interval` is a parameter with no value and no owner. | Game day schedule | platform | [O-120](#151-test-layers-o-120-must) |

### Q.6 Data and compliance

| ID | Question | Why it matters | Blocks | Owner | Related |
| --- | --- | --- | --- | --- | --- |
| OQ-29 | Who scrubs and maintains the replay history corpus for each process, and how long is it kept? | Replay tests are only as good as the corpus, and the corpus must not hold personal data or secrets. | Replay layer | process owners | [O-92](#113-replay-tests-o-92-must) |
| OQ-30 | Where are large payloads stored, with what access control and retention? | State holds references only; the store must match the process's retention and erasure. | Large-data steps | platform | [O-81](#part-x-data-between-steps) |
| OQ-31 | How do erasure requests reach process histories, and what happens to a history that must be kept for audit? | Histories hold identifiers and personal data minimized to what steps need. | Retention and erasure flow | platform | [O-84](#part-x-data-between-steps) |
| OQ-32 | Which Integration Contract identifiers does each reference column cite? | The reference columns use only the 19 identifiers this contract already cited (I-17, I-21, I-22, I-32, I-43, I-45, I-75, I-104, I-150 to I-153, I-157, I-158, I-172, I-175, I-179, I-180, I-188, Part X). A "none" means nothing was cited, not that no rule exists. | Traceability to the Integration Contract | you | Parts IV, VII, VIII, XII, XV, XVI |
| OQ-33 | What are the sunset periods for deprecated step contracts and process versions? | OC-73 warns before the sunset and blocks after it; the date is a parameter. | Retirement policy | platform | [O-95](#116-retiring-versions-o-95-must), OC-73 |

---

## Contents

- [Open Questions](#open-questions)
- [Part 0: Before Orchestrating Anything](#part-0-before-orchestrating-anything)
- [Part I: Vocabulary](#part-i-vocabulary)
- [Part II: Architecture of One Place](#part-ii-architecture-of-one-place)
- [Part III: The Contracts You Maintain](#part-iii-the-contracts-you-maintain)
- [Part IV: Ordering, Dependencies and Priority](#part-iv-ordering-dependencies-and-priority)
- [Part V: Concurrency](#part-v-concurrency)
- [Part VI: Where Complex Logic Lives](#part-vi-where-complex-logic-lives)
- [Part VII: Failure Handling](#part-vii-failure-handling)
- [Part VIII: The Check Catalog](#part-viii-the-check-catalog)
- [Part IX: Reusability](#part-ix-reusability)
- [Part X: Data Between Steps](#part-x-data-between-steps)
- [Part XI: Versioning and Changing Running Processes](#part-xi-versioning-and-changing-running-processes)
- [Part XII: The Engine](#part-xii-the-engine)
- [Part XIII: Placement in the Package Tree](#part-xiii-placement-in-the-package-tree)
- [Part XIV: Observability and Operations](#part-xiv-observability-and-operations)
- [Part XV: Testing and Enforcement](#part-xv-testing-and-enforcement)
- [Part XVI: Edge-Case Register](#part-xvi-edge-case-register)
- [Part XVII: Complete Function Structure](#part-xvii-complete-function-structure)
- [Appendix A: Checklists](#appendix-a-checklists)

---

