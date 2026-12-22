## Part XVI — Production incidents: unblock now, fix the cause, stop the class

A user is blocked in production. The real fix needs a release, and the user cannot wait for it. This part gives every common incident three answers, in this order: how to unblock the user now with data only and no deploy, which code change removes the cause, and which rule stops the whole class from coming back.

[DOM-008.01] **Two things this part refuses.** First, a hand-typed statement against the production database. It skips the aggregate version, so the next command either fails its compare-and-set or silently overwrites the fix; it writes no event, so read models, search stores and other features never learn of it; it writes no audit record; and no invariant checks it. A quick edit like that is how one incident becomes two. Second, the hope that failures stop. Outside systems, networks and people will keep failing. The goal is narrower and reachable: no incident needs a raw edit, and no class of incident happens twice.

### XVI.1 Rules

| Rule | Statement |
| --- | --- |
| DM-111 | Every incident is answered in three steps, in order: unblock, fix the cause, stop the class (XVI.2). An incident closes only when all three are recorded. |
| DM-112 | Unblocking uses a repair command (XVI.3) or an override, and never needs a deploy. A repair command is a normal command: one unit, a principal with the operator role, a reason and a ticket reference, the expected version, an audit record, an event and an idempotency key, with every invariant checked. |
| DM-113 | An override is data with a scope (tenant, resource or principal), a reason, a ticket reference and an expiry no later than core.override.max\_ttl. It may relax a limit, a rule row or a timeout. It never relaxes an invariant of Part XI, tenancy, audit or money conservation. An expired override is ignored, and an override still live when its root fix ships is removed. |
| DM-114 | Nobody types statements against the production store. When no repair command fits and a user is blocked, a break-glass data fix is allowed: a reviewed file kept with the feature's migrations (17), approved by core.breakglass.approvers people, that touches only named ids, is safe to run twice, runs in one transaction, raises each aggregate's version and writes its audit record and event. Every copy is reconciled after it (DM-106), and the same incident adds the missing repair command. |
| DM-115 | The root fix ships with the test that failed first and survives a revert (DM-108). The prevention step adds a row to Part X or Part XI and the alert that would have caught the problem before the user did. |

### XVI.2 How an incident runs

```text
INCIDENT   a user is blocked in production; the three steps run in this order
│
├── 1  UNBLOCK NOW            minutes · data only · no deploy
│   ├── a repair command fits?        run it (XVI.3); it is audited and versioned
│   ├── a limit or rule blocks?       grant an override with scope and expiry (RC-08)
│   ├── an outside system fails?      pause that step or port (RC-10); work waits, not fails
│   ├── none of these                 break-glass data fix (DM-114); never a typed statement
│   └── nothing in data can help      tell the user; run step 2 at once as a hotfix
│
├── 2  FIX THE CAUSE          next release · one role changes (XV.3)
│   ├── write the test that fails first, in the tier the incident's row names
│   ├── change the one role the row names, and nothing else
│   └── check that the fix survives a revert of the release (DM-108)
│
└── 3  STOP THE CLASS         before the incident is closed
    ├── apply the prevention pattern the row names (XVI.5)
    ├── add one row to Part X (edge case) or Part XI (invariant)
    ├── add the alert that would have caught it before the user did
    └── when the root fix ships, remove the override or retire the data fix
```

&#91;embedded content: one incident · three lanes · break-glass only when no repair command fits\]

### XVI.3 Repair commands: build them before go-live

These are the quick database fixes, made safe. Each one is as fast as an edit, because it changes data only, and each one keeps the system whole, because it runs as a normal command (DM-112). An operator runs it through the feature's normal entry point under the operator role; nobody holds write access to the production store. A repair command that does not exist on the day of the incident cannot be used, which is why they are built with the feature.

| ID | Command | What it does | Built in | Guard |
| --- | --- | --- | --- | --- |
| RC-01 | Force transition | moves one stuck resource to a state the machine allows for operators, usually a failure or terminal state, and starts its undo | machine 08 (operator row), rules 07 (authority) | only targets the machine lists for the operator role |
| RC-02 | Release reservation | frees one leaked reservation on a limit counter (DM-83) | the counter's machine 08 | only a reservation whose owning command has ended |
| RC-03 | Expire a lease | ends the lease of a dead attempt so the next retry takes over with the stored ids (S06) | idempotency record, kernel | only when the owning attempt is no longer running |
| RC-04 | Confirm outcome | settles a pending\_confirmation step as succeeded or failed (I-43) | workflow 09 | only after the operator asked the outside system by deterministic key; the answer is recorded |
| RC-05 | Retry undo or resolve | the two commands RollbackFailed accepts (DM-104) | machine 08 | only from RollbackFailed |
| RC-06 | Replay events | re-delivers parked or dead-lettered events | the consumer in lifecycle 16 | only after the cause is fixed; consumers drop repeats by eventId |
| RC-07 | Rebuild a copy | rebuilds one aggregate's copy in a read model or search store from the primary | reconciler in lifecycle 16 | the primary always wins (DM-106) |
| RC-08 | Grant override | a scoped, expiring exception to a limit, rule row or timeout (DM-113) | rules 07 reads the override records (types 04, migration 17) | never relaxes an invariant, tenancy, audit or money conservation |
| RC-09 | Re-publish | sends one outbox row again | outbox relay, kernel | consumers drop repeats by eventId |
| RC-10 | Pause or resume | stops a workflow kind or an outside port from starting new steps; running processes wait at their stored step | workflow runner and adapter read a pause record, kernel | nothing is lost; resume is a command too |

### XVI.4 The 46 incidents

Each row reads left to right in the order of XVI.2. Where no data change can help, the row says so plainly; the fix then ships as a hotfix.

**Group A · The user is blocked by a rule or a limit**

| ID | The user hits, and why | Unblock now, no deploy | Fix the cause | Stop the class |
| --- | --- | --- | --- | --- |
| PS-01 | "plan limit reached" although the contract allows more; the limit value is too low | RC-08: a limit override for that tenant, with expiry | read the limit from the plan record, not one shared value (rules 07) | P-04; `<feature>.rules.test` at the boundary; an alert before a tenant reaches its limit |
| PS-02 | 403 for an action the user's role should allow; a row is missing from the authority table | RC-08: a rule override for that principal and action, with expiry | add the missing row (rules 07) | P-04; a coverage test that decides every role and action cell |
| PS-03 | "quota full" although resources were deleted; a failed create kept its reservation | RC-02: release the leaked reservation | every failure path releases; the reservation has a timeout (DM-83) | P-02; DM-INV-38; failure injected after the reserve step |
| PS-04 | a fee or amount is computed wrongly and blocks the user | RC-08: override that one amount, with reason and approver | fix the money rule and its rounding parameter (DM-73) | P-04; boundary values in `<feature>.rules.test` |
| PS-05 | a valid input is refused with 400; the validator is too strict | none in data; give the user a valid alternative if one exists | relax the field rule in schema 03 as a hotfix | P-10; a property test that generates every valid value of the field |
| PS-06 | a rule meant to start on a date blocks users early; the time zone was wrong | RC-08: an override for the affected tenants until the start | an explicit time-zone value on the rule (DM-75) | P-04; the exact instant passed in in several zones |

**Group B · A resource is stuck**

| ID | The user hits, and why | Unblock now, no deploy | Fix the cause | Stop the class |
| --- | --- | --- | --- | --- |
| PS-07 | a cluster sits in Provisioning for hours and cannot be deleted; that state has no timeout | RC-01: force it to Failed, which starts its undo | add the timeout row and its parameter (DM-67) | P-01; DM-INV-29 checked over the machine table |
| PS-08 | delete gets 409 because a child is in a transitional state forever | RC-01 on the child, then retry the delete | the child's state gets a timeout; the parent's delete waits in a workflow instead of refusing | P-01; DM-INV-28 |
| PS-09 | shown as Failed but running in the outside system; an unknown outcome was treated as failure | RC-04: confirm it as succeeded | an unknown outcome goes to pending\_confirmation and asks by key (I-43) | P-03; DM-INV-54; a reply-lost test |
| PS-10 | every command on a resource gets 409; its process is in RollbackFailed | fix the outside cause, then RC-05 | make the failing undo step complete and idempotent | P-01; an alert when any process enters RollbackFailed |
| PS-11 | the retry answers "in progress" forever; the first attempt died holding its lease | RC-03: expire the lease; the retry takes over | the lease gets an expiry and a takeover path (S06) | P-02; crash injected while the lease is live |
| PS-12 | one click made two clusters; the outside call had no stable key | delete the duplicate with the normal delete command; RC-08 for any charge | derive the outside call's key from the stored ids (DM-80) | P-03; crash injected in `<feature>.integration.test` |

**Group C · An outside system fails**

| ID | The user hits, and why | Unblock now, no deploy | Fix the cause | Stop the class |
| --- | --- | --- | --- | --- |
| PS-13 | every provisioning fails; the provider changed its reply format | RC-10: pause that step so processes wait instead of failing | fix the translation in the adapter (11) | P-07; port conformance test on recorded replies |
| PS-14 | creates fail in one region; the provider region is down | RC-10 for that region; RC-08 to route elsewhere if the product allows it | region choice becomes a rule row (07); retry and backoff from XVI.7 | P-07; workflows resume from their stored step (DM-EC-29) |
| PS-15 | users get 504 although the provider is only slow | raise that port's timeout parameter | long work answers 202 with an operation resource instead of holding the request | P-07; adapter test with the real connection delayed |
| PS-16 | the next create fails with "name taken"; an undo left part of a network behind | remove the residue in the provider, then RC-05 or RC-04 | make that undo step complete and idempotent (09) | P-01; crash injected at every undo step; a reconciler that reports orphans in the provider |
| PS-17 | the user saw a failure, retried, and now has two; the provider succeeded but the reply was lost | RC-04 on the first, normal delete on the second | ask by key before any retry (I-43) | P-03; DM-INV-54 |
| PS-18 | every call to the provider fails; its credential expired | rotate the credential in configuration | read the expiry and alert on it | P-07; an alert before expiry; start-up fails closed on a missing credential |

**Group D · The data is wrong**

| ID | The user hits, and why | Unblock now, no deploy | Fix the cause | Stop the class |
| --- | --- | --- | --- | --- |
| PS-19 | every command on one record fails with 500; old data breaks an invariant added later | a repair command if one fits, else DM-114 for that record | a migration repairs every such record before the invariant is enforced (DM-EC-34) | P-05; DM-INV-77 alert on the invariant class |
| PS-20 | reads fail after a release; old records lack a new required field | revert the release (PS-42), or DM-114 to backfill | add the field with a default, backfill, require it in a later release (DM-108) | P-05; previous release on new data in the pipeline |
| PS-21 | the screen shows the old state, so the user retries; a read model missed an event | RC-07: rebuild that aggregate's copy | fix the consumer that dropped the event | P-06; lag alert core.sync.max\_lag; DM-INV-63 |
| PS-22 | a large number shows wrong; it lost precision on the way | none in data, the stored value is right | send it as a string on the wire (DM-74) | P-10; schema test beyond the safe range |
| PS-23 | lookups fail; one tenant has two records with the same natural key | RC-01 to close the duplicate, or DM-114 to merge | add a unique key on tenant and natural key, expand then contract | P-05; DM-EC-09 race test |
| PS-24 | lists time out for large tenants; the query has no fitting index | lower the page size parameter for that tenant | fix the named query (12) and add an index (17) | P-10; query timing in the load test against the owner's target |

**Group E · Slow, overloaded or conflicting**

| ID | The user hits, and why | Unblock now, no deploy | Fix the cause | Stop the class |
| --- | --- | --- | --- | --- |
| PS-25 | repeated VersionConflict on one shared resource; too many writers on one aggregate | raise core.cas.retry.max | split the hot aggregate or use a counter shape: a design change (XVI.6) | P-10; an alert on the conflict rate |
| PS-26 | everyone is slow; one tenant's batch floods the system | RC-08: lower that tenant's in-flight limit | apply the per-tenant limit at the entry (core.tenant.max\_inflight) | P-07; DM-INV-74 |
| PS-27 | intermittent 503 under load; units deadlock | none needed, 503 is retryable | a unit that is too big becomes a workflow (DM-105); lock order checked (DM-101) | P-08; DM-INV-43 crossing test |
| PS-28 | the provider stays down after it recovered; retries flood it | RC-10: pause the port, then resume | backoff with spread in the adapter's retry policy (XVI.7) | P-07; test with the real connection cut |
| PS-29 | a resource jumped to the wrong state; a timer fired twice | RC-01 back to the right state, if the second firing was not refused | a lease on the scheduler and an idempotent timeout command | P-02; DM-INV-79; a double-fire test |
| PS-30 | every command on one resource is slow; an inner collection keeps growing | set the collection maximum parameter so it stops growing | redesign the aggregate: a design change (XVI.6) | P-10; DM-30; an alert near the maximum |

**Group F · Events and copies**

| ID | The user hits, and why | Unblock now, no deploy | Fix the cause | Stop the class |
| --- | --- | --- | --- | --- |
| PS-31 | charged or notified twice; a consumer handled one event twice | RC-08 to credit the charge | record each eventId in the consumer's inbox (DM-INV-12) | P-06; a duplicate-delivery test |
| PS-32 | a downstream view never updates; an event is parked waiting for a missing version | RC-09 for the missing version; if it never existed, RC-06 with a recorded skip | find why the version was skipped, usually a write outside the unit | P-08; gap wait and alert (DM-82) |
| PS-33 | downstream work stops after a producer release; dead letters hold an unknown version | none until the upgrade ships; the letters are safe | add the upgrade for that version (types 04), then RC-06 | P-09; the release gate checks the support window |
| PS-34 | an integration waits for "cluster ready" that never came | RC-09: re-publish that outbox row | fix the relay fault | P-06; an alert on outbox row age |
| PS-35 | the state changed but nothing downstream knows; no event was written | a repair command that writes the missing event in a unit | move the write into the unit (service 06) | P-08; DM-INV-10; the architecture test forbids saves outside the unit |
| PS-36 | a consumer acts wrongly after the producer changed what a field means | RC-10 on the consumer, then RC-06 after the fix | a changed meaning is a new event version or name (DM-109) | P-09; schema compatibility check in the build |

**Group G · Access, tenancy and audit**

| ID | The user hits, and why | Unblock now, no deploy | Fix the cause | Stop the class |
| --- | --- | --- | --- | --- |
| PS-37 | a user sees another tenant's resource; a query lacks the tenant condition | RC-10 on that query's entry point at once; handle as a security incident | add the tenant condition in the adapter and row security in the store (DM-53) | P-08; a two-tenant conformance test |
| PS-38 | a revoked administrator's long process keeps running | the normal cancel command on that process | re-check authority at every workflow step (DM-INV-34) | P-01; a revoke-midway test |
| PS-39 | a secret appears in the logs | rotate the secret; purge under the Security and Observability contracts | add the field to the banned-field list | P-10; the architecture test scans for banned fields |
| PS-40 | an auditor finds a change with no audit record | none can create a true record afterwards; record the gap in the incident | write the audit record inside the unit (DM-INV-48) | P-08; a fault-injected test where the audit write fails |
| PS-41 | a user is locked out; the identity provider's role mapping is wrong | RC-08: a role override with expiry | fix the mapping rows (rules 07) | P-04; a mapping coverage test |

**Group H · Release and outage**

| ID | The user hits, and why | Unblock now, no deploy | Fix the cause | Stop the class |
| --- | --- | --- | --- | --- |
| PS-42 | a common flow breaks after a release | revert the release in git; the previous release reads the new data | fix forward with the failing test first | P-05; DM-INV-66 in the pipeline; a revert drill |
| PS-43 | some tenants fail; a migration stopped halfway | run the migration again | make the migration safe to run twice | P-05; DM-INV-67 |
| PS-44 | a wrong rule result blocks many users tonight | RC-08 for the affected scope | fix the rule row with its failing test first; review under DM-110 | P-04 |
| PS-45 | timeouts or limits misbehave; an owner set a wrong parameter value | change the parameter, recorded as a decision (I-C.6) | none, the code is right | P-04; parameter changes are reviewed; unset values fail closed |
| PS-46 | after an outage many commands have an unknown outcome | the reconciler asks by key; RC-04 for each one it cannot settle | none, this is the designed path (DM-80, I-43) | P-03; an outage drill |

### XVI.5 Stop the class: prevention patterns

A root fix removes one cause. A pattern removes the whole class, but only where it is applied, so every pattern names the check that proves it is applied everywhere.

| ID | Pattern | Stops | Held by |
| --- | --- | --- | --- |
| P-01 | Every waiting state has a timeout and an operator exit | PS-07, 08, 10, 16, 38 | DM-67, DM-INV-28, DM-INV-29; machine table check |
| P-02 | Every reservation, lease and lock expires | PS-03, 11, 29 | DM-83, DM-INV-38, DM-INV-79 |
| P-03 | Every outside call carries a key from the stored ids; an unknown outcome is asked, never repeated | PS-09, 12, 17, 46 | DM-80, I-43, DM-INV-54 |
| P-04 | Every limit, rule and parameter is data with an override path | PS-01, 02, 04, 06, 41, 44, 45 | rules 07, DM-113, A.1 |
| P-05 | Every data change is expand then contract; no required field without a default | PS-19, 20, 23, 42, 43 | DM-108, DM-INV-66, DM-INV-67 |
| P-06 | Every copy has a reconciler, a lag alert and an inbox | PS-21, 31, 34 | DM-106, DM-INV-12, DM-INV-57 |
| P-07 | Every outside dependency has a pause switch, a timeout, backoff and an expiry alert | PS-13, 14, 15, 18, 26, 28 | RC-10, XVI.7 |
| P-08 | Every write goes through the unit; the architecture test forbids any other | PS-27, 32, 35, 37, 40 | DM-102, DM-INV-10, DM-INV-48 |
| P-09 | Every event change is a new version; a meaning never changes | PS-33, 36 | DM-109, DM-INV-70 |
| P-10 | Every invariant class and every hot path has a test and an alert | PS-05, 22, 24, 25, 30, 39 | DM-54, DM-INV-77, DM-115 |

### XVI.6 Causes that need a design change

Some causes have no data fix and no one-role fix. Each needs a decision record (I-C.6) and the owner's decision before work starts.

| ID | Cause | Why | What to do |
| --- | --- | --- | --- |
| D-1 | the aggregate boundary is wrong: facts that must change together live apart, or one aggregate has grown too large | every command and event of both aggregates depends on it | a decision record, then a migration in expand and contract steps |
| D-2 | the defect is in the kernel | every feature inherits it | a kernel release, with every feature's replay and conformance tests run before it ships |
| D-3 | the tenant key or the idempotency key must change shape | every stored record and response carries it | a new key beside the old for core.release.revert\_depth releases, then retirement |
| D-4 | one command must change data that two features own, atomically | no unit spans two features (Structure X-09) | a saga with stored undo steps (DM-103), or merge the features if the coupling is constant |

### XVI.7 Parameters this part needs

| Parameter | Meaning | Value | Source |
| --- | --- | --- | --- |
| `<feature>.<port>.timeout` | longest wait for one call to an outside system | the port's `timeout.request` in `integrations.yml`; one parameter, not two | Measurement M-42, nested by M-45 |
| `<feature>.<port>.retry.max` | how often a failed outside call is repeated | the port's `retry.max_attempts` in `integrations.yml`, at most `retry.max_attempts_cap` | Measurement M-55; Harmonization H-40 |
| `<feature>.<port>.backoff` | the wait rule between repeats | the port's `retry.backoff`: full-jitter exponential | Measurement M-54, base from M-56 |
| core.override.max\_ttl | the longest an override may live (DM-113) | until its incident closes, and never past `policy.break_glass.follow_up_deadline` | Integration Contract 0.5 rule 8 [DOM-008.02] |
| core.breakglass.approvers | how many people approve a break-glass data fix (DM-114) | 2: the requester plus one named approver from the on-call leadership rotation who is not the author | Integration Contract 0.5 rules 5 and 8 |

These belong in A.1. Until the owner sets them, the checks that read them fail closed.

### XVI.8 Edits this part needs in other contracts (applied: Structure V.9, Security Part XXVIII, Observability Part XII-A, Testing TS-22)

| Contract | Change | Why |
| --- | --- | --- |
| Package & Feature Structure v3.0 | name where the override records and the operator entry point live in a feature | RC-01 to RC-10 must fit the closed set of roles [DOM-008.03] |
| Security Contract | define the operator role, the approval rule of DM-114 and secret rotation | repair commands act with elevated authority |
| Observability Contract v4.0 | define the incident record and the alerts of P-01 to P-10 | DM-111 closes an incident on recorded steps |
| Testing Contract 3.0 | add crash injection at every undo step and previous release on new data | P-01 and P-05 name these tests |

