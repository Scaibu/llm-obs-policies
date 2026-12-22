## Part XIV — Atomic units and critical scenarios

[DOM-007.01] This part replaces DM-22 as first written, which allowed one aggregate per transaction. The owner decided that every change a command makes happens together or not at all. Rules DM-100 to DM-109 make that exact. The twelve scenarios below are the cases the rules must survive; if a new feature has a case that none of them covers, add a scenario before writing code.

### XIV.1 Rules

| ID | Rule |
| --- | --- |
| DM-100 | Every command has a scenario in the form of XIV.3. It names the aggregates the command may change, the events it emits and the records it writes. The unit is one feature, one primary store and one commit. A save of any aggregate the scenario does not name is a defect. |
| DM-101 | Aggregates in a unit are loaded and saved in one total order: aggregate type name, then id, both ascending. Every command uses the same order. A unit that cannot follow it is split. |
| DM-102 | A unit commits whole or not at all. A failure before commit, whether a failed invariant, a missed deadline, a crash or a failed outbox or audit write, rolls back every change in the unit. No partial result is ever visible, and no event exists for a change that did not commit. |
| DM-103 | A step outside the unit has an undo that is stored before the step runs and is safe to run twice. When a step fails, the stored undos of the completed steps run in reverse order. The process ends Done or Undone, never in between. |
| DM-104 | When an undo still fails after core.undo.retry.max (A.1), the process holds RollbackFailed with its remaining undo list. In that state only retry-undo and manual resolve are accepted. An alert is raised and repeats. This is the only state that can need a human. |
| DM-105 | A unit has a maximum number of aggregates, core.unit.max\_aggregates (A.1). A command that would exceed it is rejected before any write and handled as a workflow with undo. |
| DM-106 | Every accepted change reaches every store that holds a copy of it: read models, search, caches and other features' projections, through the outbox. Each store records the version it has applied. When stores differ, the primary wins and the other store is rebuilt from it. The lag limit is core.sync.max\_lag (A.1). |
| DM-107 | An event consumer ignores fields it does not know and passes them on unchanged when it forwards the event. A new field is never required of an old event. Request bodies follow the API Contract; this contract adds nothing there. |
| DM-108 | Only the latest release serves traffic. A revert goes back through source control, so every data change is expand then contract: the release before the current one always works on data the current one wrote, and a destructive step runs only after the revert window has closed. core.release.revert\_depth (A.1) says how many releases back a revert must survive; it is never less than one. |
| DM-109 | Four versions are kept apart and always named in full: the aggregate version (DM-24, DM-34), the event schema version, the API version and the release version. The expected version in a command is always the aggregate version. |

### XIV.2 The atomic unit

```text
ATOMIC UNIT   one command, all or nothing
│
├── INSIDE the unit   one feature, one primary store, one commit
│   ├── the aggregates the scenario names, locked in the fixed order (DM-101)
│   ├── the outbox rows of every event
│   ├── the idempotency record
│   └── the audit record
│
├── OUTSIDE the unit   reached only after the commit, never inside it
│   ├── external systems, through a workflow whose steps have undos (DM-103)
│   ├── other features, through their published commands
│   └── brokers, caches and read models, through the outbox (DM-106)
│
├── FAILURE inside     roll back everything; the caller gets the mapped error (DM-102)
├── FAILURE outside    run the stored undos in reverse; the process ends Done or Undone
└── UNDO fails         RollbackFailed, remaining undo list stored, alert, human command (DM-104)
```

### XIV.3 Twelve critical scenarios

[DOM-007.02] Each scenario is one diagram: the happy path across the top with the commit point highlighted, and below it every failure case with the result that must hold. The table gives each scenario's trigger, unit, order and proof; the full wording of every failure case follows the twelve diagrams.

| ID | Scenario | Trigger | Unit and outside steps | Order and rules | Proof |
| --- | --- | --- | --- | --- | --- |
| S01 | Create a resource that uses plan quota | a create request with an Idempotency-Key | resource, quota counter, outbox rows and idempotency record; one feature, one store | quota counter first, then resource (DM-101) | DM-EC-41, 42, 43, 53; DM-INV-41, 43, 47 |
| S02 | Delete a resource that has dependents | a delete request | the resource, every dependent the scenario names, outbox rows and idempotency record | dependents by type then id, then the resource (DM-101); the purge later is its own timer command | DM-EC-43, 45; DM-INV-42, 44, 46 |
| S03 | Provision a cluster in an outside system | a create-cluster command | inside: the cluster record, outbox rows and idempotency record, committed first; outside: steps in order, for example network, control plane, node pool | each step has its undo stored before it runs (DM-103); one more unit marks the record ready | DM-EC-47 to 52; DM-INV-49 to 56 |
| S04 | The process dies after commit, before publish | the commit succeeded; the process stops before the relay publishes | the outbox rows were already committed with the change | after restart the relay publishes, at least once | DM-EC-46, 59; DM-INV-10, 12, 57 |
| S05 | Two users edit the same resource | both send the version they saw | one aggregate, its outbox rows and idempotency record | the first commit raises the version by one | DM-EC-53, 56; DM-INV-02 |
| S06 | A client retries after a timeout | the same Idempotency-Key and the same body | the original unit; the record is part of it (DM-80) | the stored response is replayed | DM-EC-38, 42; DM-INV-35, 47 |
| S07 | Change a running cluster, partly applied | a scale or upgrade command | inside: the desired change, the prior desired state and outbox rows; outside: steps, each with an undo | observed state equals desired state; one unit records it | DM-EC-47, 51; DM-INV-49, 54 |
| S08 | Move ownership across two features | a transfer command in the initiating feature | inside: the initiating feature's aggregates only, since no unit spans two features; outside: the second feature through its published command, with an undo | both features hold the new state; the process is Done | DM-EC-47, 51; DM-INV-45, 49 |
| S09 | Duplicate and out-of-order events | a consumer receives version 7, then 9, then 7 again | the consumer applies each event as its own command (DM-22) | 7 is applied; 9 is parked; the repeat of 7 is ignored and counted | DM-EC-57, 59; DM-INV-61, 63 |
| S10 | Revert a release | release N+1 has a defect; source control goes back to release N | none; a revert changes code, never data | release N can read and write the data N+1 wrote (DM-108) | DM-EC-61, 62, 63; DM-INV-65 to 72 [DOM-007.03] |
| S11 | The remote system succeeded and the reply was lost | a call times out after its effect began (Integration I-43) | none | never call again blindly: record the unknown outcome, ask the remote system by deterministic key, then decide | DM-EC-51; DM-INV-54 [DOM-007.04] |
| S12 | The undo itself fails | an undo step still fails after core.undo.retry.max | the process holds RollbackFailed with its remaining undo list | retry-undo and manual resolve are allowed; every other command gets 409 | DM-EC-48; DM-INV-52, 53 |

&#91;embedded content: S01 · create a resource that uses plan quota\]

&#91;embedded content: S02 · delete a resource that has dependents\]

&#91;embedded content: S03 · provision a cluster in an outside system\]

&#91;embedded content: S04 · the process dies after commit, before publish\]

&#91;embedded content: S05 · two users edit the same resource\]

&#91;embedded content: S06 · a client retries after a timeout\]

&#91;embedded content: S07 · change a running cluster, partly applied\]

&#91;embedded content: S08 · move ownership across two features\]

&#91;embedded content: S09 · duplicate and out-of-order events\]

&#91;embedded content: S10 · revert a release\]

&#91;embedded content: S11 · the remote system succeeded and the reply was lost\]

&#91;embedded content: S12 · the undo itself fails\]

**Failure cases in full**

| Scenario | Case | Result that must hold |
| --- | --- | --- |
| S01 | quota already full | nothing is written; 422 PLAN\_LIMIT\_REACHED |
| S01 | crash before commit | nothing is visible; the retry reads the stored ids and runs the whole unit |
| S01 | crash after commit | the retry replays the stored response; no second resource |
| S01 | two creates want the last unit | the second waits on the counter, then sees it full; 422 |
| S01 | outbox write fails | the resource and the counter roll back with it |
| S02 | a dependent forbids delete in its state | nothing changes; 409 STATE\_CONFLICT |
| S02 | more dependents than the unit maximum | rejected before any write; handled as a workflow with undo (DM-105) |
| S02 | the invariant of one dependent fails | every other dependent rolls back too |
| S02 | the purge runs twice | the second run finds nothing and succeeds; ids are never reused (DM-76) [DOM-007.05] |
| S03 | step 3 fails after steps 1 and 2 | undo step 2, then undo step 1; the process ends Undone |
| S03 | an undo step times out | retried up to core.undo.retry.max; then RollbackFailed (S12) |
| S03 | the process dies between steps | it resumes from the stored step |
| S03 | the user cancels midway | a cancel command; completed steps are undone in reverse |
| S03 | a step's reply is lost | pending\_confirmation; see S11 |
| S04 | the relay publishes twice | the consumer drops the repeat by eventId (inbox) |
| S04 | the relay is down for a long time | a lag alert; no change is lost |
| S04 | the broker rejects a message | the relay retries; the change stays committed |
| S05 | the second carries the old version | VersionConflict; the client re-reads and decides again |
| S05 | both commit at the same instant | compare-and-set lets one win; the other gets VersionConflict |
| S05 | a blind retry with the same version | forbidden (DM-46) [DOM-007.06] |
| S06 | the original is still running, lease live | 409 with Retry-After |
| S06 | the original died before commit, lease expired | taken over with the same ids |
| S06 | the same key with a different body | 422 |
| S06 | the original ended with an unknown outcome | 202 and the operation resource |
| S07 | the external system applies half, then errors | undo to the stored prior state |
| S07 | the outcome is unknown | pending\_confirmation; read the external system; then decide |
| S07 | someone changed it outside the platform | reconciliation notices; it never overwrites silently; an event is raised [DOM-007.07] |
| S08 | the second feature refuses | the initiating feature undoes its part; the process ends Undone |
| S08 | the second feature is slow | deadline reached; outcome unknown; pending\_confirmation |
| S08 | this pair is needed all the time | merge the two features (Structure X-09) |
| S09 | version 8 arrives | 8 is applied, then 9 |
| S09 | version 8 never arrives within core.events.gap.max\_wait | 9 is dead-lettered and an alert is raised [DOM-007.08] |
| S09 | the consumer is rebuilt from history | the result equals the live store |
| S10 | N+1 added a required column | forbidden; additive only, with a default [DOM-007.09] |
| S10 | N+1 dropped a column N still reads | forbidden until N can no longer be reached [DOM-007.10] |
| S10 | N+1 wrote events with new fields | N ignores them and keeps them when it forwards |
| S10 | clients | only the latest client is supported; after the revert it is the reverted one |
| S11 | the remote system reports it exists | continue as success |
| S11 | the remote system reports it does not exist | safe to retry |
| S11 | the remote system cannot answer | stay pending\_confirmation and alert |
| S12 | a human resolves it | a command with a principal and an audit record (DM-38) |
| S12 | the process dies while in this state | the stored list survives and the state is unchanged |
| S12 | nobody acts | an alert repeats; the resource stays blocked rather than guessed |

### XIV.4 What a unit cannot promise

[DOM-007.11] A unit is atomic only inside one primary store. Nothing makes a call to an outside system atomic with the commit. For that part, rollback means running stored undos, and an undo can itself fail (S12). A scenario that says everything rolls back must say which part is a transaction and which part is an undo.

## Part XV — Where to write the code, in any language

Use this part when you open an empty feature folder. Every name is a role, not a language keyword. A language maps each rule to its own tools; where it has none, the architecture test enforces the rule by checking imports and files. The folder is the Structure Contract's closed set of roles, so nothing here adds a file.

### XV.1 The folder of one feature

```text
FEATURE FOLDER   src/features/<feature>/   only roles 01 to 19 may exist (Structure V.5)
C always created · X only when context.yml declares its trigger · * only with that ingress
│
├── (feature root)
│   ├── context.yml                                       05  C  declares ports, events, units
│   ├── index                                             13  C  public surface: the module only
│   └── <feature>.module                                  15  C  assembles the feature
│
├── api/
│   ├── rest/v1/<feature>.router                          01  C* mounts the endpoints
│   └── <protocol>/v1/<feature>.<protocol>.handler        02  C* parse, call one method, map result
│
├── contracts/
│   ├── <feature>.schema                                  03  C  wire to domain types and back
│   └── <feature>.types                                   04  C  entities, value objects, errors
│
├── service/
│   └── <feature>.service                                 06  C  one method per use case
│
├── domain/
│   ├── rules/<feature>.rules                             07  X  decision tables as data
│   ├── machines/<feature>.machine                        08  X  lifecycle transition table
│   └── workflows/<feature>.<process>.workflow            09  X  steps, each with its undo
│
├── infrastructure/
│   ├── ports/<feature>.<target>.port                     10  C  interfaces the feature owns
│   ├── adapters/<feature>.<impl>.<target>.adapter        11  C  implement the ports
│   ├── queries/<feature>.<engine>.queries                12  X  named queries
│   └── lifecycle/<feature>.<name>.lifecycle              16  X  consumers and schedulers
│
├── tests/
│   └── <feature>.<tier>.test                             14  C  one file per test tier
│
├── database/
│   └── migrations/<timestamp>_<description>.up | .down   17  X  this feature's schema only
│
├── messaging/
│   └── topics.yaml                                       18  X  topics this feature produces
│
└── generated/
    └── (generated files)                                 19  X  never edited by hand
```

### XV.2 Who may import whom

```text
IMPORT DIRECTION   an arrow means may import; every pair not listed is forbidden (II.1)
│
├── schema 03     types 04 · kernel · shared · generated server types
├── types 04      kernel (Result only) · shared
├── rules 07      types 04 · kernel (Result, RuleTable) · shared
├── machines 08   types 04 · rules 07 · kernel (Result, StateMachine) · shared
├── workflows 09  types 04 · rules 07 · machines 08 · port interfaces 10 · kernel (Result, Workflow,
│                 PortError) · shared
├── service 06    types 04 · rules 07 · machines 08 · workflows 09 · ports 10 · kernel · shared
├── adapters 11   ports 10 · types 04 · shared infrastructure · generated 19
├── module 15     every role of its own feature; the only file that binds an adapter to a port
│
└── never         types, rules, machines and workflows import no service, adapter, handler,
                  generated file or shared infrastructure; a workflow imports port interfaces only
```

### XV.3 Where does this go

```text
WHERE DOES IT GO   ask in this order; the first yes decides
│
├── Does it decide who may act, or whether a limit allows it?
│       goes to  rules 07: a decision table
│
├── Does it say which state follows which command?
│       goes to  machine 08: the transition table
│
├── Is it a fact that must hold inside one object?
│       goes to  types 04: root method, then checkInvariants
│
├── Is it a step outside the unit that needs an undo?
│       goes to  workflow 09: a step with its undo
│
├── Does it touch storage, network, time, random or environment?
│       goes to  port 10 plus adapter 11; time and ids enter through ports
│
├── Does it translate wire data to domain types or back?
│       goes to  schema 03
│
├── Does it only order calls and open the unit?
│       goes to  service 06: the eight steps of Part IV
│
├── Does it parse transport and call one method?
│       goes to  handler 02
│
├── Is it a number someone must choose?
│       goes to  a parameter in A.1, read from configuration, never in code
│
├── Does it run in the background?
│       goes to  lifecycle 16, sending commands in like any other caller
│
└── none of these
        stop  a helper, common or misc folder is a defect (DM-10); ask the owner
```

### XV.4 What any language must give you

| Need | If the language has no tool for it |
| --- | --- |
| Hide everything except the public surface | The architecture test lists every import across a feature boundary and fails on any that does not go through the index. |
| A closed list of error kinds | One list of members, plus a test that every member maps to a wire problem type. |
| Values that cannot change after creation | No setters, plus a test that compares an object before and after every method. |
| One transaction around several saves | The unit port is the only way to save; a test fails on any save outside it. |
| No hidden global clock or random source | A banned-call list checked on every build (DM-01). |
| Import checks | An import scan in the build; do not trust the language to check. |

### XV.5 Starting a feature

Before step 1 of II-B, write the unit's scenario in the form of XIV.3: a row in the scenario table (trigger, unit and outside steps, order and rules, proof), a diagram of the happy path with its commit point, and one row in the failure table for every case. Then follow the steps of II-B in order; the folder in XV.1 is what the first step creates, using the Structure Contract's scaffold command. Each step ends with the check that says it is done.

