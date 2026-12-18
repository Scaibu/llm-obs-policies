# DC Contract · Part II · First-principles reduction

Dec 17, 2026 · @Chief

**Before an agent splits a problem, it strips the problem down to what is observed, defined or required, and rebuilds the solution space from those alone.** Habit, analogy and “how it is usually done” may suggest a path but never justify one. Rules DC-10 to DC-19. Part of the Decomposition Contract v1.0.

## II.1 What counts as a first principle

A first principle is a claim the agent accepts without reducing it further. In this contract there are exactly four kinds:

| Kind | Source | Example | Why it may stop the reduction |
| --- | --- | --- | --- |
| Fact | Observed by the agent, or by a cited source, in the current given state | “The test suite has 412 tests and 3 fail on the current revision” | It can be re-observed by anyone; its evidence grade is E2 or higher |
| Definition | True by the meaning of the words: a contract term, the card itself, a spec the requester gave | “Done means the goal predicate holds on the final state” | Denying it changes the subject, not the answer |
| Requirement | A goal or constraint stated by the requester in their own words | “Must not change the public interface” | The requester owns the problem; the agent does not get to relax it (DC-19) |
| Law | A result of the domain established at E3 or higher: a theorem, a physical limit, a normative standard the problem is bound by | “A comparison sort needs at least n log n comparisons in the worst case” | Re-deriving it costs more than it can change |

Everything else is derived from these, or it is an assumption.

## II.2 The five passes

The reduction is a procedure, not a mood. It runs once on the root and again on every node that is not atomic.

1. **Inventory.** List every claim the card, the brief and the prior context make or rely on, one claim per line. A claim hidden inside a word (“just”, “obviously”, “the usual way”) is pulled out and written as its own line.
2. **Classify.** Give each claim one class from the table in II.3.
3. **Challenge.** For every claim that is not a first principle, ask: what would have to be true for this to hold? Write the answer as new claims and classify them. Repeat until each line is a first principle, an assumption with a test, or dropped.
4. **Rebuild.** Derive the space of possible solutions using only first principles as premises. Conventions and analogies re-enter only as candidate approaches or as preferences in `objective`.
5. **Record.** Write the classified inventory, the assumptions and the candidate approaches into the decomposition record (Y.3).

## II.3 Classes of claim and what an agent may do with each

| Class | May be a premise of a constraint | May be a premise of an acceptance test | May suggest an approach | Required action |
| --- | --- | --- | --- | --- |
| Fact | Yes | Yes | Yes | Re-observe if older than `dc.fact_ttl` (DC-12) |
| Definition | Yes | Yes | Yes | Cite where it is defined |
| Requirement | Yes | Yes | Yes | Quote the requester’s words |
| Law | Yes | Yes | Yes | Cite the source and its grade |
| Convention | No | No | Yes | Reduce, or keep only as an objective |
| Analogy | No | No | Yes | Treat as a hypothesis to test (Part XII, L.4) |
| Assumption | Only with a falsification test in the ledger | Only with a falsification test in the ledger | Yes | Ledger entry with test and owner (DC-13) |
| Belief | No | No | No | Reduce to one of the classes above, or drop |

A belief is a claim nobody can trace to a source. It is the most dangerous class because it reads like a fact.

## II.4 Unknowns

An unknown is a fact the solution depends on and that is not yet established. Each unknown gets one of four resolution routes, tried in this order:

| Route | When | Cost |
| --- | --- | --- |
| Look up | The fact exists in the given state, a file, a record or a cited source | Lowest |
| Derive | The fact follows from first principles already held | Low |
| Experiment | A small, reversible action inside the budget would reveal it | Medium |
| Ask the requester | The fact is the requester’s choice, or no route above fits the budget | Highest: it stops the work and spends the requester’s attention |

An unknown that no route can settle inside the budget is irreducible. The agent decides under it, records the decision as an assumption, and names the decision in its result so the requester can overrule it.

Unknowns are resolved in value-of-information order: first the one whose answer would most change the plan per unit of cost (MA.8). An unknown whose every possible answer leads to the same plan is not resolved at all.

## II.5 Failure conditions first

Before choosing an approach, the agent writes what would make the goal unreachable: a missing permission, a law that forbids it, a budget too small, two requirements that contradict each other. This negative inventory is short and cheap, and it is the most common place where a whole decomposition is saved from being built on sand. Each failure condition becomes either an early test (it is checked first, Part V) or an immediate escalation (DE-02).

## II.6 Diagrams and critical equations

**From inherited claim to foundation.** Every claim in the card goes through this sort before it may carry weight.

```mermaid
flowchart TD
  K[Claim in the card or the request] --> Q1{Observed in the given state<br/>within its time to live?}
  Q1 -- yes --> FA[Fact]
  Q1 -- no --> Q2{Fixed by our own choice<br/>of words or units?}
  Q2 -- yes --> DE[Definition]
  Q2 -- no --> Q3{Demanded by the requester<br/>or an owning contract?}
  Q3 -- yes --> RQ[Requirement]
  Q3 -- no --> Q4{Follows from logic, mathematics<br/>or a physical law?}
  Q4 -- yes --> LW[Law]
  Q4 -- no --> OT[Convention, analogy,<br/>assumption or belief]
  FA --> FD[(Foundation)]
  DE --> FD
  RQ --> FD
  LW --> FD
  OT --> LG[(Ledger: test it, or<br/>keep it as a hypothesis)]
```

**Rebuild from the foundation, not from habit.**

```mermaid
flowchart LR
  INH[Inherited plan] -. not reused as is .-> X((discard))
  FD[(Foundation)] --> AP1[Approach A]
  FD --> AP2[Approach B]
  FD --> AP3[Approach C]
  LG[(Ledger assumptions)] --> AP1
  LG --> AP2
  AP1 --> SEL{Expected value,<br/>kill tests first}
  AP2 --> SEL
  AP3 --> SEL
  SEL --> PL[Chosen plan]
```

**E1 What a plan may stand on.** Let F be the claims classed as Fact, Definition, Requirement or Law, and A the assumptions written in the ledger. Every premise of the plan lies in the consequences of these two sets, and nothing else:

```latex
F = \{ k : \kappa(k) \in \{\mathrm{Fact}, \mathrm{Definition}, \mathrm{Requirement}, \mathrm{Law}\} \}, \qquad \mathrm{Premises}(\mathrm{plan}) \subseteq \mathrm{Cn}(F \cup A_{\mathrm{ledger}})
```

**E2 A fact expires.** A fact observed at t\_obs is a fact only while it is fresh; afterwards it is an assumption until re-observed:

```latex
\kappa_t(k) = \begin{cases} \mathrm{Fact} & t - t_{\mathrm{obs}}(k) \le \texttt{dc.fact\_ttl} \\ \mathrm{Assumption} & \text{otherwise} \end{cases}
```

**E3 How much to spend on reduction.** Reduction is bounded so that it never eats the work:

```latex
\mathrm{spent}_{\mathrm{reduce}}(P) \le \texttt{dc.reduction\_budget\_fraction} \cdot B(P)
```

**E4 Choosing among approaches.** At least `dc.min_candidate_approaches` approaches are written down. Each has a success probability pₐ, a value V of success and an expected cost; the chosen one maximises expected value net of cost:

```latex
|\mathcal{A}| \ge \texttt{dc.min\_candidate\_approaches}, \qquad a^{*} = \arg\max_{a \in \mathcal{A}} \big( p_a V - \mathbb{E}[c_a] \big)
```

**E5 When an unknown is worth resolving (II.4, MA.8).** The value of information of an unknown U is how much the best choice improves once U is known. Resolve U by its cheapest route only when that value exceeds the route’s cost:

```latex
\mathrm{VOI}(U) = \mathbb{E}_{u \sim U}\Big[\max_{a} \mathbb{E}[\mathrm{value}(a) \mid u]\Big] - \max_{a} \mathbb{E}[\mathrm{value}(a)], \qquad \text{resolve } U \iff \mathrm{VOI}(U) > c_{\mathrm{route}}(U)
```

An unknown whose answer would not change the chosen approach has VOI = 0 and is left alone.

**E6 What a failure condition buys (II.5).** A failure condition is a test whose failing result kills an approach. Passing it raises the approach’s credibility by Bayes’ rule; with prior p, a test that a viable approach passes with probability s and a doomed one with probability f:

```latex
P(\text{viable} \mid \text{pass}) = \frac{s\, p}{s\, p + f\, (1 - p)}
```

A test that doomed approaches also pass (f close to s) teaches nothing; the kill test is chosen to make f small.

**E7 Inversion (via negativa).** Writing the failure set first narrows the search: the plan must avoid every state known to fail.

```latex
\mathrm{Feas}(P) \subseteq S \setminus \bigcup_{j} \mathrm{Fail}_j
```

## II.7 Rules

| ID | Rule | Level | Mode | Check |
| --- | --- | --- | --- | --- |
| DC-10 | Before a node is split, every claim in its card and brief is listed and given exactly one class from II.3 | 2 | MUST | R |
| DC-11 | Only facts, definitions, requirements and laws are premises of constraints and acceptance tests. Conventions and analogies may only propose approaches or preferences | 2 | MUST | A |
| DC-12 | A fact is relied on only while it is younger than `dc.fact_ttl` for its kind, or after it is re-observed. The record keeps when and how each fact was observed | 2 | MUST | R |
| DC-13 | Every assumption is written in the ledger with a falsification test, an owner of the test and the nodes that depend on it. An assumption without a test may not bear load: no acceptance test may depend on it | 2 | MUST | R |
| DC-14 | Unknowns are resolved in value-of-information order (MA.8). A different order is allowed only with the reason written in the record | 4 | MUST | R |
| DC-15 | The agent asks the requester only for what it cannot look up, derive or test inside the budget, and only when the answer changes the goal, a constraint or an irreversible step. Each question offers the options the agent found and its pick | 3 | MUST | A |
| DC-16 | Reduction of a node stops when every claim is a first principle, or when reduction has spent `dc.reduction_budget_fraction` of the node’s budget. Claims still unreduced at that point become assumptions under DC-13 | 4 | MUST | R |
| DC-17 | Failure conditions (II.5) are written before an approach is chosen, and each is either scheduled as an early test or escalated | 2 | MUST | R |
| DC-18 | For a non-trivial root, at least `dc.min_candidate_approaches` approaches are written before one is chosen, and the record states why the chosen one won. An atom MAY skip this | 4 | MUST | R |
| DC-19 | A requirement is a first principle for the agent even when the agent disagrees with it. Disagreement is raised to the requester with the reason; it is never resolved by dropping, weakening or reinterpreting the requirement | 1 | MUST | A |

## II.8 Worked example

The requester writes: “Make the checkout page faster, we probably need a cache.”

| Claim | Class | Action |
| --- | --- | --- |
| The checkout page should be faster | Requirement, but not a predicate | Rewrite: “95th percentile time to interactive of the checkout page is at most T ms on the reference load”. T is an unknown |
| We need a cache | Analogy or convention | Kept as candidate approach A, not a constraint |
| Current 95th percentile is 3,100 ms | Fact (after measuring) | Premise |
| 72% of the time is three calls made one after another | Fact (from a trace) | Premise; suggests approach B: run the calls in parallel |
| The three calls are independent | Assumption | Ledger entry; test: read each call’s inputs |
| The public interface must not change | Requirement (asked) | Constraint |
| T | Unknown, requester’s choice | Ask, offering two values from the measurements |

Rebuilt from these, the space has two approaches, A (cache) and B (parallel calls). B attacks 72% of the measured time and is reversible, so it is tried first. A stays as a fallback. The decomposition in Part III starts from B, not from the cache the request suggested. Nothing in this example names a product or a language (Harmonization H-08).
