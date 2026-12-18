# DC2 Contract · Part V · Bottleneck sub-problems

Dec 17, 2026 · @Chief

**One sub-problem can hold the whole tree hostage: it sits on the critical path, its solve time has a heavy tail, and everything behind it waits.** The bottleneck is found under uncertainty, time-boxed, hedged or restarted, and kept from blocking its dependents; and the clever sub-problem gets no more effort than it is worth. Rules DC2-053 to DC2-066. Part of the Decomposition Contract v2.0.

Version 1 computes the critical path and slack (V E2, E3), bounds parallel speed-up (MA.5), detects being stuck (VI.8), allows stubs (DC-44), speculation (V E10) and spikes (DP-05), and names the hard indivisible node (DE-05). Version 2 adds what happens when the critical node’s duration is uncertain and heavy-tailed, and how to manage it.

## V.1 What makes a bottleneck

A node is a bottleneck when four things hold together: it has zero or near-zero slack, so every hour it slips the root slips; its solve time is uncertain with a long right tail; many nodes depend on its output; and it cannot be split further without a seam that fails v1’s seam test. The bottleneck index B(v) combines them (E1). A node with B(v) above `dc2.bottleneck_threshold` is a bottleneck and gets the treatment of this Part.

## V.2 Finding it under uncertainty

The deterministic critical path of v1 uses point estimates. When durations are uncertain, the critical path itself is uncertain: in some runs one chain is longest, in others another. The criticality index of a node is the share of plausible runs in which it lies on the critical path (E2). It is estimated by sampling durations from each node’s range (v1 X.8 E7, median and p90) and computing the longest path in each sample. A node with a high criticality index and a wide range is where the schedule actually breaks, and it is often not the node on the point-estimate critical path.

## V.3 Heavy tails and restarts

Many hard nodes, especially search, proof and debugging, have run times whose tail is heavy: most attempts finish quickly, a few run very long, and a long-running attempt is less likely to finish soon than a fresh one. This shows up as a decreasing hazard rate (E9). When the hazard rate decreases, restarting with a fresh random start, order or method cuts expected time, sometimes by orders of magnitude (E4). When it increases (progress accumulates, as in a long build), restarting throws work away.

The agent checks which case it is in from the node’s kind and its past runs (v1 DT-14 pattern library), and if the hazard is decreasing it runs a restart schedule. When the right cutoff is unknown, the Luby schedule (1, 1, 2, 1, 1, 2, 4, 1, ...) times a base unit is within a logarithmic factor of the best fixed cutoff without knowing the distribution.

## V.4 Hedging

Running k diverse methods on the bottleneck at once and taking the first verified result changes the tail itself: the minimum of k independent heavy-tailed times has a tail k times lighter (E5). Two methods with infinite expected time each can together have a finite one. Hedging costs k times the compute while it runs, so it is used on bottlenecks only, with at most `dc2.hedge_max` methods, and the losers are cancelled when the first verified result arrives (v1 DC-101 on fencing applies to their outputs).

Diversity is the point: two copies of the same method with the same start fail together and hedge nothing. The methods differ in algorithm, representation (II.5) or start.

## V.5 The focusing steps

The bottleneck is managed in five steps, repeated:

1. **Identify** the node with the highest bottleneck index.
2. **Exploit** it: give it the best agent, the clearest brief, the fastest checks, and never let it wait for an input or a review.
3. **Subordinate** everything else to it: other nodes are scheduled so that the bottleneck never starves, and no other node takes a resource the bottleneck needs.
4. **Elevate** it: add capacity (hedging, restarts, help), split it if a seam appears, or remove the dependency (V.6).
5. **Repeat**: once the bottleneck is relieved, another node becomes the bottleneck. Shortening a node off the critical path shortens nothing (E3).

## V.6 Keeping dependents moving

Dependents of a bottleneck need not wait idle. Three moves, all within v1:

- **Bound contract.** If dependents need only a bound on the bottleneck’s output (a size, a range, a type), the bottleneck publishes the bound first as a versioned interface (v1 Part IV), and dependents work against it.
- **Stub.** Dependents work against a stub that implements the interface and its golden example (DC-44); the stub is never merged.
- **Speculation.** Dependents work on the likely output when the expected value of speculation is positive (v1 V E10), and are tainted by v1 VIII.4 if the guess was wrong.

## V.7 Shared resources

Some bottlenecks are not nodes but shared resources: the verifier, a reviewer, the requester’s attention, a rate-limited tool. Waiting time at a shared resource grows without bound as its utilisation approaches 1, and grows faster when arrivals and service times are irregular (E6). Utilisation of every shared resource is kept at or below `dc2.max_utilization`; above it, work is batched, prioritised by bottleneck index, or a second resource is added. Questions to the requester are a shared resource and are batched (v1 DC-15 on what to ask).

## V.8 The clever sub-problem

A sub-problem can attract effort because it is interesting, elegant or close to the agent’s strengths, not because the root needs it solved well. The trap has a signature: effort on the node rises while its contribution to the root stays flat, and a cruder solution would serve the parent. The node gets a value ceiling (E8): its marginal value to the root is written at split time, and effort stops when expected remaining cost exceeds the expected gain. A time-box of `dc2.timebox_factor` times its p50 estimate triggers a review at which the agent must choose to continue, switch to the crude solution, or escalate.

## V.9 Buffers

Instead of padding every node’s estimate, the agent estimates each node at its median and places one buffer at the end of each chain and one before each merge that a chain feeds. The buffer is sized from the spread of the nodes it protects (E7), which is much smaller than the sum of their pads because their overruns do not all happen at once. Buffer consumption is the schedule’s health signal: a buffer used faster than its chain progresses triggers the replan of v1 (V E8).

## V.10 Diagrams and critical equations

**Managing a bottleneck.**

```mermaid
flowchart TD
  A["Sample durations, compute criticality index"] --> B["Bottleneck index B(v)"]
  B --> C{"B(v) above threshold?"}
  C -- no --> D["Schedule by v1 rules"]
  C -- yes --> E["Exploit: best agent, no waiting"]
  E --> F["Subordinate other nodes"]
  F --> G{"Hazard rate decreasing?"}
  G -- yes --> H["Restart schedule and hedge with diverse methods"]
  G -- no --> I["Protect accumulated progress; checkpoint"]
  H --> J["Publish bound or stub for dependents"]
  I --> J
  J --> K{"Time-box reached?"}
  K -- yes --> L["Continue, switch to crude solution, or escalate"]
  K -- no --> M{"Verified result?"}
  M -- yes --> N["Cancel hedges, merge, recompute bottleneck"]
  M -- no --> K
  N --> A
```

**Why only the bottleneck matters (critical chain with buffers).**

```mermaid
flowchart LR
  A["Node A p50"] --> B["Bottleneck p50"]
  B --> C["Node C p50"]
  C --> PB["Chain buffer"]
  F1["Feeding chain"] --> FB["Feeding buffer"]
  FB --> M["Merge"]
  PB --> M
  M --> R["Root"]
```

**E1 Bottleneck index.** With criticality index CI(v), expected duration Tᵥ, the critical path length T∞, dᵥ the number of descendants out of n nodes, and tail ratio τᵥ = p90/p50:

```latex
B(v) = \mathrm{CI}(v)\cdot\frac{\mathbb{E}[T_v]}{T_\infty}\cdot\Big(1 + \frac{d_v}{n}\Big)\cdot\frac{p_{90}(T_v)}{p_{50}(T_v)}
```

**E2 Criticality index.** Draw N samples ω of all durations; CP(ω) is the critical path in sample ω:

```latex
\mathrm{CI}(v) = \frac{1}{N}\sum_{j=1}^{N} \mathbf{1}\big[v \in \mathrm{CP}(\omega_j)\big], \qquad \mathrm{SE} = \sqrt{\frac{\mathrm{CI}(1 - \mathrm{CI})}{N}}
```

**E3 Gains only at the bottleneck, and only until it moves.** Shortening v by Δ shortens the root by no more than the gap to the longest path that avoids v. Shortening a node off the critical path gains nothing:

```latex
\Delta T_\infty = \min\big(\Delta,\ T_\infty - T_\infty^{(-v)}\big)\ \text{ if } v \in \mathrm{CP}, \qquad \Delta T_\infty = 0 \ \text{ otherwise}, \qquad T_\infty^{(-v)} = \max_{\pi \not\ni v} \mathrm{len}(\pi)
```

**E4 Restarts under a heavy tail.** With run time T, survival S(t) = P(T > t) and distribution F, restarting with cutoff t gives this expected time to success. The best fixed cutoff minimises it; the Luby schedule is within a logarithmic factor of that minimum without knowing F:

```latex
\mathbb{E}[T_{\mathrm{restart}}(t)] = \frac{\int_0^t S(u)\,du}{F(t)}, \qquad t^{*} = \arg\min_t \mathbb{E}[T_{\mathrm{restart}}(t)], \qquad \mathbb{E}[T_{\mathrm{Luby}}] = O\big(\ell^{*}\log \ell^{*}\big)
```

**E5 Hedging thins the tail.** For k independent methods, the time to the first success is the minimum. With exponential times of mean μ the mean falls to μ/k; with Pareto times of index α the tail index multiplies by k, so the mean becomes finite once kα > 1:

```latex
P\big(\min_i T_i > t\big) = \prod_{i=1}^{k} S_i(t), \qquad \text{Pareto}(\alpha, x_m):\ P(\min > t) = \Big(\frac{x_m}{t}\Big)^{k\alpha}, \quad \mathbb{E}[\min] = \frac{k\alpha\, x_m}{k\alpha - 1}\ \ (k\alpha > 1)
```

**E6 Waiting at a shared resource (Kingman).** With utilisation ρ, mean service time E\[S\], and squared coefficients of variation cₐ² of arrivals and cₛ² of service, the mean wait in queue grows as ρ/(1 − ρ). At ρ = 0.8 it is 4 times the variability term; at 0.95 it is 19 times:

```latex
W_q \approx \frac{\rho}{1 - \rho}\cdot\frac{c_a^2 + c_s^2}{2}\cdot\mathbb{E}[S]
```

**E7 Buffer size.** For a chain of nodes with median mᵢ and 90th percentile pᵢ, the buffer protects the chain’s p90 using the root of the sum of squares of the individual spreads, not their sum:

```latex
B_{\mathrm{chain}} = \sqrt{\sum_{i \in \mathrm{chain}} (p_i - m_i)^2} \ \le\ \sum_{i} (p_i - m_i)
```

**E8 The value ceiling and stop-loss.** The marginal value of solving v well is the gain in the root’s value over the best fallback for v (a crude solution, a bound, dropping an optional goal clause). Effort continues only while the expected gain of continuing exceeds its expected cost:

```latex
\mathrm{MV}(v) = U(\mathrm{root} \mid v \text{ solved}) - U(\mathrm{root} \mid \text{best fallback for } v), \qquad \text{continue} \iff P(\text{success} \mid \text{progress so far})\cdot \mathrm{MV}(v) > \mathbb{E}[\text{remaining cost}]
```

**E9 Which way the tail bends.** The hazard rate is the chance of finishing in the next instant given not finished yet. Decreasing hazard means a fresh attempt beats waiting; increasing hazard means waiting beats restarting:

```latex
h(t) = \frac{f(t)}{S(t)}, \qquad h'(t) < 0 \Rightarrow \text{restart or hedge}, \qquad h'(t) > 0 \Rightarrow \text{wait and checkpoint}
```

## V.11 Rules

| ID | Rule | Level | Mode | Check |
| --- | --- | --- | --- | --- |
| DC2-053 | For a hard root, the criticality index of every node is estimated by sampling durations (E2) before the schedule is committed, and the bottleneck index (E1) is recorded for each node | 3 | MUST | R |
| DC2-054 | A node with B(v) above `dc2.bottleneck_threshold` is managed by the focusing steps of V.5, and the record shows each step | 3 | MUST | R |
| DC2-055 | Effort to shorten work is spent on nodes on the critical path; time saved off the critical path is not reported as schedule gain (E3) | 4 | MUST | R |
| DC2-056 | Every bottleneck has a time-box of `dc2.timebox_factor` times its p50 estimate. At the time-box the agent records a decision to continue, switch to the fallback, or escalate | 3 | MUST | R |
| DC2-057 | The hazard shape of a bottleneck’s solve time is stated (E9). With decreasing hazard the node uses a restart schedule (E4); with increasing hazard it checkpoints and does not restart | 3 | MUST | R |
| DC2-058 | A hedge uses diverse methods (algorithm, representation or start), at most `dc2.hedge_max` at once, and cancels the losers and fences their outputs when the first verified result arrives | 3 | MUST | R |
| DC2-059 | Dependents of a bottleneck are given a bound contract, a stub or a speculative input when one is available (V.6), rather than left idle | 4 | MUST | R |
| DC2-060 | Utilisation of every shared resource (verifier, reviewer, requester, rate-limited tool) is kept at or below `dc2.max_utilization`, and queued work is ordered by bottleneck index (E6) | 3 | MUST | R |
| DC2-061 | Every hard node records its marginal value to the root and its fallback at split time (E8). Effort that exceeds the stop-loss of E8 stops, and the fallback is used or the case escalated | 3 | MUST | R |
| DC2-062 | Buffers are placed at the end of each chain and before each merge it feeds, sized by E7, and buffer consumption is tracked against chain progress | 4 | MUST | R |
| DC2-063 | After a bottleneck is relieved, the bottleneck index is recomputed for every node before the next scheduling decision (V.5 step 5) | 3 | MUST | R |
| DC2-064 | A verified bottleneck result is checked at the card’s full strength; time pressure on the bottleneck never lowers the verification strength (v1 DC-58) | 2 | MUST | V |
| DC2-065 | Elegance, novelty or interest is never a recorded reason to give a node effort beyond its value ceiling | 4 | MUST | A |
| DC2-066 | The agent MAY hedge a non-bottleneck node when its result gates a critical decision (Part III) and the hedge costs less than the gate’s delay | 5 | MAY | R |
