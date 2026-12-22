### 4.10 Edge cases of ordering, concurrency and priority

Thirty situations that recur in orchestrated systems, with the decided resolution for each. The failure-handling edge cases of the whole system are in Part XVI; these are the ones that arise from ordering, joins, gates, locks, priority and time.

| ID | Situation | What happens | Rules and checks | Integration Contract |
| --- | --- | --- | --- | --- |
| EC-01 | A step has a hard `after` on an optional step that was skipped. | A skipped step does not satisfy a hard dependency. The dependent is blocked, and the stuck detector reports it. The validator rejects the definition unless the dependent declares how skipped counts (`checkConditionalPredecessors`). | [O-30](#41-dependency-kinds-o-30-must), OC-09, OC-54 | none |
| EC-02 | A step has a hard `after` on a step whose `when` condition was false. | `not-applicable` counts as unsatisfied for hard dependents unless declared otherwise. Same validator check as EC-01. | [O-30](#41-dependency-kinds-o-30-must), OC-11 | none |
| EC-03 | Three branches are ready and the instance allows two to run. | Order by effective priority, then declared position. The third waits for a slot. | [O-33](#44-priority-o-33-must), [O-40](#51-parallel-branches-o-40-must) | none |
| EC-04 | An `any` join sees two branches succeed at the same instant. | The engine is the single writer; the first outcome in history order wins. The other branch's effects are compensated when it had any. | [O-31](#42-joins-o-31-must), [O-44](#54-single-writer-of-process-state-o-44-must) | none |
| EC-05 | A `quorum(3)` join of five branches has three failures. | Success is impossible (`succeeded + running < 3`). The join fails at once, remaining branches are cancelled, completed branches are compensated per policy. | [O-31](#42-joins-o-31-must), OC-14 | none |
| EC-06 | An `all` join has one branch marked `not-applicable`. | The branch is counted as `notApplicable` and ignored by `all`; `quorum(n)` counts applicable branches only. Decision recorded as OQ-14 in the Open Questions. | [O-31](#42-joins-o-31-must) | none |
| EC-07 | An instance is paused while it holds a lock. | Pause lets running steps finish. The lock is released when the step ends, so a paused instance never holds a lock beyond its running step. | [O-69](#77-pause-resume-cancel-and-terminate-o-69-must), [O-34](#45-mutual-exclusion-and-per-key-order-o-34-must) | I-150 |
| EC-08 | Two instances need keys A and B in opposite orders. | Both sort to the global order, so one waits for A while the other waits behind it. No deadlock. | [O-34](#45-mutual-exclusion-and-per-key-order-o-34-must), OC-12 | I-150 |
| EC-09 | A lease expires while the step is still running (long pause or network partition). | The renewal fails, the step stops effects and reports `lost`. A late effect is rejected by the stale fencing token. The reschedule gets a higher token. | [O-34](#45-mutual-exclusion-and-per-key-order-o-34-must), OC-23, OC-42 | I-150 |
| EC-10 | A step needs a lock, and a later approval gate needs the same resource. | The lock is released when the step ends and before the gate waits. Later steps re-acquire and re-check state. | [O-34](#45-mutual-exclusion-and-per-key-order-o-34-must) | I-150 |
| EC-11 | Instance A started first but is waiting on a gate for days; instance B with the same `serializeBy` key reaches the step. | Order applies among instances waiting for the step. B runs first. If strict start order is required, A's step is modelled with `requiresCompleted`. | [O-30](#41-dependency-kinds-o-30-must), OC-13, OC-15 | none |
| EC-12 | The prerequisite process for the same key fails. | The dependent applies `onPrerequisiteFailed` declared on the node. | [O-30](#41-dependency-kinds-o-30-must), OC-15 | none |
| EC-13 | The prerequisite process was never started. | The dependent waits at its gate and applies `onTimeout` when `gate.timeout` ends. It never waits forever. | [O-32](#43-gates-o-32-must), OC-15 | none |
| EC-14 | Process X waits for Y and Y waits for X for the same key. | The registry-time cycle check rejects the pair. Gate timeouts bound the damage if a cycle slips in through a version mix. | [O-35](#46-static-validation-of-the-graph-o-35-must), OC-15 | none |
| EC-15 | A signal arrives before the gate that waits for it has opened. | Stored in the instance inbox and applied when the gate opens. | [O-22](#33-signal-and-query-contracts-o-22-must), OC-38 | none |
| EC-16 | A duplicate signal arrives after the gate closed. | Ignored and recorded by signal id. | [O-22](#33-signal-and-query-contracts-o-22-must), OC-39, OC-44 | none |
| EC-17 | A gate timer fires after the instance finished. | Ignored. | [O-32](#43-gates-o-32-must) | none |
| EC-18 | A callback and a poll result both arrive for a condition gate. | The first accepted ends the wait and the second is ignored. | [O-32](#43-gates-o-32-must), OC-37, OC-39 | I-45 |
| EC-19 | An approver rejects. | Rejection is a business outcome. The gate's `onReject` applies (for example `compensate`) and the instance ends as `rejected` or `compensated`. | [O-32](#43-gates-o-32-must), OC-26 | none |
| EC-20 | An unauthorized or unknown principal sends the approval. | `authorizeSignal` rejects it with a recorded reason. The gate stays open. | [O-22](#33-signal-and-query-contracts-o-22-must), OC-44 | none |
| EC-21 | The critical path of a new definition exceeds `process.deadline`. | CI fails (`checkCriticalPath`). At runtime a long gate wait consumes the deadline and the `deadline` class applies. | [O-35](#46-static-validation-of-the-graph-o-35-must), [O-70](#78-process-deadline-and-stuck-detection-o-70-must), OC-53 | I-151 |
| EC-22 | The remaining process time is below `step.min_remaining` when a step becomes ready. | The step does not start. The `deadline` policy applies. | [O-70](#78-process-deadline-and-stuck-detection-o-70-must), OC-17 | I-151 |
| EC-23 | A background process for one tenant queues thousands of steps. | Class queues isolate it; critical work keeps its reserved capacity. | [O-33](#44-priority-o-33-must), OC-21 | I-157 |
| EC-24 | One tenant floods the critical class. | Fair share caps it while other tenants have waiting work. | [O-33](#44-priority-o-33-must), OC-18 | I-157 |
| EC-25 | Background work waits behind critical work for a long time. | Aging raises its priority; an alert fires if it still waits. | [O-33](#44-priority-o-33-must), OC-16 | none |
| EC-26 | A critical step needs a lock held by a background step. | A running step is never preempted. The wait is bounded by the holder's step deadline and lease TTL. The catalog lists lock keys shared across priority classes for review. | [O-34](#45-mutual-exclusion-and-per-key-order-o-34-must), OC-12 | I-150 |
| EC-27 | A `forEach` step has a lock per item. | Each item acquires its keys in global order within the concurrency bound. Items waiting for a lock do not hold chunk slots. | [O-41](#52-fan-out-over-collections-o-41-must), [O-34](#45-mutual-exclusion-and-per-key-order-o-34-must) | I-150 |
| EC-28 | Two stages are declared with `overlap: true`. | Every step in the later stage must declare its own dependencies; the validator checks them. Compensation scope boundaries stay as declared. | [O-30](#41-dependency-kinds-o-30-must), [O-35](#46-static-validation-of-the-graph-o-35-must) | none |
| EC-29 | A worker dies after dispatch and before reporting. | The task is redelivered with the same idempotency key. The provider returns the stored result or performs the effect once. | [O-64](#75-idempotency-keys-for-steps-o-64-must), OC-61, OC-63 | I-43 |
| EC-30 | A new definition version ships while an instance waits at a gate. | The instance stays on its pinned version. Workers keep serving it until the engine reports zero running instances. | [O-90](#111-version-pinning-o-90-must), [O-95](#116-retiring-versions-o-95-must) | none |

---

## Part V: Concurrency

Concurrency is where most orchestration incidents start: two branches writing the same state, a fan-out of ten thousand calls hitting a provider at once, one failed branch leaving its siblings running with nobody to stop them. Every form of concurrency is declared, bounded and given a failure rule.

### 5.1 Parallel branches (O-40, MUST)

- Steps with no dependency between them run concurrently, subject to the instance's concurrency limit and their priority.
- Every set of parallel branches meets at a join (Part IV.2) or at the end of a stage. Unjoined branches are rejected by validation.
- When a branch fails, the join's sibling rule applies:
  - **`failFast`:** cancel running siblings; completed siblings are compensated if the policy says so. The default for `all` joins.
  - **`continue`:** let siblings finish, then apply the policy with all results known. Used when partial results are valuable.
  - **`quorum`:** cancel remaining siblings as soon as the quorum is reached or becomes impossible.

### 5.2 Fan-out over collections (O-41, MUST)

[ORC-005.01] A step applied to every item of a collection (every node, every user, every file) is declared as `forEach`, never as a loop of dispatches.

```text
forEach step {stepId}
├── items            from state path; size known before dispatch
├── itemKey          stable per item; part of each item's idempotency key
├── maxConcurrency   `fanout.max_concurrency.{stepId}`
├── chunkSize        `fanout.chunk_size.{stepId}`; progress checkpointed per chunk
├── completion       all | quorum(n) | bestEffort
├── onItemFailure    policy per failure class, applied to that item only
└── large collections ──► one sub-process per chunk, so no instance exceeds engine.max_history_events
```

- [ORC-005.02] Each item has its own idempotency key `<step key>:i:<item-key>` (Harmonization H-81), so retrying a chunk never repeats a completed item.
- Results are collected per item; a later step can act on "succeeded items" and "failed items" separately.
- [ORC-005.03] The fan-out respects the provider's declared rate and capacity (step contract); `maxConcurrency` never exceeds it.

### 5.3 Concurrency limits (O-42, MUST)

Limits apply at four levels, and the tightest one wins:

- **Per step type:** `fanout.max_concurrency.{stepId}`.
- **Per provider:** the step contract's declared capacity, enforced by the provider's bulkhead.
- **Per priority class:** `queue.max_concurrency.{priority}`.
- **Per tenant:** `tenant.fair_share`.

[ORC-005.04] Work above a limit waits in its queue; it is never rejected silently and never started anyway.

### 5.4 Single writer of process state (O-44, MUST)

- Only the engine writes instance state. Steps return outputs; the engine records them under the step's namespace.
- [ORC-005.05] Two steps that can run concurrently never write the same state path (checked statically, O-35).
- [ORC-005.06] Steps never share mutable data through a side channel (a shared table, cache key or file). Shared data means a hidden dependency; declare it with `needs` or a lock.

### 5.5 Determinism (O-45, MUST)

The engine rebuilds an instance's state after a crash or deploy by replaying its history through the definition's decision logic. That only works if the decision logic is deterministic.

Decision logic (conditions, routing rules, input mappings, output functions):

- [ORC-005.07] reads time only from the engine (`engine.now`), never from the host clock;
- [ORC-005.08] generates identifiers only through the engine (`engine.newId`), never randomly;
- performs no input or output: no network calls, no database reads, no file access, no live configuration reads;
- [ORC-005.09] never iterates over unordered collections when the order affects a decision;
- reads configuration only from values captured at process start or delivered by a versioned signal.

All input and output happens in steps. A change to decision logic for running instances follows Part XI.

---

