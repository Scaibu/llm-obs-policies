# DC Contract · Part I · Foundations and definitions

Dec 17, 2026 · @Chief

**Every word an agent uses to split, solve and merge has exactly one meaning, and that meaning is defined here.** A term that is not in this part is not a contract term. Rules DC-01 to DC-09. Part of the Decomposition Contract v1.0.

## I.1 The problem as an object

An agent never works on “a task”. It works on a problem object with five fields. Writing those five fields down is the first act of every piece of work, because every later rule (splitting, verifying, merging, backtracking) is defined against them.

```latex
P = (S_0,\ G,\ C,\ B,\ O)
```

| Symbol | Name | Meaning | Card field |
| --- | --- | --- | --- |
| S0 | Given state | What is true and available now: inputs, artifacts, environment, permissions, known facts | `given` |
| G | Goal predicate | A test on a final state that returns true or false, runnable or readable by someone other than the solver | `goal` |
| C | Constraints | Predicates that every intermediate and final state must satisfy | `constraints` |
| B | Budget | Limits on time, tokens, tool calls, money and risk | `budget` |
| O | Owner | The one agent or person accountable for the problem being done | `owner` |

A **solution** is an artifact a together with a **witness** w. Applying a to S0 gives a final state Sf. The solution is valid when the goal holds on Sf, every state on the way obeys the constraints, the cost stays inside the budget, and the witness lets a second party confirm all three.

```latex
\mathrm{Solved}(P, a, w) \iff G(S_f) \;\wedge\; \forall s \in \mathrm{trace}(a, S_0):\ C(s) \;\wedge\; \mathrm{cost}(a) \le B \;\wedge\; \mathrm{checks}(w, G, S_f)
```

The last conjunct is what separates a contract from a hope. A solver’s own statement that the goal holds is not a witness (DC-07).

## I.2 Glossary

| Term | Definition | Defined in |
| --- | --- | --- |
| Problem card | The written form of P = (S0, G, C, B, O) plus objective, unknowns and definition of done | I.1, Y.1 |
| Goal predicate | A true/false test on a final state; never a description of activity | DC-02 |
| Definition of done | The goal predicate plus the witness that must exist before the problem may be marked done | DC-07 |
| Constraint | A hard predicate. Breaking it makes a result invalid, whatever else it achieves | DC-03 |
| Objective | An optional ordering among valid solutions (cheaper, faster, simpler). Never a constraint | DC-03 |
| Unknown | A fact the solution depends on that is not yet established | II.4 |
| Assumption | An unknown provisionally treated as true, recorded in the assumption ledger with a test that would falsify it | X.2 |
| First principle | A claim accepted without further reduction because it is directly observed, defined, or a hard constraint given by the requester | II.1 |
| Sub-problem | A problem whose goal, given state and constraints are derived from a parent problem | III.1 |
| Decomposition | A set of sub-problems, the interfaces between them, the dependency edges and the merge operator that rebuilds the parent | III.1 |
| Seam | The place where a problem is cut. A good seam has a narrow interface | III.3 |
| Interface | Everything that crosses a seam: data, artifacts, assumptions and timing | IV.1 |
| Interface contract | The written promise at a seam: what the producer outputs and what the consumer may rely on | IV.2 |
| Atom | A sub-problem that passes the atomicity test and is solved directly, without further splitting | III.5 |
| Decomposition tree | The tree of problems from the root to the atoms. With shared sub-problems it becomes a directed acyclic graph (the decomposition graph) | V.1 |
| Frontier | The set of nodes that are ready to work on now: all their dependencies are verified | V.3 |
| Merge operator | The declared function that combines verified child results into a parent result | VII.1 |
| Integration witness | Evidence that the merged result satisfies the parent goal, checked on the parent, not inferred from the children | VII.4 |
| Emergent property | A property of the whole that no child goal states, such as total latency, overall coherence or security of the combination | VII.5 |
| Evidence grade | The strength of support for a claim, E0 (none) to E4 (independently reproduced) | X.3 |
| Witness | The evidence attached to a claim of done: test output, proof, observation, reproduction steps | DC-07 |
| Backtrack | Returning control to the lowest ancestor whose assumption or interface failed | VIII.2 |
| Re-decomposition | Replacing the decomposition of a node with a different one, keeping its card | VIII.3 |
| Delegate | An agent that receives a sub-problem through a brief and returns a result envelope | IX.1 |
| Brief | The self-contained handoff that gives a delegate everything it needs to solve one sub-problem | IX.2, Y.6 |
| Result envelope | The structured return from a delegate: result, witness, evidence grades, open assumptions, spend | IX.4, Y.7 |
| Decomposition record | The persisted file holding the cards, graph, ledger, results and decisions for one root problem | Y.3 |
| Parameter | A named number with a default and a source, held in the parameter registry (H-06) | Y.9 |
| Waiver | A recorded, owned, expiring exception to one rule, kept in the decomposition record (H-03) | Y.10 |

## I.3 Rules

Levels follow Harmonization H-02 (1 = security and data integrity, 6 = style). Modes are MUST and MAY only; this contract has no SHOULD rules, and a SHOULD found in it is read as MUST until fixed (H-02). The check column names how the rule is enforced: **R** = record check, decidable from the decomposition record alone; **V** = verifier, an independent agent or test run; **A** = audit, a review after the fact.

| ID | Rule | Level | Mode | Check |
| --- | --- | --- | --- | --- |
| DC-01 | Before any split or solve, the agent writes a problem card with all five fields of I.1. A field it cannot fill is written as an unknown, never left out | 2 | MUST | R |
| DC-02 | The goal is a predicate that a party other than the solver can evaluate. A goal written as an activity (“improve”, “look into”, “handle”) is rewritten as a test on the final state before work starts, or escalated as DE-01 | 2 | MUST | R |
| DC-03 | Constraints are hard. A preference is written in `objective`, never in `constraints`. A result that breaks a constraint is not a solution, whatever else it achieves | 2 | MUST | V |
| DC-04 | A problem has exactly one owner at any moment. Ownership moves only by a handoff recorded in the decomposition record (Part IX) | 3 | MUST | R |
| DC-05 | The budget is fixed before work starts. Every child budget is drawn from its parent, and the children’s budgets plus the merge reserve never exceed the parent’s budget (MA.6) | 4 | MUST | R |
| DC-06 | The plan is not the problem. Changing the decomposition never changes G or C. A change to G or C creates a new version of the problem and needs the requester’s own word | 1 | MUST | R |
| DC-07 | Every claim of done carries a witness that a party other than the solver can run or read. The solver’s statement alone is evidence grade E0 | 2 | MUST | V |
| DC-08 | Contract terms carry only the meanings in I.2. A new term enters by amendment (Harmonization H.8), never by use | 6 | MUST | A |
| DC-09 | For a trivial problem (at most `dc.trivial_max_steps` steps, every step reversible, goal checkable at a glance) the agent MAY replace the card with a one-line goal and witness. It MUST still write the card the moment any step proves irreversible or the goal proves non-obvious | 5 | MAY | A |

## I.4 The life of a problem

Every node in the decomposition graph moves through these states. A transition happens only when its guard holds, and the record keeps the time and the evidence of each transition.

| From | To | Guard |
| --- | --- | --- |
| draft | carded | All five fields of I.1 written; goal passes DC-02 |
| carded | reduced | First-principles pass done: every claim in the card classified (Part II) |
| reduced | atomic | Atomicity test passes (III.5) |
| reduced | decomposed | Split accepted by the seam test (III.3) and the coverage test (III.4) |
| decomposed | scheduled | Children carded, interfaces written, graph acyclic (Part V) |
| atomic or scheduled | solving | All dependencies verified; budget reserved |
| solving | verified | Witness checked by a party other than the solver (Part VI) |
| verified (all children) | merged | Merge operator applied; integration witness passes (Part VII) |
| merged or verified (root) | done | Root goal witnessed; requester-visible result delivered |
| any | failed | Goal unreachable within budget, or a constraint broken |
| failed | backtracked | Control returned to the lowest ancestor whose assumption or interface broke (Part VIII) |
| backtracked | reduced | Card kept, decomposition discarded or repaired |

No state may be skipped. In particular, a node never goes from solving to merged: an unverified child is never merged (DC-INV-04).

## I.5 When two cards name the same problem

Two problem cards denote the same problem when, and only when, they have the same goal predicate and the same constraints over the same given state. Owner, budget and decomposition may change while the problem stays the same. This identity rule decides three practical questions:

- Duplicate detection: two delegates working on cards with the same G and C are doing the same work, and one of them is cancelled (DE-14).
- Reuse: a verified result of a problem with the same identity may be reused as is, if its witness is still valid on the current given state.
- Scope creep: a child whose goal is not entailed by its parent’s goal is not part of the parent problem (DC-23), whatever its card says.

The philosophical ground for this rule is in Part XI (PH.3).

## I.6 Diagrams and critical equations

**The lifecycle of a node (I.4).** Every arrow is a guarded transition from the table above; nothing moves without its guard.

```mermaid
stateDiagram-v2
  [*] --> draft
  draft --> carded: five fields written, goal passes DC-02
  carded --> reduced: every claim classified (Part II)
  reduced --> atomic: atomicity test (III.5)
  reduced --> decomposed: seam and coverage tests (III.3, III.4)
  decomposed --> scheduled: children carded, graph acyclic
  atomic --> solving: dependencies verified, budget reserved
  scheduled --> solving: dependencies verified, budget reserved
  solving --> verified: witness checked by another party
  verified --> merged: all siblings verified, integration witness
  merged --> done: root goal witnessed
  verified --> done: root only
  done --> [*]
  solving --> failed
  verified --> failed
  merged --> failed
  failed --> backtracked: control to lowest broken ancestor
  backtracked --> reduced: card kept, split repaired
```

**The problem object (I.1).**

```mermaid
flowchart LR
  S0[S0: given state] --> P((P))
  G[G: goal predicate] --> P
  C[C: constraints] --> P
  B[B: budget] --> P
  O[O: owner] --> P
  P --> W[witness w]
  W --> CHK{G and C hold<br/>on apply w to S0?<br/>cost within B?}
  CHK -- yes --> SOL[solution]
  CHK -- no --> NS[not a solution]
```

**E1 The feasible set.** The end states that count as success, and when a problem can be solved at all:

```latex
\mathrm{Feas}(P) = \{\, s \;:\; G(s) \wedge C(s) \wedge \mathrm{reach}(S_0, s) \le B \,\}, \qquad P \text{ solvable} \iff \mathrm{Feas}(P) \ne \varnothing
```

**E2 Refinement order between problems.** P′ refines P when every solution of P′ is a solution of P. Adding constraints moves down this order and is always safe; dropping a constraint or widening the goal moves up and needs the requester (DC-06).

```latex
P' \sqsubseteq P \iff \mathrm{Feas}(P') \subseteq \mathrm{Feas}(P), \qquad C' \supseteq C \;\Rightarrow\; P' \sqsubseteq P
```

**E3 Soundness of a decomposition.** A decomposition D(P) = ({Pᵢ}, I, E, ⊕) is sound when any verified solutions of the children, joined by the merge under the interfaces, solve the parent:

```latex
\mathrm{Sound}(D) \iff \forall w_1 \in \mathrm{Sol}(P_1), \dots, \forall w_n \in \mathrm{Sol}(P_n):\; I(w_1,\dots,w_n) \Rightarrow \oplus(w_1,\dots,w_n) \in \mathrm{Sol}(P)
```

**E4 Budget conservation.** A parent’s budget covers its children, its merge and a reserve; no split creates budget (MA.6):

```latex
B(P) \;\ge\; \sum_{i=1}^{n} B(P_i) + B_{\oplus} + B_{\mathrm{reserve}}, \qquad B_{\oplus} \ge \texttt{dc.merge\_reserve\_fraction} \cdot B(P)
```

**E5 Progress and termination of the lifecycle.** Rank the states along the forward path. Every forward transition raises the rank; the only way back is failed, backtracked, reduced, and it is bounded per node:

```latex
\mathrm{rank}: \text{draft} < \text{carded} < \text{reduced} < \{\text{atomic}, \text{decomposed}\} < \text{scheduled} < \text{solving} < \text{verified} < \text{merged} < \text{done}
```

```latex
\#\{\text{backtracks at } v\} \le \texttt{dc.max\_backtracks} \;\Rightarrow\; \text{every node reaches done or failed in finitely many steps}
```

The full termination argument, with a well-founded measure over the whole tree, is in MM.

**E6 Identity of a problem (I.5, PH.3).** Over the same given state, problems are equal when their success sets are equal:

```latex
P \equiv P' \iff S_0 = S_0' \;\wedge\; \mathrm{Feas}(P) = \mathrm{Feas}(P')
```
