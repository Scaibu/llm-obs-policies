## Part XV: Testing and Enforcement

### 15.1 Test layers (O-120, MUST)

[ORC-011.01] Ten layers, each proving something the others cannot. A layer is required for a process when the "Required for" column applies.

| Layer | What it proves | How it runs | Rules | Checks and invariants | Required for | Runs when | Evidence |
| --- | --- | --- | --- | --- | --- | --- | --- |
| Validation | Every definition passes the static graph validation. | `validateDefinition` over each definition and fragment expansion. | [O-35](#46-static-validation-of-the-graph-o-35-must) | OC-45, IV-01 to IV-11, IV-15, IV-19 | every process | pre-merge, at registration | validation report [ORC-011.02] |
| Routing logic | Every routing rule row and every branch behaves as declared. | One test per row; engine time controlled by the test (time skipping), no real waiting. | [O-51](#62-routing-rules-as-decision-tables-o-51-must) | OC-11 | processes with rule tables | pre-merge | row coverage report [ORC-011.03] |
| Policy completeness | The full (step, failure class) matrix resolves to allowed actions. | Matrix computed by the engine; each cell checked by `ensureAllowed`. | [O-62](#74-policy-resolution-and-completeness-o-62-must) | all failure classes | every process | pre-merge | matrix report [ORC-011.04] |
| Step conformance | Each provider implementation behaves exactly as the step contract, including repeated keys and unknown-outcome lookup. | The contract's conformance suite run against the real implementation on real infrastructure. | [O-25](#36-verification-o-25-must) | OC-30, OC-63 | every provider step | provider pre-merge | suite result [ORC-011.05] |
| Consumer expectations | Every process's expectations of every step still hold. | Process owners' expectations replayed in the provider's CI. | [O-25](#36-verification-o-25-must), [O-96](#117-step-contract-changes-from-the-provider-side-o-96-must) | OC-22, OC-34 | every process using a provider step | provider pre-merge and deploy | expectation result [ORC-011.06] |
| Replay | The history corpus replays without divergence after every change. | The scrubbed corpus replayed through the new definition, fragment, profile or rule. | [O-92](#113-replay-tests-o-92-must) | OC-65, OC-69, IV-20 | every active definition version | pre-merge | divergence report [ORC-011.07] |
| Failure injection | Each applicable check of Part VIII is handled as declared. | A test injects the condition into real infrastructure and real vendor sandboxes (killed process, cut or delayed connection) and asserts the declared handling. | [O-71](#810-coverage-o-71-must) | every applicable OC-01 to OC-74 | every process | pre-merge | coverage report per process [ORC-011.08] |
| Engine chaos | No duplicate effects and no lost instances when the platform fails. | Worker killed mid-step, lease lost, store unavailable, deploy with running instances. | [O-71](#810-coverage-o-71-must) | OC-61 to OC-65, EC-09, EC-29 | the engine and critical processes | scheduled and before engine upgrades | chaos run record [ORC-011.09] |
| Load | The process holds at its declared concurrency limits, against providers' declared capacity. | A load test per critical process, recorded as `source: measured`. | [O-42](#53-concurrency-limits-o-42-must) | OC-18, OC-21, OC-67, IV-13, IV-14 | critical processes | before release and on limit changes | measured parameters [ORC-011.10] |
| Game days | Pauses, escalations, compensations and recovery work with people involved. | At `gameday.interval`, a provider of a critical process is made unavailable in a controlled scope. | [O-113](#144-alerts-and-runbooks-o-113-must) | OC-32, OC-56 | critical processes | at `gameday.interval` | game day report [ORC-011.11] |

[ORC-011.12] Time is never waited for in tests; the engine's time skipping advances gates, timers and deadlines.

### 15.2 Enforcement matrix (O-121, MUST)

| Rules | What is checked | Mechanism | Stage | Blocks | Evidence |
| --- | --- | --- | --- | --- | --- |
| O-00, O-52, O-101 | Import-boundary and forbidden-construct checks on definitions, rules and step handlers. | static analysis | CI | merge | check output [ORC-011.13] |
| O-01, O-02 | Process contract fields required by the registry check; design review checklist (Appendix A.1). | registry check and review | CI and review | merge | checklist in the change [ORC-011.14] |
| O-04 | Every referenced parameter resolves to a value with a source. | parameter resolver | pre-commit and CI | commit and merge | resolver report |
| O-10, O-11 | Kernel types used for cross-feature processes; `Workflow<Ctx>` limited to in-feature steps. | architecture test | CI | merge | test result |
| O-20 to O-26 | Contract schemas validated; registry bindings complete; conformance and consumer expectation suites green. | schema validation, registry check, suites | CI and deploy | merge and provider deploy | suite results |
| O-30 to O-35 | Definition validator, including IV-01 to IV-11, IV-15, IV-19 and the checks `checkConditionalPredecessors` and `checkCrossProcessCycles`. | `validateDefinition` | CI and registration | merge and registration | validation report |
| O-40 to O-45 | Validator (joins, bounds, state writes) and determinism lint on decision code. | validator and lint | CI | merge | lint output |
| O-50 to O-54 | Forbidden-construct checks; routing rule tests; manual item schema check. | static analysis and tests | CI | merge | test result [ORC-011.15] |
| O-60 to O-71 | Policy completeness, compensation declaration, idempotency key template check, failure-injection coverage report. | engine matrix and tests | CI | merge | coverage report |
| O-75 to O-79 | Catalog duplicate-step detection; profile copy detection; inheritance ban. | catalog analysis | CI | merge | catalog diff |
| O-80 to O-84 | State schema data-class check; payload size check; tenant propagation test. | schema check and tests | CI | merge | test result |
| O-90 to O-96 | Replay corpus; worker version coverage check against running versions exported from the engine; retirement gate. | replay, `workerCoverage`, `retireVersion` | CI and deploy | merge, deploy and retirement | divergence and coverage reports |
| O-97, O-98 | Architecture decision record linked from the registry; engine concept mapping present. | registry check and review | review | merge | decision record link |
| O-99 | Step handler architecture test: no business logic, no cross-feature calls. | architecture test | CI | merge | test result |
| O-110 to O-113 | Dashboards and alerts generated from the registry; runbook link resolves. | generator and link check | CI | merge | generated artifacts |
| O-120 | Test layers present per process; evidence attached to releases (Integration Contract I-188). | release gate | release | release | evidence bundle |
| IV-01 to IV-20 | Each invariant is guaranteed by the function or check named in 4.9. | validator, engine guards, property tests | CI and runtime | merge | validation and test reports |
| EC-01 to EC-30 | Each edge case has a test that asserts the resolution in 4.10. | failure-injection and chaos tests | CI | merge | coverage report |
| ER-01 to ER-24 | Each edge case of Part XVI has a test or a runbook step. | tests and runbook review | CI and review | merge | coverage report |

### 15.3 Pipeline function structure

```mermaid
flowchart LR
    CH["Change<br/>definition, rule, fragment,<br/>profile, step contract"] --> PC["Pre-commit<br/>parameters, lint,<br/>forbidden constructs"]
    PC --> CI["CI<br/>validation, policy matrix,<br/>routing, conformance,<br/>expectations, replay,<br/>failure injection"]
    CI --> GEN["Generate<br/>catalog, diagrams,<br/>coverage, dashboards, alerts"]
    GEN --> DP["Deploy gates<br/>worker coverage,<br/>provider expectations,<br/>retirement"]
    DP --> RL["Release<br/>evidence attached"]
```

```text
processPipeline(change) → Verdict
├── detectAffected(change) → { processes, providers, fragments, profiles, rules }
│   └── a profile or fragment change affects every process that pins it
├── preCommit(change) → Result
│   ├── resolveParameters(change) → Result                                     (O-04)
│   ├── lintDeterminism(decisionCode) → Result                                 (O-45)
│   └── checkForbiddenConstructs(change) → Result                              (O-101)
├── ci(affected) → Result
│   ├── validateDefinition(process, registry) for every affected process       (O-35)
│   ├── policyMatrix(process) → Result                                         (O-62)
│   ├── routingTests(process) → Result                                         (O-51)
│   ├── stepConformance(provider) · consumerExpectations(provider) → Result    (O-25)
│   ├── replayCorpus(process) → Result                                         (O-92)
│   ├── failureInjection(process) → Coverage                                   (O-71)
│   └── generateArtifacts(registry, definitions) → catalog, diagrams, coverage, dashboards, alerts
├── deploy(change) → Result
│   ├── workerCoverage(runningVersions) → ok | Gap                             (O-90)
│   ├── providerDeployGate(consumerExpectations) → ok | Blocked                (O-96)
│   └── retirementGate(version) → ok | Blocked                                 (O-95)
└── release(change) → Result
    └── attachEvidence(change, bundle)                                         (I-188)
```

---

## Part XVI: Edge-Case Register

These situations recur in large orchestrated systems. Each has a decided resolution, so nobody improvises during an incident. The edge cases specific to ordering, concurrency and priority are in Part IV.10 (EC-01 to EC-30); these are the ones that arise from change, failure and operation.

| ID | Situation | Decided resolution | Rules and checks | Integration Contract |
| --- | --- | --- | --- | --- |
| ER-01 | A provider adds a new error to a step. | It becomes a failure class only through a new contract version; CI blocks until every process using the step declares a policy for it. | [O-24](#35-compatibility-rules-o-24-must), [O-62](#74-policy-resolution-and-completeness-o-62-must) | Part X |
| ER-02 | A provider deploys a behaviour change under the same major version. | Consumer expectations fail in the provider's CI and block the deploy. | [O-25](#36-verification-o-25-must), [O-96](#117-step-contract-changes-from-the-provider-side-o-96-must) | I-32 |
| ER-03 | Two processes for the same tenant both resize quota at once. | Both steps declare the same lock key; the second waits. | [O-34](#45-mutual-exclusion-and-per-key-order-o-34-must), OC-12 | I-150 |
| ER-04 | A process waits on approval for days and a new version ships meanwhile. | The instance stays on its pinned version; workers keep serving it until it finishes. | [O-90](#111-version-pinning-o-90-must) | none |
| ER-05 | A bug is found in a running version. | New instances move to the fixed version via flag; affected running instances are migrated at a safe point with a tested plan, or handled through manual items. | [O-93](#114-migrating-running-instances-o-93-must), [O-94](#115-shadow-and-gradual-rollout-o-94-must) | I-104 |
| ER-06 | A step times out after charging, provisioning or granting. | `unknown`, then lookup by the same key; success is recorded or the step is retried with the same key; never a fresh key. | [O-63](#73-policy-actions-o-63-must), [O-64](#75-idempotency-keys-for-steps-o-64-must), OC-30 | I-43 |
| ER-07 | A compensation fails at a vendor that refuses to cancel. | Manual item with full context; instance `failed`; S1 for money, access and provisioning. | [O-68](#76-compensation-o-66-to-o-68-must), OC-47 | I-152 |
| ER-08 | One instance fails the same way on every resume. | Parked after `process.max_attempts_total`; other instances unaffected. | OC-68, OC-55 | I-153 |
| ER-09 | A fan-out over a very large collection. | Chunked sub-processes, each below the history limit, with per-item keys. | [O-41](#52-fan-out-over-collections-o-41-must), OC-57 | none |
| ER-10 | A background reindex for one large tenant floods workers. | Separate priority queue and tenant fair share keep critical processes and other tenants moving. | [O-33](#44-priority-o-33-must), OC-21 | I-157 |
| ER-11 | A callback arrives before the step that waits for it starts. | Stored in the instance inbox and applied when the attempt is recorded. | OC-38 | none |
| ER-12 | An operator manually fixed something during an incident. | The manual item is resolved with "already handled", so the process records it and skips the corresponding action. | OC-52 | none |
| ER-13 | The provider of a critical step is down for hours. | Retries stop at the budget; affected instances pause; the process type may be paused from the console; instances resume without repeating completed steps. | OC-56, [O-69](#77-pause-resume-cancel-and-terminate-o-69-must) | none |
| ER-14 | The engine store is unavailable. | No decisions are made and nothing is lost; starts are rejected with retry-after; work resumes from history. | OC-62 | none |
| ER-15 | A region fails over. | Instances resume from replicated history after post-failover reconciliation of external effects. | OC-66 | I-175 |
| ER-16 | A routing rule needs fresh data from a feature. | Not allowed inside the rule; add a step that fetches the data, then route on its output. | [O-45](#55-determinism-o-45-must), [O-51](#62-routing-rules-as-decision-tables-o-51-must) | none |
| ER-17 | Two teams want slightly different versions of the same steps. | One step contract with an expanded input, or a business fragment with parameters; never two near-identical steps. | [O-75](#91-the-step-library-o-75-must), [O-76](#92-fragments-o-76-must) | none |
| ER-18 | A parent is cancelled while children run. | Children are cancelled and compensated before the parent's compensations. | OC-60 | none |
| ER-19 | The same start trigger arrives twice (a redelivered event). | The business key finds the existing instance; it is returned or rejected as the process contract declares. | OC-01 | none |
| ER-20 | A provider retires a major version that a running instance is still pinned to. | Not allowed: retirement is gated on zero running instances and no replay need. A provider that stops serving it anyway causes `pause` and an alert to both owners. | [O-95](#116-retiring-versions-o-95-must), OC-22 | Part X |
| ER-21 | A provider returns an enum value the process has never seen. | The provider's anti-corruption layer maps it to `unknown`; policy decides; the instance never crashes. | OC-70 | none |
| ER-22 | A signal or step output carries another tenant's identifier. | Rejected as `invalid`; a security alert is raised. | [O-83](#part-x-data-between-steps), OC-72 | I-158 |
| ER-23 | A refund, a revoked certificate or a deleted resource is reported after the process completed. | The declared reversal process starts; the original instance stays completed, with a link. | OC-41 | none |
| ER-24 | An operator wants to terminate an instance in a panic. | Terminate needs two-person approval, is audited, and is followed by a manual review of effects already performed. | [O-69](#77-pause-resume-cancel-and-terminate-o-69-must) | none |
| ER-25 | The engine is rolled back to a release that predates the `completing` state while instances sit in `completing`. | Not allowed to happen silently: the release that writes `completing` ships only after a release that reads it is live (expand before use, Core Domain DM-108), and the revert gate refuses a target that cannot read every stored instance state. An older engine that meets an unknown state treats the instance as stuck, alerts and touches nothing; it never re-runs forward steps or emits an outcome. Proof: TS-43 revert drill with instances parked in `completing`. | Harmonization H-50, [O-90](#111-version-pinning-o-90-must), OC-62 | none |
| ER-26 | An outcome step returns `rejected` or `invalid` (the owner refuses the outcome record, for example a schema mismatch after an owner deploy). | The outcome step never triggers compensation: the business effects are done. The instance stays `completing`, a manual item names the owner, and the stuck detector reports it; the outcome is recorded once the owner ships a fix, with the same key. Proof: `<feature>.workflow.test` with the outcome handler refusing, then fixed. | Harmonization H-50, HE-03, OC-52 | none |

---

## Part XVII: Complete Function Structure

Parts IV, VI, VII and XII show the functions of each mechanism. This part joins them into one structure, so the whole orchestrator can be read from top to bottom: what exists, who calls what, what each function reads and writes, and where each concern (trace, error, log, metric) is applied. Nothing here adds a rule or a function; every name is defined in an earlier part, and the section number after a function says where.

### 17.1 The whole orchestrator in one diagram

```mermaid
flowchart TB
    subgraph TIME0["Definition time"]
        AU["Author definition and contracts"] --> VD["validateDefinition"]
        VD --> RV["registerVersion"]
        RV --> GN["generate catalog, diagrams,<br/>coverage, dashboards"]
    end
    subgraph IN["Ingress"]
        ST["startProcess"]
        SG["signal"]
        QY["query"]
        OP["operator actions"]
    end
    subgraph CORE["Engine core, per instance"]
        HS["history and state"]
        SC["scheduler.onEvent"]
        DS["dispatcher.dispatchStep"]
        RS["dispatcher.onStepResult"]
        PL["policy resolution and actions"]
        CP["compensation runner"]
        WT["timers, gates, inbox, manual items"]
        SV["supervision"]
        CM["complete"]
    end
    subgraph PROV["Provider side"]
        QU["class task queue"]
        HD["step handler"]
        SE["provider service"]
    end
    RV --> ST
    ST --> HS
    SG --> HS
    OP --> HS
    QY --> HS
    HS --> SC
    SC --> DS
    SC --> WT
    DS --> QU
    QU --> HD
    HD --> SE
    HD --> RS
    RS --> PL
    PL --> SC
    PL --> CP
    CP --> DS
    WT --> SC
    SV --> SC
    SC --> CM
    CM --> HS
```

### 17.2 The complete function tree

One structure, read from top to bottom. Every function from Parts IV, VI, VII, XII, XIV and XV appears in it with all of its children; nothing is abbreviated or replaced by a pointer. The root is not a function; it names everything the engine, the platform's wrappers, the provider-side handler and the definition-time tooling provide. Each branch is one function group, in the order a process meets them: validation, ingress, history, scheduling, ordering mechanisms, dispatch, the provider handler, outcome handling, policy, compensation, waiting, composition, locks, queues, versions, generation, operator actions and the pipeline.
