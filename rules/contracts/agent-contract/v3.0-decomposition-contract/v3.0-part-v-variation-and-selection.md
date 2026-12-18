# DC3 Contract · Part V · Variation and selection

Contract version 3.0.0 · 2026-12-17

**An agent that runs variation and selection runs a small evolution, and it inherits evolution’s laws: selection only helps when children resemble parents, too much variation destroys what selection built, strong selection collapses diversity before the best region is found, and small real gains are lost to noise unless they are protected.** This part states those laws as equations and turns each into a control the agent must set. It assumes Part IV’s feasibility test has passed. v2 restarts (V.3) and hedging (V.4) handle heavy-tailed run time for one method; this part handles populations. Rules DC3-059 to DC3-076.

## V.1 Anatomy of a population search

| Element | Choice the agent makes | Default |
| --- | --- | --- |
| Population size n | How many candidates are alive at once | `dc3.population` |
| Variation operators | Mutate, recombine, transfer, model-propose (Part III) | At least two kinds |
| Variation size | Edits per child | `dc3.edits_per_child` |
| Selection scheme | Tournament, truncation, rank, lexicase, niche-based | Tournament of size `dc3.tournament_size` |
| Replacement | Generational, steady-state, elitist | Elitist steady-state |
| Diversity control | Sharing, islands, niches, novelty (V.5) | Islands plus a novelty term |
| Stop rule | Stall, budget, target (Part VI) | Declared before start (DC3-005) |

```mermaid
flowchart TD
  I["Initial population: diverse seeds of at least two kinds"] --> V["Variation: operators with lineage"]
  V --> E["Evaluation funnel, Part IX"]
  E --> D["Diversity measures: effective number, niche coverage"]
  D --> S["Selection with elitism and diversity control"]
  S --> H{"Health check"}
  H -- healthy --> V
  H -- converging too early --> X["Raise diversity: migrate, niche, novelty weight up"]
  X --> V
  H -- stalled --> R["Restart islands from archive, or switch regime, Part II.6"]
  R --> V
  H -- stop rule met --> F["Final selection, held-out check"]
```

## V.2 When selection helps: heritability

Selection improves the next generation only to the extent that children inherit their parents’ quality. The breeder’s equation states it: the response R equals the heritability h² times the selection differential S (the mean score of selected parents minus the population mean).

```latex
R = h^{2} S, \qquad h^{2} = \frac{\mathrm{Cov}(z_{\mathrm{parent}}, z_{\mathrm{child}})}{\mathrm{Var}(z_{\mathrm{parent}})}
```

For an agent, h² measures **operator locality**: how much a child’s score resembles its parent’s. A model asked to “rewrite this program to be better” may produce children unrelated to the parent (h² near zero); then selecting parents buys nothing, and the population search is random sampling with extra cost. The agent measures h² from a sample of parent-child pairs before relying on selection (DC3-061).

The Price equation splits the change in mean score into what selection does and what variation does:

```latex
\Delta \bar z = \underbrace{\frac{\mathrm{Cov}(w_i, z_i)}{\bar w}}_{\text{selection}} + \underbrace{\frac{\mathbb{E}\big[w_i\,\Delta z_i\big]}{\bar w}}_{\text{transmission}}
```

A negative transmission term means the operators systematically damage what they touch; the agent sees it as children scoring below their parents on average, and fixes the operator rather than raising selection pressure (DC3-062).

## V.3 Too much variation: the error threshold

A good candidate survives into the next generation only if its children keep its quality. If each of e edits breaks a working candidate with probability d, and a good candidate has selective advantage σ (it produces σ times as many surviving children as average), the good type persists only when:

```latex
\sigma\,(1-d)^{e} > 1 \quad\Longleftrightarrow\quad e < \frac{\ln \sigma}{-\ln(1-d)} \approx \frac{\ln \sigma}{d}
```

This is Eigen’s error threshold in agent terms. Past it, the population cannot hold what it has found and dissolves into noise. Large edits are for exploration phases with archive protection; refinement phases keep e small (DC3-063).

## V.4 Too much selection: takeover and premature convergence

Strong selection makes the best current candidate’s descendants fill the population quickly. Under tournament selection of size s in a population of n, the takeover time is about:

```latex
t^{*} \approx \frac{\ln n}{\ln s}
```

With n = 100 and s = 7, the population is one family in under three generations. If the best region has not been found by then, it will not be. The agent tracks the effective number of distinct families or niches,

```latex
N_{\mathrm{eff}} = \exp\Big(-\sum_{j} p_j \ln p_j\Big)
```

where p\_j is the share of the population in family or niche j, and keeps it above `dc3.diversity_floor` times n during exploration (DC3-INV-08).

**Small gains are lost to noise.** With evaluation noise, a child that is truly better by a small margin is not always selected. Population genetics gives the chance that a variant with relative advantage s spreads through a population of n rather than being lost:

```latex
P_{\mathrm{fix}} = \frac{1 - e^{-2s}}{1 - e^{-2ns}} \ \approx\ 2s \quad (ns \gg 1)
```

A 1 percent real improvement survives only about 2 percent of the time without protection. Elitism with re-evaluation of the incumbent and the challenger on the same fresh instances is the protection (DC3-066).

## V.5 Keeping the population diverse

| Method | Mechanism | Cost |
| --- | --- | --- |
| Islands | Separate sub-populations; migrate m candidates every g generations | Slower mixing; cheap |
| Fitness sharing | Divide each score by the crowding of its neighbourhood | Needs a distance |
| Crowding | A child replaces its most similar parent only | Needs a distance |
| Niches by descriptor | Keep the best per cell of a behaviour grid (MAP-Elites) | Needs descriptors |
| Novelty term | Add weight on distance from the archive (Part VIII) | Can reward pointless difference |
| Lexicase | Select on random orderings of test cases, one at a time | Needs many tests |

Fitness sharing in its standard form, with sharing radius σ\_sh:

```latex
f'(x) = \frac{f(x)}{\sum_{y} \mathrm{sh}\big(d(x,y)\big)}, \qquad \mathrm{sh}(d) = \max\Big(0,\ 1 - \frac{d}{\sigma_{\mathrm{sh}}}\Big)
```

## V.6 Quality and diversity together

When the goal is a range of good solutions (designs for different conditions, ideas for different audiences), the agent keeps the best candidate in each cell of a behaviour grid and scores the whole archive:

```latex
\mathrm{QD} = \sum_{c \in \mathrm{cells}} \max_{x \in c} f(x), \qquad \mathrm{coverage} = \frac{|\{c : c \ne \varnothing\}|}{|\mathrm{cells}|}
```

The behaviour descriptors are chosen with the requester, because they define which differences matter.

## V.7 Moving targets and coevolution

When the evaluator is itself adapting (an adversarial tester generating harder cases, a model critic that learns), generator and evaluator can cycle: each beats the previous version of the other while neither improves in absolute terms. The agent keeps a fixed anchor set of tests and a hall of fame of past evaluators, and measures progress against both, never only against the current opponent (DC3-071).

```mermaid
stateDiagram-v2
  [*] --> Exploring
  Exploring --> Converging: N_eff falls below floor
  Converging --> Exploring: diversity restored
  Exploring --> Stalled: no gain for stall_generations
  Converging --> Stalled: no gain for stall_generations
  Stalled --> Exploring: restart islands from archive
  Stalled --> Switched: regime switch, Part II.6
  Exploring --> Done: stop rule
  Converging --> Done: stop rule
  Switched --> [*]
  Done --> [*]
```

## V.8 Rules

| ID | Rule | Level | Mode | Check |
| --- | --- | --- | --- | --- |
| DC3-059 | A population search declares every element of V.1 before the first generation | 3 | MUST | R |
| DC3-060 | The initial population contains seeds of at least two approach kinds (II.5) | 3 | MUST | R |
| DC3-061 | Heritability h² is estimated from at least `dc3.h2_sample` parent-child pairs before selection pressure is raised; with h² below `dc3.min_h2` the search runs as sampling and is reported as such | 3 | MUST | V |
| DC3-062 | When the transmission term of the Price equation is negative for `dc3.stall_generations`, the operator is changed before selection is strengthened | 3 | MUST | R |
| DC3-063 | Edits per child stay below the error threshold of V.3 in refinement phases; larger edits run only with archive protection of the current best | 3 | MUST | R |
| DC3-064 | Takeover time is computed for the chosen selection scheme and recorded beside the expected generations to the goal | 4 | MUST | R |
| DC3-065 | N\_eff is measured every generation and kept above the diversity floor during exploration (DC3-INV-08) | 2 | MUST | V |
| DC3-066 | An incumbent is replaced only after it and the challenger are re-evaluated on the same fresh instances; one noisy win never replaces it | 2 | MUST | V |
| DC3-067 | Every population search uses at least one diversity method from V.5 and names it | 3 | MUST | R |
| DC3-068 | Distances used for diversity are recorded with what they measure (text, behaviour, outcome); diversity in text alone is never reported as diversity of ideas | 3 | MUST | A |
| DC3-069 | A goal asking for a range of solutions uses quality-diversity with descriptors agreed with the requester | 3 | MUST | R |
| DC3-070 | Population health (V.7 states) is reported each review; a stalled population is restarted from the archive or the regime is switched | 4 | MUST | R |
| DC3-071 | Under coevolution, progress is measured on a fixed anchor test set and a hall of fame, never only against the current opponent | 2 | MUST | V |
| DC3-072 | Migration between islands is logged with source, destination and the migrants’ lineage | 4 | MUST | R |
| DC3-073 | The archive keeps every evaluated candidate; selection never deletes from it (DC3-INV-09) | 2 | MUST | V |
| DC3-074 | Model-proposed children carry the prompt, model version and parent ids so the operator can be audited | 3 | MUST | R |
| DC3-075 | A population search reports generations run, evaluations, best score per generation and N\_eff per generation | 3 | MUST | A |
| DC3-076 | The agent MAY use lexicase or multi-objective selection when tests are many and heterogeneous, and records why | 5 | MAY | R |
