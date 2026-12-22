# Testing Contract v3.0

## Header and Scope

This contract governs how every claim in the contract set is proven by a test: which tiers exist, what runs in each, and what blocks a merge or release. The earlier Testing Contract 3.0 text was not in the repository; this text is rebuilt from what the other contracts require of it. If the original is found, compare the two before relying on either.

```yaml
---
agent_role: "Test Enforcer"
trigger: "ON_FEATURE_CREATION | ON_CODE_CHANGE | ON_PR | ON_RELEASE"
scope: "Every test of every package: unit, conformance, integration, end-to-end, real-environment, load"
mode: "Zero-compromise. MUST blocks merge and deploy; no SHOULD rules"
contract_version: "3.0.0"
governed_by: "Contract Harmonization Contract 1.0.0"
rule_prefix: "TS-"
parameter_prefix: "test."
---
```

[TST-001.01] Every rule is MUST unless labelled MAY. Conflicts resolve by Harmonization H-01. The guides in `rules/tests/` give technique; where they differ from this contract, this contract wins.

## Part I: Principles

| ID | Rule | Rests on |
| --- | --- | --- |
| TS-01 | Anything that touches persistence or the network is tested against real infrastructure of the same vendor as production. No substitute database, broker, cache or vendor API | API AP-96; Security LV-20 |
| TS-02 | No fake, in-memory, stub, mock or emulated adapter exists in any tier or in production. Every test of a port runs the real adapter against the real database, broker or vendor sandbox. A vendor with no sandbox is a question for the owner; its tests fail until it is answered | Structure Invariant A |
| TS-03 | No test or test configuration disables certificate verification, authentication, authorization, row-level security or fencing | Security TC-01 |
| TS-04 | A test of a pure rule touches no database, network, clock or random source | Core Domain DM-97 |
| TS-05 | Each test creates its own data and passes alone, in any order and in parallel | |
| TS-06 | A stale `If-Match` returns 412. 409 is for state conflicts and duplicates | API Part 0.3 |
| TS-07 | No fixed sleep. Polling uses exponential backoff with a declared total timeout | Structure R-01 |
| TS-08 | Every number (timeouts, latency limits, error rate, coverage, mutation score) is a declared `test.*` parameter with a source. An unset parameter fails its gate | Integration 0.6; Harmonization H-06 |
| TS-09 | Test names cite the rule IDs they verify | API AP-96 |
| TS-10 | A failing or flaky test is fixed or waived (Harmonization H-03). It is never skipped silently or re-run until green | Integration 0.5 rule 6 |

## Part II: Tiers

| Tier | Name | Runner | Infrastructure | Proves | Blocks |
| --- | --- | --- | --- | --- | --- |
| 1 | Unit | `scripts/test/test.unit.sh` | None (pure code only; anything that calls a port is tier 3) | Rules, machines, workflows without ports, schemas, architecture | Merge |
| 2 | Contract and conformance | `scripts/test/test.unit.sh` for published contracts; `scripts/test/test.integration.sh` for adapters | Real database, broker, cache, vendor sandbox | Handlers match the published contract; every adapter of a port behaves alike | Merge |
| 3 | Integration | `scripts/test/test.integration.sh` | Real database, broker, cache | Storage truth, outbox and inbox, concurrency, compensation | Merge |
| 4 | End-to-end and telemetry | `scripts/test/test.e2e.sh` | Full package | User flows; golden span trees; error-path telemetry (Observability Part X) | Merge |
| 5 | Real environment | `scripts/test/test.real.sh` | Deployed environment, vendor sandboxes | Wiring, identity, network policy, vendor behaviour | Release |
| 6 | Load | `scripts/test/test.load.sh` | Production-shaped data | Latency, error rate, capacity | Release |

The security tier of the Security Scanning Contract (Parts VIII and XVII to XXVII) runs beside these six.

### II.1 Verification order (TS-50)

[TST-001.04] A running service MUST be verified in this order. A step starts only after the one before it passes; a failed step is fixed first. Each step relies on the one before it: a broken API writes wrong data, so a database result read after a failed API step proves nothing.

| Step | Level | Must show |
| --- | --- | --- |
| 1 | Network | Names resolve, ports are reachable, certificates are valid, and only the allowed connections get through |
| 2 | API | Real requests from a command-line HTTP client return the expected status and body, including refused requests |
| 3 | Database | The rows those requests should write exist with the right values and tenant, and nothing else changed |
| 4 | Tracing | One trace joins the request across every hop, with no unexpected error span |
| 5 | Each service the request uses | The service's own state is right: broker (message published, consumed, lag, dead letters), cache (keys, expiry, invalidation), platform (objects applied, pods ready, events), network (policies and routes) |

A service the request does not use is recorded as not applicable. The evidence of each step is kept with the release (Integration I-188). Enforcement: REVIEW (Harmonization H-04).

### II.2 Frontend visual regression (TS-51)

[TST-001.05] Every screen and shared component MUST have a visual regression test in tier 4.

- The screen is served by the real frontend and fed by the real backend. No response is intercepted or made up.
- Each state a user can see is captured: loading, empty, filled, error and no permission, at every declared screen size and theme (`test.visual.viewports`, `test.visual.themes`).
- Data is created through the real API with fixed values, so two runs show the same thing. Parts that change on every run (time, generated identifiers) are masked, and each mask is listed in the test.
- A difference above `test.visual.max_diff` fails the gate. A baseline changes only in a reviewed commit that shows the old and new images; no run updates it by itself.
- Baselines are captured and compared on the same declared browser and operating system image.

Enforcement: AUTO.

### II.3 Tests a person can repeat (TS-52)

[TST-001.06] Every integration, end-to-end and real-environment test MUST be written so that a person can repeat it by hand on the real system and get the same result.

Each test states, in this order:

1. **Setup:** what must be running, and the commands that create its data.
2. **Act:** the exact request or screen actions, as commands that can be copied and run.
3. **Check:** for each TS-50 level it touches, the command or query to run and the result expected.
4. **Clean up:** the commands that remove what it created.

Addresses, credentials and identifiers come from declared configuration, never from text in the test. A randomized or fault-injection test (TS-22, TS-EC-06) cannot be repeated step by step by hand: it records its seed and fault schedule, and states the one command that reruns that exact case. Any other test that works only inside its runner does not satisfy this rule. Enforcement: REVIEW.

## Part III: Required Tests

### III.1 Per feature (TS-20)

| File | Tier | Must contain |
| --- | --- | --- |
| `<feature>.rules.test` | 1 | One example per rule row; a property test for deny override (DM-90) |
| `<feature>.machine.test` | 1 | Every state × command cell including refused ones (DM-91); reachability; stateful property test with invariants checked after every step (DM-92); determinism replay of every command (DM-96) |
| `<feature>.workflow.test` | 1 | Failure injected at each step and each compensation proven to run (DM-93) |
| `<feature>.schema.test` | 1 | Generated and fuzzed input; unknown field rejected (DC-100); every domain error has a wire form (DM-51); the four version fields are distinct (DM-109) |
| `<feature>.events-handler.test` | 1 | Duplicate and out-of-order delivery |
| `<feature>.architecture.test` | 1 | Import boundaries, closed file set, `context.yml` consistency |
| `<feature>.repository.conformance.test` | 2, 3 | One suite run against every real adapter |
| `<feature>.integration.test` | 3 | Row-level security, unique constraints, version check, migrations run twice, previous release on data written by the current release (DM-108) |

### III.2 Per endpoint (TS-21)

The classes of API Contract IX.1 (AP-95).

### III.3 Tier 3 scenarios for every multi-step process (TS-22)

| Scenario | Must hold |
| --- | --- |
| Failure before the pivot | Completed steps are compensated in reverse order |
| Failure after the pivot | The process goes forward or raises a manual item; it does not compensate past the pivot |
| Cancellation in flight | No new step starts; the outcome is recorded once |
| Stale compare-and-swap | The write is refused (412 at the API); no update is lost |
| Crash at every step, including every undo step | Resumption produces the same final state as one clean run |
| Duplicate start and duplicate delivery | One effect |

These run as properties over random sequences and interleavings (Security LV-15, LV-16), not as single examples.

## Part IV: Test Environment

| ID | Rule |
| --- | --- |
| TS-30 | The harness calls the declared test hostname, never a loopback address, so SSRF protection stays on |
| TS-31 | Test infrastructure is created from the repository's own definitions and migrations, and removed after the run |
| TS-32 | Test data is synthetic or masked. Production personal data and production credentials never enter a test |

## Part V: Gates

| ID | Gate | Parameter |
| --- | --- | --- |
| TS-40 | Line coverage on services and rules | `test.coverage.min` |
| TS-41 | Mutation score on file roles 04, 07, 08, 09 (DM-95); this is the value of `test.mutation.min_score` | `test.mutation.min_score` |
| TS-42 | Load results report p50, p95, p99 with confidence bounds and sample size (Measurement M-02, M-03) | `test.load.latency_max`, `test.load.error_rate_max` |
| TS-43 | Release gate: previous release against current data; revert drill (DM-108) | `core.release.revert_depth` |

## Part VI: Edge Cases and Invariants

These are the cases where a test suite stays green while the system is wrong. IDs are unique across the set (Harmonization H-05).

### VI.1 Edge cases

| ID | Situation | Expected result | Rests on | Proof |
| --- | --- | --- | --- | --- |
| TS-EC-01 | A test fails, then passes on a rerun of the same commit (runner auto-retry, or a person pressing rerun) | The commit counts as failed. Runner auto-retry is off in every tier. The test is a defect: fixed, or quarantined only by an H-03 waiver with owner and expiry; a quarantined test still runs and reports, and an expired waiver fails the gate | TS-10; Security CV-56 | CI configuration check on every runner definition, tier 1 |
| TS-EC-02 | A real adapter passes the port conformance suite against a vendor sandbox, but production behaves differently (an incident or a tier 5 run shows it) | The divergence becomes a conformance case first, run against every real adapter; only then is the production fix merged | TS-02; Integration I-110, I-112 | `<feature>.repository.conformance.test`, tiers 2 and 3; nightly vendor sandbox run, tier 5 |
| TS-EC-03 | A test or fixture calls `localhost`, `127.0.0.1`, `::1`, `0.0.0.0`, or an encoded form of them (`2130706433`, `0x7f.1`), or a hostname that resolves to loopback or link-local | The harness refuses the call by the resolved address, not the string, and the test fails. SSRF protection is never turned off to make a test pass | TS-30, TS-03; Security TC-01 | Harness resolver assertion, every tier |
| TS-EC-04 | A tenancy test uses one tenant, or two tenants with disjoint data | Not accepted as proof of isolation. Every isolation test uses at least two tenants that share natural keys and identifiers of the same shape, and asserts on both sides | TS-05; Data DC-72; API API-INV-06 | `<feature>.integration.test`, tier 3; fixture lint |
| TS-EC-05 | Crash injection covers step boundaries but not the gap between a commit and its acknowledgement (outcome step committed, engine not yet terminal; vendor call sent, ledger not yet updated) | The fault schedule includes every commit-then-ack gap. A run that skips them does not satisfy TS-22 "Crash at every step" | TS-22; Harmonization H-50, HE-36 | TS-22 property run with the gap list generated from the process definition, tier 3 |
| TS-EC-06 | A retry or duplicate-effect test never loses a reply after send | Not accepted as proof. TS-22 duplicate scenarios cut the real connection after the send (`unknown`), age the stored first-send time past `vendor.idempotency_key_lifetime`, and count effects in the real vendor sandbox | TS-02; Harmonization H-81, HE-35, HE-39 | `<feature>.integration.test`, tier 3 |

### VI.2 Invariants

Enforcement is AUTO or REVIEW as Harmonization H-04 defines them.

| ID | Invariant | Rule | Enforcement |
| --- | --- | --- | --- |
| TS-INV-01 | For every port, the set of adapters bound anywhere equals the set the conformance suite runs against, and none is a fake | TS-02 | AUTO: registry diff in CI |
| TS-INV-02 | No test request resolves to a loopback, link-local or unspecified address | TS-30 | AUTO: harness resolver assertion |
| TS-INV-03 | The result of a gate is a function of the commit: one failure on a commit fails the gate; no runner retries | TS-10 | AUTO: runner configuration check |
| TS-INV-04 | Every edge-case and invariant row names the rule it rests on and the test that proves it; where a register has IDs, each is cited by a test name, and every cited ID exists | TS-09; Harmonization H-04, H.9 | AUTO: cross-reference check |

## Part VII: Mathematics of the Gates

The gates of Part V compare a measured number with a declared limit. A sample gives an estimate, not the true value, so a gate on a sample passes on its confidence bound. α is the declared risk of Measurement M-02 and M-04; its `test.*` parameter is `test.confidence.alpha`.

### VII.1 Latency quantile gate (TS-42)

**Claim.** The gate "pass iff x\_(r\_U) <= `test.load.latency_max`" passes a route whose true q-quantile exceeds the limit with probability at most α. It can decide at all only when n >= ln α / ln q.

**Assumptions.** n latencies x\_1 … x\_n are independent draws from one continuous distribution F (a stationary load, Measurement M-08); x\_(r) is the r-th smallest; r\_U is the rank of Measurement M-02.

```latex
\begin{aligned}
\Pr\big[x_{(r)} < Q_q\big] &= \Pr\big[\#\{i : x_i < Q_q\} \ge r\big] = \Pr\big[\mathrm{Bin}(n, q) \ge r\big] \\
\Pr\big[x_{(r_U)} < Q_q\big] &= 1 - \Pr\big[\mathrm{Bin}(n, q) \le r_U - 1\big] \;\le\; \alpha \\
Q_q > \texttt{latency\_max} \ \wedge\ \text{pass} \;&\Rightarrow\; x_{(r_U)} \le \texttt{latency\_max} < Q_q \\
r_U \le n \;\iff\; 1 - q^{\,n} \ge 1 - \alpha \;&\iff\; n \ge \frac{\ln \alpha}{\ln q}
\end{aligned}
```

**Proof.** Each x\_i is below Q\_q with probability F(Q\_q) = q, independently, so the count below Q\_q is Bin(n, q), and the r-th order statistic is below Q\_q exactly when that count is at least r. The choice of r\_U makes this probability at most α. A false pass needs x\_(r\_U) <= limit < Q\_q, which is contained in that event. Finally Pr\[Bin(n, q) <= n − 1\] = 1 − q^n, so a valid rank exists only when q^n <= α. ∎

*Illustrative:* α = 0.05 needs n >= 299 for p99 (and then the bound is the largest sample), n >= 59 for p95 and n >= 5 for p50. When one release checks m routes and quantiles, the chance that any one passes falsely is at most m·α (union bound), so each gate uses α/m to hold α for the release.

### VII.2 Error-rate gate (TS-42)

[TST-001.02] **Claim.** "Pass iff p\_U <= `test.load.error_rate_max`", with p\_U the Clopper–Pearson bound of Measurement M-04, passes a route whose true error rate exceeds the limit with probability at most α. With zero errors observed, the sample must satisfy Measurement M-05.

```latex
\Pr\big[p > p_U\big] \le \alpha, \qquad m = 0:\quad p_U = 1 - \alpha^{1/n} \le p_{max} \iff n \ge \frac{\ln \alpha}{\ln(1 - p_{max})}
```

**Proof.** The Clopper–Pearson interval covers p with probability at least 1 − α for every p, so a false pass, p > limit >= p\_U, lies in the non-covering event. For m = 0 the bound solves (1 − p\_U)^n = α; requiring p\_U <= p\_max and taking logarithms (both sides negative) gives the sample size. ∎

[TST-001.03] TS-40 sets the coverage scope: services and rules. `test.coverage.min` (80%) applies to both, not to service files only.

### VII.3 Mutation score and coverage (TS-40, TS-41)

```latex
MS = \frac{K}{M - M_{eq}}, \qquad \text{sampled: } \ \text{pass} \iff p_L = B^{-1}\big(\alpha;\; k,\; m - k + 1\big) \ge \texttt{test.mutation.min\_score}
```

K is the number of killed mutants, M the number generated and M\_eq the equivalent ones. When every mutant runs, MS is exact and the gate compares it directly. When a uniform sample of m non-equivalent mutants runs and k are killed, the gate uses the Clopper–Pearson lower bound p\_L, by the argument of VII.2 applied to the kill rate; the sample point estimate k/m would pass a suite whose true score is below the limit about half the time when the two are close. Line coverage (TS-40) is counted over all lines, not sampled, and needs no bound.

## Parameters

| Parameter | Value | Source |
| --- | --- | --- |
| `test.coverage.min` | 80% on services and rules | decision: `rules/tests/unit-tests.md` |
| `test.mutation.min_score` | 0.80 | decision: owner, 2026-12-11, recorded in this row |
| `test.load.latency_max` | the route's latency SLO, per route (Register A-01) | the route's SLO |
| `test.load.error_rate_max` | the route's error budget, per route (Register A-01) | the route's SLO |
| `test.poll.total_timeout` | the awaited operation's declared deadline plus `thresholds.outbox_lag_p99_seconds` | formula, no new number |
| `test.confidence.alpha` | 0.05 | decision: owner, 2026-12-11, recorded in this row; significance level for every confidence bound in Part VII |
| `test.visual.max_diff` | not set | owner to decide |
| `test.visual.viewports` | not set | owner to decide |
| `test.visual.themes` | not set | owner to decide |
