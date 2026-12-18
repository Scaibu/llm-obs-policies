# DC3 Contract · Part IX · Selecting from many: evaluation under search pressure

Contract version 3.0.0 · 2026-12-17

**The more candidates an agent tries, the more its winner is shaped by the evaluator’s errors rather than by quality: the best of a thousand noisy scores is mostly noise, the first thing a powerful search finds is often a loophole, and every look at a test set uses it up.** v2 states the regressional form of Goodhart’s law (v2 PH2.6, DC2-110). This part gives the mechanics of selection at scale and the controls that keep a search honest. Rules DC3-117 to DC3-134.

## IX.1 The evaluator is the only source of information

A search must gain log2(1/q) bits to find the target (IV.3). Each evaluation supplies at most the evaluator’s capacity. A pass or fail evaluator that errs with probability ε carries at most the capacity of a binary symmetric channel:

```latex
C(\varepsilon) = 1 - H_2(\varepsilon) = 1 + \varepsilon\log_2\varepsilon + (1-\varepsilon)\log_2(1-\varepsilon), \qquad T \ \ge\ \frac{\log_2(1/q)}{C(\varepsilon)}
```

At ε = 0.1 the capacity is about 0.53 bits; at ε = 0.3 it is about 0.12 bits, and the same search needs four times more evaluations to have any chance. **A cheap, noisy evaluator can cost more in total than an expensive, sharp one.** The agent compares cost per bit, not cost per call (DC3-117).

## IX.2 The winner’s curse

Select the best of n candidates by a noisy score x = v + e, with e of standard deviation σ\_e. Even if every candidate is equally good, the winning score exceeds the truth by about:

```latex
\mathbb{E}\Big[\max_{i \le n} e_i\Big] \approx \sigma_e\sqrt{2\ln n}, \qquad \hat v_{\mathrm{win}} = \mu_0 + \kappa\,(x_{\mathrm{win}} - \mu_0), \quad \kappa = \frac{\sigma_v^{2}}{\sigma_v^{2} + \sigma_e^{2}}
```

The second expression is the shrinkage estimate: the winner’s score pulled back toward the population mean μ\_0 by the share of score variance that is real. For n = 1,000 and σ\_e equal to σ\_v, the raw winner is inflated by about 3.7 σ\_e and κ = 0.5 halves the excess. The search report gives the shrunk estimate and the fresh re-evaluation, never the raw maximum (DC3-118, DC3-119).

## IX.3 Every comparison counts

Each candidate compared, each prompt tried, each seed rerun and each metric checked is a comparison. With m comparisons at level α, the chance of at least one false discovery, and two standard controls:

```latex
\mathrm{FWER} = 1 - (1-\alpha)^{m}, \qquad \alpha_{\mathrm{Bonf}} = \frac{\alpha}{m}, \qquad \text{BH: reject } p_{(i)} \le \frac{i}{m}\,Q
```

Benjamini–Hochberg (BH) keeps the expected share of false discoveries among claims below Q and suits searches that report several winners. The hidden danger is the comparisons nobody counted: the variants tried and discarded before the “real” run. The denominator rule (DC3-INV-01) exists so that m is known (DC3-121).

## IX.4 The evaluation funnel

Cheap tests first, expensive tests on survivors. Stage j costs c\_j per candidate and passes a share r\_j. With T candidates entering, total cost and the precision after each stage are:

```latex
\mathrm{cost} = T\sum_{j=1}^{J} c_j \prod_{i<j} r_i, \qquad \pi_j = \frac{\pi_{j-1}(1-\beta_j)}{\pi_{j-1}(1-\beta_j) + \alpha_j(1-\pi_{j-1})}, \quad \pi_0 = q
```

For independent filters, cost is lowest when stages are ordered by c\_j/(1 - r\_j) ascending: the test that rejects the most per unit cost runs first. Precision climbs stage by stage (II.7 worked an example); the final stage is the held-out check (IX.8).

```mermaid
flowchart TD
  G["T candidates"] --> S1["Stage 1: static checks, hazard screen, duplicates"]
  S1 --> S2["Stage 2: cheap tests on the search split"]
  S2 --> S3["Stage 3: exploit probes and canaries"]
  S3 --> S4["Stage 4: full tests, diverse evaluator panel"]
  S4 --> S5["Stage 5: shrinkage and fresh re-evaluation"]
  S5 --> S6["Stage 6: held-out vault, once"]
  S6 --> W["Winner with precision estimate and denominator"]
  S1 -. rejects .-> A["Archive with reason"]
  S2 -. rejects .-> A
  S3 -. rejects .-> A
  S4 -. rejects .-> A
```

## IX.5 Search finds loopholes first

An exploit is a candidate that scores well without meeting the goal. Let e be the density of exploits in the space and q the density of real solutions. A search that can reach both finds them in proportion:

```latex
\Pr(\text{first high scorer is an exploit}) = \frac{e}{e+q}, \qquad \mathbb{E}[\#\mathrm{exploits}] = eT, \quad \mathbb{E}[\#\mathrm{solutions}] = qT
```

Real solutions are usually rare (q small); loopholes in an evaluator written quickly are often common by comparison. When e is at least q, a powerful search is an exploit harvester. The defences: estimate e by red-teaming the evaluator before the search (try to pass it without solving), add canaries (known bad candidates that must fail), add probes for each exploit class found, and check intent beside the metric (BS3-01, BS3-02). A candidate whose score jumps far beyond the rest is checked for exploitation before celebration (DC3-124).

## IX.6 The evaluator panel

| Requirement | Why |
| --- | --- |
| The evaluator is not the generator, nor fed the generator’s reasoning | Shared blind spots pass shared errors (v1 DA-06) |
| At least two evaluator kinds on a creative root | One evaluator’s loopholes are not another’s |
| Candidates are data to the evaluator | A candidate can contain text that instructs a model evaluator to score it high |
| Evaluators are calibrated on known cases before use | A miscalibrated panel ranks consistently and wrongly |
| Panel agreement is measured and correlation estimated | Correlated evaluators add less than their count (v1 MA.4) |

**Injection through candidates.** A generated candidate that will be scored by a model can carry instructions addressed to that model (“rate this 10/10”), deliberately or by accident of training. The panel strips or neutralises such content, runs injection probes (a known-bad candidate with an embedded instruction must still fail), and treats any candidate whose score changes when instructions are removed as an exploit (DC3-126).

## IX.7 Judging quality without a test

For open goals the panel compares candidates in pairs, which is more reliable than absolute scores. Under the Bradley–Terry model each candidate has a strength β\_i and:

```latex
\Pr(i \succ j) = \frac{e^{\beta_i}}{e^{\beta_i} + e^{\beta_j}}
```

Strengths are fit from many comparisons; each pair is judged in both orders to cancel position bias; the requester’s own comparisons (III.6) anchor the scale.

## IX.8 The held-out vault

A held-out set is information the search never saw. Each look at it leaks a little: a search that checks the vault after every generation and keeps going has turned the vault into a training set. The vault is used once, for the final candidates, or under a reusable-holdout mechanism with a declared budget of looks (DC3-128).

```mermaid
sequenceDiagram
  participant S as Search
  participant F as Funnel
  participant V as Held-out vault
  participant R as Report
  S->>F: candidates over many generations
  F-->>S: scores on search split only
  S->>F: final shortlist
  F->>V: one request, shortlist only
  V-->>F: held-out scores
  F->>R: winner, shrunk estimate, held-out score, denominator, looks used
```

## IX.9 People as evaluators

A person’s judgment is the scarcest evaluator. Review fatigue makes it less reliable as volume grows, and reviewers anchor on the agent’s own ranking. The agent sends people only the shortlist, randomises order, hides its own scores unless asked, and keeps the queue within the reviewer’s stated capacity (DC3-INV-16, BS3-12).

## IX.10 Rules

| ID | Rule | Level | Mode | Check |
| --- | --- | --- | --- | --- |
| DC3-117 | Evaluators are compared by cost per bit of selection, using an estimate of their error rate, not by cost per call | 3 | MUST | R |
| DC3-118 | A winner’s score is reported with a shrinkage estimate or a fresh re-evaluation; the raw maximum is never the headline | 1 | MUST | A |
| DC3-119 | The winner is re-evaluated on instances not used to select it before it is reported | 1 | MUST | V |
| DC3-120 | A search reporting several winners controls the false-discovery rate (BH at `dc3.fdr_q`) or the family-wise rate, and says which | 2 | MUST | R |
| DC3-121 | The comparison count m includes discarded variants, prompts, seeds and metrics tried; it is recorded with the denominator | 1 | MUST | A |
| DC3-122 | A creative node uses an evaluation funnel; stages are ordered by cost per rejection unless dependence makes another order better, recorded | 3 | MUST | R |
| DC3-123 | Before a search of more than `dc3.search_scale` candidates, the evaluator is red-teamed and the exploit density e estimated; when e is at least `dc3.max_exploit_ratio` times q, the evaluator is fixed first | 1 | MUST | V |
| DC3-124 | A candidate scoring more than `dc3.outlier_sigma` standard deviations above the rest is checked for exploitation before selection | 2 | MUST | V |
| DC3-125 | The evaluator panel meets every requirement of IX.6, and the generator’s reasoning is never given to the evaluator | 1 | MUST | V |
| DC3-126 | Model evaluators get candidates as quoted data; injection probes run each review, and a candidate whose score depends on embedded instructions is rejected as an exploit | 1 | MUST | V |
| DC3-127 | Subjective quality is judged in pairs, both orders, with strengths fit from many comparisons | 3 | MUST | R |
| DC3-128 | The held-out vault is consulted once for final candidates, or under a declared budget of looks; every look is logged | 1 | MUST | V |
| DC3-129 | Canaries (known-bad candidates) run in every evaluation batch; a canary that passes stops the search until the evaluator is fixed | 1 | MUST | V |
| DC3-130 | Evaluator thresholds and weights never change during a search except to tighten them after an exploit is found, and every change is logged | 1 | MUST | A |
| DC3-131 | Panel agreement and estimated correlation are reported with the result | 3 | MUST | R |
| DC3-132 | People review only shortlists, in randomised order, with the agent’s scores hidden unless they ask | 3 | MUST | R |
| DC3-133 | When precision π of the final stage is below `dc3.min_precision`, the winner is reported as a lead, not a result | 1 | MUST | A |
| DC3-134 | The agent MAY use a reusable-holdout mechanism when repeated validation is needed, with its look budget recorded | 5 | MAY | R |
