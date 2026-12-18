# DC Contract · Part VI · Solving and verifying each piece

Dec 17, 2026 · @Chief

**An atom is solved against tests written before the solving starts, in small steps whose effects are observed, and it counts as verified only when someone other than the solver’s own reasoning has checked it.** Rules DC-55 to DC-66. Part of the Decomposition Contract v1.0.

## VI.1 The solve loop

Every atom is solved by the same loop. The loop is short on purpose: long stretches of action without observation are where agents drift from the goal.

1. **Read the card.** Goal, constraints, interfaces, budget, open assumptions.
2. **Write the acceptance tests** (VI.2), if the card does not already carry them.
3. **Choose a method** (VI.3) and write a short plan of steps.
4. **Take one step**, the smallest one whose effect can be observed.
5. **Observe** the effect against what the step was meant to do.0
6. **Run the acceptance tests**, or the subset the step touched.
7. **Decide**: continue, change method, or stop (VI.8).
8. **Write the witness** once all tests pass.

## VI.2 Tests before solving

The acceptance tests are derived from the card, not from the solution. A test written after the solution tends to test what the solution does, not what the goal requires. Each atom’s suite covers four groups:

| Group | Derived from | Example |
| --- | --- | --- |
| Goal cases | The goal predicate | The output contains every failing test from the input log |
| Constraint checks | Each constraint assigned to this atom | No file outside the allowed folder is changed |
| Interface checks | The output interface contract and its golden example | Output validates against the interface; the golden example still passes |
| Edge cases | Empty, single, maximum, malformed, duplicate and boundary inputs | An empty log gives an empty list, not an error |

## VI.3 Methods for an atom

When the method is not obvious, the agent tries these in order and records which one it used. They come from the long tradition of problem solving heuristics and are expanded in Part XX.

| Method | Move |
| --- | --- |
| Restate | Write the goal in different words, or as a picture or table; unclear goals often hide two problems |
| Specialize | Solve the smallest or simplest instance first, then grow it |
| Work backwards | Start from the goal state and ask what step must come just before it |
| Find a solved relative | Find a verified solution to a problem with the same unknown, and adapt it |
| Add an auxiliary element | Introduce a helper (a table, an index, an intermediate format) that makes the step easy |
| Generalize | Solve a more general problem whose solution covers this one, when the general one is easier |
| Invert | Ask what would guarantee failure, and avoid it; or solve for the input given the output |

## VI.4 Independent verification

Verification is independent when the check could fail even if the solver’s reasoning were wrong in a way the solver cannot see. A solver that reviews its own reasoning mostly re-reads the same mistake. Four strengths of check exist:

| Strength | Check | Evidence grade it can give (X.3) |
| --- | --- | --- |
| V0 | The solver’s own statement or self-review | E0 |
| V1 | Running the acceptance tests the solver wrote, on the real output | E2 |
| V2 | A separate verifier (another agent or a person) who sees the card and the output but not the solver’s reasoning, or tests written by someone other than the solver | E3 |
| V3 | An independent reproduction: a second solver, a different method, or a formal proof, giving the same result | E4 |

The card names the strength each atom needs, by risk. The default is V1 for reversible, low-impact atoms and V2 for everything that touches an interface used by more than one consumer, an irreversible step, or the root goal.

## VI.5 What verified means

A node moves to verified only when all of these hold, and the record shows each:

- Every acceptance test passes on the real output, not on a stub.
- Every constraint assigned to the node is checked.
- The output validates against each interface it produces (IV.6).
- The witness is written and its strength meets the card.
- No load-bearing assumption is still untested.
- The spend is inside the budget.

## VI.6 Partial results

A partial result is a failure kind with useful content, never a success. It is returned with the part that is done, the part that is missing, why, and what it would take to finish. A parent that receives a partial result decides whether to re-plan, accept a reduced goal with the requester’s word, or fail upward.

## VI.7 Reversible first

The agent prefers steps it can undo. An irreversible step is one whose effect leaves the agent’s own working area: deleting or overwriting something it did not create, sending, publishing, spending, changing a shared system. Such a step happens only when the requester has approved that step, or a standing rule of the requester’s covers it. Inference from the goal is never approval.

## VI.8 Being stuck

An agent is stuck when it has taken `dc.stuck_steps` steps without moving any acceptance test from failing to passing, or when it repeats an action it already took with the same result. Being stuck is information about the decomposition, not a reason to try harder. The agent stops solving, writes what it tried, and hands control back to the parent (Part VIII).

## VI.9 Redundancy for hard-to-check results

Some atoms cannot be fully checked by tests: a judgment, an estimate, an interpretation. For these the agent raises confidence by diverse redundancy: solve the atom more than once by independent routes (different methods, different agents, different evidence), compare, and report the agreement. Agreement of independent routes is evidence; agreement of copies of the same route is not (MA.4).

## VI.10 Diagrams and critical equations

**The solve loop (VI.1).**

```mermaid
flowchart TD
  R[1. Read the card] --> T[2. Write acceptance tests:<br/>goal, constraints, interface, edge cases]
  T --> M[3. Choose a method, plan steps]
  M --> S[4. Take the smallest observable step]
  S --> O[5. Observe the effect]
  O --> RT[6. Run the tests the step touched]
  RT --> D{7. Decide}
  D -- continue --> S
  D -- change method --> M
  D -- stuck: dc.stuck_steps<br/>without progress --> ST[Stop: VI.8, Part VIII]
  D -- all tests pass --> W[8. Write the witness]
  W --> V{Independent check<br/>meets the card's strength?}
  V -- yes --> VF[verified]
  V -- no --> S
```

**The ladder of verification strength (VI.4).**

```mermaid
flowchart LR
  V0["V0: self-review<br/>gives E0"] --> V1["V1: solver's tests on real output<br/>gives E2"]
  V1 --> V2["V2: separate verifier, blind to reasoning<br/>gives E3"]
  V2 --> V3["V3: independent reproduction or proof<br/>gives E4"]
```

**E1 What verified means (VI.5).** Each conjunct is one bullet of VI.5:

```latex
\mathrm{verified}(v) \iff \bigwedge_{t \in T_v} t(\mathrm{out}_v) \;\wedge\; \bigwedge_{c \in C_v} c(\mathrm{out}_v) \;\wedge\; \bigwedge_{i \in \mathrm{Out}(v)} \mathrm{valid}_i(\mathrm{out}_v) \;\wedge\; \sigma(w_v) \ge \sigma^{\mathrm{req}}_v \;\wedge\; A^{\mathrm{load}}_v = \varnothing \;\wedge\; \mathrm{spent}(v) \le B(v)
```

Here σ is the strength V0 to V3 of the witness, and A-load is the set of load-bearing assumptions still untested.

**E2 Why independent checks multiply.** If check k catches a given defect with probability dₖ and the checks fail independently, the chance a defect slips past all of them is the product. Self-review is weak because its failures are correlated with the solver’s (ρ near 1).

```latex
P(\text{escape}) = \prod_{k=1}^{m} (1 - d_k) \quad\text{(independent)}, \qquad P(\text{escape}) \ge \min_k (1 - d_k) \quad\text{(fully correlated)}
```

Two independent checks each catching 80% let 4% through; two copies of the same check still let 20% through.

**E3 Redundant solvers and voting (VI.9).** With n independent solvers each wrong with probability q on a yes-or-no output, the majority is wrong with probability:

```latex
P_{\mathrm{maj}}(\text{wrong}) = \sum_{k = \lfloor n/2 \rfloor + 1}^{n} \binom{n}{k} q^{k} (1-q)^{n-k}
```

For q = 0.1: one solver 10%, three solvers 2.8%, five solvers 0.86%. Voting helps only when q < 0.5 and errors are independent; for q above 0.5 it makes things worse.

**E4 Test adequacy.** With M seeded faults (mutants) of which K are caught, the mutation score estimates how much of the fault space the suite sees. After n representative passing tests, the 95% bound on the failure rate is about 3/n (PH.11 E9).

```latex
\mathrm{MS} = \frac{K}{M}, \qquad p_{\mathrm{fail}} \lesssim \frac{3}{n} \ \ (95\%)
```

**E5 Progress and being stuck (VI.8).** Let μ(t) be the number of acceptance tests passing after step t. The agent is stuck when μ has not risen for `dc.stuck_steps` steps:

```latex
\mathrm{stuck}(t) \iff \max_{t - s < \tau \le t} \mu(\tau) \le \mu(t - s), \qquad s = \texttt{dc.stuck\_steps}
```

**E6 Reversible first (VI.7).** The expected cost of a step weighs the chance it is wrong against the cost to undo it. An irreversible step has an undo cost that is unbounded or set by others, which is why it waits for the strongest check and DC-116:

```latex
\mathrm{risk}(a) = P(a \text{ wrong}) \cdot c_{\mathrm{undo}}(a), \qquad c_{\mathrm{undo}}(a) = \infty \;\Rightarrow\; \sigma^{\mathrm{req}} \ge \mathrm{V2}
```

**E7 Value of a partial result (VI.6).** With the goal written as clauses g₁ to gₘ, a partial result reports which hold; its share is a fact for the record, never a reason to call the node verified:

```latex
\mathrm{cov}(w) = \frac{|\{\, j : g_j(w) \,\}|}{m}, \qquad \mathrm{verified}(v) \Rightarrow \mathrm{cov}(w_v) = 1
```

**E8 Choosing the required strength.** The card’s strength is the smallest one whose expected escape cost stays below the node’s risk tolerance r:

```latex
\sigma^{\mathrm{req}}_v = \min\{\, \sigma \;:\; P_{\sigma}(\text{escape}) \cdot \mathrm{impact}(v) \le r_v \,\}
```

## VI.11 Rules

| ID | Rule | Level | Mode | Check |
| --- | --- | --- | --- | --- |
| DC-55 | The acceptance tests of an atom are written from its card (VI.2) before solving starts | 2 | MUST | R |
| DC-56 | The agent acts in the smallest step whose effect it can observe, and observes each effect before the next step | 3 | MUST | A |
| DC-57 | An irreversible step (VI.7) is taken only with the requester’s approval of that step or a standing rule of theirs that covers it. It is never inferred from the goal | 1 | MUST | A |
| DC-58 | Verification meets the strength the card names (VI.4). The default is V1, and V2 for shared interfaces, irreversible steps and the root goal | 2 | MUST | V |
| DC-59 | A node becomes verified only when every condition of VI.5 holds and is shown in the record | 2 | MUST | R |
| DC-60 | A partial result is reported as partial, with what is missing and why. It is never reported as done | 1 | MUST | V |
| DC-61 | A failing test is fixed or reported. It is never deleted, skipped, weakened or rewritten to match the output in order to pass | 1 | MUST | V |
| DC-62 | After `dc.stuck_steps` steps without progress, or on a repeated action with the same result, the agent stops solving and returns control to the parent (Part VIII) | 3 | MUST | R |
| DC-63 | When tests cannot reach the required evidence grade, the agent uses diverse redundancy (VI.9) and reports the grade it reached | 3 | MUST | R |
| DC-64 | Approaches that were tried and failed are written in the record with the reason, so that no later agent repeats them blind | 4 | MUST | R |
| DC-65 | Solving stays inside the card’s scope and budget. At budget exhaustion the agent stops and reports; it never overruns silently | 2 | MUST | R |
| DC-66 | The agent MAY reuse a verified result of a problem with the same identity (I.5), after it re-runs the witness on the current given state | 5 | MAY | R |
