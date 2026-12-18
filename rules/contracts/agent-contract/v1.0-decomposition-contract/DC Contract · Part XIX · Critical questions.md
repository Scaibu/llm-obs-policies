# DC Contract · Part XIX · Critical questions

Dec 17, 2026 · @Chief

These are the questions an agent asks itself at each stage, and that a reviewer asks of a finished run. Each question has a part it comes from and an answer that would block progress. A question whose answer is not written down counts as unanswered. Question IDs are DCQ-01 to DCQ-32 for the run, and DMQ-01 to DMQ-10 for the method itself. Rule IDs are DC-155 to DC-157.

## XIX.0 When the questions are asked

```mermaid
flowchart LR
  A[Before work: DCQ-01 to 06] --> B[Reduction: DCQ-07 to 10]
  B --> C[Split: DCQ-11 to 16]
  C --> D[Interfaces and schedule: DCQ-17 to 20]
  D --> E[Solve and verify: DCQ-21 to 25]
  E --> F[Merge: DCQ-26 to 28]
  F --> G[Failure and delegation: DCQ-29 to 31]
  G --> H[Report: DCQ-32]
  H -.-> M[After the run: DMQ-01 to 10]
```

## XIX.1 Before work

| ID | Question | A blocking answer |
| --- | --- | --- |
| DCQ-01 | Who asked for this, and who decides when it is done? | Nobody named (DE-01) |
| DCQ-02 | What test on the final state decides success? | “It will be obvious” (DE-01) |
| DCQ-03 | Is this the problem behind the request, or a symptom of it? | They differ (DE-03) |
| DCQ-04 | What would make the goal unreachable, and is any of it already true? | A failure condition holds (DE-02) |
| DCQ-05 | What is the budget, and what happens if it is exceeded? | Unknown budget |
| DCQ-06 | Is any part of this unsafe or not mine to do? | Yes (DE-20) |

## XIX.2 Reduction to first principles

| ID | Question | A blocking answer |
| --- | --- | --- |
| DCQ-07 | Which premises are facts, which assumptions, which conventions, which beliefs? | Unclassified premises |
| DCQ-08 | Which assumptions are load-bearing, and what test would refute each? | A load-bearing assumption with no test |
| DCQ-09 | What would I do if I were starting with no existing solution? | Not considered |
| DCQ-10 | Have I compared at least dc.min\_candidate\_approaches approaches? | One approach only |

## XIX.3 Splitting

| ID | Question | A blocking answer |
| --- | --- | --- |
| DCQ-11 | Is this node trivial or atomic, so that splitting would only add cost? | Yes, and it is being split anyway |
| DCQ-12 | Where is the seam with least coupling, and what is its gain? | Gain not positive (DE-05) |
| DCQ-13 | Does every goal and constraint have exactly one owner? | Coverage defect above 0 |
| DCQ-14 | Which logical form is this split, and what are its three obligations? | Form not stated (L.1) |
| DCQ-15 | Is any child doing work no card asked for? | Scope creep |
| DCQ-16 | Would a stranger understand each child’s card on its own? | No |

## XIX.4 Interfaces and schedule

| ID | Question | A blocking answer |
| --- | --- | --- |
| DCQ-17 | What exactly crosses each seam, with what schema, guarantees and golden example? | Undefined interface |
| DCQ-18 | Does each producer’s guarantee imply each receiver’s assumption? | Gap found |
| DCQ-19 | Is the dependency graph acyclic, and what is the critical path? | Cycle left in |
| DCQ-20 | Which risky or uncertain node can be checked first, cheaply? | Risk deferred to the end |

## XIX.5 Solving and verifying

| ID | Question | A blocking answer |
| --- | --- | --- |
| DCQ-21 | Were the acceptance tests written before solving? | No (DC-INV-14) |
| DCQ-22 | What is the smallest step whose result I can observe? | A large blind step |
| DCQ-23 | Am I stuck, and if so, have I changed method? | Same failing step repeated |
| DCQ-24 | Who checked this, and could they have shared my blind spot? | Only the solver (MM.8) |
| DCQ-25 | Which claims did no test touch? | Untested claims marked verified |

## XIX.6 Merging

| ID | Question | A blocking answer |
| --- | --- | --- |
| DCQ-26 | Is every input verified, non-stub and untainted? | No (DC-INV-04, 05, 10) |
| DCQ-27 | Which properties exist only in the whole, and who tests them? | Nobody (F6) |
| DCQ-28 | Does the result depend on merge order, and should it? | Unplanned order dependence |

## XIX.7 Failure and delegation

| ID | Question | A blocking answer |
| --- | --- | --- |
| DCQ-29 | What did the failure teach, and what is tainted by it? | Taint not computed |
| DCQ-30 | Am I continuing because it is worth it, or because of what I have already spent? | Sunk cost |
| DCQ-31 | Is delegating this worth the brief, the handoff and the check? | Delegating atom dust (DA-02) |

## XIX.8 Reporting

| ID | Question | A blocking answer |
| --- | --- | --- |
| DCQ-32 | Does the report state what was done, how sure, on what evidence, and what is still open? | Any of the four missing |

## XIX.9 Questions about the method itself

Asked after a run, by the agent or a reviewer, to improve the next run. Answers feed the pattern library (DT-14) and amendments (H.8).

| ID | Question |
| --- | --- |
| DMQ-01 | Did the decomposition mirror the problem, or the org chart, the tools or habit? |
| DMQ-02 | Where did estimates miss most, and what kind of node was it? |
| DMQ-03 | Which split cost more than it saved? |
| DMQ-04 | Which interface changed most often, and why was it drawn there? |
| DMQ-05 | Which assumption, if tested first, would have saved the most work? |
| DMQ-06 | Did any check share a blind spot with the solver? |
| DMQ-07 | Was any rule followed in letter while its purpose was missed? |
| DMQ-08 | Which parameter was at its limit most often, and should its default change? |
| DMQ-09 | What would a different agent, starting fresh, have done differently? |
| DMQ-10 | Is there a cheaper whole-problem method that made the decomposition unnecessary? |

## XIX.10 Diagrams and critical equations

**A question gate.**

```mermaid
flowchart LR
  Q[Stage questions] --> W{All answers written?}
  W -- no --> Hold[Hold: answer or escalate]
  W -- yes --> B{Any blocking answer?}
  B -- yes --> Handle[Handle per the named edge case or part]
  B -- no --> Next[Next stage]
```

**E1 The value of asking.** Skipping a question saves its cost c\_q but risks a miss with probability m\_q and cost L\_q. A question earns its place when:

```latex
m_q\, L_q > c_q
```

The questions here are the ones where this holds for nearly every non-trivial node, which is why answering them is required rather than optional.

**E2 Gate coverage.** For a stage s with question set Q\_s:

```latex
\mathrm{pass}(s) \iff \forall q \in Q_s: \mathrm{answered}(q) \wedge \neg\,\mathrm{blocking}(q)
```

## XIX.11 Rules

| ID | Rule | Level | Mode | Check |
| --- | --- | --- | --- | --- |
| DC-155 | An agent answers the questions of each stage in writing, on the node’s records, before the stage’s work is accepted. | 2 | MUST | R |
| DC-156 | A blocking answer is handled as the named part or edge case says before the run continues. | 2 | MUST | A |
| DC-157 | After a run that failed, escalated or overran its budget, the method questions DMQ-01 to DMQ-10 are answered and their lessons recorded (DT-14). | 3 | MUST | A |
