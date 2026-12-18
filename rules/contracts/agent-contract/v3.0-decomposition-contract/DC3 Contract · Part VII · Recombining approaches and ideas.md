# DC3 Contract · Part VII · Recombining approaches and ideas

Contract version 3.0.0 · 2026-12-17

**Using many different ways of solving a problem is itself a creative method: approaches can be chained, nested, crossed and transferred, and the combinations reach answers no single approach reaches; but combinations grow faster than any budget, and most of them fail at the joint, so the agent combines by rule, not by shuffle.** v1 runs approaches side by side and picks the winner (DP-06). This part joins them. Rules DC3-091 to DC3-104.

## VII.1 An algebra of approaches

Treat each approach as a function from a problem card to candidates. Six operators build new approaches from old ones.

| Operator | Written | Meaning | Works when |
| --- | --- | --- | --- |
| Sequence | B ∘ A | A’s output is B’s input (A drafts, B refines) | A’s output type is B’s input type |
| Nest | A\[B\] | B solves the sub-problems A creates | A’s split is sound (v1 Part III) |
| Fallback | A ? B | Run B only when A fails its test | A fails visibly, not silently |
| Vote | A ⊕ B ⊕ C | Run all, merge by a declared rule | Approaches are diverse (II.5) |
| Hybrid | rep(A) × op(B) | A’s representation with B’s generator or evaluator | The operator is defined on the representation |
| Transfer | map(A\_src → tgt) | An approach from another domain, mapped by structure | The mapping keeps relations (VII.4) |

```mermaid
flowchart LR
  A["Approach A: model proposes"] --> SEQ["Sequence: A then B"]
  B["Approach B: local search refines"] --> SEQ
  C["Approach C: constraint solver"] --> HYB["Hybrid: A's representation with C's solver"]
  A --> HYB
  D["Source-domain method"] --> TR["Transfer by structure map"]
  SEQ --> POOL["Candidate pool"]
  HYB --> POOL
  TR --> POOL
  POOL --> EV["Evaluator panel, Part IX"]
```

## VII.2 How many combinations there are

With k base approaches and o binary operators, the number of distinct composites using up to m base approaches grows roughly as:

```latex
N_{\mathrm{comp}}(m) \approx \sum_{j=1}^{m} \binom{k}{j}\, j!\, o^{\,j-1}\, C_{j-1}
```

where C\_{j-1} is the Catalan number counting the ways to bracket j terms. For k = 8, o = 4 and m = 3 that is already about 11,000. Composites are therefore built where evidence points: from approaches whose failures are uncorrelated (one fails where the other succeeds) and whose types fit, not by enumeration (DC3-092).

**Complementarity.** Two approaches combine well when their failure sets are different. With failure indicators F\_A and F\_B on a set of test cases, the joint failure under a fallback or vote is at best the overlap:

```latex
\Pr(F_{A ? B}) \ \ge\ \Pr(F_A \cap F_B), \qquad \mathrm{compl}(A,B) = 1 - \frac{\Pr(F_A \cap F_B)}{\min\big(\Pr(F_A), \Pr(F_B)\big)}
```

Complementarity near 1 means the pair covers each other’s failures; near 0 means one adds nothing to the other.

## VII.3 Recombining candidates, not only approaches

Crossover joins parts of two candidates. It works when good parts are good independently of the rest, that is, when the interaction across the cut is small. The agent measures the cross-term of joining part a from one parent with part b from another, against a base:

```latex
\Delta_{ab} = f(a,b) - f(a, b_0) - f(a_0, b) + f(a_0, b_0)
```

A large negative Δ across a proposed cut means the parts do not travel; the agent moves the cut (v1 seam test) or stops crossing there (DC3-095). This is the candidate-level version of v2’s hard merge test (v2 VI.2).

## VII.4 Transfer by analogy

A transfer maps a method from a source domain to the target. It is worth trying when the two share relational structure, not surface features. The mapping must be one-to-one, keep connected relations connected, and prefer deep systems of relations over isolated matches. A simple score:

```latex
\mathrm{AS}(src, tgt) = \frac{|\{\text{relations preserved by the map}\}|}{\max\big(|R_{src}|,\ |R_{tgt}|\big)}
```

A transfer with a low score is a metaphor, not a method; it can still serve as a provocation during divergence (III.3), labelled as such. v1 treats analogy as a source of hypotheses only (v1 L.4); v3 adds the mapping record and score, and keeps that rule: a transferred method’s results are verified in the target like any other.

## VII.5 Morphological analysis

Write the problem’s main dimensions and the options for each; every combination of one option per dimension is a candidate design. The box has the product of the option counts as its size (IV.1). Most combinations are inconsistent, so the agent first fills a cross-consistency matrix: for each pair of options from different dimensions, can they coexist? With incompatibility rate r\_ij between dimensions i and j, the consistent share is roughly:

```latex
\frac{|S_{\mathrm{consistent}}|}{|S|} \approx \prod_{i<j} (1 - r_{ij})
```

Pruning by pairs before generating designs often cuts the box by orders of magnitude, and the remaining designs include combinations no one would have proposed directly.

## VII.6 Resolving contradictions creatively

Many hard design problems are contradictions: improving one property worsens another. Before trading them off, the agent tries to separate them, because a separation removes the trade instead of choosing a point on it.

| Separation | Question |
| --- | --- |
| In time | Can the property be high at one time and low at another? |
| In space or part | Can one part have it and another not? |
| On condition | Can it switch with the situation? |
| In scale | Can the whole have it while parts do not, or the reverse? |
| By a mediator | Can a new element carry one side of the conflict? |

```mermaid
flowchart TD
  K["Contradiction: improve P worsens Q"] --> T{"Separate in time?"}
  T -- no --> SP{"Separate in space or part?"}
  SP -- no --> CO{"Separate on condition?"}
  CO -- no --> SC{"Separate in scale?"}
  SC -- no --> M{"Add a mediator?"}
  M -- no --> TR["Trade-off: Pareto front, requester chooses, III.5"]
  T -- yes --> CAND["Candidate design"]
  SP -- yes --> CAND
  CO -- yes --> CAND
  SC -- yes --> CAND
  M -- yes --> CAND
```

## VII.7 The adjacent possible

Each verified component an agent builds or finds becomes a part for future combinations. The number of new combinations available grows faster than the library: a library of M parts offers combinations of every size, and adding one part adds a combination with every existing subset. The TAP equation models this growth, with α\_i the small chance that a combination of i parts is useful:

```latex
M_{t+1} = M_t + \sum_{i=2}^{M_t} \alpha_i \binom{M_t}{i}
```

Its solutions stay nearly flat for a long time and then explode. For an agent this has two consequences. A library of verified, well-interfaced components is worth far more than its count suggests, so components are kept with tests and interfaces (DC3-102). And the explosion of possible combinations is the reason combination must be guided by evidence and complementarity: almost all of the new combinations are useless.

## VII.8 Rules

| ID | Rule | Level | Mode | Check |
| --- | --- | --- | --- | --- |
| DC3-091 | A composite approach is written in the algebra of VII.1, so its structure can be audited and reproduced | 3 | MUST | R |
| DC3-092 | Composites are built from approaches with measured complementarity of at least `dc3.min_complementarity` on a shared test set, not by enumeration | 3 | MUST | R |
| DC3-093 | Before a sequence or hybrid runs, the type of each output is checked against the next input under v1 interface rules | 2 | MUST | V |
| DC3-094 | A fallback composite uses only approaches that fail visibly; a silently failing approach is never the first arm of a fallback | 2 | MUST | V |
| DC3-095 | Crossover cuts are placed where the measured cross-term is small; a cut with cross-term below `dc3.max_negative_cross_term` is not used | 3 | MUST | R |
| DC3-096 | A transfer records the source, the relation map and its analogy score; below `dc3.min_analogy_score` it is labelled a provocation | 3 | MUST | R |
| DC3-097 | A transferred method’s results are verified in the target domain at full strength; the source domain’s track record is not evidence in the target | 2 | MUST | V |
| DC3-098 | Morphological analysis prunes by cross-consistency before generating designs, and the pruning decisions are recorded | 4 | MUST | R |
| DC3-099 | A contradiction is checked against the five separations of VII.6 before a trade-off is proposed | 3 | MUST | R |
| DC3-100 | A vote composite declares its merge rule before results; the rule is never chosen after seeing which answer it would pick | 2 | MUST | A |
| DC3-101 | Recombined candidates inherit the lineage of every parent and the operator that joined them | 3 | MUST | R |
| DC3-102 | Verified components produced by a creative node are stored with their tests, interface and provenance for reuse | 4 | MUST | R |
| DC3-103 | A composite that beats its parts is checked for the cause: complementarity, a real interaction, or evaluator leakage (BS3-15) | 2 | MUST | V |
| DC3-104 | The agent MAY enumerate small composite spaces exhaustively when their size is below `dc3.enumerate_max` | 5 | MAY | R |
