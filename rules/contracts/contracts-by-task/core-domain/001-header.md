# Core Domain Contract v1.0

Dec 5, 2026 · @Chief

## Header, scope and precedence

**Status:** Draft v1.0 · **Owner:** Chief, systems architect · **Applies to:** every feature under `src/features/<feature>/` and the shared kernel under `src/shared/kernel/`.

This contract governs business logic: what a valid state is, how a command changes it, which errors it can produce, and how each rule is proven. It works **inside** the closed file set of the Package & Feature Structure Contract v4.0. It creates no new folder and no new file kind.

[DOM-001.01] **MUST language.** MUST and MUST NOT have no exceptions. A deviation is an entry in the Contract Adoption and Gap Register with an owner and a removal date, never a silent exception in code.

**Numbers rule.** This contract states no numeric limit of its own. Every number is a named parameter in Appendix A.1 with its source. Where no source exists, the value is `OWNER SETS` and the check that reads it fails closed until a value is set.

### 0.1 Who owns what

Conflicts resolve by the Contract Harmonization Contract (H-01). Otherwise, when this contract and an existing contract disagree, the existing contract wins and this contract is corrected through Appendix A.2.

| Contract | Owns, and wins on |
| --- | --- |
| Data Contract v2.0 | storage, ids, versions and compare-and-set (DC-61), money (DC-32), absent vs null (DC-30), retried ids (DC-27), RLS (DC-72) |
| Integration Contract v1.1 | events, idempotency, unknown outcome (I-43), cross-feature calls, money on the wire (I-140 to I-142) |
| Package & Feature Structure Contract v4.0 | where every file lives, imports, kernel contents, G-11 concurrency ban, X-06 call depth, sagas |
| API Contract v2.0 | wire errors, status codes, error precedence steps 1 to 18 (Part III-A) |
| Observability and Debuggability Contract v4.0 | spans, logs, error capture |
| Testing Contract 3.0 | test kinds, gates, thresholds |
| **This contract** | business logic inside all of the above |

### 0.2 Conflicts found and how each is resolved

| # | Topic | Existing rule | Pull toward | Resolution |
| --- | --- | --- | --- | --- |
| 1 | Where entities live | Structure: entities, value objects, DTOs and domain errors live in `contracts/<feature>.types` (04) | a `domain/model/` folder, as in most DDD guides | No new folder. Follow Structure (DM-10). |
| 2 | Where decisions live | Structure: "a decision in `rules`" | rich entities that decide everything | Entity methods guard only their own invariants. Every business decision is a rule or a machine guard (DM-31). |
| 3 | Kernel contents | Structure: Layer 0 is pure, with no business logic | putting shared business types in the kernel | The kernel holds no business vocabulary (Part VIII). |
| 4 | Time and ids | Structure: `Clock` and `IdGenerator` are injected | calling the system clock in domain code | Same rule, extended to every `domain/` file (DM-01). |
| 5 | Concurrency | Structure G-11 | timers inside workflows | Same ban applies to `domain/` (DM-01). |
| 6 | Transaction size | Structure: no transaction spans two features' schemas | many aggregates in one feature transaction | **Kept, made strict:** a command is one all-or-nothing unit that may change several aggregates in one feature; its scenario names them (DM-22, DM-100, edit A.2-1). |
| 7 | Version conflict status | API Part 0.3: 412 | the domain choosing a status | The domain returns `VersionConflict` only. The API owns the status. |
| 8 | Unknown fields | API Part 0.2: rejected on our APIs (DC-100) | the domain checking unknown fields | The domain never sees raw input. The schema (03) rejects them. [DOM-001.02] |
| 9 | Shape vs rule errors | API: 400 `VALIDATION_FAILED`, 422 `RULE_VIOLATED` | domain value objects raising 422 | A failed value-object build during parsing is 400. Cross-field, cross-entity and state checks are 422 or 409 (Part V). |
| 10 | Money | DC-32, I-140 | floats or decimals in domain math | Integer minor units plus an ISO 4217 code, as a value object (DM-73). |

### 0.3 Decisions for the owner

1. **DM-22, all-or-nothing atomic unit.** Decided by the owner: a command is all-or-nothing and may change several aggregates in one feature, named in its scenario (Part XIV). Scenarios are declared in `context.yml` under `multi_aggregate_units`.
2. **DM-31, limits on entity behaviour.** Accept that entity methods guard invariants but never decide policy?
3. **Parameter values in A.1** now each have a value or a formula over measured inputs; policy values are recorded in A.1 itself.
4. **DM-34, DM-35 and DM-83.** Accept that a command without a client version is rejected, that commands never read replicas, and that shared limits go through a reservation counter?

## Part I — What the core is

The core is the part of a feature that **decides**. Everything else either brings input to it (handlers, schema), carries out its decisions (repositories, outbox, adapters), or reports on it (observability). The core has three layers, and only one of them is allowed to decide.

```text
CORE OF ONE FEATURE
│
├── application ─ orchestrates one use case
│   └── service     service/<feature>.service                      (06)
│       ├── may     open a UnitOfWork · call ports · call the domain · append to the outbox
│       └── never   decide a business rule itself
│
├── domain ─ decides, pure
│   ├── model       contracts/<feature>.types                      (04)  entities, value objects, domain errors
│   ├── rules       domain/rules/<feature>.rules                   (07)  decision tables as data
│   ├── machines    domain/machines/<feature>.<entity>.machine     (08)  lifecycles with three or more states
│   └── workflows   domain/workflows/<feature>.<process>.workflow  (09)  multi-step processes and sagas
│
└── shared kernel ─ generic contracts only
    └── kernel      src/shared/kernel/                             (L0)
        ├── holds   Result · PortError · RuleTable · StateMachine · Workflow · Clock · IdGenerator
        └── never   a business word: no tenant plan, no cluster, no quota
```

The numbers in brackets are the file-role numbers of the Structure Contract feature tree.

### I.1 Principles

| ID | Rule |
| --- | --- |
| DM-00 | The domain decides, the service orchestrates, adapters move bytes. A business decision in a handler, schema, adapter, SQL query or service body is a defect. |
| DM-01 | Domain code (04, 07, 08, and the decision parts of 09) MUST be pure: no IO, no clock, no random values, no environment reads, no global mutable state, no logging, no concurrency or timers (G-11). The current time and new ids arrive as arguments, taken from the injected `Clock` and `IdGenerator` by the service. |
| DM-02 | No entity MUST ever exist in an invalid state. Where the language can express it, illegal states MUST be unrepresentable in the type. Where it cannot, the only constructor rejects them. |
| DM-03 | Parse, don't validate. Raw input becomes domain types once, in `schema.fromApi` (03). Domain functions MUST accept only domain types, never DTOs, maps or raw strings. |
| DM-04 | Every domain decision MUST return `Result<T, DomainError>`. A business outcome is never an exception or panic. A panic in domain code is a bug and surfaces as 500 `INTERNAL_ERROR`. |
| DM-05 | Determinism: the same state, command, time and ids MUST give the same new state, the same events and the same error, every run. |
| DM-06 | Totality: every (state, command) pair MUST have a defined outcome, either success or a named error. No default branch may succeed silently. |
| DM-07 | One term, one meaning per feature. The glossary is the doc comment at the top of `contracts/<feature>.types` (no new file). Names in types, rules, machines, events and problem types MUST use it. |
| DM-08 | The domain errors of a feature MUST form a closed union. Adding a member is a contract change: it needs an entry in `contracts/problems/problem-types.yaml` in the same change. |
| DM-09 | No business logic in the kernel or in `src/shared/utils/` (Structure Layer 0). |

## Part I-A — How a principal engineer thinks

Senior judgment is not a personality trait. It is a repeatable procedure. Each step leaves an artifact someone else can review, so the thinking can be checked, not trusted.

### I-A.1 The thinking loop

```text
THINKING LOOP   run for every feature, command and change; every step leaves an artifact
│
├── 1  FRAME     what problem, for whom, and what does done mean
│      ├── ask      who calls this, how often, and what breaks if it is wrong
│      ├── output   one-paragraph problem statement and the test that proves success
│      └── trap     solving the solution someone proposed instead of the problem
│
├── 2  BOUND     what is in, what is out, and which contract already decides
│      ├── ask      does Data, Integration, API or Structure already answer this
│      ├── output   scope list and the list of contracts that win (Part 0.1)
│      └── trap     re-deciding something an existing contract already settled
│
├── 3  MODEL     states, commands, events, and the facts that must always hold
│      ├── ask      which states exist, which moves exist, what must never be true
│      ├── output   state table, invariants, preconditions and postconditions per command
│      └── trap     modelling database tables instead of business states
│
├── 4  BREAK     attack the model before any code exists
│      ├── ask      twice, never, late, out of order, at once, half done, at the limit
│      ├── output   edge-case list with the expected outcome of each (Part X)
│      └── trap     testing only the path already imagined
│
├── 5  DECIDE    choose between options with the trade-offs written down
│      ├── ask      can this be undone, what does undoing cost, who is affected
│      ├── output   decision record (Part I-C)
│      └── trap     deciding by taste, or never deciding
│
├── 6  PROVE     make every claim checkable by a machine
│      ├── ask      which type, test, lint or runtime check fails if this claim breaks
│      ├── output   one enforcement row per rule (Part XII)
│      └── trap     a rule that lives only in a document
│
└── 7  OBSERVE   confirm in production that the model still matches reality
       ├── ask      which signal shows the invariant broke, and who is paged
       ├── output   error codes, span attributes, an alert per invariant class
       └── trap     assuming tests covered what production does
```

### I-A.2 Ten lenses for every command

A principal engineer runs each command through the same lenses, in the same order, every time. Skipping a lens is how logic bugs reach production.

```text
LENSES   ask each one of every command before writing it
│
├── 1  input        what is the smallest and largest valid input; what is absent, null, empty
├── 2  identity     whose resource is this; can the same name exist in another tenant
├── 3  state        which states allow this command; which must reject it
├── 4  time         what if it arrives late, early, or after its deadline; which clock decides
├── 5  repetition   what if it arrives twice, or is retried after a timeout
├── 6  ordering     what if the events it depends on arrive out of order
├── 7  concurrency  what if another actor changes the same thing at the same moment
├── 8  failure      what if the process dies after each line; what is left behind
├── 9  authority    what if the actor loses permission halfway through a long process
└── 10 evolution    what if an old client, an old event version or old stored data arrives
```

### I-A.3 Preconditions, postconditions and invariants

The idea comes from Hoare logic: a command C is correct when, starting from a state where precondition P holds, it ends in a state where postcondition Q holds, written {P} C {Q}. Meyer turned this into Design by Contract: the caller guarantees the precondition, the routine guarantees the postcondition, and the class guarantees its invariant before and after every public call.

| Term | Meaning | Who guarantees it | Where it lives | When it is broken |
| --- | --- | --- | --- | --- |
| Precondition | What must be true before the command runs | The caller, checked at the edge | schema (shape), service (existence, authority, version), machine guard (state), rules (policy) | A named error, in API precedence order [DOM-001.03] |
| Postcondition | What is true after success | The command | End of the root method, and test assertions | A bug: 500 and a failing test |
| Invariant | True before and after every command, for every instance | The aggregate | `checkInvariants()` (DM-26) | A bug: 500 and a failing test |
| Frame condition | What the command does **not** change | The command | Test assertion: nothing outside the listed fields moved | A bug, usually a silent data corruption |

Every public service method carries this spec as its doc comment. The precondition order is the API precedence order, so the same broken request always returns the same error.

```text
COMMAND  <Verb><Noun>   one spec per public service method (DM-15)
│
├── pre      P1  input parsed into domain types            else 400 VALIDATION_FAILED   API step 10
│            P2  aggregate exists in this tenant           else 404 NOT_FOUND           API step 12
│            P3  principal may act on this resource        else 404 or 403              API step 13
│            P4  expectedVersion equals current version    else VersionConflict         API step 14
│            P5  machine allows (state, command)           else 409 STATE_CONFLICT      API step 15
│            P6  rules allow the change                    else 422 RULE_VIOLATED       API step 16
│
├── effect   new state = machine target of (state, command); only the listed fields change
│
├── post     Q1  version = old + 1 if the state changed, else unchanged (DM-45)
│            Q2  exactly the listed events are in the outbox, in the same transaction
│            Q3  every DM-INV of this aggregate holds
│            Q4  nothing outside the listed fields changed (frame condition)
│
└── on error no state change, no event, no partial write; the error is one named DomainError
```

### I-A.4 Finding edge cases instead of guessing them

Edge cases come from techniques, not from imagination. Each technique below is applied to every command, and each finding becomes a DM-EC entry with its expected outcome.

| Technique | The question it forces | What it finds |
| --- | --- | --- |
| Boundary values | empty, one, the maximum, one past the maximum | off-by-one, missing limit checks |
| Equivalence classes | which inputs must behave the same | duplicated branches, missed classes [DOM-001.04] |
| State × command matrix | every pair, including the illegal ones | transitions that silently succeed |
| Repetition | the same command twice, a retry after timeout | double effects, double events |
| Ordering | event B before event A | stale overwrites, impossible states |
| Partial failure | a crash after each step | half-written state, lost events |
| Concurrency | two writers on the same version | lost updates |
| Absence | absent, null, empty string, empty list | cleared fields that were meant to stay |
| Authority change | permission removed mid-process | actions completed by someone no longer allowed |
| Version skew | old event schema, old client, old row | crashes on data the code no longer expects |

### I-A.5 Thinking about concurrency

The first question is always "who else can touch this at the same moment". The answer picks exactly one mechanism.

```text
CONCURRENCY DECISION   for any state that two actors can change
│
├── same aggregate, same moment
│   └── optimistic compare-and-set on version (DM-24, DC-61)
│       ├── the loser gets VersionConflict
│       └── retry only after re-reading and re-checking every precondition; never blind
│
├── uniqueness across aggregates (a name unique per tenant)
│   └── the database unique constraint is the truth; a domain pre-check is advisory only
│       └── SQLSTATE 23505 maps to DuplicateResource (API Part III-A)
│
├── the same command delivered twice
│   └── Idempotency-Key for requests (API Part IV); inbox processed_events for events (D-04)
│
├── a process across aggregates or features
│   └── saga in domain/workflows/: every step idempotent, every step has a compensation
│
├── outcome unknown (timeout after an effect started)
│   └── pending_confirmation, then reconcile; never assume success or failure (I-43)
│
└── parallel work inside one request
    └── forbidden in domain/ and service/ (G-11); concurrency lives only in infra lifecycles
```

The correctness target is linearizability per aggregate (Herlihy and Wing): every change to one aggregate appears to happen at a single instant, in one total order. Compare-and-set on the version gives that order. Across aggregates, order exists only inside one transaction that holds them together, which is why DM-22 makes every aggregate a unit changes part of its scenario and DM-101 fixes the order they are locked in.

## Part I-B — Thinking at the code level

### I-B.1 Dependency inversion, applied here

Robert C. Martin's Dependency Inversion Principle (1996) has two parts. High-level modules should not depend on low-level modules; both should depend on abstractions. Abstractions should not depend on details; details should depend on abstractions.

In this codebase the high-level module is the service and the domain (business policy). The low-level modules are the database, the broker and remote clients (details). The abstraction is the port, and **the feature that needs it owns it** (Structure X-03). The composition root (Structure L-02, `src/cmd/`) is the only place that knows which detail fills which port.

```text
WITHOUT INVERSION                          WITH INVERSION (required)

 service ──imports──► postgres driver        service ──uses──────────► repository port (10)
                                                                               ▲
 business policy breaks when                postgres adapter (11) ──implements─┘
 the database changes
                                            composition root wires one of them
```

[DOM-001.05] The same command, written as steps rather than in any programming language. This contract is language independent: every rule is stated in terms of file roles, ports and results, never syntax.

```text
WRONG   the service reaches a detail and decides by itself
│
├── 1    service sends a query string to the database          detail inside policy, breaks DM-12
├── 2    service compares the state with a text literal        decision outside the machine, breaks DM-61
├── 3    service compares the size with an unnamed number      hidden rule and assumed number, breaks the Numbers rule
└── 4    service writes the row and publishes to the broker    state and event can disagree, breaks G-09

RIGHT   the service orchestrates; ports, rules and the machine decide
│
├── 0    now = Clock; ids = IdGenerator                            service     DM-48, DM-27
├── 1    load the aggregate through the repository port            port        P2, tenant-scoped
├── 2    ask the Authorizer port about this resource               port        P3
├── 3    compare expected version with loaded version              service     P4
├── 4    ask the machine whether (state, command) is allowed       pure (08)   P5
├── 5    evaluate the rule table with the facts                    pure (07)   P6, policy as data
├── 6    call the root method, then checkInvariants                pure (04)   effect, DM-26
├── 7    save with expected version and append events, one unit    port        DM-24, G-09
└── 8    return Result; the schema maps it to the wire             schema (03) DM-51
```

### I-B.2 The other principles, each tied to a rule

| Principle | Source | What it means here | Enforced by |
| --- | --- | --- | --- |
| Single responsibility | Martin | One reason to change per file. Split a service only when responsibilities change independently. | Structure Invariant B |
| Open for extension, closed for modification | Meyer, Martin | A new business case is a new row in a rule table, not a new branch in a service. | DM-13, rules (07) |
| Substitution | Liskov | Every adapter of a port behaves the same. | `repository.conformance.test`, one suite run against every adapter |
| Interface segregation | Martin | Ports are narrow and owned by the consumer: only the methods it calls. | Structure X-03, DM-14 |
| Functional core, imperative shell | Bernhardt | Decisions are pure functions. IO sits in a thin shell around them. | DM-01, import table II.1 |
| Parse, don't validate | King | Input becomes a domain type once. Later code cannot receive a bad value. | DM-03, schema (03) |
| Make illegal states unrepresentable | Minsky | A state that must not exist has no representation in the type. | DM-02 [DOM-001.06] |
| Talk to the root only | Law of Demeter, Evans | Callers change an aggregate only through its root. | DM-21 |
| Everything observable becomes a contract | Hyrum's law | Error order, field names and event order will be relied on, so they are fixed on purpose. | API precedence, DM-08 |

### I-B.3 Before writing any function

```text
BEFORE A FUNCTION   answer in this order; stop at the first "no"
│
├── 1  name        is every word in it from the glossary (DM-07)
├── 2  signature   do the types make bad input impossible; is it total for every input (DM-06)
├── 3  errors      is every failure a named member of the closed error union (DM-08)
├── 4  purity      can it run without IO, clock or random; if not, why is it not in the shell
├── 5  invariants  which DM-INV can it break, and where is that checked
├── 6  spec        are pre, post and frame conditions written (I-A.3)
└── 7  proof       which property test and which mutant prove it (Part IX)
```

