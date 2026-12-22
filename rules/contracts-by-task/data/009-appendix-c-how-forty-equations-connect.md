## Appendix C: How Forty Equations Connect

Forty of the equations form one connected model: measured traffic and cache behaviour set database load, load sets latency and capacity, latency and recovery set availability, and partitioning and sharding change all three. A change to any input is traced along these links before any parameter is changed.

&#91;embedded content: equation dependencies · 5 clusters, 40 equations\]

| Equation | Takes its inputs from | Feeds into | The link |
| --- | --- | --- | --- |
| E-65 Database load behind cache | Measured λ\_r, λ\_w, h | E-03, E-24, E-66 | Misses plus writes are the database's real arrival rate |
| E-66 Required hit ratio | E-03 (C\_db), E-65 | E-73, cache sizing (E-68) | Capacity left after writes fixes how good the cache must be [DAT-009.01] |
| E-73 Warm-up after cache loss | E-66, measured h(t) | E-48 | While warm-up exceeds capacity, reads are shed |
| E-77 Surviving cache loss | E-65, E-03 | E-38 | If the database cannot carry all reads, the cache becomes a dependency |
| E-01 Little's law | Measured λ, W | E-12, E-13 | Concurrency equals rate times time, which sizes pools |
| E-02 Utilization law | Measured U\_k, X | E-03, E-04 | Service time per resource gives μ and the bottleneck |
| E-03 Pool utilization | E-02 (μ), E-49 (λ\_dep), E-65 (λ\_db) | E-07, E-10, E-48, E-56, E-66 | Utilization sets waiting, capacity and shedding |
| E-04 Bottleneck bound | E-02 | E-03, E-10 | The slowest resource caps throughput |
| E-07 Kingman waiting | E-03 (ρ), measured c\_a, c\_s | E-11, E-12 | Waiting time becomes latency tails and connection hold time |
| E-10 Universal Scalability Law | Load tests bounded by E-04 | E-03 (ρ\_max), E-56 (C\_r) | Fitted curve gives safe utilization and shard capacity |
| E-11 Fan-out tails | E-07 (tail fraction p) | E-42, E-38 | Slow calls become bad requests against the SLO |
| E-12 Connection pool | E-01, E-07 (hold time) | E-13 | Pool per replica rolls up into the database cap |
| E-13 Connection cap | E-12, autoscaler maximum | E-38 | Exhausted connections are database unavailability |
| E-17 Scan efficiency | Query statistics | E-02, E-19 | Wasted rows raise service time and working set |
| E-19 Working set | E-17, E-52 | E-03 | Memory misses lower μ |
| E-20 Autovacuum trigger | Measured write rate | E-19, E-21 | Late cleanup bloats tables and ages transaction IDs |
| E-21 Transaction-ID limit | E-20 | E-42 | Reaching the limit stops writes and burns the whole budget |
| E-22 Effective RPO | E-25 | E-29 | Lag at failover becomes reconciliation work |
| E-23 Synchronous commit | Standby measurements, quorum q | E-41, hop budget (E-07) | Durability adds commit latency and needs replicas up |
| E-24 Archive keeps up | E-65 (λ\_w) | E-26, E-28 | Log volume decides backlog and replay time |
| E-25 Replica backlog | E-65 (λ\_w), E-62 (copy rate) | E-22, E-65 | Lag limits replica reads and sets data loss on failover |
| E-26 Disk-fill time | E-24, E-25 | E-37 | A stalled consumer becomes a primary outage |
| E-28 Restore time | E-24 (log volume), E-52 (sizes) | E-29 | Bigger data and more log mean slower restore |
| E-29 Effective RTO | E-28, E-22, E-45 (detection) | E-37 | Recovery time is the MTTR of availability |
| E-31 Restore tests | Declared risk | E-29 | Untested restores make RTO unknowable |
| E-37 Component availability | E-29 (MTTR), E-26 | E-38, E-41 | Failure and repair times give per-component availability |
| E-38 Serial availability | E-37, E-13, E-11, E-77 | E-42 | Dependencies cap what the SLO can promise |
| E-41 Quorum availability | E-37, E-23 | E-38 | Replica count and quorum decide database availability |
| E-42 Error budget | E-38, E-11, E-21 | E-43, E-62 | The SLO becomes a budget that incidents and planned work spend |
| E-43 Burn rate | E-42 | E-44 | Current failure rate against the budget |
| E-44 Alert threshold | E-43 | E-45 | Budget fractions become paging thresholds |
| E-45 Detection time | E-44 | E-29 | Alert design is the first term of RTO |
| E-48 Load shedding | E-03 (capacity), E-73 | E-49 | Overload is cut to capacity |
| E-49 Load with retries | Retry budget, E-48 | E-03 | Shed and failed requests return as retries |
| E-51 Partition unit | Maintenance measurements | E-52 | Maintenance window fixes partition size |
| E-52 Partition count | E-51, growth | E-54, E-19, E-28 | Partition sizing changes hot data and restore time |
| E-54 Planning cost | E-52 | E-07 | Too many partitions add service time to every unpruned query |
| E-56 Shard count | E-10 (C\_r), tenant usage | E-57 | Capacity per shard sets how many shards exist |
| E-57 Tenant share | E-56 | E-62 | Oversized tenants must move [DAT-009.02] |
| E-62 Tenant move | E-57, E-25 (apply rate) | E-42 (freeze through E-50), E-25 | Moves spend budget and add replication load |
