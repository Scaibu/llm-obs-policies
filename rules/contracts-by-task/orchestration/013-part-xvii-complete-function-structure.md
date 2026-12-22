
### 17.3 Who calls whom

| Function | Called by | Calls | Reads | Writes | Rules and checks |
| --- | --- | --- | --- | --- | --- |
| `startProcess` | caller (command, event, schedule, parent) | `createInstance`, `scheduler.onEvent` | registry, tenant directory, flags | history | [O-83](#part-x-data-between-steps), OC-01 to OC-08 |
| `signal` | caller, console, `resolveManualItem` | `deliverSignal` | history | history or inbox | [O-22](#33-signal-and-query-contracts-o-22-must), OC-38, OC-39, OC-44 [ORC-013.01] |
| `scheduler.onEvent` | `appendEvent` on every event | `readySet`, `orderReady`, `decide` | history, state, engine time | decisions | [O-30](#41-dependency-kinds-o-30-must) to [O-33](#44-priority-o-33-must), [O-45](#55-determinism-o-45-must) [ORC-013.02] |
| `dispatchStep` | `decide`, retry, `waitAndRetry`, `alternate` | `acquireLocks`, `enqueue` | state, definition | history (dispatch record), locks | [O-34](#45-mutual-exclusion-and-per-key-order-o-34-must), [O-64](#75-idempotency-keys-for-steps-o-64-must) [ORC-013.03] |
| `handle{Step}` | worker pool | `service.{operation}` | task | provider data (through its service) | [O-99](#123-provider-step-handler-o-99-must) [ORC-013.04] |
| `onStepResult` | step handler result delivery | `classify`, `resolvePolicy`, `applyAction` | history, contract | history (outcome) | [O-61](#72-failure-classes-o-61-must), [O-62](#74-policy-resolution-and-completeness-o-62-must) [ORC-013.05] |
| `resolvePolicy` | `onStepResult`, deadline check | `ensureAllowed` | definition, profile | catalog and audit record | [O-62](#74-policy-resolution-and-completeness-o-62-must) [ORC-013.06] |
| `applyAction` | `onStepResult`, `onGateTimeout`, `checkProcessDeadline` | one policy action | state | decisions | [O-63](#73-policy-actions-o-63-must) [ORC-013.07] |
| `compensate` | `applyAction`, `cancel` | `compensationPlan`, `dispatchCompensation` | state, step contracts | history (plan) | O-66 to O-68 |
| `openGate` | `decide` (`WaitForSignal`, `StartTimer`) | `startTimer`, `createManualItem` | state | history, timers | [O-32](#43-gates-o-32-must) [ORC-013.08] |
| `createManualItem` | `escalate`, `onCompensationResult` | `startTimer` | history | manual item store | [O-54](#65-escalation-to-people-o-54-must) [ORC-013.09] |
| `heartbeatWatch` | timers | `applyAction` (class `lost`) | heartbeats | history | OC-42 |
| `stuckDetector` | schedule | alert | history | alert | OC-54 |
| `complete` | `decide`, `fail`, `finishCompensation` | `dispatchOutcomeStep`, `notifyParent` | state | history | [O-68](#76-compensation-o-66-to-o-68-must) [ORC-013.10] |
| `registerVersion` | deploy | `validateDefinition` | registry, definition | registry, catalog | [O-35](#46-static-validation-of-the-graph-o-35-must) [ORC-013.11] |
| `migrateInstances` | operator | `atSafePoint`, `mapState` | history, plan | history | [O-93](#114-migrating-running-instances-o-93-must) [ORC-013.12] |

### 17.4 Where each concern is applied

| Concern | Applied at | Function or signal | Rule |
| --- | --- | --- | --- |
| Trace | start, every step attempt, every wait | `withSpan("orchestration.start")`, `continueTrace`, span links for waits, `addSpanEvent("step.outcome")` | [O-111](#142-traces-o-111-must) [ORC-013.13] |
| Error | every function that can refuse work | `[error]` functions: `ensure*`, `validate*`, `authorize*`; `classify` for step outcomes | [O-61](#72-failure-classes-o-61-must) [ORC-013.14] |
| Log | history appends and decisions | `recordStart`, `recordResolution`, `recordDecision`, `recordRejection` | [O-112](#143-console-o-112-must) [ORC-013.15] |
| Metric | start, step outcome, completion, policy, compensation, queues | counters and gauges of 14.1 with bounded labels | [O-110](#141-signals-per-process-o-110-must) [ORC-013.16] |
| Authorization and audit | signals, queries, operator actions | `authorizeSignal`, `authorizeQuery`, `authorizeAndAudit`, `ensureTwoPersonApproval` | [O-69](#77-pause-resume-cancel-and-terminate-o-69-must) [ORC-013.17] |
| Idempotency | every dispatch, compensation and signal | `idempotencyKey`, `dedupeSignalId`, `dedupe` | [O-64](#75-idempotency-keys-for-steps-o-64-must) [ORC-013.18] |
| Deadline | start, dispatch, handler, completion | `checkProcessDeadline`, `ensureTimeLeft`, `deadlineFor`, `ensureDeadline` | [O-70](#78-process-deadline-and-stuck-detection-o-70-must) [ORC-013.19] |
| Tenancy | start, signal, event, input, key | `ensureTenantActive`, `ensureTenantMatches`, `ensureTenantOnEvent`, `attachTenant` | [O-83](#part-x-data-between-steps) |

### 17.5 What each part owns

| Part | Owner | Owns | Never touches |
| --- | --- | --- | --- |
| Engine (history, scheduler, dispatcher, policy, compensation, timers) | platform | process state, history, locks, timers, decisions | any business rule, any provider's data |
| Control plane (registry, validator, catalog, console) | platform | definitions as data, contracts, generated artifacts | running decisions |
| Process definition and routing rules | process-owner feature | order, gates, policies, deadlines, routing | provider code, provider data |
| Step contract | provider feature | the promise of a step | the process's graph |
| Step handler and service | provider feature | the effect and its business rules | process state, other steps, other features |
| Fragments and profiles | kernel or owning feature | reusable shapes and policies | the state of the process using them |

---

## Appendix A: Checklists

### A.1 New process (design review, before code)

- [ ] Orchestration justified by Part 0.2; not expressible as events alone
- [ ] Process owner, owning team and on-call named
- [ ] Process contract written: business key, outcomes, status model, signals, queries, events
- [ ] Every step uses a published step contract; missing contracts requested from providers
- [ ] Order declared with dependency kinds only; locks and serialization keys named
- [ ] Pivot step identified; every effect before it has a compensation
- [ ] Policy profile chosen; overrides listed; completeness check green
- [ ] Deadlines and gate timeouts declared with sources; critical path fits `process.deadline`
- [ ] Priority class and tenant fair share decided
- [ ] Data in state minimized; references for large data; no secrets
- [ ] Registry entry created with `status: proposed`

### A.2 New or changed step contract (provider)

- [ ] Input, output, failure classes, idempotency, side-effect class, compensation decision, lookup, latency class declared
- [ ] Conformance suite passes for the real implementation on real infrastructure
- [ ] Consumer expectations of every process using the step pass
- [ ] Breaking change shipped as a new major version beside the old one
- [ ] Step handler contains no business logic and calls only its own service

### A.3 Changing a process

- [ ] Change shipped as a new definition version (no edit of a running version)
- [ ] Replay corpus green; new histories added for new paths
- [ ] Shadow comparison planned with promotion criteria
- [ ] Rollout by tenant flag, then percentage
- [ ] Migration of running instances planned and tested, or explicitly not done
- [ ] Workers still serve every version with running instances

### A.4 Retiring a process or version

- [ ] Engine reports zero running instances on the version
- [ ] No retained history needs the version for replay
- [ ] Step contract versions used only by it retired in order (O-95)
- [ ] Registry, catalog, dashboards and runbooks updated
- [ ] Histories retained or deleted per `process.retention`

---

## Appendix B: Proofs

### B.1 Compensation order, the pivot and termination (O-66, O-67, O-68, OC-49)

**Claim.** (S1) No step after the pivot is compensated. (S2) If step v depends on step u, directly or through other steps, and both are in the compensation plan, the compensation of v is confirmed before the compensation of u starts. (S3) The automated part of every plan ends in bounded time and attempts; each node ends confirmed or as a manual item.

**Assumptions.** G = (V, E) is the step graph of the instance, with u <\_G v when v is reachable from u (v depends on u, transitively). C is the set of plan steps after the filters of 7.6.2 (completed, with an effect, not after the pivot, unknown outcomes resolved, not marked handled). P1: the plan has an edge v → u for every u, v in C with u <\_G v, that is, it is built from the transitive relation, not only from direct edges between members of C. P2: `runPlan` starts a node only when all its dependants in the plan are confirmed. P3: each compensation makes at most a\_c = `compensation.retry.max_attempts` attempts, each bounded by its own `step.deadline` d\_c (IV.3), with waits w\_k from `compensation.retry.backoff`.

```latex
\begin{aligned}
&\text{(S1)}\quad C \subseteq V \setminus \mathrm{After}(\text{pivot}) \;\Rightarrow\; \text{no node after the pivot is in the plan} \\
&\text{(S2)}\quad u <_G v,\ u, v \in C \;\Rightarrow\; (v \to u) \in P \;\Rightarrow\; t_{start}(\bar u) \ge t_{confirm}(\bar v) \\
&\text{(S3)}\quad T_c = a_c\, d_c + \sum_{k=1}^{a_c - 1} w_k^{max}, \qquad T_{plan} \le h \cdot \max_{x \in C} T_{c,x}, \qquad N_{attempts} \le a_c\, |C|
\end{aligned}
```

h is the number of nodes on the longest path of the plan.

**Proof.** (S1) The plan is built from C, and `excludeAfterPivot` removes every step after the pivot before any node exists. (S2) By P1 the edge v → u is in the plan; by P2 u starts only after v is confirmed. The plan is a sub-relation of the strict partial order <\_G reversed, so it has no cycle and some node is always startable until the plan is empty. (S3) By P3 one node ends after at most a\_c attempts and a\_c − 1 waits, so within T\_c. Nodes at depth l of the plan can start once depth l − 1 has ended, so with unbounded parallelism every node ends by h·max T\_c, and the attempt count is at most a\_c per node. ∎

When the step graph is a chain, the plan is the reverse completion order of Harmonization G.10. Two cases void the claim. First, P1 with direct edges only: for A → B → C with B effect-free, C depends on A, yet the induced plan {A, C} has no edge, and A could be undone concurrently while C's effect still stands. Second, if a node ending as a manual item counted as done in P2, the steps it depends on would be undone under a live effect; S2 holds only when those nodes wait until the manual item is resolved, and that wait is outside the time bound of S3.

**Constrains.** `compensation.retry.max_attempts`, `compensation.retry.backoff` and the compensation `step.deadline` set T\_c, and with it the longest automated compensation of a process.
