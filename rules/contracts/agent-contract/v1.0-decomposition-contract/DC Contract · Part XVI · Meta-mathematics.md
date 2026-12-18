# DC Contract · Part XVI · Meta-mathematics

Dec 17, 2026 · @Chief

Part XV gives numbers to compute. This part proves that the method itself behaves: that it ends, that a schedule exists when the graph has no cycle, that loops which feed back converge or are cut, that merges do not depend on accidents of order, and where the method’s limits lie. It also says what an agent does because of those limits. Labels are MM.n. Rule IDs are DC-140 to DC-144.

## MM.0 Map of the guarantees

```mermaid
flowchart TD
  WF[MM.1 split relation is well founded] --> TERM[MM.2 every run ends]
  DAG[MM.3 acyclic graph] --> TOPO[a schedule exists]
  FIX[MM.4 monotone or contracting loops] --> CONV[feedback converges or is cut]
  ALG[MM.5 merge algebra] --> ORD[merge result is independent of order where claimed]
  GAL[MM.6 abstraction and concretion] --> SOUND[conclusions on the abstract model hold on the real one]
  LIM[MM.7 undecidability] --> BUD[budgets and timeouts are required]
  GOD[MM.8 incompleteness] --> EXT[an external checker is required]
  CH[MM.9 interfaces as types] --> COMP[well-typed composition]
  NPH[MM.10 hard coupling] --> IND[some problems do not split well]
```

## MM.1 Splitting is a well-founded relation

Write Q ≺ P when Q is a child of P in a recorded decomposition. Coverage with exclusive ownership (MA.3) and dc.min\_children = 2 mean each child owns a strict subset of P’s goal and constraint items, or P’s depth is one less than the child’s. A relation is well founded when there is no infinite chain P₀ ≻ P₁ ≻ P₂ ≻ ... . The depth bound alone makes ≺ well founded:

```latex
Q \prec P \;\Rightarrow\; d(Q) = d(P) + 1, \qquad d(Q) \le \texttt{dc.max\_depth} \;\Rightarrow\; \text{no infinite descending chain}
```

The agent may rely on this only because the depth bound is enforced, not because problems “get smaller” in some informal sense.

## MM.2 Termination

Take the measure on a node’s state:

```latex
\mu(v) = \big(\texttt{dc.max\_depth} - d(v),\; \texttt{dc.max\_backtracks} - b(v),\; \texttt{dc.max\_retries} - r(v),\; B_{\text{left}}(v)\big) \in \mathbb{N}^4
```

ordered lexicographically. Every step of PC.1 either returns, or recurses into a child (first component falls), or backtracks (second falls), or retries (third falls), or spends budget (fourth falls). The lexicographic order on ℕ⁴ is well founded, so every run reaches verified, failed or escalated in finitely many steps:

```latex
\forall \text{ step } v \to v': \; \mu(v') <_{\text{lex}} \mu(v) \quad\Longrightarrow\quad \text{the run terminates}
```

A backtrack resets the retry counter but never the backtrack counter, which is why the second component sits before the third.

## MM.3 An acyclic graph has a schedule

Claim: a finite directed graph with no cycle has a topological order. Proof: a finite acyclic graph has a node with no incoming edge (otherwise follow incoming edges backwards; with finitely many nodes some node repeats, which is a cycle). Put that node first, remove it, and repeat on the rest, which is still acyclic. The converse holds too, so a cycle is exactly what prevents a schedule:

```latex
G \text{ is acyclic} \iff \exists\, \pi: V \to \{1, \dots, |V|\} \text{ bijective with } (u,v) \in E \Rightarrow \pi(u) < \pi(v)
```

This is why V requires cycles to be broken before scheduling, by a fixed point, a stub that is replaced before merge, or a new cut.

## MM.4 Feedback loops: monotone fixed points and contractions

When two children depend on each other, the agent iterates xₖ₊₁ = F(xₖ). Two results say when that is safe.

Knaster and Tarski: if the states form a complete lattice and F is monotone, F has a least fixed point, reached from the bottom element by iteration when F is also continuous:

```latex
x \sqsubseteq y \Rightarrow F(x) \sqsubseteq F(y) \quad\Longrightarrow\quad \mathrm{lfp}(F) = \bigsqcup_{k \ge 0} F^{k}(\bot)
```

Banach: if F is a contraction with factor L < 1 in a complete metric, iteration converges to the unique fixed point, and the error after k rounds is bounded:

```latex
d(F(x), F(y)) \le L\, d(x, y) \quad\Longrightarrow\quad d(x_k, x^{*}) \le \frac{L^{k}}{1 - L}\, d(x_1, x_0)
```

Rounds needed for tolerance ε, which the agent compares with dc.max\_fixpoint\_rounds before it starts:

```latex
k \ge \frac{\ln\big(\varepsilon (1 - L) / d(x_1, x_0)\big)}{\ln L}
```

If neither condition can be shown, the loop is not iterated blind: the agent cuts it (V.2) or escalates.

## MM.5 Merge algebra

The merge operators of VII are only safe to apply in parallel or in any order when they have the right algebraic laws.

| Law | Equation | What it permits |
| --- | --- | --- |
| Associativity | (a ⊕ b) ⊕ c = a ⊕ (b ⊕ c) | Tree-shaped fold in log₂ n rounds |
| Identity | e ⊕ a = a | An empty child changes nothing |
| Commutativity | a ⊕ b = b ⊕ a | Any arrival order |
| Idempotence | a ⊕ a = a | A duplicate delivery changes nothing |

An operator with all four is a join-semilattice with bottom; its merge result is the least upper bound and does not depend on order, grouping or duplicates:

```latex
\bigoplus_{i \in I} a_i = \bigsqcup \{a_i : i \in I\} \quad \text{for any order, grouping or repetition of } I
```

When two children each change a shared base S, the merge is a pushout: the smallest result that contains both changes and agrees on S. If the two changes disagree on S, no pushout exists and the merge is a conflict (F5), not a choice for the agent to make silently:

```latex
\begin{array}{ccc} S & \xrightarrow{f} & A \\ \downarrow g & & \downarrow \\ B & \longrightarrow & A \sqcup_S B \end{array}
```

## MM.6 Abstraction and concretion

An agent often reasons on a simplified model of the problem. The model is sound when a Galois connection links it to the real problem: an abstraction α and a concretion γ with

```latex
\alpha(x) \sqsubseteq a \iff x \sqsubseteq \gamma(a)
```

Under this condition, a safety property proved on the abstract model holds on every real state the model covers. Liveness and exact values do not transfer this way. An agent that solves on a model says which model, and checks the answer on the real problem before it is verified (V1 at least).

## MM.7 Limits: undecidability means budgets

Whether an arbitrary procedure halts is undecidable, and by Rice’s theorem so is every non-trivial question about what an arbitrary procedure computes. An agent therefore cannot know in general whether a child will finish or whether a solution is correct by inspection alone. Two consequences are mandatory: every step has a budget and a timeout (DC-133), and correctness is established by tests and checks with stated grades, never by declaration.

```latex
\neg\exists\, h \text{ computable}: h(M, x) = 1 \iff M \text{ halts on } x
```

## MM.8 Limits: incompleteness means external checkers

A consistent formal system strong enough for arithmetic cannot prove its own consistency. The practical reading for agents: a solver’s own reasoning cannot certify itself. Grades above E2 come from a check outside the solver, by a different agent, method or source (VI, V2 and V3).

```latex
T \text{ consistent and sufficiently strong} \;\Rightarrow\; T \nvdash \mathrm{Con}(T)
```

## MM.9 Interfaces as types, solutions as proofs

Under the Curry and Howard correspondence, a type is a proposition and a program of that type is its proof. Read an interface as a type and a producer’s output as a term of it. Composition is well typed exactly when each producer’s output type matches what the receiver expects:

```latex
\frac{\Gamma \vdash f : A \to B \qquad \Gamma \vdash g : B \to C}{\Gamma \vdash g \circ f : A \to C}
```

This is why IV asks for schemas and golden examples: a schema is the type, a golden example is a checked term.

## MM.10 Limits: hard coupling

Some problems do not decompose with positive gain at any seam: their choices are coupled so tightly that every cut leaves k close to s (MA.2). Many NP-hard problems behave this way on worst-case inputs. The agent’s duties are to detect this early (no seam passes III.3), to say so, and to choose between an approximate method with a stated bound, a smaller scope agreed with the requester, or escalation (DE-05). It does not hide the coupling by splitting anyway.

## MM.11 Diagrams and critical equations

**Feedback loop decision.**

```mermaid
flowchart TD
  L[Two children depend on each other] --> M{F monotone on a lattice?}
  M -- yes --> KT[Iterate from bottom; least fixed point]
  M -- no --> C{F a contraction, L below 1?}
  C -- yes --> BN[Iterate; rounds from the Banach bound]
  C -- no --> CUT[Cut the loop: re-split, stub with tests, or escalate]
  KT --> R{Rounds within dc.max_fixpoint_rounds?}
  BN --> R
  R -- yes --> OK[Converged; verify]
  R -- no --> CUT
```

**E1 Well-founded induction.** The proof rule that makes recursive solving sound:

```latex
\Big(\forall P: \big(\forall Q \prec P: \Phi(Q)\big) \Rightarrow \Phi(P)\Big) \;\Rightarrow\; \forall P: \Phi(P)
```

With Φ(P) read as “solve(P) returns a verified, failed or escalated envelope”, this is MM.2 in one line.

**E2 Number of topological orders.** Parallel freedom grows with independence: for n mutually independent nodes there are n! valid orders; each edge removes some. The scheduler picks by the key of V.9 E6, never by accident of order.

**E3 Fold depth.** For an associative operator:

```latex
\mathrm{depth}\big(\textstyle\bigoplus_{i=1}^{n} a_i\big) = \lceil \log_2 n \rceil
```

## MM.12 Rules

| ID | Rule | Level | Mode | Check |
| --- | --- | --- | --- | --- |
| DC-140 | Every run carries a termination measure (MM.2) in its records, and no step increases it. | 2 | MUST | R, A |
| DC-141 | A feedback loop between children is iterated only when the agent has shown monotonicity on a lattice or a contraction, and its round count fits dc.max\_fixpoint\_rounds; otherwise the loop is cut. | 2 | MUST | R |
| DC-142 | A merge that runs in parallel, in any order or with possible duplicates uses an operator whose needed laws (MM.5) are stated in the merge spec and tested. | 2 | MUST | V |
| DC-143 | A result obtained on a simplified model is checked on the real problem before it is marked verified (MM.6). | 2 | MUST | V |
| DC-144 | No grade above E2 rests on the solver’s own reasoning alone (MM.8). | 1 | MUST | A |
