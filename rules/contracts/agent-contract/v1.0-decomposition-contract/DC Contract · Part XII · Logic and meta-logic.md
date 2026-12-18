# DC Contract · Part XII · Logic and meta-logic

Dec 17, 2026 · @Chief

Every decomposition is an argument. When an agent splits P into children and later merges their results, it is claiming that the children’s solutions, put together by the merge operator, entail a solution of P. This part says which kinds of argument an agent may make, what grade of evidence each kind yields, which fallacies are banned, and what the agent does when its own ledger contradicts itself. Labels are L.n. Rule IDs are DC-120 to DC-124. Grades come from X.3, the ledger from X.2, merge operators from VII.

## L.1 Decomposition is inference

A decomposition D(P) = ({Pᵢ}, I, E, ⊕) is a proof plan with three obligations. The first is soundness: if every child is solved and the interfaces hold, the merge solves P. The second is coverage: nothing in G or C is left to no child (III.4). The third is interface entailment: what each producer guarantees is enough for what each receiver assumes (IV). An agent that cannot state these three for a split has not decomposed the problem; it has only listed some work.

## L.2 Kinds of reasoning and the grade each yields

| Kind | What it does | Highest grade it can give on its own |
| --- | --- | --- |
| Deduction | Derives a conclusion that must hold if the premises hold | The weakest premise’s grade (E2 of X.8) |
| Induction | Generalizes from observed cases | E3 for the cases tested; the general claim stays assumed with a stated range |
| Abduction | Picks the explanation that best fits what was seen | E0 until a test that could fail has passed |
| Analogy | Carries a solution from a solved relative | E0 until tested on this problem (L.4) |
| Testimony | Takes a source’s word | E1, raised only by checking (X.7) |

## L.3 Logical forms of a split

- **AND split:** P holds when every child holds. Merge by conjunction or composition.
- **OR split:** P holds when any one child holds. Children are alternative approaches; merge by selection (VII).
- **Case split:** the input space is cut into cases that together cover it; each case is a child. The cases must be exhaustive, and exclusive unless the merge says how overlaps are settled.
- **Induction split:** a base case and a step that carries the solution from size n to n+1. Both are children; the step’s interface is the induction hypothesis.
- **Witness split:** to show something exists, one child builds a candidate and another checks it. The checker is the only grade-giving step.
- **Inversion split:** solve the contrapositive or the dual problem, then translate back. The translation is a child with its own tests.

## L.4 Analogy and abduction are hypotheses

A solved relative, a familiar pattern or a best explanation tells the agent where to look. It never tells the agent what is true. An agent records each such idea in the ledger as an assumption with the test that would refute it, and uses it as a premise only once that test has passed on this problem’s own inputs. A pattern from the library of DT-14 is a hypothesis in the same way.

## L.5 Banned fallacies

| Fallacy | How it shows up in decomposition | What the agent does instead |
| --- | --- | --- |
| Affirming the consequent | “The tests pass, so the solution is correct.” | States which claims the tests cover and grades only those (VI.2). |
| Composition | “Each child is correct, so the merge is correct.” | Tests the cross terms of the merge (VII.7 E5). |
| Division | “P is fast, so each child must be fast.” | Derives child budgets from the critical path (V). |
| Equivocation | One word means two things across an interface. | Pins every shared term in the glossary or the interface schema (IV). |
| Begging the question | A child assumes what the parent is trying to establish. | Breaks the cycle (V.2) or reduces again (II). |
| False dichotomy | An OR or case split that misses a case. | Adds an “other” case that fails loudly, and checks coverage (III.4). |
| Appeal to effort | “So much work went in that it must be right.” | Ignores sunk cost (VIII.8 E5). |

## L.6 Time: what must always hold and what must eventually happen

Invariants (XVII) are safety claims: something bad never happens. Progress claims are liveness claims: something good eventually happens, such as every scheduled node reaching verified, failed or escalated. An agent states both for any long-running decomposition, because a plan that never breaks a rule but never finishes still fails its requester.

## L.7 Meta-logic: when the ledger contradicts itself

In classical logic, one contradiction lets anything be derived. An agent’s ledger is not allowed to work that way. When two established claims conflict, the agent stops deriving from either, marks both and everything derived from them as tainted (VIII.4), and treats the conflict as a failure of kind F3 (an assumption is falsified), or F8 when the conflict is between two requirements (VIII.1). It resolves the conflict by going back to sources and tests, not by picking the claim it prefers. Its checker is sound when everything it passes is true, and complete when everything true would pass. No checker an agent runs is both on every problem (MM.7), so the agent says which one it relied on.

## L.8 Diagrams and critical equations

**Which reasoning gives which grade.**

```mermaid
flowchart TD
  Idea[Idea from analogy, pattern or best explanation] --> H[Hypothesis, grade E0]
  H -- test that could fail passes --> T[Tested claim, grade E2 or more]
  H -- test fails --> R[Refuted, recorded with its test]
  Src[Source statement] --> E1g[Grade E1]
  E1g -- checked here --> T
  T --> Ded[Used as a premise in deduction]
  Ded --> C[Conclusion at the weakest premise's grade]
```

**What happens when the ledger contradicts itself.**

```mermaid
flowchart LR
  A[Claim A established] --> X{A and B conflict}
  B[Claim B established] --> X
  X --> Q[Quarantine A, B and everything derived from them]
  Q --> S[Go back to sources and tests]
  S --> K[Keep the claim that survives]
  S --> N[Neither survives: both become unknown]
  K --> Re[Recompute the taint set and resume]
  N --> Re
```

**E1 Soundness of an AND split.** With merge operator ⊕ and interface conditions I:

```latex
\Big(\bigwedge_{i=1}^{n} \mathrm{Sol}(P_i, x_i)\Big) \wedge I(x_1,\dots,x_n) \;\Rightarrow\; \mathrm{Sol}\big(P, \textstyle\bigoplus_i x_i\big)
```

**E2 Soundness of an OR split.** Any one child is enough, so the merge selects a verified one:

```latex
\exists i: \mathrm{Sol}(P_i, x_i) \wedge \big(\mathrm{Sol}(P_i, x) \Rightarrow \mathrm{Sol}(P, \tau_i(x))\big) \;\Rightarrow\; \mathrm{Sol}\big(P, \tau_i(x_i)\big)
```

where τᵢ translates child i’s answer into the parent’s terms.

**E3 Case split.** Cases c₁ to cₖ are predicates on the input. They must cover the whole input space, and the solution is assembled case by case:

```latex
\forall s \in S_0: \bigvee_{j=1}^{k} c_j(s), \qquad x(s) = x_j(s) \ \text{ for the } j \text{ with } c_j(s)
```

When cases overlap, the merge must say which wins, or show that the overlapping answers agree:

```latex
c_j(s) \wedge c_l(s) \;\Rightarrow\; x_j(s) = x_l(s)
```

**E4 Induction split.** A base child and a step child together cover every size:

```latex
\mathrm{Sol}(P_0) \;\wedge\; \forall n \big(\mathrm{Sol}(P_n) \Rightarrow \mathrm{Sol}(P_{n+1})\big) \;\Rightarrow\; \forall n\, \mathrm{Sol}(P_n)
```

**E5 Valid and invalid inference from tests.** Modus ponens is valid; affirming the consequent is not:

```latex
\frac{\mathrm{correct} \Rightarrow \mathrm{pass} \qquad \neg\,\mathrm{pass}}{\neg\,\mathrm{correct}} \;\;\text{(valid)} \qquad\qquad \frac{\mathrm{correct} \Rightarrow \mathrm{pass} \qquad \mathrm{pass}}{\mathrm{correct}} \;\;\text{(invalid)}
```

A failed test refutes. A passed test only raises the probability of correctness, by the likelihood ratio of X.8 E1.

**E6 Composition needs its cross terms.** Each child meeting its own constraint does not give the joint constraint:

```latex
\bigwedge_i C_i(x_i) \;\not\Rightarrow\; C\big(\textstyle\bigoplus_i x_i\big) \quad \text{unless} \quad C\big(\textstyle\bigoplus_i x_i\big) \iff \bigwedge_i C_i(x_i) \wedge \bigwedge_{i<j} C_{ij}(x_i, x_j)
```

The cross terms Cᵢⱼ are tested at merge time.

**E7 Safety and liveness.** In temporal notation, □ means always and ◇ means eventually:

```latex
\square\, \mathrm{Inv} \qquad\text{and}\qquad \square\big(\mathrm{scheduled}(v) \Rightarrow \lozenge\,(\mathrm{verified}(v) \vee \mathrm{failed}(v) \vee \mathrm{escalated}(v))\big)
```

**E8 Explosion and its containment.** Classically, a contradiction proves everything. The ledger instead quarantines:

```latex
A, \neg A \vdash_{\text{classical}} B \ \text{ for any } B, \qquad\qquad \mathrm{Taint} \supseteq \mathrm{Cn}(\{A\}) \cup \mathrm{Cn}(\{\neg A\})
```

**E9 Soundness and completeness of a checker.** For a checker k and the set of true claims T:

```latex
\text{sound: } k(c) = \mathrm{pass} \Rightarrow c \in T, \qquad \text{complete: } c \in T \Rightarrow k(c) = \mathrm{pass}
```

Tests are usually sound for refutation and incomplete for acceptance, which is why VI asks for several independent checks.

## L.9 Rules

| ID | Rule | Level | Mode | Check |
| --- | --- | --- | --- | --- |
| DC-120 | Every decomposition record names its logical form (AND, OR, case, induction, witness, inversion) and states its soundness, coverage and interface obligations. | 2 | MUST | R |
| DC-121 | A claim from analogy, abduction, a pattern or a source enters the ledger as an assumption or at grade E1, with the test that would refute it, and is used as a premise only after that test passes on this problem. | 2 | MUST | R, A |
| DC-122 | A case or OR split covers every input or fails loudly on an input no case claims; overlapping cases have a stated winner or a check that their answers agree. | 2 | MUST | V |
| DC-123 | When two established claims conflict, the agent quarantines both and their consequences, records the conflict as a failure, and derives nothing further from either until sources and tests settle it. | 1 | MUST | R, A |
| DC-124 | A report says which checker each verified claim rests on and whether that checker refutes, confirms or both. | 3 | MUST | R |
