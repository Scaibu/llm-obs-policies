## Part XI — Invariants

[DOM-006.01] Eighty facts that must hold at every moment, in eleven groups. Each one names what holds it in place and the test that proves it (DM-94). An invariant that breaks in production is a bug, never a user error (DM-54).yes I&#32;

> [DOM-006.06] **Binding correction.** The trailing words `yes I` in the paragraph above are stray text and carry no rule.


**Group A · Aggregate state**

| ID | Invariant | Held by | Proof |
| --- | --- | --- | --- |
| DM-INV-01 | every aggregate has one tenantId that never changes | types (no setter) · database RLS | `<feature>.machine.test` property, `<feature>.integration.test` |
| DM-INV-02 | version rises by exactly one per successful change | repository compare-and-set | `<feature>.repository.conformance.test` |
| DM-INV-03 | version changes if and only if an event is emitted | service · DM-45 · DM-72 | `<feature>.machine.test` property |
| DM-INV-04 | state is always a declared machine state | type · database check | `<feature>.machine.test` |
| DM-INV-05 | no transition leaves a terminal state | machine table | `<feature>.machine.test` |
| DM-INV-06 | an inner collection never exceeds its maximum | root method · checkInvariants | `<feature>.machine.test` property |
| DM-INV-07 | money is integer minor units with a currency code | Money value object | `<feature>.schema.test`, `<feature>.rules.test` |
| DM-INV-08 | checkInvariants passes after every root method | root method (DM-26) | `<feature>.machine.test` property |

**Group B · Transactions and events**

| ID | Invariant | Held by | Proof |
| --- | --- | --- | --- |
| DM-INV-09 | one transaction changes only the aggregates its scenario names | UnitOfWork save list against the scenario (DM-22) | `<feature>.integration.test` |
| DM-INV-10 | a committed change has its events in the same commit | UnitOfWork + outbox (G-09) | `<feature>.integration.test`, crash injected |
| DM-INV-11 | events of one aggregate have rising aggregateVersion | outbox append | `<feature>.events-handler.test` |
| DM-INV-12 | a consumer processes each eventId at most once | inbox unique key (D-04) | `<feature>.events-handler.test` |
| DM-INV-13 | a query never writes | read-only transaction | `<feature>.integration.test` |
| DM-INV-14 | no remote call happens inside a transaction | import rules · UnitOfWork guard | `<feature>.architecture.test` |
| DM-INV-15 | a failed command leaves no change and no event | UnitOfWork rollback | `<feature>.integration.test` |

**Group C · Errors and responses**

| ID | Invariant | Held by | Proof |
| --- | --- | --- | --- |
| DM-INV-16 | every DomainError member maps to one problem type | schema.toApi (DM-51) | `<feature>.schema.test` |
| DM-INV-17 | the same broken request on the same stored state gets the same error | fixed check order (DM-40) | `<feature>.machine.test`, API tests |
| DM-INV-18 | no response reveals another tenant's resource | Hidden → NotFound (DM-53) | `<feature>.integration.test` |
| DM-INV-19 | an invariant failure is never answered with 4xx | DM-54 | `<feature>.machine.test`, mutation run |
| DM-INV-20 | an error code never changes meaning | problem-types.yaml compatibility check | contract check |
| DM-INV-21 | only DependencyUnavailable is retryable as sent | DM-58 | `<feature>.schema.test` |

**Group D · Purity and determinism**

| ID | Invariant | Held by | Proof |
| --- | --- | --- | --- |
| DM-INV-22 | domain files call no IO, clock, random or environment | import rules · banned-call list | `<feature>.architecture.test` |
| DM-INV-23 | same state, command, time and ids give the same result | pure core (DM-05) | `<feature>.machine.test` replay |
| DM-INV-24 | time is read once per command | service step 0 (DM-48) | `<feature>.machine.test`, clock read count |
| DM-INV-25 | ids are never taken from input and never reused | IdGenerator (DM-76) | `<feature>.repository.conformance.test` |
| DM-INV-26 | decisions use no floating point | banned types in 04, 07, 08 | `<feature>.architecture.test` |
| DM-INV-27 | the kernel holds no business word | glossary word list (KR-02) | `<feature>.architecture.test` |

**Group E · Lifecycle and process**

| ID | Invariant | Held by | Proof |
| --- | --- | --- | --- |
| DM-INV-28 | every non-terminal state can reach a terminal state | machine table (DM-64) | `<feature>.machine.test` graph |
| DM-INV-29 | every waiting state has a timeout transition | machine table (DM-67) | `<feature>.machine.test` |
| DM-INV-30 | every saga step is idempotent and has a compensation | workflow definition | `<feature>.workflow.test` |
| DM-INV-31 | a saga is never half done without a stored step | workflow step store | `<feature>.workflow.test`, crash injected |
| DM-INV-32 | a consumer applies an event as its own command | DM-22 | `<feature>.events-handler.test` |
| DM-INV-33 | a declared limit is never exceeded, even at once | counter aggregate with reservations (DM-83) | `<feature>.integration.test` |
| DM-INV-34 | authority is checked on every command and saga step | service step 2 · workflow step | `<feature>.workflow.test` |

**Group F · Command boundary**

| ID | Invariant | Held by | Proof |
| --- | --- | --- | --- |
| DM-INV-35 | a command's ids are the same on every retry | stored in the idempotency record (DM-80) | `<feature>.integration.test` |
| DM-INV-36 | an event id depends only on aggregate id, version and index | derivation rule (DM-81) | `<feature>.machine.test` replay |
| DM-INV-37 | every command reads its aggregate from the primary | repository port contract (DM-35) | `<feature>.repository.conformance.test` |
| DM-INV-38 | every reservation is confirmed or released, never leaked | timeout transition on the counter (DM-83) | `<feature>.workflow.test` |
| DM-INV-39 | the root method never chooses the state | machine returns the state (DM-36) | `<feature>.machine.test` |
| DM-INV-40 | every actor, system actors included, has a declared principal | Principal on every command (DM-38) | `<feature>.architecture.test` |

**Group G · Atomic unit**

| ID | Invariant | Held by | Proof |
| --- | --- | --- | --- |
| DM-INV-41 | a unit commits entirely or not at all | one transaction around every save and every outbox row (DM-102) | `<feature>.integration.test`, failure at every write |
| DM-INV-42 | every aggregate a unit changes is named in its scenario | save list compared with the scenario (DM-100) | `<feature>.architecture.test` |
| DM-INV-43 | aggregates in a unit are locked in one fixed order | type name, then id, ascending (DM-101) | `<feature>.integration.test`, two units crossing |
| DM-INV-44 | a failed invariant on any aggregate leaves all of them unchanged | rollback of the whole unit (DM-102) | `<feature>.integration.test` |
| DM-INV-45 | a unit never spans two features' stores | one feature schema per unit (Structure, X-09) | `<feature>.architecture.test` |
| DM-INV-46 | a unit never exceeds its declared maximum of aggregates | core.unit.max\_aggregates (DM-105) | `<feature>.integration.test` |
| DM-INV-47 | the idempotency record and the effect commit together | same unit (DM-80) | `<feature>.integration.test`, crash injected |
| DM-INV-48 | the audit record commits with the change it describes | same unit (DM-102) | `<feature>.integration.test` |

**Group H · Undo and sagas**

| ID | Invariant | Held by | Proof |
| --- | --- | --- | --- |
| DM-INV-49 | every step outside a unit has an undo recorded before it runs | workflow store (DM-103) | `<feature>.workflow.test` |
| DM-INV-50 | undo steps run in reverse order of completion | workflow runner (DM-103) | `<feature>.workflow.test` |
| DM-INV-51 | running an undo twice equals running it once | step definition (DM-103) | `<feature>.workflow.test`, double run |
| DM-INV-52 | a process ends Done, Undone, or RollbackFailed with its remaining undo list | machine table (DM-104) | `<feature>.machine.test` graph |
| DM-INV-53 | RollbackFailed refuses every command except retry-undo and manual resolve | machine table (DM-104) | `<feature>.machine.test` |
| DM-INV-54 | an unknown outcome is never retried as a new effect | pending\_confirmation and deterministic key (I-43) | `<feature>.workflow.test`, reply lost |
| DM-INV-55 | a process resumes from its stored step after a crash | workflow step store | `<feature>.workflow.test`, crash injected |
| DM-INV-56 | a cancel is a command the machine decides, never a flag | machine table (DM-36) | `<feature>.machine.test` |

**Group I · Sync and consistency**

| ID | Invariant | Held by | Proof |
| --- | --- | --- | --- |
| DM-INV-57 | every accepted change reaches every store that holds a copy | outbox and relay (DM-106) | `<feature>.integration.test`, all stores compared |
| DM-INV-58 | each store records the aggregate version it has applied | applied-version field (DM-106) | `<feature>.integration.test` |
| DM-INV-59 | when two stores differ, the primary wins | reconciliation direction (DM-106) | `<feature>.integration.test`, reconciliation |
| DM-INV-60 | a replica or read model never feeds a command decision | primary read (DM-35) | `<feature>.repository.conformance.test` |
| DM-INV-61 | events of one aggregate reach a consumer in version order or are parked | DM-82 | `<feature>.events-handler.test` |
| DM-INV-62 | a lagging store raises an alert before users see a fault | core.sync.max\_lag (A.1) | observability check |
| DM-INV-63 | a store rebuilt from event history equals the store kept live | replay (DM-INV-23) | `<feature>.events-handler.test`, replay |
| DM-INV-64 | an unknown field is kept when an event is forwarded | tolerant reader (DM-107) | `<feature>.events-handler.test` |

**Group J · Release and revert**

| ID | Invariant | Held by | Proof |
| --- | --- | --- | --- |
| DM-INV-65 | only the latest release serves traffic once a rollout is complete | release gate (DM-108) | release gate |
| DM-INV-66 | the previous release runs correctly on data the current release wrote | additive change only (DM-108) | `<feature>.integration.test`, previous release on new data |
| DM-INV-67 | a migration step is additive and safe to run twice | expand step rule (DM-108) | `<feature>.integration.test` |
| DM-INV-68 | a destructive step runs only after the release that stops using the data is live and the revert window has closed | contract step rule (DM-108) | release gate |
| DM-INV-69 | aggregate version, event schema version, API version and release version are four distinct fields | DM-109 | `<feature>.schema.test` |
| DM-INV-70 | an event written by any release inside the support window is readable by the current release | event schema support window (A.1) | `<feature>.events-handler.test`, archived events |
| DM-INV-71 | a revert changes no data | code-only revert (DM-108) | revert drill |
| DM-INV-72 | every release is tagged in source control and can be rebuilt from its tag | release record (DM-108) | release gate |

**Group K · Tenancy, security and operations**

| ID | Invariant | Held by | Proof |
| --- | --- | --- | --- |
| DM-INV-73 | no unit changes aggregates of two tenants | tenant check inside the unit | `<feature>.integration.test` |
| DM-INV-74 | one tenant's load never starves another tenant | core.tenant.max\_inflight (A.1) | `<feature>.integration.test` |
| DM-INV-75 | no secret value appears in a log, error, event or trace | banned-field list at the boundary | `<feature>.architecture.test` |
| DM-INV-76 | every command's trace id reaches every event it emits | envelope field | `<feature>.integration.test` |
| DM-INV-77 | every invariant class that can fail has an alert | DM-54 | observability check |
| DM-INV-78 | a terminal tenant accepts no new command | machine table (Part VI) | `<feature>.machine.test` |
| DM-INV-79 | a scheduled job runs under a lease, so two workers never run it twice | lifecycle lease (Structure) | `<feature>.workflow.test` |
| DM-INV-80 | every background job is idempotent | step definition (DM-103) | `<feature>.workflow.test`, double run |

## Part XII — Enforcement matrix

A rule nobody checks is a suggestion. Each row says which check catches a broken rule and when. Where no machine check is reliable, the row says so and names the review that covers it. Existing violations go in the Structure Contract's ratchet file (`violations.todo.yml`, XII.2), which may only shrink.

| Rules | Check | Kind | When | On failure |
| --- | --- | --- | --- | --- |
| DM-10, DM-11, DM-12, II.1 | `<feature>.architecture.test` plus the import-boundary lint config (Structure XII) | static | every build | build fails |
| DM-01, DM-48, DM-75, DM-78, KR-02 to KR-04 | banned-call and banned-type list for file roles 04, 07, 08, 09 and the kernel | static | every build | build fails |
| DM-02, DM-03, DM-20, DM-29, DM-79 | type design reviewed once; `<feature>.schema.test` with generated input | static and test | every build | build fails |
| DM-08, DM-50, DM-51, DM-57 | mapping totality test; `problem-types.yaml` compatibility check | test and contract check | every build | build fails |
| DM-13 | AST lint rule, no review needed, for the pattern: "business branch in the service" | static | every change to `service/` | change is not merged |
| DM-22, DM-39, DM-41, DM-42, DM-43 | UnitOfWork guard: counts aggregates saved and refuses remote ports while open; `<feature>.integration.test` | runtime and test | build and production | build fails; in production the transaction is refused and captured |
| DM-24, DM-35, DM-37, DM-45, DM-72 | `<feature>.repository.conformance.test`; machine property tests | test | every build | build fails |
| DM-40, DM-56 | API precedence tests; machine tests that break several rules at once | test | every build | build fails |
| DM-60 to DM-69 | state × command matrix test; reachability test | test | every build | build fails |
| DM-70 to DM-74, DM-81 | AsyncAPI contract checks; `<feature>.schema.test` | contract check and test | every build | build fails |
| DM-90 to DM-97 | Testing Contract gates, including `core.mutation.min_score` | test | every build | build fails |
| DM-49 | presence check for the spec comment on public service methods; content by review | static and review | every build | build fails if missing |
| DM-53 | cross-tenant tests in `<feature>.integration.test` | test | every build | build fails |
| DM-54, DM-26 | invariant failure captured with full context (Observability v4.0) | runtime | production | 500, alert per invariant class |
| KR-01, KR-05 | CODEOWNERS on the kernel path; decision record required | merge gate | every kernel change | change is not merged [DOM-006.02] |
| Part I-C | decision record for every one-way door | review | before code for one-way doors | change is not merged |
| DM-34, DM-37 | API test that a change without If-Match is rejected; root version-check test | test | every build | build fails |
| DM-35, DM-36, DM-38, DM-39 | repository conformance test (reads the primary); machine test (returns the state); architecture test (a principal on every command); deadline test | test | every build | build fails |
| DM-59 | schema test that the same PortError gives the same member whatever its retry flag says | test | every build | build fails |
| DM-80 to DM-83 | integration test with crash injection; replay test of event ids; consumer test with duplicate, old and gapped events; reservation timeout test | test | every build | build fails |
| DM-22, DM-100 to DM-102, DM-105 | integration test with a failure injected at every write of every scenario; architecture test comparing the save list with the scenario; two-unit crossing test for the lock order | test | every build | build fails |
| DM-103, DM-104 | workflow test that fails each step in turn, runs each undo twice, and kills the process mid-undo | test | every build | build fails |
| DM-106, DM-107 | sync test that compares every store with the primary after each scenario; event handler test with unknown fields | test | every build | build fails |
| DM-108, DM-109 | release gate: previous release run against data written by the current release; revert drill; schema test that the four versions are separate fields. Testing Contract TS-43 | release gate | every release | release is blocked |
| DM-110 | every rule row, state, field, event, parameter, edge case and invariant names its requirement or incident; one that cannot is removed | review | every change | change is not merged |

## Part XIII — Strictness audit

This part records what the strictness pass closed, how the rules lock together, what stops a release, and what only the owner can decide. Fifteen items below are the ones closed in this pass; they are not a claim that no other contradiction exists.

### XIII.1 Contradictions closed

| Item | The contradiction | The rule now |
| --- | --- | --- |
| DM-12 vs workflows | The import rule forbade every domain file from importing infrastructure, but workflows (09) must call ports. | Workflows may import port interface files (10) only, never adapters. [DOM-006.03] |
| DM-13 review-only | The no-business-branch rule was a review item, so it could be broken silently. | An AST lint rule: no conditional in a service file reads a field of an aggregate, entity or value object. |
| DM-26 and DM-54 | A failed invariant was both a bug (500) and, by implication, a domain error. | InvariantViolation is an internal defect type, never a DomainError member. [DOM-006.04] |
| DM-27 ids | Ids were reused on retry but the source of reuse was unstated. | Ids are stored in the idempotency record, never derived from the key (DM-80). [DOM-006.05] |
| DM-42 vs API order | Fetching remote facts before the transaction let an unauthorised caller trigger a remote call and changed which error wins. | Two command shapes: read-only checks 1 to 4 first, fetch, then one transaction. |
| DM-48 time | One read per command left a retry using stale time. | A retry after a version conflict reads time again. |
| DM-58 retry | A PortError retry flag could override the member's retry class. | The flag is input only (DM-59); the member decides. |
| DM-95 parameter | The mutation score was credited to a source that does not name it. | Marked OWNER SETS in A.1. |
| Version rule Q1 | The spec said version always rises, but DM-45 says it moves only when state changes. | Q1 now reads: old plus one if state changed, else unchanged. |
| DM-EC-12 vs EC-13 | A purged id and a terminal-state id were both described as not found. | After purge 404; before purge the terminal state answers 409. |
| DM-EC-18 consumers | Events were 'parked or ignored' with no rule for the gap. | At or below: ignore. One past: apply. Ahead: park, then dead-letter after the wait limit (DM-82). |
| DM-EC-32 and INV-33 | 'One aggregate owns the counter' cannot hold a limit shared across aggregates. | A reservation counter, one unit per command (DM-83). |
| DM-INV-17 'always' | Same error 'always' ignores that stored state may differ. | Same request on the same stored state gives the same error. |
| Counts | Case and invariant totals no longer matched the groups. | Seventy cases in twelve groups; eighty invariants in eleven. |
| DM-22 as first written | One aggregate per transaction cannot give all-or-nothing for a business rule that needs several aggregates. | A declared atomic unit with fixed lock order, a size limit and undo for outside steps (DM-100 to DM-105). |

### XIII.2 Rule interlock

```text
RULE INTERLOCK   a rule needs every rule under it; change one, re-check all of them
│
├── DM-05  same input, same output
│   ├── DM-01  pure domain
│   ├── DM-48  time read once; read again on a retry
│   ├── DM-80  ids stored with the idempotency record
│   └── DM-81  event ids derived from system facts
│
├── DM-22  one atomic unit, all or nothing
│   ├── DM-72  other stores follow through events
│   ├── DM-82  consumers apply in version order
│   └── DM-83  limits through reservations
│
├── DM-24  version compare-and-set
│   ├── DM-34  client version required
│   ├── DM-35  commands read the primary
│   └── DM-37  the pre-check is a root method
│
├── DM-40  fixed check order
│   ├── DM-42  remote facts only after checks 1 to 4
│   ├── DM-56  the first failing check wins
│   └── API precedence 12 to 16
│
├── DM-54  an invariant failure is a bug
│   ├── DM-26  checked at the end of every root method
│   └── DM-INV-19  never answered with a 4xx
│
└── DM-13  no business branch in the service
    ├── DM-37  version check is a root method
    ├── DM-36  machine picks the state, root applies it
    └── DM-31  entities guard invariants, not policy
```

### XIII.3 Stop-ship list

Any one of these blocks a release. None can be waived by a reviewer.

- A domain file imports IO, clock, random or environment.
- A unit changes an aggregate its scenario does not name, or commits only in part (DM-22).
- A remote call happens inside a transaction.
- A DomainError member has no wire mapping (DM-51).
- A state and command pair has no decision in the machine matrix.
- An invariant has no test that can fail.
- A number appears in a rule with no declared parameter and source.
- A business word appears in the kernel.
- A change command has no client expected-version rule (DM-34).
- A command reads a replica (DM-35).
- An aggregate has no tenantId.

### XIII.4 Decisions only the owner can make

- DM-31 (Part 0.3).
- Previous release against data the current release wrote (DM-108) is Testing Contract TS-43; it proves DM-INV-66.
- DM-34, DM-35 and DM-83 (added by this pass).
- core.events.gap.max\_wait: the value, and the broker behaviour it rests on.
- core.mutation.min\_score: the value, until the Testing Contract names one.

