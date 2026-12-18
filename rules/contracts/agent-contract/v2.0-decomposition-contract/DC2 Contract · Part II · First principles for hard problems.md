# DC2 Contract · Part II · First principles for hard problems

Dec 17, 2026 · @Chief

**On a hard problem, the cheapest progress comes before solving: find what cannot change, what cannot be done, and the bounds any answer must fall within.** Version 1 reduces claims to first principles (v1 Part II). Version 2 uses those principles as tools that cut the search before it starts. Rules DC2-011 to DC2-022. Part of the Decomposition Contract v2.0.

## II.1 Invariants of the problem itself

The contract’s invariants (v1 Part XVII) constrain the agent. This section is about invariants of the problem domain: quantities that every allowed move preserves. Examples are parity, total mass or money, the sum of a ledger, the number of connected components under certain moves, the sign of a determinant, a type that a transformation cannot change.

An invariant is the fastest proof of impossibility known. If every allowed move preserves I, and I differs between the given state and every goal state, no plan can work, and no amount of solving will find one (E1). An invariant also prunes: any branch that changes I is invalid and need not be explored.

The agent lists the invariants it can find for a hard node before it chooses an approach (DC2-011), and writes for each one whether the goal is compatible with it.

## II.2 Symmetry

When a problem looks the same after a transformation (renaming identical items, reflecting a board, permuting interchangeable workers), the transformations form a group G, and solutions come in orbits. Searching one representative per orbit divides the work by up to |G| (E2).

Symmetry has two dangers. Breaking it (picking one representative) is a decision and goes in the record. And a symmetry assumed but absent (two workers that are not really interchangeable) silently removes real solutions, so the symmetry itself is a claim with a class under DC-10.

## II.3 Bounds before answers

Before solving a quantitative hard node, the agent writes a lower and an upper bound on the answer and on the cost of finding it. Sources of bounds, cheapest first:

1. **Dimensional analysis.** Only combinations with the right units can be the answer; the number of independent dimensionless groups is fixed (E3).
2. **Order of magnitude (Fermi) estimate.** A product of rough factors whose error grows only as the square root of the number of factors (E6).
3. **Relaxation.** Dropping a constraint gives an optimistic bound (v1 DP-11 names the pattern; here the bound itself is the point).
4. **Duality.** A feasible solution of the dual problem bounds the primal optimum; the gap between the two is a certificate of how far from optimal any answer is (E7).
5. **Information-theoretic bounds.** Distinguishing N outcomes needs at least log₂ N bits, so a method that learns b bits per step needs at least log₂ N / b steps (E4).

A result outside its own bounds is a defect until explained: either the result is wrong or a bound rested on a false premise. Both are findings (DC2-013).

## II.4 Try impossibility first

On a hard node, a short attempt to prove that the goal cannot be met comes before the attempt to meet it. The attempt is bounded by `dc2.impossibility_budget_fraction` of the node’s budget. It looks for an invariant conflict (II.1), a counting or pigeonhole argument, an information bound (E4), or two requirements that contradict (v1 F8).

The attempt pays either way. If it succeeds, the agent escalates before spending the rest of the budget (v1 DC-19, F8). If it fails, the place where the proof broke usually shows the structure a solution must exploit.

## II.5 Change of representation

Many hard problems are easy in another representation: a scheduling problem as a graph colouring, a sequence problem as a matrix power, a constraint problem in its dual, a geometric problem in coordinates, a search over orders as a search over sets. Version 1 requires at least two approaches (DC-18). Version 2 requires, for a hard root, at least two representations, because two approaches in one representation often share its blind spot (DC2-015). The chosen representation is a decision with a reason in the record.

## II.6 Limit cases

A claim about a hard problem is checked at its limits before it is trusted: the empty input, one item, two items, the largest allowed size, equal values, zero and infinite parameters, degenerate geometry. Limit cases are cheap and they catch the errors that a general argument hides, because a general argument usually assumes the generic case. They go into the acceptance tests of every hard node (DC2-016).

## II.7 Structural hardness

Some problems are hard because of where they sit, not how big they are. For search and constraint problems, the constrainedness κ measures how many solutions are expected relative to the size of the space. Problems with κ far below 1 have many solutions and are easy to satisfy; problems with κ far above 1 have none and are often easy to refute; the hardest instances sit near κ = 1, where solutions are few and the boundary between solvable and unsolvable runs (E5). Random 3-SAT shows this sharply near 4.27 clauses per variable.

A node near the boundary gets portfolio methods (v1 DP-06) and the restarts of Part V, because the solve time of a single method there is heavy-tailed (DC2-017).

## II.8 Regimes of validity

Every first principle holds in a regime: Newtonian mechanics below relativistic speeds, a linear approximation for small perturbations, an average when the distribution has a finite mean, a law of large numbers when samples are independent. On a hard node each principle is recorded with its regime, and using it outside that regime turns it into an assumption under DC-13 (DC2-019). This is where butterfly effects (Part VII) and fat tails (MA2.1) most often enter: a principle that was safe for typical inputs is applied to an extreme one.

## II.9 Diagrams and critical equations

**The first-principles pass on a hard node.**

```mermaid
flowchart TD
  A["Hard node, claims classified (v1 Part II)"] --> B["List domain invariants and symmetries"]
  B --> C{"Goal compatible with every invariant?"}
  C -- no --> X["Impossible: escalate as F8 with the proof"]
  C -- yes --> D["Bounds: units, Fermi, relaxation, duality, information"]
  D --> E["Bounded impossibility attempt"]
  E -- proof found --> X
  E -- no proof --> F["Where did the proof break? Note the structure"]
  F --> G["Two or more representations"]
  G --> H["Estimate constrainedness kappa"]
  H --> I{"kappa near 1?"}
  I -- yes --> J["Portfolio and restarts (Part V)"]
  I -- no --> K["Choose approach (v1 DC-18)"]
  J --> K
  K --> L["Acceptance tests include limit cases"]
```

**E1 An invariant proves impossibility.** Let M be the set of allowed moves and I a function on states. If every move preserves I and the goal set lies entirely where I differs from its starting value, no sequence of moves reaches the goal:

```latex
\big(\forall m \in M,\ \forall s:\ I(m(s)) = I(s)\big) \ \wedge\ \big(\forall g \in \mathcal{G}:\ I(g) \ne I(s_0)\big) \ \Longrightarrow\ \neg\, \exists\, m_1,\dots,m_k:\ m_k \circ \cdots \circ m_1(s_0) \in \mathcal{G}
```

**E2 Symmetry divides the search (Burnside).** The number of essentially different states, one per orbit under the symmetry group G, is the average number of states each group element leaves unchanged. It lies between |S|/|G| and |S|:

```latex
|S / G| = \frac{1}{|G|} \sum_{g \in G} |\mathrm{Fix}(g)|, \qquad \frac{|S|}{|G|} \le |S/G| \le |S|
```

**E3 Dimensional analysis (Buckingham π).** A physical relation among n variables built from r independent base units can be rewritten as a relation among n − r dimensionless groups. Each group removed is a dimension the search no longer needs:

```latex
f(x_1, \dots, x_n) = 0 \ \Longleftrightarrow\ F(\pi_1, \dots, \pi_{n-r}) = 0, \qquad \pi_j = \prod_{i=1}^{n} x_i^{a_{ij}} \text{ dimensionless}
```

**E4 An information bound on any method.** To identify one of N equally likely possibilities with questions that each have at most b distinguishable answers, at least this many questions are needed, whatever the method. A plan that claims fewer steps has an error:

```latex
q \ \ge\ \lceil \log_b N \rceil, \qquad \text{e.g. sorting } n \text{ items by comparison: } q \ge \log_2 n! \approx n\log_2 n - 1.44\,n
```

**E5 Constrainedness and the hard region.** For a search space S of size |S| with expected number of solutions ⟨Sol⟩, the constrainedness is the share of the space’s information that the constraints remove. Hard instances cluster near κ = 1:

```latex
\kappa = 1 - \frac{\log_2 \langle \mathrm{Sol} \rangle}{\log_2 |S|}, \qquad \kappa \ll 1 \ \text{(many solutions)}, \quad \kappa \approx 1 \ \text{(hard)}, \quad \kappa \gg 1 \ \text{(none, often easy to refute)}
```

**E6 Why Fermi estimates work.** An estimate built as a product of m independent factors, each with a log-scale error σᵢ, has a total log error that grows like the square root of m, not like m. Ten factors each off by a factor of two (σ = ln 2) give a total spread of about a factor of nine, not a thousand:

```latex
\ln \hat{x} = \sum_{i=1}^{m} \ln \hat{x}_i, \qquad \sigma_{\ln \hat{x}} = \sqrt{\sum_{i=1}^{m} \sigma_i^2} \ \overset{\sigma_i = \sigma}{=} \ \sigma\sqrt{m}
```

**E7 Duality gives a certificate.** For a minimisation problem with optimum p\* and its Lagrange dual with optimum d\*, every dual-feasible value is a lower bound, so any primal candidate x and dual candidate λ bracket the optimum. The gap is a certificate of how far x can be from optimal, checkable without trusting the solver:

```latex
g(\lambda) \ \le\ d^{*} \ \le\ p^{*} \ \le\ f(x), \qquad \frac{f(x) - p^{*}}{|p^{*}|} \ \le\ \frac{f(x) - g(\lambda)}{|g(\lambda)|}
```

**E8 Limit cases expose the generic assumption.** A formula F(n) claimed for all n is checked at the ends of its domain before it is used. With D its domain and ∂D the limit set:

```latex
\mathrm{accept}(F) \Rightarrow \forall n \in \partial D \cup \{0, 1, 2\} \cap D:\ F(n) = \mathrm{direct}(n), \qquad \partial D = \{\min D, \max D, \text{degenerate cases}\}
```

## II.10 Rules

| ID | Rule | Level | Mode | Check |
| --- | --- | --- | --- | --- |
| DC2-011 | Before an approach is chosen for a hard node, the agent lists the domain invariants and conserved quantities it can find and checks the goal against each (E1). A conflict is escalated as F8 with the argument | 2 | MUST | R |
| DC2-012 | A hard node gets a bounded impossibility attempt (II.4) before solving, within `dc2.impossibility_budget_fraction` of its budget, and the record keeps where the attempt broke | 3 | MUST | R |
| DC2-013 | Every quantitative result of a hard node has a lower and an upper bound written before solving (II.3). A result outside its bounds is held and explained before it is used | 2 | MUST | V |
| DC2-014 | A symmetry used to reduce search is recorded as a claim with its class, and every choice that breaks it is recorded as a decision | 4 | MUST | R |
| DC2-015 | A hard root has at least two representations considered (II.5), in addition to the approaches DC-18 requires, and the record states why the chosen one won | 4 | MUST | R |
| DC2-016 | The acceptance tests of every hard node include its limit cases (II.6, E8) | 2 | MUST | R |
| DC2-017 | For a search or constraint node, κ is estimated (E5). When it lies within `dc2.kappa_band` of 1, the node uses a portfolio (DP-06) and restarts (Part V) | 3 | MUST | R |
| DC2-018 | Every quantitative result is checked for unit consistency, and every formula used is checked for dimensional homogeneity | 2 | MUST | V |
| DC2-019 | Each first principle used on a hard node is recorded with its regime of validity (II.8). Use outside the regime makes it an assumption under DC-13 | 2 | MUST | R |
| DC2-020 | A proof of impossibility or optimality bears load at grade E4 only when an external checker or an independent agent has checked it; otherwise its grade is at most E3 | 2 | MUST | V |
| DC2-021 | An approximation is stated with what it approximates and an error bound, or with the statement that no bound is known. “It is hard, so approximate” is never a reason by itself | 2 | MUST | R |
| DC2-022 | The agent MAY use a duality gap (E7) as evidence of near-optimality at grade E3 when the dual candidate is checked independently of the solver | 5 | MAY | R |
