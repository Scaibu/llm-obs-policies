## Part VI: Where Complex Logic Lives

"Complex logic in one place" is the requirement most likely to turn the orchestrator into a monolith. The rule is simple: the orchestrator holds **routing logic** (what runs next, given what has happened), and features hold **business logic** (whether something is allowed, what a value is, what the outcome means).

### 6.1 The split (O-50, MUST)

- **In the process definition:** order, conditions on process state, joins, gates, policies, deadlines, which provider to call.
- **In provider features:** validation of business rules, calculations, state machines, decisions about the entity they own.
- **A test for each piece of logic:** if the decision would still be needed when the feature is called without the process (from a user request, a CLI command, an event), it belongs in the feature.

### 6.2 Routing rules as decision tables (O-51, MUST)

- Branching conditions are decision tables in the process owner's rules file (`domain/rules/{owner}.{process}.rules`), using the kernel `RuleTable` (priority, deny-override, closed by default).
- [ORC-006.01] Rules read only process state and engine time. They never call providers.
- Every rule table has tests for every row, and the validator checks that every branch a rule can select exists in the graph.

### 6.3 Composition only through the process (O-52, MUST)

- [ORC-006.02] A step never calls another step, another provider, or another process directly. If a step needs something from another feature, the process provides it as input, or the dependency becomes a separate step.
- A process may start a **sub-process** as a step: the child has its own definition, version, history and owner. The parent waits on its outcome like any other step.
- Sub-processes are used when a group of steps is reused by several processes, owned by a different team, or large enough to need its own history limits.

### 6.4 Bounded loops and dynamic steps (O-53, MUST)

- Loops (retry until a condition holds, process items as they arrive) declare a maximum iteration count and a total time limit; unbounded loops fail validation.
- [ORC-006.03] Steps chosen at runtime (from data) come from a declared, finite set of step contracts. A process never dispatches a step whose contract was not listed in its definition.
- Long or open-ended loops restart as a new run of the same instance ("continue as new") before reaching `engine.max_history_events`, carrying only the state they need.

### 6.5 Escalation to people (O-54, MUST)

When logic is too uncertain to automate (conflicting data, an unknown vendor state, a failed compensation), the process creates a **manual item** instead of guessing. A manual item carries: the instance, the step, the failure class, the full history link, the choices available to the person, an owner and `manual.response_deadline`. The person's decision returns to the process as a signal and is recorded in history.

### 6.6 Function structure of the split (realizes O-50 to O-54)

This section shows where each kind of logic sits, the functions involved, and how a decision travels from the process definition to a provider's business rules and back. Nothing here adds a rule; it makes the existing rules readable as a flow.

#### 6.6.1 The test that decides where logic goes

```mermaid
flowchart TD
    L["A piece of logic"] --> Q1{"Would it still be needed when the<br/>feature is called without the process?<br/>user request, CLI, event"}
    Q1 -- "yes" --> F["Belongs in the provider feature<br/>service or rules file"]
    Q1 -- "no" --> Q2{"Does it read only process state<br/>and engine time?"}
    Q2 -- "yes" --> R["Belongs in the process definition<br/>routing rule table"]
    Q2 -- "no" --> Q3{"Does it need data from a feature?"}
    Q3 -- "yes" --> S["Add a step that fetches the data,<br/>then route on its output"]
    Q3 -- "no" --> Q4{"Does it perform I/O,<br/>read the clock or generate ids?"}
    Q4 -- "yes" --> ST["Belongs in a step or in the engine<br/>never in decision logic"]
    Q4 -- "no" --> R
```

#### 6.6.2 What lives where

| Decision | Lives in | Why | Reference |
| --- | --- | --- | --- |
| Which step runs after step A | Process definition (dependency kinds) | Order is the process's concern and must be validated as data. | [O-30](#41-dependency-kinds-o-30-must) [ORC-006.04] |
| Whether a branch is taken (for example a production request needs approval) | Process owner's rule table over process state | Pure function of state and engine time; testable per row. | [O-51](#62-routing-rules-as-decision-tables-o-51-must) [ORC-006.05] |
| Whether the entity may change (limits, eligibility, pricing, validity) | Provider feature's service and rules | Needed whenever the feature is called, with or without the process. | [O-50](#61-the-split-o-50-must) [ORC-006.06] |
| Which provider is called | Process definition (`uses` a step contract) | The process chooses capabilities; the provider hides how. | [O-20](#31-step-contract-o-20-must), [O-52](#63-composition-only-through-the-process-o-52-must) [ORC-006.07] |
| What a step failure means | Provider's step handler maps it to a failure class | Providers know their errors; processes know their reactions. | [O-61](#72-failure-classes-o-61-must) [ORC-006.08] |
| What to do about a failure class | Policy (profile, stage, step override) | One decision per (step, class), checked for completeness. | [O-62](#74-policy-resolution-and-completeness-o-62-must) [ORC-006.09] |
| Whether a retry is safe | Step contract (idempotency, side-effect class) | Only the provider knows whether repeating is harmless. | [O-64](#75-idempotency-keys-for-steps-o-64-must) [ORC-006.10] |
| Who may approve or send a signal | Signal contract plus platform authorization | Authorization is a platform concern, declared per signal. | [O-22](#33-signal-and-query-contracts-o-22-must) [ORC-006.11] |
| Whether a process may start for a tenant | Start rule in the definition plus the tenant directory | The directory owns tenant status; the process owns its precondition. | OC-03, OC-08 |
| How long to wait, how often to retry | Declared parameters | Numbers are never written in rules or code. | [O-04](#05-declared-parameters-o-04-must) [ORC-006.12] |
| What to do when logic is too uncertain | Manual item to a person | The process never guesses. | [O-54](#65-escalation-to-people-o-54-must) [ORC-006.13] |

#### 6.6.3 How a routing decision reaches business logic

```mermaid
sequenceDiagram
    participant SCH as Scheduler (engine)
    participant RT as Rule table (process owner)
    participant DSP as Dispatcher (engine)
    participant H as Step handler (provider)
    participant SV as Service (provider)
    participant RL as Rules (provider)
    SCH->>RT: evaluateRule(table, state, engine.now)
    RT-->>SCH: selected branch (reads state only)
    SCH->>DSP: decide(DispatchStep for that branch)
    DSP->>H: task with input, key, token, deadline
    H->>SV: service operation (same key)
    SV->>RL: business rules decide what is true
    RL-->>SV: allowed or rejected
    SV-->>H: Result
    H-->>DSP: StepOutcome mapped to failure class
    DSP-->>SCH: onStepResult then resolvePolicy
```

The only code that crosses from the orchestrator side to the provider side is the task. The only thing that comes back is a classified outcome.

#### 6.6.4 Routing rules (O-51)

```text
routing (process owner: domain/rules/{owner}.{process}.rules)
├── evaluateRule(table, state, engine.now) → RuleResult | NoMatch              [kernel RuleTable]
│   ├── selectRows(table, state) → Row[]                                       conditions over state only
│   ├── resolveRows(rows) → Row                                                priority, deny-override
│   ├── NoMatch ──► closed by default: the branch is not taken
│   └── recordRuleDecision(table, row, inputDigest) → void                     [engine][log]
├── branchTargets(table) → StepNode[]                                          used by the validator
│   └── every branch a row can select exists in the graph                      (O-35)
└── tests: one test per row and per branch; engine time controlled by the test
```

#### 6.6.5 Sub-processes and composition (O-52)

```text
startChild(instance, node.childProcess, input) → ChildRef                      [engine]
├── ensureChildContractActive(node.childProcess)                               (OC-06)
├── childBusinessKey(instance, node) → string                                  derived from the parent's key and step id
├── pinChildVersion(node.childProcess) → DefinitionVersion                     own version, own history (O-90)
├── linkParentChild(instance, child)                                           recorded in both histories
└── createInstance(...)                                                        same path as startProcess

onChildTerminal(instance, node, childOutcome) → Decisions                      (OC-59)
├── toStepOutcome(childOutcome) → StepOutcome                                  completed ──► succeeded · rejected ──► rejected
│                                                                              compensated or failed ──► failed class per child contract
├── classify(outcome) → FailureClass
├── resolvePolicy(node, class, definition) → Action
└── applyAction(action, instance, node) → Decisions

onParentCancelled(parent) → void                                               (OC-60)
├── cancel(child) for every running child
└── await child compensations before running the parent's own compensations
```

[ORC-006.14] A step never calls a step, a provider or a process directly. If a step needs something from another feature, the process passes it in as input, or the need becomes its own step (O-52).

#### 6.6.6 Bounded loops and dynamic steps (O-53)

```text
loopControl(node.loop, state, engine.now) → Continue | Stop(reason)
├── iterationsLeft(node.loop.maxIterations, state) → bool
├── timeLeft(node.loop.totalTimeLimit, loopStartedAt, engine.now) → bool
├── continueCondition(node.loop.until, state) → bool                           rule over state only
├── iterationKey(instance, node, iteration) → string                           (O-64, suffix :{iteration})
└── limit reached ──► Stop(exhausted) ──► apply the node's onExhausted policy

selectDynamicStep(node.dynamic, state) → StepContractRef
├── candidate(state) → name                                                    from data
├── ensureInDeclaredSet(candidate, node.dynamic.allowed) → Result              finite set listed in the definition
└── not in the set ──► invalid (never dispatched)

historyGuard(engine.max_history_events) → continueAsNew                         (OC-57)
└── continueAsNew(instance, carryState) → InstanceRef                          carries only the state it needs
```

#### 6.6.7 Escalation to people (O-54)

```mermaid
stateDiagram-v2
    [*] --> Open: createManualItem
    Open --> Overdue: manual.response_deadline passes
    Overdue --> Open: escalated to the next owner level
    Open --> Resolved: resolveManualItem
    Resolved --> [*]: decision delivered as a signal and recorded
```

```text
createManualItem(instance, node, class, choices, owner, manual.response_deadline) → ManualItem   (O-54)
├── buildContext(instance, node, class) → Context              instance, step, failure class, history link, last outcomes
├── allowedChoices(node, class) → Choice[]                     only actions that ensureAllowed accepts for this step
│                                                              retry, skip (optional only), alreadyHandled, compensate, fail, resume
├── assignOwner(owner, escalationChain) → Owner
├── startTimer(item, manual.response_deadline) → void
└── recordManualItemCreated(instance, item) → void             [engine][log]

onManualOverdue(item) → Decisions                              (OC-43)
└── escalateToNextLevel(item) or applyOnTimeout(item)

resolveManualItem(item, decision, evidence, ctx) → Result      (operator action, audited)
├── authorizeResolver(ctx.principal, item) → Result            [error]
├── ensureItemOpen(item) → Result                              [error]
├── ensureChoiceAllowed(item.choices, decision) → Result       [error]
├── deliverSignal(instance, "manual.resolved", decision)       the person's decision returns as a signal
└── recordDecision(instance, principal, decision, evidence)    [engine][log]
```

The person's decision `alreadyHandled` makes the process record the fact and skip the corresponding action (OC-52).

#### 6.6.8 References for Part VI

| Topic | Rules | Checks | Part XII functions | Integration Contract |
| --- | --- | --- | --- | --- |
| The split | [O-50](#61-the-split-o-50-must) | OC-26, OC-27 | `decide`, `dispatchStep` | none [ORC-006.15] |
| Routing rules | [O-51](#62-routing-rules-as-decision-tables-o-51-must), [O-45](#55-determinism-o-45-must) | OC-11, OC-65 | `conditionHolds`, `evaluateRule` | none [ORC-006.16] |
| Composition and sub-processes | [O-52](#63-composition-only-through-the-process-o-52-must) | OC-59, OC-60 | `startChild`, `onChildTerminal` | none [ORC-006.17] |
| Bounded loops | [O-53](#64-bounded-loops-and-dynamic-steps-o-53-must) | OC-57 | `loopControl`, `historyGuard`, `continueAsNew` | none [ORC-006.18] |
| Escalation | [O-54](#65-escalation-to-people-o-54-must) | OC-43, OC-52 | `createManualItem`, `resolveManualItem` | none [ORC-006.19] |

---

