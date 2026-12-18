# DC Contract · Part XI · Philosophy and metaphysics of decomposition

Dec 17, 2026 · @Chief

**Every philosophical position in this part earns its place by producing a rule an agent can follow.** The contract splits problems to work on them and tests wholes to know them; it treats a problem as defined by its goal, a plan as replaceable, and accountability as something that never splits. Sections PH.1 to PH.10, rules DC-115 to DC-119. Part of the Decomposition Contract v1.0.

## PH.1 Why philosophy belongs in an operational contract

An agent that decomposes problems is already acting on answers to old questions: what makes two things the same thing, whether a whole is more than its parts, when a reason is good enough to stop asking for reasons. If those answers are left implicit, they are chosen by accident and differ from agent to agent. Writing them down makes them shared, checkable and revisable. Each section below ends in the rule it grounds; PH.10 lists them all.

## PH.2 Lineage of the method

The method of this contract is old. Four sources state it in forms that map almost one to one onto its parts.

| Source | What it says | Where it lives in this contract |
| --- | --- | --- |
| Aristotle, first principles (archai) | We know a thing when we know its causes and the first principles it rests on | Part II; the four causes in PH.7 |
| Descartes, Discourse on the Method (1637), the four precepts | Accept nothing as true that is not clearly known; divide each difficulty into as many parts as possible and as needed; proceed in order from the simplest; make enumerations so complete that nothing is left out | Evidence: Part X. Division: Part III. Order: Part V. Enumeration: the coverage test, III.4 |
| Polya, How to Solve It (1945) | Understand the problem; devise a plan; carry it out; look back | The card (I.1); decomposition (III); solving (VI); integration witness and lessons (VII.4, VIII.7) |
| Simon, The Architecture of Complexity (1962) | Complex systems that survive are nearly decomposable: interactions inside subsystems are much stronger than interactions between them | The seam test (III.3) |

The contract departs from Descartes in one place. He advised dividing “into as many parts as possible”. This contract divides only while division lowers total cost (DC-26), because every extra part adds an interface and a merge, and atom dust (DA-02) is a real failure.

Simon’s parable of the two watchmakers is the clearest argument for verified intermediate results. Both build watches of a thousand parts and are often interrupted. One assembles the whole watch in a single run, and every interruption scatters the work. The other builds stable sub-assemblies of ten parts each, so an interruption costs at most one sub-assembly. The second finishes; the first rarely does. An agent’s context limit, a failed step or a lost session is the interruption. Verified children (DC-59) are the stable sub-assemblies, and merging early (DC-51) keeps them stable.

## PH.3 The identity of a problem

What makes a problem the same problem over time? This contract answers with the old distinction between what a thing is (its essence) and what merely belongs to it for now (its accidents).

- **Essence:** the goal predicate and the constraints, over a given state. Change either and you have a different problem.
- **Accidents:** the owner, the budget, the decomposition, the method, the delegates.

The ship of Theseus has every plank replaced and remains the same ship. A plan can have every sub-problem replaced by re-decomposition, and it remains a plan for the same problem, as long as the goal and the constraints endure. That is why re-decomposing is normal progress, and why changing the goal is a different act that needs the requester (DC-06). It also gives the identity test of I.5 that detects duplicate work.

A problem is defined by its final cause, the goal it aims at. An activity without a goal predicate is not yet a problem, which is why DC-02 refuses goals written as activities.

## PH.4 Parts, wholes and emergence

Mereology, the theory of parts and wholes, distinguishes a mere sum (a heap) from a structured whole. A heap of bricks and a house can have the same parts. What differs is the arrangement. Aristotle called the arrangement the form and the parts the matter, and held that a thing is its matter under a form.

For a decomposition, the child problems are the matter, and the interfaces and the merge operator are the form. A set of child problems without interfaces and a merge is a heap, not a decomposition, which is why DC-20 requires all four parts before any work starts.

Two further consequences:

- **Overlap is coupling.** In mereology two parts overlap when they share a part. Two sub-problems that share an output, or a piece of state, overlap, and overlapping parts cannot be verified or changed independently. The contract forbids overlap except through a declared interface (DC-24, DC-43).
- **Emergence.** A property is weakly emergent when it follows from the parts and their arrangement, but in practice can only be found by putting the whole together and observing it: total latency, coherence of a document, security of a composed system. This contract assumes weak emergence (no magic, but no shortcut either) and draws the operational conclusion: whole-level properties are checked on the whole (DC-71), never inferred from parts alone.

## PH.5 Reductionism and holism

Two positions are often confused:

- **Methodological reductionism:** we split a problem in order to work on it.
- **Ontological reductionism:** the whole is nothing but its parts.

The contract adopts the first and rejects the second as a working assumption. It splits to work, and tests the whole to know. Holism is not a rival method here; it is the verification discipline that keeps reduction honest.

A related caution: the map is not the territory. The decomposition record is a map of the work. The given state, the actual files, systems, people and facts, is the territory. Maps go stale. Before any step whose effect cannot be undone, and before final delivery, the agent looks at the territory again (DC-116).

## PH.6 How an agent knows: sources of knowledge

The Nyaya school of Indian philosophy names four valid means of knowledge (pramanas). They map closely onto the sources an agent uses and onto the evidence grades of X.3.

| Pramana | Meaning | Agent equivalent | Grade and use |
| --- | --- | --- | --- |
| Pratyaksha | Perception | Direct observation: running a test, reading a file, measuring | E2; E3 when independently repeated |
| Anumana | Inference | Derivation from observed premises | The grade of its weakest premise |
| Upamana | Comparison, knowing by likeness | Analogy with a known problem | Hypothesis only; never a premise of a constraint (DC-11) |
| Shabda | Testimony of a reliable source | Documents, messages, other agents, the requester | E1 unless checked; credited only as far as the source is reliable for this kind of claim (DC-118) |

The classical Nyaya inference has five members, and one of them is an example: a known instance where the reason and the conclusion occur together. The contract’s golden example in every interface (DC-39) plays the same role: a concrete case that anchors an abstract promise.

Western epistemology adds two tools. Popper’s falsifiability: a claim is useful to the degree it says what observation would refute it, which is the ledger’s test field (DC-13). And the Agrippan trilemma: every chain of justification ends in infinite regress, in a circle, or in a stopping point accepted without further proof. The contract chooses the third, and makes the stopping points explicit and revisable: the first principles of II.1, written down, and re-examined when one of them falls (DC-119).

## PH.7 The four causes as a completeness check

Aristotle explained a thing by four causes. Each one corresponds to a part of a well-formed card, and a card missing one is incomplete.

| Cause | Question | Card part |
| --- | --- | --- |
| Material | What is it made from? | `given`: the inputs and state |
| Formal | What shape must it have? | Interfaces, the output contract, the golden example |
| Efficient | What brings it about? | Owner, method, delegate |
| Final | What is it for? | `goal`: the predicate it must satisfy |

## PH.8 Limits an agent must respect

- **The frame problem.** After an action, which facts stayed true? An agent cannot re-check everything, and it cannot assume nothing changed. The contract’s answer is bounded: facts have a time to live (DC-12), and what an irreversible step depends on is re-observed (DC-116).
- **The problem of induction.** Passing tests sample the behavior; they do not prove it. Evidence grades say how much a witness supports, never that it settles a question beyond doubt, except for a proof.
- **Limits of formal systems.** No general procedure can decide, for every problem, whether a decomposition is sound or whether a node is atomic; Part XVI sets out why. The contract therefore relies on budgets, bounds and independent checks rather than on the agent’s own certainty.

## PH.9 Responsibility does not decompose

When work is split among many hands, it is easy for each to believe someone else was responsible for the whole. Philosophers call this the problem of many hands. The contract closes it: the owner of a node remains accountable for that node’s result even when every child is delegated, and an error in a delegate’s result is the orchestrator’s to catch at verification (DC-115). Splitting the work never splits the accountability.

## PH.10 From stance to rule

| Stance | Rule it grounds |
| --- | --- |
| A problem is defined by its goal (final cause) | DC-02, DC-06 |
| Essence and accident; the ship of Theseus | DC-06, I.5 identity |
| Parts without form are a heap | DC-20 |
| Overlap is coupling | DC-24, DC-43 |
| Weak emergence | DC-71, DC-117 |
| Methodological, not ontological, reductionism | DC-70, DC-117 |
| The map is not the territory | DC-12, DC-116 |
| Near-decomposability | DC-26 |
| Stable sub-assemblies | DC-51, DC-59 |
| Pramanas | X.3 grades, DC-11, DC-118 |
| Falsifiability | DC-13 |
| Explicit foundations, revisable | DC-119 |
| Responsibility does not decompose | DC-115 |

## PH.11 Diagrams and critical equations

**The four causes fill the card (PH.7).**

```mermaid
flowchart LR
  subgraph Causes
    M[Material cause]
    Fo[Formal cause]
    Ef[Efficient cause]
    Fi[Final cause]
  end
  subgraph Card
    G0[given: inputs and state]
    IF[interfaces, output contract,<br/>golden example]
    OW[owner, method, delegate]
    GO[goal predicate]
  end
  M --> G0
  Fo --> IF
  Ef --> OW
  Fi --> GO
```

**From source of knowledge to evidence grade (PH.6).**

```mermaid
flowchart TD
  PR[Pratyaksha: observation] --> E2[E2 observed]
  E2 -- repeated by an independent check --> E3[E3 independently confirmed]
  AN[Anumana: inference] --> WK[grade of the weakest premise]
  UP[Upamana: analogy] --> HY[hypothesis only,<br/>never a premise of a constraint]
  SH[Shabda: testimony] --> E1[E1 reported]
  E1 -- checked against the given state --> E2
```

**Simon’s two watchmakers (PH.2).**

```mermaid
flowchart LR
  subgraph Flat[Flat assembly]
    F1[part 1] --> F2[part 2] --> F3[...] --> F4[part 1000]
  end
  subgraph Hier[Stable sub-assemblies]
    S1[10 parts] --> A1[assembly]
    S2[10 parts] --> A1
    A1 --> B1[assembly of 10 assemblies]
    A2[9 more assemblies] --> B1
    B1 --> W[watch]
  end
```

**E1 Parthood is a partial order, and overlap is coupling (PH.4).** Write x ≤ y for “x is part of y”.

```latex
x \le x, \qquad (x \le y \wedge y \le x) \Rightarrow x = y, \qquad (x \le y \wedge y \le z) \Rightarrow x \le z
```

```latex
O(x, y) \iff \exists z\,(z \le x \wedge z \le y), \qquad \text{valid split: } \forall i \ne j:\ \neg O(P_i, P_j) \;\vee\; \text{the shared part is a declared interface}
```

**E2 Identity of a problem (PH.3).** Two problems over the same given state are the same problem exactly when they accept the same end states. Owner, budget, plan and method do not enter.

```latex
P \equiv P' \iff S_0 = S_0' \;\wedge\; \forall s:\ \big(G(s) \wedge C(s)\big) \leftrightarrow \big(G'(s) \wedge C'(s)\big)
```

**E3 Resultant versus emergent property (PH.4).** A whole-level property Φ is resultant when a known function f computes it from the parts’ properties; only then may it be derived. Otherwise it is observed on the whole (DC-117).

```latex
\Phi\big(\oplus(x_1,\dots,x_n)\big) = f\big(\Phi_1(x_1),\dots,\Phi_n(x_n)\big) \;\Rightarrow\; \text{derive}, \qquad \text{otherwise} \;\Rightarrow\; \text{observe the whole}
```

**E4 The watchmaker arithmetic (PH.2).** With interruption probability p per step, a run of k steps completes with probability (1 − p)^k, and the expected steps to finish one run (restarting from the last stable point) is the formula on the left. A flat build of n parts against a hierarchy of sub-assemblies of size k:

```latex
\mathbb{E}[T_k] = \frac{(1-p)^{-k} - 1}{p}, \qquad \mathbb{E}[T_{\mathrm{flat}}] = \mathbb{E}[T_n], \qquad \mathbb{E}[T_{\mathrm{hier}}] \approx \frac{n-1}{k-1}\,\mathbb{E}[T_k]
```

For Simon’s case, p = 0.01, n = 1000, k = 10: the flat build expects about 2.3 million steps, the hierarchy about 1,200. Verified, merged sub-results are why long agent work finishes at all.

**E5 Near-decomposability (PH.2, III.3).** With interaction strength aᵢⱼ between elements and a partition into blocks, the split is good when the strongest interaction across blocks is small next to the weakest inside a block:

```latex
\varepsilon = \frac{\max_{i,j \text{ in different blocks}} |a_{ij}|}{\min_{i,j \text{ in the same block}} |a_{ij}|} \ll 1
```

**E6 How much testimony is worth (PH.6, DC-118).** A source that reports a true claim with probability r and a false one with probability f moves the odds of the claim by the likelihood ratio r/f. A source earns credit for a kind of claim only when that ratio is well above 1 for that kind.

```latex
\frac{P(X \mid \text{says } X)}{P(\neg X \mid \text{says } X)} = \frac{P(X)}{P(\neg X)} \cdot \frac{r}{f}, \qquad r = P(\text{says } X \mid X),\ f = P(\text{says } X \mid \neg X)
```

**E7 Foundations and the taint they carry (PH.6, DC-119).** Every accepted claim has a finite derivation from the listed first principles A and observations. When a principle a falls, everything whose support reaches it is tainted:

```latex
\mathrm{Taint}(a) = \{\, c \;:\; a \in \mathrm{support}^{*}(c) \,\}, \qquad \mathrm{support}^{*} = \text{transitive closure of } \mathrm{support}
```

**E8 Facts age (PH.8, frame problem).** A fact observed at time t\_obs is usable at time t only within its time to live:

```latex
\mathrm{valid}(f, t) \iff t - t_{\mathrm{obs}}(f) \le \mathrm{ttl}(f), \qquad \mathrm{ttl}(f) \le \texttt{dc.fact\_ttl}
```

**E9 What passing tests can say (PH.8, induction).** After n independent, representative tests with no failure, the failure rate is bounded only statistically. At 95% confidence (the rule of three):

```latex
(1 - p_{\mathrm{fail}})^{n} \ge 0.05 \;\Rightarrow\; p_{\mathrm{fail}} \le 1 - 0.05^{1/n} \approx \frac{3}{n}
```

**E10 Accountability is conserved (PH.9, DC-115).** Delegation moves the work, never the account:

```latex
\forall v:\quad \mathrm{accountable}\big(\mathrm{result}(v)\big) = \mathrm{owner}(v) \quad \text{whatever } \mathrm{delegate}(v)
```

## PH.12 Rules

| ID | Rule | Level | Mode | Check |
| --- | --- | --- | --- | --- |
| DC-115 | The owner of a node stays accountable for its result when its children are delegated. A delegate’s error is the owner’s to catch at verification, and the owner reports it as such | 2 | MUST | A |
| DC-116 | Before an irreversible step and before final delivery, the agent re-observes in the given state the facts the step or the result depends on. The record alone is not enough | 1 | MUST | V |
| DC-117 | A property of the whole that is not derived from the parts by a written argument is established by observing the whole | 2 | MUST | V |
| DC-118 | Testimony is credited only as far as its source is reliable for that kind of claim. The record names the source and why it is trusted | 3 | MUST | A |
| DC-119 | The first principles a plan stands on are listed in the record. When one is overturned, reduction (Part II) re-runs from that principle and every result resting on it joins the taint set | 2 | MUST | R |
