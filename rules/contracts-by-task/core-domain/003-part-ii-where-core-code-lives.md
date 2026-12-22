## Part II — Where core code lives

No new file kinds. Core code lives only in the six file roles below, all already in the Structure Contract feature tree.

&#91;embedded content: dependency direction inside one feature · 9 file roles, 1 kernel\]

The handler parses, the service orchestrates, and the domain decides. Ports are interfaces owned by the feature. Adapters implement them from the outside, so no arrow ever leaves the domain.

| ID | Rule |
| --- | --- |
| DM-10 | Core code MUST live only in `contracts/<feature>.schema` (03), `contracts/<feature>.types` (04), `service/` (06), `domain/rules/` (07), `domain/machines/` (08) and `domain/workflows/` (09). A `domain/model/`, `helpers/`, `common/` or `managers/` folder is a defect. |
| DM-11 | Imports MUST follow the table in II.1. The architecture test (`<feature>.architecture.test`) fails the build on any other import. |
| DM-12 | Dependencies point inward: api → schema → service → domain. Adapters implement ports. The only domain-side import of infrastructure is a workflow (09) importing port interface files (10), never adapters. Apart from that, domain files MUST NOT import `service/`, `infrastructure/`, `api/`, `generated/` or `src/infra/`. |
| DM-13 | The service MUST NOT branch on a business value: a conditional whose test reads a field of an aggregate, entity or value object is forbidden in service files, enforced by an AST lint rule. It may branch only on a `Result` (ok or error) and on a port outcome. Every "is this allowed" question is a call to a rule or a machine. |
| DM-14 | Ports are owned by the feature that needs them (Structure X-03). A domain workflow reaches another feature only through such a port, never by import (Structure G-02), and only for an answer it needs now (ASK); ordered or compensated work across features is a Process (Harmonization H-21). |
| DM-15 | One service method per use case. Each public service method maps one-to-one to the API operation or event handler that calls it. |

### II.1 Import table

[DOM-003.01] ✓ allowed · ✗ forbidden. Kernel means `src/shared/kernel/`; shared means `src/shared/types/`, `src/shared/errors/`, `src/shared/constants/` and `src/shared/utils/`.

| From ↓ · To → | types 04 | rules 07 | machines 08 | workflows 09 | ports 10 | service 06 | kernel | shared | infra, adapters, api, generated |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| schema 03 | ✓ | ✗ | ✗ | ✗ | ✗ | ✗ | ✓ | ✓ | generated server types only |
| types 04 | — | ✗ | ✗ | ✗ | ✗ | ✗ | Result only | ✓ | ✗ |
| rules 07 | ✓ | — | ✗ | ✗ | ✗ | ✗ | Result, RuleTable | ✓ | ✗ |
| machines 08 | ✓ | ✓ | — | ✗ | ✗ | ✗ | Result, StateMachine | ✓ | ✗ |
| workflows 09 | ✓ | ✓ | ✓ | — | interfaces only | ✗ | Result, Workflow, PortError | ✓ | ✗ |
| service 06 | ✓ | ✓ | ✓ | ✓ | ✓ | — | ✓ | ✓ | ✗ |

## Part II-A — System map: how every part relates

[DOM-003.02] This is the picture to keep open while implementing. Every arrow is an allowed dependency or call. Any arrow not drawn is forbidden.

&#91;embedded content: system map · callers to kernel, one feature shown\]

The request enters through the ingress once and reaches one handler. Events come back in through the broker, infra and a lifecycle, then take the same path into the service. Only `src/infra` touches the database, the broker and external systems. The kernel sits under everything and depends on nothing.

```text
SYSTEM MAP   every part of one package, top to bottom in the order a request meets it

    PART                                    ROLE
    ────────────────────────────────────    ──────────────────────────────────────────────────
│
├── CALLERS                                 people and UIs · AI agents (MCP tools) · other packages
│
├── COMPOSITION ROOT   src/cmd, src/app     knows every feature; wires adapters into ports
│   ├── cmd/api · worker · migrate          one entry point per process role (L-02)
│   └── app/modules · capability-bindings   ordered feature list; one provider each
│
├── INGRESS   src/api                       shared plumbing; no feature routes
│   └── middleware chain, fixed order       self-tested at start (M-01)
│       ├──  1  recover
│       ├──  2  trace
│       ├──  3  deadline
│       ├──  4  request limits
│       ├──  5  client rate limit
│       ├──  6  authentication
│       ├──  7  tenant resolution
│       ├──  8  principal rate limit
│       ├──  9  route authorization
│       ├── 10  idempotency
│       └── 11  access audit
│
├── FEATURE   src/features/<feature>        one of many; isolated; TELL, ASK, SHARE only
│   ├── api/ handlers (01, 02)              parse transport, call one method, map result
│   ├── contracts/schema (03)               input → domain types · error → problem type
│   ├── service/ (06)                       orchestrates one use case, one UnitOfWork
│   ├── domain core                         decides; pure
│   │   ├── types (04)                      entities, value objects, DomainError union
│   │   ├── rules (07)                      decision tables as data
│   │   ├── machines (08)                   lifecycles as total transition tables
│   │   └── workflows (09)                  processes and sagas with compensations
│   ├── ports (10)                          interfaces the feature needs; it owns them
│   ├── adapters (11) · queries (12)        implement the ports using src/infra
│   ├── lifecycle (16)                      consumers, schedulers; send commands in
│   └── database/ · messaging/ (17, 18)     own schema, migrations and topics only
│
├── INFRA   src/infra   (Layer 1)           the only owner of IO
│   ├── db                                  pool · UnitOfWork · tenant session (RLS)
│   ├── messaging                           outbox writer · relay · inbox · consumer host
│   ├── resilience                          timeout · retry · bulkhead · breaker (R-01)
│   ├── observability                       tracer · meter · logger · sampling
│   └── clients                             SDKs of other packages, behind adapters
│
├── OUTSIDE   reached only through infra
│   ├── database                            schema per feature · RLS · outbox, inbox
│   ├── message broker                      topics owned by the producing feature
│   └── external systems                    remote adapter + resilience only
│
└── KERNEL   src/shared/kernel   (Layer 0)  contracts only; imports nothing above
```

### II-A.1 Relation table: who may call whom

| From | May call or depend on | Never | Rule |
| --- | --- | --- | --- |
| Callers | ingress only | any feature directly | Structure VI.1 |
| Ingress | the handler of the mounted route | services, domain, infra adapters | Structure VI.1 |
| Handler (01, 02) | its own schema and its own service | another feature, infra, the domain directly | DM-12 |
| Schema (03) | types (04), generated server types, shared | service, ports, infra | II.1 |
| Service (06) | domain, its own ports, kernel | adapters, infra, another feature | DM-12, DM-13 |
| Domain (04, 07, 08, 09) | kernel contracts, shared types | anything with IO; workflows reach out only through port interfaces | DM-01, DM-14 |
| Adapters (11, 12) | src/infra, generated code, the port they implement | the service, the domain's decisions | Structure Invariant A |
| Lifecycle (16) | its own handler or service, by sending a command | the domain directly | DM-67 |
| Infra (Layer 1) | the outside world, kernel | any feature | Structure layers |
| Feature A to feature B | TELL (event), ASK (consumer port and bridge), SHARE (projection) | import, shared tables, shared transactions | Structure X-rules, G-02, G-08 |
| Composition root | everything, to wire it | any business decision | Structure L-02 |

## Part II-B — Implementation playbook

Build from the inside out. The pure core comes first because it is the cheapest part to prove and the most expensive part to get wrong. IO comes last because it only carries out decisions that are already tested.

```text
IMPLEMENTATION PLAYBOOK   build a new command from the inside out: pure first, IO last
│
├──  1  SPECIFY       service/ (06), doc comment only
│        ├── think   run the ten lenses (I-A.2); which invariants does this touch
│        ├── write   the spec of I-A.3: P1-P6, effect, Q1-Q4, on error
│        └── done    every precondition names its error; every edge case has an outcome
│
├──  2  MODEL TYPES   contracts/<feature>.types (04)
│        ├── think   which new values need their own type; which states must be impossible
│        ├── write   value objects, entity fields, new DomainError members
│        └── done    each constructor returns Result; problem-types.yaml has every new member
│
├──  3  MACHINE       domain/machines (08)
│        ├── think   which (state, command) pairs are legal; what each one emits
│        ├── write   transitions, guards, events; the full state × command matrix
│        └── done    matrix test walks every cell; graph test finds no dead end
│
├──  4  RULES         domain/rules (07)
│        ├── think   which decisions are policy; which inputs each decision needs
│        ├── write   rule-table rows with priority and deny override
│        └── done    one test per row; numbers come only from A.1 parameters
│
├──  5  TESTS FIRST   tests/ beside the pure parts
│        ├── think   what would a wrong implementation get past
│        ├── write   rules, machine and property tests for every touched DM-INV
│        └── done    the tests fail before the code exists
│
├──  6  APPLY         root method in types (04)
│        ├── think   what exactly changes; what must stay the same (frame)
│        ├── write   the root method, ending with checkInvariants
│        └── done    property tests pass; mutation tests on the new code are killed
│
├──  7  PORTS         infrastructure/ports (10) and adapters (11)
│        ├── think   does an existing port already answer this need
│        ├── write   port method, database adapter
│        └── done    one conformance suite passes against every adapter
│
├──  8  SERVICE       service/ (06)
│        ├── think   is any branch here a business decision in disguise
│        ├── write   the eight steps of Part IV, nothing more
│        └── done    no branch on a business value; one UnitOfWork; events in it
│
├──  9  SCHEMA        contracts/<feature>.schema (03)
│        ├── think   which raw input can reach this; how each member looks on the wire
│        ├── write   fromApi parsing, toApi mapping
│        └── done    mapping is total; fuzz test on fromApi finds no crash
│
├── 10  EDGE          api/ handler (02) and published contract
│        ├── think   is the published contract changed in a compatible way
│        ├── write   OpenAPI or AsyncAPI change, generated types, handler method
│        └── done    contract checks pass; handler holds no logic
│
├── 11  EVENTS        messaging/ and consumers
│        ├── think   who consumes this; what if it arrives twice or out of order
│        ├── write   event schema, outbox append, consumer handler
│        └── done    duplicate and out-of-order tests pass
│
├── 12  VERIFY        whole feature
│        ├── think   what would production show if an invariant broke
│        ├── write   integration test, span attributes, error codes
│        └── done    architecture test, integration test and Part XII checks are green
│
└── 13  RECORD        decision records, Gap Register
         ├── think   was any one-way door opened; was any rule bent
         ├── write   a decision record, or a Gap Register entry with an owner
         └── done    nothing in the change depends on an unwritten decision
```

### II-B.1 Stop signals while coding

When you notice one of these urges, stop. Each one means the design is drifting, and the rule names the fix.

| The urge | What it means | Fix | Rule |
| --- | --- | --- | --- |
| "I'll put this small helper in a common folder" | A role is missing or misplaced | Put it in schema, rules or shared/utils, by what it does | DM-10 |
| "Just one `if` in the service" | A business decision is leaking out of the domain | Make it a rule row or a machine guard | DM-13 |
| "I'll call the other system inside the transaction" | Locks held across the network | Fetch before the transaction, or emit an event after | DM-42 |
| "I'll hard-code this limit for now" | An assumed number | Add a parameter to A.1 with its source | Numbers rule |
| "I'll catch everything and return a generic error" | Lost meaning, unpredictable responses | Add a named member to the error union | DM-08, DM-50 |
| "Both aggregates must change together" | It is allowed, but only as a declared unit | Name both in the scenario with the rule that needs them atomic; lock in the fixed order (DM-101) | DM-22 [DOM-003.03] |
| "I'll add this type to the kernel so both features can use it" | Coupling disguised as reuse | Publish it as a contract, or keep two copies | Part VIII |
| "The test is hard to write" | The code mixes decisions with IO | Move the decision into a pure function | DM-01 |

## Part III — Domain model rules

### III.1 Building blocks

| Kind | What it is | Identity | Changes | Lives in |
| --- | --- | --- | --- | --- |
| Value object | Defined only by its values, for example a CIDR range, a quantity, money | none; equal when all values are equal | never; a change makes a new value | types (04) [DOM-003.04] |
| Entity | Something whose identity outlives changes to its attributes | typed id from `IdGenerator` | only through its own methods | types (04) |
| Aggregate | A root entity plus the entities and values it protects; the consistency boundary | the root's id | only through the root | types (04), stored through the repository port (10) |
| Domain error | A named business outcome that is not success | the union member name | never | types (04) [DOM-003.05] |
| Domain event | A fact that happened, in the past tense | `eventId` in the kernel `EventEnvelope` | never | payload type generated from `contracts/asyncapi` [DOM-003.06] |

```text
AGGREGATE SHAPE  (illustration: names only, the real ones live in the feature's types file)
│
└── Root entity            id · tenantId · version · state
    ├── value objects      immutable, built by one constructor that returns Result
    ├── inner entities     reachable only through the root, bounded count (DM-30)
    ├── other aggregates   held as typed ids only, never as objects (DM-23)
    └── checkInvariants()  run at the end of every root method (DM-26)
```

### III.2 Rules

| ID | Rule |
| --- | --- |
| DM-20 | Value objects MUST be immutable, have exactly one constructor that returns `Result`, compare by value, and have no setters. |
| DM-21 | An aggregate MUST change only through its root. Code outside the aggregate MUST NOT hold or change an inner entity. |
| DM-22 | A command MUST be one atomic unit: every change it makes, to one aggregate or to several, with its outbox rows, idempotency record and audit record, commits together or not at all (DM-102). The unit sits in one feature and one primary store, and its scenario names every aggregate it may change (DM-100). Other features and outside systems follow after the commit, through the outbox or through a saga in `domain/workflows/`), each step with an undo (DM-103). The unit's scenario is declared in `context.yml`, with the reason those aggregates must be atomic (edit A.2-1). |
| DM-23 | One aggregate MUST reference another only by typed id, never by object. |
| DM-24 | Every aggregate MUST carry `version` (DC-61). `save` MUST pass `expectedVersion`. A mismatch returns `VersionConflict`. A successful save raises the version by exactly one. |
| DM-25 | Every aggregate MUST carry `tenantId`, set at creation and never changed (DC-72). Every repository call is scoped to that tenant. |
| DM-26 | Every root method MUST end by checking the aggregate invariants before it returns ok. A failed check raises InvariantViolation, an internal defect outside the DomainError union (DM-54): the UnitOfWork rolls back and nothing is saved. Property tests (Part IX) call the same check after every generated step. |
| DM-27 | New ids MUST come from `IdGenerator` at first receipt of the request. The allocated ids are stored in the idempotency record (API Part IV) before the transaction starts. A retry with the same Idempotency-Key reads them back and never generates new ones (DC-27, DM-80). Ids are never derived from the key. |
| DM-28 | Absent and null MUST stay different (DC-30, RFC 7396). An update command carries each optional field in three states: unchanged, set to a value, or cleared. |
| DM-29 | Ids and money MUST be typed. A cluster id MUST NOT be accepted where a tenant id is expected. Money is a `Money` value (DM-73), never a bare number. |
| DM-30 | Every collection inside an aggregate MUST have a declared maximum size (parameter in A.1). An unbounded collection inside an aggregate is a defect, because load time and lock time grow with it. |
| DM-31 | Entity methods guard their own invariants and apply the change. They MUST NOT decide policy: who may act, plan limits and approvals are rules (07). The rule outcome is passed in, and the entity re-checks only what its own invariants need. |
| DM-32 | Domain types MUST NOT carry wire or storage annotations such as JSON, ORM or column tags. Mapping lives in the schema (03) and the adapters (11). |
| DM-33 | Entities compare by id. Value objects compare by every field. |
| DM-34 | Every command that changes an existing aggregate MUST carry the expected version from the client (API Part IV, If-Match). A command without it is rejected before any state is loaded. The core never substitutes the current version. |
| DM-35 | A command MUST read its aggregate from the primary store, never from a replica. A query MAY read a replica only where the endpoint declares the staleness it accepts. |
| DM-36 | The machine (08) decides which next state a command leads to. The root method (04) applies it. Neither does the other's job: the machine never mutates, the root never chooses a state. |
| DM-37 | The version check is a method of the root, called as step 3 of the command path. It compares the expected version with the loaded version and fails with VersionConflict on any difference. The repository compare-and-set at commit is a second, independent guard for races after the load. |
| DM-38 | Work done by the system itself (timers, saga steps, event consumers) MUST run as a named system principal declared in the Security Contract. It passes the same authority check as a human caller. There is no bypass path. |

## Part IV — Commands and use cases

&#91;embedded content: command path through the core · 8 steps, first failure wins\]

Steps 1 to 5 are API precedence steps 12 to 16 in the same order, so the core and the wire agree on which error wins when a request breaks several rules.

```text
COMMAND PATH   shape 1: the rules need no remote facts; one UnitOfWork does everything
│
├── 0  before the transaction
│   ├── now     = Clock.Now()                                     read once; read again on a retry (DM-48)
│   └── ids     = idempotency record                              read back, or allocated and stored there (DM-80)
│
├── 1-7  inside one UnitOfWork, reading the primary (DM-35)
│   ├── 1  load       repository.get(tenant, id)                  port
│   ├── 2  authority  resource-level check                        port, via Authorizer
│   ├── 3  version    root.assertVersion(expected)                pure, types (04), DM-37
│   ├── 4  machine    guard of (state, command)                   pure, machines (08)
│   ├── 5  rules      decision table                              pure, rules (07)
│   ├── 6  apply      root method, then checkInvariants           pure, types (04)
│   └── 7  commit     save(next, expectedVersion), outbox         port
│
└── 8  after the transaction
    └── map      schema.toApi(result)                             the only place a domain type becomes a wire type

SHAPE 2   the rules need remote facts (DM-42); the order of errors stays the same
│
├── A  read-only checks                                           steps 1 to 4 on the primary; a failure ends here
├── B  fetch remote facts                                         through ports with resilience; failure is 503
└── C  one UnitOfWork                                             steps 1 to 7 again; expected version is the one seen in A
```

| ID | Rule |
| --- | --- |
| DM-40 | Every command MUST follow the eight steps in this order. No step may be skipped or reordered. |
| DM-41 | The aggregate MUST be loaded inside the UnitOfWork that saves it. |
| DM-42 | A transaction MUST NOT contain a call to a remote system or to another feature. A command whose rules need remote facts runs in two shapes (Part IV). Shape 1, with no remote facts, is one UnitOfWork. Shape 2 runs the read-only checks 1 to 4, then fetches the remote facts, then runs one UnitOfWork that reloads, requires the same version and runs steps 1 to 7. The fetch never happens before checks 1 to 4 pass, so no caller can trigger a remote call without being allowed to, and the order of errors does not change. Effects after commit happen only through outbox events. |
| DM-43 | Events MUST be appended in the same UnitOfWork as the state change. The pure domain builds them from the old and new state. |
| DM-44 | Queries MUST NOT change state or append events. Commands return the new state or one error, never a partial result. |
| DM-45 | A command that changes nothing (same state after apply) MUST NOT bump the version or emit an event. It returns the current state. |
| DM-46 | The core retries only on `VersionConflict`, only by re-running the whole method from step 1, and at most `core.cas.retry.max` times (A.1). This re-run is local and is not a dependency retry; dependency retries follow Harmonization H-40. |
| DM-47 | A domain function MUST NOT wait. Work longer than the request deadline is a workflow with stored step state (09), and the API answers 202 (API Part IV). |
| DM-48 | Time is read once per command, at step 0, and the same instant is passed to every decision in that command. A retry after VersionConflict reads time again; ids stay as stored (DM-80). |
| DM-49 | Every public service method MUST carry the pre, post and frame spec of I-A.3 as its doc comment. |
| DM-39 | The request deadline is a parameter passed to the service. Once it has passed, no new step starts. A step already inside the transaction finishes or rolls back as a whole. After the commit began, an expired deadline never turns a success into an error: the result is returned or recorded as unknown (Integration I-43). |

