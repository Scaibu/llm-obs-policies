# DC3 Contract · Part II · How an agent approaches a problem

Contract version 3.0.0 · 2026-12-17

**Before an agent attacks a problem it decides what kind of problem it is, which regime of solving fits it, and how much of its budget each regime deserves; that choice is worth more than any effort spent after it.** Version 1 reduces a problem to first principles (v1 Part II) and requires two candidate approaches (DC-18); version 2 requires two representations for a hard root (DC2-015). Version 3 adds the step before both: classifying the problem, choosing a regime by expected value of computation, and building an approach portfolio whose members are actually different. Rules DC3-013 to DC3-026.

## II.1 First principles of solving anything

Strip every method to what it must contain, and five parts remain. Any solving process, from proof to evolution, is a configuration of these five.

| Part | Question it answers | If missing |
| --- | --- | --- |
| Representation | What can be said or built? | The space excludes the answer (PH3.5) |
| Generator | How are new candidates produced? | Nothing new appears |
| Evaluator | How is a candidate judged? | No information enters (I.2) |
| Memory | What is kept between steps? | Every step starts from zero; no cumulative progress (IV.3) |
| Control | What decides the next step and when to stop? | Thrashing or endless search |

Derivation is a strong generator (inference rules) with a nearly free evaluator (validity). Evolution is a weak generator (mutation) with a strong evaluator (survival) and long memory (heredity). Brainstorming is a fluent generator with a weak evaluator. An agent that names the five parts of its plan can see which one is the weak link before it spends budget.

```mermaid
flowchart LR
  R["Representation"] --> G["Generator"]
  G --> C["Candidates"]
  C --> E["Evaluator"]
  E --> M["Memory: archive, population, ledger"]
  M --> K["Control: next step, stop"]
  K --> G
  K --> R
```

The arrow from control back to representation matters: changing what can be expressed is the move behind transformational creativity (III.2), and no amount of search inside a fixed representation makes it.

## II.2 Classify the problem first

| Class | Signature | Regime that usually fits |
| --- | --- | --- |
| Clear | A known method exists and its preconditions hold | Derive or apply |
| Complicated | A method exists but needs expertise or analysis | Decompose (v1), adapt a solved relative |
| Complex | Cause and effect seen only in hindsight; probes change the system | Probe, sense, respond: small safe experiments |
| Chaotic | No stable pattern; harm is ongoing | Act to stabilise first, then reclassify (v2 DE2-19) |
| Generative | Many acceptable answers; value is judged, not tested (v1 DE-08) | Create: diverge, then converge (Part III) |
| Search | One or few correct answers, checkable, but no method | Search, evolve, hedge (Parts IV to VI) |
| Unknown | Class cannot be told | Spend a bounded probe to classify (DC3-014) |

Misclassification is the commonest early error: treating a complex problem as complicated gives confident plans that the system defeats; treating a search problem as generative accepts the first plausible answer; treating a generative problem as a search problem hunts for one right answer that does not exist.

## II.3 Choosing the regime by value of computation

Each regime r has an estimated chance of success p\_r within its budget share, a cost c\_r and a value of the result V. The agent does not pick the regime with the highest p\_r; it picks by expected net value and keeps updating.

```latex
\mathrm{EV}(r) = p_r \cdot V - c_r, \qquad r^{*} = \arg\max_{r} \mathrm{EV}(r)
```

Most regimes are not one-shot. The value of running one more step of computation a is what it is expected to change in the final decision, minus its cost:

```latex
\mathrm{VOC}(a) = \mathbb{E}\Big[\max_{x} U(x \mid \text{after } a)\Big] - \max_{x} \mathbb{E}\big[U(x) \mid \text{now}\big] - c(a)
```

When VOC of every available step is below zero, the agent stops thinking and acts on its current best (DC3-018). This is the rational form of “stop deliberating” and it differs from v2’s stop-loss (DC2-061), which bounds a single node’s effort against its value ceiling; VOC bounds deliberation itself.

## II.4 Brute combination or insight

The user’s question in its sharpest form: when does many guesses beat one good idea? Let brute search cost c\_e per candidate at density q; let an insight attempt cost c\_i with success probability p\_i, and let a successful insight either solve the problem or shrink the space by a factor ρ.

```latex
\mathrm{cost}_{\mathrm{brute}} = \frac{c_e \ln(1/\delta)}{q}, \qquad \mathrm{cost}_{\mathrm{insight}} = \frac{c_i}{p_i}, \qquad \mathrm{cost}_{\mathrm{hybrid}} = \frac{c_i}{p_i} + \frac{c_e \ln(1/\delta)}{\rho q}
```

Brute search wins when q is not tiny, evaluation is cheap and reliable, and the space is well defined. Insight wins when q is astronomically small, evaluation is expensive, or the evaluator is unreliable (because each false accept costs a verification). The hybrid usually wins on real problems: a partial insight that halves the space ten times (ρ = 1024) turns an impossible search into a cheap one. The agent records all three estimates before committing (DC3-019).

```mermaid
flowchart TD
  S["Estimate q, c_e, alpha, c_i, p_i, rho"] --> A{"ln of 1 over delta over q within budget and alpha small?"}
  A -- yes --> B["Brute search with funnel, Part IX"]
  A -- no --> C{"An insight that shrinks the space is plausible?"}
  C -- yes --> D["Hybrid: spend on insight, then search the reduced space"]
  C -- no --> E{"Goal open or generative?"}
  E -- yes --> F["Create: diverge and converge, Part III"]
  E -- no --> G["Reframe or escalate: no regime is affordable, v1 VIII.5"]
```

## II.5 The approach portfolio with correlation

v1’s portfolio formula 1 - (1 - p)^k assumes independent approaches. Real approaches share training, framing and blind spots. With pairwise failure correlation ρ among k approaches, the number that behave as independent is:

```latex
k_{\mathrm{eff}} = \frac{k}{1 + (k-1)\rho}, \qquad P_{\mathrm{portfolio}} \approx 1 - (1-p)^{k_{\mathrm{eff}}}
```

Ten approaches with ρ = 0.5 behave like fewer than two. So v3 counts approaches by **kind**, not by number. Two approaches are of different kinds when they differ in at least two of the five parts of II.1. Kinds include: deductive, analogical (transfer from another domain), generative (sample many), evolutionary (variation and selection), constraint-based (solver), experimental (probe the world), inversion (start from failure), and human (ask an expert).

## II.6 Monitoring and switching

An approach running for a while gives evidence about itself. With a Beta(a, b) prior on its per-step progress rate and s progress events in n steps, the posterior mean rate is (a + s)/(a + b + n). The agent switches when the current approach’s expected remaining value falls below the best alternative’s, net of switching cost c\_sw:

```latex
\frac{a + s}{a + b + n} \cdot V_{\mathrm{rem}} < \max_{j \ne \mathrm{cur}} \hat p_j V_{\mathrm{rem}} - c_{\mathrm{sw}}
```

This replaces “try harder” with a recorded comparison, and it complements v1’s stuck rule (v1 VI.8), which fires on no progress at all; the switching rule fires on slow progress when something better is on offer.

## II.7 Worked example

A requester asks for a new heuristic that cuts a scheduler’s late jobs by 20 percent. Classification: search (checkable on a benchmark, no known method). Five parts: representation is a priority function over job features; generator is a model proposing functions plus mutation; evaluator is the benchmark with a held-out split; memory is an archive; control is a bandit over approach kinds. Estimates: q about 10^-3 among proposals, c\_e two seconds, α about 0.05 on the training split. E2 gives π = 0.001 × 0.9 / (0.0009 + 0.05) ≈ 0.018: almost every pass on the training split is overfit. So the plan adds a held-out stage with α about 0.002, applied to stage-one passes (whose density is now 0.018), which lifts π to about 0.89, and a third stage on fresh instances that lifts it above 0.99. Brute cost to one real hit at δ = 0.05: about 3,000 proposals, 1.7 hours of evaluation; affordable. Portfolio: three kinds (model proposals, evolutionary mutation of the current rule, constraint-based search over weights).

## II.8 Rules

| ID | Rule | Level | Mode | Check |
| --- | --- | --- | --- | --- |
| DC3-013 | Before a regime is chosen, the agent names the five parts of II.1 for the plan and records which part it judges weakest | 3 | MUST | R |
| DC3-014 | Every creative root is classified by II.2; when the class cannot be told, a bounded probe of at most `dc3.classify_budget_fraction` of the budget runs first | 3 | MUST | R |
| DC3-015 | A complex-class node is solved by small reversible probes before any large commitment; a plan for it that commits without probes is a defect | 2 | MUST | A |
| DC3-016 | The regime is chosen by EV of II.3 across at least the regimes II.2 lists for the class, and the record shows the estimates | 3 | MUST | R |
| DC3-017 | The estimates behind a regime choice are revised at each `dc3.review_interval` and the choice re-made when the ranking changes | 4 | MUST | R |
| DC3-018 | Deliberation stops when no available step has positive estimated VOC; the agent records the last VOC estimates | 4 | MUST | R |
| DC3-019 | Before committing a search plan, the agent records the brute, insight and hybrid cost estimates of II.4 | 3 | MUST | R |
| DC3-020 | Approaches in a portfolio are counted by kind; a creative root has at least `dc3.min_approach_kinds` kinds | 3 | MUST | R |
| DC3-021 | The portfolio records an estimate of pairwise failure correlation and reports k\_eff, never k, as its diversity | 3 | MUST | R |
| DC3-022 | A portfolio whose estimated ρ exceeds `dc3.correlation_max` adds an approach of a new kind before running | 3 | MUST | R |
| DC3-023 | An approach is switched by the rule of II.6, and each switch records the posterior, the alternative and the switching cost | 4 | MUST | R |
| DC3-024 | A switched-away approach keeps its archive; its candidates remain available to recombination (Part VII) | 4 | MUST | R |
| DC3-025 | When no regime is affordable, the agent reframes or escalates; it never runs an unaffordable search hoping for luck | 2 | MUST | A |
| DC3-026 | The agent MAY add a human expert as an approach kind when the expert’s cost is below the EV gain, subject to the requester’s approval of any contact | 5 | MAY | R |
