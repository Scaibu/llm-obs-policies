# Algorithm Planning Handbook

A planning-centric reference for designing algorithms before writing code. Each document is built around **tables** (the artifacts you fill in while planning) and the **equations** that size, check and prove them.

---

## Folder structure

| Folder | What it covers |
|---|---|
| `01-foundations/` | The planning method, every planning table, the Phase 4 (key insight) and Phase 6 (invariant → code) methods, and the daily equation reference |
| `02-logic-and-decisions/` | Logic and truth tables, decision tables, decision trees |
| `03-mathematics/` | Combinatorics, discrete mathematics, algebra and analysis |
| `04-algorithm-selection/` | Complexity budget, paradigm selection, DP table design |
| `05-dynamic-programming/` | 199 DP recurrences in 15 family files, with explanations and proofs |
| `06-typesetting/` | Writing pseudocode, equations and tables in LaTeX, with compiled examples |

---

## Document index

| Document | Contents |
|---|---|
| [Planning method](01-foundations/01-planning-method.md) | The 10-phase planning method; Hoare logic, invariants, variants, weakest preconditions |
| [Planning tables catalog](01-foundations/02-planning-tables-catalog.md) | 19 planning tables, each with columns, governing equation, completeness check and common failure |
| [Key insight and modelling](01-foundations/03-key-insight-and-modelling.md) | Phase 4 in depth: redundancy equation, question bank, lemma template, problem modelling, reductions |
| [Invariant to code](01-foundations/04-invariant-to-code.md) | Phase 6 in depth: invariant techniques, wp derivation, branches as decision tables, worked derivations |
| [Equation reference](01-foundations/05-equation-reference.md) | 286 ID-tagged equations in 8 categories (A–H), symptom index, daily quick card |
| [Logic and truth tables](02-logic-and-decisions/01-logic-and-truth-tables.md) | Operators, laws, normal forms, K-maps, quantifiers, three-valued logic, short-circuit cost |
| [Decision tables](02-logic-and-decisions/02-decision-tables.md) | Rule counting, completeness and consistency equations, reduction, hit policies |
| [Decision trees](02-logic-and-decisions/03-decision-trees.md) | Test ordering, expected cost, entropy, comparison lower bounds |
| [Combinatorics](03-mathematics/01-combinatorics.md) | Counting principles, twelvefold way, identities, ranking, search- and test-space sizing |
| [Discrete mathematics](03-mathematics/02-discrete-mathematics.md) | Sets, relations, orders, graphs, number theory, probability, hashing and sketch sizing |
| [Algebra and analysis](03-mathematics/03-algebra-and-analysis.md) | Asymptotics, summations, recurrences, amortisation, algebraic structures, semirings |
| [Algorithm selection and DP tables](04-algorithm-selection/01-algorithm-selection-and-dp-tables.md) | Budget table, paradigm selection, DP specification tables, hardness, decision matrices |
| [Dynamic programming index](05-dynamic-programming/00-index.md) | Entry point for the 16 DP files |
| [LaTeX pseudocode and tables](06-typesetting/01-latex-pseudocode-and-tables.md) | Package choice, command reference, typesetting equations and planning tables |

---

## Dynamic programming files

| File | IDs |
|---|---|
| [Foundations and theorems](05-dynamic-programming/01-foundations-and-theorems.md) | Theorems 0.1 – 0.9, proof format |
| [Sequence](05-dynamic-programming/02-sequence.md) | DP-01 … DP-17, DP-200 … DP-219 |
| [String](05-dynamic-programming/03-string.md) | DP-20 … DP-29, DP-220 … DP-234 |
| [Knapsack](05-dynamic-programming/04-knapsack.md) | DP-30 … DP-39, DP-235 … DP-249 |
| [Grid](05-dynamic-programming/05-grid.md) | DP-40 … DP-46, DP-250 … DP-259 |
| [Interval](05-dynamic-programming/06-interval.md) | DP-50 … DP-59, DP-260 … DP-265 |
| [Tree](05-dynamic-programming/07-tree.md) | DP-60 … DP-66, DP-266 … DP-273 |
| [Graph](05-dynamic-programming/08-graph.md) | DP-70 … DP-76, DP-274 … DP-281 |
| [Bitmask](05-dynamic-programming/09-bitmask.md) | DP-80 … DP-85, DP-282 … DP-287 |
| [Digit](05-dynamic-programming/10-digit.md) | DP-90 … DP-91, DP-288 … DP-290 |
| [Probability](05-dynamic-programming/11-probability.md) | DP-92 … DP-95, DP-291 … DP-294 |
| [Game](05-dynamic-programming/12-game.md) | DP-96 … DP-99, DP-295 … DP-297 |
| [State machine](05-dynamic-programming/13-state-machine.md) | DP-100 … DP-105, DP-298 |
| [Counting](05-dynamic-programming/14-counting.md) | DP-110 … DP-117, DP-299 |
| [Optimisations](05-dynamic-programming/15-optimisations.md) | OPT-01 … OPT-12 |
| [Master tables](05-dynamic-programming/16-master-tables.md) | One line per recurrence, phrase → DP lookup |

---

## Planning phase → documents

| Phase | Output artifact | Documents |
|---|---|---|
| 1. Specification | Pre/Post predicates, decision log | Planning method; Logic and truth tables; Discrete mathematics |
| 2. Hand examples | Example table, edge-case grid | Planning tables catalog; Combinatorics |
| 3. Brute force | Naive algorithm + cost | Combinatorics; Algebra and analysis |
| 4. Key insight | Lemma, problem model | Key insight and modelling; Equation reference (F, G); Algorithm selection |
| 5. State design | State inventory | Planning method; Algebra and analysis |
| 6. Invariant → code | Invariant table, wp derivation, branch tables | Invariant to code; Equation reference (A–E); Decision tables |
| 7. Refinement | Pseudocode | Planning method; LaTeX pseudocode |
| 8. Verification | Trace table, differential test | Planning tables catalog; Equation reference (H) |
| 9. Proof and analysis | Proof, cost table, recurrence | Algebra and analysis; Decision trees; Dynamic programming |
| 10. Review | Checklist | Planning method; Discrete mathematics |

---

## Typesetting examples (`06-typesetting/examples/`)

| File | Style |
|---|---|
| `algpseudocode-numbered.*` | `algorithm` + `algpseudocode`, line numbers |
| `algpseudocode-unnumbered.*` | `algorithm` + `algpseudocode`, no line numbers |
| `algorithm2e-numbered.*` | `algorithm2e`, line numbers |
| `algorithm2e-unnumbered.*` | `algorithm2e`, no line numbers |

Each style is provided as `.tex` (source), `.pdf` (compiled) and `.png` (preview).

---

## Notation used throughout

| Symbol | Meaning |
|---|---|
| $A[1..n]$ | Array, 1-indexed, inclusive range |
| $\{P\}\,S\,\{Q\}$ | Hoare triple |
| $I, B, V$ | Loop invariant, guard, variant |
| $\mathrm{wp}(S, Q)$ | Weakest precondition |
| $\lvert X\rvert$ | Cardinality |
| $\binom{n}{k}$ | Binomial coefficient |
| $\lg n$ | $\log_2 n$ |
| $[P]$ | Iverson bracket |
| $\mathrm{cov}(r)$ | Combinations covered by a decision-table rule |
| `A-01` … `H-34` | Equation IDs (equation reference) |
| `DP-01` … `DP-299`, `OPT-01` … `OPT-12` | Dynamic-programming IDs |
