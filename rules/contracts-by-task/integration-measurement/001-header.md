# Integration Measurement Contract v1.0

Nov 29, 2026 · @Chief

## Header and Rules of Derivation

Every parameter the Integration Contract requires (Part 0.6) is computed from measured or declared inputs by a formula in this document; no parameter value may be chosen by intuition, copied from another system, or taken from a vendor's "typical" value.

```yaml
---
agent_role: "Measurement Authority for integration parameters"
trigger: "ON_PARAMETER_DECLARATION | ON_PARAMETER_REVIEW | ON_MEASUREMENT_CHANGE"
scope: "Every parameter referenced by Integration Contract 1.1 Part 0.6 and Structure Contract 4.0"
mode: "Zero-compromise. A value without formula ID, inputs and sources fails CI"
contract_version: "1.0.0"
companions: ["Package & Feature Structure Contract 4.0.0", "Integration Contract 1.1.0"]
---
```

### The six rules of derivation (M-R1 to M-R6, MUST)

```text
M-R1  Every parameter value = f(inputs), where f is a formula ID from this document.
M-R2  Every input is exactly one of:
      ├── MEASURED   from production or load-test data, with window, sample size and query
      ├── DOCUMENTED from a vendor page, contract or regulation, with link
      └── DECLARED   a policy choice (a target, a risk tolerance), with ADR link, owner, date
M-R3  A formula's validity conditions (listed under each formula) are checked and recorded.
      A condition that does not hold ──► the formula is not used ──► measure directly instead.
M-R4  Rounding always moves toward safety:
      timeouts, limits, concurrency caps ──► round DOWN when exceeding them causes harm
      retention, lead times, overlaps    ──► round UP
M-R5  Units are explicit and checked (Part 0.2). A dimensionally inconsistent formula is a defect.
M-R6  A derived value is recomputed when any input changes beyond its declared tolerance (Part XIV).
```

### What "no assumption" means here

[MEA-001.01] No formula is assumption-free: queueing models assume arrival patterns, independence formulas assume independence. This contract never hides that. Each formula lists its validity conditions, and M-R3 forces you to either verify them on your data or replace the model with direct measurement. Policy targets (an SLO, an acceptable risk) are not assumptions either; they are DECLARED inputs with an owner, a reason and a date.

## Part 0: Notation, Units and Valid Measurement

A formula is only as good as its inputs; this part fixes the notation and defines what makes a measurement admissible as an input.

### 0.1 Notation

| Symbol | Meaning |
| --- | --- |
| λ | Arrival rate (requests or events per second) |
| μ | Service rate of one server, worker, partition or consumer (per second) |
| c | Number of parallel servers, workers or connections |
| ρ | Utilization, λ / (c·μ) |
| L | Latency random variable (seconds), measured at our adapter |
| Q\_q(X) | The q-quantile of X (for example Q\_0.99(L) = p99 latency) |
| E\[X\] | Expected value (mean) of X |
| p | Probability of failure of one attempt |
| a | Maximum attempts (1 = no retry) |
| A | Availability, as a fraction of successful requests |
| S | SLO target, as a fraction (declared) |
| D | Deadline of a route (seconds) |
| W | Time spent in a system (wait + service) |
| n | Sample size |
| α | Accepted probability of a wrong conclusion (declared risk) |
| τ | A time tolerance (clock, signature window) |
| ⌈x⌉, ⌊x⌋ | Round up, round down (M-R4) |

### 0.2 Units (M-R5)

| Quantity | Unit | Never mixed with |
| --- | --- | --- |
| Time, latency, deadlines | seconds (s) | milliseconds in the same formula |
| Rates | per second (s⁻¹) | per minute, per hour |
| Sizes | bytes (B) | bits, KB vs KiB ambiguity |
| Money | integer minor units + currency (Integration Contract I-140) | floats |
| Fractions and probabilities | dimensionless, 0 to 1 | percentages inside formulas |

Convert at the input boundary, once. Percentages appear only in human-facing text.

### 0.3 Admissible measurements (M-V1 to M-V8, MUST)

```text
M-V1  WHERE   latency and errors are measured at OUR adapter (client side), not taken from
              the dependency's own dashboards; both MAY be shown, only ours feeds formulas
M-V2  WINDOW  every measurement records start, end and resolution; windows cover at least
              one full business cycle of the integration (declared: daily, weekly, monthly)
M-V3  PEAK    rates used for capacity are peak quantiles over the window, never averages:
              λ_peak = Q_q(λ measured per interval), q and interval declared
M-V4  SAMPLE  sample size meets Part I.3 for the quantile or proportion being estimated
M-V5  NO TRIM outliers are never removed; a measurement artifact is fixed at the source
              and the window is re-measured
M-V6  OPEN    load tests record latency from the INTENDED send time, not the actual send
      LOOP    time, so a stalled generator cannot hide queueing (coordinated omission)
M-V7  STABLE  the input is stationary over the window: the quantile of the first half and
              the second half differ by less than a declared tolerance; otherwise split the
              window and use the worse half
M-V8  STORED  the query, the raw data location and its retention are recorded (Part XIV)
```

### 0.4 Histogram resolution

Quantiles computed from bucketed histograms are only as precise as the bucket containing them. The reported quantile lies somewhere in its bucket:

```latex
Q_q(L) \in [\,b_{k-1},\; b_k\,] \quad \text{where bucket } k \text{ contains the } q\text{-th fraction of observations}
```

[MEA-001.02] Rule: for every quantile that feeds a formula, use the upper bound b\_k when the derived parameter must cover the latency (timeouts, budgets), and the lower bound b\_(k−1) when it must stay below it (alert thresholds on speed). Bucket boundaries are chosen so that relative width (b\_k − b\_(k−1)) / b\_k is below the declared precision for the quantiles in use.

## Part I: Statistics Toolkit

Eight formulas turn raw measurements into defensible inputs: quantiles with confidence bounds, proportions with confidence bounds, and the sample sizes each needs.

### I.1 Quantiles

**M-01 Empirical quantile.** For n sorted observations x₍₁₎ ≤ … ≤ x₍ₙ₎:

```latex
\hat{Q}_q = x_{(\lceil n q \rceil)}
```

**M-02 Distribution-free upper confidence bound on a quantile.** The true Q\_q lies below x₍ᵣ₎ with confidence at least 1 − α, where r is the smallest rank satisfying the binomial condition. No distributional assumption is needed.

```latex
r_U = \min\Big\{ r : \Pr\big[\mathrm{Bin}(n, q) \le r - 1\big] \ge 1 - \alpha \Big\}, \qquad Q_q \le x_{(r_U)} \text{ with confidence } 1-\alpha
```

Normal approximation, usable only when n·q·(1 − q) is large enough that the binomial is close to normal (check against the exact rank; M-R3):

```latex
r_U \approx \Big\lceil n q + z_{1-\alpha}\sqrt{n q (1-q)} \Big\rceil
```

If r\_U > n, the sample cannot bound that quantile: collect more data (M-03).

**M-03 Minimum sample for a tail quantile.** To have at least k observations beyond the q-quantile (k declared, the number of tail points you require to trust it):

```latex
n \ge \frac{k}{1 - q}
```

### I.2 Proportions (error rates, mismatch rates)

**M-04 Exact upper confidence bound (Clopper–Pearson).** With m failures in n trials, B⁻¹ the inverse regularized incomplete beta function:

```latex
p_U = B^{-1}\big(1-\alpha;\; m+1,\; n-m\big)
```

Special case m = 0:

```latex
p_U = 1 - \alpha^{1/n} \;\approx\; \frac{-\ln \alpha}{n}
```

**M-05 Sample size to demonstrate a rate below a limit, with zero failures observed.** p\_max and α declared:

```latex
n \ge \frac{\ln \alpha}{\ln(1 - p_{max})}
```

If one or more failures occur, M-05 no longer applies; evaluate M-04 with the observed m.

**M-06 Wilson interval** (for dashboards and monitoring, where a two-sided interval is wanted). With p̂ = m/n and z = z\_(1−α/2):

```latex
\frac{\hat{p} + \frac{z^2}{2n} \pm z\sqrt{\frac{\hat{p}(1-\hat{p})}{n} + \frac{z^2}{4n^2}}}{1 + \frac{z^2}{n}}
```

**M-07 Difference of two proportions** (canary versus baseline). Upper bound on how much worse the canary's rate p₁ is than the baseline's p₂:

```latex
\Delta_U = (\hat{p}_1 - \hat{p}_2) + z_{1-\alpha}\sqrt{\frac{\hat{p}_1(1-\hat{p}_1)}{n_1} + \frac{\hat{p}_2(1-\hat{p}_2)}{n_2}}
```

[MEA-001.03] Validity (M-R3): each of n₁p̂₁, n₁(1 − p̂₁), n₂p̂₂, n₂(1 − p̂₂) must be large enough for the normal approximation. When any count is small (rare errors are the usual case), use an exact test (Fisher's exact test or an exact binomial bound on each arm) instead.

### I.3 Stationarity

**M-08 Window stability check** (implements M-V7). Split the window into halves h₁, h₂; ε declared:

```latex
\frac{\big|\,\hat{Q}_q(h_1) - \hat{Q}_q(h_2)\,\big|}{\hat{Q}_q(h_1 \cup h_2)} \le \varepsilon
```

[MEA-001.04] Fail ──► the input is not stationary ──► use max(Q̂\_q(h₁), Q̂\_q(h₂)) for parameters that must cover the value, and record the instability.

## Part II: Availability Composition

Availability of a route is bounded by its dependencies; this part gives bounds that hold without any independence assumption, and the tighter formulas that may be used only after independence is measured.

### II.1 Measuring availability

**M-10 Request-based availability** over a window, with good = requests that met their SLO definition (success and within latency target):

```latex
\hat{A} = \frac{N_{good}}{N_{total}}, \qquad A_L = 1 - p_U \text{ with } p_U \text{ from M-04 using } m = N_{total} - N_{good}
```

[MEA-001.05] Planning formulas use the lower bound A\_L, never Â (M-R4).

### II.2 Serial dependencies (all must succeed)

**M-11 Assumption-free bounds** (union bound and minimum; hold for any correlation between failures):

```latex
\max\Big(0,\; 1 - \sum_{i=1}^{n} (1 - A_i)\Big) \;\le\; A_{serial} \;\le\; \min_i A_i
```

**M-12 Independent failures** (use only when M-17 confirms independence):

```latex
A_{serial} = \prod_{i=1}^{n} A_i
```

### II.3 Redundant dependencies (any one suffices)

**M-13 Assumption-free lower bound**, and the independent form:

```latex
A_{redundant} \ge \max_i A_i \qquad\qquad A_{redundant}^{indep} = 1 - \prod_{i=1}^{n} (1 - A_i)
```

Redundancy that shares a failure cause (same region, same vendor, same credentials, same DNS) gains nothing beyond max A\_i until independence is measured.

### II.4 Fallbacks and degraded modes

**M-14 Primary with fallback.** c = fraction of primary failures for which the fallback applies (measured), A\_(f|p̄) = availability of the fallback **measured during primary failures** (conditional, because failures correlate):

```latex
A_{eff} = A_p + (1 - A_p)\, c\, A_{f \mid \bar{p}}
```

**M-15 User-visible availability with a degradation mode.** d = fraction of requests during dependency failure that the degraded mode serves acceptably (measured in game days, Integration Contract I-114):

```latex
A_{user} = A + (1 - A)\, d
```

### II.5 Feasibility and budget allocation

**M-16 Feasibility of a route SLO S.** A route with own availability A₀ and serial dependencies A₁…Aₙ can only promise S if the assumption-free lower bound reaches it:

```latex
1 - \sum_{i=0}^{n} (1 - A_{L,i}) \;\ge\; S
```

Fail ──► the SLO is infeasible as designed ──► remove synchronous dependencies (TELL instead of ASK), add a measured fallback (M-14), or declare a lower S.

**M-16a Unavailability budget allocation.** Split the route's budget 1 − S into per-dependency allowances u\_i (declared), which then become each dependency's required availability:

```latex
\sum_{i=0}^{n} u_i \le 1 - S, \qquad A_{required,i} = 1 - u_i
```

### II.6 Checking independence

**M-17 Joint failure test.** Over aligned time intervals, compare the measured probability that both dependencies fail with the product of their individual failure probabilities:

```latex
\hat{P}(F_i \cap F_j) \;\le\; \hat{P}(F_i)\,\hat{P}(F_j)\,(1 + \varepsilon)
```

[MEA-001.06] ε declared. If the joint rate exceeds the product beyond ε, failures are correlated: M-12 and the independent form of M-13 are forbidden for that pair.

### II.7 Synchronous chain depth

**M-18 Ceiling of an ASK chain.** Each synchronous hop multiplies exposure. For a chain of k hops whose lower-bound availabilities are A\_L,1…A\_L,k, the assumption-free floor is:

```latex
A_{chain} \ge 1 - \sum_{j=1}^{k} (1 - A_{L,j})
```

This is the quantitative reason for the Structure Contract's ASK depth limit (X-06) and for Integration Contract I-17: each removed hop removes one term from the sum.

## Part III: SLOs, Error Budgets and Burn-Rate Alerts

[MEA-001.07] An SLO is a DECLARED target; everything derived from it (error budget, alert thresholds, detection time, time to exhaustion) is computed, never chosen.

### III.1 Error budget

**M-20 Budget in requests** over the SLO period P with N\_P requests (forecast from measured traffic, M-V3):

```latex
B = (1 - S)\, N_P
```

**M-21 Budget consumed so far** with N\_bad bad requests since the period began:

```latex
f_{used} = \frac{N_{bad}}{B}
```

**M-22 Minimum traffic for a request-based SLO.** If the budget is smaller than k\_min requests (declared: the smallest count of bad requests that should be allowed before the SLO is breached), one incident spends the whole budget and the SLO is meaningless:

```latex
(1 - S)\, N_P \ge k_{min}
```

Fail ──► the route is low-traffic ──► add synthetic probes to raise N\_P, lengthen P, or evaluate with M-04 confidence bounds instead of a raw ratio.

### III.2 Burn rate

**M-23 Burn rate** over a window w, with ê\_w the measured bad-request fraction in that window:

```latex
b_w = \frac{\hat{e}_w}{1 - S}
```

b = 1 spends exactly the budget over the period; b > 1 spends it early.

**M-24 Fraction of the period budget consumed** by burning at rate b for duration t:

```latex
f = \frac{b\, t}{P}
```

**M-25 Time to exhaustion** at the current burn rate:

```latex
T_{exh} = \frac{(1 - f_{used})\, P}{b}
```

### III.3 Alert thresholds

**M-26 Burn-rate threshold for an alert.** Declare the budget fraction f\_alert that may be consumed within window w before someone must act. The alert fires when the burn rate over w exceeds:

```latex
b_{alert} = \frac{f_{alert}\, P}{w}
```

**M-27 Multi-window rule.** Each alert evaluates a long window w\_L and a short window w\_S = w\_L / k (k declared); both must exceed b\_alert. The long window prevents noise; the short window makes the alert stop quickly after recovery.

```latex
\text{fire} \iff b_{w_L} \ge b_{alert} \;\wedge\; b_{w_S} \ge b_{alert}
```

Each SLO declares at least two alert tiers (a fast, paging tier and a slow, ticket tier), each with its own (f\_alert, w\_L, k).

**M-28 Detection time.** For a sudden, sustained bad fraction e starting from zero, a sliding window of length w reaches the threshold error fraction e\_th = b\_alert (1 − S) after:

```latex
t_{detect} = w\, \frac{e_{th}}{e} \quad (e \ge e_{th}), \qquad \text{budget spent before detection} = \frac{e\, t_{detect}}{(1-S)\, P}
```

Verify for e = 1 (full outage) that t\_detect meets the declared maximum detection time; otherwise shorten w or raise f\_alert.

### III.4 Latency SLOs

**M-29 Latency SLO as a proportion.** Declare target latency T and target fraction S\_L. A request is good when L ≤ T:

```latex
\hat{A}_{lat} = \frac{\#\{L_i \le T\}}{n} \ge S_L
```

[MEA-001.08] This feeds M-20 to M-28 unchanged. Latency SLOs are never stated as averages.

### III.5 Dependency SLOs against vendor SLAs

**M-30 Gap check.** For each dependency, compare the required availability from M-16a with the vendor's contracted SLA A\_SLA (DOCUMENTED) and the measured A\_L:

```latex
\text{gap}_i = A_{required,i} - \min(A_{SLA,i},\, A_{L,i})
```

[MEA-001.09] gap\_i > 0 ──► the dependency cannot carry its share ──► the integration's degradation mode or fallback must cover the gap (M-14, M-15), proven by measurement.

## Part IV: Deadlines, Timeouts and Hedging

Every timeout is derived from a measured latency quantile and the route's declared deadline, and every layer's timeout is strictly shorter than the layer that calls it.

### IV.1 Route deadline budget

**M-40 Budget inequality.** For hops executed one after another, and for parallel branches (critical path):

```latex
\sum_{j \in \text{sequence}} b_j \le D \qquad\qquad b_{parallel} = \max_{k \in \text{branches}} b_k
```

**M-41 Choosing per-hop budgets without a distributional assumption.** Give hop j the budget b\_j = Q\_(q\_j)(L\_j), the measured q\_j-quantile of its latency (upper histogram bound, Part 0.4). By the union bound, the probability that any hop exceeds its budget is at most the sum of the tail fractions, whatever the correlation between hops:

```latex
\Pr\Big[\exists j : L_j > Q_{q_j}(L_j)\Big] \le \sum_j (1 - q_j)
```

So the route's latency SLO S\_L is met by budgets when:

```latex
\sum_j (1 - q_j) \le 1 - S_L \quad\text{and}\quad \sum_j Q_{q_j}(L_j) \le D
```

If no choice of q\_j satisfies both, the route is infeasible as designed: remove a hop, make it asynchronous, or declare a longer D.

### IV.2 Per-attempt timeout

**M-42 Timeout from the latency distribution.** A timeout t cuts every call slower than t, so its truncation rate is the measured fraction above t. Declare the error share u\_t the timeout may cause (part of the error budget, M-16a):

```latex
t_{attempt} = \min\Big( Q_{1-u_t}(L),\; D_{rem} \Big), \qquad \text{truncation rate} = 1 - F_L(t_{attempt}) \le u_t
```

F\_L is the measured cumulative distribution of latency. Validity (M-R3): measured on successful and failed calls alike, under representative load.

**M-43 Start-attempt gate.** An attempt starts only if the remaining deadline covers the dependency's latency at a declared quantile q\_s; otherwise it fails fast:

```latex
D_{rem} \ge Q_{q_s}(L)
```

### IV.3 Propagation and nesting

**M-44 Deadline passed to a callee.** Subtract our own remaining work and the measured transit time in both directions:

```latex
D_{callee} = D_{rem} - Q_{q}(t_{self}) - Q_{q}(t_{out}) - Q_{q}(t_{return})
```

**M-45 Strictly nested timeouts.** For layers from outer (1) to inner (m), with o\_k the measured overhead between layers k and k+1:

```latex
t_k > t_{k+1} + Q_q(o_k) \quad \text{for all } k
```

Violation ──► the outer layer gives up while inner work continues: orphaned work, duplicate effects on retry.

**M-46 Database timeouts inside a service hop** (Structure Contract VII.2):

```latex
\text{lock\_timeout} < \text{statement\_timeout} < b_{service} - Q_q(t_{non\text{-}db})
```

### IV.4 Hedging (idempotent reads only)

**M-47 Hedge delay and its cost.** Send a second request after delay h = Q\_(q\_h)(L). The expected extra load is the fraction of requests still running at h:

```latex
\text{extra load} = \Pr[L > h] = 1 - q_h \le r_{hedge}
```

r\_hedge is the declared hedging budget, counted inside the retry budget (M-58). The latency benefit is measured, not computed: hedged and unhedged latency quantiles are compared on live traffic before hedging is enabled, because the formula min(L₁, h + L₂) only describes the benefit when the two attempts' latencies are independent, which a shared backend rarely guarantees.

## Part V: Retries, Backoff and Amplification

The number of attempts, the backoff schedule and the retry budget are all derived from three measurements: per-attempt latency, the duration of transient failures, and the dependency's capacity.

### V.1 Amplification

**M-50 Worst-case amplification across layers.** If layers 1…m each make up to a\_k attempts, one user request can produce up to:

```latex
N_{max} = \prod_{k=1}^{m} a_k
```

This is why immediate retries are allowed in one layer only (Structure Contract R-01, Integration Contract I-14): with that rule N\_max = a. Engine re-dispatch (Harmonization H-40) multiplies it and is capped by `retry.amplification_cap`.

**M-51 Expected attempts in one layer.** With per-attempt failure probability p, independent across attempts:

```latex
E[N] = \sum_{k=0}^{a-1} p^k = \frac{1 - p^a}{1 - p}
```

Assumption-free bounds: 1 ≤ N ≤ a. During an outage p → 1 and E\[N\] → a: the dependency receives a times its normal load exactly when it is least able to handle it.

**M-52 Load offered to the dependency:**

```latex
\lambda_{dep} = \lambda\, E[N] \;\le\; \lambda\, a
```

### V.2 Are retries worth it?

**M-53 Retry recovery rate** (measured, no independence assumption). Of the calls that failed their first attempt and were retried, the fraction that eventually succeeded:

```latex
r_s = \frac{\#\{\text{retried calls that succeeded}\}}{\#\{\text{retried calls}\}}
```

If the upper confidence bound of r\_s (M-04 applied to successes) is below the declared minimum r\_s,min, retries are not recovering anything: set a = 1 and rely on the degradation mode or queue-for-later.

### V.3 Schedule

**M-54 Full-jitter exponential backoff.** Before attempt k+1 (k ≥ 1), wait a uniformly random time up to the capped exponential (base β₀ and cap β\_max declared, derived in M-56):

```latex
\delta_k \sim \mathcal{U}\big(0,\; \min(\beta_{max},\; \beta_0\, 2^{k-1})\big), \qquad E[\delta_k] = \tfrac{1}{2}\min(\beta_{max},\; \beta_0\, 2^{k-1})
```

**M-55 Maximum attempts from the time budget.** The worst case (every attempt times out, every wait is maximal) must fit the vendor-hop budget b\_vendor from M-41:

```latex
a^{*} = \max\Big\{ a : a\, t_{attempt} + \sum_{k=1}^{a-1} \min(\beta_{max},\, \beta_0\, 2^{k-1}) \le b_{vendor} \Big\}
```

**M-56 Backoff base from measured transient-failure duration.** Let T\_r be the measured duration of transient failure episodes (from first failure to first success). Retries help only if the total waiting time covers the declared quantile q\_r of T\_r within a\*:

```latex
\sum_{k=1}^{a^{*}-1} \min(\beta_{max},\, \beta_0\, 2^{k-1}) \ge Q_{q_r}(T_r)
```

If no β₀ satisfies both M-55 and M-56, the transient failures outlast the request: synchronous retry cannot help, so the operation is queued (Integration Contract IX.1 queue mode) instead.

**M-57 Server-directed delay.** When the dependency returns Retry-After R:

```latex
t_{next} = t_{now} + \max(\delta_k,\, R), \qquad R > D_{rem} \;\Rightarrow\; \text{stop and queue, never wait past the deadline}
```

### V.4 Retry budget

**M-58 Budget ratio from dependency capacity.** Retries may not exceed a fraction r of first attempts over a rolling window. The offered load is then bounded regardless of failure rate:

```latex
\lambda_{dep} \le (1 + r)\, \lambda
```

Choose r from the capacity or quota share C\_dep available to this caller (DOCUMENTED or MEASURED) and the measured peak λ\_peak:

```latex
r \le \frac{C_{dep}}{\lambda_{peak}} - 1 \qquad (\text{if the right side} < 0 \text{, the caller exceeds its share even without retries: fix capacity first})
```

Hedging (M-47) consumes the same budget: r\_hedge + r\_retry ≤ r.

