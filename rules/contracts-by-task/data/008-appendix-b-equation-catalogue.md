### B.3 Availability (E-37 to E-50)

**E-37 Steady-state availability of one component**

```latex
A = \frac{MTBF}{MTBF + MTTR}
```

- **Variables:** MTBF = mean time between failures; MTTR = mean time to restore (MEASURED from incident history or DOCUMENTED by a vendor).
- **Use:** cutting repair time raises availability as much as avoiding failures; feed A into E-38 to E-41, preferring request-based availability (M-10) where traffic exists. **Limit:** means hide long incidents, which dominate real user impact.

**E-38 Serial dependencies** (M-11, M-12)

```latex
1 - \sum_i (1 - A_i) \;\le\; A_{serial} \;\le\; \min_i A_i
```

- [DAT-008.01] **Variables:** A\_i = lower-bound availability of each required dependency (M-10).
- **Use:** every synchronous dependency lowers the route's ceiling; plan with the left bound, which needs no independence, when designing paths or adding an ASK. **Limit:** pessimistic when failures overlap; the product form needs measured independence (M-17).

**E-39 Redundant copies, any one suffices** (M-13)

```latex
A_{red} \ge \max_i A_i, \qquad A_{red}^{indep} = 1 - \prod_i (1 - A_i)
```

- **Variables:** A\_i of each copy; independence evidence from M-17.
- **Use:** redundancy helps only when copies fail independently; for replicas, zones and second vendors, count only copies in separate failure domains toward the independent form. **Limit:** shared DNS, credentials or the same bug make redundancy look better than it is.

**E-40 Fallback** (M-14)

```latex
A_{eff} = A_p + (1 - A_p)\, c\, A_{f\mid\bar p}
```

- **Variables:** A\_p = primary availability; c = share of primary failures the fallback covers (MEASURED in game days); A\_(f|p̄) = fallback availability measured during primary failures.
- **Use:** a fallback that fails together with the primary adds nothing; measure c and A\_(f|p̄) by real failure injection before counting stale data, cache-only mode or a second vendor. **Limit:** an untested fallback has c = 0.

**E-41 Quorum of n replicas**

```latex
A_{quorum} = \sum_{i=q}^{n} \binom{n}{i} A^{i} (1 - A)^{n-i}
```

- [DAT-008.02] **Variables:** n = replicas; q = replicas required (writes or synchronous acknowledgement, E-23); A = one replica's availability (E-37).
- **Use:** a larger q protects durability but needs more replicas up; pick the smallest n that meets the dependency's allocation (M-16a) at the q durability requires. **Limit:** assumes independent replicas in separate failure domains.

**E-42 Error budget** (M-20)

```latex
B = (1 - S)\, N_P
```

- **Variables:** S = DECLARED SLO; N\_P = requests forecast for period P (MEASURED trend).
- **Use:** turns an availability target into a countable allowance that gates releases and planned work (E-47); pause releases below the declared reserve. **Limit:** low-traffic routes need M-22 first.

**E-43 Burn rate** (M-23)

```latex
b_w = \frac{\hat e_w}{1 - S}
```

- **Variables:** ê\_w = bad-request fraction in window w (MEASURED).
- **Use:** compares today's failure rate with what the SLO allows (b = 1 spends the budget exactly over the period) and drives alert tiers through E-44. **Limit:** short windows are noisy; combine windows (M-27).

**E-44 Burn-rate alert threshold** (M-26)

```latex
b_{alert} = \frac{f_{alert}\, P}{w}
```

- **Variables:** f\_alert = DECLARED budget fraction allowed in window w; P = SLO period.
- **Use:** derives paging and ticket thresholds instead of guessing them, one tier per (f\_alert, w), each checked for detection time with E-45. **Limit:** assumes the period's traffic forecast holds.

**E-45 Detection time** (M-28)

```latex
t_{detect} = w\, \frac{b_{alert}(1 - S)}{e}
```

- **Variables:** e = bad fraction during the incident; w and b\_alert from E-44.
- **Use:** shows how long an outage runs before anyone is paged; validate for e = 1 and for small partial outages, shortening w or lowering f\_alert if too slow. **Limit:** assumes a sudden, steady error rate; slow degradation is detected later.

**E-46 Downtime from failovers**

```latex
U_{fo} = N_{fo} \big(Q_q(T_{detect}) + Q_q(T_{promote}) + Q_q(T_{reconnect})\big)
```

- **Variables:** N\_fo = failovers per period (MEASURED or from E-37 failure rates); phase times MEASURED in drills.
- [DAT-008.03] **Use:** automated failover still costs downtime each time; U\_fo must fit the database's share of the error budget (M-16a). **Limit:** client reconnect storms can make T\_reconnect far longer than in drills.

**E-47 Planned maintenance inside the budget**

```latex
\sum_j T_{planned,j}\, \lambda_{affected,j} \le u_{planned}\, B
```

- **Variables:** T\_planned,j = duration of each planned disruption (migration waves, freezes, failover tests); λ\_affected,j = request rate affected; u\_planned = DECLARED budget share for planned work.
- **Use:** planned work spends the same budget as incidents; schedule migrations, moves and drills at measured low-traffic times to keep λ\_affected small. **Limit:** planned work often overruns; use measured durations.

**E-48 Load shedding fraction**

```latex
s = \max\Big(0,\; 1 - \frac{C}{\lambda}\Big)
```

- **Variables:** C = sustainable capacity in s⁻¹ (E-03 at ρ\_max); λ = current offered load (MEASURED).
- **Use:** above capacity, dropping some requests fast beats serving all of them late; shed by declared priority with 503 and Retry-After in front of the database and services. **Limit:** clients that retry at once raise λ; pair with retry budgets (E-49).

**E-49 Offered load with retries** (M-52, M-58)

```latex
\lambda_{dep} = \lambda\, E[N] \le (1 + r)\, \lambda
```

- **Variables:** E\[N\] = mean attempts per request (M-51); r = DECLARED retry budget ratio.
- **Use:** retries multiply load exactly when a dependency is failing; the budget r caps load at any failure rate, so size dependencies and review retry policies with it. **Limit:** clients outside our control may retry without a budget; protect with E-48.

**E-50 Freeze cost of a tenant move** (M-167)

```latex
N_{frozen} = \lambda_t\, T_{freeze} \le u_{move}\, B_t
```

- **Variables:** λ\_t = tenant write rate (MEASURED, peak); T\_freeze = measured freeze; u\_move = DECLARED share of the tenant's budget B\_t.
- **Use:** a move is planned unavailability for one tenant; approve and schedule moves at the tenant's measured low-traffic time so N\_frozen fits u\_move·B\_t. **Limit:** writes queued during the freeze may arrive as a burst afterwards (E-48).

### B.4 Partitioning and sharding (E-51 to E-64)

**E-51 Partition unit** (M-163)

```latex
x_{unit} = \max\{\, x : Q_q(T_{maint}(x)) \le W_{maint} \,\}
```

- **Variables:** T\_maint(x) = slowest maintenance time (vacuum, index rebuild, restore) for a partition of size x (MEASURED on production-shaped data); W\_maint = DECLARED window.
- [DAT-008.04] **Use:** maintenance that cannot finish in its window never finishes; measure T\_maint at several sizes and pick the largest size that fits. **Limit:** maintenance time also grows with write rate; re-measure when traffic changes.

**E-52 Partition count**

```latex
P = \left\lceil \frac{S_{horizon}}{x_{unit}} \right\rceil, \qquad S_{horizon} = S_{now}(1 + g) \quad \text{or, for time partitions,} \quad P = \left\lceil \frac{R}{\Delta} \right\rceil
```

- **Variables:** S\_now = table size (MEASURED); g = growth (M-72); R = retention (DECLARED with source); Δ = partition interval, chosen as Δ ≤ x\_unit / r\_ingest.
- **Use:** too few partitions break maintenance and too many slow planning (E-54); compute at design time and whenever growth changes. **Limit:** uneven tenants make some partitions far larger; check the largest, not the average.

**E-53 Partition pruning ratio**

```latex
\pi = \frac{P_{scanned}}{P_{total}} \le \pi_{max}
```

- **Variables:** P\_scanned from query plans (MEASURED per read path); π\_max DECLARED.
- [DAT-008.05] **Use:** a query touching every partition pays partitioning's overhead with none of its benefit; every read path on a partitioned table must filter on the partition key. **Limit:** runtime pruning depends on parameter values; test with real ones.

**E-54 Planning cost of partition count**

```latex
P_{max} = \max\{\, P : Q_q\big(t_{plan}(P)\big) \le b_{plan} \,\}
```

- **Variables:** t\_plan(P) = planning time with P partitions (MEASURED); b\_plan = DECLARED share of the hop budget for planning (M-41).
- **Use:** each partition adds planning and locking work to queries that cannot prune; keep E-52's count at or below P\_max before shortening intervals, and archive cold partitions. **Limit:** engine upgrades change this curve; re-measure.

**E-55 Retention through partition drops**

```latex
n_{drop}(P_{period}) = \frac{P_{period}}{\Delta}, \qquad S_{retained} = R\, r_{ingest}
```

- **Variables:** P\_period = scheduling period; Δ = partition interval; R = retention; r\_ingest = bytes written per second (MEASURED).
- **Use:** dropping a partition is instant while deleting its rows is slow and bloats; run drops as lifecycles that check legal holds first (DC-133). **Limit:** one held row blocks its whole partition's drop, so holds need their own storage.

**E-56 Shard count** (M-164)

```latex
N_{shards} = \max_r \left\lceil \frac{(1+g)\sum_t u_{t,r}}{C_r} \right\rceil
```

- **Variables:** u\_t,r = tenant usage of resource r (M-160); C\_r = shard capacity at ρ\_max (M-71); g = growth.
- **Use:** the lower bound on shards across all resources for capacity planning and onboarding forecasts; add the measured packing overhead because tenants cannot split. **Limit:** a lower bound only.

**E-57 Tenant share of a shard** (M-161)

```latex
s_t = \max_r \frac{u_{t,r}}{C_r} \le s_{max}
```

- **Variables:** as in E-56; s\_max DECLARED.
- **Use:** a tenant above s\_max dominates its neighbours; evaluate continuously and move such tenants up a tier (DC-70). **Limit:** resources peak at different times; use each resource's own peak.

**E-58 Skew between shards** (M-165)

```latex
k_r = \frac{\max_s U_{s,r}}{\tfrac{1}{N}\sum_s U_{s,r}} \le k_{max}
```

- **Variables:** U\_s,r = usage of shard s for resource r (MEASURED); k\_max DECLARED.
- **Use:** the busiest shard, not the average one, sets latency and saturation; above k\_max, move the tenants contributing most to its dominant resource. **Limit:** moving large tenants costs freezes (E-50); weigh against the gain.

**E-59 Data moved when adding one node**

```latex
f_{modulo} = \frac{n}{n+1}, \qquad f_{consistent} \approx \frac{1}{n+1}
```

- **Variables:** n = nodes before adding one; f = fraction of keys that change node.
- [DAT-008.06] **Use:** shows why hash-modulo routing is forbidden (DC-84): one new node moves almost everything, so route through a directory and use consistent hashing only as default placement behind it. **Limit:** the consistent-hashing figure is an expectation; uneven virtual nodes add variance.

**E-60 Hot-key limit** (M-106)

```latex
\lambda_{key,max} \le \mu_c
```

- **Variables:** λ\_key,max = rate of the busiest ordering key (MEASURED); μ\_c = processing rate of one consumer or shard for that key (MEASURED).
- **Use:** per-key ordering pins a key to one worker, so more partitions cannot help; if violated, use a finer aggregate key or redesign the hot entity. **Limit:** short bursts can exceed it; absorb them with a bounded queue.

**E-61 Topic partition count** (M-105)

```latex
P_{topic} = \left\lceil \max\left(\frac{\lambda_{peak}(1+g)}{\mu_p},\; \frac{\lambda_{peak}(1+g)}{\mu_c}\right) \right\rceil
```

- **Variables:** μ\_p, μ\_c = per-partition produce and per-consumer processing rates (MEASURED); λ\_peak; g = growth.
- **Use:** changing partition count later breaks ordering (Integration Contract I-181), so size every keyed topic for the planning horizon at creation. **Limit:** too many partitions raise broker overhead; check the broker's documented limits.

**E-62 Tenant move duration**

```latex
T_{move} = \frac{S_t}{r_{copy}} + T_{catchup} + T_{freeze} + Q_q(T_{verify}), \qquad r_{stream} > \lambda_t
```

- **Variables:** S\_t = tenant bytes (MEASURED); r\_copy = copy throughput within the throttle (M-81, M-169); r\_stream = change-apply throughput on the target; λ\_t = tenant change rate.
- **Use:** plans move windows and shows whether catch-up can finish at all; if r\_stream ≤ λ\_t, move at a quieter time or raise apply throughput. **Limit:** copying competes with live traffic on both shards.

**E-63 Rebalancing parallelism**

```latex
m_{parallel} = \left\lfloor \frac{H_{source} \cdot C}{\ell_{move}} \right\rfloor, \qquad T_{rebalance} = \frac{\sum_j T_{move,j}}{m_{parallel}}
```

- **Variables:** H\_source = headroom of the busiest source shard (M-73); C = its capacity; ℓ\_move = load one move adds (MEASURED in rehearsal); T\_move,j from E-62.
- **Use:** too many parallel moves overload the shard they are meant to relieve; plan rebalances in waves of m\_parallel. **Limit:** moves also load target shards; take the minimum over sources and targets.

**E-64 Writes routed with a stale placement**

```latex
N_{stale} \le \lambda_t \cdot TTL_{placement}
```

- **Variables:** λ\_t = tenant write rate; TTL\_placement = router cache lifetime (M-118).
- **Use:** after a move, routers with a cached old placement send writes that fencing rejects (DC-88) and clients retry; choose the TTL so N\_stale stays within the tenant's tolerated retry burst. **Limit:** a per-router bound; multiply by router count for the fleet.

### B.5 Caching (E-65 to E-80)

**E-65 Database load behind a cache**

```latex
\lambda_{db} = \lambda_r (1 - h) + \lambda_w
```

- **Variables:** λ\_r, λ\_w = read and write rates reaching the data layer (MEASURED, peak); h = cache hit ratio for those reads (MEASURED per key family).
- **Use:** shows how much load the cache removes; writes always reach the database, so the database is sized for λ\_w plus misses. **Limit:** h varies by key family and time; use the lowest measured family-weighted value at peak.

**E-66 Required hit ratio**

```latex
h_{req} = 1 - \frac{C_{db} - \lambda_w}{\lambda_r}, \qquad C_{db} \le \lambda_w \;\Rightarrow\; \text{infeasible}
```

- **Variables:** C\_db = database read-plus-write capacity at ρ\_max (M-71); λ\_r, λ\_w as in E-65.
- [DAT-008.07] **Use:** the hit ratio the cache must prove (DC-156) for miss traffic plus writes to fit; if writes alone exceed capacity, no cache helps and the database must scale. **Limit:** assumes a miss costs the same as an average read; expensive misses need weighting by measured cost.

**E-67 Mean read latency with a cache**

```latex
E[L] = L_c + (1 - h)\,(L_{db} + L_{fill})
```

- **Variables:** L\_c = cache lookup time; L\_db = database read time; L\_fill = time to write the value back (all MEASURED).
- **Use:** a miss costs more than no cache at all, so low-hit-ratio caches can slow reads down; remove caches where E\[L\] is not better than L\_db. **Limit:** means hide tails; budget with quantiles of each term (M-41).

**E-68 Cache size from the miss-ratio curve**

```latex
S_{cache} = \min\{\, S : h(S) \ge h_{req} \,\}
```

- **Variables:** h(S) = hit ratio as a function of cache size (MEASURED by replaying a sampled key trace through simulated cache sizes); h\_req from E-66.
- **Use:** sizes the cache from evidence instead of guessing; recompute when key popularity changes. **Limit:** the curve depends on the eviction policy simulated; simulate the one deployed.

**E-69 TTL bound** (M-118)

```latex
TTL \le S_{max} - Q_q(T_{fill})
```

- **Variables:** S\_max = DECLARED staleness tolerance of the data; T\_fill = time from database read to cache write (MEASURED).
- **Use:** TTL is the staleness ceiling when an invalidation is lost; derive it per key family from the business tolerance. **Limit:** a short TTL lowers the hit ratio, so check E-66 after choosing it.

**E-70 Staleness with invalidation**

```latex
S_{eff} = Q_q(T_{inval}) \le S_{max}
```

- **Variables:** T\_inval = time from commit to the invalidation reaching the cache (MEASURED from outbox and invalidator timestamps).
- **Use:** invalidation, not TTL, sets normal staleness; if Q\_q(T\_inval) exceeds S\_max, that data may not be cached (IX-A.2). **Limit:** lost invalidations fall back to the TTL bound (E-69).

**E-71 Stampede size without coalescing**

```latex
N_{dup} \approx \lambda_{key}\, t_{recompute}
```

- **Variables:** λ\_key = request rate of one key (MEASURED); t\_recompute = time to rebuild its value (MEASURED).
- **Use:** the number of duplicate database reads when a hot key expires; above the declared limit, coalesce (single-flight per process, lease across processes, DC-155). **Limit:** many keys expiring together multiply this; add TTL jitter (M-119).

**E-72 Probabilistic early refresh (XFetch)**

```latex
t_{now} - \delta\, \beta\, \ln(\mathrm{rand}()) \ge t_{expiry} \;\Rightarrow\; \text{refresh now}
```

- **Variables:** δ = time the last recomputation took (MEASURED, stored with the value); β = DECLARED eagerness (β > 1 refreshes earlier); rand() uniform on (0, 1\]; t\_expiry = the entry's expiry ([Vattani et al.](https://cseweb.ucsd.edu/~avattani/papers/cache_stampede.pdf)).
- **Use:** hot keys are refreshed by one early reader before they expire, without locks; apply to keys where E-71 exceeds its limit. **Limit:** with no lock, a few parallel refreshes can still happen.

**E-73 Warm-up after cache loss**

```latex
\lambda_r\,(1 - h(t)) + \lambda_w \le C_{db}
```

- **Variables:** h(t) = hit ratio during warm-up, rising from 0 (MEASURED in drills); other terms as in E-65 and E-66.
- **Use:** a cold cache sends all reads to the database; while the inequality fails, rate-limit fills and shed or degrade reads (DC-157). **Limit:** warm-up is fastest for hot keys; cold keys can keep h low for a long time.

**E-74 Cache memory**

```latex
M = \frac{N_{keys}\,(k + v + o)}{1 - \varepsilon_{frag}}
```

- **Variables:** N\_keys = keys at S\_cache (E-68); k, v = mean key and value bytes; o = per-entry overhead; ε\_frag = fragmentation (all MEASURED on a sample).
- **Use:** sizes cache nodes and shows the cost of large values; compress or split values that dominate M. **Limit:** value size distributions are skewed; size for the measured large-value tail.

**E-75 Two-tier hit ratio**

```latex
h_{total} = h_1 + (1 - h_1)\, h_2
```

- **Variables:** h\_1 = in-process (L1) hit ratio; h\_2 = shared (L2) hit ratio on L1 misses (both MEASURED).
- **Use:** shows what L1 adds on top of L2; keep L1 only where it lifts h\_total or protects hot keys (E-79). **Limit:** L1 copies multiply staleness paths (E-76).

**E-76 Two-tier staleness**

```latex
S_{L1} \le \min\big(TTL_1,\; Q_q(T_{inval}) + Q_q(T_{broadcast})\big) \le S_{max}
```

- **Variables:** TTL\_1 = L1 lifetime; T\_broadcast = time for an eviction message to reach all instances (MEASURED).
- [DAT-008.08] **Use:** L1 is stale longer than L2 because evictions must reach every instance; keep TTL\_1 short enough that the bound holds even if broadcasts are lost. **Limit:** instances that miss broadcasts rely entirely on TTL\_1.

**E-77 Surviving cache loss**

```latex
\lambda_r + \lambda_w \le C_{db} \quad \text{or a declared degraded mode}
```

- **Variables:** as in E-65 and E-66 at peak.
- **Use:** decides whether the database can carry all traffic without the cache or whether DC-157's degraded mode is mandatory; this is the line between "cache for speed" and "cache for survival". **Limit:** when the cache is needed for survival, its availability enters the route's dependency chain (E-38).

**E-78 Invalidation load**

```latex
\lambda_{inv} = \lambda_w\, k_{keys/write}
```

- **Variables:** k\_keys/write = cache keys affected by one write (from the key design; MEASURED).
- **Use:** shows how writes become cache traffic; keep λ\_inv within the cache's measured write capacity, reducing keys per write if needed. **Limit:** list and aggregate caches can make k\_keys/write large; prefer caching entities over lists.

**E-79 Hot-key copies**

```latex
n_{copies} = \left\lceil \frac{\lambda_{key}}{\mu_{node}\, \rho_{max}} \right\rceil
```

- **Variables:** λ\_key = request rate of the hot key (MEASURED); μ\_node = requests one cache node serves per second (MEASURED); ρ\_max from M-71.
- **Use:** a key hotter than one node can serve needs replicated copies (L1 or suffixed keys); compute when per-key rate monitoring flags a key (DC-159). **Limit:** each copy is another invalidation target (E-78).

**E-80 Benefit of caching a key family**

```latex
\lambda_r\, h\, c_{db} \;>\; c_{cache} + \lambda_{inv}\, c_{inv}
```

- **Variables:** c\_db = cost of one database read; c\_cache = cost per second of the cache capacity for the family; c\_inv = cost of one invalidation (all MEASURED or DOCUMENTED, in the same unit).
- **Use:** caches only key families that pay for themselves in cost or latency; remove the rest to cut staleness risk. **Limit:** survival value (E-77) can justify a cache even when this inequality fails.

