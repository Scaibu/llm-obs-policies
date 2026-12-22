## Appendix J. Invariants and critical edge cases

An invariant is a statement that stays true in every state the system can reach, including during failure and recovery. If an invariant is false, something is already broken, whatever the dashboards say. Each one below names the rule it comes from and the check that would notice a break. Appendix B holds the first 16 edge cases (HE-01 to HE-16). The edge cases here continue the list and test the invariants.

### J.1 Invariants

#### Structure and isolation

| ID | Invariant | Formal form | Rule | How it is checked |
| --- | --- | --- | --- | --- |
| INV-01 | No feature imports another feature | for all features f and g with f different from g: no import edge from f to g | H-13, I.4 | Import graph check (F.15, H.5) |
| INV-02 | Every cross-feature interaction uses exactly one of the five channels | for each interaction i: exactly one channel in {TELL, SHARE, ASK, STEP, RECONCILE} | H-10, H-11 | Channel field in the registry, one per interaction |
| INV-03 | Process definitions live only in the owner feature and in role 20 | for each process p: one owner feature and one definition path | H-22 | Placement check on paths |
| INV-04 | Every step contract and every process contract has exactly one provider or owner and a conformance test | number of owners of K equals 1 and tests of K is not empty | O-25, H-70 | Registry and test-presence check |

#### Data and state

| ID | Invariant | Formal form | Rule | How it is checked |
| --- | --- | --- | --- | --- |
| INV-05 | The engine never writes an outbox | writes to any outbox come only from owner features | H-50 | Database role: the engine role has no write grant on outbox tables |
| INV-06 | An instance has at most one terminal outcome, and the outcome record and its event exist together | for each instance I: outcomes of I at most 1, and outcome saved if and only if event appended | H-50, F.7 | Property test with crash injection between the two writes |
| INV-07 | A key's effect is applied at most once | for each key kappa: applied effects of kappa at most 1 | H-81, G.25 | Replay test: deliver every step task twice and in parallel |
| INV-08 | A terminal instance never leaves its terminal state | state in a terminal set implies state unchanged afterwards | Process state model | State machine test; no transition out of a terminal state |
| INV-09 | Event visibility is respected | an event with visibility internal is never delivered outside its package | H-52 | Relay configuration check and contract test |
| INV-10 | Each consumer applies each event once per handler | for each pair (event id, handler): applied at most once | H-53 | Duplicate delivery test against the inbox table |

#### Failure and time

| ID | Invariant | Formal form | Rule | How it is checked |
| --- | --- | --- | --- | --- |
| INV-11 | Errors use one vocabulary of nine kinds | the kind of every PortError is in the set of nine | H-30, H-31 | Type check and mapping table test |
| INV-12 | Retries live in the adapter first; the engine re-dispatches only after the adapter gives up, and only in four cases | engine re-dispatch implies attemptsExhausted or lost or conflict or unknown after lookup | H-40 | Retry-ownership test; no retry code outside adapters and the engine |
| INV-13 | Adapter and engine draw from one retry budget per provider | retries of adapter plus retries of engine at most rho times first attempts | H-41, G.6 | Budget metric alert; test that both layers use the same budget object |
| INV-14 | Deadlines nest | adapter deadline at most task deadline at most step deadline at most process deadline | H-42, G.3 | Validation of process definitions; runtime assertion in M-04 |
| INV-15 | Accepted fencing tokens never decrease | for accepted commands c1 before c2: token of c1 at most token of c2 | H-63, G.26 | Concurrency test with a zombie worker |
| INV-16 | Compensations run in reverse order and are idempotent | compensation order is the reverse of completion order; compensation applied twice equals applied once | I-152, G.10 | Saga test with a failure at every step |

#### Identity and tenancy

| ID | Invariant | Formal form | Rule | How it is checked |
| --- | --- | --- | --- | --- |
| INV-17 | Every row, event, task and key carries a tenant | no stored item without a tenant value | H-112 | Schema check: tenant column not null; key template has the tenant first |
| INV-18 | A step acts with a claim narrowed to that step | scope of the claim is a subset of the scope of the step | H-110 | M-04 claim validation test |
| INV-19 | The engine holds only the copies of data that its retention and erasure rules allow | each copied field has a purpose, a retention time and an erasure path | H-113 | Data inventory check against the process contract |

#### Governance

| ID | Invariant | Formal form | Rule | How it is checked |
| --- | --- | --- | --- | --- |
| INV-20 | Every mandatory rule has a check | coverage equals 1 | H-04, H.6 | Rule-to-check table in Part XIII |
| INV-21 | Rule IDs are unique across the set | id equal implies same rule | H-05, H.1 | Uniqueness check across the four contracts |
| INV-22 | No reference is broken | broken references equal 0 | H.9 | Cross-reference check |
| INV-23 | Every waiver has an expiry within the allowed bound | for each waiver: expiry minus grant at most Delta | H-03, H.4 | Check on `context.yml` |
| INV-24 | Every number comes from the registry with a source | no numeric literal in a rule or a policy without a source field | H-06 | Registry lint |
| INV-25 | The contracts contain no language-specific text | no language or product syntax in normative text | H-08 | Text lint with a deny list |

#### Seams between retry, keys, outcomes and dual-run

The enforcement column states AUTO or REVIEW as H-04 defines them.

| ID | Invariant | Formal form | Rule | How it is checked |
| --- | --- | --- | --- | --- |
| INV-26 | No vendor write is re-sent after its key lifetime without a lookup first | for each send s with key kappa: if now minus first send of kappa exceeds `vendor.idempotency_key_lifetime` then a lookup by external reference precedes s | H-81, I-43 | AUTO: adapter test that ages the stored first-send time (HE-39) |
| INV-27 | Each instance dispatches outcome steps for at most one outcome | for each instance I: number of distinct `:outcome:<x>` keys dispatched for I at most 1 | H-50 | AUTO: property test over random cancel, signal and failure interleavings (HE-38) |
| INV-28 | The worst-case number of calls to one provider for one step never exceeds the cap | for each step s: adapter max attempts times engine max attempts at most `retry.amplification_cap`; the same for compensation | H-40 | AUTO: CI product check and configuration-load check (HE-37) |
| INV-29 | Every retry, lookup and compensation of an operation goes to the provider that received its first send | provider(retry, lookup or compensation of op) equals provider recorded in the `operation_ledger` row of op | H-80, H-82 | AUTO: dual-run flag-flip test (HE-42) |
| INV-30 | No vendor call is sent for a key whose ledger row is final | ledger state of kappa in {`confirmed`, `failed`, `reversed`} implies no send with key kappa | H-80, DM-46 | AUTO: integration test with conflict and re-dispatch, sends counted in the vendor sandbox (HE-36) |
| INV-31 | Shadow calls happen only on side-effect-free operations | for each dual-run binding b: the operation of b is declared side-effect-free | H-82, I-22 | AUTO: decorator configuration validation (HE-41) |

### J.2 Critical edge cases

Each case is a situation that the normal flow does not cover and where a wrong answer is expensive. The last column says which invariant or rule the expected behaviour protects.

| ID | Situation | Expected behaviour | Protects |
| --- | --- | --- | --- |
| HE-17 | The outcome step succeeds, but its response is lost on the way back to the engine | The engine re-dispatches with the same key. The owner returns the stored result. One outcome and one event exist | INV-06, INV-07 |
| HE-18 | A vendor callback arrives before the step reaches its waiting gate | The callback is stored in the inbox. It is applied when the gate opens, or reconciled after a deadline (I-53) | INV-10 |
| HE-19 | A worker pauses for longer than its lease, then continues and sends a result | The result carries an old fencing token and is refused. The new holder's result stands | INV-15 |
| HE-20 | Clocks differ between the engine and a worker | Deadlines are carried as the time remaining. The lease is longer than the task deadline plus the skew bound (G.26) | INV-14, INV-15 |
| HE-21 | A compensation needs a provider that is switched off by a kill switch | The process pauses. A manual item is opened. The compensation is never skipped (H-104) | INV-16 |
| HE-22 | A provider contract major is retired while old instances still use it | Retirement is refused while any instance is pinned to that major (H.7). Instances finish on the version they started with | Property 5 |
| HE-23 | A tenant is erased while a process for it is waiting | The instance is cancelled with compensation where required. Copies are purged after retention (H-113) | INV-17, INV-19 |
| HE-24 | A vendor says success, but later reads show no change | A reconcile job compares the operation ledger with the vendor and opens a manual item (I-174) | INV-07 |
| HE-25 | A poison event fails its consumer every time | After the declared threshold it goes to the dead-letter store with a reason and an alert. The queue behind it keeps moving | INV-10 |
| HE-26 | Two events for the same entity arrive out of order | An ordering key per entity and a version check make the handler apply them in order or ignore the stale one (V.5) | INV-10 |
| HE-27 | A vendor is throttling and many instances retry at once | The shared budget stops the extra retries. `retryAfter` is respected. Dispatch is delayed, not repeated (G.17, G.29) | INV-13 |
| HE-28 | A process definition is deployed while instances run | Running instances finish on their own version. New starts use the new version. A migration is an explicit, separate step | INV-04 |
| HE-29 | The region fails over while an instance is in the completing state | The reconcile finds the outcome step result. If it exists, it is recorded. If not, the step is re-dispatched with the same key (F.13) | INV-06 |
| HE-30 | An operator skips a step that has a compensation | The skip is recorded with the person and the reason. The skipped step is not compensated. The audit trail shows the skip | INV-16 |
| HE-31 | A cross-package step times out, but the remote side did the work | The result is unknown. The engine looks the step up by its key before any re-dispatch (F.4) | INV-07, INV-12 |
| HE-32 | An event gains a new field, and an old consumer receives it | The consumer ignores fields it does not know. A removed or changed field needs a new major version and dual publishing | INV-09 |
| HE-33 | A webhook is replayed by an attacker with a valid old signature | The timestamp check rejects it outside the replay window. A repeated event id is accepted once (F.9) | INV-10 |
| HE-34 | The handler for a step is rolled back during a release | The handler for the contract major keeps serving. The contract does not change with the deploy | INV-04 |
| HE-35 | A vendor write returns 5xx, or the connection resets, after the request was sent, and the vendor does not honour idempotency keys | The adapter maps it to `unknown`, not `unavailable`: the effect may exist. No adapter retry; the `operation_ledger` row moves to `pending_confirmation`; the engine resolves by lookup with the same key. `unavailable` with retry is allowed only for failures before send or for vendors that deduplicate by key. Test: real-adapter sandbox test with the connection reset after the write, tier 2; TS-22 "Duplicate start and duplicate delivery", tier 3 | H-31, H-40, I-43, INV-07 |
| HE-36 | In a step that calls a vendor, the vendor call succeeds and the unit that records the result hits `VersionConflict`; or the engine re-dispatches the step on `conflict` | The DM-46 re-run repeats only the local unit. It reads the `operation_ledger` row (same call ordinal, same key) and records its stored result; it never sends the vendor call again. An engine re-dispatch on `conflict` behaves the same: a `confirmed` ledger row is recorded without a call. Test: `<feature>.integration.test` with a forced conflict after the vendor call; the vendor sandbox shows one send | H-40, H-80, DM-46, INV-30 |
| HE-37 | A step's adapter `retry.max_attempts` times `step.retry.max_attempts` (or the compensation product) exceeds `retry.amplification_cap`, by a PR or by a runtime parameter override | CI fails the PR. A runtime override that breaks the product is refused when the configuration loads; the previous valid value stays in force and an alert fires. The values are never clamped silently. An unset cap fails the check (H-06). Test: configuration validation test in `<feature>.architecture.test`; tier 1 | H-40, H-41, INV-28 |
| HE-38 | A cancel, terminate or signal arrives while an instance is in `completing(outcome)` | The outcome is already chosen. The engine records the command as refused (or, for terminate, as a manual item) and never dispatches a second outcome step with another `:outcome:<x>` key, so one outcome event exists. Test: TS-22 "Cancellation in flight" with the cancel injected after `completing` is recorded; tier 3 | H-50, INV-06, INV-27 |
| HE-39 | A step that sent a vendor write is re-dispatched after a pause longer than `vendor.idempotency_key_lifetime` (provider down for hours, then resume) | Before any send, the service finds the `operation_ledger` row in `requested` or `pending_confirmation` and looks the object up by external reference. Found: recorded, no send. Not found: sent with the same key. A blind resend after the window is forbidden: the vendor would treat it as new. Test: `<feature>.workflow.test` with the stored first-send time aged past the key lifetime; sends counted in the vendor sandbox | H-81, I-43, INV-26 |
| HE-40 | A tenant is moved (region), merged or split while it has running instances | The move saga first stops new starts for the tenant and waits for running instances to finish or cancels them with compensation. Step keys are never rewritten. For a region move, `step_results`, `operation_ledger` and `processed_events` rows move with the tenant before the switch, so a redelivery after the move finds them. Test: tier 3 move saga with an instance parked at a gate; redelivery after the switch produces one effect | H-81, H-112, I-158, INV-07 |
| HE-41 | A dual-run decorator is configured on an operation that has an effect (charge, provision, send) | Configuration validation refuses it: shadow calls are allowed only on operations the port declares side-effect-free. The shadow call obeys the same tenant residency and egress allow-list as the primary, so a new vendor never receives a tenant's data before it is approved for that tenant. Test: decorator configuration test, tier 1; egress test, tier 5 | H-82, I-22, INV-31 |
| HE-42 | The dual-run switch flag flips between an attempt and its retry, its lookup after `unknown`, or its compensation | The provider that received the first send is recorded in the `operation_ledger` row. Retries, lookups and compensations of that operation go to that provider, whatever the flag now says. The flag selects the provider only for new operations. Test: `<feature>.integration.test` flipping the flag between a timed-out send and its lookup | H-82, H-80, INV-29 |

Four situations are still open and are listed as questions in Appendix K because the contracts do not decide them: a signal for a terminal instance (CQ-23), a start with a used business key and a different input (CQ-24), skipped branches in a join (CQ-25), and the exact set of retryable error kinds (CQ-26).

