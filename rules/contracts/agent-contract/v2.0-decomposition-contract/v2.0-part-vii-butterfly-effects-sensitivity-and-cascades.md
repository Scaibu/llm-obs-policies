# DC2 Contract · Part VII · Butterfly effects, sensitivity and cascades

Dec 17, 2026 · @Chief

**A small error does not stay small when the plan multiplies it: through sensitive steps, along long chains, around feedback loops and across hubs, a rounding, a default or a tie-break can decide the root.** The agent measures how much each path amplifies, keeps every loop’s gain below one, places firebreaks where cascades would spread, and reports a result with the range its inputs allow. Rules DC2-083 to DC2-098. Part of the Decomposition Contract v2.0.

Version 1 contains errors by validation at seams (DC-38), taint sets (VIII E2), pipeline error products (XX E5), contraction for fixed points (V E7, MM), assumption cascades (DA-11) and contradiction quarantine (XII). Those catch errors that are wrong in kind. This Part is about errors that are small in size and grow.

## VII.1 Sensitivity and conditioning

A step is sensitive when a small relative change in its input makes a large relative change in its output. The condition number measures this: it is the factor by which the step multiplies relative error (E1). A step with condition number 10⁶ turns a one-in-a-million input error into a 100% output error, and every correct computation inherits that from the problem, not from the method. Conditioning belongs to the problem; stability belongs to the method. A stable method on an ill-conditioned problem still gives an unreliable answer, and the agent must say so instead of reporting digits it cannot trust.

## VII.2 Error propagation through the plan

Every edge of the plan graph carries a local sensitivity: how much the consumer’s output moves per unit change in the producer’s output. The sensitivity of the root to a leaf is the sum, over every path from the leaf to the root, of the product of the edge sensitivities along the path (E3). Long chains multiply; many paths add. A plan with many deep paths through gains above one is a plan where small leaf errors decide the root. Uncertainty propagates the same way: the covariance of outputs is the Jacobian times the covariance of inputs times its transpose (E2).

## VII.3 Feedback, iteration and chaos

Where the plan loops, through replanning that feeds on its own last plan, negotiation between children, agents reacting to each other’s outputs, retries that change the input, or a metric the agent both optimises and reads, errors can grow exponentially. The rate is the Lyapunov exponent λ (E4). With λ > 0 two runs that start almost the same separate until they are unrelated, and there is a horizon beyond which no prediction from the loop is meaningful, however good the model (E5). Each halving of the initial error buys only ln 2 / λ more time.

The agent treats any loop in its own process as a dynamic system: it estimates the loop’s gain, keeps it below one (VII.6), and does not report the loop’s long-run output as a prediction when the gain is above one.

## VII.4 Cascades

A failure in one node can make its neighbours fail. If each failure causes on average R further failures, the cascade is a branching process: with R below 1 the expected total size is 1/(1 − R) and the cascade dies out; at R = 1 and above it can spread through the whole graph (E6). R depends on the structure: nodes with many dependents (hubs) dominate it. On a graph with a broad spread of degrees, the threshold for a spreading cascade is low because the variance of the degree enters the denominator (E7). One overloaded hub can carry a cascade that a uniform graph would stop.

## VII.5 Thresholds, tipping points and hysteresis

Some systems respond smoothly until a threshold and then jump: a queue past full utilisation, a budget past zero, a cache past its size, a rate limit, a consensus past a majority. Near a threshold, a tiny input change has an unbounded effect. Worse, many thresholds have hysteresis: once crossed, moving the input back does not restore the state (E10). Crossing such a threshold is an irreversible step in the sense of III.2, even when every individual action is reversible.

## VII.6 Firebreaks

A firebreak is a point where the gain of an error is forced below one. The agent places them where cascades would spread and where paths amplify:

| Firebreak | What it cuts | Where |
| --- | --- | --- |
| Validation and clamping | Out-of-range values crossing a seam | Every seam into a hub; every input from outside |
| Circuit breaker | Repeated failures driving more calls | Calls to any shared or external resource |
| Bulkhead | One failure exhausting a shared pool | Separate budgets and resources per subtree |
| Rate limit | Feedback that speeds itself up | Replanning, retries, messages between agents |
| Damping | Overshoot in iterated adjustment | Step sizes in negotiation and replanning (E8) |
| Canonical form | Equal inputs that compare unequal | Normalise encodings, units, time zones, ordering before comparison |
| Re-anchoring to source | Drift in a chain of derived values | Recompute from the primary source every k steps instead of from the last derived value |

The small-gain condition (E8) gives the test: a loop is stable when the product of the gains around it is below one. A firebreak works by putting a factor well below one into every loop and every long path.

## VII.7 The small things

Butterfly effects in agent work usually start in a detail nobody decided: the default value of a missing field, the order of a list read from a set, the tie-break when two options score equal, the rounding of a currency, the time zone of a date, the encoding of a name, the random seed, the version of a dependency. Each is a decision made by accident. On a hard node each is declared, made deterministic, and tested for influence (DC2-090). A result that changes when only the seed changes is reported as seed-sensitive, with the range.

Numbers have their own butterflies. Subtracting two nearly equal quantities loses most of their digits (catastrophic cancellation), and summing many terms naively accumulates error in proportion to the count, while pairwise or compensated summation keeps it near constant (E9).

## VII.8 Sensitivity analysis protocol

For a hard result the agent runs, in order of cost:

1. **Local derivatives or finite differences** of the result with respect to each uncertain input.
2. **Screening (Morris).** Elementary effects over a small design, to separate inputs with no effect, linear effect, and non-linear or interacting effect (E11).
3. **Variance decomposition (Sobol)** for the inputs screening kept, to apportion the result’s variance (Part I, E3).
4. **Perturbation runs.** The whole node rerun `dc2.perturbation_runs` times with inputs jittered by `dc2.perturbation_scale` and the seed varied, reporting the spread of the result.
5. **Ensembles** where the process is iterated or chaotic: report the distribution, not one trajectory.

## VII.9 Horizon and replanning

A plan built on predictions has a shelf life set by the fastest-growing error in it. The agent replans at intervals shorter than the predictability horizon of its most sensitive prediction (E5), and treats any result that depends on a prediction past its horizon as an assumption under DC-13.

## VII.10 Diagrams and critical equations

**How a small error becomes a large one.**

```mermaid
flowchart LR
  S["Small cause: default, rounding, tie-break, seed, late fact"] --> A1["Sensitive step, condition number above 1"]
  A1 --> A2["Long chain: gains multiply"]
  A2 --> H["Hub: many dependents"]
  H --> L{"Loop gain above 1?"}
  L -- yes --> X["Exponential growth until saturation"]
  L -- no --> D["Decays"]
  H --> C{"Cascade R at or above 1?"}
  C -- yes --> W["Spreads across the graph"]
  C -- no --> F["Dies out, size about 1 over 1 minus R"]
  X --> T{"Threshold with hysteresis crossed?"}
  T -- yes --> IR["Irreversible change"]
```

**Where firebreaks go.**

```mermaid
flowchart TD
  IN["Outside input"] --> V1["Validate and clamp"]
  V1 --> N1["Node"]
  N1 --> V2["Validate and clamp at hub seam"]
  V2 --> HUB["Hub node, verified at V2"]
  HUB --> CB["Circuit breaker"]
  CB --> EXT["Shared or external resource"]
  HUB --> B1["Bulkhead: subtree A budget"]
  HUB --> B2["Bulkhead: subtree B budget"]
  RP["Replanning loop"] --> RL["Rate limit and damping"]
  RL --> RP
```

**E1 Condition number.** For a scalar step f, the relative output error is about the condition number times the relative input error. For a linear system Ax = b the condition number of A bounds the amplification, and about log₁₀ κ decimal digits are lost:

```latex
\kappa_f(x) = \left|\frac{x\, f'(x)}{f(x)}\right|, \qquad \frac{|\Delta y|}{|y|} \approx \kappa_f(x)\,\frac{|\Delta x|}{|x|}, \qquad \frac{\|\Delta x\|}{\|x\|} \le \kappa(A)\,\frac{\|\Delta b\|}{\|b\|},\ \ \kappa(A) = \|A\|\,\|A^{-1}\|
```

**E2 Propagating uncertainty.** To first order, the covariance of a step’s outputs is the Jacobian J of the step times the input covariance times J transposed. Chaining steps multiplies Jacobians:

```latex
\Sigma_y \approx J\, \Sigma_x\, J^{\top}, \qquad J = \frac{\partial y}{\partial x}, \qquad J_{\mathrm{chain}} = J_k J_{k-1} \cdots J_1
```

**E3 Path gain on the plan graph.** With g(e) the local sensitivity on edge e, the sensitivity of the root r to a leaf input xᵥ is the sum over all paths of the product of edge gains (the chain rule on a DAG). The amplification of v is its absolute value:

```latex
\frac{\partial y_r}{\partial x_v} = \sum_{\pi: v \leadsto r}\ \prod_{e \in \pi} g(e), \qquad A(v) = \Big|\frac{\partial y_r}{\partial x_v}\Big| \le \sum_{\pi}\ \prod_{e \in \pi} |g(e)|
```

A chain of 10 steps each with gain 2 amplifies by 1024; ten paths each with gain 1 amplify by 10.

**E4 Lyapunov exponent.** For an iterated process with state xₜ, the exponent is the long-run average rate at which two nearby trajectories separate. Positive means chaos:

```latex
\lambda = \lim_{t \to \infty}\ \lim_{\|\delta_0\| \to 0}\ \frac{1}{t}\ln\frac{\|\delta_t\|}{\|\delta_0\|}, \qquad \|\delta_t\| \approx \|\delta_0\|\, e^{\lambda t}
```

**E5 Predictability horizon.** With initial error δ₀ and tolerance Δ, a chaotic process stays predictable only up to the horizon. Precision buys time only logarithmically:

```latex
t^{*} = \frac{1}{\lambda}\ln\frac{\Delta}{\delta_0}, \qquad \delta_0 \to \frac{\delta_0}{2}\ \Rightarrow\ t^{*} \to t^{*} + \frac{\ln 2}{\lambda}
```

**E6 Cascades as a branching process.** If each failure causes a random number of further failures with mean R and generating function G, the expected total size of a cascade started by one failure, and the probability q that it dies out, are:

```latex
\mathbb{E}[\text{size}] = \sum_{k=0}^{\infty} R^k = \frac{1}{1 - R}\ \ (R < 1), \qquad q = G(q),\ \ q = 1 \iff R \le 1
```

**E7 Hubs lower the cascade threshold.** On a random graph with degree distribution P(k), a failure that spreads along each edge with probability p reaches a giant share of the graph once p exceeds the threshold. Broad degree spreads, which mean hubs, make ⟨k²⟩ large and the threshold small:

```latex
p_c = \frac{\langle k \rangle}{\langle k^2 \rangle - \langle k \rangle}, \qquad R = p\,\frac{\langle k^2 \rangle - \langle k \rangle}{\langle k \rangle}
```

**E8 Small-gain and damping.** A feedback loop of subsystems with gains gᵢ is stable when the product of gains is below one. A damped update with factor β turns an iteration with local slope s into one with slope (1 − β) + βs, which can be pulled inside (−1, 1):

```latex
\prod_{i \in \mathrm{loop}} g_i < 1 \Rightarrow \text{bounded response}, \qquad x_{t+1} = (1 - \beta)\,x_t + \beta\,F(x_t), \qquad |1 - \beta + \beta F'(x^{*})| < 1 \Rightarrow \text{converges}
```

**E9 Numerical butterflies.** Computing a − b for nearly equal a and b with machine precision ε magnifies relative error by |a|/|a − b|. Summing n terms naively has error growing with n; pairwise summation grows with log n; compensated (Kahan) summation stays near constant:

```latex
\frac{|\widehat{a - b} - (a - b)|}{|a - b|} \lesssim \varepsilon\,\frac{|a| + |b|}{|a - b|}, \qquad E_{\mathrm{naive}} = O(n\varepsilon), \quad E_{\mathrm{pairwise}} = O(\varepsilon\log n), \quad E_{\mathrm{Kahan}} = O(\varepsilon) + O(n\varepsilon^2)
```

**E10 Thresholds and hysteresis.** A system dx/dt = f(x, μ) changes the number or stability of its steady states where the derivative of f in x vanishes (a bifurcation). With hysteresis, the jump up happens at μ↑ and the jump back only at a lower μ↓, so undoing the input does not undo the state:

```latex
f(x^{*}, \mu_c) = 0,\ \ \frac{\partial f}{\partial x}(x^{*}, \mu_c) = 0, \qquad \mu_{\downarrow} < \mu_{\uparrow}:\ \ x(\mu \uparrow \mu_{\uparrow}) \ne x(\mu \downarrow \mu_{\uparrow})
```

**E11 Screening which inputs matter (Morris).** The elementary effect of input i at point x with step Δ is a finite difference. Over r points, a large mean absolute effect μ\*ᵢ means the input matters; a large spread σᵢ means its effect is non-linear or interacts with other inputs:

```latex
\mathrm{EE}_i(x) = \frac{y(x + \Delta e_i) - y(x)}{\Delta}, \qquad \mu_i^{*} = \frac{1}{r}\sum_{j=1}^{r}|\mathrm{EE}_i(x_j)|, \qquad \sigma_i = \sqrt{\frac{1}{r-1}\sum_{j}\big(\mathrm{EE}_i(x_j) - \bar{\mathrm{EE}}_i\big)^2}
```

## VII.11 Rules

| ID | Rule | Level | Mode | Check |
| --- | --- | --- | --- | --- |
| DC2-083 | Every result of a hard node carries a sensitivity statement: the input perturbations applied and the range of outputs they produced (DC2-INV-11) | 2 | MUST | R |
| DC2-084 | On a hard plan, the condition number or path gain (E1, E3) from each uncertain input to the root is estimated, and every node whose amplification exceeds `dc2.sensitivity_flag` is marked H5 | 2 | MUST | R |
| DC2-085 | A hard result is recomputed under `dc2.perturbation_runs` perturbed runs at scale `dc2.perturbation_scale` with varied seeds. When the spread exceeds the card’s tolerance, the result is reported as sensitive with its range | 2 | MUST | V |
| DC2-086 | Input uncertainty is propagated to the root (E2), and a hard root’s quantitative result is reported with its interval, never as a point alone | 2 | MUST | R |
| DC2-087 | Every feedback loop in the agent’s own process (replanning, negotiation, retries that change input, agents reacting to each other, a metric both optimised and read) has an estimated loop gain below `dc2.loop_gain_max` or a breaker (E8, DC2-INV-09) | 1 | MUST | R |
| DC2-088 | A hard plan has its failure reproduction number R estimated (E6, E7). When R is at or above `dc2.cascade_R_max`, firebreaks are added, starting at the seams of the highest-degree nodes | 2 | MUST | R |
| DC2-089 | Every seam into a hub validates and clamps to the declared range, and every call to a shared or external resource sits behind a circuit breaker that opens after `dc2.breaker_failures` consecutive failures | 2 | MUST | V |
| DC2-090 | Defaults, tie-breaks, rounding, orderings, time zones, encodings, random seeds and dependency versions that can change a hard result are declared and deterministic (DC2-INV-12). A result that changes with the seed alone is reported as seed-sensitive | 2 | MUST | V |
| DC2-091 | Numerical work on a hard node uses stable forms for subtraction of near-equal values, long sums and iterated maps (E9), and records the precision used | 2 | MUST | R |
| DC2-092 | A value from an iterated or chaotic process beyond its predictability horizon (E5) is never presented as a prediction, and the plan replans at intervals shorter than the horizon of its most sensitive prediction | 2 | MUST | R |
| DC2-093 | The distance from the operating point to each known threshold is recorded for a hard node. A step that crosses a threshold with hysteresis is classed at least R2 (III.2) | 1 | MUST | R |
| DC2-094 | After an upstream change, a verified result is reused without recomputation only when the change times its amplification stays within tolerance; otherwise it joins the taint set of v1 VIII.4 | 2 | MUST | R |
| DC2-095 | A hard root with more than `dc2.gsa_min_inputs` uncertain inputs gets screening (E11) and variance decomposition for the inputs screening keeps (VII.8) | 3 | MUST | R |
| DC2-096 | A node with more than `dc2.hub_degree` dependents is verified at strength V2 or higher | 2 | MUST | V |
| DC2-097 | An observed butterfly event (a small cause with a large effect) is recorded with its amplifying path and a one-line lesson | 4 | MUST | R |
| DC2-098 | The agent MAY report a hard result as a distribution from an ensemble of runs instead of a single run | 5 | MAY | R |
