# Production Incident Runbook: Fix End-User Problems With What Exists

Dec 5, 2026 · @Chief

## Scope and rules

This runbook fixes an end user's problem in production using only what already exists: no code change, no deploy, and nothing existing is edited. The only things it asks you to add are a prepared fix file and an incident record.

| Rule | Statement |
| --- | --- |
| R1 | Zero code changes. The running system is not modified. A fix is a command that already exists, a value the system already reads, a step in an outside system, a revert in source control, or a prepared data fix. |
| R2 | Additions only. Nothing existing is renamed, rewritten or removed. What you add is a fix file and an incident record, kept beside the feature's existing migrations. |
| R3 | Safest lever first. Use the first lever of the ladder in section 2 that solves the user's problem, and stop there. |
| R4 | No statement is ever typed against the production store. A data fix is a prepared file, approved by a second person, run once, in one transaction. |
| R5 | Every fix is recorded and handed to the root-fix track, so the same problem is not fixed by hand twice. |

The five levers that exist today:

| Lever | What it is | Changes code |
| --- | --- | --- |
| L1 | A normal command of the product: retry, cancel, delete, re-create, update | no |
| L2 | A configuration value the system already reads | no |
| L3 | The outside system's own console or interface | no |
| L4 | A revert of the release in source control | no, it restores the previous release |
| L5 | A prepared data fix: a reviewed file that changes named records | no, it is added, not edited |

This runbook follows the Core Domain Contract, Part XVI (DM-111 to DM-115). It adds no rule to that contract and contradicts none of it.

## The decision ladder: safest lever first, with a tree and a diagram

Walk down the ladder one step at a time. Stop at the first lever that unblocks the user.

```
USER BLOCKED
|
+-- L1  normal command (retry, cancel, delete, re-create, update)
|     +-- worked ............ STOP, record it
|     +-- refused or absent . go down
|
+-- L2  configuration value the system already reads
|     +-- worked ............ STOP, record it
|     +-- not the cause ..... go down
|
+-- L3  outside system's own console
|     +-- states agree ...... go down
|     +-- states differ ..... fix there, then L1 again
|
+-- L4  revert the release in source control
|     +-- a release caused it  revert, then L1 again
|     +-- not release-related  go down
|
+-- L5  prepared data fix (reviewed file, named records)
      +-- only after L1 to L4 were tried or cannot help
      +-- then hand over to the root fix
```

&#91;embedded content: decision ladder · 5 levers, safest first\]

Each arrow means the lever above was tried and could not unblock the user. L5 is the only lever that touches records directly, so it is the last.

## Triage: seven questions pick the lever

Answer these before touching anything. The answers say how wide the problem is, where it started, and which lever to try first.

| # | Question | If yes | If no |
| --- | --- | --- | --- |
| 1 | Is the user blocked now, not only annoyed? | continue with this runbook | give a workaround and take the root fix through the normal release |
| 2 | Are many users or tenants affected, not one? | suspect a release, a value or an outside system: L4, L2, L3 first | suspect one record: L1, then L5 |
| 3 | Did it start right after a release? | L4: revert the release | go on to question 4 |
| 4 | Did it start right after a configuration change? | L2: put the old value back | go on to question 5 |
| 5 | Does the failing step call an outside system, and is that system degraded, expired or changed? | L3: use its console, rotate the credential, pick another region if the product allows it | the cause is in our data or process |
| 6 | Could another tenant's data be seen, or a secret leaked? | stop here: run this as a security incident, close the access first (L4 or L2), and do not repair by data | go on to question 7 |
| 7 | Does the fix touch money, billing or an audit record? | an owner and an approver decide before any change | proceed |

Write down, before the first change: who is affected, the ids of the records, the exact error the user saw, the time it started, and the answers above. A fix without these cannot be reviewed or undone.

## Symptom to fix: 37 problems, existing levers only

Each row applies only if the lever it names exists in your product today. If it does not, go to the next lever of section 2. A row that says "none in data" has no fix without a code change; tell the user and take the cause through the normal release.

**A. The user is blocked by a rule or a limit**

| Symptom and likely cause | Fix with what exists | Lever | Do not |
| --- | --- | --- | --- |
| "Plan limit reached" although the contract allows more: the limit for that tenant is too low | change that tenant's limit where the system reads it: a configuration value (L2) or the tenant's plan record (L5) | L2 or L5 | raise a shared limit to fix one tenant |
| 403 on an action the user's role should allow: a permission or role mapping is missing | add that one permission or role mapping for that user or role, with an end date in the record | L2 or L5 | grant a wider role than the action needs |
| "Quota full" although resources were deleted: a failed create kept its reservation | lower that counter by exactly the leaked amount, with the evidence of the failed create | L5 | reset the counter to a guessed value |
| A fee or amount is computed wrongly and blocks the user | none in data; an owner may approve a one-off correction through the billing process | none | edit the stored amount by hand |
| A valid input is refused with 400: the validator is too strict | none in data; give the user a valid alternative | none |  |
| A rule that should start on a date blocks users early | none in data; if the date or zone is a configuration value, correct it | L2 |  |

**B. A resource is stuck**

| Symptom and likely cause | Fix with what exists | Lever | Do not |
| --- | --- | --- | --- |
| A resource sits in a pending state for hours: its step never finished | try cancel or delete (L1); if refused, ask the outside system for the real state (L3); if it is done there, record success; if it does not exist there, move the record to its failure state (L5) | L1, L3, L5 | set a state the product does not define |
| Delete is refused with 409 because a child is stuck | fix the child first by the same steps, then repeat the delete | L1, L5 | delete the parent by data and leave the child |
| Shown as Failed but running in the outside system: an unknown outcome was treated as failure | confirm in the outside system, then set the record to match it | L3, L5 | retry the create |
| The retry answers "in progress" forever: a dead attempt holds its lock | wait for the lock to expire if the product has an expiry; else end that one lock record, only when no attempt is running | L5 | end a lock whose attempt is still running |
| One click made two resources: the outside call had no stable key | delete the duplicate with the normal delete; correct any charge through billing | L1 | delete without writing the ids down |
| Every command on a resource gets 409: its undo failed and it is held | clear the outside residue (L3), then use the retry-undo or resolve command if it exists (L1); else mark it resolved with the evidence (L5) | L1, L3, L5 | mark it resolved while residue remains |

**C. An outside system fails**

| Symptom and likely cause | Fix with what exists | Lever | Do not |
| --- | --- | --- | --- |
| Every provisioning fails after the provider changed something | read the provider's status and notices (L3); if the product has a pause value, pause new requests (L2); tell users | L3, L2 | retry in a loop |
| Creates fail in one region: that region is down | use the provider's console to confirm; if the product lets a tenant pick another region, offer it | L3, L1 | move data between regions by hand |
| Users get 504 although the provider is only slow | raise that call's timeout value if it is configurable | L2 | raise it past what the provider documents |
| The next create fails "name taken": an undo left residue | remove the residue in the provider by its id, then repeat the create | L3, L1 | remove anything you did not list first |
| Every provider call fails: its credential expired | rotate the credential in configuration and in the provider | L2, L3 | paste a secret into a ticket or chat |

**D. The data is wrong**

| Symptom and likely cause | Fix with what exists | Lever | Do not |
| --- | --- | --- | --- |
| Every command on one record fails with 500: old data breaks a later rule | correct that record to a value the rule allows, with its before-image kept | L5 | change the rule's expectation |
| Reads fail after a release: old records lack a new required field | revert the release; the previous release must read the data; if it cannot, backfill the field with its default | L4, then L5 | drop the new field's column |
| The screen shows old state, so the user retries: a read copy or search copy is behind | use the existing rebuild or reindex for that record; if none exists, tell the user and wait for the next sync | L1 | edit the copy by hand: the next sync overwrites it |
| Two records share one natural key in a tenant: lookups fail | close the duplicate with the normal delete; if blocked, mark it deleted by a prepared fix | L1, L5 | merge field by field in the production store |
| A large number shows wrong: it lost precision on the wire | none in data; the stored value is right; read it through another view | none | overwrite the stored value |
| Lists time out for large tenants | lower the page size for that tenant if configurable; ask the user to filter | L2 | add an index by hand in production |

**E. Slow, overloaded or conflicting**

| Symptom and likely cause | Fix with what exists | Lever | Do not |
| --- | --- | --- | --- |
| Repeated version conflicts on one shared resource | raise the retry limit if configurable; ask users to take turns | L2 |  |
| One tenant's batch slows everyone | lower that tenant's concurrency or rate value if one exists | L2 | block the tenant without telling them |
| A timer fired twice and a resource jumped state | set it back to the right state only if the second firing was not refused | L5 |  |

**F. Events and copies**

| Symptom and likely cause | Fix with what exists | Lever | Do not |
| --- | --- | --- | --- |
| Charged or notified twice: a consumer handled one event twice | credit or apologise through the billing or messaging process | none | delete events |
| A downstream view never updates: an event is parked | use the existing re-publish or replay for that event; if none exists, tell the user and wait | L1 | write the missing event by hand outside a prepared fix |
| An integration waits for an event that was never sent | re-publish that one event if the product can; else a prepared fix that copies the shape of an existing event row | L1 or L5 | invent the event's shape |

**G. Access, tenancy and audit**

| Symptom and likely cause | Fix with what exists | Lever | Do not |
| --- | --- | --- | --- |
| A user sees another tenant's data | security incident: close the access first, by revert or by a configuration value; then investigate | L4 or L2 | repair data before the access is closed |
| A revoked administrator's long process keeps running | cancel the process with the normal command and remove the access | L1 |  |
| A secret appears in the logs | rotate the secret; handle the logs under the Security and Observability contracts | L2 |  |
| A user is locked out: a role mapping from the identity provider is wrong | fix the mapping where the system reads it, with an end date if it is temporary | L2 or L5 | add the user to an administrator role |

**H. Release and outage**

| Symptom and likely cause | Fix with what exists | Lever | Do not |
| --- | --- | --- | --- |
| A common flow breaks after a release | revert the release in source control | L4 | fix forward under pressure without a test |
| A migration stopped halfway | run it again only if it is written to be safe twice; otherwise stop and ask the owner | L4 or none | edit the half-migrated tables by hand |
| An owner set a wrong parameter value | put the previous value back and record the decision | L2 |  |
| After an outage many commands have an unknown outcome | for each one, ask the outside system by its key (L3), then set the record to match (L5) | L3, L5 | retry them all blindly |

## The quick database fix, made safe (L5)

When the user cannot wait and no other lever works, change the data. Do it as a prepared fix file that is reviewed, run once and verifiable, never as a statement typed into the production store. The file does what a raw edit forgets, listed in section 6.

| Step | Who | What | Done when |
| --- | --- | --- | --- |
| 1 | operator | Prove the need: levers L1 to L4 were tried or cannot help, and the user is blocked | the incident record says why |
| 2 | operator | Name the records: every id, one by one, with its tenant. No pattern, no "all that match" | the list is written and counted |
| 3 | operator | Take before-images: save the current value of every field to change, with its version and the time | the before-images are stored with the incident |
| 4 | operator | Write the fix file in the layout below | the file exists |
| 5 | operator | Write the undo file: it restores the before-images by the same rules | the undo file exists |
| 6 | operator | Dry run: run the fix in a transaction that is rolled back, or on a copy of production data, and compare the result with the plan | counts and values match |
| 7 | approver | Review the file, the ids and the dry run; approve in the record. The approver is a different person from the author | core.breakglass.approvers people approved |
| 8 | operator | Run once, in one transaction, only against the named ids | the run reports the same count as the list |
| 9 | operator | Verify through the product, not the store: let the user repeat the action, and check the new version, the audit record and the event | the user is unblocked and all three exist |
| 10 | operator | Reconcile copies: confirm every read copy and search copy shows the new state; if one does not, use the existing rebuild | no copy disagrees with the primary |
| 11 | operator | Keep the fix file, the undo file and the before-images with the incident, beside the feature's migrations | the record is closed (section 7) |

The layout of every fix file:

```text
FIX FILE   one incident, one file, written before it is run
│
├── header      incident id · ticket · author · approvers · date · the user's problem in one line
│
├── scope       the exact ids, each with its tenant; the count; nothing matched by pattern
│
├── guard       for each id: the record is still in the expected state and at the expected version
│               if any id differs, the whole file stops and changes nothing
│
├── change      field by field: old value → new value, for every id
│               only fields named here are touched; ids, tenant and creation time are never touched
│
├── bookkeeping for each changed record
│   ├── version       raised by exactly one, never lowered or reused
│   ├── updated by    the operator's own principal, never a shared account
│   ├── audit record  who, what, why, ticket, before and after
│   └── event row     the same shape the product writes for this kind of change; copy an existing row
│
├── one transaction   all of the above commit together or not at all
│
├── verify      what to read back, through the product, and what each read must show
│
└── undo        the undo file's name; it restores the before-images under the same guard
```

Never in a fix file: a deleted row (use the product's deleted state), a changed id or tenant, a lowered version, an edited audit record, a money change without an owner's approval, and more records than core.fix.max\_records.

## What a raw edit skips, and what the fix file does instead

A typed edit changes the value and nothing around it. Each row is something the product does on every normal change, and what the fix file must do by hand because it bypasses the product.

| The raw edit skips | What goes wrong | The fix file does | Check |
| --- | --- | --- | --- |
| The record's version | the user's next command fails its version check, or silently overwrites the fix | raises the version by exactly one | new version is the old one plus one |
| Updated-at and updated-by | audits, sync and support cannot tell the record changed, or who changed it | sets both, with the operator's own principal | both fields show the operator and the run time |
| The audit record | nobody can say who changed what, or why | writes the audit record in the same transaction | the audit record exists and names the ticket |
| The event for the change | read copies, search, and other features never learn of it and stay wrong | writes an event row of the shape the product writes for that change | every consumer shows the new state |
| The stored idempotency response | a retry of the original request replays an answer that contradicts the fix | leaves it untouched; the user repeats the action as a new request | the repeated action succeeds |
| Read and search copies | screens keep showing the old state | reconciles each copy after the run, using the existing rebuild | no copy disagrees with the primary |
| Caches | the old value is still served | clears the cache for those ids by the existing means | a fresh read shows the new value |
| The product's own rules | the store accepts a value the product forbids, and the next command fails with 500 | changes only to values the product allows, and verifies through the product | the product accepts the next normal command |
| Tenant scoping | a fix aimed at one tenant touches another | lists each id with its tenant and puts the tenant in the guard | the run touched only listed ids |
| The outside system's state | the store says done, the outside system says not | checks the outside system first (L3) and writes only what it shows | the outside state and the record agree |
| A user acting at the same moment | the fix overwrites a change made a second earlier | guards on the version and runs in one transaction | a guard failure changes nothing |

## After the fix: close the incident and hand over the root fix

The user is unblocked, but the cause is still in the product. The incident closes only when the record below is complete and the root fix has an owner (Core Domain Contract, DM-111).

| Record field | Content |
| --- | --- |
| Who and how many | affected users or tenants, and the ids |
| What the user saw | the exact error and the time it started |
| Triage answers | the seven answers of section 3 |
| Lever used | L1 to L5, and why the safer ones did not work |
| Fix file | its name, the approvers, the run time, the count of records changed |
| Before-images and undo file | where they are kept |
| Verification | what the user did, and what the version, audit record and event showed |
| Root cause | in one sentence, when known |
| Root-fix owner | who ships the real fix, through the normal release |

Three things then happen, in this order:

1. **Root fix.** The owner writes the test that failed first, changes the one place the cause lives, and checks the fix survives a revert (Core Domain Contract, Part XVI, DM-115).
2. **Stop the class.** One row is added to the edge cases or invariants so the same kind of problem is caught before a user meets it, together with the alert that would have fired first.
3. **Retire the fix.** When the root fix ships, any override, pause value or temporary permission set during the incident is removed, and the record is marked closed.

A second occurrence of the same symptom is not handled with another fix file. It goes to the root-fix owner as overdue, because a repeated hand fix is a defect that is being paid for each time.

## Many users at once: fixing at scale without changing code

The rules do not change when thousands of users are hit: levers L1 to L5, nothing edited by hand, nothing outside a reviewed file. What changes is the order. At scale the first job is to stop the damage from growing, the second is to fix a small group and prove it, and only then the rest.

**The four scale moves**

| Move | Goal | Uses | Do not |
| --- | --- | --- | --- |
| 1. Contain | stop new users joining the affected group | L2 pause, throttle or limit values; L4 revert if a release started it | wait for the full cause before pausing |
| 2. Size it | list exactly who is affected, as ids, by tenant | a read-only list from the product's own list or search views, saved as the incident's affected list | guess the group from a symptom; fix "everyone like this" |
| 3. Fix a few first | prove the fix on a small, chosen group | L1 commands, or an L5 fix file limited to the canary group | start with the largest tenant, or with everyone |
| 4. Fix in waves | cover the rest, stopping the moment results differ | the same command or fix file, in waves, with a check after each | run all waves at once to save time |

**Wave plan, as a tree**

```
INCIDENT AFFECTS MANY USERS
|
+-- CONTAIN
|     +-- pause or throttle the cause (L2)
|     +-- revert the release if it started this (L4)
|     +-- tell users and support what to expect
|
+-- SIZE
|     +-- build the affected list: ids, tenant, state, version
|     +-- split by tenant, never mix tenants in one wave
|     +-- remove users who already recovered by themselves
|
+-- CANARY WAVE
|     +-- small group, picked to be typical, with owner consent where required
|     +-- run the fix
|     +-- verify: record, copies, events, user can continue
|     +-- any mismatch ...... STOP, undo the wave, review
|
+-- NEXT WAVES (repeat)
|     +-- run the fix on the next group
|     +-- verify the same checks
|     +-- error count above the stop limit ... STOP, undo the wave
|     +-- pause between waves so downstream systems keep up
|
+-- RECONCILE
      +-- re-read the affected list; every id is fixed, skipped with a reason, or still open
      +-- hand the cause and the open ids to the root-fix track
```

**Problems that appear only at scale, and the lever that answers each**

| Large-scale problem | Fix with what exists | Lever | Do not |
| --- | --- | --- | --- |
| A release broke one step for every new request | revert the release, then repair the records already hurt in waves | L4, then L1 or L5 | repair records before the revert; new ones keep arriving |
| Many requests stuck behind one slow or down outside system | lower the concurrency or pause intake using the value the system already reads; check the outside console for its real state | L2, L3 | retry them all at once when it recovers |
| A retry storm: failures create retries that create more failures | lower the retry limit or pause the retrying step; let the queue drain | L2 | add capacity first; it feeds the storm |
| One tenant uses up the shared capacity | lower that tenant's limit using the tenant-level value | L2 | lower the global limit and punish every tenant |
| A quota or limit was reached for many users | raise it for a stated time only, with a ticket and an expiry | L2 | raise it with no expiry |
| Many records stuck in the same intermediate state | resolve by the product's own retry-undo or resolve command in waves; use an L5 fix file only for those it refuses | L1, then L5 | change every record in one transaction |
| Many events lost or delayed, so views and search are stale | re-publish or replay the events in waves; rebuild the copy with the existing rebuild | L1 | rebuild the copy while events are still missing; it is rebuilt wrong |
| Many users locked out or without permission after a change | restore the old role mapping using the existing value or command, for the affected tenants first | L1, L2 | widen everyone's access to stop the complaints |
| A bad bulk change by an operator touched many records | restore from the before-images stored in that change's fix file or the audit trail, in waves | L5 | reverse it from memory or by guessing the old values |
| The data fix itself fails part-way across waves | stop; undo the current wave using its undo section; reconcile what the earlier waves did | L5 | start a second fix file on top before the first is understood |

**What is set by the owner**

| Parameter | Meaning | Value | Source |
| --- | --- | --- | --- |
| core.fix.canary\_size | users in the first wave | OWNER SETS | the platform owner |
| core.fix.wave\_size | users in each later wave | OWNER SETS | the platform owner, from what downstream systems can absorb |
| core.fix.wave\_pause | wait between waves | OWNER SETS | the platform owner |
| core.fix.stop\_errors | errors in a wave that stop the run | OWNER SETS | the platform owner |

No wave size, pause or stop limit may be assumed. Until they are set, only the canary group is allowed and the rest waits.

**Always true at scale**

- The affected list is saved with the incident before the first wave and never edited afterwards; new arrivals go on a second list.
- Every wave keeps its own before-images and its own undo, so one wave can be reversed without touching the others.
- A wave runs only after the previous wave has been verified and recorded.
- One person owns the incident and one separate person approves each wave's fix file; the approver is never the author.
- Users in one tenant are never fixed together with users of another.
- Support is told which users are fixed and which are waiting after every wave, not at the end.

## Limits: what this runbook cannot do

- **It cannot fix a cause that lives in code.** It unblocks the user; the real fix still ships through the normal release.
- **A data fix is only as safe as its file and its review.** It bypasses the product's own rules, so the weakest points are the shape of the event row and the copies that must follow. Both are checked in steps 9 and 10.
- **It depends on levers that may not exist yet.** The inventory in section 9 shows which rows you can use today. A row whose lever is missing falls through to the next one.
- **It cannot give a true audit record afterwards.** If a change was made without one, the record of the gap is the only honest record.
- **It is a bridge, not the destination.** The Core Domain Contract, Part XVI, defines repair commands (RC-01 to RC-10) that do the same jobs as normal, audited commands. As each one is built, it replaces the matching data fix here.

## Parameters, owner decisions and the lever inventory

No number in this runbook is assumed. Each value below is set by its owner, and until it is set the step that reads it does not run.

| Parameter | Meaning | Value | Source |
| --- | --- | --- | --- |
| core.breakglass.approvers | how many people approve a data fix (Core Domain Contract, DM-114) | OWNER SETS | the Security Contract owner |
| core.fix.max\_records | the most records one fix file may change | OWNER SETS | the platform owner, from the product's blast-radius policy |
| core.override.max\_ttl | the longest a temporary permission or limit may last (DM-113) | OWNER SETS | the owner's incident policy |

Who may act:

| Role | Decided by | Value |
| --- | --- | --- |
| Operator: may run a prepared fix | the Security Contract owner | OWNER SETS |
| Approver: reviews and approves a fix, never its author | the Security Contract owner | OWNER SETS |
| Root-fix owner: ships the real fix | the feature owner | OWNER SETS |

Lever inventory. Fill this in once; the symptom table can then be read as "yes" or "skip".

| Lever item | Exists today | Where | Owner |
| --- | --- | --- | --- |
| Cancel and delete commands for every resource kind | OWNER FILLS | OWNER FILLS | OWNER FILLS |
| Retry-undo or resolve command for held processes | OWNER FILLS | OWNER FILLS | OWNER FILLS |
| Configuration values readable without a deploy: limits, timeouts, retry limit, pause, page size, concurrency | OWNER FILLS | OWNER FILLS | OWNER FILLS |
| Existing rebuild or reindex of a read or search copy | OWNER FILLS | OWNER FILLS | OWNER FILLS |
| Existing re-publish or replay of an event | OWNER FILLS | OWNER FILLS | OWNER FILLS |
| Revert of a release in source control, and the previous release reading new data | OWNER FILLS | OWNER FILLS | OWNER FILLS |
| A place to keep fix files beside the feature's migrations | OWNER FILLS | OWNER FILLS | OWNER FILLS |
