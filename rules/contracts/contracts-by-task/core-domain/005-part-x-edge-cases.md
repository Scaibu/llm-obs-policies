## Part X — Edge cases

[DOM-005.01] Seventy cases in twelve groups: six follow the lens families of I-A.2, one covers the command boundary and five cover production failures. Each case states what must happen and which test proves it. A feature adds its own cases in the same shape, numbered after these.

&#91;embedded content: where a crash can land in a command · before or after the commit point\]

[DOM-005.02] A crash on either side of the commit point has a decided result. The groups below are tables: each row is one case, with the result that must hold and the test that proves it.

**Group A · Input and values**

| ID | Situation | Expected result | Proof |
| --- | --- | --- | --- |
| DM-EC-01 | a field is absent in a partial update | the field stays unchanged; it is never cleared (DM-28) | `<feature>.schema.test`, `<feature>.machine.test` |
| DM-EC-02 | a field is null in a partial update | cleared if optional; 400 VALIDATION\_FAILED if required | `<feature>.schema.test` |
| DM-EC-03 | a value sits exactly at its declared maximum | accepted; one past it gets 400 VALIDATION\_FAILED | `<feature>.schema.test` |
| DM-EC-04 | two currencies meet in one operation | the money operation refuses; the request gets 400 | `<feature>.schema.test`, `<feature>.rules.test` |
| DM-EC-05 | an integer beyond the JSON safe range | travels as a string and parses exactly (DM-74) | `<feature>.schema.test` |
| DM-EC-06 | an id of the wrong kind is passed | rejected before the code runs (DM-29) | `<feature>.architecture.test` |

**Group B · Identity and tenancy**

| ID | Situation | Expected result | Proof |
| --- | --- | --- | --- |
| DM-EC-07 | the resource exists in another tenant | 404 NOT\_FOUND, identical to a missing resource | `<feature>.integration.test` |
| DM-EC-08 | the same natural key in two tenants | both are allowed | `<feature>.integration.test` |
| DM-EC-09 | the same natural key twice in one tenant, at once | one wins; the other gets 409 DUPLICATE\_RESOURCE | `<feature>.integration.test` |
| DM-EC-10 | permission is removed during a long process | the next workflow step re-checks and stops | `<feature>.workflow.test` |
| DM-EC-11 | a command tries to change tenantId | no command carries it; the field is rejected, 400 | `<feature>.schema.test` |
| DM-EC-12 | an id is requested after its resource was purged | 404 NOT\_FOUND after purge, ids are never reused (DM-76); before purge the terminal state answers 409 (DM-EC-13) | `<feature>.repository.conformance.test` |

**Group C · State and lifecycle**

| ID | Situation | Expected result | Proof |
| --- | --- | --- | --- |
| DM-EC-13 | a command arrives in a terminal state | 409 STATE\_CONFLICT (DM-63) | `<feature>.machine.test` |
| DM-EC-14 | a command repeats into the state it reached | no-op success or 409, as the command declares (DM-69) | `<feature>.machine.test` |
| DM-EC-15 | a waiting state passes its timeout | the scheduler sends the timeout command (DM-67) | `<feature>.machine.test`, `<feature>.workflow.test` |
| DM-EC-16 | Complete and Fail race on one resource | one wins; the other re-reads and gets 409 | `<feature>.integration.test` |
| DM-EC-17 | an update sets the values already there | no version bump, no event (DM-45) | `<feature>.machine.test` |
| DM-EC-18 | an event refers to a state already passed | at or below the last applied version: ignored and counted; one past it: applied; further ahead: parked, then dead-lettered after the wait limit (DM-82) | `<feature>.events-handler.test` |

**Group D · Time**

| ID | Situation | Expected result | Proof |
| --- | --- | --- | --- |
| DM-EC-19 | a request arrives after its deadline | 504 at API step 1; the domain never runs | API Contract tests |
| DM-EC-20 | a time rule is checked at its exact boundary | the rule states inclusive or exclusive; tested at the instant | `<feature>.rules.test` |
| DM-EC-21 | the clock moves backward between commands | order comes from version, never from time (DM-24) | `<feature>.machine.test` |
| DM-EC-22 | one command spans a time boundary | one instant for the whole command (DM-48) | `<feature>.machine.test` |
| DM-EC-23 | a local-time rule meets a daylight-saving change | an explicit time-zone value decides (DM-75) | `<feature>.rules.test` |
| DM-EC-24 | the scheduler fires the same timeout twice | the second finds the state moved: no-op or 409 | `<feature>.machine.test` |

**Group E · Repetition, order and failure**

| ID | Situation | Expected result | Proof |
| --- | --- | --- | --- |
| DM-EC-25 | a request is retried with the same key | same ids, stored response replayed (DM-27) | `<feature>.integration.test` |
| DM-EC-26 | the same event is delivered twice | the inbox drops the second copy | `<feature>.events-handler.test` |
| DM-EC-27 | events arrive out of order | applied by aggregateVersion; gaps wait or park | `<feature>.events-handler.test` |
| DM-EC-28 | the process dies after commit, before reply | state and event are both stored; the retry replays | `<feature>.integration.test` |
| DM-EC-29 | the process dies between saga steps | the workflow resumes from its stored step | `<feature>.workflow.test` |
| DM-EC-30 | a remote call times out after its effect began | pending\_confirmation, then reconcile (I-43) | `<feature>.workflow.test` |

**Group F · Limits and evolution**

| ID | Situation | Expected result | Proof |
| --- | --- | --- | --- |
| DM-EC-31 | an inner collection is at its maximum | adding one more gets 422 PLAN\_LIMIT\_REACHED (DM-30) | `<feature>.machine.test` |
| DM-EC-32 | two creates race for the last unit of a limit | never exceeded: the counter aggregate reserves one unit per command (DM-83); the loser gets 422 PLAN\_LIMIT\_REACHED | `<feature>.integration.test` |
| DM-EC-33 | an old event schema version arrives | upgraded if still supported, else dead letter | `<feature>.events-handler.test` |
| DM-EC-34 | stored data predates a new invariant | a migration repairs it before the check is enforced | `<feature>.integration.test` |
| DM-EC-35 | a state is renamed | data migration plus a new event version (DM-68) | `<feature>.integration.test` |
| DM-EC-36 | a new DomainError member is added | the mapping test fails until it has a problem type | `<feature>.schema.test` |

**Group G · Command boundary**

| ID | Situation | Expected result | Proof |
| --- | --- | --- | --- |
| DM-EC-37 | a remote fact is needed and the remote system is down | 503 only after checks 1 to 4 pass; 404, 403, 412 and 409 still win (DM-42) | `<feature>.integration.test` |
| DM-EC-38 | a retry after a crash before commit | same reserved ids; the effect is applied once (DM-80) | `<feature>.integration.test` |
| DM-EC-39 | the deadline expires before commit | roll back, nothing stored, 504 DEADLINE\_EXCEEDED (DM-39) | `<feature>.integration.test` |
| DM-EC-40 | a timer or consumer acts with no declared principal | rejected before the domain runs (DM-38) | `<feature>.architecture.test` |

**Group H · Atomic unit and rollback**

| ID | Situation | Expected result | Proof |
| --- | --- | --- | --- |
| DM-EC-41 | the process dies after every write and before commit | nothing is visible; the retry runs the whole unit again (DM-102) | `<feature>.integration.test`, crash injected |
| DM-EC-42 | the process dies after commit and before the response | the retry replays the stored response; no second effect (DM-80) | `<feature>.integration.test`, crash injected |
| DM-EC-43 | the invariant of the last aggregate in a unit fails | every earlier aggregate in the unit rolls back too (DM-102) | `<feature>.integration.test` |
| DM-EC-44 | two units touch the same aggregates in opposite order | fixed lock order prevents it (DM-101); a deadlock the store still reports maps to 503, retryable | `<feature>.integration.test` |
| DM-EC-45 | a unit would exceed its declared maximum of aggregates | rejected before any write; the work becomes a workflow (DM-105) | `<feature>.integration.test` |
| DM-EC-46 | the outbox write fails after the aggregate writes succeeded | the aggregates roll back with it; no change without its event (DM-INV-10) | `<feature>.integration.test`, fault injected |

**Group I · Undo and sagas**

| ID | Situation | Expected result | Proof |
| --- | --- | --- | --- |
| DM-EC-47 | step 3 of 4 fails after steps 1 and 2 are done | undo 2, then undo 1, in reverse; the process ends Undone (DM-103) | `<feature>.workflow.test` |
| DM-EC-48 | an undo step times out | retried up to core.undo.retry.max; then RollbackFailed (DM-104) | `<feature>.workflow.test` |
| DM-EC-49 | the process dies in the middle of an undo | it resumes from the stored step; undo is idempotent | `<feature>.workflow.test`, crash injected |
| DM-EC-50 | an undo runs for a step whose effect never happened | a no-op that reports success | `<feature>.workflow.test` |
| DM-EC-51 | the remote system did the work and the reply was lost | pending\_confirmation; ask by deterministic key; never a second effect (I-43) | `<feature>.workflow.test` |
| DM-EC-52 | the user cancels while a process is running | the cancel is a command; the machine decides; completed steps are undone | `<feature>.machine.test`, `<feature>.workflow.test` |

**Group J · Concurrency and order**

| ID | Situation | Expected result | Proof |
| --- | --- | --- | --- |
| DM-EC-53 | two commands hit one aggregate at the same instant | compare-and-set at commit lets one win; the loser gets VersionConflict (DM-24) | `<feature>.repository.conformance.test` |
| DM-EC-54 | a command arrives while a process holds the aggregate in a transitional state | the machine answers 409 STATE\_CONFLICT (Part VI) | `<feature>.machine.test` |
| DM-EC-55 | a timer fires at the same moment as a user command | both are commands; the version decides which goes first | `<feature>.integration.test` |
| DM-EC-56 | a client edits from a version another client already changed | VersionConflict; the client re-reads and decides again (DM-46) | `<feature>.integration.test` |
| DM-EC-57 | events of two aggregates reach a consumer in swapped order | each aggregate is applied by its own version; no order across aggregates is assumed (DM-82) | `<feature>.events-handler.test` |
| DM-EC-58 | the clock moves backwards between an attempt and its retry | time is read again (DM-48); a negative interval never expires anything; counted and alerted | `<feature>.machine.test`, explicit instants |

**Group K · Data sync and release**

| ID | Situation | Expected result | Proof |
| --- | --- | --- | --- |
| DM-EC-59 | a read model misses one event | lag alert; reconciliation repairs it from the primary (DM-106) | `<feature>.events-handler.test` |
| DM-EC-60 | two stores disagree on the version of one aggregate | the primary wins; the other store is rebuilt, never the reverse (DM-106) | `<feature>.integration.test` |
| DM-EC-61 | a release writes a new field and is then reverted | the previous release reads the data, ignores the field and keeps it on write (DM-107, DM-108) | `<feature>.integration.test`, previous release on new data |
| DM-EC-62 | a migration is stopped halfway | every step is additive and safe to run twice; both releases work on either state (DM-108) | `<feature>.integration.test` |
| DM-EC-63 | an event carries fields the consumer does not know | accepted, ignored, passed on unchanged (DM-107) | `<feature>.events-handler.test` |
| DM-EC-64 | a replica lags just after a command | the command read the primary (DM-35); a query states the staleness it accepts | `<feature>.repository.conformance.test` |

**Group L · Tenants, security and operations**

| ID | Situation | Expected result | Proof |
| --- | --- | --- | --- |
| DM-EC-65 | a tenant is deleted while its commands are in flight | new commands are rejected; in-flight processes are undone | `<feature>.integration.test`, `<feature>.workflow.test` |
| DM-EC-66 | one tenant sends far more commands than the others | a declared per-tenant limit slows it; other tenants are unaffected (core.tenant.max\_inflight) | `<feature>.integration.test` |
| DM-EC-67 | a principal is revoked in the middle of a process | the next step's authority check fails; the process undoes itself (DM-38) | `<feature>.workflow.test` |
| DM-EC-68 | an id of another tenant is guessed | 404 NOT\_FOUND, the same as an id that does not exist (DM-53) | `<feature>.integration.test` |
| DM-EC-69 | a secret value reaches an error, log, event or trace | blocked at the boundary by the banned-field list; the build fails | `<feature>.architecture.test` |
| DM-EC-70 | the audit record cannot be written | the whole unit rolls back; no change exists without its record (DM-102) | `<feature>.integration.test`, fault injected |

**Group M · Seams with the harmonized error and retry rules**

| ID | Situation | Expected result | Proof |
| --- | --- | --- | --- |
| DM-EC-71 | a command carrying the client's If-Match version hits `VersionConflict` at commit | no DM-46 re-run against the new version: the expected version stays the client's, so the re-run (if any) fails again and the API answers 412; re-running with the freshly read version would apply the change to a state the client never saw (lost update). DM-46 re-runs only commands with no client-supplied version | `<feature>.integration.test`, two writers on one If-Match |
| DM-EC-72 | `core.cas.retry.max` re-runs are spent on a command with no client-supplied version | the command ends with `VersionConflict` tagged `conflict`: 409 at the API, `retry` then `escalate` in a step (H-31); never 500, never a write without the version check | `<feature>.integration.test`, conflict forced on every attempt |

