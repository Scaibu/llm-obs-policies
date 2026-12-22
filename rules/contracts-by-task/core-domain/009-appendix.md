## Appendix

### A.1 Parameters

No number in this contract is assumed. Every value is either taken from a named source or left to the owner, and the check that reads it fails closed while it is unset.

| Parameter | Meaning | Value | Source |
| --- | --- | --- | --- |
| `core.cas.retry.max` | How many times a command re-runs after `VersionConflict` (DM-46) | 3, and never above `retry.max_attempts_cap` | `decision: ADR-0001` (`decisions/ADR-0001-delegated-contract-defaults.md`); recompute with A.4.2 from measured conflict rate [DOM-009.01] |
| `test.mutation.min_score` | Minimum mutation score on 04, 07, 08, 09 (DM-95) | 0.80 | Testing Contract TS-41 |
| `<feature>.<aggregate>.<collection>.max` | Maximum size of each inner collection (DM-30) | the largest n whose measured p99 load-and-save time fits the command's share of `route.deadline` (Measurement M-45) | `<feature>.integration.test` load profile, re-measured each release |
| `<feature>.<entity>.<state>.timeout` | How long a waiting state may last before its timeout transition (DM-67) | the external system's documented maximum completion time plus its webhook redelivery window | vendor\_doc per state; delivery delay measured by Measurement M-112 |
| `<feature>.<rule>.rounding` | Rounding rule of each money operation that divides (DM-73) | half-even to the currency's minor unit; when splitting an amount, the remainder goes by largest remainder so the parts always sum to the total; a rule with a regulatory rule uses that instead | `decision: ADR-0001` |
| event schema support window | How long an old event version is still accepted (DM-EC-33) | from source | Integration Contract I-33 |
| core.events.gap.max\_wait | How long a consumer parks an event that arrived ahead of its version before dead-lettering it (DM-82) | the producer's measured outbox lag (Measurement M-101) at its declared quantile, plus the broker's documented maximum redelivery delay | Measurement M-101; vendor\_doc |
| core.undo.retry.max | How many times a failed undo step is retried before RollbackFailed (DM-104) | equal to `compensation.retry.max_attempts` (Harmonization H-40) | one parameter, not two |
| core.unit.max\_aggregates | Most aggregates one unit may change (DM-105) | the largest k whose measured conflict rate c(k) meets c(k)^(R+1) ≤ ε with R = `core.cas.retry.max` (A.4.2) and whose p99 lock hold time fits the command's deadline share | measured per feature; recomputed by A.4.2 |
| core.sync.max\_lag | Longest a store may trail the primary before an alert (DM-106) | the reading projection's declared `max_staleness` (Structure `context.yml`), minus apply time (Measurement M-120) | one parameter, not two |
| core.tenant.max\_inflight | Most commands one tenant may have running at once (DM-EC-66) | the tenant's rate quota times the measured command latency at the declared quantile (Little's law, Measurement M-64, M-65), and never more than its share of the pool (M-67) | load test of the primary store [DOM-009.02] |
| core.release.revert\_depth | How many releases back a revert must survive; at least one (DM-108) | 1 | `decision: ADR-0001` (`decisions/ADR-0001-delegated-contract-defaults.md`) [DOM-009.03] |

### A.2 Edits needed in other contracts (all applied)

| Edit | Contract | Change | Why |
| --- | --- | --- | --- |
| A.2-1 | Package & Feature Structure v3.0 | Add a `context.yml` key that declares multi-aggregate transaction exceptions, each with a reason | DM-22 needs a place to declare each unit's scenario |
| A.2-2 | Package & Feature Structure v3.0 | Name a package-level place for decision records | Part I-C needs records; this contract adds no path itself |
| A.2-3 | Testing Contract 3.0 | Add the stateful property test (DM-92) and the determinism replay (DM-96) to what `<feature>.machine.test` must contain | Makes the proof map enforceable [DOM-009.04] |
| A.2-4 | API Contract v2.0 | Cross-reference: precedence steps 12 to 16 are DM-40 steps 1 to 5 | Keeps the two orders from drifting apart |
| A.2-5 | Contract Adoption and Gap Register v1.0 | Add the three owner decisions of Part 0.3 | Open decisions are tracked, not remembered |

### A.3 References

**Contracts in this family:** Data Contract v2.0 · Integration Contract v1.1 · Integration Measurement Contract v1.0 · Package & Feature Structure Contract v4.0 · API Contract v2.0 · Observability and Debuggability Contract v4.0 · Testing Contract 3.0 · Contract Adoption and Gap Register v1.0.

| Topic | Source | Used in |
| --- | --- | --- |
| Aggregates, entities, value objects | [Evans, Domain-Driven Design Reference (2015)](https://domainlanguage.com/wp-content/uploads/2016/05/DDD_Reference_2015-03.pdf) | Part III |
| Reference by id (we depart from one aggregate per transaction on purpose, DM-22) | [Vernon, Effective Aggregate Design (2011)](https://www.dddcommunity.org/library/vernon_2011/) | DM-22, DM-23 |
| Ports and adapters | [Cockburn, Hexagonal Architecture](https://alistaircockburn.com/Articles/Hexagonal-Architecture) | Part II |
| Dependency inversion | [Martin, The Dependency Inversion Principle (1996)](https://cs.utexas.edu/~downing/papers/DIP-1996.pdf) | I-B.1 |
| Preconditions, postconditions, invariants | [Hoare, An Axiomatic Basis for Computer Programming (1969)](https://www.cs.utoronto.ca/%7Ehehner/FMSD/Hoare-CACM.pdf) · [Meyer, Applying Design by Contract (1992)](https://www.kth.se/social/files/59526bfb56be5b4f17000807/meyer-92-contracts.pdf) | I-A.3 |
| Pure core, thin shell | [Bernhardt, Functional Core, Imperative Shell](https://www.destroyallsoftware.com/screencasts/catalog/functional-core-imperative-shell) | DM-01 |
| Parse once into types | [King, Parse, don't validate (2019)](https://lexi-lambda.github.io/blog/2019/11/05/parse-don-t-validate/) | DM-03 |
| Illegal states unrepresentable | [Wayne, Making Illegal States Unrepresentable](https://buttondown.com/hillelwayne/archive/making-illegal-states-unrepresentable/) | DM-02 |
| Behaviour with data | [Fowler, Anemic Domain Model](https://www.martinfowler.com/bliki/AnemicDomainModel.html) | DM-31 |
| Entities and scale without distributed transactions | [Helland, Life beyond Distributed Transactions (CIDR 2007)](https://ics.uci.edu/~cs223/papers/cidr07p15) | DM-22 |
| Sagas and compensations | [Richardson, Pattern: Saga](https://microservices.io/patterns/data/saga.html) | Part VI, DM-93 |
| Linearizability | [Herlihy and Wing (1990)](https://www.cs.columbia.edu/~wing/publications/HerlihyWing90.pdf) | I-A.5 |
| Consistency and latency trade-off | [Abadi, PACELC (2012)](https://cs.umd.edu/~abadi/papers/abadi-pacelc.pdf) | I-C.4 |
| Decision records | [Nygard, Documenting Architecture Decisions (2011)](https://cognitect.com/blog/2011/11/15/documenting-architecture-decisions) | I-C.6 |
| One-way and two-way doors | [Amazon 2015 shareholder letter, reported](https://www.businessinsider.in/jeff-bezos-there-are-two-types-of-decisions-to-make-and-dont-confuse-them/articleshow/51706758.cms) | I-C.1 |
| Pre-mortem | [Klein, Performing a Project Premortem (HBR 2007), copy](https://comprobo24.github.io/assignments/performing_a_project_premortem.pdf) | I-C.1 |
| Observable behaviour becomes a contract | [Hyrum's law, discussed](https://simonwillison.net/2019/Nov/21/hyrums-law/) | I-B.2 |
| Stateful property testing | [Hypothesis, Stateful tests](https://hypothesis.readthedocs.io/en/latest/stateful.html) | DM-92 |
| Absent versus null in updates | [RFC 7396, JSON Merge Patch](https://www.rfc-editor.org/rfc/rfc7396) | DM-28 |

### A.4 Proofs

#### A.4.1 Compare-and-set gives no lost update (DM-24, DM-37, DM-INV-02, Data DC-61)

**Claim.** If every write of an aggregate is the conditional update of Data DC-61, with the version check and the increment in the same statement, no committed change is ever overwritten by a change computed from an older state.

**Assumptions.** E1: the write is one statement `SET ..., version = version + 1 WHERE id = $id AND version = $v`, where v is the version the command loaded. E2: the store evaluates the WHERE clause and the update atomically for that row (a writer that waited on the row lock re-checks the condition on the newest row version, as PostgreSQL does under read committed). E3: zero affected rows is reported as `VersionConflict` and nothing in that unit of work commits.

```latex
\begin{aligned}
&W_i \text{ commits} \;\Rightarrow\; \mathrm{ver}_{before}(W_i) = v_i \ \wedge\ \mathrm{ver}_{after}(W_i) = v_i + 1 && \text{(E1, E2)} \\
&v_i = v_j \ \wedge\ i \ne j \;\Rightarrow\; \neg\big(W_i \text{ commits} \wedge W_j \text{ commits}\big) \\
&\Rightarrow\ \text{committed writes form a chain } s_0 \xrightarrow{W_{(1)}} s_1 \xrightarrow{W_{(2)}} \cdots, \quad W_{(k)} \text{ computed from } s_{k-1}
\end{aligned}
```

**Proof.** By E1 and E2 a committed write found the row at exactly the version it read and left it one higher. Suppose two writes that read the same v both commit. Whichever applied second found the row at v + 1, not v, so by E2 it matched zero rows and by E3 did not commit, a contradiction. So for each version value at most one write commits, versions rise by exactly one per commit (DM-INV-02), and the k-th committed write was computed from the state left by the (k − 1)-th. A lost update needs a committed write computed from a state older than the latest committed one, which the chain excludes. ∎

A read in one statement and an unconditional write in another (check-then-act) breaks E1: both writers pass the check, both commit, and the first change is lost. The root's own check (DM-37) alone is therefore not enough; the repository's conditional update is the guard that proves the claim.

#### A.4.2 Retries after VersionConflict (DM-46, `core.cas.retry.max`)

**Claim.** With R = `core.cas.retry.max` and a per-attempt conflict probability c, the command fails with `VersionConflict` with probability c^(R+1) and makes (1 − c^(R+1))/(1 − c) attempts on average; R follows from a declared tolerated failure rate epsilon.

[DOM-009.05] **Assumptions.** F1: each attempt conflicts independently with probability c, measured per aggregate (Measurement Contract). F2: the expected version is the one the server loaded. When the client supplied it (`If-Match`), a re-run reloads a newer version, fails the check of DM-37 at step 3, and returns 412 at once; the retry never helps that case.

```latex
\begin{aligned}
\Pr[\text{VersionConflict returned}] &= c^{\,R+1}, \qquad E[\text{attempts}] = \sum_{k=0}^{R} c^{\,k} = \frac{1 - c^{\,R+1}}{1 - c} \\
c^{\,R+1} \le \varepsilon \;&\Longleftrightarrow\; R \;\ge\; \left\lceil \frac{\ln \varepsilon}{\ln c} \right\rceil - 1 \qquad (0 < c < 1)
\end{aligned}
```

**Proof.** Attempt k + 1 happens only after k conflicts, probability c^k by F1, so E\[attempts\] is the sum of these tail probabilities. All R + 1 attempts conflict with probability c^(R+1). Taking logarithms, with ln c < 0 the inequality flips. ∎

As c approaches 1, the needed R grows without bound and each command costs up to R + 1 times the work while still failing. That is the quantitative form of PS-25: a hot aggregate is a design problem, not a retry setting. *Illustrative:* c = 0.1 and epsilon = 10^(−4) give R >= 3.
