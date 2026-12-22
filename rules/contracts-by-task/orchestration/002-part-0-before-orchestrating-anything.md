## Part 0: Before Orchestrating Anything

A central orchestrator is the most useful and the most dangerous component in a system of many features. Useful, because it is the only place where an entire business process can be seen, ordered, timed and recovered. Dangerous, because it is the easiest place to accumulate the business logic of every feature until nothing can change without editing it. This part decides what "one place" means before any process is written.

### 0.1 What "one place" means (O-00, MUST)

[ORC-002.01] "Orchestrate everything in one place" is satisfied by **one engine, one registry, one catalog and one operator console**. It is never satisfied by one service or one file that contains the logic of many features.

- **One engine.** Every process in the package runs on the same durable execution engine, with the same scheduling, retry, timer, compensation and history semantics.
- **One registry.** Every process, every step contract and every binding between them is declared in the package's `integrations.yml` (`processes:` section, Part III.7) and validated by the same CI check.
- [ORC-002.02] **One catalog.** A generated catalog lists every process, every step, who provides it, who uses it, its versions and its failure policies. "Which processes call this step?" is answered by the catalog, never by searching code.
- **One console.** Operators see every running instance, its position in its graph, its history, and the manual actions available on it, in one view.

What stays distributed:

- **Process definitions** are owned by the feature that owns the business outcome of that process (the *process owner*). Thirty processes means up to thirty owners, not one team.
- [ORC-002.03] **Step implementations** are owned by the feature that owns the capability. The process owner references a step contract; it never imports or calls the providing feature's code.
- **Business rules** stay in the features. The orchestrator decides *what runs next*; features decide *what is true*.

```mermaid
flowchart TB
    subgraph ONE["One place (shared, owned by the platform)"]
        ENG["Durable engine<br/>scheduling, timers, history,<br/>retries, compensation"]
        REG["Registry<br/>processes, steps, bindings"]
        CAT["Catalog<br/>generated from registry"]
        CON["Operator console<br/>instances, history, actions"]
    end
    subgraph OWN["Distributed (owned by features)"]
        P1["Process definitions<br/>owned by process-owner features"]
        S1["Step implementations<br/>owned by provider features"]
        R1["Business rules<br/>stay inside features"]
    end
    P1 --> ENG
    ENG --> S1
    REG --> CAT
    ENG --> CON
    S1 --> R1
```

A process definition that imports another feature's service, reads another feature's tables, or contains another feature's business rules fails CI (O-50, O-52, O-101).

### 0.2 Orchestrate or choreograph (O-01, MUST)

[ORC-002.04] Not every multi-feature interaction needs an orchestrator. Events (TELL) remain the default channel (Integration Contract I-17). An orchestrated process is required when at least one of the following holds, and forbidden when none hold.

- [ORC-002.05] The steps must happen in a **declared order** that more than one feature depends on.
- A failure in a later step requires **undoing or compensating** earlier steps in other features.
- [ORC-002.06] The process has a **deadline**, an **SLO** or a **user-visible status** that someone must be able to query as a whole.
- The process waits for **humans, timers or external callbacks** between steps.
- [ORC-002.07] Operators must be able to **pause, resume, retry or skip** parts of it.

```mermaid
flowchart TD
    Q0["A change involves more than one feature"] --> Q1{"Declared order<br/>across features?"}
    Q1 -- "yes" --> ORC["Orchestrated process"]
    Q1 -- "no" --> Q2{"Later failure must<br/>undo earlier steps?"}
    Q2 -- "yes" --> ORC
    Q2 -- "no" --> Q3{"Deadline, SLO or<br/>queryable status?"}
    Q3 -- "yes" --> ORC
    Q3 -- "no" --> Q4{"Waits for humans,<br/>timers or callbacks?"}
    Q4 -- "yes" --> ORC
    Q4 -- "no" --> Q5{"Operators must pause,<br/>retry or skip parts?"}
    Q5 -- "yes" --> ORC
    Q5 -- "no" --> CHO["Choreography<br/>events only (TELL)"]
```

A process with a single step is not a process; it is a call. A "process" that only broadcasts one fact to several listeners is not a process; it is an event.

### 0.3 Design questions (O-02, MUST)

Answered in the process contract (Part III.2) before implementation:

1. **Outcome.** What business result does the process produce, and which feature owns that result?
2. **Trigger.** What starts it: a command, an event, a schedule, another process?
3. **Business key.** What identifies "the same process" for duplicate detection (for example `{tenant}:{order}`)?
4. **Steps.** Which capabilities does it need, and which feature provides each one?
5. [ORC-002.08] **Order.** Which steps must precede which, which may run concurrently, and which must never run at the same time?
6. **Point of no return.** After which step can the process no longer be undone, only pushed forward (the pivot, Part VII.6)?
7. **Failure.** For every step and every failure class, what happens (Part VII)? Answered by policy, not by hand-written branches.
8. **Time.** Process deadline, per-step deadlines, waiting limits for humans and callbacks.
9. **Priority.** Which priority class, and what happens when capacity is short?
10. **Visibility.** What status does a user or operator see at each stage?
11. **Change.** How will a new version coexist with instances already running (Part XI)?

### 0.4 Rule levels and enforcement (O-03, MUST)

Integration Contract Part 0.5 applies unchanged: deny by default, blocking gates, two-person rule for boundary changes, break-glass only with an incident. The following are **non-waivable** in addition to the Integration Contract's list:

- O-20 to O-26: step and process contracts exist, are versioned, and are verified.
- O-35: the graph passes static validation.
- O-62: every step has a resolved policy for every failure class.
- O-64: every effectful step has a stable idempotency key.
- O-66 to O-68: compensation is declared, idempotent, and escalates when it fails.
- O-90, O-91: running instances stay pinned to their version and replay deterministically.

### 0.5 Declared parameters (O-04, MUST)

[ORC-002.09] This contract fixes rules, never numbers. Every duration, limit and threshold below is a parameter declared in `integration-policy.yml` (organization defaults) or in the process's registry entry (may tighten, never loosen), each with a source (`vendor_doc`, `regulation`, `measured` or `decision`). A referenced parameter without a value or a source fails CI. Agents MUST NOT fill a missing parameter from memory or from another process.

```text
PARAMETERS REFERENCED BY THIS CONTRACT
│
├── process
│   ├── process.deadline                     total time from start to terminal state
│   ├── process.stuck_threshold              time without progress before a stuck alert
│   ├── process.max_attempts_total           attempts across all steps before the process parks
│   ├── process.retention                    how long completed histories are kept
│   └── process.start_rate                   admitted starts per tenant per interval
├── step
│   ├── step.deadline                        per step; sum on the critical path ≤ process.deadline
│   ├── step.retry.max_attempts · step.retry.backoff · step.retry.budget_ratio
│   ├── step.heartbeat_interval              for long-running steps
│   └── step.min_remaining                   no attempt starts with less remaining time
├── concurrency
│   ├── fanout.max_concurrency               per fan-out step
│   ├── fanout.chunk_size                    items per checkpointed chunk
│   ├── queue.max_concurrency.{priority}     worker capacity per priority class
│   └── tenant.fair_share                    share of capacity per tenant
├── coordination
│   ├── lock.lease_ttl · lock.renew_interval
│   └── priority.aging_interval              how fast waiting work gains priority
├── waiting
│   ├── gate.timeout.{gate}                  approval, signal and callback waits
│   ├── manual.response_deadline             time for a person to resolve a manual item
│   └── polling.interval.{step}              fallback when a callback may never come
├── compensation
│   └── compensation.retry.max_attempts · compensation.retry.backoff
├── release and operations
│   ├── shadow.promotion_criteria            criteria a shadowed version must meet before promotion
│   ├── slo.success · slo.latency            per process, declared in the process contract
│   └── gameday.interval                     how often a provider outage is rehearsed
└── engine (read from engine configuration, never typed by hand)
    ├── engine.max_payload_bytes
    ├── engine.max_history_events
    └── engine.max_signal_bytes
```

---

## Part I: Vocabulary

Every term has one meaning in this contract.

- **Process:** a planned, durable, multi-step piece of work with one owner, one business key and one outcome.
- **Process definition:** the versioned description of a process: its steps, their order, gates, policies and deadlines. Data, not hand-written control flow.
- **Process instance:** one execution of a process definition for one business key. Pinned to one definition version for its whole life.
- **Process owner:** the feature that owns the process's business outcome and its definition.
- **Step:** one unit of work in a process, performed by exactly one provider through a step contract.
- **Step contract:** the published, versioned promise of a provider: input, output, failure classes, idempotency, compensation, latency class, side-effect class.
- **Provider:** the feature that implements a step contract.
- **Stage:** a named group of steps used for status reporting and as a compensation scope. Stages run in order; steps inside a stage follow their own dependencies.
- **Dependency:** a declared ordering or data relation between steps (Part IV).
- **Gate:** a point where the process waits for something outside it: a signal, an approval, a time, or a condition.
- **Join:** a point where parallel branches meet, with a declared completion rule (all, any, quorum).
- **Fragment:** a reusable, parameterized piece of a process definition (Part IX).
- **Sub-process:** a separate process instance started by a parent, with its own history and version.
- **Failure class:** one of a fixed set of categories that every step outcome maps to (Part VII.2).
- **Policy:** the declared action for a (step, failure class) pair: retry, wait, resolve, skip, alternate, compensate, pause, escalate, fail, park.
- **Policy profile:** a named, reusable set of policies.
- **Pivot step:** the step after which the process can only move forward; earlier steps can be compensated, later ones cannot.
- **Compensation:** a business action that counteracts a completed step (a refund, a release, a revoke). Not an undo.
- **Manual item:** a piece of work handed to a person, with full context, an owner and a deadline.
- **History:** the append-only record of everything that happened to an instance, used for recovery, replay and audit.
- **Replay:** re-running a definition's decision logic against a recorded history to rebuild state, without repeating side effects.

---

## Part II: Architecture of One Place

The orchestration system has five layers. Each layer depends only on the layer below it, and each is owned by a different party.

```mermaid
flowchart TB
    L5["Layer 5: Control plane<br/>registry, validation, catalog, console<br/>owner: platform"]
    L4["Layer 4: Process definitions<br/>order, gates, policies, deadlines<br/>owner: process-owner feature"]
    L3["Layer 3: Fragments and policy profiles<br/>reusable pieces<br/>owner: kernel (generic) or feature (business)"]
    L2["Layer 2: Step contracts<br/>published promises<br/>owner: provider feature"]
    L1["Layer 1: Engine<br/>durable execution, timers, history, workers<br/>owner: platform"]
    L5 --> L4
    L4 --> L3
    L3 --> L2
    L2 --> L1
```

- **Layer 1, engine.** Runs instances durably: persists every decision, survives crashes and deploys, fires timers, dispatches steps to workers, records history. It knows nothing about any business.
- **Layer 2, step contracts.** What each feature offers to processes. A step contract is to a process what a port is to a service.
- **Layer 3, fragments and policy profiles.** Reusable shapes ("approval gate", "fan-out with quorum", "provision with rollback") and reusable failure policies.
- **Layer 4, process definitions.** The only layer with process-specific knowledge: which steps, in what order, with which policies.
- **Layer 5, control plane.** Validates definitions, generates the catalog, enforces the registry, exposes the console.

### 2.1 Runtime flow

```mermaid
sequenceDiagram
    participant T as Trigger (command, event, schedule)
    participant E as Engine
    participant H as History store
    participant Q as Task queue (per priority)
    participant W as Provider step handler
    participant S as Provider service
    T->>E: startProcess(definition, businessKey, input)
    E->>H: record started (version pinned)
    loop until terminal state
        E->>E: evaluate ready set (dependencies, gates, priority)
        E->>Q: dispatch ready steps (idempotency key, deadline, fencing token)
        Q->>W: deliver step task
        W->>S: service operation (same key)
        S-->>W: Result
        W-->>E: outcome mapped to failure class
        E->>H: record outcome
        E->>E: resolve policy for (step, failure class) and apply it
    end
    E->>H: record terminal state
```

### 2.2 Kernel additions (O-10, MUST)

The Structure Contract kernel type `Workflow<Ctx> { steps: Step<Ctx>[] }` is **unchanged**. It remains the tool for short, in-feature, in-request step sequences. Cross-feature processes use new kernel types added beside it, so no existing feature changes:

```text
src/shared/kernel/orchestration/
├── Process<Input, State, Output>
│   ├── id · version · owner · businessKey(input) → string
│   ├── stages: Stage[] · defaults: { policyProfile, priority, deadline }
│   └── output(State) → Output
├── Stage            { id · steps: StepNode[] · compensationScope: boolean }
├── StepNode         { id · uses: StepContractRef · input(State) → StepInput
│                      after[] · needs[] · when? · lock? · serializeBy?
│                      priority? · optional? · policies? · forEach? }
├── StepContractRef  { provider · name · majorVersion }
├── Gate             { id · kind: signal | approval | timer | condition · timeout · onTimeout }
├── Join             { id · of: StepNode[] · rule: all | any | quorum(n) · onImpossible }
├── FailurePolicy    { class → Action }      Action per Part VII.3
├── PolicyProfile    { name · policies: FailurePolicy · version }
└── Fragment<Params> { name · version · expand(Params) → StepNode[] }
```

### 2.3 Which tool for which job (O-11, MUST)

- **Kernel `Workflow<Ctx>`:** steps inside one feature, completing within one request or one lifecycle run, no waiting for humans or callbacks, no cross-feature compensation.
- [ORC-002.10] **Kernel `StateMachine`:** the lifecycle of one entity (allowed transitions). A process may drive an entity through its machine; it never replaces it.
- [ORC-002.11] **`Process`:** anything that crosses features or packages, outlives a request, waits, needs compensation, or must be visible and operable as a whole.
- [ORC-002.12] **Events only:** facts that others may react to, with no required order or outcome (Part 0.2).

---

## Part III: The Contracts You Maintain

With 34 to 50 features, processes break for one reason above all others: a provider changes what a step does, and a process that depended on the old behaviour fails in production days later. This part makes every dependency between a process and a step an explicit, versioned, verified contract.

Five contracts exist. Each has one owner, one location, one versioning rule and one verification.

- **Step contract:** owned by the provider; what a step promises.
- **Process contract:** owned by the process owner; what the process promises to whoever starts it.
- **Signal and query contracts:** owned by the process owner; how the outside world talks to a running instance.
- **Process state schema:** owned by the process owner; the shape of an instance's state, versioned for replay.
- **Registry entry:** owned by the process owner; the declaration CI checks everything else against.

### 3.1 Step contract (O-20, MUST)

Published by the provider in `contracts/steps/{provider}/v{n}/{step}.step.yaml`. A process may only use steps that have a published contract.

```text
step contract {provider}.{step}@v{n}
├── identity
│   ├── name · majorVersion · provider feature · owning team · status (active | deprecated)
│   └── sunset (date, when deprecated)
├── input                    schema; every field typed and documented; tenant required
├── output                   schema; only what processes need; no internal entity shapes
├── failure classes          the subset of Part VII.2 this step can return, each with its meaning
├── idempotency              key template (opaque ids only, tenant included, I-43, I-158)
│                            and what a repeated call with the same key returns
├── side-effect class        none | internal (own data) | external (vendor, money, access, infra)
├── compensation             compensating step contract ref, or "none: forward-only", or "not needed"
├── unknown-outcome lookup   how to find the outcome of a call that timed out (query step ref)
├── latency class            instant | short | long-running (heartbeats) | human
├── deadline                 declared default and maximum (`step.deadline` source)
├── concurrency key          optional: resource key the provider serializes on
├── rate and capacity        limits the provider enforces per tenant and in total
├── data classes             public | internal | personal | secret in input and output
└── conformance suite ref    the suite every implementation passes (O-25)
```

Rules for every step contract:

- [ORC-002.13] A step does one thing, inside one feature, through that feature's service. A step never calls another feature's step; composition belongs to the process (O-52).
- [ORC-002.14] Every step with a side effect is idempotent by key (O-64). The key is supplied by the engine, never generated by the provider.
- Every step with an external side effect declares either a compensation or that it is forward-only. "Not decided" fails CI.
- A step with latency class `long-running` sends heartbeats at `step.heartbeat_interval`, so the engine can tell a slow step from a dead worker.
- [ORC-002.15] Errors are returned as failure classes (Part VII.2), never as raw exceptions, vendor codes or HTTP statuses.

### 3.2 Process contract (O-21, MUST)

Published by the process owner in `contracts/processes/{owner}/v{n}/{process}.process.yaml`. This is what callers rely on.

```text
process contract {owner}.{process}@v{n}
├── identity                 name · majorVersion · owner feature · owning team · on-call
├── trigger                  command | event | schedule | parent process
├── business key             template; duplicates with the same key are rejected or joined (OC-01)
├── input · output           schemas
├── outcomes                 the terminal states and what each means to the caller
│   ├── completed            output available
│   ├── rejected             a business rule refused; reason code
│   ├── compensated          stopped and counteracted; reason code
│   ├── failed               could not complete or compensate; manual item created
│   └── cancelled            stopped on request
├── status model             stages visible to users and operators, with wording
├── signals · queries        refs to signal and query contracts (3.3)
├── events emitted           integration events on terminal states and declared stages
├── deadline · SLO           `process.deadline`, `slo.success`, `slo.latency` with sources
├── priority class           critical | normal | background (Part IV.4)
└── step contracts used      provider.step@version list (generated from the definition)
```

### 3.3 Signal and query contracts (O-22, MUST)

A running instance is talked to only through declared signals (inputs that change what it does) and queries (read-only views of its state).

```text
signal {owner}.{process}.{signal}@v{n}
├── payload schema           validated before delivery (OC-44)
├── allowed in stages        delivering outside them is rejected, not ignored silently
├── authorization            who may send it (principal scopes)
├── idempotency              signal id; duplicates are ignored
└── effect                   which gate it opens or which branch it selects

query {owner}.{process}.{query}@v{n}
├── response schema          public status only; no internal state
└── authorization            who may read it
```

[ORC-002.16] Unknown signals, signals for completed instances and malformed signals are rejected with a recorded reason, never dropped silently.

### 3.4 Process state schema (O-23, MUST)

- Instance state is a versioned schema owned by the process owner, namespaced by step id: each step writes only to its own namespace (O-44).
- State holds identifiers and small values; large data lives in storage and state holds a reference (O-81).
- A new state schema version comes with an upcaster from every version still present in running or retained instances.

### 3.5 Compatibility rules (O-24, MUST)

Integration Contract Part X (expand, migrate, contract; readers before writers) applies to every contract above, with these orchestration-specific additions:

- [ORC-002.17] **Step contracts.** Adding an optional input or output field is compatible. Adding a failure class a step can return is **breaking**: every process using the step must declare a policy for it first (O-62). Changing a step's side-effect class, idempotency semantics, compensation or latency class is breaking.
- **Version retirement.** A step contract major version is retired only when no running instance is pinned to a definition that uses it, and no retained history needs it for replay (O-95).
- [ORC-002.18] **Process contracts.** Adding an outcome, a stage visible to callers, or a required input field is breaking for callers.
- [ORC-002.19] **Signals.** A new required payload field is breaking; senders built against the old version keep working until it is retired.

### 3.6 Verification (O-25, MUST)

- **Step conformance.** Every step contract ships a conformance suite (Integration Contract I-21). The provider's real implementation passes it against real infrastructure: same outputs, same failure classes, same behaviour on a repeated idempotency key, same unknown-outcome lookup.
- **Consumer expectations.** Each process owner publishes the interactions it relies on for each step (inputs it sends, output fields it reads, failure classes it handles). Provider CI replays them against the new build; a failure blocks the provider's deploy (Integration Contract I-32).
- **Policy completeness against the contract.** When a provider adds a failure class, CI fails for every process that has no policy for it, and blocks the provider's change until those processes are updated (O-62).

