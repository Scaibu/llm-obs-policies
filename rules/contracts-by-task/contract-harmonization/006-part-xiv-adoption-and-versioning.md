## Part XIV: Adoption and Versioning

The set moves in six phases, rules first and data last, and no phase starts before the checks that prove the previous one are green.

### XIV.1 Versions (H-120, MUST)

| Contract | From | To | Why this bump |
| --- | --- | --- | --- |
| Harmonization | — | 1.0.0 | New |
| Structure | 3.0.0 | 4.0.0 | MAJOR by its own 0.5: MUST rules added (H-75 roles, M-03, M-04), paths move (role 20, conformance suites), kernel `PortError` and `Module` change [HAR-006.01] |
| Integration | 1.0.0 | 1.1.0 | Defers to H-01; text fixes; no new MUST of its own beyond references [HAR-006.02] |
| Orchestration | 1.0.0 | 1.1.0 | Same |

- Every package pins the set in `.package-meta.yaml`: `contract_set: { harmonization: 1.0.0, structure: 4.0.0, integration: 1.1.0, orchestration: 1.1.0 }`. Mixed pins fail H-00.
- Future changes: a change to one contract that touches a rule of another bumps both and this contract, in one PR, approved by the owners of each (Integration 0.5 rule 5).

### XIV.2 Phases (H-121, MUST)

```text
PHASE 1  RULES          (no code change)
├── merge this contract and the Part XII amendments in one PR
├── add integration-policy.yml parameters for H-06 with sources
├── add contractSetCheck (XIII.3) to CI
└── gate: XC-01, XC-03, XC-09 green

PHASE 2  DECLARATIONS   (no behaviour change)
├── pin contract_set; move waivers to context.yml; add event visibility
├── add steps:, processes:, ingress: to context.yml for what already exists
├── check --baseline → violations.todo.yml for pre-existing code only
└── gate: XC-05 green against the baseline

PHASE 3  KERNEL AND INFRA
├── PortError nine kinds + H-31 mapping in every adapter and handler
├── Module.steps(), Module.processes(); kernel orchestration types; ProcessControl
├── M-03 and M-04 chains; startup self-test
├── src/infra/orchestration/ (engine adopted per Orchestration O-97); orchestration-worker role
└── gate: H-30 to H-32, H-60 to H-63 checks green

PHASE 4  PILOT PROCESSES (Orchestration OQ-05)
├── two processes that hurt most today, each with: step contracts, expectations,
│   step handlers, outcome step, policy profile, replay corpus seed
├── shadow then flag rollout (O-94)
└── gate: process tier, step-conformance tier, failure injection green; one game day

PHASE 5  MIGRATE EXISTING SAGAS AND JOBS
├── each cross-feature Workflow<Ctx> saga → Process (H-21), one per PR
├── dual-run bridges → resilience decorator (H-82)
├── vendor completion paths → H-103 signals
└── gate: violations.todo.yml shrinks to zero for H- rules

PHASE 6  DATA                (no ratchet, Structure XII.2)
├── orchestration schema + svc_orchestration; grants test extended
├── step_results, operation_ledger, webhook_inbox, process_outcome tables
├── restore drill with history reconciliation (H-114)
└── gate: H-112, H-113, H-114 evidence attached to the release
```

### XIV.3 Stubs and old text (H-122, MUST)

- The three old files are replaced in the same change that publishes the new versions; no window where two versions are active (Structure B.2a pattern).
- `check` fails when any file under the rules folder carries an older `contract_version` of a set member without the `superseded_by` header.

### XIV.4 Definition of done for the set (H-123, MUST)

1. XC-01 to XC-09 green on the rules folder and every package.
2. Every H- rule has an AUTO or REVIEW check (H-04), and none is in `violations.todo.yml` except pre-existing code in phases 2 to 5.
3. Every cross-feature process runs on the engine; no `Workflow<Ctx>` crosses a feature.
4. One `PortError`, one key template, one waiver record, one precedence order.
5. Deleting any one feature breaks only `src/app/`, its own registry lines and the step bindings that name it (H-13e).
6. Normative text of the set names no language, framework or product (H-08).

## Appendix A: Worked Example (illustrative)

Four vertical features: `checkout` owns the outcome and orchestrates; `inventory`, `payment` and `shipping` provide steps. No feature imports another.

### A.1 Files per feature

```text
src/features/checkout/                         PROCESS OWNER
├── context.yml                processes.owns: [checkout.place-order]; steps.provides: [checkout.record-outcome@v1]
├── orchestration/checkout.place-order.process.[ext]                 role 20
├── domain/rules/checkout.place-order.rules.[ext]                    role 07 routing
├── api/rest/v1/checkout.rest.handler.[ext]                          start + status (ProcessControl)
├── api/steps/v1/checkout.steps.handler.[ext]                        record-outcome
├── service/checkout.service.[ext]
├── database/migrations/<ts>_create-process-outcome.up.[ext] / .down.[ext]
└── tests/checkout.process.test.[ext]  checkout.step-conformance.test.[ext]  checkout.architecture.test.[ext]

src/features/inventory/                        PROVIDER
├── context.yml                steps.provides: [inventory.reserve@v1, inventory.release@v1, inventory.find-reservation@v1]
├── api/steps/v1/inventory.steps.handler.[ext]
├── service/inventory.service.[ext]     domain/rules/inventory.rules.[ext]
├── database/migrations/<ts>_create-step-results.up.[ext] …
└── tests/inventory.step-conformance.test.[ext] …

src/features/payment/                          PROVIDER + owns the card-processor integration
├── api/steps/v1/payment.steps.handler.[ext]                         charge, refund, find-charge
├── api/webhooks/v1/payment.<vendor>.webhooks.handler.[ext]          M-03
├── infrastructure/adapters/payment.<vendor>.gateway.adapter.[ext]   only immediate retries (H-40)
├── infrastructure/lifecycle/payment.webhook-inbox.lifecycle.[ext]   signals the engine (H-103)
└── database/migrations/ … operation_ledger, step_results, webhook_inbox, external_id_map

contracts/steps/inventory/v1/reserve.step.yaml · contracts/steps/payment/v2/charge.step.yaml …
contracts/processes/checkout/v1/place-order.process.yaml
contracts/processes/checkout/v1/expectations/inventory.reserve.v1.yaml …
src/app/step-bindings.[ext]          all four providers local today; any may become remote (H-102)
```

### A.2 The definition

```text
process checkout.place-order@v1
├── businessKey     <tenant>:<order-id>        duplicate_start: join
├── trigger         command (checkout REST handler → ProcessControl.start)
├── principal       on-behalf-of the buyer (H-110)
├── defaults        policyProfile: payments-strict@v1 · priority: critical · deadline: process.deadline
├── stage reserve   compensationScope: true
│   └── reserve-stock      uses inventory.reserve@v1
├── stage pay       compensationScope: true
│   ├── fraud-review       gate approval  when rules.isHighRisk  timeout gate.timeout.fraud-review
│   │                      onReject compensate(process) · onTimeout escalate
│   └── charge             uses payment.charge@v2   after [reserve-stock, {fraud-review, outcome: any}]
│                          completion: asynchronous (vendor confirms by webhook or lookup)
├── stage ship
│   └── create-shipment    uses shipping.create@v1  after [charge]   PIVOT
└── outcome         checkout.record-outcome@v1 (H-50) for every terminal outcome
```

`fraud-review` is conditional, so the hard dependency of `charge` on it is declared soft (`outcome: any`), as Orchestration `checkConditionalPredecessors` requires; the rejection path is carried by the gate's `onReject`.

### A.3 Policy matrix slice

| Step | Class | Action | Source |
| --- | --- | --- | --- |
| reserve-stock | `rejected` (out of stock) | `compensate(process)` → outcome `rejected` | platform default |
| reserve-stock | `conflict` | engine `retry`, then `escalate` | platform default |
| charge | `rejected` (card declined) | `compensate(process)`: `inventory.release` | profile |
| charge | `invalid` (vendor validation) | `fail` + alert owner; compensation of the scope runs first | H-31 |
| charge | `transient` with `attemptsExhausted` | engine `retry` within the shared budget, then `pause` | H-40 |
| charge | `transient` reason `disabled` (kill switch) | `pause` | H-104 |
| charge | `unknown` | `resolve` with `payment.find-charge`, same key | platform default |
| create-shipment | `transient` | `retry`, then `escalate`, never compensate | step override (after pivot) [HAR-006.03] |

### A.4 One failure, end to end

```text
charge times out after sending
├── adapter: outcome unknown → operation_ledger row pending_confirmation      (I-43)
├── payment step handler → StepOutcome unknown
├── engine: resolve → dispatch payment.find-charge with the charge key
├── lookup: vendor has the charge → happened → charge recorded succeeded
│   (meanwhile the vendor webhook arrives → M-03 → inbox → lifecycle →
│    ProcessControl.signal(charge key, completed) → ignored: gate already closed, OC-39)
└── create-shipment runs; record-outcome writes checkout.place-order.completed.v1 in checkout's outbox
```

## Appendix B: Edge-Case Register

| ID | Situation | Resolution | Rules |
| --- | --- | --- | --- |
| HE-01 | A provider's adapter retries while the engine also wants to retry | Engine waits for `attemptsExhausted`; one shared budget | H-40, H-41 |
| HE-02 | Engine crashes after the provider committed the effect, before recording the outcome | Redelivery with the same key; `step_results` returns the stored result | H-53, H-81 |
| HE-03 | The outcome step fails repeatedly | Instance stays `completing`; manual item; no terminal event is emitted until it succeeds | H-50 |
| HE-04 | A vendor validation error arrives on a money step | `invalid`, never `rejected`; fail with compensation of the scope, alert the owner | H-31 |
| HE-05 | An integration's kill switch is turned off mid-process | Steps return `transient` reason `disabled`; instances pause; resume when on | H-104 |
| HE-06 | A user's permission is revoked during a multi-day process | Steps declared `reauthorize: true` return `rejected`; the policy applies | H-111 |
| HE-07 | A provider feature is extracted to another package | `step-bindings` switch to the remote step adapter; definition unchanged | H-102 |
| HE-08 | A webhook arrives before the step that waits for it is dispatched | Stored in the engine inbox by step key; applied when the gate opens | H-103, OC-38 |
| HE-09 | Two features both want to start the same process | Only the owner may call `start`; the other emits an event that the process trigger consumes | H-100, H-101 |
| HE-10 | A team wants a quick cross-feature `Workflow<Ctx>` "just for now" | Rejected by the architecture test; no waiver (H-21 is level 2) | H-20, H-21 |
| HE-11 | An internal event is needed by another package | Producer adds an `integration` event (expand); never widens the internal one | H-52 |
| HE-12 | A routing rule needs a provider's live value | Add a step that fetches it; the rule reads the step output | H-24 |
| HE-13 | A process must erase a subject's data while instances are running | Crypto-shred the subject key; running instances reading it fail to `invalid` and escalate | H-113 |
| HE-14 | A realization profile allows something a contract forbids | XC-04 fails; the profile is fixed, not the contract | H-08 |
| HE-15 | Two contracts gain new conflicting rules in separate PRs | XC-01 or the H-01 stop-and-ask; this contract is amended first | H-01 |
| HE-16 | A deprecated step major is still used by a running process version | Retirement blocked; the provider keeps serving both majors | H-74a, O-95 |

## Appendix C: Checklists

### C.1 New vertical feature that provides steps

- [ ] Step contract published in a contract-only PR, with failure classes from H-31, key per H-81, compensation or forward-only, lookup if effectful
- [ ] Step handler at `api/steps/v<n>/`, M-04 chain, no logic beyond mapping
- [ ] `step_results` table; `operation_ledger` if it calls vendors or other packages
- [ ] `context.yml` `steps.provides` with roles; module returns `steps()`
- [ ] Step-conformance tier passes for the real handler on real infrastructure
- [ ] Every process owner's expectations replayed green

### C.2 New process

- [ ] H-20 test says Process; owner feature named; outcome record in its schema
- [ ] Definition at `orchestration/`; routing rules at `domain/rules/`
- [ ] Outcome step and outcome events with visibility
- [ ] Principal declared (on-behalf-of or service principal)
- [ ] Data classes, retention and erasure of state and history declared
- [ ] Parameters with sources; critical path fits; amplification within cap
- [ ] Process tier: validation, routing rows, policy matrix, replay seed, failure injection

### C.3 Changing any contract of the set

- [ ] The change names every rule of other contracts it touches
- [ ] This contract amended in the same PR when a cross-contract rule moves
- [ ] XC-01 to XC-09 green; versions bumped per XIV.1

## Appendix D: Decisions This Contract Made for You

Each is a default chosen to remove a conflict. Confirm or change it before Phase 3.

| ID | Decision | Alternative |
| --- | --- | --- |
| D-01 | Adapters own immediate retries; the engine re-dispatches only after `attemptsExhausted` (H-40) | Engine owns all retries and adapters run single-attempt under steps |
| D-02 | Process outcome events come from an outcome step in the owner feature (H-50) | An engine-owned outbox in its own schema, with an exception to Structure D-01 |
| D-03 | Fragments are contracts, not code (H-73) | Allow `index` to export fragments and widen G-02 |
| D-04 | The engine store gets its own schema and role (H-112) | A separate store outside the package database |
| D-05 | Webhook ingress gets its own chain M-03 (H-61) | Per-route omissions of M-01 layers |
| D-06 | Process definitions live in role 20 `orchestration/`, outside `domain/` (H-22) | Declarative-only definitions kept in `domain/workflows/` |

## Appendix E. Trees and diagrams

The diagrams show who talks to whom and in what order. The trees show where things live. They repeat information that the tables above hold, in a form that is faster to scan.

### E.1 Diagrams

#### Choosing a channel (H-11)

&#91;embedded content: channel decision · 5 questions in order\]

Take the first question that says yes. TELL is the default, so it comes before every form of ASK.

#### The layers (H-10, H-20)

&#91;embedded content: system layers · features, contracts, engine, adapters\]

Features talk to each other only through the contract band. Only adapters talk to vendors.

#### Deadlines (H-42)

&#91;embedded content: deadline nesting · 5 levels\]

Each inner deadline is the smaller of its own value and what the outer one has left (G.3).

#### Completing an instance (H-50)

&#91;embedded content: completing an instance · 3 lanes, 7 steps\]

[HAR-006.04] The engine never writes an outbox. The owner feature saves the outcome and appends the event in one unit of work.

### E.2 Trees

#### Package layout

```text
<package>/
├── .package-meta.yaml
├── integrations.yml                      registry of integrations and processes
├── contracts/
│   ├── openapi/  proto/  graphql/  asyncapi/  problems/
│   ├── steps/<provider>/v<n>/<step>.step.yaml                         NEW  H-70
│   ├── processes/<owner>/v<n>/
│   │   ├── <process>.process.yaml                                     NEW  O-21
│   │   ├── <process>.signals.yaml                                     NEW  O-22
│   │   └── expectations/<provider>.<step>.v<m>.yaml                   NEW  H-72
│   ├── fragments/<platform or provider>/v<n>/<fragment>.fragment.yaml  NEW  H-73
│   └── data/<owner>/v<n>/<dataset>.contract.yaml                      NEW  Integration VII.1
├── database/  messaging/  config/
├── docs/
│   ├── runbooks/<integration-or-process-id>.md                       NEW
│   ├── exit/<integration-id>.md                                       NEW
│   └── processes/<owner>.<process>.coverage.md                        NEW  generated
├── src/
│   ├── cmd/<role>/main.[ext]            roles: api, worker, orchestration-worker, migrate
│   ├── app/
│   │   ├── modules.[ext]  process-roles.[ext]  capability-bindings.[ext]
│   │   ├── bridges/<consumer>__<provider>.bridge.[ext]
│   │   └── step-bindings.[ext]          NEW  H-102
│   ├── api/                             shared ingress plumbing
│   ├── features/<feature>/              one folder per feature
│   ├── infra/
│   │   ├── config/  db/  messaging/  observability/  resilience/
│   │   ├── middleware/                  chains M-01 to M-04
│   │   ├── orchestration/               NEW  engine wiring only, no process logic
│   │   │   ├── orchestration.engine-client.[ext]    implements ProcessControl
│   │   │   ├── orchestration.workers.[ext]
│   │   │   ├── orchestration.triggers.[ext]
│   │   │   ├── orchestration.leases.[ext]
│   │   │   └── fragments/
│   │   └── clients/
│   │       ├── <package>/<package>.remote.adapter.[ext]
│   │       ├── <package>/<package>.remote-steps.adapter.[ext]   NEW  H-102
│   │       └── <vendor>/<vendor>.client.[ext]  <vendor>.limiter.[ext]  NEW
│   └── shared/
│       ├── kernel/
│       │   ├── orchestration/           NEW  types only
│       │   └── capabilities/<capability>/<capability>.contract.[ext]
│       └── errors/  types/  constants/  utils/
├── tests/kernel/capabilities/<capability>/conformance/   MOVED from the kernel
└── deploy/  scripts/
```

#### Process files inside a feature (parts that this contract adds)

```text
src/features/<owner>/
├── api/
│   └── steps/v<n>/<owner>.steps.handler.[ext]    role 02s: handles the step tasks it provides
├── orchestration/
│   └── <owner>.<process>.process.[ext]           role 20: the process definition
├── domain/
│   └── rules/<owner>.<process>.rules.[ext]       role 07: routing decision tables
└── generated/
    └── <owner>.<process>.diagram.md              role 19: rendered from the definition
```

#### Channel decision

```text
Does the work change infrastructure state?
├── yes: RECONCILE
└── no
    Spans features, compensation, deadline, waiting or operator control? (O-01)
    ├── yes: STEP (a Process)
    └── no
        Does the caller need an answer before it may change anything?
        ├── no: TELL
        └── yes
            May the answer be up to max_staleness old?
            ├── yes: SHARE
            └── no
                Do 3 or more features need the same check?
                ├── yes: ASK via kernel capability
                └── no:  ASK via consumer port plus bridge
```

#### Deadline chain

```text
process.deadline
└── step.deadline.<step>        smaller of declared value and process remainder
    └── task.deadline           carried to the step handler (M-04 step 3)
        └── service operation   inherits the task deadline
            └── adapter call    timeout within the task time left (R-02, I-04)
                └── attempt n   starts only if time left exceeds the dependency p50
```

#### Completing an instance

```text
engine.complete(instance, outcome)
├── 1. state = completing(outcome)          recorded in history, not yet terminal
├── 2. dispatch <owner>.record-outcome
│       └── owner step handler
│           └── owner service: one unit of work
│               ├── save process_outcome
│               └── append outbox event <owner>.<process>.<outcome>.v<n>
├── 3. on success
│       ├── state = outcome (terminal)
│       ├── release all holds
│       ├── notify parent
│       └── schedule retention
└── 4. on failure
        ├── retry by policy (transient, lost)
        └── then open a manual item; state stays completing
```

#### Binding a step to a provider

```text
process definition uses inventory.reserve@v1
└── src/app/step-bindings resolves inventory.reserve@v1 to
    ├── local
    │   └── features/inventory/api/steps/v1/inventory.steps.handler
    └── remote(<package>)
        └── src/infra/clients/<package>/<package>.remote-steps.adapter
            └── <package> serves contracts/steps/inventory/v1 (Class 2 integration)
```

#### A step that finishes later (H-103)

```text
step with completion: asynchronous
├── dispatch: engine, handler, service, adapter, vendor; the vendor returns an external reference
├── the engine opens a condition gate on the step key (timeout step.deadline)
└── the gate closes on the first of
    ├── callback: webhook, M-03, webhook_inbox, service fetch, ProcessControl.signal
    └── polling: step lookup at polling.interval.<step>
        the later result is ignored
```

