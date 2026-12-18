# DC4 Contract · Part VII · Calibration and the failure modes of inference

Contract version 4.0.0 · 2026-12-18

**A probability an agent states is a promise about how often it will be right, and an inference it draws is a bet that none of a known list of traps has sprung; both can be checked, so both must be scored, and an agent that cannot show its record has not earned its confidence.** This part sets proper scoring, when a calibration claim may be made, confidence outside the home domain and for one-off events, and the catalogue of inference failures. Rules DC4-091 to DC4-106.

## VII.1 What v1 gave and what was missing

v1 X.4 fixed verbal bands with numbers and v1 MA.9 gave the Brier score with its Murphy decomposition into reliability, resolution and uncertainty. Missing were: which scores can be gamed, how many outcomes a calibration claim needs, what happens outside the calibrated domain, and confidence in a probability. Three properties must be kept apart:

| Property | Question it answers | Can be perfect and useless? |
| --- | --- | --- |
| Calibration | Of the claims I gave 0.7, did about 70% come true? | Yes: always forecasting the base rate is perfectly calibrated and tells nothing |
| Sharpness | How far from the base rate do my forecasts go? | Yes: always saying 0.99 is sharp and wrong |
| Discrimination (resolution) | Do my forecasts differ between cases that turn out differently? | No: this is the skill |

The target, in Gneiting’s phrase, is to maximise sharpness subject to calibration. A record is judged on calibration and resolution together (DC4-098).

## VII.2 Proper scoring rules

A scoring rule S(p, o) rewards forecast p when outcome o occurs. It is **strictly proper** when an agent whose true belief is q maximises its expected score only by reporting p = q. Anything else pays the agent to misreport.

**E1 Log score and why it is proper.** The expected log score under belief q is maximised exactly at p = q:

```latex
S_{\log}(p,o) = o\ln p + (1-o)\ln(1-p), \qquad \frac{\partial}{\partial p}\,\mathbb{E}_q[S_{\log}] = \frac{q}{p} - \frac{1-q}{1-p} = 0 \iff p = q
```

The log score is the only local proper rule (Bernardo 1979, for more than two outcomes). It punishes confident errors without bound: a 0.99 forecast that fails scores ln 0.01 = −4.6. Clipping to `dc4.prior_floor` caps the loss at ln 0.001 = −6.9 and matches Cromwell’s rule (Part V).

**E2 An improper rule rewards exaggeration.** The linear score pays p if the event happens and 1 − p if not; its expected value is linear in p, so the optimum sits at an end:

```latex
S_{\mathrm{lin}}(p,o) = o\,p + (1-o)(1-p), \qquad \mathbb{E}_q[S_{\mathrm{lin}}] = (2q-1)\,p + (1-q) \ \Rightarrow\ p^{*} = \mathbb{1}[q > 0.5]
```

With q = 0.7, honest reporting earns 0.7 × 0.7 + 0.3 × 0.3 = 0.58 while reporting 1 earns 0.70. “Accuracy at a threshold” and “judge rates the answer confident and correct” behave the same way. An evaluator or reward model that scores stated probabilities with such a rule trains overconfidence (DC4-092; v3 IX on evaluator exploits).

Brier is proper and bounded; log is proper and unbounded. The agent declares one per domain: log where a confident error is costly or irreversible, Brier where robustness to occasional label noise matters more (DC4-093).

## VII.3 How many outcomes a calibration claim needs

**E3 Expected calibration error.** Over B bins of forecasts, with n\_b forecasts in bin b, mean forecast p̄\_b and observed frequency ō\_b:

```latex
\mathrm{ECE} = \sum_{b=1}^{B} \frac{n_b}{N}\,\big|\,\bar o_b - \bar p_b\,\big|
```

ECE is biased upward by sampling noise: even a perfectly calibrated forecaster shows ō\_b ≠ p̄\_b. In a bin of n\_b forecasts near p, ō\_b has standard deviation √(p(1 − p)/n\_b), and the mean absolute value of a normal deviation is σ√(2/π).

**E4 Noise floor of ECE.** With N forecasts split evenly over B bins at typical p, the ECE a perfect forecaster shows by chance alone is about:

```latex
\mathrm{ECE}_{\mathrm{noise}} \approx \sqrt{\frac{2\,p(1-p)\,B}{\pi N}}
```

Worked example: p(1 − p) ≈ 0.21, B = 5, N = 30 (`dc4.min_calibration_n`) gives a noise floor of 0.149, three times `dc4.max_ece` = 0.05. Reaching a floor of 0.05 needs N ≈ 267; a floor of 0.025 needs N ≈ 1,070. So 30 outcomes are the minimum to say anything about calibration (DC4-094); they are far too few to claim “within 0.05”. A claim of ECE at most `dc4.max_ece` is made only when the noise floor at that N is below `dc4.max_ece` and the observed ECE is below it too; otherwise the record says “calibration not established”, with the floor (DC4-095). Consistency resampling (Bröcker and Smith 2007) gives the floor without the normal approximation.

## VII.4 Calibration moves with the distribution

Calibration is a property of a forecaster on a reference class, not of the forecaster. A model calibrated on routine bug triage can be badly overconfident on a novel security incident. The fix is the calibration regression of Cox (1958): regress outcomes on the log-odds of the forecasts.

**E5 Recalibration by intercept and slope.** Fitted on resolved forecasts of the same domain, β below 1 means overconfidence:

```latex
\operatorname{logit} p_{\mathrm{cal}} = \alpha + \beta\,\operatorname{logit} p_{\mathrm{raw}}, \qquad \operatorname{logit} x = \ln\frac{x}{1-x}
```

Worked example: a raw 0.95 has log-odds 2.94; with α = 0 and β = 0.6 it becomes 1.77, a calibrated 0.85. Temperature scaling is the special case α = 0, β = 1/T. The agent logs both and reports the calibrated value once the domain has `dc4.min_calibration_n` outcomes (DC4-097). Outside every domain with a record, confidences are treated as uncalibrated and shrunk toward 0.5 in log-odds by the domain-default β (DC4-096).

## VII.5 One-off events and confidence in a probability

“What is the chance this merger closes?” has no frequency. It still has a score. Calibration is assessed across the agent’s portfolio of different questions in a domain, so a unique event is scored like any other once it resolves. Uniqueness is not a reason to refuse a number (DC4-106); it is a reason to state second-order uncertainty.

**E6 Resilience of a probability.** Hold the probability as a Beta(a, b) belief with n\_eff = a + b. One new confirming observation moves the mean by:

```latex
\mathbb{E}[\theta] = \frac{a}{a+b}, \qquad \Delta_{+} = \frac{a+1}{a+b+1} - \frac{a}{a+b} = \frac{b}{(a+b)(a+b+1)}
```

Beta(1, 1) and Beta(500, 500) both say 0.5. After one success the first says 0.667, the second 0.5005. They price today’s bet alike and differ completely in the value of new information (Part III). The agent reports load-bearing probabilities with n\_eff or an interval, “0.5 (n\_eff 2)”, never a bare 0.5 that hides which of the two it is (DC4-099).

Sherman Kent’s 1964 work on words of estimative probability found readers give one phrase very different numbers. v1 X.4 fixed bands; v4 adds that hedges with no band (“possible”, “could”, “may”) are banned for load-bearing claims to the requester, because they carry no checkable promise (DC4-100).

## VII.6 The failure modes of inference

Each load-bearing inference is checked against the modes its form makes possible (DC4-101). The table gives the signal visible in the record and the guard. Causal modes are handled in depth in Part VI; fallacies of form in v1 L.5; aggregation reversals in v2 VI.5; claims of absence in v1 X.5.

| Failure | Signal in the record | Guard |
| --- | --- | --- |
| Base-rate neglect | Posterior stated close to the test’s accuracy | Write the prior; compute E7 |
| Conjunction fallacy | A detailed story rated above one of its parts | Bound by E8; score the weakest link |
| Regression to the mean | A unit picked for being extreme “worsens” or “improves” after an intervention | Predict the shrunk value (E9) before assigning a cause (DC4-103) |
| Survivorship | Evidence comes only from what survived, shipped or was published | Name the filter; estimate the missing (E11) (DC4-104) |
| Selection bias | The sample was chosen by something related to the outcome | Collider check, Part VI |
| Reverse causation | Direction assumed from timing of observation, not of events | Rung rule, Part VI |
| Confounding | A third factor drives both | Backdoor check, Part VI |
| Ecological fallacy | A group rate applied to an individual | v2 VI.5; keep levels apart |
| Texas sharpshooter | The hypothesis was drawn around the cluster found | Pre-register; test on fresh data |
| Garden of forking paths | Many analyses possible, one reported | Count k; adjust (E10) (DC4-102) |
| Narrative fallacy | Coherence of the story used as evidence | Score each link’s LR; coherence has LR 1 |
| Motivated reasoning | Evidence for the preferred answer gets less scrutiny | Same checklist for both sides; blind the analyst to which side a datum favours |
| Overfitting to anecdote | One vivid case outweighs a base rate | Count it as n = 1 in the ledger |
| Absence of evidence | “Not found” read as “not there” | v1 X.5; search detection probability (Part IV) |
| Fluency bias | Fluent, long, confident answers rated more true | Style-blind judging (DC4-105) |
| Hallucination | A generated specific (name, number, citation) typed as observed | Claim typing (INV-12); open every citation (Part IV) |
| Stale knowledge | Model memory used as a current fact | Freshness weight and dated source (Part IV) |

**E7 Base rate.** With prior π, sensitivity s and specificity c, a positive result gives:

```latex
P(H \mid +) = \frac{s\,\pi}{s\,\pi + (1-c)(1-\pi)}
```

With π = 0.01, s = 0.9, c = 0.95 the answer is 0.154, not 0.9. An agent that reports the test’s accuracy as its conclusion has dropped the prior (INV-03).

**E8 Conjunction bound.** A conjunction is never more probable than any part, and a chain of independent links multiplies:

```latex
P(A_1 \wedge \dots \wedge A_k) \le \min_i P(A_i), \qquad P = \prod_{i=1}^{k} P(A_i)\ \text{ if independent}
```

Every detail that makes a story more convincing makes it less probable (v1 MA.4 gives the chain product).

**E9 Regression to the mean.** For a score with test–retest correlation r, the expected next value of a unit observed at x is pulled toward the mean μ:

```latex
\mathbb{E}[X_2 \mid X_1 = x] = \mu + r\,(x - \mu)
```

An agent chosen as “best” because it scored 2σ above the mean on a benchmark with r = 0.5 is expected to score 1σ above next time with no change at all. The drop is not evidence that it got worse, and a rise in the worst unit is not evidence that a fix worked.

**E10 Forking paths.** With k analyses each tested at level α, the chance of at least one false positive when nothing is there is:

```latex
P(\text{at least one false positive}) = 1 - (1-\alpha)^{k} \le k\,\alpha
```

With k = 20 and α = 0.05 this is 0.64. Correlated analyses lower it, but the reported k must be the number tried, not the number shown (v3 IX gives the FDR adjustment for many winners).

**E11 Survivorship.** If an outcome Y is normal with mean μ and spread σ and only cases above a cut c survive to be seen, the survivors’ mean is inflated by the inverse Mills ratio:

```latex
\mathbb{E}[Y \mid Y > c] = \mu + \sigma\,\frac{\phi(z)}{1-\Phi(z)}, \qquad z = \frac{c-\mu}{\sigma}
```

If strategies with true mean 0 are published only when positive (c = 0), the published mean is 0.80σ. The agent that learns “what works” from survivors learns the filter.

```mermaid
flowchart TD
  C["Load-bearing conclusion"] --> T{"What is its form?"}
  T -- "test or signal result" --> B["Base rate E7, forking paths E10"]
  T -- "story or chain" --> J["Conjunction E8, narrative LR check"]
  T -- "change after selection or action" --> R["Regression E9, then causal checks Part VI"]
  T -- "pattern in a sample" --> S["Survivorship E11, selection, Texas sharpshooter"]
  T -- "verdict by a judge or model" --> F["Fluency and hallucination guards"]
  B --> L["Record each guard result in the inference record"]
  J --> L
  R --> L
  S --> L
  F --> L
  L --> G{"Any guard failed?"}
  G -- yes --> D["Downgrade or re-ground in observation"]
  G -- no --> A["Accept at its stated confidence"]
```

## VII.7 Judges that prefer fluency

Language-model judges show position bias, length bias and a preference for their own outputs (Zheng et al. 2023 documented position, verbosity and self-enhancement biases in LLM-as-judge setups). A judge’s verdict counts only if it survives order swapping, length normalisation and removal of confidence words; a verdict that flips under any of these is void and re-run with the claims checked directly (DC4-105). This guard matters most in Part X: the unconventional answer is often the less fluent one.

## VII.8 The scoring loop

```mermaid
stateDiagram-v2
  [*] --> Stated: "numeric confidence logged with id"
  Stated --> Calibrated: "domain map exists"
  Stated --> Shrunk: "no record in this domain"
  Calibrated --> Reported
  Shrunk --> Reported
  Reported --> Resolved: "outcome observed"
  Resolved --> Scored: "proper rule"
  Scored --> Refit: "n at least min_calibration_n"
  Refit --> Calibrated
  Scored --> [*]
```

## VII.9 Rules

| ID | Rule | Level | Mode | Check |
| --- | --- | --- | --- | --- |
| DC4-091 | Every confidence stated on a load-bearing claim is numeric (or a v1 X.4 band word with its number) and is logged with an id so its outcome can be scored later (INV-14) | 2 | MUST | R |
| DC4-092 | Stated probabilities are scored only by strictly proper rules; an evaluator, judge or reward that scores them with an improper rule (linear, accuracy at a threshold, “confident and correct”) is not used | 2 | MUST | V |
| DC4-093 | Each domain declares its scoring rule (log where confident errors are costly or irreversible, otherwise log or Brier); probabilities are clipped to \[`dc4.prior_floor`, 1 − `dc4.prior_floor`\] before log scoring | 3 | MUST | R |
| DC4-094 | No calibration claim is made in a domain with fewer than `dc4.min_calibration_n` resolved forecasts | 2 | MUST | R |
| DC4-095 | An ECE claim states N, the bins and the noise floor at that N (E4 or consistency resampling); “within `dc4.max_ece`” is claimed only when both the floor and the observed ECE are below it, otherwise the record says “calibration not established” | 3 | MUST | R |
| DC4-096 | Calibration is tracked per domain; a node outside every domain with a record treats its confidences as uncalibrated, shrinks them toward 0.5 in log-odds by the declared default slope, and says so | 3 | MUST | R |
| DC4-097 | Where a domain has at least `dc4.min_calibration_n` outcomes, reported confidences pass through the fitted recalibration map (E5); raw and calibrated values are both logged | 4 | MUST | R |
| DC4-098 | A calibration report gives resolution or sharpness beside calibration; no agent is rated well calibrated on calibration alone | 4 | MUST | R |
| DC4-099 | A load-bearing probability carries second-order uncertainty (n\_eff or an interval); two probabilities with equal mean and different n\_eff are never reported identically | 3 | MUST | R |
| DC4-100 | Reports to the requester use no unbanded hedge words (“possible”, “could”, “may”) for load-bearing claims; every likelihood word carries its number | 4 | MUST | R |
| DC4-101 | Before a load-bearing inference is accepted it is checked against the VII.6 modes its form allows, and each guard’s result is written to the inference record | 2 | MUST | V |
| DC4-102 | A hypothesis test records k, the number of analyses tried, and any significance claim is adjusted for k | 2 | MUST | R |
| DC4-103 | A unit selected for being extreme has its next value predicted by E9 before any cause is assigned for its change | 3 | MUST | R |
| DC4-104 | A conclusion drawn from survivors (shipped, published, successful) names the selection filter and corrects for it, or is downgraded to a lead | 3 | MUST | R |
| DC4-105 | A model judge’s verdict counts only if it survives order swap, length normalisation and removal of confidence words; a verdict that flips is void | 2 | MUST | V |
| DC4-106 | The agent MAY state a probability for a unique, unrepeatable event; uniqueness alone is never a reason to withhold a number, and the forecast joins the domain portfolio for scoring | 5 | MAY | R |
