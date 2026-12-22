## Part VI: Circuit Breakers, Bulkheads and Pools

[MEA-002.01] Breaker thresholds are set so a healthy dependency almost never trips them and a failing one is detected within a declared time; concurrency limits are derived from arrival rate and latency, and capped by what the dependency and the process can hold.

### VI.1 Circuit breaker

[MEA-002.02] Inputs: p₀ = measured failure rate of the healthy dependency (upper bound from M-04), λ\_min = lowest measured traffic rate in which the breaker must still work, t\_det = declared maximum detection time, α\_trip = declared acceptable false-trip probability per window.

**M-60 Minimum request volume** before the breaker may decide. The window must contain enough calls:

```latex
N_{min} \le \lambda_{min}\, t_{det}
```

If N\_min computed by M-61 exceeds λ\_min · t\_det, the breaker cannot meet t\_det at low traffic: lengthen t\_det for that traffic band or detect with synthetic probes.

**M-61 Trip threshold θ** (fraction of failed calls in the window). Choose the smallest θ for which a healthy dependency trips with probability at most α\_trip:

```latex
\theta = \min\Big\{ \theta' : \Pr\big[\mathrm{Bin}(N_{min}, p_0) \ge \lceil \theta' N_{min} \rceil\big] \le \alpha_{trip} \Big\}
```

Normal approximation (only when N\_min·p₀ is large enough; otherwise use the exact form above):

```latex
\theta \approx p_0 + z_{1-\alpha_{trip}} \sqrt{\frac{p_0 (1 - p_0)}{N_{min}}}
```

Throttling responses are excluded from the failure count (Integration Contract IV.5).

**M-62 Open duration.** Probing before the dependency can recover only adds load. Use the measured transient-failure duration T\_r (same input as M-56):

```latex
t_{open} \ge Q_{q_r}(T_r)
```

**M-63 Half-open probe count.** Close the breaker only if n\_probe consecutive probes succeed. A dependency still failing at rate θ passes all probes with probability (1 − θ)^n\_probe; require that to be at most α\_close (declared):

```latex
n_{probe} \ge \frac{\ln \alpha_{close}}{\ln(1 - \theta)}
```

### VI.2 Bulkhead (concurrency limit per dependency)

**M-64 Little's law** (holds for any stable system, no distributional assumption): mean in-flight calls equal arrival rate times mean time in the system:

```latex
E[C] = \lambda\, E[W]
```

**M-65 Limit from measured concurrency.** Sizing by the mean starves peaks, so the limit uses the measured q\_c-quantile of in-flight calls at peak, bounded by what can possibly be in flight under the timeout:

```latex
C_{limit} = \min\Big( Q_{q_c}(C_{measured}),\; N_{arrivals}(t_{attempt})_{max},\; C_{dep\,share} \Big)
```

N\_arrivals(t)\_max is the measured maximum number of arrivals in any interval of length t\_attempt (no call can be in flight longer than its timeout). C\_dep share is the concurrency the dependency grants this caller (DOCUMENTED or agreed).

**M-66 Process capacity.** All bulkheads together fit what the process can hold (threads, file descriptors, memory per in-flight call m\_k, all measured):

```latex
\sum_k C_{limit,k} \le C_{process}, \qquad \sum_k C_{limit,k}\, m_k \le M_{available}
```

### VI.3 Connection pools

**M-67 Pool size per replica.** With h = measured connection hold time per operation and λ\_db,peak per replica:

```latex
c_{pool} \ge \lambda_{db,peak}\, Q_{q}(h)
```

**M-68 Database-wide cap.** Across n\_r replicas of every service sharing the database, keeping R\_admin connections reserved for administration and migrations (declared):

```latex
\sum_{\text{services}} n_r\, c_{pool} \le \text{max\_connections}_{db} - R_{admin}
```

Autoscaling raises n\_r, so M-68 is evaluated at the autoscaler's maximum replica count, not the current one.

## Part VII: Capacity, Queueing, Rate Limiting and Fairness

Capacity comes from a measured latency-versus-load curve; queueing formulas are used only where their arrival and service assumptions are verified, and rate limits are derived from the vendor's documented limit and the fairness policy.

### VII.1 Utilization and instance count

**M-70 Utilization and stability.** μ = maximum sustainable throughput of one instance, measured by an open-loop load test (M-V6):

```latex
\rho = \frac{\lambda}{c\, \mu} < 1
```

**M-71 Maximum safe utilization from the load curve.** Run the load test at increasing λ and record the latency quantile used in the route budget. ρ\_max is the highest measured utilization at which that quantile still meets its budget (M-41):

```latex
\rho_{max} = \max\Big\{ \rho : Q_{q}\big(L \mid \rho\big) \le b_{hop} \Big\}
```

**M-72 Instances needed.** g = declared growth over the planning horizon (from the measured traffic trend):

```latex
c = \left\lceil \frac{\lambda_{peak}\,(1 + g)}{\mu\, \rho_{max}} \right\rceil
```

**M-73 Headroom** at current peak:

```latex
H = 1 - \frac{\lambda_{peak}}{c\, \mu\, \rho_{max}}
```

### VII.2 Queueing models (only after validation)

**M-74 Erlang C (M/M/c).** Validity (M-R3): inter-arrival times and service times both measured to be close to exponential (coefficient of variation near 1, M-75). With offered load A = λ/μ and A < c:

```latex
P_{wait} = \frac{\frac{A^c}{c!}\,\frac{c}{c - A}}{\sum_{k=0}^{c-1}\frac{A^k}{k!} + \frac{A^c}{c!}\,\frac{c}{c - A}}, \qquad \Pr[W_q > t] = P_{wait}\, e^{-(c\mu - \lambda)\, t}
```

**M-75 Variability check and the general approximation.** Measure the coefficients of variation of inter-arrival times (c\_a) and service times (c\_s). If either differs from 1 beyond a declared tolerance, M-74 is not used. Kingman's approximation for a single server then shows how variability, not just load, drives waiting:

```latex
c_a = \frac{\sigma_{interarrival}}{E[\text{interarrival}]}, \quad c_s = \frac{\sigma_{service}}{E[S]}, \qquad E[W_q] \approx \frac{\rho}{1 - \rho}\cdot\frac{c_a^2 + c_s^2}{2}\cdot E[S]
```

Kingman is a heavy-traffic approximation: it orients design but does not replace the measured load curve (M-71) for setting parameters.

### VII.3 Rate limiting

**M-76 Token bucket guarantee.** A bucket with refill rate r and size b admits, in any interval of length T:

```latex
N(T) \le b + r\, T
```

**M-77 Fitting a vendor limit.** If the vendor allows N\_v requests per window W\_v (DOCUMENTED), the bucket must not exceed it over any window of that length:

```latex
b + r\, W_v \le N_v \quad\Longrightarrow\quad b = N_v - r\, W_v, \qquad 0 < r \le \frac{N_v}{W_v}
```

This is a trade-off, not a default: a higher r leaves less burst. Because M-76 bounds every interval of length W\_v, the limit holds whether the vendor counts by sliding or fixed windows. Network jitter can bunch requests on arrival, so include the measured delay variation j = Q\_q(arrival delay) − min(arrival delay):

```latex
b + r\,(W_v + j) \le N_v
```

**M-78 Splitting a limit across replicas without a shared limiter.** With n\_max = the autoscaler's maximum replicas:

```latex
r_i = \frac{r}{n_{max}}, \qquad b_i = \frac{b}{n_{max}}
```

[MEA-002.03] This wastes capacity when traffic is uneven; a shared limiter removes the waste and is required when measured per-replica traffic imbalance exceeds a declared ratio.

### VII.4 Tenant fairness

**M-79 Max-min fair share with weights.** Rate r shared among active tenants with demands d\_t and declared weights w\_t. Find the level ℓ such that:

```latex
\sum_{t} \min(d_t,\; \ell\, w_t) = r, \qquad a_t = \min(d_t,\; \ell\, w_t)
```

Tenants demanding less than their share get all they ask; the remainder is split among the others by weight.

**M-80 Measuring fairness (Jain's index).** With x\_t = a\_t / (ℓ w\_t) the normalized allocation of each constrained tenant:

```latex
J = \frac{\big(\sum_{t=1}^{n} x_t\big)^2}{n \sum_{t=1}^{n} x_t^2}, \qquad \tfrac{1}{n} \le J \le 1
```

J below the declared minimum ──► the limiter is not enforcing the fairness policy (Integration Contract I-157).

### VII.5 Background work

**M-81 Backfill and replay throttle.** Background work uses only the capacity left after live peak traffic, on our side and on every dependency it touches:

```latex
r_{backfill} \le \min\Big( c\,\mu\,\rho_{max} - \lambda_{peak},\;\; r_{dep} - \lambda_{dep,peak} \Big)
```

If the right side is ≤ 0, the backfill cannot run during peak; schedule it in measured off-peak windows and recompute with that window's λ.

## Part VIII: Quotas, Cost and Time to Exhaustion

Quota and budget alerts are derived from how fast usage grows and how long it takes to act, so an alert always leaves enough time to respond.

### VIII.1 Consumption

**M-90 Usage rate.** Measured per interval Δ (declared) over the window; planning uses the upper quantile, never the mean (M-V3):

```latex
u_q = Q_q\!\left(\frac{U(t+\Delta) - U(t)}{\Delta}\right)
```

**M-91 Time to exhaustion** of quota Q with current usage U:

```latex
T_{exh} = \frac{Q - U}{u_q}
```

### VIII.2 Alert thresholds

**M-92 Threshold from the time needed to act.** T\_act = time needed to raise a quota, add budget or switch degradation mode (DOCUMENTED from the vendor's process or MEASURED from past requests). The alert must fire while at least T\_act remains:

```latex
U_{alert} = Q - u_q\, T_{act}, \qquad \theta_{alert} = \frac{U_{alert}}{Q} = 1 - \frac{u_q\, T_{act}}{Q}
```

[MEA-002.04] If θ\_alert ≤ 0, the quota cannot be operated safely: usage would exhaust it faster than anyone can act. The quota must be raised before go-live.

**M-93 Periodic quotas** (reset at period end t\_end). Alert when projected usage reaches the quota before reset:

```latex
\hat{U}(t_{end}) = U(t) + u_q\,(t_{end} - t) \;\ge\; Q
```

Both M-92 and M-93 run; the earlier alert wins. These replace the percentage thresholds referred to as quota.alert\_thresholds and budget.alert\_thresholds in the Integration Contract.

### VIII.3 Cost

**M-94 Cost per operation.** Over the billable units k of one logical operation (unit prices DOCUMENTED; integer minor units, Integration Contract I-140):

```latex
C_{op} = \sum_k \text{price}_k \times \text{units}_k
```

**M-95 Effective cost with retries.** If the vendor bills failed or repeated attempts (DOCUMENTED), multiply by measured mean attempts (M-51):

```latex
C_{eff} = C_{op}\, E[N]
```

**M-96 Cost per tenant.** Usage-based cost by tenant, plus fixed fees split by a declared allocation key k\_t (Σ k\_t = 1):

```latex
C_t = \sum_{ops \in t} C_{eff} + k_t\, C_{fixed}
```

**M-97 Per-operation call cap** for loops (workflows, agent loops, recursive webhooks). C\_max,op = declared maximum cost one logical operation may incur:

```latex
K_{max} = \left\lfloor \frac{C_{max,op}}{C_{call,max}} \right\rfloor
```

C\_call,max is the most expensive single call the loop can make. Exceeding K\_max stops the operation and raises an alert (Integration Contract IV.5).

## Part IX: Asynchronous Pipelines

[MEA-002.05] Lag is measured as age, never as a message count; throughput, partition counts, drain times and every retention window follow from measured rates and declared recovery procedures.

### IX.1 Lag

**M-100 Consumer lag as age** (direct measurement, no model). For the oldest unprocessed message with event time e\_oldest:

```latex
T_{lag}(t) = t - e_{oldest}(t)
```

[MEA-002.06] Message-count lag divided by throughput is only an estimate and is never used for alerts.

**M-101 Outbox lag** (Structure Contract VII.3). Over unpublished outbox rows:

```latex
T_{outbox}(t) = t - \min_{\text{unpublished rows}} \text{occurred\_at}, \qquad Q_q(T_{outbox}) \le T_{outbox,max}
```

T\_outbox,max is DECLARED; for audit events it is a compliance limit.

### IX.2 Throughput and drain

**M-102 Relay or consumer stability.** μ\_relay measured in a load test:

```latex
\mu_{relay} > \lambda_{events,peak}
```

**M-103 Backlog after an outage** of duration T\_out, and its drain time while new events keep arriving:

```latex
B = \lambda\, T_{out}, \qquad T_{drain} = \frac{B}{r_{drain} - \lambda}
```

[MEA-002.07] r\_drain is bounded by the capacity left downstream (M-81): r\_drain ≤ C\_dep − λ\_dep,live. If r\_drain ≤ λ, the backlog never drains: add capacity or shed work before resuming.

**M-104 Worst-case event age during recovery** (what consumers and projections will see):

```latex
T_{lag,max} = T_{out} + T_{drain}
```

[MEA-002.08] Compare with every declared max\_staleness (M-120) of affected projections; violations are expected incidents and must be covered by the degradation mode.

### IX.3 Partitions

**M-105 Partition count** for a keyed topic. μ\_p = measured produce throughput per partition, μ\_c = measured processing throughput of one consumer instance, g = growth over the planning horizon (declared, from trend). Because changing partitions later is a migration (Integration Contract I-181), size for the horizon:

```latex
P = \left\lceil \max\left( \frac{\lambda_{peak}(1+g)}{\mu_p},\; \frac{\lambda_{peak}(1+g)}{\mu_c} \right) \right\rceil
```

**M-106 Hot keys.** Per-key ordering puts each key on one partition. If the measured peak rate of the busiest key λ\_key,max exceeds what one consumer can process, no partition count helps:

```latex
\lambda_{key,max} \le \mu_c
```

Fail ──► change the ordering key (finer aggregate) or the processing design; this is not a capacity problem.

### IX.4 Retention windows

**M-107 Inbox (deduplication) retention.** Must cover the longest time between a message's first delivery and its last possible redelivery:

```latex
R_{inbox} \ge R_{broker} + T_{dlq,replay,max} + T_{redelivery,max}
```

All three terms DECLARED or DOCUMENTED (broker retention configuration, DLQ procedure, consumer retry policy).

**M-108 Dead-letter retention.** Must outlive the measured time to notice, fix and replay:

```latex
R_{dlq} \ge Q_q(T_{notice}) + Q_q(T_{fix}) + Q_q(T_{replay})
```

The three durations are MEASURED from past incidents; with no history, they are DECLARED with an ADR and replaced by measurements after the first incidents.

### IX.5 Idempotency key lifetime

**M-109 Required key lifetime.** The retry horizon is the longest time from the first attempt to the last attempt that may reuse the key, including pending-confirmation and reconciliation retries:

```latex
K_{req} = T_{retry,horizon} = \max\big( T_{sync\,retries},\; T_{queued\,retries},\; T_{reconciliation\,retry} \big)
```

```latex
K_{vendor} < K_{req} \;\Longrightarrow\; \text{lookup by our reference before any retry after } K_{vendor} \quad (\text{Integration Contract I-43})
```

K\_vendor is DOCUMENTED by the vendor. The same formula sizes our own idempotency store for inbound requests, using the longest client retry horizon stated in our published contract.

### IX.6 Polling and reconciliation

**M-110 Polling interval.** Bounded below by quota and above by staleness. With S\_max = declared maximum staleness, t\_proc = processing time, n\_calls = calls per polling cycle, Q\_share = quota available for polling per period P:

```latex
\frac{n_{calls}\, P}{Q_{share}} \;\le\; \Delta_{poll} \;\le\; S_{max} - Q_q(t_{proc})
```

If the lower bound exceeds the upper bound, polling cannot meet the staleness target within quota: rely on webhooks for freshness and use polling only as the safety net, with S\_max declared for that path.

**M-111 Reconciliation interval.** T\_undetected,max = DECLARED maximum time a discrepancy may go unnoticed:

```latex
\Delta_{reconcile} \le T_{undetected,max} - Q_q(T_{reconcile\,run})
```

## Part X: Time, Credentials, Certificates and Caches

[MEA-002.09] Every tolerance must accept legitimate traffic and reject replays; every overlap must outlast the slowest component that still uses the old value. Both sides of each window are computed.

### X.1 Clocks and signed timestamps

**M-112 Webhook timestamp tolerance.** Lower bound: accept legitimate deliveries. Measure the delivery delay d = t\_arrival − t\_signed on accepted requests; ε\_clock = bound on the clock difference between the vendor and us (our measured drift bound plus the vendor's DOCUMENTED clock accuracy, or measured skew if none is published):

```latex
\tau \ge Q_q(d) + \varepsilon_{clock}
```

[MEA-002.10] Upper bound: a replay is possible for τ after signing, so deduplication must remember an event for at least τ (it does, if M-107 holds), and τ may not exceed the declared replay-exposure limit:

```latex
\tau \le \min\big(R_{inbox},\; \tau_{exposure,max}\big)
```

No τ satisfies both ──► the vendor's delivery delay is too variable for timestamp checks alone: rely on event-ID deduplication with R\_inbox and declare the exposure.

**M-113 Clock drift alert threshold** (Integration Contract I-161). τ\_min = the smallest tolerance used by any verifier in the system (signature windows, token expiry leeway):

```latex
\delta_{alert} \le \tau_{min} - Q_q(d)
```

**M-114 Token refresh time.** With lifetime T\_life, measured refresh duration t\_r and drift bound δ:

```latex
t_{refresh} \le T_{life} - Q_q(t_r) - \delta
```

### X.2 Secret rotation

**M-115 Rotation overlap** (both secret versions valid). It must cover every way an old secret can still be in use. All terms are MEASURED:

```latex
O \ge Q_q(T_{propagate}) + T_{cache} + T_{conn,max} + Q_q(T_{rollout})
```

T\_propagate = secret store to every consumer, T\_cache = secret cache lifetime in clients, T\_conn,max = maximum connection lifetime, T\_rollout = time to restart consumers that read secrets only at startup.

**M-116 Maximum connection lifetime** (Integration Contract I-149), the same inequality solved for the connection term:

```latex
T_{conn,max} \le O - Q_q(T_{propagate}) - T_{cache} - Q_q(T_{rollout})
```

### X.3 Certificates

**M-117 Renewal lead time.** The time needed to replace a certificate before it expires, from measured or DOCUMENTED process durations, plus the declared response time of the owner after an alert:

```latex
L_{renew} \ge Q_q(T_{request}) + Q_q(T_{issue}) + Q_q(T_{approve}) + Q_q(T_{deploy}), \qquad L_{alert} = L_{renew} + T_{respond}
```

For partner certificates outside our control, L\_alert is at least the partner's DOCUMENTED notice period. A second alert fires at L\_renew. These replace certificate.expiry\_alert\_lead\_times.

### X.4 Caches and last-known-good values

**M-118 Cache TTL.** S\_max = DECLARED maximum staleness the business accepts for that data. For permissions, S\_max is the revocation time promised in the security policy:

```latex
TTL \le S_{max} - Q_q(T_{fill})
```

**M-119 Load on the source behind a cache** with measured hit ratio h, and expiry spread with jitter fraction j (declared) to prevent synchronized refills:

```latex
\lambda_{source} = \lambda\,(1 - h), \qquad TTL_i \sim \mathcal{U}\big(TTL\,(1-j),\; TTL\big)
```

[MEA-002.11] Check M-119 at h = 0 as well (cold cache after restart or failover): λ\_source must stay within the source's capacity, or warm-up must be rate-limited.

**M-119a Last-known-good maximum age** for control dependencies (flag service, configuration, secrets; Integration Contract I-172). It cannot exceed the staleness any consumer of that value tolerates:

```latex
A_{lkg} \le \min_{\text{consumers}} S_{max,consumer}
```

## Part XI: Data, Consistency and Recovery

Staleness, recovery point, recovery time and saga deadlines are sums of measured component durations; collision and data-quality checks are exact conditions, not estimates.

### XI.1 Projections

**M-120 Projection staleness.** For a SHARE projection (Structure Contract X-08), staleness is consumer lag (M-100) plus the time to apply an event:

```latex
S_{proj} = T_{lag} + t_{apply}, \qquad Q_q(S_{proj}) \le \text{max\_staleness}
```

max\_staleness is DECLARED per projection. During recovery, use M-104 in place of T\_lag.

### XI.2 Recovery point and recovery time

**M-121 Effective RPO.** With asynchronous replication, the writes at risk in a failover are those not yet replicated. Measured replication lag ℓ over the window:

```latex
RPO_{eff} = \max_{\text{window}} \ell(t) \;\le\; rpo
```

The maximum, not a quantile: a failover can happen at the worst moment.

**M-122 Reconciliation workload after restore or failover** (Integration Contract I-174, I-175). λ\_eff = measured peak rate of operations with external effects; r\_lookup = vendor lookup rate available (M-77):

```latex
N_{rec} = \lambda_{eff}\, RPO_{eff}, \qquad T_{rec} = \frac{N_{rec}}{r_{lookup}}
```

**M-123 Effective RTO** as a sum of measured phase durations from drills:

```latex
RTO_{eff} = Q_q(T_{detect}) + Q_q(T_{decide}) + Q_q(T_{failover}) + T_{rec} + Q_q(T_{verify}) \;\le\; rto
```

If T\_rec alone exceeds the declared rto, the integration cannot resume effects within rto: either raise the lookup rate with the vendor, reduce RPO\_eff, or declare a longer rto.

### XI.3 Sagas

**M-124 Step and saga deadlines.** Each step gets the q\_s-quantile of its measured duration; the saga deadline is the longest path through its step graph. The union bound limits how often a healthy saga is wrongly timed out:

```latex
d_{step} = Q_{q_s}(T_{step}), \qquad D_{saga} = \max_{\text{paths}} \sum_{s \in \text{path}} d_s, \qquad \sum_{s} (1 - q_s) \le f_{false\,timeout}
```

f\_false\_timeout is DECLARED. Compensation gets its own deadline computed the same way over compensation steps.

### XI.4 Identifier collisions

**M-125 Random identifier length.** For n identifiers alive at once (within the retention window) drawn uniformly from 2^b values, the collision probability and the required bits for a declared maximum p\_max are:

```latex
p \approx 1 - \exp\!\left(-\frac{n(n-1)}{2^{\,b+1}}\right), \qquad b \ge \log_2\!\left(\frac{n(n-1)}{-2\ln(1 - p_{max})}\right)
```

Validity: identifiers are uniformly random. Deterministic idempotency keys (Integration Contract I-43) inherit the collision probability of the operation IDs they are built from, so M-125 is applied to those IDs.

### XI.5 Ordering and duplicates

**M-126 Stale-event rule** (exact). An event for aggregate g with version v is applied only if:

```latex
v > v_{stored}(g)
```

**M-127 Duplicate ratio** (monitoring, expected to be non-zero under at-least-once delivery):

```latex
r_{dup} = \frac{\#\{\text{deliveries skipped by the inbox}\}}{\#\{\text{deliveries}\}}
```

A sudden rise in r\_dup is a signal of redelivery storms (consumer rebalancing, broker issues), alerted against its own measured baseline with M-06 bounds.

### XI.6 Data quality for exports

**M-128 Row conservation** (exact; Integration Contract VII.3):

```latex
N_{source} = N_{loaded} + N_{rejected}
```

**M-129 Freshness of a dataset** against its contract's freshness SLO F:

```latex
t_{now} - \max(\text{event time of loaded rows}) \le F
```

**M-129a Null and key checks** (exact, per contract): null rate of each required field = 0; duplicate primary keys = 0; any non-zero result stops publication.

