### G.20 Concurrency limits and queues (Little's law, Integration bulkhead)

```latex
\begin{aligned}
L &= \lambda\, W \\
c &\ge \lceil \lambda\, W \rceil + h \\
u &= \frac{\lambda\, E[S]}{c} < 1 \quad\text{for a stable queue}
\end{aligned}
```

`L` is the average number of calls in flight, `lambda` the arrival rate, `W` the average time in the system, `c` the bulkhead limit, `h` the headroom, `E[S]` the mean service time and `u` the utilisation. A bulkhead below `lambda W` rejects steady traffic; utilisation at or above one makes the queue grow without bound.

### G.21 Token bucket for vendor quotas (Integration I-44, reference form)

```latex
\begin{aligned}
\tau(t) &= \min\big(B,\ \tau(t_0) + r\,(t - t_0)\big) \\
\text{admit} &\iff \tau(t) \ge 1, \quad\text{then}\ \tau \leftarrow \tau - 1 \\
A(T) &\le B + r\, T \quad\text{for every window of length } T
\end{aligned}
```

`B` is the burst size, `r` the refill rate and `A(T)` the number of calls admitted in a window of length T. Per-tenant fair share splits `r` in proportion to weights: `r_i = r w_i / sum_j w_j`.

### G.22 Availability with retries and fallbacks

```latex
\begin{aligned}
a_i' &= 1 - (1 - a_i)^{\,n_i} \qquad a_i'' = 1 - (1 - a_i)(1 - a_{fallback}) \\
A'_{chain} &= \prod_{i=1}^{n} a_i' \\
A_{TELL} &= a_{service}\, a_{store} \qquad A_{ASK} = a_{service}\, a_{store}\, a_{callee} \\
a = 0.999,\ n = 3:\quad a' &= 1 - 10^{-9}
\end{aligned}
```

The first line assumes independent failures, so it is an upper bound. The last two lines show the point of TELL: the callee's availability does not appear in the request path.

### G.23 Quorum joins

If each of the N branches succeeds independently with probability q, the join with quorum n is satisfied with probability

```latex
P(s \ge n) = \sum_{k=n}^{N} \binom{N}{k}\, q^{\,k}\, (1 - q)^{N-k}
\qquad N = 5,\ n = 3,\ q = 0.9:\quad P \approx 0.9914
```

The early failure rule in G.9 does not change this probability. It only shortens the time to a known failure.

### G.24 Saga outcomes and manual items

Let step j fail after its retries with probability f\_j, and compensation i fail after its retries with probability g\_i. The first failure happens at step j with probability

```latex
\begin{aligned}
\pi_j &= \Big(\prod_{i<j} (1 - f_i)\Big)\, f_j \\
P_{complete} &= \prod_{j=1}^{m} (1 - f_j) \\
P_{compensated} &= \sum_{j=1}^{m} \pi_j \prod_{i<j} (1 - g_i) \\
P_{manual} &= \sum_{j=1}^{m} \pi_j \Big(1 - \prod_{i<j} (1 - g_i)\Big) \\
P_{complete} + P_{compensated} + P_{manual} &= 1
\end{aligned}
```

`P_manual` is the rate of manual items, so it is the number to put on the dashboard and in the runbook sizing. It falls when the compensation failure probabilities g\_i fall, which is why compensations get their own retry parameters.

### G.25 Why a unique key gives effectively-once (H-81)

Let E(kappa) be the number of times the effect for key kappa is applied, and let the effect and the insert into `step_results` happen in one unit of work under a unique constraint on kappa.

```latex
\begin{aligned}
E(\kappa) &= \big|\{\text{committed inserts with key } \kappa\}\big| \\
&\le 1 \qquad\text{(the unique constraint admits one insert per key)} \\
d \ge 1 \text{ deliveries} &\Rightarrow E(\kappa) = 1 \quad\text{once any delivery has committed}
\end{aligned}
```

[HAR-008.01] Concurrent deliveries race for the insert. One commits, the others read its result. A key that changes between retries breaks the argument, which is why the key never contains the attempt number or a time.

### G.26 Fencing safety (H-63)

Let the accepted commands for one step be c\_1, c\_2, ... in the order they were accepted, and f(c) the token of command c.

```latex
\begin{aligned}
\text{after accepting } c_1:\quad f_{max} &\ge f(c_1) \\
\text{accepting } c_2 \text{ requires}:\quad f(c_2) &\ge f_{max} \ge f(c_1) \\
\Rightarrow\quad f(c_1) \le f(c_2) \le \dots &\quad\text{(accepted tokens never go down)}
\end{aligned}
```

[HAR-008.02] A worker whose lease was replaced holds a smaller token than the new holder, so its commands are refused. The lease must also outlive the work it protects:

```latex
L_{lease} \;\ge\; d_{task} + \epsilon_{skew}
```

### G.27 Sizing the outbox relay (reference form, M/M/1 model)

With events arriving at rate lambda and a relay that publishes at rate mu, the time from commit to publish is exponential with rate mu - lambda when lambda < mu.

```latex
\begin{aligned}
P(\text{lag} > t) &= e^{-(\mu - \lambda)\, t} \\
p_{99}(\text{lag}) &= \frac{\ln 100}{\mu - \lambda} \;\le\; L_{99} \\
\Rightarrow\quad \mu &\ge \lambda + \frac{\ln 100}{L_{99}}
\end{aligned}
```

`L_99` is `outbox_lag_p99_seconds`. For example, with 100 events per second and `L_99` = 5 s, the relay needs at least 100 + 0.92 = about 101 events per second. A relay at exactly the arrival rate has no stable lag.

### G.28 Error budget and time to exhaustion

```latex
E_{allowed} = (1 - S)\, Q_{T} \qquad
B = \frac{F_w / Q_w}{1 - S} \qquad
T_{exhaust} = \frac{T_{period}}{B}
```

A burn rate of 1 uses exactly the whole budget by the end of the period. A burn rate of 14.4 in a 30-day period empties the budget in two days, which is why the fast window uses a high threshold and the slow window a low one.

### G.29 Expected wait with jitter and the effect on herds

```latex
E[w_k] = \tfrac{1}{2}\,\min\big(w_{cap},\ w_0\, 2^{\,k-1}\big)
\qquad
\text{peak rate:}\quad \frac{N}{\delta} \;\longrightarrow\; \frac{N}{W_{jitter}}
```

N clients that retry in step all hit the dependency within the same short instant. Spreading them uniformly over a window `W_jitter` cuts the peak rate by the ratio of the window to the instant. The same reasoning is behind jittered schedules (Integration I-160).

### G.30 Which parameter each formula needs

| Formula | Registry parameters it reads | Rule |
| --- | --- | --- |
| G.2, G.3, G.18, G.19 | `route.deadline`, `step.deadline`, `retry.max_attempts`, `timeout.request`, `retry.backoff` | I-94, H-42 |
| G.6, G.7, G.17 | `retry.budget_ratio`, `retry.budget_ratio_cap` | H-41 |
| G.8 | breaker thresholds and cool-down | I-44 |
| G.13, G.27 | `outbox_lag_p99_seconds`, `max_staleness` | TELL, SHARE |
| G.14, G.28 | SLO target, fast and slow windows | Integration observability |
| G.9, G.23 | join rule and quorum size | O-31 |
| G.10, G.24 | `compensation.retry.max_attempts`, `compensation.retry.backoff` | I-152, C-46 |
| G.11, G.25 | idempotency key template | H-81 |
| G.12, G.26 | lease duration, clock skew bound | H-63 |

### G.31 Proof: retry amplification and the shared budget (H-40, H-41, IV.1)

**Claim.** (i) One step makes at most a·m calls to one dependency, so the CI check a·m <= `retry.amplification_cap` (IV.1) bounds the worst case. (ii) With independent failures, the success probability and expected calls follow. (iii) One shared budget bounds the load at (1 + rho) times the first calls for every failure rate; two separate budgets do not.

[HAR-008.03] **Assumptions.** a = `retry.max_attempts`, m = `step.retry.max_attempts` (engine dispatches, the first included). A1: only the adapter and the engine retry (IV.1, row "Never"). A2: the engine re-dispatches only after the adapter has returned. A3, for (ii) only: each call fails independently with probability p. A4, for (iii): every call of a logical operation after its very first, from either layer, takes one token from the provider budget, which admits at most rho·Q\_w such calls in window w. The first call of an engine re-dispatch is such a call, not a new first call.

```latex
\begin{aligned}
&\text{(i)}\quad N = \sum_{j=1}^{m'} N_j, \quad m' \le m, \quad N_j \le a \;\Longrightarrow\; N \le a\, m \le \texttt{retry.amplification\_cap} \\
&\text{(ii)}\quad P_{success} = 1 - p^{\,a m}, \qquad E[N] = \sum_{k=0}^{am-1} \Pr[N > k] = \sum_{k=0}^{am-1} p^{\,k} = \frac{1 - p^{\,a m}}{1 - p} \\
&\text{(iii)}\quad T_w = Q_w + R_w^{adapter} + R_w^{engine} \;\le\; (1 + \rho)\, Q_w \\
&\text{two budgets:}\quad T_w \;\le\; (1 + \rho_a)(1 + \rho_e)\, Q_w \;=\; (1 + \rho_a + \rho_e + \rho_a \rho_e)\, Q_w
\end{aligned}
```

**Proof.** (i) By A1 every call of the step belongs to exactly one dispatch. Dispatch j makes N\_j <= a calls (the adapter's loop bound) and there are m' <= m dispatches. Summing gives N <= am. (ii) By A2 the calls form one sequence of at most am attempts that stops at the first success. The step fails only if all am fail, which by A3 has probability p^(am). For k < am, N > k exactly when the first k calls failed, so Pr\[N > k\] = p^k, and E\[N\] is the sum of these tail probabilities. (iii) By A4 the retries of both layers together are at most rho·Q\_w (G.6); add the Q\_w first calls. The bound contains neither p, a nor m, so it holds in a full outage (p = 1). With two budgets, the adapter counts each engine re-dispatch as a new first call: its first calls grow to (1 + rho\_e)Q\_w and its own retries add rho\_a of that, giving the product, which exceeds 1 + rho whenever both ratios are positive. ∎

The duration bound of G.19 follows from the same partition: each dispatch lasts at most a·t\_request plus its a − 1 longest waits, and by A2 dispatches do not overlap.

**Constrains.** `retry.amplification_cap` >= a·m for every step. A4 is a requirement on the budget implementation: if a re-dispatch is counted as a first call, (iii) degrades to the two-budget product. The cap in IV.1 counts forward calls only; a compensation that calls the same dependency adds a·m\_c (m\_c = `compensation.retry.max_attempts`), so the worst case for one step and its compensation is a(m + m\_c).

### G.32 Proof: the key template is injective and stable across retries (H-81)

[HAR-008.04] **Claim.** (i) Two different scopes never produce the same key. (ii) Every attempt of the same logical vendor call produces the same key. (iii) With random identifiers of b bits, the probability that two live operations share a key is at most n(n − 1)/2^(b+1).

**Assumptions.** B1: no part contains the separator `:`. B2: no identifier part equals a reserved word of the template, R = {`outcome`, `stage`, `i`, `n`, `v`, `compensate`}. B3: given the same step input, the code path reaches the same vendor call sites in the same order (the determinism that replay already needs; time is read once, Core Domain DM-48). B4: instance and operation ids are uniform over 2^b values, and n of them are alive within the retention of the key store.

```latex
\begin{aligned}
&\text{(i)}\quad \kappa = p_1 \,\|\, p_2 \,\|\, \dots \,\|\, p_r,\ \ p_i \in (\Sigma \setminus \{:\})^{+} \text{ (B1)}, \ \ \mathrm{parse} \text{ deterministic (B2)} \;\Rightarrow\; \big(\kappa(x) = \kappa(y) \Rightarrow x = y\big) \\
&\text{(ii)}\quad \kappa_v = \kappa_{parent} \,\|\, v \,\|\, \text{integration} \,\|\, \mathrm{ord}(\text{call site}), \qquad \mathrm{ord} \perp \text{attempt index} \;\Rightarrow\; \kappa_v^{(1)} = \kappa_v^{(k)} \ \ \forall k \\
&\text{(iii)}\quad \Pr\big[\exists\, i < j : id_i = id_j\big] \;\le\; \sum_{i<j} 2^{-b} = \binom{n}{2} 2^{-b} = \frac{n(n-1)}{2^{\,b+1}} \quad\Rightarrow\quad b \ge \log_2 \frac{n(n-1)}{2\, p_{max}}
\end{aligned}
```

**Proof.** (i) By B1, splitting a key on `:` returns its parts uniquely, so equal keys have equal part sequences. Parts 1 to 3 are tenant, process or feature, and instance or operation id. Part 4 decides the family: `v` means a request-path vendor key, `outcome` or `stage` an outcome or stage key, anything else a step id, and B2 makes these three cases disjoint. After a step key every further part starts with a marker of fixed arity (`i` and `n` take one part, `compensate` none, `v` two), so each prefix fixes the next rule and every key has exactly one parse. Equal keys therefore have equal parses, which are equal scopes. (ii) The parent key contains no attempt number and no time (template). By B3 the ordinal is a function of the input and the call site only, so every attempt and every engine re-dispatch computes the same key, and G.25 applies it once. If the ordinal counted attempts, every attempt would carry a new key, pass the unique check, and the effect could be applied up to a·m times (G.31). (iii) Union bound over the C(n, 2) pairs, each equal with probability 2^(−b) by B4; this is the exact upper form of the approximation in Measurement M-125, since 1 − e^(−x) <= x. ∎

Counterexamples when an assumption fails. Without B1, instance `x:outcome` with step `completed` gives `<t>:<p>:x:outcome:completed`, the outcome key of instance `x`; the step would receive the stored outcome result and apply nothing. Without B2, step `stage` with its compensation gives `<instance key>:stage:compensate`, the key of a declared stage named `compensate`.

**Constrains.** The validator of identifiers (B1, B2), the bit length b of random ids, and the retention of `step_results` and `operation_ledger`, which sets n. The tenant prefix makes cross-tenant equality impossible whatever b is. *Illustrative:* b = 122 random bits and n = 10^9 live ids give p <= 9.4 × 10^(−20).

### G.33 Proof: exactly-once effect from outbox and inbox (H-53, Structure G-09)

[HAR-008.05] **Claim.** For a state change s that emits event e, and a consumer handler h: if s commits, the effect of h for e is applied exactly once; if s does not commit, it is never applied.

**Assumptions.** C1: the producer writes s and the outbox row o\_e in one transaction; the consumer writes the inbox row (e, h) into `processed_events` and its effect in one transaction, under a unique key on (e, h). C2: the relay keeps publishing a committed row until the broker acknowledges it, and the broker keeps redelivering until the consumer acknowledges. C3: the consumer acknowledges only after its transaction commits. C4: the effect writes only the consumer's own store (an external effect goes through a key, G.25). C5: the inbox keeps (e, h) for at least the longest redelivery window (V.4).

```latex
\begin{aligned}
&\text{committed}(s) \iff \text{committed}(o_e) && \text{(C1)} \\
&E(e,h) = \big|\{\, \text{committed consumer transactions that inserted } (e,h) \,\}\big| \;\le\; 1 && \text{(C1, C4, C5)} \\
&E(e,h) = 0 \;\Rightarrow\; \text{no acknowledgement} \;\Rightarrow\; \text{another delivery} && \text{(C2, C3)} \\
&\text{committed}(s) \;\Rightarrow\; \Diamond\, E(e,h) = 1, \qquad \neg\,\text{committed}(s) \;\Rightarrow\; \Box\, E(e,h) = 0
\end{aligned}
```

[HAR-008.06] **Proof.** No phantom: the relay reads only committed rows, and by C1 o\_e is committed exactly when s is, so an uncommitted s never yields a delivery. At most once: by C4 the effect is applied only inside a transaction that also inserted (e, h); by the unique key at most one such transaction commits while the row is retained, and C5 covers every redelivery; a crash before commit rolls back both writes. At least once: while E(e, h) = 0 no consumer transaction has committed with the insert, so by C3 nothing was acknowledged and by C2 the event is delivered again; a delivery that finds (e, h) present implies an earlier commit, so E = 1 already. ∎

Each assumption names the bug that breaks it: acknowledge before commit (C3) loses the effect; an effect outside the transaction (C4) applies it twice after a crash between effect and commit; a short inbox retention (C5) applies it again after the row expires.

### G.34 Proof: the outcome step never leaves state and event in disagreement (H-50, INV-06)

[HAR-008.07] **Claim.** In every reachable state, including after a crash at any point, (I1) the owner's outcome record exists if and only if its event exists; (I2) a terminal engine state implies both exist; (I3) at most one outcome is recorded per instance; (I4) recovery from `completing(o)` reaches `o` or a manual item and never writes a second record.

**Assumptions.** D1: the owner writes `process_outcome`, the outbox event and the `step_results` row of key kappa\_o in one unit of work (V.1 step 2, V.4). D2: the engine persists `completing(o)` before it dispatches, and persists the terminal state `o` only after it receives success. D3: `completing(o)` has no transition to `completing(o')` with o' different from o. D4: every re-dispatch uses kappa\_o = `<instance key>:outcome:<o>` (H-81).

```latex
\begin{aligned}
&\text{(I1)}\quad O(o) \iff Ev(o) \iff S(\kappa_o) && \text{(D1)} \\
&\text{(I2)}\quad \sigma = o \;\Rightarrow\; O(o) \wedge Ev(o) && \text{(D2)} \\
&\text{(I3)}\quad \big|\{\, o : O(o) \,\}\big| \le 1 && \text{(D3, D4, G.25)} \\
&\text{reachable } (\sigma, O) \in \big\{ (\mathrm{completing}(o), \bot),\ (\mathrm{completing}(o), o),\ (o, o) \big\} \qquad (o, \bot) \text{ unreachable}
\end{aligned}
```

**Proof.** (I1) D1 is one transaction: a crash commits all three rows or none. (I2) By D2 the engine writes `o` only after a success reply, and the owner replies success only after its unit of work committed; nothing deletes the rows. (I3) By D3 only one outcome o is ever dispatched for an instance, by D4 always under the same key, and the unique key admits one committed unit of work for it. (I4) Case analysis of a crash. Before dispatch: (completing, ⊥); recovery dispatches. Owner rolled back: (completing, ⊥) again. Owner committed but the reply or the engine was lost: (completing, o); the re-dispatch under kappa\_o finds the stored result and returns it without writing, and the engine moves to (o, o). No transition reaches (o, ⊥). ∎

[HAR-008.08] The design H-50 replaced wrote the terminal state and the event to two stores in two transactions, where a crash between them reaches exactly the forbidden pair. D3 is not stated in V.1; if a cancel signal could move `completing(completed)` to `completing(cancelled)`, I3 fails.

### G.35 Proof: nested deadlines and the ASK depth limit (H-42, H-12, Measurement M-18, M-44)

**Claim.** (i) If every hop's deadline is at most its parent's deadline minus a non-negative reserve, no work at any depth outlives the root deadline. (ii) The deepest feasible hop is bounded by the overheads along the chain, so `ask.max_depth` has an upper limit that the budget, not taste, sets. (iii) The availability floor of a chain of k hops is 1 minus the sum of their unavailabilities, with no independence assumption.

**Assumptions.** Hop 0 is the root with absolute deadline delta\_0 = start + D. Hop j+1 receives delta\_(j+1) <= delta\_j − r\_j with reserve r\_j >= 0 (G.3, M-44). Every attempt at hop j has a timeout no longer than delta\_j minus the current time (G.3). F\_j is the event that hop j fails.

```latex
\begin{aligned}
&\text{(i)}\quad \delta_j \;\le\; \delta_0 - \sum_{i<j} r_i \;\le\; \delta_0 \qquad \forall j \\
&\text{(ii)}\quad k^{*} = \max\Big\{\, k : \sum_{j<k} \big(Q_q(t_{self,j}) + r_j\big) + Q_q(L_k) \le D \,\Big\}, \qquad \texttt{ask.max\_depth} \le k^{*} \\
&\text{(iii)}\quad \Pr\Big[\bigcup_{j=1}^{k} F_j\Big] \le \sum_{j=1}^{k} \Pr[F_j] \;\Rightarrow\; A_{chain} \ge 1 - \sum_{j=1}^{k} (1 - A_{L,j})
\end{aligned}
```

[HAR-008.09] **Proof.** (i) Induction on j: true for j = 0; if it holds for j, then delta\_(j+1) <= delta\_j − r\_j <= delta\_0 − sum over i <= j of r\_i. Every attempt at hop j ends by delta\_j <= delta\_0. (ii) The deepest hop k must still have D\_rem >= Q\_q(L\_k) (M-43), and by (i) its remaining time is at most D minus the reserves and own work of the hops above it; a deeper chain leaves a negative or too-small budget whatever the depth parameter says. (iii) Boole's inequality; the chain succeeds only if no hop fails. ∎

[HAR-008.10] A STEP resets the ASK depth to 0 (H-12) but not the time: the step's deadline is still the minimum with the process remainder (G.3), so (i) holds across the reset. Deadlines carried as a remaining duration (HE-20) are late at the callee by the one-way transit time; r\_j must therefore cover both directions of the network, which is how `t_return` in M-44 has to be measured for (i) to hold.

