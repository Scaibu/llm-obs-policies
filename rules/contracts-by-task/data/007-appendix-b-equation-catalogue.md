### B.1 Performance and capacity (E-01 to E-21)

**E-01 Little's law** (M-64)

```latex
L = \lambda\, W
```

- **Variables:** L = mean number of requests in the system (MEASURED in-flight gauge, window mean); λ = arrival rate in s⁻¹ (MEASURED, peak, M-V3); W = mean time in the system in s (MEASURED request duration).
- **Use:** links concurrency, throughput and latency with no distribution assumption; size pools and bulkheads by measuring two terms and checking the third. **Limit:** means and stable systems only; says nothing about tails or peak concurrency.

**E-02 Utilization law**

```latex
U_k = X\, S_k
```

- **Variables:** U\_k = utilization of resource k (CPU, disk, a lock), fraction (MEASURED); X = completed requests per second (MEASURED); S\_k = service time per request at resource k in s (derived or profiled).
- [DAT-007.01] **Use:** shows how much of each resource one request consumes; compute S\_k = U\_k / X from production data to find the bottleneck. **Limit:** background work (vacuum, replication) must be measured and subtracted.

**E-03 Utilization of a server pool** (M-70)

```latex
\rho = \frac{\lambda}{c\, \mu}
```

- **Variables:** λ = arrival rate (MEASURED, peak); c = servers, workers or connections (configuration); μ = maximum sustainable rate of one server (MEASURED by open-loop load test).
- **Use:** at ρ ≥ 1 the queue grows without bound; check it in every capacity decision and keep ρ ≤ ρ\_max from the measured load curve (M-71). **Limit:** hides burstiness; latency climbs well before ρ = 1.

**E-04 Bottleneck throughput bound**

```latex
X \le \frac{1}{D_{max}}, \qquad D_{max} = \max_k \frac{U_k}{X}
```

- **Variables:** D\_k = service demand of one request at resource k in s (from E-02); X = throughput (MEASURED).
- **Use:** the slowest resource caps throughput, so find it before scaling anything: compute D\_k for every resource and take the largest. **Limit:** contention can raise D\_k as load grows (E-10).

**E-05 Response-time lower bound for N concurrent clients**

```latex
R \ge \max\Big( \sum_k D_k,\; N\, D_{max} - Z \Big)
```

- **Variables:** R = response time in s; N = concurrent clients (MEASURED or DECLARED target); Z = think time between requests in s (MEASURED); D\_k from E-04.
- **Use:** beyond N\* = (ΣD\_k + Z)/D\_max every added client adds D\_max of waiting; use it to size batch workers and plan load tests. **Limit:** a lower bound, not a prediction.

**E-06 Single-server queue (M/M/1)**

```latex
W = \frac{1}{\mu - \lambda} = \frac{1/\mu}{1 - \rho}
```

- **Variables:** μ, λ, ρ as in E-03 with c = 1.
- [DAT-007.02] **Use:** waiting grows as 1/(1 − ρ), ten times the service time at ρ = 0.9, which is why headroom is mandatory, above all for single-threaded parts. **Limit:** assumes Poisson arrivals and exponential service; shows the shape, never sets limits.

**E-07 Kingman approximation** (M-75)

```latex
E[W_q] \approx \frac{\rho}{1-\rho}\cdot\frac{c_a^2 + c_s^2}{2}\cdot E[S]
```

- **Variables:** c\_a, c\_s = coefficients of variation of inter-arrival and service times (MEASURED); E\[S\] = mean service time (MEASURED).
- **Use:** variability drives queueing as much as load; measure c\_a and c\_s and reduce the larger one (smoothing, batching) before buying capacity. **Limit:** single-server heavy-traffic approximation; orientation only.

**E-08 Erlang C wait probability** (M-74)

```latex
\Pr[W_q > t] = P_{wait}\, e^{-(c\mu - \lambda)\, t}
```

- **Variables:** P\_wait from M-74; c, μ, λ as in E-03; t = waiting-time threshold in s (DECLARED from the hop budget).
- **Use:** gives the waiting-time tail of a pool of identical servers; pick the smallest c that meets the declared tail fraction. **Limit:** valid only when M-75 confirms exponential arrivals and service; otherwise load-test.

**E-09 Amdahl's law**

```latex
\text{Speedup}(n) = \frac{1}{(1 - p) + p/n}
```

- **Variables:** p = parallelizable fraction of the work (MEASURED by profiling); n = workers.
- **Use:** the serial part caps speedup at 1/(1 − p); for parallel backfills and batch jobs, stop adding workers when the gain falls below the declared minimum. **Limit:** ignores coordination cost (E-10).

**E-10 Universal Scalability Law**

```latex
X(N) = \frac{\lambda_1 N}{1 + \sigma (N-1) + \kappa N (N-1)}
```

- **Variables:** λ₁ = throughput with one worker; σ = contention; κ = coherency (crosstalk); σ and κ fitted to MEASURED throughput at several N.
- **Use:** predicts where more workers lower throughput; fit on load tests at five or more N, peak at N\* = √((1 − σ)/κ), and size workers, connections and shards with it. **Limit:** an empirical fit, valid only in the tested range.

**E-11 Tail amplification by fan-out**

```latex
\Pr[\text{request slow}] = 1 - (1 - p)^F \le F\,p
```

- **Variables:** F = calls a request waits for (design); p = probability one call exceeds the latency threshold (MEASURED tail fraction).
- **Use:** the tail of one call becomes normal for fan-out requests; budget list endpoints and scatter reads with the union bound F·p, which needs no independence (M-155). **Limit:** the exact form assumes independent calls, which shared backends break.

**E-12 Connection pool size per replica** (M-67)

```latex
c_{pool} \ge \lambda_{db,peak}\; Q_q(h)
```

- **Variables:** λ\_db,peak = database operations per second from one replica (MEASURED, peak); h = connection hold time per operation in s (MEASURED); q = DECLARED quantile.
- **Use:** too few connections queue requests and too many overload the database; compute per replica for every database client, then check E-13. **Limit:** long transactions inflate h; fix them before growing the pool.

**E-13 Database connection cap** (M-68)

```latex
\sum_{\text{services}} n_{r,max}\, c_{pool} \le \text{max\_connections} - R_{admin}
```

- **Variables:** n\_r,max = autoscaler maximum replicas (configuration); max\_connections (database configuration); R\_admin = reserved connections (DECLARED).
- **Use:** autoscaling can exhaust connections (P-05); evaluate at maximum replicas before changing pools or autoscaling, and add a pooler when the sum exceeds the cap. **Limit:** idle connections still consume memory.

**E-14 B-tree height**

```latex
h = \lceil \log_f N \rceil
```

- **Variables:** N = rows indexed (MEASURED, and at the horizon); f = entries per index page = page size ÷ entry size.
- **Use:** each level is one page read on a cache miss, and wide keys add levels; compare candidate key types (uuid, bigint, text, composite) at the horizon row count. **Limit:** ignores fill factor and caching of upper levels.

**E-15 Index size**

```latex
S_{idx} \approx \frac{N\,(k + o)}{\phi}
```

- **Variables:** N = rows; k = key bytes; o = per-entry overhead in bytes (engine-specific, MEASURED on a sample); φ = fill factor (configuration).
- **Use:** indexes compete with data for memory (E-19); estimate before adding an index and in capacity plans. **Limit:** bloat makes the real size larger (E-20).

**E-16 Write amplification from indexes**

```latex
I_{write} = 1 + n_{idx,touched}
```

- **Variables:** n\_idx,touched = indexes that change for one row write (from the schema).
- **Use:** every index slows every write, so unused indexes are pure cost; review write-heavy tables and drop indexes with no measured use. **Limit:** updates that leave indexed columns unchanged can skip index work (heap-only tuples in PostgreSQL).

**E-17 Scan efficiency**

```latex
\eta = \frac{\text{rows returned}}{\text{rows examined}} \ge \eta_{min}
```

- **Variables:** rows returned and rows examined (MEASURED from query statistics); η\_min DECLARED per read path.
- **Use:** low η means rows read only to be discarded; check every declared read path and reshape indexes until η meets η\_min at the horizon data size. **Limit:** aggregates legitimately scan; exempt them by declaration.

**E-18 Buffer cache hit ratio**

```latex
h_{buf} = \frac{\text{pages read from memory}}{\text{pages read from memory} + \text{pages read from storage}}
```

- **Variables:** pages read from memory and from storage (MEASURED from database statistics).
- **Use:** misses become storage reads; a falling ratio at stable traffic means the working set outgrew memory (E-19). **Limit:** the operating-system cache is not counted, so a high ratio can hide slow storage reads.

**E-19 Working-set fit**

```latex
WS = \sum_{\text{hot relations}} S_{hot} \le M_{buffer}
```

- **Variables:** S\_hot = bytes of each table or index read in the window (MEASURED); M\_buffer = memory for caching pages (configuration).
- **Use:** latency jumps when the working set exceeds memory; size instances with it and partition so hot data stays small and recent. **Limit:** "hot" depends on the window; measure at peak.

**E-20 Autovacuum trigger** (PostgreSQL)

```latex
n_{dead} > \theta_{base} + s_f\, N_{tuples}
```

- **Variables:** n\_dead = dead row versions (MEASURED); θ\_base, s\_f = per-table threshold and scale factor (configuration); N\_tuples = estimated rows.
- **Use:** with a scale factor, huge tables wait for huge dead-row counts before cleanup; set per-table values on large write-heavy tables so cleanup starts in time. **Limit:** vacuum cannot remove rows an old transaction can still see (P-02).

**E-21 Time to transaction-ID protection limit**

```latex
T_{limit} = \frac{A_{limit} - A_{now}}{r_{xid}}
```

- **Variables:** A\_now = age of the oldest unfrozen transaction ID (MEASURED per database and table); A\_limit = documented protection limit (DOCUMENTED); r\_xid = transaction IDs consumed per second (MEASURED).
- **Use:** reaching the limit stops all writes (P-03); compute continuously and alert while T\_limit is still above Q\_q(T\_notice) + Q\_q(T\_fix). **Limit:** r\_xid varies with traffic; use its upper quantile.

### B.2 Durability and recovery (E-22 to E-36)

**E-22 Effective recovery point** (M-121)

```latex
RPO_{eff} = \max_{\text{window}} \ell_{repl}(t)
```

- **Variables:** ℓ\_repl(t) = replication lag in s of the standby that would be promoted (MEASURED continuously).
- **Use:** unreplicated writes are exactly what a failover loses; compare with the declared rpo to choose synchronous or asynchronous replication per data class (DC-95). **Limit:** uses the maximum because failure picks the worst moment; a missing lag metric counts as infinite.

**E-23 Commit latency with synchronous replication**

```latex
t_{commit} \approx \max\Big(t_{flush,local},\; t_{(k)}\big(\text{standby acknowledgements}\big)\Big)
```

- **Variables:** t\_flush,local = local log flush time (MEASURED); t\_(k) = k-th fastest standby acknowledgement for a quorum of k (MEASURED per standby: round trip plus remote flush).
- **Use:** zero-loss durability is paid in every commit; add the measured t\_commit quantile to the hop budget (M-41) when choosing quorum size and standby placement. **Limit:** a slow standby stalls commits unless the quorum allows any k of n (E-41).

**E-24 Log archiving keeps up**

```latex
r_{archive} > r_{wal,peak}, \qquad B_{archive}(t) = B_0 + (r_{wal} - r_{archive})\, t
```

- **Variables:** r\_wal = log produced in B/s (MEASURED, peak); r\_archive = archive upload throughput in B/s (MEASURED); B = unarchived backlog in bytes.
- **Use:** unarchived log cannot serve point-in-time recovery and a growing backlog fills the disk; size archive bandwidth and alert when B grows longer than a declared interval. **Limit:** bulk loads and rewrites exceed planned peaks; measure them during migrations.

**E-25 Replica backlog**

```latex
B_{repl}(t) = B_0 + (W_{gen} - \mu_{replay})\, t, \qquad \ell_{repl} \approx \frac{B_{repl}}{\mu_{replay}}
```

- **Variables:** W\_gen = log generation in B/s (MEASURED); μ\_replay = replica replay throughput in B/s (MEASURED); B\_repl = bytes not yet replayed.
- **Use:** if generation outruns replay, lag grows without bound and bounded reads fall back to the primary; check before backfills, migrations and replica hardware changes. **Limit:** replay conflicts (DC-93) can stall replay, which this linear model does not show.

**E-26 Disk-fill time with a stalled log consumer**

```latex
T_{full} = \frac{D_{free}}{r_{wal}}
```

- **Variables:** D\_free = free bytes on the log volume (MEASURED); r\_wal as in E-24.
- **Use:** a stalled slot or archiver retains all log until the disk fills and the primary stops (P-04); alert while T\_full still exceeds Q\_q(T\_notice) + Q\_q(T\_fix), and cap log retained per slot. **Limit:** other consumers of the same disk shorten T\_full.

**E-27 Point-in-time recovery window**

```latex
W_{pitr} = \min(R_{base}, R_{wal}) \ge W_{required}
```

- **Variables:** R\_base = age of the oldest retained base backup; R\_wal = span of continuous archived log (both MEASURED from the backup catalog); W\_required = DECLARED repair horizon.
- **Use:** a logical corruption found after W\_pitr cannot be undone; set backup retention so W\_required covers the measured time to detect corruption. **Limit:** any gap in the log archive shortens the usable window (verify with E-31).

**E-28 Restore time**

```latex
T_{restore} = \frac{S_{base}}{r_{restore}} + \frac{V_{wal}}{r_{replay}}
```

- **Variables:** S\_base = base backup bytes; r\_restore = restore throughput; V\_wal = log bytes to replay; r\_replay = replay throughput (all MEASURED in restore drills).
- **Use:** restore time is often the largest part of RTO; more frequent base backups shrink V\_wal and smaller databases shrink S\_base. **Limit:** only real drills count; vendor estimates do not.

**E-29 Effective recovery time** (M-123)

```latex
RTO_{eff} = Q_q(T_{detect}) + Q_q(T_{decide}) + T_{restore\ or\ failover} + T_{rec} + Q_q(T_{verify})
```

- **Variables:** phase durations MEASURED in drills; T\_rec from M-122.
- **Use:** recovery is a chain dominated by its slowest link; prove the declared rto with it and cut the largest term first. **Limit:** drills underestimate real incidents unless run on production-shaped data.

**E-30 Data-loss rate with k copies**

```latex
\lambda_{loss} \approx k!\; f^{k}\; t_r^{\,k-1}, \qquad P_{loss}(T) \approx \lambda_{loss}\, T
```

- **Variables:** k = independent copies; f = failure rate of one copy per hour (MEASURED fleet data or DOCUMENTED); t\_r = rebuild time of a lost copy in hours (MEASURED); T = period.
- **Use:** shows rebuild speed matters as much as copy count; choose replication factor and failure domains, counting copies as independent only when they share no zone, disk model or software version. **Limit:** correlated failures dominate real losses, so this is a floor on risk.

**E-31 Restore tests needed to trust backups** (M-05)

```latex
n \ge \frac{\ln \alpha}{\ln(1 - p_{max})}
```

- **Variables:** p\_max = DECLARED highest acceptable rate of unrestorable backups; α = DECLARED risk; n = successful restores with zero failures.
- [DAT-007.03] **Use:** an untested backup is an assumption; plan restore drills per backup class, across ages and sizes, and reset the count after any failure. **Limit:** a test must restore fully and verify data, not just start the database.

**E-32 Integrity verification interval**

```latex
I_{verify} \le T_{undet,max}, \qquad r_{verify} = \frac{S_{total}}{I_{verify}} \le r_{io,spare}
```

- **Variables:** T\_undet,max = DECLARED longest tolerated undetected corruption; S\_total = bytes to verify (data, indexes, backups); r\_io,spare = spare read throughput (MEASURED).
- [DAT-007.04] **Use:** checksums only catch corruption on pages that are read, and cold data is never read; schedule index checks, checksum scans and backup verification to cover everything within the interval. **Limit:** verifying a replica proves the replica, not the primary's storage.

**E-33 Durability in nines**

```latex
D = 1 - P_{loss}(1\ \text{year}), \qquad \text{nines} = -\log_{10}(1 - D)
```

- **Variables:** P\_loss from E-30, extended with correlated-failure data where available.
- **Use:** one number to compare storage designs and vendor claims in reviews, always with its assumptions written beside it. **Limit:** high nines can still lose data to one operator error.

**E-34 Event durability through the outbox** (M-101)

```latex
Q_q(T_{outbox}) \le T_{outbox,max}
```

- **Variables:** T\_outbox = age of the oldest unpublished outbox row (MEASURED); T\_outbox,max DECLARED (compliance limit for audit events).
- [DAT-007.05] **Use:** committed events are durable but useless until published; monitor every feature with events and alert on age, never on row count. **Limit:** publication is at-least-once, so consumers still deduplicate (M-107).

**E-35 Idempotency key horizon** (M-109)

```latex
K_{req} = \max\big(T_{sync\ retries}, T_{queued\ retries}, T_{reconciliation\ retry}\big)
```

- **Variables:** each term DECLARED from the retry and reconciliation policies.
- [DAT-007.06] **Use:** a key forgotten too early lets a retry duplicate an effect; size idempotency stores with it and look up by reference whenever a vendor keeps keys for less than K\_req. **Limit:** manual replays of old DLQ messages can exceed the horizon and must look up first.

**E-36 Erasure deadline against backups** (M-170)

```latex
R_{backup} \le \texttt{erasure.deadline} - Q_q(T_{erasure\ pipeline})
```

- **Variables:** R\_backup = backup retention; erasure.deadline DOCUMENTED from regulation; pipeline time MEASURED.
- **Use:** backups are immutable copies an erasure cannot edit; when the inequality fails, encrypt per subject or tenant so erasure becomes key destruction. **Limit:** legal holds can require keeping backups longer, and they override (DC-133).

