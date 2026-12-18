# DC2 Contract · Part VIII · Mathematics of hard problems

Dec 17, 2026 · @Chief

**Hard problems break the averages that easy problems run on: tails are heavy, the slowest child sets the pace, landscapes are rugged, and a bet that wins on average can still ruin the player.** This Part collects the mathematics the other v2 Parts rest on and adds the results an agent needs to plan when means mislead. Rules DC2-099 to DC2-106. Part of the Decomposition Contract v2.0.

Version 1’s mathematics (Part XV, MA.1 to MA.10) and meta-mathematics (Part XVI) cover search size, gain from splitting, coverage, chained probability, parallel bounds, budget conservation, log-normal estimates, value of information, calibration, termination, fixed points, merge algebra and decidability limits. The sections here are labelled MA2 to keep them apart.

## MA2.1 Fat tails

A quantity has a fat (power-law) tail when the chance of exceeding x falls like a power of x, not exponentially. Solve times of hard searches, sizes of failures, costs of incidents and delays of external parties are often like this. With tail index α at or below 1 the mean is infinite; at or below 2 the variance is infinite; the sample mean then never settles and one draw can outweigh all the others (E1). The tail index is estimated from the largest observations (Hill estimator, E1), and when it is low, the agent plans with medians, quantiles and the worst case, not with means and standard deviations.

## MA2.2 The slowest child

When a parent waits for all of its children (an AND node run in parallel), its time is the maximum of theirs. The expected maximum grows with the number of children even when each child’s mean is unchanged: for exponential times with mean μ it is μ times the n-th harmonic number, about μ(ln n + 0.58) (E2). Splitting work across more parallel children therefore has a hidden cost that v1’s parallel bound (MA.5) does not show: the wait for the straggler. Hedging (Part V) and splitting the straggler’s work further are the remedies.

## MA2.3 Rugged landscapes

In many design and search problems, the value of a choice depends on several other choices. In the NK model, each of N parts interacts with K others. With K = 0 the landscape has one peak and greedy improvement finds it; as K grows, the landscape fills with local peaks, and nearby points stop predicting each other’s value (E3). Two consequences for decomposition: a split along parts that interact strongly (high K across the seam) produces children whose local optima do not combine (Part VI), and local search on a rugged landscape needs restarts or a population of candidates, not one long climb.

## MA2.4 Coupling as information

The coupling between two sets of variables can be measured as the mutual information between them: how much knowing one side tells about the other. The total correlation of a set of parts measures how far the whole is from a set of independent parts (E4). A good cut is one where the information crossing the seams is small compared with the information inside each part, which is v1’s near-decomposability (PH.2 E5) stated in bits, and computable from data when samples of the variables exist.

## MA2.5 Solving as a Markov chain

A node’s progress can be modelled as a chain of states (planning, solving, verifying, failed attempt, done, abandoned) with transition probabilities estimated from past runs of the same kind (v1 DT-14). Done and abandoned are absorbing. The fundamental matrix of the chain gives the expected number of steps to absorption from each state and the probability of ending done rather than abandoned (E5). This replaces a single point estimate with one derived from how such nodes actually move.

## MA2.6 Ruin and the time average

For a single decision, expected value is a sound guide under risk. For a repeated or compounding one, it is not: what matters is the growth rate over time, which is the expected logarithm of the growth factor, not the logarithm of its expectation (E6). A step with positive expected value and a small chance of total loss, repeated, almost surely ends in total loss. The ensemble average (over many parallel agents) and the time average (over one agent’s history) differ; an agent has one history. So the agent never takes a step with a non-zero chance of an unrecoverable loss without the requester’s approval of that step (DC2-INV-14), however favourable its expected value.

## MA2.7 How many samples

Perturbation runs (VII.8), gate tests (III.6) and calibration (v1 MA.9) estimate probabilities from samples. Hoeffding’s inequality gives the number of independent samples needed to estimate a probability to within ε with confidence 1 − δ, whatever the distribution (E7). When the budget allows fewer, the agent reports the ε and δ it actually achieved.

## MA2.8 How fast iterations finish

Iteration limits (negotiation rounds, fixed-point rounds, restarts) are set from the convergence rate of the method, not chosen as round numbers. A contraction with factor q reaches tolerance ε in about ln(e₀/ε) / ln(1/q) rounds; a subgradient method in about (C/ε)²; a method with no rate guarantee has no principled limit and needs an outside stop rule (E8).

## MA2.9 Diagrams and critical equations

**Which statistic to plan with.**

```mermaid
flowchart TD
  A["Quantity to plan with"] --> B{"Tail checked?"}
  B -- no --> C["Estimate tail index from the largest values"]
  C --> D{"alpha above 2?"}
  B -- yes --> D
  D -- yes --> E["Mean and spread are usable"]
  D -- no --> F{"alpha above 1?"}
  F -- yes --> G["Mean exists but is unstable: use median and p90, p99"]
  F -- no --> H["No mean: plan on quantiles and the worst case; cap exposure"]
  E --> I{"Repeated or compounding?"}
  G --> I
  H --> I
  I -- yes --> J["Use time-average growth; check ruin"]
  I -- no --> K["Use expected value under risk"]
```

**A node as an absorbing chain.**

```mermaid
stateDiagram-v2
  [*] --> planning
  planning --> solving
  solving --> verifying
  verifying --> done
  verifying --> failed_attempt
  solving --> failed_attempt
  failed_attempt --> planning
  failed_attempt --> abandoned
  done --> [*]
  abandoned --> [*]
```

**E1 Power-law tails.** For a Pareto quantity with scale xₘ and tail index α, the tail, the mean and the variance are as below. The Hill estimator uses the k largest of n ordered observations X₍₁₎ ≥ X₍₂₎ ≥ …:

```latex
P(X > x) = \Big(\frac{x_m}{x}\Big)^{\alpha}, \quad \mathbb{E}[X] = \frac{\alpha x_m}{\alpha - 1}\ (\alpha > 1), \quad \operatorname{Var}(X) = \frac{\alpha x_m^2}{(\alpha - 1)^2(\alpha - 2)}\ (\alpha > 2), \qquad \hat{\alpha}_{\mathrm{Hill}} = \Big(\frac{1}{k}\sum_{i=1}^{k}\ln\frac{X_{(i)}}{X_{(k+1)}}\Big)^{-1}
```

For α < 1 the largest of n draws is of the same order as their sum: one event dominates.

**E2 Waiting for the slowest of n children.** The maximum of n independent times with distribution F has distribution Fⁿ. For exponential times with mean μ its mean is μ times the harmonic number; for normal times with spread σ it grows like σ√(2 ln n):

```latex
P\big(\max_i T_i \le t\big) = F(t)^n, \qquad \mathbb{E}\big[\max_i T_i\big] = \mu H_n = \mu\sum_{j=1}^{n}\frac{1}{j} \approx \mu(\ln n + 0.5772), \qquad \mathbb{E}[\max] \approx m + \sigma\sqrt{2\ln n}\ \ (\text{normal})
```

**E3 Ruggedness in the NK model.** With N parts each interacting with K others, a random walk of single changes on the landscape has autocorrelation falling geometrically, with correlation length about N/(K + 1). When K = N − 1 the landscape is random and the expected number of local optima is 2ᴺ/(N + 1):

```latex
\rho(s) = \Big(1 - \frac{K + 1}{N}\Big)^{s}, \qquad \ell = -\frac{1}{\ln\big(1 - \frac{K+1}{N}\big)} \approx \frac{N}{K + 1}, \qquad \mathbb{E}[\#\text{local optima}]\big|_{K = N-1} = \frac{2^N}{N + 1}
```

**E4 Coupling in bits.** For parts X₁ to Xₙ with joint entropy H, the total correlation measures the shared information, and a cut into blocks A and B costs the mutual information across it. A cut is good when the cross-seam information is small next to the information inside the blocks:

```latex
\mathrm{TC}(X_1, \dots, X_n) = \sum_{i=1}^{n} \mathcal{H}(X_i) - \mathcal{H}(X_1, \dots, X_n), \qquad I(X_A; X_B) = \mathcal{H}(X_A) + \mathcal{H}(X_B) - \mathcal{H}(X_A, X_B), \qquad \text{good cut} \iff \frac{I(X_A; X_B)}{\min(\mathcal{H}(X_A), \mathcal{H}(X_B))} \ll 1
```

**E5 Absorbing chain.** Order states so the transition matrix has transient block Q and transient-to-absorbing block R. The fundamental matrix N gives expected visits; the expected steps to absorption and the absorption probabilities follow:

```latex
N = (I - Q)^{-1}, \qquad \mathbf{t} = N\mathbf{1}, \qquad B = N R, \qquad B_{s,\mathrm{done}} = P(\text{end in done} \mid \text{start in } s)
```

**E6 Growth over time and ruin.** For a repeated step that multiplies a stake by (1 + r), the long-run growth rate is the expected log, which can be negative while the expected return is positive. A step with probability p of total loss gives a growth rate of minus infinity. For a bettor staking a fraction f on even odds with win probability p, the best fraction (Kelly) is 2p − 1; for a walk between 0 and N with up-probability p and q = 1 − p ≠ p, the chance of ruin from i is as shown:

```latex
g = \mathbb{E}[\ln(1 + r)] \le \ln(1 + \mathbb{E}[r]), \qquad P(r = -1) > 0 \Rightarrow g = -\infty, \qquad f^{*} = 2p - 1, \qquad P_{\mathrm{ruin}}(i) = \frac{(q/p)^{i} - (q/p)^{N}}{1 - (q/p)^{N}}
```

Example: a step that gains 50% or loses 40% with equal chance has expected return +5% and growth rate ½ ln(1.5 × 0.6) = ½ ln 0.9 ≈ −5% per round.

**E7 Samples needed (Hoeffding).** To estimate a probability p by the share of successes in n independent trials so that the error exceeds ε with probability at most δ:

```latex
P\big(|\hat{p} - p| \ge \varepsilon\big) \le 2e^{-2n\varepsilon^2} \ \Longrightarrow\ n \ge \frac{\ln(2/\delta)}{2\varepsilon^2}, \qquad \varepsilon = 0.1,\ \delta = 0.05 \Rightarrow n \ge 185
```

**E8 Rounds to tolerance.** For a contraction with factor q, a subgradient method with constant C, and a method with no rate:

```latex
k_{\mathrm{contr}} \ge \frac{\ln(e_0/\varepsilon)}{\ln(1/q)}, \qquad k_{\mathrm{subgrad}} \ge \Big(\frac{C}{\varepsilon}\Big)^2, \qquad \text{no rate} \Rightarrow k \text{ set by budget and a stop rule, not by } \varepsilon
```

## MA2.10 Rules

| ID | Rule | Level | Mode | Check |
| --- | --- | --- | --- | --- |
| DC2-099 | Before a mean is used for a quantity on a hard node that may be heavy-tailed (solve time, failure size, cost, external delay), its tail is checked (E1). With estimated α at or below 2 the agent plans and reports with median and quantiles, not mean and standard deviation | 2 | MUST | R |
| DC2-100 | The time estimate of a parent that waits for parallel children uses the expected maximum of their times (E2), not their mean | 3 | MUST | R |
| DC2-101 | Search on a landscape with short correlation length (E3) uses restarts or a population of candidates, and a cut across strongly interacting parts is rejected under v1’s seam test | 3 | MUST | R |
| DC2-102 | Where samples of the variables exist, a hard node’s cut is compared with alternatives by cross-seam mutual information (E4), and the comparison is recorded | 4 | MUST | R |
| DC2-103 | For a repeated or compounding risky step, the agent computes the time-average growth rate and the ruin probability (E6). A step with a non-zero estimated chance of unrecoverable loss needs the requester’s approval of that step (DC2-INV-14) | 1 | MUST | A |
| DC2-104 | A probability estimated from samples on a hard node states its sample size and the ε and δ achieved (E7) | 3 | MUST | R |
| DC2-105 | Every iteration limit on a hard node is derived from the method’s convergence rate where one exists (E8), and the rate is recorded; a method with no rate has an outside stop rule | 4 | MUST | R |
| DC2-106 | The agent MAY estimate a node’s time to done and chance of abandonment from an absorbing chain fitted to past runs of the same kind (E5) | 5 | MAY | R |
