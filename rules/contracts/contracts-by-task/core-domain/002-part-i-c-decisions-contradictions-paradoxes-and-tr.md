## Part I-C — Decisions, contradictions, paradoxes and trade-offs

### I-C.1 How a decision is made

The first question is not "which option is best" but "how expensive is it to be wrong". Amazon's 2015 shareholder letter splits decisions into one-way doors (hard or impossible to reverse) and two-way doors (cheap to reverse), and warns against running the slow process on both.

```text
DECISION PROCEDURE
│
├── 1  classify     one-way door or two-way door
│   ├── one-way     data model, public API shape, event schema, tenancy boundary, money handling
│   │               slow path: options compared, pre-mortem, owner sign-off, record before code
│   └── two-way     internal naming, an adapter choice behind a port, a rule-table row
│                   fast path: the person closest decides, record after, revisit trigger set
│
├── 2  options      the do-nothing option plus the real alternatives; no strawmen
├── 3  criteria     written down before any option is scored, in the order of I-C.2
├── 4  pre-mortem   "a year from now this failed; why?" (Klein); each answer becomes a risk or an edge case
├── 5  decide       one named owner; after the record is written, everyone commits to it
├── 6  record       decision record (I-C.6): context, decision, consequences, status (Nygard)
└── 7  revisit      a concrete trigger in the record, a signal or a date, never "later"
```

### I-C.2 The order of criteria

When two good things compete, this order decides. It follows your own stated priority that safety and debuggability come before performance.

| Rank | Criterion | Example of it winning |
| --- | --- | --- |
| 1 | Correctness and safety: invariants, tenant isolation, security, money | Reject a request rather than risk a cross-tenant write |
| 2 | Debuggability | Keep detailed spans and stable error codes even at a runtime cost |
| 3 | Compatibility with existing contracts and clients | Add a field rather than rename one |
| 4 | Simplicity | A named atomic unit with a fixed lock order instead of a clever, ad hoc lock scheme |
| 5 | Performance | Optimise only with a measurement that names the bottleneck |
| 6 | Cost | Spend more compute rather than weaken ranks 1 to 4 |

### I-C.3 Contradictions: two rules that cannot both hold

```text
CONTRADICTION FOUND
│
├── 1  confirm        write the concrete case where both rules apply and disagree
│                     no concrete case means no contradiction, only a wording problem
├── 2  locate         inside one contract (a defect in it) or between two contracts
├── 3  precedence     the contract that owns the topic wins (Part 0.1); the other is corrected (A.2)
├── 4  no owner       neither owns it: an owner decision, listed in Part 0.3
├── 5  until decided  take the safer reading: reject rather than accept, fail closed, keep data
├── 6  record         decision record plus a Gap Register entry; both rules cite the decision
└── 7  lock it        a test that encodes the decided behaviour, so the conflict cannot return quietly
```

Two examples from these contracts: Integration I-31 against Data DC-100 (unknown fields), and 412 against 409 for a failed If-Match. Both are decided in API Part 0.

### I-C.4 Paradoxes: two things that look opposed and are both true

A paradox is not resolved by picking a side. It is resolved by finding the boundary where each side applies.

| Paradox | Why both sides are true | Where the boundary sits here |
| --- | --- | --- |
| Be strict and be tolerant | Strict parsing protects the domain; tolerance keeps old and new clients working | Tolerance at the wire edge only where a contract says so (I-31); strictness from the schema inward (DM-03) |
| Consistent and available | Under a partition you lose one (CAP). Without one, you still trade latency for consistency (Abadi, PACELC) | Strong consistency inside one atomic unit, however many aggregates it names; eventual consistency to every other store through events (DM-22, DM-106) |
| Move fast and be safe | Checks slow each change; bugs slow everything | Safety is made cheap and automatic (types, lints, property tests), so speed comes from not debugging |
| Do not repeat yourself, and stay decoupled | Shared code removes duplication but couples teams | Duplicate across features; share only through published contracts and kernel capabilities (Structure) |
| Rich model and pure functions | Behaviour belongs with data; decisions should be testable in isolation | Entities guard invariants; decisions are pure rules and machines (DM-31) |
| General and simple | Generality avoids rework; it also adds code nobody needs yet | Add an abstraction when a second real implementation exists |

### I-C.5 Trade-offs: how one is stated

Every trade-off is written in one sentence with four parts: *we choose X over Y, because Z, we accept cost C, and we will know we were wrong when signal S appears.* A trade-off without S cannot be revisited, so it is incomplete.

| Choice made in these contracts | Over | Because | Accepted cost | Wrong when |
| --- | --- | --- | --- | --- |
| Optimistic compare-and-set (DM-24) | Row locks held across a request | No lock is held while waiting on a person or a network | Losers must re-read and retry | Conflict rate on one aggregate stays high (Measurement Contract signal) [DOM-002.01] |
| Transactional outbox (G-09) | Publishing straight to the broker | State and event cannot disagree | Delivery is delayed by the relay | Relay lag breaks a stated freshness need |
| All-or-nothing atomic unit (DM-22) | One aggregate per transaction | No half-done state; one place to reason about a rule that needs several aggregates | Bigger locks, deadlock risk, a unit that tends to grow | A unit passes core.unit.max\_aggregates or needs another feature: make it a workflow with undo |
| 404 that hides existence (API step 13) | 403 that is clearer | No information leak across tenants | Harder support conversations | Never, for cross-tenant resources [DOM-002.02] |
| Detailed tracing (Observability v4.0) | Lower overhead | Debuggability ranks above performance | Compute and storage cost | Overhead is measured as the bottleneck; then it is switched off by flag, not deleted |

### I-C.6 Decision record template

```text
DECISION RECORD  <number>  <short title>
│
├── status         proposed · accepted · superseded by <number>
├── door           one-way · two-way
├── context        the forces at play, the contracts involved, the concrete case
├── options        each with its cost; the do-nothing option included
├── decision       what was chosen, by whom, on which criteria rank (I-C.2)
├── trade-off      X over Y, because Z, cost C, wrong when S (I-C.5)
├── consequences   rules added or changed, tests added, edits to other contracts
└── revisit        the signal or date that reopens it
```

The Structure Contract does not yet name a place for decision records. Edit A.2-2 proposes one, so this contract adds no path on its own.

## Part I-D — How to design each piece

Part I-A shows how to think about a command. This part shows how to build each piece: the decision table, the edge cases, the invariants, the concurrency and the states, and how to stop yourself adding what is not needed. Use it in order, with a pencil, before you write any rule row or test.

**DM-110.** Every rule row, state, field, event, parameter, edge case and invariant MUST name the requirement or incident that needs it. One that cannot is removed. This is checked at review and at the merge gate.

### I-D.1 How to design a decision table (truth table)

A decision table answers one question for every possible combination of facts, with no gap and no overlap.

```text
DESIGN A DECISION TABLE   one decision, one table
│
├── 1  name        one question with a closed set of answers
├── 2  conditions  facts already in hand, no remote call; each is yes or no, or a short fixed list
├── 3  outcomes    every answer, each refusal included, with the error it maps to (Part V)
├── 4  grid        every combination of conditions: two to the power n rows for n yes-or-no
│                  conditions
├── 5  fill        an outcome in every row; a blank row is a defect
├── 6  merge       rows with the same outcome may merge into one 'any' row only if a test proves it
├── 7  priority    when several refusals apply, the table says which one wins
├── 8  impossible  a row that cannot happen is made impossible by a type; if it does happen it is a
│                  defect
├── 9  split       too many conditions to read at a glance: split into two decisions
└── 10 prove       one test per row, and one test that exactly one row matches every input
```

Example, illustrative only, not a rule of this platform: may a cluster be created? Three yes-or-no conditions give eight combinations. Rows with a ✗ in the first column are merged because the outcome does not depend on the other two.

| Row | Allowed to act | Within plan limit | Tenant active | Outcome | Inputs covered |
| --- | --- | --- | --- | --- | --- |
| 1 | ✗ | any | any | deny: not allowed (shown as not found or forbidden, DM-53) | 4 [DOM-002.03] |
| 2 | ✓ | ✓ | ✓ | allow | 1 |
| 3 | ✓ | ✓ | ✗ | deny: tenant not active | 1 |
| 4 | ✓ | ✗ | ✗ | deny: tenant not active (wins over the limit) | 1 |
| 5 | ✓ | ✗ | ✓ | deny: plan limit reached | 1 |
|  |  |  |  | Total: 8 inputs, all covered once | 8 |

### I-D.2 How to design edge cases

An edge case is a situation where the normal path is not enough and the right answer is not obvious. The aim is a list in which every case has an expected result and a proof, and no two cases are the same case.

```text
FIND EDGE CASES   walk each axis; every case needs an expected result
│
├── 1  axes        size, repeat, order, time, failure point, actor change, unknown outcome, data
│                  shape
├── 2  ask         for every input, step and dependency: what is the odd value on each axis
├── 3  pair        write the case as one line: situation, expected result, the proof that checks it
├── 4  merge       two cases with the same expected result and the same cause are one case
├── 5  decide      a case with no expected result is a question for the owner, not a test
├── 6  place       put it in the group of the lens that found it (I-A.2) and give it the next number
└── 7  stop        stop when a full walk of the axes finds no new expected result
```

| Axis | Ask | Example case |
| --- | --- | --- |
| Size | zero, one, many, the declared maximum, one past it | a unit would exceed its maximum (DM-EC-45) |
| Repeat | the same command twice, the same key twice | a retry after a crash (DM-EC-38) |
| Order | swapped, late, missing, duplicated | events of two aggregates swapped (DM-EC-57) |
| Time | late, early, the clock moves backwards | a clock that moves back (DM-EC-58) |
| Failure point | each step fails, is slow, dies, loses its reply (table below) | the process dies after commit (DM-EC-42) |
| Actor change | authority, tenant state or ownership changes in the middle | a principal revoked mid-process (DM-EC-67) |
| Unknown outcome | the remote side did the work and the reply was lost | DM-EC-51 |
| Data shape | unknown field, absent versus null, empty, very long | unknown event fields (DM-EC-63) |

The failure-point axis is a table of its own. Fill every cell for every step of the command path; a blank cell is an unasked question.

| Step of the command path | Step fails | Step is slow past the deadline | Process dies before commit | Process dies after commit |
| --- | --- | --- | --- | --- |
| 1 load | 503 if the store is down; 404 if absent | 504; nothing written | nothing written; the retry runs everything | not applicable |
| 2 authority | 404 or 403 (DM-53); 503 if the check is down | 504; nothing written | as step 1 | not applicable |
| 3 version | VersionConflict | 504; nothing written | as step 1 | not applicable |
| 4 machine | 409 STATE\_CONFLICT | 504; nothing written | as step 1 | not applicable |
| 5 rules | 422 RULE\_VIOLATED | 504; nothing written | as step 1 | not applicable |
| 6 apply | InvariantViolation: 500, rolled back | 504; nothing written | as step 1 | not applicable |
| 7 commit | VersionConflict if the compare-and-set loses; 503 if the store is down; all rolled back | 504 only if nothing committed; otherwise the result is returned or recorded as unknown (DM-39) | nothing visible; the retry reuses the stored ids | change and events exist; the retry replays the stored response |
| 8 map | 500, a defect; the change is already committed | not applicable | not applicable | the retry replays the stored response |

### I-D.3 How to design an invariant

An invariant is true after every commit, whatever happened. If you cannot say how a break would be noticed, it is a wish.

```text
DESIGN AN INVARIANT   from the thing that must never happen
│
├── 1  never       write what must never be true, in plain words
├── 2  always      turn it into a statement that is true after every commit
├── 3  scope       one object, one unit, or the whole system over time (table below)
├── 4  holder      choose the strongest holder that works: type, store constraint, root method,
│                  rule, monitor
├── 5  detect      say how a break is noticed in production; a break nobody can see is a wish, not
│                  an invariant
├── 6  prove       a property test that tries to break it, then a mutation run to check the test can
│                  fail
└── 7  alert       one alert per class of break; a break of an invariant is a defect, never a user
                   error
```

| Kind | True when | Who sees a break | Held by, strongest first |
| --- | --- | --- | --- |
| Object invariant | after every method of one aggregate | the root method, at once | type, then root method with checkInvariants |
| Unit invariant | after the commit of one unit | the unit, before commit | store constraint, then unit check |
| System invariant | eventually, across stores | reconciliation and a lag alert | reconciliation, then monitor |
| Precondition | before a command runs | the caller, as a refusal | machine or rule, not an invariant |
| Rule | as the owner decides today | the owner | a decision table; the owner can change it |
| Wish | nothing holds it | nobody | delete it, or give it a holder |

### I-D.4 How to design concurrency

Concurrency is about pairs: two things that can touch the same data at once. Find the pairs first, then pick the simplest mechanism that makes the result equal to some one-at-a-time order. The concurrency tree of Part I-A helps pick; the table below lists the mechanisms this contract uses.

```text
DESIGN CONCURRENCY   find the pairs, pick one mechanism, write the timeline
│
├── 1  pairs       list who can touch the same thing at once: two users, user and timer, consumer,
│                  process, retry
├── 2  avoid       can one owner hold it so there is no pair? if so, stop here
├── 3  mechanism   choose from the table below, strongest and simplest first
├── 4  timeline    write both commands step by step and say the final state; it must equal some one-
│                  at-a-time order
├── 5  loser       say what the loser does: wait, fail with VersionConflict, or re-read and decide
│                  again
├── 6  order       if a unit holds several aggregates, lock them in the fixed order (DM-101)
└── 7  prove       force the interleaving at every step boundary in a test; never rely on sleeps or
                   luck
```

| Situation | Mechanism | The loser sees |
| --- | --- | --- |
| Same aggregate, same moment | compare-and-set on the version (DM-24) | VersionConflict; re-read, decide again |
| Name unique within a tenant | the store's unique constraint is the truth | DuplicateResource |
| Several aggregates in one unit | fixed lock order (DM-101) | waits, then the normal rules apply |
| A shared limit | a counter aggregate in the same unit (DM-83) | 422 PLAN\_LIMIT\_REACHED |
| The same command twice | the idempotency record (DM-80) | the stored response |
| A process and a user | the machine decides on the stored state | 409 STATE\_CONFLICT |
| A consumer sees a duplicate | the inbox by event id | ignored and counted |

The timeline of two commands on one aggregate, written step by step:

| Time | Command A | Command B | Stored version |
| --- | --- | --- | --- |
| t1 | reads version 5 |  | 5 |
| t2 |  | reads version 5 | 5 |
| t3 | writes version 6: accepted |  | 6 |
| t4 |  | writes expecting 5: refused with VersionConflict | 6 |
| end | applied | told to re-read and decide again | 6 |

### I-D.5 How to design states

A state exists only if it changes what some command may do. Facts that do not change any answer are fields. Every cell of the matrix is decided; ✗ means InvalidTransition, which the wire shows as 409 STATE\_CONFLICT.

```text
DESIGN STATES   a state exists only if it changes some answer
│
├── 1  facts       list what is true over the life of the thing
├── 2  split       a fact that changes what a command may do is a state; any other fact is a field
├── 3  test        merge two states if every command gets the same answer in both
├── 4  commands    list every command and every event that can arrive, timers included
├── 5  matrix      fill every state by command cell: next state, or a refusal; no blank cell
├── 6  ends        name the terminal states and make sure every other state can reach one
├── 7  waits       every state that waits for something has a timeout transition
├── 8  moving      say what is allowed while a process holds the thing in a moving state
├── 9  failure     name the failed and undone states; RollbackFailed is the one that needs a human
└── 10 draw        check for unreachable states and dead ends; a state nobody can reach is deleted
```

Example, illustrative only: a resource that is requested, provisioned and deleted.

STATE × COMMAND, every cell is decided; ✗ means InvalidTransition.

| State | Approve | Complete | Fail | Retry | Delete |
| --- | --- | --- | --- | --- | --- |
| requested | ► provisioning | ✗ | ✗ | ✗ | ► deleted |
| provisioning | ✗ | ► ready | ► failed | ✗ | ✗ |
| ready | ✗ | ✗ | ✗ | ✗ | ► deleted |
| failed | ✗ | ✗ | ✗ | ► provisioning | ► deleted |
| deleted | ✗ | ✗ | ✗ | ✗ | ✗ |

The five kinds of state and the rule each one carries:

| Kind of state | Meaning | Rule |
| --- | --- | --- |
| initial | where the thing starts | exactly one |
| waiting | needs something from outside | has a timeout transition (DM-INV-29) |
| moving | a process holds it | commands other than cancel get 409 |
| terminal | nothing leaves it | no transition leaves it (DM-INV-05) |
| failure | a process failed or was undone | has a way to a terminal state, or is RollbackFailed |

### I-D.6 How to avoid what is not needed

Most damage in a large design comes from additions that nobody needed. The test is simple: no named need, no addition.

```text
KEEP FOCUS   add nothing that cannot name its need
│
├── 1  need        which requirement or incident needs this? name it; no name, no addition
├── 2  harm        what breaks without it? a failing test or a named harm; none means leave it out
├── 3  reuse       does an existing rule, role or table already cover it? then extend that, add
│                  nothing new
├── 4  owner       who owns it and pays to keep it right? no owner, no addition
├── 5  door        can it be removed later without a data change? if not, it is a one-way door (I-C)
└── 6  record      when the answer is no, write 'considered, not done' with the reason in the Gap
                   Register
```

What to cut:

| Smell | What to do |
| --- | --- |
| a setting nobody asked for | delete it |
| a layer that only forwards calls | remove the layer |
| a helper, common or misc folder | forbidden (DM-10); put the code in its role [DOM-002.04] |
| a state, field or event nobody reads or consumes | delete it |
| a parameter with no owner or source | delete it, or mark OWNER SETS and find the owner |
| a rule row, edge case or invariant with no test that can fail | write the test or delete it |
| a second way to do what one way already does | keep one, delete the other |

One exception keeps this from becoming a reason to postpone everything: things that are expensive to change later are decided early, and things that are cheap to change later are decided late.

| Decide early, even if not needed yet | Decide late, when the need is real |
| --- | --- |
| public contract shape, error codes | internal helper structure |
| id format and tenant isolation | caching and speed tricks |
| event schema and its version | new read models |
| the atomic unit boundary of a command | extra reports and views |
| lock order and undo steps | convenience options |

