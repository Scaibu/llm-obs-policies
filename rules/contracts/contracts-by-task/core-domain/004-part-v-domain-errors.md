## Part V — Domain errors

The domain names what went wrong. The API decides how it looks on the wire. The two meet in exactly one place, `schema.toApi` (03), through one total mapping.

ERROR FLOW: each failure read left to right, from where it starts to its domain member to the wire response.

| Where it starts | Failure starts as | Domain member | Wire response |
| --- | --- | --- | --- |
| Schema (03), before the domain runs | a value object rejects the input | none | 400 VALIDATION\_FAILED |
| Port outcome, mapped in the service (DM-55) | not\_found on load | NotFound | 404 NOT\_FOUND |
| Port outcome | conflict, cause is the version | VersionConflict | 412 PRECONDITION\_FAILED (API Part 0.3) |
| Port outcome | conflict, cause is a unique key | Duplicate | 409 DUPLICATE\_RESOURCE |
| Port outcome | unavailable | DependencyUnavailable | 503 DEPENDENCY\_UNAVAILABLE |
| Port outcome | rejected | the member the port declares | that member's response |
| Port outcome | throttled | DependencyUnavailable | 503 DEPENDENCY\_UNAVAILABLE with Retry-After |
| Port outcome | unknown | none; the operation is recorded | 202 with the operation (API Part IV) |
| Port outcome | credential | DependencyUnavailable | 503 DEPENDENCY\_UNAVAILABLE; owner paged |
| Port outcome | invalid | none (our bug) or the member the port declares (caller's value) | 500 INTERNAL\_ERROR or 422 RULE\_VIOLATED |
| Port outcome | internal | none | 500 INTERNAL\_ERROR |
| Domain decision, returned as Result | authority hides the resource | Hidden, shown as NotFound | 404 NOT\_FOUND |
| Domain decision | authority denies the action | Forbidden | 403 FORBIDDEN [DOM-004.01] |
| Domain decision | the machine has no move for the pair | InvalidTransition | 409 STATE\_CONFLICT |
| Domain decision | the rule table denies | RuleViolated | 422 RULE\_VIOLATED |
| Domain decision | a declared limit is reached | LimitReached | 422 PLAN\_LIMIT\_REACHED |
| Bug, never a domain error | the invariant check fails after apply | none (InvariantViolation, internal) | 500 INTERNAL\_ERROR with full capture [DOM-004.02] |

Mapping owners: a port outcome becomes a domain member in the service (DM-55). A domain member becomes a wire response in schema.toApi (DM-51).

| ID | Rule |
| --- | --- |
| DM-50 | Each feature MUST declare its `DomainError` union in `contracts/<feature>.types` (04). Each member carries a stable code that matches `problem-types.yaml`, and facts (ids, rule id, limit name). It carries no human-readable message; text is built at the edge. |
| DM-51 | Each member MUST map to exactly one problem type, in `schema.toApi` (03). The mapping is total: an exhaustive match checked by static analysis, or a test that fails on any unmapped member. |
| DM-52 | The domain MUST NOT choose an HTTP status or import anything HTTP. |
| DM-53 | `Hidden` MUST collapse to `NotFound` before leaving the service, so no response reveals that a resource exists in another tenant or scope. |
| DM-54 | A failed invariant check is not a `DomainError`. It raises InvariantViolation, an internal defect type that is never a union member. The UnitOfWork rolls back, the process captures full context (Observability v4.0), and the request gets 500. |
| DM-55 | `PortError` maps to a domain member only in the service, using the table above. Pure domain code never sees `PortError`. The adapter MUST set the cause that separates a version conflict from a unique-key conflict. |
| DM-56 | A command returns the first failing check in DM-40 order and stops. Collecting several field errors is the schema's job, at 400, before the domain runs. |
| DM-57 | An error code never changes meaning once released. A changed meaning is a new code plus deprecation of the old one (API Part VI). |
| DM-58 | Only `DependencyUnavailable` is retryable as sent. `VersionConflict` is retryable only after re-reading (DM-46). Every other member is final for that request. Retryability belongs to the member, never to the PortError flag (DM-59). This is what the client is told; which layer re-tries a dependency before that is Harmonization H-40. |
| DM-59 | A PortError flag that says retryable is input only. The service reads the error kind, then picks the DomainError member. Retry behaviour follows the member (DM-58), never the flag, so one adapter cannot change what the client is told. |

## Part VI — State machines and lifecycles

Most logic bugs in provisioning systems are lifecycle bugs: a command accepted in a state where it makes no sense, or a resource stuck in an in-between state forever. A machine written as data, and tested cell by cell, removes both.

MACHINE: an entity's lifecycle. Illustration only; the states, commands and events are examples.

| State | Kind |
| --- | --- |
| requested | initial |
| provisioning | waits on external work; timeout declared (DM-67) |
| ready | normal |
| failed | normal; can be retried or deleted |
| deleted | terminal (DM-63) |

| From | Command | To | Guard | Event |
| --- | --- | --- | --- | --- |
| requested | Approve | provisioning | approval rule allows | ProvisioningStarted |
| requested | Delete | deleted | none | RequestWithdrawn |
| provisioning | Complete | ready | none | ClusterReady |
| provisioning | Fail | failed | none | ProvisioningFailed |
| ready | Delete | deleted | deletion rule allows | ClusterDeleted |
| failed | Retry | provisioning | retry rule allows | ProvisioningStarted |
| failed | Delete | deleted | none | ClusterDeleted |

Every other (state, command) pair gives InvalidTransition (DM-62).

The same machine as a full matrix. The machine test (`<feature>.machine.test`) walks every cell, including every ✗.

STATE × COMMAND: every cell is decided; ✗ means InvalidTransition.

| State | Approve | Complete | Fail | Retry | Delete |
| --- | --- | --- | --- | --- | --- |
| requested | ► provisioning | ✗ | ✗ | ✗ | ► deleted |
| provisioning | ✗ | ► ready | ► failed | ✗ | ✗ |
| ready | ✗ | ✗ | ✗ | ✗ | ► deleted |
| failed | ✗ | ✗ | ✗ | ► provisioning | ► deleted |
| deleted | ✗ | ✗ | ✗ | ✗ | ✗ |

| ID | Rule |
| --- | --- |
| DM-60 | Every entity with three or more lifecycle states MUST have a machine file (08), as the Structure Contract already requires. |
| DM-61 | The machine is data: states, commands, a transition table with guards, and the events of each transition. A check on the state outside the machine file is a defect. |
| DM-62 | The machine MUST be total: every (state, command) pair is either a transition or an explicit `InvalidTransition`. |
| DM-63 | Terminal states MUST be declared. No transition leaves a terminal state. |
| DM-64 | Every state MUST be reachable from the initial state, and every non-terminal state MUST be able to reach a terminal state. A graph test proves both. |
| DM-65 | Guards are pure and read only the aggregate, the command, the rule outcome and the time passed in. |
| DM-66 | Every transition MUST emit exactly the events declared on it, no more and no fewer. |
| DM-67 | Every state that waits on external work MUST declare a timeout parameter (A.1) and a timeout transition. The timer is a scheduler lifecycle in `infrastructure/lifecycle/` that sends a command; the domain never waits (G-11). |
| DM-68 | States are stored as stable names. Renaming a state is a data migration plus a new event schema version. |
| DM-69 | Each command declares whether repeating it in the state it leads to is a no-op success (DM-45) or an `InvalidTransition`. There is no implicit default. |

## Part VII — Events, time, ids, money and determinism

```text
EVENT PATH   from decision to every consumer
│
├── domain    builds the payload from old and new state               pure, DM-71
├── service   outbox.append(envelope) in the same UnitOfWork          Structure G-09
├── relay     publishes after commit, at least once                   Structure D-03
├── consumer  drops a duplicate eventId through the inbox             Structure D-04
├── consumer  ignores or parks an aggregateVersion it has passed      DM-72
└── consumer  applies the change as its own command, own transaction  DM-22
```

| ID | Rule |
| --- | --- |
| DM-70 | Events are facts in the past tense, named `<entity>.<verb_past>` as in the Structure Contract's AsyncAPI layout. Commands are imperative. An event is never a request for someone to act. |
| DM-71 | An event payload carries only the facts consumers need: ids, changed values and the new `aggregateVersion`, inside the kernel `EventEnvelope`. No secrets. Personal data only where the event's schema declares it. |
| DM-72 | An event MUST be emitted if and only if state changed (DM-45). Per aggregate, events are ordered by `aggregateVersion`. Consumers MUST handle duplicates and out-of-order delivery, and the events-handler test proves it (Structure). |
| DM-73 | Money MUST be an integer count of minor units plus an ISO 4217 code (DC-32, I-140). Arithmetic only between equal currencies. Each operation that divides declares its rounding rule. No floating point. |
| DM-74 | Integers that can exceed the safe range of JSON numbers travel as strings on the wire (I-142). The schema (03) converts them; the domain uses integer types. |
| DM-75 | The domain works in UTC instants and typed durations only. Calendar logic, such as local business hours, needs an explicit time-zone value. No implicit local time. |
| DM-76 | Ids are typed and opaque, come only from `IdGenerator`, are never derived from user input, and are never reused. |
| DM-77 | Replaying a command with the same state, time and ids MUST produce identical events, byte for byte. A property test proves it (DM-05). |
| DM-78 | Domain decisions MUST NOT use floating point unless the rule declares a tolerance. Use integer units such as bytes or millicores. |
| DM-79 | Quantities carry their unit in the type, for example `Bytes` or `MilliCPU`. Adding bytes to millicores is rejected before the code runs, by a static check or by the value constructor. |
| DM-80 | Ids for a request are allocated once, at first receipt, and stored in the idempotency record. They are never derived from the Idempotency-Key and never regenerated on retry. |
| DM-81 | An event id is derived from the aggregate id and the aggregate version it describes, so a replayed command can never emit a second event with a new id. One version, one event id per event type. |
| DM-82 | A consumer applies an event only if its aggregateVersion is exactly one past the last applied. At or below: ignore and count. Further ahead: park it, and dead-letter it after core.events.gap.max\_wait (A.1). Never apply out of order. |
| DM-83 | A limit shared by many aggregates (plan quota, for example) MUST be held by one counter aggregate. Inside one feature the counter changes in the same unit as the resource (DM-22). Across features each command reserves one unit there first, in its own unit. A failed later step releases it through a compensation. Checking the count and creating in the same step without a reservation is forbidden. |

## Part VIII — Shared kernel

[DOM-004.03] The kernel is the one thing every feature imports, so every change to it is a change to every feature. It stays small by holding contracts only, never business meaning.

```text
KERNEL CONTENTS   src/shared/kernel, as listed by the Structure Contract

    FILE                                      CONTRACT IT DEFINES
    ──────────────────────────────────────    ────────────────────────────────────────────
│
├── result · port-error                       Result<T, E> · PortError { kind, cause, retryable }
├── envelope · event-envelope                 response envelope · EventEnvelope fields
├── unit-of-work · outbox-writer              transaction scope · outbox append
├── repository                                get · find · save(expectedVersion) · remove
├── rule-table · state-machine · workflow     decision table · transitions · steps
├── lifecycle · module                        start · stop · ready · module surface
├── principal · clock · id-generator          who acts · current time · new ids
├── capabilities/<capability>                 interface only, one provider (X-02)
└── events/generated                          payload types from AsyncAPI, never edited
```

```text
BELONGS IN THE KERNEL?   answer in order; the first "no" decides
│
├── 1  is it free of business words?    no  → it belongs to a feature
├── 2  is it free of IO and state?      no  → it belongs to src/infra
├── 3  is it a contract, not a helper?  no  → src/shared/utils, if generic
├── 4  do all features need its shape?  no  → publish it as a contract instead
└── 5  did a Structure edit list it?    no  → propose the edit first (KR-01)
```

| ID | Rule |
| --- | --- |
| KR-01 | The kernel MUST hold only what the Structure Contract lists. Adding a file needs a Structure edit first. |
| KR-02 | No business words in the kernel: no tenant plan, cluster, quota or any other term from a feature glossary. |
| KR-03 | Kernel files import only other kernel files and the language's standard library. |
| KR-04 | The kernel holds no state, does no IO and has no globals. |
| KR-05 | A kernel change needs the kernel owners in CODEOWNERS (Structure) and a decision record. A breaking change raises the contract version. |
| KR-06 | A type two features share is not kernel. It is a published contract (OpenAPI, AsyncAPI) or a capability contract (X-02). |
| KR-07 | Capability contracts are interfaces only, with exactly one provider per process role (X-02). |
| KR-08 | Kernel types are generic over the domain, for example `Result<T, E>` and `Repository<T, ID, Q>`. |
| KR-09 | `src/shared/utils/` holds only generic pure functions with no domain meaning (Structure). |
| KR-10 | The kernel has its own tests: laws of `Result`, priority and deny override of `RuleTable`, totality helpers of `StateMachine`. |

## Part IX — Verification of business logic

Every claim in this contract has a test that fails when the claim breaks. Test files are the ones the Structure Contract already lists; this part adds none. Thresholds such as the mutation score belong to the Testing Contract and appear here only as parameters (A.1).

PROOF MAP: every kind of claim, the test that proves it, and the file it lives in.

| Area | Claim | Proof | Test file (Structure) |
| --- | --- | --- | --- |
| Pure core | rule rows decide right | one example per row; deny override | `<feature>.rules.test` |
| Pure core | machine is total | every state × command cell | `<feature>.machine.test` |
| Pure core | no dead or orphan state | reachability over the graph | `<feature>.machine.test` |
| Pure core | invariants always hold | random command sequences, checked after every step (stateful property) | `<feature>.machine.test` |
| Pure core | same input, same output | replay with fixed time and ids | `<feature>.machine.test` |
| Pure core | a process recovers | failure at each step; compensation | `<feature>.workflow.test` |
| Edges of the core | bad input never enters | generated and fuzzed raw input | `<feature>.schema.test` [DOM-004.04] |
| Edges of the core | every error has a wire form | mapping covers the whole union | `<feature>.schema.test` |
| Edges of the core | events are safe to repeat | duplicate and out-of-order delivery | `<feature>.events-handler.test` |
| Ports and storage | every adapter behaves alike | one suite run on each adapter | `<feature>.repository.conformance.test` |
| Ports and storage | storage enforces the truth | real database: RLS, unique, version | `<feature>.integration.test` |
| The tests themselves | structure is respected | imports (II.1); banned calls in domain | `<feature>.architecture.test` |
| The tests themselves | tests catch wrong code | mutation testing on 04, 07, 08, 09 | Testing Contract gate |

| ID | Rule |
| --- | --- |
| DM-90 | Every rule-table row MUST have at least one example test, and the deny-override law MUST have a property test. |
| DM-91 | Every cell of every state × command matrix MUST be tested, including every ✗. |
| DM-92 | Every aggregate MUST have a stateful property test: random valid and invalid command sequences against the real adapter and database (tier 3, Testing TS-02, Security LV-20), with `checkInvariants` after every step and the result compared to a simple model. |
| DM-93 | Every workflow MUST be tested with a failure injected at each step, and each compensation MUST be proven to run. |
| DM-94 | Every invariant in Part XI MUST name the test that proves it. An invariant without a test is a wish. |
| DM-95 | Mutation testing runs on file roles 04, 07, 08 and 09. The minimum score is `test.mutation.min_score` (Testing TS-41). A surviving mutant in a decision is a missing test, not noise. |
| DM-96 | The determinism replay of DM-77 MUST run for every command. |
| DM-97 | A pure-core test MUST NOT touch a real database, network, clock or random source. If it needs one, the code under test is not pure (DM-01). |

