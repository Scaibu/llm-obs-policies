# DC3 Contract · Part III · Creativity as an operation

Contract version 3.0.0 · 2026-12-17

**For an agent, creativity is not a mood but a measurable operation: producing candidates that are new relative to a declared reference set, valuable by declared criteria, and unlikely under a baseline generator, and then selecting among them without fooling itself.** Version 1 handles an open goal by a rubric, an OR split and selection (v1 DE-08). Version 3 says how the candidates worth selecting are produced, how much novelty is worth, and where creativity turns into noise. Rules DC3-027 to DC3-042.

## III.1 A working definition

A candidate x is creative for a node when three things hold, each measured against something written down before the search:

| Property | Measured as | Reference |
| --- | --- | --- |
| Novel | Distance from the reference set R, or surprisal under a baseline generator B | R and B declared on the card |
| Valuable | Score on the node’s rubric or tests | v1 rubric, v3 evaluator panel |
| Non-obvious | Low probability under B: a competent default would not produce it | B is the agent’s own unprompted answer, or the field’s standard method |

```latex
N_R(x) = \frac{1}{k}\sum_{j=1}^{k} d\big(x, r_j(x)\big), \qquad N_B(x) = -\log p_B(x), \qquad \mathrm{creative}(x) \iff N(x) \ge \nu \ \wedge\ V(x) \ge \tau
```

where r\_1(x), ..., r\_k(x) are the k nearest members of R. Novelty without value is noise; value without novelty is retrieval. Neither alone is creativity, and neither alone is what a creative node is asked for (DC3-028).

## III.2 Three kinds of creativity, three different operators

| Kind | What changes | Operator | Example in agent work |
| --- | --- | --- | --- |
| Combinational | New pairings of known elements | Recombine, blend, transfer by analogy (Part VII) | Using a caching idea from databases in a planning loop |
| Exploratory | New points in a known space | Mutate, search, explore the edges (Parts V, VI) | A new schedule rule within the given feature set |
| Transformational | The space itself: a new representation, a dropped or added constraint | Change representation, relax or invert a constraint, add a dimension | Treating a scheduling problem as a market (v2 DP2-10) |

Transformational moves cannot be reached by search inside the old space, however long it runs (PH3.5). An agent whose budget goes entirely to exploration of one representation has ruled out the most valuable kind of creativity in advance.

```mermaid
flowchart TD
  P["Problem in representation R0"] --> X["Exploratory: search within R0"]
  P --> C["Combinational: join elements of R0 with elements from other domains"]
  P --> T["Transformational: change R0"]
  T --> T1["Drop a constraint"]
  T --> T2["Invert a constraint"]
  T --> T3["Add a dimension"]
  T --> T4["Change the unit of analysis"]
  X --> S["Candidates"]
  C --> S
  T1 --> S
  T2 --> S
  T3 --> S
  T4 --> S
  S --> E["Evaluator panel, Part IX"]
```

## III.3 Operators of creative generation

Each operator below is a generator with a known bias. The agent names the operator on every candidate’s lineage (DC3-009) so that later it can see which operators pay.

| Operator | Move | Bias it introduces |
| --- | --- | --- |
| Mutate | Small change to a candidate | Stays near parents; local |
| Recombine | Parts of two candidates joined | Assumes parts are modular (VII.3) |
| Transfer | Map a structure from a source domain | Surface similarity mistaken for structure |
| Blend | Merge two concepts into one with emergent features | Incoherent blends |
| Invert | Negate an assumption or goal | Many inversions are absurd |
| Relax | Drop a constraint, solve, then repair | Repair may be impossible |
| Constrain | Add an arbitrary constraint to force new paths | Arbitrary constraint may exclude the answer |
| Abstract | Climb to a general form, solve there, descend | Descent may fail |
| Random seed | Inject a random stimulus and force a link | Mostly noise; cheap to try |
| Ask an outsider | Prompt from another field or a fresh context (v2 DT2-02) | Missing domain constraints |

**Constraints as generators.** A blank page has no gradient. An added constraint, even an arbitrary one, removes the obvious answers and forces the generator into regions it would not visit. The agent MAY add such constraints during divergence, and removes them before convergence unless they turned out to help (DC3-036).

## III.4 Diverge, then converge

Creative work alternates two modes that must not run at once: divergence (produce many, judge little) and convergence (judge hard, keep few). Judging during divergence kills unusual candidates before they are developed; diverging during convergence keeps reopening settled choices.

```mermaid
stateDiagram-v2
  [*] --> Frame
  Frame --> Diverge: card sealed
  Diverge --> Incubate: fluency target met
  Incubate --> Diverge: fresh context
  Diverge --> Converge: diversity and count targets met
  Converge --> Develop: shortlist chosen
  Develop --> Converge: developed candidates rescored
  Converge --> Diverge: shortlist fails all tests
  Converge --> [*]: winner passes held-out check
```

Divergence is measured with three counts from creativity research, adapted:

```latex
\mathrm{fluency} = n, \qquad \mathrm{flexibility} = \left|\{\, \mathrm{cat}(x_i) \,\}\right|, \qquad \mathrm{originality} = \frac{1}{n}\sum_{i=1}^{n}\big(1 - f(\mathrm{cat}(x_i))\big)
```

where f(cat) is the share of a baseline sample falling in that category. A divergence phase that is fluent but not flexible has produced many versions of one idea (BS3-11).

**Incubation for an agent** is a context reset: the agent closes the current trajectory, writes a short state note, and opens a fresh context with the problem card and the note but not the trajectory (v2 DT2-02 runs the same mechanism to break self-confirmation). It is scheduled, not waited for.

## III.5 How much novelty is worth

Novelty pays when the selector can recognise value; otherwise it only adds variance. Take candidates with true value v \~ N(μ, σ\_v²) and evaluator noise e \~ N(0, σ\_e²), and select the best of n by observed score. The expected true value of the winner is:

```latex
\mathbb{E}[v_{\mathrm{win}}] \approx \mu + \frac{\sigma_v^{2}}{\sqrt{\sigma_v^{2} + \sigma_e^{2}}}\,\sqrt{2\ln n}
```

Two consequences decide strategy. A more varied generator (larger σ\_v) raises the winner’s value, so diverse, bold generation is worth more than careful average generation, as long as the evaluator works. But when σ\_e is large relative to σ\_v, the gain shrinks toward zero and the winner is mostly the luckiest noise (Part IX). **Invest in the evaluator before investing in a bolder generator** when σ\_e exceeds σ\_v (DC3-033).

There is also a novelty-value frontier: a candidate dominates another when it is at least as novel and at least as valuable. The agent reports the frontier, not one blended score, when the requester has not declared how to trade them (DC3-034).

## III.6 Taste belongs to the requester

On open goals the rubric is someone’s taste. The agent’s own aesthetic is a baseline generator, not the judge. When the requester has not given criteria, the agent elicits them with a small set of contrasting examples (pick A or B, and why) before the large search, because criteria inferred after seeing candidates are shaped by those candidates (DC3-037).

## III.7 Critical equations

**E1 Divergence yield.** If each candidate is independently valuable with probability p\_v and novel with probability p\_n, and the two are negatively correlated with correlation r < 0 (bolder ideas fail more), the expected count of creative candidates in n is roughly n(p\_v p\_n + r √(p\_v(1-p\_v)p\_n(1-p\_n))). Negative r is why most novel ideas are worthless and why n must be large.

**E2 Expected best of n under heavy-tailed value.** When value is heavy-tailed (Pareto with index α\_p > 1), the best of n grows as n to the power 1/α\_p, far faster than the √(2 ln n) of III.5. Fields where one idea is worth thousands of ordinary ones reward large divergence.

```latex
\mathbb{E}[\max_{i \le n} v_i] \propto n^{1/\alpha_p} \quad (\text{Pareto}), \qquad \mathbb{E}[\max_{i \le n} v_i] \approx \mu + \sigma\sqrt{2\ln n} \quad (\text{Gaussian})
```

## III.8 Rules

| ID | Rule | Level | Mode | Check |
| --- | --- | --- | --- | --- |
| DC3-027 | A creative node declares its reference set R and baseline generator B on the card before generation | 2 | MUST | R |
| DC3-028 | A candidate is called creative only when it passes both the novelty threshold and the value threshold; novelty alone is never a reason to select | 2 | MUST | A |
| DC3-029 | A creative root budgets at least `dc3.transform_fraction` of its generation effort for transformational moves (III.2) | 3 | MUST | R |
| DC3-030 | Every candidate’s lineage names its operator from III.3 or a declared project operator | 3 | MUST | R |
| DC3-031 | Divergence and convergence are separate phases; no candidate is discarded for quality during divergence except for safety, legality or hard constraints | 3 | MUST | R |
| DC3-032 | Divergence ends only when fluency, flexibility and originality targets on the card are met, or the divergence budget is spent and the shortfall is recorded | 4 | MUST | R |
| DC3-033 | When estimated σ\_e exceeds σ\_v, effort moves to the evaluator before generation is made bolder | 3 | MUST | R |
| DC3-034 | Without a declared trade between novelty and value, the agent reports the novelty-value frontier and does not pick by a blended score of its own | 3 | MUST | R |
| DC3-035 | Incubation is a scheduled fresh-context restart with a state note; the note never carries the previous trajectory’s ranking of candidates | 4 | MUST | R |
| DC3-036 | Constraints added to provoke divergence are labelled as provocations and removed before convergence unless the record shows they improved candidates | 4 | MUST | R |
| DC3-037 | On an open goal without criteria, the agent elicits the requester’s criteria from contrasting examples before the main search | 2 | MUST | R |
| DC3-038 | The agent’s own aesthetic is never the judge of an open goal; where it informs a score, it is labelled as the agent’s preference | 2 | MUST | A |
| DC3-039 | A transferred idea (analogy) records the structural mapping, not only the source; a mapping with no shared relations is rejected (VII.4) | 3 | MUST | V |
| DC3-040 | A creative result states its kind (combinational, exploratory, transformational) and the operator that produced it | 4 | MUST | R |
| DC3-041 | Novelty claims name the reference set they were measured against; “new” without a reference set is not reported (DC3-INV-12) | 2 | MUST | A |
| DC3-042 | The agent MAY use random stimuli and arbitrary constraints during divergence, logged as such | 5 | MAY | R |
