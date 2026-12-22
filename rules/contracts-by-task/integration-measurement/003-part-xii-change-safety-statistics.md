## Part XII: Change-Safety Statistics

Promotion of a shadow, a canary or a deprecation is a statistical decision with a declared risk α; the formulas say how much evidence is enough and when it is not.

### XII.1 Shadow mode promotion (Integration Contract I-22)

DECLARED per change, recorded as shadow.promotion\_criteria: p\_max (highest acceptable mismatch rate), α (risk of promoting wrongly), and the observation window covering at least one full business cycle (M-V2).

**M-130 Promotion rule.** With n compared requests and m mismatches, compute the upper bound p\_U from M-04:

```latex
\text{promote} \iff p_U(m, n, \alpha) \le p_{max} \;\wedge\; \text{every mismatch class has an explanation}
```

**M-131 Evidence required with zero mismatches** (from M-05):

```latex
n_{min} = \left\lceil \frac{\ln \alpha}{\ln(1 - p_{max})} \right\rceil, \qquad t_{min} = \frac{n_{min}}{\lambda_{shadow}}
```

[MEA-003.01] λ\_shadow = measured rate of shadowed requests. If t\_min is longer than the observation window, extend the window; never lower p\_max to fit the schedule.

[MEA-003.02] Mismatches are evaluated per declared class (for example per decision type or per tenant tier) when the classes differ in risk; M-130 must hold in each class separately.

### XII.2 Canary comparison

DECLARED per release: δ\_max (largest acceptable increase in error rate), δ\_L (largest acceptable increase in the latency quantile), α, and the statistical power 1 − β.

**M-132 Error-rate gate.** Using M-07 (or an exact test when error counts are small):

```latex
\text{pass} \iff \Delta_U = (\hat{p}_{canary} - \hat{p}_{base}) + z_{1-\alpha}\sqrt{\frac{\hat{p}_c(1-\hat{p}_c)}{n_c} + \frac{\hat{p}_b(1-\hat{p}_b)}{n_b}} \le \delta_{max}
```

**M-133 Latency gate** (distribution-free, using M-02 on the canary and the empirical baseline quantile):

```latex
\text{pass} \iff x^{canary}_{(r_U)} \le \hat{Q}^{base}_q + \delta_L
```

**M-134 Canary sample size** to detect an increase δ\_max in error rate with power 1 − β (normal approximation; for rare errors use an exact power calculation):

```latex
n_{arm} \ge \frac{\big(z_{1-\alpha} + z_{1-\beta}\big)^2 \big(p_b(1-p_b) + p_c(1-p_c)\big)}{\delta_{max}^2}, \qquad p_c = p_b + \delta_{max}
```

p\_b is the baseline's measured error rate.

**M-135 Canary duration** at traffic share s:

```latex
t_{canary} = \max\left( \frac{n_{arm}}{s\, \lambda},\; T_{business\,cycle} \right)
```

A canary that ends before it has n\_arm requests has not passed; it has not been tested.

### XII.3 Deprecation windows (Integration Contract I-33, I-105)

**M-136 Zero-usage period.** A consumer that calls rarely looks like zero usage between calls. Over an observation window at least one business cycle long, let G\_c be the longest measured gap between consecutive calls of consumer c:

```latex
Z = \texttt{deprecation.zero\_usage\_period} \ge \max_{c} G_c
```

[MEA-003.03] Consumers that called the old version only once or never in the window are contacted directly; a measurement cannot prove they are gone.

**M-137 Minimum support window** after the new version is generally available, from each registered consumer's DOCUMENTED release cycle R\_c and MEASURED deploy lead time:

```latex
W_{support} = \texttt{deprecation.min\_support\_window} \ge \max_{c}\Big( R_c + Q_q(T_{deploy,c}) \Big)
```

**M-138 Brownout exposure.** A brownout of duration t\_b on the old version affects at most:

```latex
N_{affected} = \lambda_{old}\, t_b \le N_{affected,max}
```

N\_affected,max is DECLARED; t\_b is derived from it.

## Part XIII: Review, Exercise, Waiver and Retention Intervals

[MEA-003.04] Governance intervals are not calendar habits; each is the longest time a control can stay broken before someone must notice, tightened by how often past reviews actually found problems.

### XIII.1 Periodic reviews and game days

**M-140 Interval from tolerated undetected time.** T\_undet,max = DECLARED longest time the risk owner accepts a degraded control going unnoticed:

```latex
I \le T_{undet,max}
```

**M-141 Interval from measured finding rate.** If past reviews of this kind, run at interval I\_prev, produced k findings over m reviews, findings accumulate at rate φ. E\_max = DECLARED maximum number of unaddressed findings tolerated between reviews:

```latex
\varphi = \frac{k}{m\, I_{prev}}, \qquad I \le \frac{E_{max}}{\varphi}
```

**M-142 Applied interval.** The tighter of the two, and an immediate review after any trigger event (a MAJOR change to the integration, a vendor API version change, an incident involving it):

```latex
I = \min\left( T_{undet,max},\; \frac{E_{max}}{\varphi} \right)
```

This single rule produces review.integration\_interval, review.permission\_interval and gameday.interval, each from its own inputs. With no history (m = 0), only M-140 applies until the first reviews produce data.

### XIII.2 Unused permissions

**M-143 Removal threshold.** A permission is unused only if it has not been exercised for longer than its longest legitimate gap G\_perm, measured over a window of at least one business cycle (same reasoning as M-136):

```latex
t_{since\,last\,use} > G_{perm} \;\Longrightarrow\; \text{remove}
```

### XIII.3 Waivers and break-glass

**M-144 Waiver duration** for a rule class, from the measured time to fix violations of that class (T\_fix), and the DECLARED maximum risk-acceptance period T\_risk for that class:

```latex
\texttt{policy.waiver.max\_duration} = \min\big( Q_q(T_{fix}),\; T_{risk} \big), \qquad \texttt{max\_renewals} = \left\lfloor \frac{T_{risk}}{\texttt{max\_duration}} \right\rfloor - 1
```

**M-145 Break-glass follow-up deadline.** No longer than the tolerated undetected time of the control that was bypassed:

```latex
\texttt{policy.break\_glass.follow\_up\_deadline} \le T_{undet,max}(\text{bypassed control})
```

### XIII.4 Registry and evidence retention

**M-146 Retired registry entries and evidence.** Kept for as long as anything that could be asked about them still exists or is legally required:

```latex
\texttt{registry.retired\_retention} \ge \max\big( R_{audit,legal},\; \max_{\text{copies}} R_{data\,copy} \big)
```

R\_audit,legal is DOCUMENTED from the applicable regulation or contract; R\_data copy is each data copy's retention listed in the registry (Integration Contract I-75).

## Part XIV: Measurement Records and Recompute Triggers

Every parameter value in `integration-policy.yml` or `integrations.yml` is backed by a measurement record that lets CI recompute it; a value CI cannot reproduce from its record fails the build.

### XIV.1 Record schema (M-S1, MUST)

```yaml
# measurements/{integration-id}/{parameter}.yml
parameter: <key from Integration Contract Part 0.6 or Part XV of this document>
scope: <policy | integration-id | route | topic | projection>
formula: <M-xx>
value: <computed>                 # written by the pipeline, never by hand
unit: <s | s^-1 | B | minor-units | ratio>
rounding: <up | down>             # M-R4, with the reason
inputs:
  - symbol: <as written in the formula>
    kind: <MEASURED | DOCUMENTED | DECLARED>
    value: <number + unit>
    # MEASURED only
    query: <exact query or link to it>
    window: { start: <timestamp>, end: <timestamp>, resolution: <s> }
    sample_size: <n>
    checks: { M-03: <pass | fail>, M-08: <pass | fail>, M-V6: <pass | n/a> }
    # DOCUMENTED only
    source_url: <link>
    retrieved: <date>
    # DECLARED only
    adr: <link>
    owner: <team>
    decided: <date>
    tolerance: <relative change that triggers recompute (M-S3)>
validity_conditions:              # M-R3: each condition of the formula, with evidence
  - condition: <text from the formula>
    evidence: <link>
    holds: <true | false>
computed_at: <timestamp>
computed_by: <pipeline run id>
```

### XIV.2 Pipeline (M-S2, MUST)

```text
DECLARED / DOCUMENTED inputs ──┐
                               ├──► measurement pipeline (scheduled + on trigger)
MEASURED inputs (queries) ─────┘          │
                                          ├── 1  run queries over the declared windows
                                          ├── 2  run checks: M-03, M-08, M-V6, validity conditions
                                          │      └── any check fails ──► STOP: keep the old value, alert owner
                                          ├── 3  evaluate the formula, apply rounding (M-R4)
                                          ├── 4  write the record with value and evidence
                                          └── 5  open a PR that updates the parameter value
                                                 └── two-person rule applies (Integration Contract 0.5)
CI on every PR
├── recompute every changed parameter from its record
├── recomputed value ≠ declared value ──► FAIL
└── referenced parameter without a record ──► FAIL
```

### XIV.3 Recompute triggers (M-S3, MUST)

A parameter is recomputed when any of these happens:

```text
TRIGGER                                                         EXAMPLE OF INPUT AFFECTED
├── an input drifts beyond its tolerance ε_x:  |x_now − x_used| / x_used > ε_x
│                                                               latency quantile, peak rate, error rate
├── a dependency's version, plan or limits change               vendor API version, quota, SLA
├── our capacity changes                                        replica limits, instance type, pool size
├── a DECLARED input changes                                    SLO target, risk tolerance, max staleness
├── an incident shows the parameter was wrong                   timeout cut healthy calls, alert fired late
└── the review interval from M-142 elapses
```

Drift is monitored continuously for every MEASURED input; the drift check itself uses the M-06 interval, so noise does not trigger recomputation.

## Part XV: Structure Contract 4.0 Parameters

The Structure Contract still contains fixed numbers (three retry attempts, a 10% retry budget, a dual-publish window of two releases or 30 days, an ASK depth of 2). This part replaces each fixed value with its formula, or, where the number is a structural rule rather than a tuning value, gives the check that proves a design stays inside it.

### XV.1 Fixed values superseded by formulas

| Structure Contract rule | Fixed value in 3.0 | Replaced by |
| --- | --- | --- |
| R-01 retry rules | at most 3 attempts | a\* from M-55, subject to M-53 and M-56 |
| R-01 retry rules | retries ≤ 10% of calls | r from M-58 |
| R-01 decorator order | — | unchanged; per-layer values from M-42 (timeout), M-61 to M-63 (breaker), M-65 (bulkhead) |
| R-02 timeouts | none fixed | M-42, M-45, M-46 |
| X-07 event versions | dual-publish two releases or 30 days | M-153 |
| VII.2 migrations | lock\_timeout, statement\_timeout set | M-46, M-152 |
| VII.3 outbox | lag alert threshold | M-101 with declared T\_outbox,max |
| VII.4 inbox | retention exceeds redelivery window | M-107 |
| VII.8 caches | TTL mandatory | M-118, M-119 |
| VIII.2 tracing | head sampling by default | M-150 |
| X-08 projections | max\_staleness declared | verified by M-120 |

### XV.2 Observability volume

**M-150 Trace sampling rate** from a declared storage or cost budget V (bytes per second), measured spans per request k\_s and bytes per span β\_s:

```latex
s_{head} = \min\left(1,\; \frac{V - V_{tail}}{\lambda\, k_s\, \beta_s}\right)
```

V\_tail = measured volume of traces always kept (errors and slow requests). If V ≤ V\_tail, the budget cannot even hold error traces: raise V or reduce k\_s.

**M-151 Metric series cardinality.** For a metric with labels ℓ₁…ℓ\_m, each with measured distinct-value count |ℓ\_i|, the worst-case series count must fit the declared series budget N\_series:

```latex
\prod_{i=1}^{m} |\ell_i| \le N_{series}
```

[MEA-003.05] A label whose distinct count grows with users, requests or IDs fails this by construction and is forbidden as a metric label (Structure Contract O-01: bounded cardinality).

### XV.3 Migrations (expand / migrate / contract)

**M-152 Earliest contract release.** The old shape may be removed only after the backfill has finished and been verified. With N\_rows to backfill and the throttle from M-81:

```latex
T_{bf} = \frac{N_{rows}}{r_{backfill}}, \qquad t_{contract} \ge t_{expand} + T_{bf} + Q_q(T_{verify}) + W_{support}
```

W\_support from M-137 ensures every reader has moved before the column or field disappears.

### XV.4 Event version overlap

**M-153 Dual-publish window** for event version v → v+1 (replaces "two releases or 30 days"). It must cover every consumer's migration and every place an old-version event can still be replayed from:

```latex
W_{dual} \ge \max\Big( \max_{c \in \text{consumers}} W_{support,c},\;\; R_{topic} + R_{dlq} \Big)
```

W\_support,c from M-137, R\_topic = retention of the topic carrying version v, R\_dlq from M-108. Integration Contract I-154 then keeps v readable until all old events have left those stores.

### XV.5 Synchronous chains and fan-out

**M-154 ASK chain check.** The Structure Contract caps ASK depth at 2 as a structural rule; that cap stays. Every chain within it must still pass the availability floor (M-18) and the latency budget (M-41):

```latex
1 - \sum_{j=1}^{k} (1 - A_{L,j}) \ge S \quad\wedge\quad \sum_{j=1}^{k} Q_{q_j}(L_j) \le D \quad\wedge\quad \sum_{j=1}^{k}(1 - q_j) \le 1 - S_L
```

**M-155 Parallel fan-out of F calls** (Structure Contract III.5 bounds fan-out). The request waits for the slowest of F calls. By the union bound, with per-call latency quantile q\_call:

```latex
\Pr\Big[\max_{i \le F} L_i > Q_{q_{call}}(L)\Big] \le F\,(1 - q_{call}) \quad\Longrightarrow\quad q_{call} \ge 1 - \frac{1 - q_{route}}{F}
```

The offered load is λ·F. As F grows, the per-call quantile needed approaches 1; the declared maximum fan-out is the largest F for which Q\_(q\_call)(L) still fits the hop budget.

### XV.6 Ingress rate limits

**M-156 Coarse per-source limit** (middleware step 5). It must not block legitimate sources and must not let one source take more than its share. With measured legitimate per-source peak rates and the fair share from M-79:

```latex
Q_{q}\big(\lambda_{source}^{legit}\big) \le r_{source} \le a_{source}^{fair}
```

If the left side exceeds the right side, legitimate heavy sources exceed their fair share: they need their own declared weight (M-79), not a looser global limit.

### XV.7 Lifecycle timing

**M-157 Stop deadline** of a lifecycle (Structure Contract L-04). It must allow in-flight work to finish and offsets to commit, and must fit within the orchestrator's termination grace period T\_grace (DOCUMENTED from the deployment configuration) minus any pre-stop delay:

```latex
Q_q(T_{inflight}) + Q_q(T_{commit}) \;\le\; T_{stop} \;\le\; T_{grace} - T_{prestop}
```

If the left side exceeds the right, raise T\_grace or reduce in-flight work per instance (smaller batches).

**M-158 Leader lease** for singleton lifecycles (schedulers). The lease must survive a slow renewal and clock drift; failover takes up to one lease duration:

```latex
T_{lease} \ge T_{renew} + Q_q(t_{renew\,call}) + \delta_{clock} + Q_q(t_{pause}), \qquad T_{failover} \le T_{lease}
```

[MEA-003.06] t\_pause = measured longest process pause (garbage collection, CPU throttling). Leases do not prevent split brain on their own; fencing tokens are still required (Integration Contract I-150).

## Appendix: Parameter Index and Declared Inputs

Every parameter key used by either contract maps to a formula here, and every policy decision those formulas need is listed once, so nothing is left to be guessed.

### A.1 Parameter → formula

| Parameter key | Contract reference | Formula |
| --- | --- | --- |
| route.deadline, budget.{hop} | Integration 0.6, IX.5 | M-40, M-41 |
| timeout.connect, timeout.request | Integration I-04; Structure R-02 | M-42, M-43, M-45 |
| statement\_timeout, lock\_timeout | Structure VII.2 | M-46 |
| retry.max\_attempts | Integration I-14; Structure R-01 | M-53, M-55, M-56 |
| retry.backoff (β₀, β\_max) | Integration I-14 | M-54, M-56 |
| retry.budget\_ratio | Integration I-14; Structure R-01 | M-58 |
| hedge delay, hedge budget | Integration III.5 | M-47 |
| breaker threshold, window, open time, probes | Structure R-01 | M-60 to M-63 |
| bulkhead limit | Integration IX.3 | M-64 to M-66 |
| connection pool size | Integration VI.8 | M-67, M-68 |
| instance count, headroom | Integration XI.1 (load tests) | M-70 to M-73 |
| limits.rps, limits.burst | Integration I-13, I-44 | M-76, M-77, M-78 |
| limits.tenant\_share | Integration I-157 | M-79, M-80 |
| backfill and replay rate | Integration I-73 | M-81 |
| quota.alert\_thresholds, budget.alert\_thresholds | Integration I-44 | M-90 to M-93 |
| budget.monthly, per-operation call cap | Integration I-44 | M-94 to M-97 |
| outbox lag limit | Structure VII.3 | M-101 |
| drain rate, recovery lag | Integration IX.6 | M-102 to M-104 |
| partition count | Integration I-181 | M-105, M-106 |
| inbox.retention | Structure VII.4 | M-107 |
| dlq.retention | Integration I-154 | M-108 |
| vendor.idempotency\_key\_lifetime, our idempotency store | Integration I-43; Structure VI.1 | M-109 |
| polling interval | Integration I-45 | M-110 |
| reconciliation interval | Integration I-45 | M-111 |
| webhook.timestamp\_tolerance | Integration I-51 | M-112 |
| clock.max\_drift | Integration I-161 | M-113 |
| token refresh time | Integration VIII.2 | M-114 |
| secret.rotation\_overlap | Integration I-83, I-149 | M-115 |
| connection max lifetime | Integration I-149 | M-116 |
| certificate.expiry\_alert\_lead\_times | Integration I-148 | M-117 |
| cache TTL | Structure VII.8 | M-118, M-119 |
| cache.last\_known\_good\_max\_age | Integration I-172 | M-119a |
| max\_staleness (projections) | Structure X-08 | M-120 |
| rpo, rto | Integration I-175 | M-121 to M-123 |
| saga.deadline, saga.step\_deadline | Integration I-151 | M-124 |
| identifier length | Integration I-43 | M-125 |
| slo.success, slo.latency | Integration I-121 | M-10 to M-16a, M-29, M-30 |
| burn-rate alert thresholds and windows | Integration I-121 | M-23 to M-28 |
| shadow.promotion\_criteria | Integration I-22 | M-130, M-131 |
| canary gates and duration | Integration X.5 | M-132 to M-135 |
| deprecation.zero\_usage\_period | Integration I-33, I-105 | M-136 |
| deprecation.min\_support\_window | Integration I-33 | M-137 |
| brownout duration | Integration X.6 | M-138 |
| review.integration\_interval, review.permission\_interval, gameday.interval | Integration I-82, I-114, I-124 | M-140 to M-142 |
| unused-permission threshold | Integration I-82 | M-143 |
| policy.waiver.max\_duration, max\_renewals | Integration 0.5 | M-144 |
| policy.break\_glass.follow\_up\_deadline | Integration 0.5 | M-145 |
| registry.retired\_retention | Integration I-131 | M-146 |
| trace sampling rate | Structure VIII.2 | M-150 |
| metric label set | Structure VIII.2 | M-151 |
| earliest contract release of a migration | Structure VII.2 | M-152 |
| event dual-publish window | Structure X-07 | M-153 |
| ASK chain validity | Structure X-06 | M-154 |
| maximum fan-out | Structure III.5 | M-155 |
| per-source ingress limit | Structure VI.1 | M-156 |
| lifecycle stop deadline | Structure L-04 | M-157 |
| leader lease duration | Structure L-04 | M-158 |
| broker.max\_message\_bytes, k8s.max\_object\_bytes | Integration I-180, I-166 | read from configuration; no formula |

### A.2 Declared inputs register

These are the only values the organization chooses; everything else is measured, documented or computed. Each needs an ADR, an owner and a date (M-R2).

| Declared input | Meaning | Used by |
| --- | --- | --- |
| S, S\_L, T (latency target) | Availability and latency SLO targets per route | M-16, M-20 to M-29, M-41 |
| u\_i | Share of the unavailability budget given to dependency i | M-16a |
| u\_t | Error share a timeout may cause | M-42 |
| q, q\_s, q\_r, q\_c, q\_h | Quantiles used for budgets, gates, recovery, concurrency, hedging | Parts IV to VI |
| α, α\_trip, α\_close, β | Accepted risks of a wrong decision, false trip, false close; power | M-02, M-04, M-61, M-63, M-130 to M-135 |
| k, k\_min | Minimum tail observations; minimum bad requests in an error budget | M-03, M-22 |
| ε, ε\_x | Stationarity tolerance; drift tolerance per input | M-08, M-17, M-S3 |
| P, f\_alert, w\_L, k (windows) | SLO period, alert budget fractions and windows | M-24 to M-28 |
| t\_det | Maximum time to detect a failing dependency | M-28, M-60 |
| r\_s,min | Minimum retry recovery rate worth retrying for | M-53 |
| g | Traffic growth over the planning horizon (from trend) | M-72, M-105 |
| w\_t | Tenant weights | M-79 |
| J\_min | Minimum fairness index | M-80 |
| C\_max,op | Maximum cost of one logical operation | M-97 |
| T\_outbox,max | Maximum outbox lag (compliance for audit events) | M-101 |
| S\_max, max\_staleness | Business tolerance for stale data, per data type and projection | M-110, M-118, M-120 |
| T\_undetected,max | Longest tolerated undetected discrepancy or broken control | M-111, M-140, M-145 |
| τ\_exposure,max | Longest tolerated replay exposure | M-112 |
| rpo, rto | Recovery objectives | M-121, M-123 |
| f\_false\_timeout | Tolerated fraction of healthy sagas wrongly timed out | M-124 |
| p\_max (collisions) | Tolerated identifier collision probability | M-125 |
| p\_max, δ\_max, δ\_L | Shadow mismatch limit; canary error and latency limits | M-130 to M-133 |
| N\_affected,max | Calls a brownout may affect | M-138 |
| E\_max | Unaddressed findings tolerated between reviews | M-141 |
| T\_risk | Maximum risk-acceptance period per rule class | M-144 |
| V, N\_series | Trace volume budget; metric series budget | M-150, M-151 |
| precision of histogram buckets | Relative bucket width for quantiles in use | Part 0.4 |

### A.3 Symbol glossary

Symbols are defined in Part 0.1. Subscripts name the thing measured (L\_j is the latency of hop j; λ\_dep is the arrival rate at a dependency). A symbol with subscript L (A\_L) is a lower confidence bound; with subscript U (p\_U) an upper confidence bound; with a hat (Â, Q̂) a point estimate from data.
