# DC Contract · Part XX · Patterns and anti-patterns

Dec 17, 2026 · @Chief

A pattern is a shape of decomposition that has worked often enough to be worth naming; an anti-pattern is one that has failed often enough. Patterns are hypotheses (L.4): an agent picks one because the problem’s signals match, then checks that the match holds on this problem. Pattern IDs are DP-01 to DP-14; anti-pattern IDs are DA-01 to DA-12. Rule IDs are DC-158 to DC-160.

## XX.0 Choosing a pattern

```mermaid
flowchart TD
  P[Problem signals] --> Q1{Same operation on many independent items?}
  Q1 -- yes --> DP01[DP-01 map and reduce]
  Q1 -- no --> Q2{Output is a pipeline of stages?}
  Q2 -- yes --> DP03[DP-03 pipeline]
  Q2 -- no --> Q3{Major unknown blocks the plan?}
  Q3 -- yes --> DP05[DP-05 spike first]
  Q3 -- no --> Q4{Risk is in integration, not parts?}
  Q4 -- yes --> DP04[DP-04 walking skeleton]
  Q4 -- no --> Q5{Replacing a running system?}
  Q5 -- yes --> DP08[DP-08 strangler]
  Q5 -- no --> Q6{Many plausible approaches?}
  Q6 -- yes --> DP06[DP-06 portfolio]
  Q6 -- no --> DP02[DP-02 divide and conquer by seam]
```

## XX.1 Patterns

| ID | Pattern | Signals | Shape | Watch for |
| --- | --- | --- | --- | --- |
| DP-01 | Map and reduce | One operation over many independent items | AND split into identical children; associative fold merge | Hidden dependence between items; a non-associative reduce |
| DP-02 | Divide and conquer by seam | A clean low-coupling cut exists | AND split along the seam with least coupling | Cross terms at merge (VII.5) |
| DP-03 | Pipeline | Data passes through ordered stages | Chain of children, each an interface to the next | Errors amplified downstream; validate at each seam |
| DP-04 | Walking skeleton | Integration risk exceeds component risk | Thinnest end-to-end path first, then thicken | Mistaking the skeleton for the product |
| DP-05 | Spike | One unknown decides the plan | A time-boxed experiment child before any other split | Spike code merged into the result |
| DP-06 | Portfolio | Several approaches are plausible and cheap to start | OR split; merge by selection on a shared test | Picking by sunk cost instead of the test |
| DP-07 | Case analysis | Input space falls into distinct regimes | Case split with a loud default | Missing case (L.5 false dichotomy) |
| DP-08 | Strangler | A running system must be replaced without downtime | Route traffic case by case from old to new | Two systems of record at once |
| DP-09 | Interface first | Many children will share a boundary | Define and freeze interfaces, then solve children in parallel | Interface drawn before the problem is understood |
| DP-10 | Invert the problem | Forward search is huge; the goal state is narrow | Work backwards from the goal, or solve the dual | Translation back is a child with its own tests |
| DP-11 | Relax and tighten | Constraints make every attempt fail | Solve without one constraint, then add it back | Relaxed answer reported as final |
| DP-12 | Fixed-point iteration | Two parts each need the other’s output | Iterate under MM.4 conditions | Iterating without showing convergence |
| DP-13 | Generalize to simplify | The specific case is messy, a general one is clean | Solve the general problem, then specialize | Over-engineering beyond the requester’s need |
| DP-14 | Red team | A result is high-stakes and hard to check | A separate child whose only goal is to break the result | Red team sharing the solver’s assumptions |

## XX.2 Anti-patterns

| ID | Anti-pattern | How it looks | Why it fails | Remedy |
| --- | --- | --- | --- | --- |
| DA-01 | Org-chart split | Children mirror teams, tools or habits, not the problem | Seams fall where coupling is high | Cut on the problem’s structure (III.2, DMQ-01) |
| DA-02 | Atom dust | Far more atoms than needed | Interface and merge cost exceed the work (PC.9 E3) | Merge siblings until width is near n\* (III.8 E4) |
| DA-03 | Monolith in disguise | One child holds almost all the work | No gain; the split is a rename | Split that child, or solve whole |
| DA-04 | Premature interface | Interfaces frozen before the problem is understood | Every change breaks a contract | Spike first (DP-05), then freeze |
| DA-05 | Merge at the end | All children finish before anything is integrated | Integration failures found last and costliest | Merge early (V.7), walking skeleton (DP-04) |
| DA-06 | Self-grading | The solver is the only verifier | Shared blind spot (MM.8) | Independent verifier for E3 and above |
| DA-07 | Telephone chain | Briefs passed down many delegation levels | Meaning decays as f^h (IX.6) | Shallow delegation, briefs from the source |
| DA-08 | Silent pick | A conflict settled by choosing one answer unannounced | Wrong answer with confidence | Treat as F5; surface it (VII.3) |
| DA-09 | Sunk-cost march | Continuing because of spend so far | Good money after bad (VIII.8 E5) | Decide on remaining cost and value only |
| DA-10 | Gold plating | Children add what nobody asked for | Scope creep, untested extras | Do not merge extras (DE-11) |
| DA-11 | Assumption cascade | Untested assumptions stacked as premises | One false base taints everything | Test load-bearing assumptions first (MA.8) |
| DA-12 | Analysis paralysis | Reduction and planning eat the budget | Nothing solved | Cap reduction at dc.reduction\_budget\_fraction |

## XX.3 Diagrams and critical equations

**Walking skeleton versus merge at the end.**

```mermaid
gantt
  dateFormat X
  axisFormat %s
  section Merge at the end (DA-05)
  Parts built separately      :a1, 0, 8
  Integration and its fixes   :a2, 8, 13
  section Walking skeleton (DP-04)
  Thin end-to-end path        :b1, 0, 2
  Thicken parts, integrate as you go :b2, 2, 10
```

**E1 Divide and conquer cost (DP-02, DP-01).** For a split into a children of size n/b with merge cost f(n), the master theorem gives:

```latex
T(n) = a\,T(n/b) + f(n), \qquad T(n) = \begin{cases} \Theta(n^{\log_b a}) & f(n) = O(n^{\log_b a - \epsilon}) \\ \Theta(n^{\log_b a} \log n) & f(n) = \Theta(n^{\log_b a}) \\ \Theta(f(n)) & f(n) = \Omega(n^{\log_b a + \epsilon}) \end{cases}
```

The third case is the merge-dominated regime: when merging costs more than solving, more splitting does not help.

**E2 Pipeline throughput (DP-03).** The slowest stage sets the rate; latency is the sum:

```latex
\text{throughput} = \frac{1}{\max_k t_k}, \qquad \text{latency} = \sum_k t_k
```

**E3 Spike value (DP-05).** A spike costing c\_s that resolves an unknown with probability r is worth running when the expected rework it avoids is larger:

```latex
r \cdot P(\text{wrong plan}) \cdot W_{\text{rework}} > c_s
```

**E4 Portfolio (DP-06).** With k independent approaches each succeeding with probability p, at least one succeeds with probability:

```latex
P(\ge 1 \text{ success}) = 1 - (1-p)^{k}
```

Three approaches at p = 0.4 give 0.78; the extra cost is worth it when a single failure is expensive.

**E5 Error amplification in a pipeline.** If stage k passes on a fraction e\_k of bad items and each later stage can only lose quality:

```latex
P(\text{output good}) = \prod_{k} (1 - e_k)
```

which is why DP-03 validates at every seam.

## XX.4 Rules

| ID | Rule | Level | Mode | Check |
| --- | --- | --- | --- | --- |
| DC-158 | A decomposition record that uses a named pattern says which signals matched and how the match was checked on this problem. | 3 | MUST | R |
| DC-159 | A run review checks the decomposition against DA-01 to DA-12, and any match found is recorded with its remedy. | 3 | MUST | A |
| DC-160 | An agent MAY use a pattern not listed here when it states its signals, shape and failure mode in the same form as XX.1. | 4 | MAY | R |
