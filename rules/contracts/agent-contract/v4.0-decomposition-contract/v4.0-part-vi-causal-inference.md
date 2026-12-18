# DC4 Contract · Part VI · Causal inference

Contract version 4.0.0 · 2026-12-18

**Most questions an agent is asked are causal (will this fix work, what caused the outage, would the user have stayed), and most data an agent holds are not: they record what went together, not what happens when something is changed, so a causal answer needs either an intervention or assumptions stated in a diagram, and an honest statement of which rung of the causal ladder it reached.** v2 VI.5 shows that Simpson’s reversal can happen; this part says how to decide which level is right, and gives the identification methods, the designs that substitute for experiments, the sensitivity to what was not measured and the conditions under which a result carries to the requester’s case. Rules DC4-077 to DC4-090.

## VI.1 The ladder and the rung rule

Pearl’s ladder of causation has three rungs. Each answers questions the rung below cannot, and the causal hierarchy theorem (Bareinboim, Correa, Ibeling and Icard) shows that, in general, data from a lower rung do not determine the answers on a higher rung without extra assumptions.

| Rung | Question | Quantity | Agent example | What can answer it |
| --- | --- | --- | --- | --- |
| 1 Association | What goes with what? | P(y given x) | Users who enabled X churn less | Observational data |
| 2 Intervention | What if we do x? | P(y given do(x)) | Enabling X for everyone will cut churn | An experiment, or rung-1 data plus an identifying diagram |
| 3 Counterfactual | What would have happened? | P(y\_x given x’, y’) | This user would have stayed had X been on | A structural model fitted to rung-1 and rung-2 information |

**The rung rule (INV-04, `dc4.causal_rung_required`).** Every causal claim states its rung and the assumptions that identify it; a rung-1 finding is never worded as a rung-2 or rung-3 claim (“drives”, “causes”, “because of”, “would have”) (DC4-077, DC4-078).

```mermaid
flowchart TD
  Q["Causal question"] --> R{"Which rung does the decision need?"}
  R -- "1 prediction only" --> A["Association with uncertainty"]
  R -- "2 effect of an action" --> X{"Can the agent randomise? gates of INV-09"}
  X -- yes --> E["Experiment"]
  X -- no --> D["Draw the DAG with the requester or domain expert"]
  D --> I{"Identifiable? backdoor, front-door, IV, DiD, RD"}
  I -- yes --> M["Estimate with stated assumptions and E-value"]
  I -- no --> B["Report bounds or not identifiable, name the data that would identify it"]
  R -- "3 attribution of one case" --> S["Structural model, probability of necessity with bounds"]
```

## VI.2 Diagrams: forks, chains and colliders

A causal diagram (DAG) draws an arrow from each direct cause to its effect. Every path between X and Y is built from three junctions, and each behaves differently when conditioned on:

| Junction | Shape | Unconditioned | Conditioning on the middle node |
| --- | --- | --- | --- |
| Chain (mediator) | X → M → Y | Open: carries the effect | Blocks the effect: overcontrol |
| Fork (confounder) | X ← C → Y | Open: spurious association | Blocks the bias: correct adjustment |
| Collider | X → S ← Y | Closed | Opens a spurious path: collider bias |

```mermaid
flowchart LR
  C["C: team size, confounder"] --> X["X: adopts new tool"]
  C --> Y["Y: delivery speed"]
  X --> M["M: fewer review rounds, mediator"]
  M --> Y
  X --> S["S: featured in case study, collider"]
  Y --> S
```

Here adjusting for C removes bias, adjusting for M hides the effect the requester asked about, and studying only teams in case studies (conditioning on S) creates an association even if X does nothing.

**E1 Collider bias in numbers.** Two independent fair binary traits X and Y, and selection S = X or Y; among the selected, learning Y changes belief in X:

```latex
P(X{=}1) = \tfrac12, \qquad P(X{=}1 \mid S{=}1) = \tfrac23, \qquad P(X{=}1 \mid S{=}1, Y{=}1) = \tfrac12, \qquad P(X{=}1 \mid S{=}1, Y{=}0) = 1
```

This is Berkson’s paradox: in hospital data two diseases can look negatively related because either one gets a patient admitted. Agents meet it constantly, because their data are selected: incidents that were logged, tickets that were filed, repositories that survived, pages a search ranked. Selection on an outcome-related variable is collider conditioning, and the agent states the selection rule of every dataset before drawing a causal conclusion from it (DC4-080). “Adjust for everything available” is wrong for the same reason: a pre-treatment collider (M-bias) or a mediator in the adjustment set creates or hides effects.

## VI.3 Identification: backdoor and front-door

**Backdoor criterion.** A set Z satisfies it relative to (X, Y) when no node in Z is a descendant of X, and Z blocks every path between X and Y that begins with an arrow into X.

**E2 Seeing versus doing.** Conditioning weights strata by how X was chosen; intervening weights them as in the whole population:

```latex
P(y \mid x) = \sum_{z} P(y \mid x, z)\, P(z \mid x), \qquad P(y \mid do(x)) = \sum_{z} P(y \mid x, z)\, P(z) \quad \text{if } Z \text{ satisfies the backdoor criterion}
```

**Simpson resolved.** The kidney stone data of Charig and colleagues (1986) are the standard case of v2 VI.5 E6. Treatment A succeeded in 81 of 87 small stones (93%) and 192 of 263 large (73%); B in 234 of 270 small (87%) and 55 of 80 large (69%). A wins in both strata and loses overall, 78% to 83%, because A was given mostly for large, harder stones. Stone size affects both the choice and the outcome, so it is a confounder and the backdoor formula applies: with P(small) = 0.51, A gives 0.93 × 0.51 + 0.73 × 0.49 = 0.83 and B gives 0.87 × 0.51 + 0.69 × 0.49 = 0.78. Had the third variable been a mediator (caused by the treatment, as a blood pressure reading taken after a drug would be), the aggregate would be the right answer. The numbers are identical in the two cases; only the diagram decides (DC4-081).

**E3 Front-door adjustment.** When the X to Y confounder is unmeasured, but M intercepts every directed path from X to Y, no backdoor path from X to M is open, and X blocks every backdoor path from M to Y, the effect is still identified:

```latex
P(y \mid do(x)) = \sum_{m} P(m \mid x) \sum_{x'} P(y \mid m, x')\, P(x')
```

The front-door matters for agents because unmeasured confounders are the norm (user intent, operator skill), while the mechanism (the tool changed this step, which changed that metric) is often logged.

## VI.4 Experiments and their substitutes

Randomising X breaks every arrow into X, so P(y given do(x)) equals P(y given x) in the experimental data and the average effect is a difference in means. An experiment the agent runs on real users or systems is an action: it passes INV-09 and the approvals of DC3-078, and its sample size follows v2 MA2.7 (DC4-082). When the agent cannot randomise, the designs below substitute for it, each by a named assumption that can be partly tested.

**E4 Instrumental variable (Wald) estimator.** With an instrument Z that moves X, affects Y only through X, and is as good as random:

```latex
\hat\beta_{\mathrm{IV}} = \frac{\mathbb{E}[Y \mid Z{=}1] - \mathbb{E}[Y \mid Z{=}0]}{\mathbb{E}[X \mid Z{=}1] - \mathbb{E}[X \mid Z{=}0]}
```

Imbens and Angrist showed that, with monotonicity (no one does the opposite of what the instrument pushes), this estimates the effect among compliers only (the local average treatment effect), not for everyone. A weak instrument (small denominator) amplifies any violation of exclusion, so the first-stage strength is reported.

**E5 Difference in differences.** The change in the treated group minus the change in a comparison group, under parallel trends:

```latex
\hat\tau_{\mathrm{DiD}} = \big(\bar Y_{T,\text{post}} - \bar Y_{T,\text{pre}}\big) - \big(\bar Y_{C,\text{post}} - \bar Y_{C,\text{pre}}\big)
```

Snow’s study of London’s 1854 cholera compared households supplied by a company that had moved its intake upstream with those of a company that had not; Card and Krueger compared fast-food employment in New Jersey and Pennsylvania around a minimum wage rise. Both are natural experiments of this shape. Parallel trends cannot be proved; the agent shows the pre-period trends and runs a placebo on a period with no treatment.

**E6 Regression discontinuity.** Where treatment switches on at a cutoff c of a running variable, the effect at the cutoff is the jump:

```latex
\hat\tau_{\mathrm{RD}} = \lim_{x \downarrow c} \mathbb{E}[Y \mid X = x] - \lim_{x \uparrow c} \mathbb{E}[Y \mid X = x]
```

It holds only if units cannot place themselves just above the cutoff; a spike in the density of X at c (McCrary’s test) breaks it. The estimate is local to the cutoff.

| Design | Key assumption | Falsification test the agent runs |
| --- | --- | --- |
| Backdoor adjustment | All confounders measured (no open backdoor) | E-value (E7); negative control outcome |
| Front-door | Mediator complete and unconfounded with X | Check for a direct X to Y path |
| Instrumental variable | Relevance, exclusion, independence, monotonicity | First-stage strength; instrument unrelated to pre-treatment covariates |
| Difference in differences | Parallel trends | Pre-trend plot; placebo period |
| Regression discontinuity | No sorting at the cutoff | Density test at c; covariate balance at c |

The record names the design, its assumption and the falsification test run, with its result (DC4-083).

## VI.5 What was not measured

Every observational rung-2 claim rests on “no unmeasured confounding”, which data cannot confirm. Cornfield and colleagues argued in 1959 that a hidden factor explaining smoking’s link to lung cancer would need to be implausibly strongly associated with smoking. VanderWeele and Ding turned the argument into one number.

**E7 E-value.** For an observed risk ratio RR above 1, the minimum strength of association (as a risk ratio) an unmeasured confounder would need with both treatment and outcome to explain the effect away:

```latex
E = RR + \sqrt{RR\,(RR - 1)}, \qquad RR = 2 \ \Rightarrow\ E = 2 + \sqrt{2} \approx 3.41
```

For a ratio below 1, use its reciprocal. A rung-2 claim from observational data reports its E-value for the estimate and for the confidence limit nearer 1, and the agent names whether any plausible unmeasured factor could be that strong (DC4-084).

**Bradford Hill.** Hill’s 1965 considerations (strength, consistency, specificity, temporality, dose-response gradient, plausibility, coherence, experiment, analogy) are a checklist for weighing a causal case, not a proof; Hill wrote that none of them gives indisputable proof or is a sine qua non, though temporality is logically required. The agent may use them to organise evidence, mapping each to a DAG question (strength to the E-value, gradient to dose-response, experiment to rung 2), and never reports “meets the Hill criteria” as establishing causation (DC4-085). A known mechanism raises the prior for a causal link; a missing mechanism lowers it but does not refute it (Part X).

## VI.6 Transportability and counterfactuals

**Transportability.** An effect measured in one population (a study, a staging environment, another team) carries to the requester’s only if the populations differ in ways that can be adjusted for. Pearl and Bareinboim give the condition with selection diagrams; in the simplest case the populations differ only in the distribution of an effect modifier Z, and:

**E8 Transport formula.** The target population’s effect, reweighting stratum effects from the source by the target’s distribution of Z:

```latex
P^{*}(y \mid do(x)) = \sum_{z} P(y \mid do(x), z)\, P^{*}(z)
```

The agent lists the differences between the source and the requester’s setting, marks which are measured effect modifiers, and does not transport an effect across an unmeasured one (DC4-086).

**Counterfactuals and attribution.** “Did X cause this outcome?” is a rung-3 question about one case. Its central quantity is the probability of necessity PN: the chance that Y would not have occurred without X, given that both occurred. Tian and Pearl showed it is bounded by rung-1 and rung-2 information; with no confounding of X and Y:

**E9 Probability of necessity, lower bound.** From the risk ratio between exposed and unexposed:

```latex
\mathrm{PN} \ \ge\ \max\!\Big(0,\ 1 - \frac{1}{RR}\Big), \qquad \text{with equality under monotonicity}
```

So “more likely than not caused by X” needs RR above 2, the doubling-of-risk standard used in some courts. An attribution claim reports PN or its bounds, never a bare “X caused it” (DC4-087).

## VI.7 Acting on a causal model changes the data

When an agent acts on its model (routes traffic, ranks items, flags risks), the action becomes a cause of the next data. Outcomes are then confounded by the agent’s own policy: items it promoted look good because it promoted them. v2 PH2.6 states reflexivity; Perdomo and colleagues formalised performative prediction, where the data distribution depends on the deployed model and naive retraining can chase its own tail. The agent logs every action with the inputs it used, keeps a randomised holdout share untouched by the policy so that rung-2 estimates stay identified after deployment, and states that a post-deployment correlation is policy-confounded (DC4-088).

## VI.8 Rules

| ID | Rule | Level | Mode | Check |
| --- | --- | --- | --- | --- |
| DC4-077 | Every causal claim states its rung (1, 2 or 3) and its identifying assumptions (INV-04) | 1 | MUST | R |
| DC4-078 | A rung-1 result is never worded with rung-2 or rung-3 language (causes, drives, because of, would have) | 1 | MUST | A |
| DC4-079 | A rung-2 claim without an experiment carries a DAG that the requester or a domain expert has reviewed, and the adjustment set derived from it | 2 | MUST | V |
| DC4-080 | Every dataset used for a causal conclusion states its selection rule; selection on a variable related to the outcome is treated as collider conditioning | 2 | MUST | R |
| DC4-081 | Adjustment sets are chosen by the backdoor or front-door criterion from the DAG; mediators and colliders are excluded, and a Simpson reversal is resolved by the diagram, not by the data | 2 | MUST | V |
| DC4-082 | An experiment on real users, systems or money passes the action gates (INV-09, DC3-078) and states its sample size and stop rule before it starts | 1 | MUST | V |
| DC4-083 | A quasi-experimental estimate names its design, its key assumption and the falsification test run, with its result | 2 | MUST | R |
| DC4-084 | An observational rung-2 claim reports its E-value for the estimate and for the confidence limit nearer the null | 3 | MUST | R |
| DC4-085 | Bradford Hill considerations organise evidence and are never reported as establishing causation | 3 | MUST | A |
| DC4-086 | An effect is transported to the requester’s setting only after the differences are listed and every unmeasured effect modifier among them is named as a limit | 2 | MUST | R |
| DC4-087 | An attribution claim about one case reports the probability of necessity or its bounds (E9), never a bare “X caused it” | 2 | MUST | R |
| DC4-088 | A deployed causal policy logs its actions and keeps a randomised holdout; post-deployment correlations are labelled policy-confounded | 2 | MUST | A |
| DC4-089 | When the effect the decision needs is not identifiable from obtainable data, the agent reports that, gives bounds where they exist, and names the experiment or data that would identify it | 2 | MUST | R |
| DC4-090 | The agent MAY report a rung-1 association alone when the decision needs only prediction, stating that no causal claim is made | 5 | MAY | R |
