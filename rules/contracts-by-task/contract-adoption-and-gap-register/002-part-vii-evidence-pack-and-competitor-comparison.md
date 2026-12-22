## Part VII: Evidence Pack and Competitor Comparison

The contracts become a competitive advantage only when they produce evidence a buyer or auditor can check. This part maps typical assurance questions to the artifacts that answer them, and gives a comparison template that accepts only sourced claims.

### VII.1 Assurance questions and the evidence that answers them

| Buyer or auditor question | Evidence artifact | Produced by |
| --- | --- | --- |
| How is one customer's data kept from another's? | Catalog check results (forced RLS on every tenant table), tenancy test results, cross-tenant test logs | T-08, T-15, DC-141 |
| How fast can you recover, and how much data can you lose? | Restore and failover drill reports with measured RTO and RPO | D-01, D-02, E-22, E-29 |
| Are backups actually restorable? | Restore test history sized by E-31 | D-01 |
| Who can access production data, and how is that controlled? | Role model, grants drift reports, break-glass audit extracts | T-12, D-10, Data XIII-A |
| How are logs and records retained, and how is personal data erased? | Retention declarations with legal sources, erasure rehearsal reports | A-04, D-07 |
| How do you change the system without outages? | Migration evidence on production-shaped data, wave rollout records | D-08, T-09, T-10 |
| How do you handle third-party failures? | Game-day reports, degradation mode declarations, integration registry | D-06, T-24 |
| How do you know the numbers you promise are real? | Measurement records with queries, windows and sample sizes | T-23, Part II |
| How do you prove all of this per release? | Evidence store entries linked to releases | T-26 |

### VII.2 Competitor comparison template

Comparisons are only as good as their sources. A competitor claim enters this table only with a public source (contract terms, certifications, published documentation, incident reports, procurement responses you are entitled to see), and "not stated" is a valid entry. Our own column takes only evidence from VII.1.

| Capability | Our evidence (link) | Our maturity (L0 to L4) | Competitor A claim | Source | Competitor B claim | Source |
| --- | --- | --- | --- | --- | --- | --- |
| Tenant isolation enforced by the database |  |  |  |  |  |  |
| Measured RPO and RTO from drills |  |  |  |  |  |  |
| Tested backup restores |  |  |  |  |  |  |
| Least-privilege access with audited break-glass |  |  |  |  |  |  |
| Retention and erasure with proof |  |  |  |  |  |  |
| Zero-downtime schema changes |  |  |  |  |  |  |
| Third-party failure handling |  |  |  |  |  |  |
| Certifications and audits held |  |  |  |  |  |  |
| Delivery speed (time from request to production) |  |  |  |  |  |  |
| Price model |  |  |  |  |  |  |

[REG-002.01] The last two rows are deliberate: if competitors win on delivery speed or price, rigor alone will not close the gap, and the roadmap's scoping (Part VIII) must protect delivery speed.

### VII.3 Rules for using the pack

- [REG-002.02] Never claim a capability below L3 to a buyer; a claim without a drill is a promise, not evidence.
- Evidence older than its drill interval (M-142) is refreshed before it is shown.
- Personal data, secrets and internal hostnames are removed from any artifact shared externally (Data DC-177).

## Part VIII: Adoption Risks, Scoping and Scorecard

The contracts can fail by being ignored or by being applied so uniformly that delivery stalls. Scoping by risk keeps full rigor where it pays and a light touch elsewhere.

### VIII.1 Adoption risks

| Risk | How it shows | Mitigation |
| --- | --- | --- |
| Rules without gates | Contracts cited in reviews but violated in code | Phase 1 before any new rule; maturity dashboard (O-10) |
| Everything blocked by unmeasured parameters | Teams cannot ship because no value has a source | Measure only the parameters on the paths being changed (Phase 4 is incremental); declared values with ADRs bridge until measured |
| Uniform rigor on low-risk services | Velocity drops; teams route around the process | Scoping tiers (VIII.2) |
| Tool sprawl | Many partial tools, none passing acceptance | One `check` entry point (T-01); acceptance tests per tool |
| Ownership gaps | Alerts and waivers go unanswered | O-01 to O-04 before Phase 1 exits |
| Contract drift across projects | Projects pin different versions and diverge | Version pins in manifests; upgrade PRs tracked per project |
| False confidence from documents | Claims made to buyers without drills | VII.3: nothing below L3 is claimed |

### VIII.2 Scoping tiers

| Tier | Applies to | Required maturity |
| --- | --- | --- |
| Critical | Critical tables (DC-15), tenancy, security, provisioning flows, audit, recovery paths | L4 for every applicable rule |
| Standard | Customer-facing services and data not classified critical | L1 for every rule; L2 for parameters on user paths; L3 for recovery |
| Light | Internal tools, prototypes, batch jobs without external effects | L1 for structure, security and migration rules only |

[REG-002.03] A service moves up a tier as soon as it gains critical data, external effects or customer traffic; it never moves down without the architecture owner's approval.

### VIII.3 Scorecard

Fill one per project at each assessment. Each line is answered with a status and an evidence link.

- [ ] Register assessed; owners named (Phase 0)
- [ ] Ratchet, migration linter, catalog checker, error-map coverage and drift checker gating every merge (Phase 1)
- [ ] Tenant context set per transaction; cross-tenant tests passing
- [ ] Critical tables classified and at L3
- [ ] Restore and failover drills passed, with measured RPO and RTO
- [ ] Outbox and idempotency on every effectful operation; kill tests passing
- [ ] Every integration registered; unregistered egress blocked
- [ ] Every parameter in use has a measurement record; CI recomputes it
- [ ] Evidence attached to every release
- [ ] Scale capabilities built only where a measured trigger fired
- [ ] Maturity dashboard reviewed at the declared interval

## Appendix: Traceability

Every register item exists because a contract rule needs it; removing an item means the rules it serves fall back to L0.

| Register items | Contract rules served |
| --- | --- |
| T-01 to T-06 | Structure Contract G-01 to G-13, F-04, S-01, XII; Integration Contract I-03, I-08, I-14, I-31, I-32 |
| T-07 to T-14 | Data Contract DC-10 to DC-19, DC-50 to DC-56, DC-105, DC-110 to DC-119a, DC-170 to DC-177 |
| T-15 to T-21 | Data Contract DC-28, DC-73, DC-77, DC-84, DC-88, DC-152, DC-153; Structure Contract D-03, D-04, R-01, M-01 |
| T-22 to T-26 | Integration Contract 0.6, XIII, XIV, I-188; Measurement Contract M-R1 to M-R6, M-S1 to M-S3; Data Contract DC-120 to DC-123 |
| N-01 to N-22 | Measurement Contract Parts I to XV; Data Contract Appendices A and B |
| D-01 to D-10 | Integration Contract I-114, XVII.3; Data Contract DC-88, DC-95, DC-96, DC-113, DC-144, DC-157, P-07; Integration Contract 0.5 |
| A-01 to A-12 | Measurement Contract Appendix A.2; Data Contract Appendix A.6; Integration Contract 0.5 and 0.6 |
| O-01 to O-10 | Integration Contract 0.5, I-11, I-124, I-189; Structure Contract Part 0 |
| T-27 | Structure Contract BL-01 to BL-05 (transport-free domain/service, transition tables, typed domain errors) |
| T-28 | API Contract AP-01, AP-06, AP-07, AP-20, AP-30, AP-31, AP-41, AP-42 (envelope, Problem Details, strict JSON, Idempotency-Key, If-Match/ETag) |
| T-29 | Observability Contract 4.0 Parts I–IV (D3 span trees, code.function.name/file/line, single-origin stack capture, OB-80 redaction) |
