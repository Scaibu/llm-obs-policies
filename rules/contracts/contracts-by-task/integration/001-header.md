# Integration Contract v1.1

Nov 28, 2026 · @Chief

## Header and Scope

This contract governs every place where code crosses a boundary it does not own: another feature, another package or service, a third-party platform, or infrastructure control planes. Its goal is that any integration can be added, changed or removed without breaking existing consumers.

```yaml
---
agent_role: "Integration Architect & Boundary Compliance Enforcer"
trigger: "ON_REFERENCE | ON_INTEGRATION_CREATION | ON_CONTRACT_CHANGE | ON_DEPENDENCY_CHANGE"
scope: "Cross-feature, cross-package, third-party, inbound partner, infrastructure control-plane and data integrations"
mode: "Zero-compromise. MUST blocks merge and deploy; MAY informs; no SHOULD rules (Part 0.5)"
contract_version: "1.1.0"
governed_by: "Contract Harmonization Contract 1.0.0"
companion: "Package & Feature Structure Contract 4.0.0"
source_of_truth: "integrations.yml (package) + context.yml (feature)"
---
```

**Relation to the Structure Contract.** The Structure Contract 4.0 decides *where code lives*. This contract decides *how code behaves at a boundary*. Waivers and the ratchet from Structure Contract Part 0 apply here; rule levels follow Harmonization H-02 (no SHOULD). Conflicts resolve by the Contract Harmonization Contract v1.0, rule H-01.

### The seven integration classes

Every integration belongs to exactly one class. The class decides which Part applies.

| Class | Example | Who controls the other side | Breaks you by | Part |
| --- | --- | --- | --- | --- |
| 1. Cross-feature | GitOps reconciliation asks RBAC to authorize | Your team, same deploy | Interface change, shared data | II |
| 2. Cross-package / internal service | Workload API calls Cluster API | Your org, separate deploy | Version skew, partial rollout | III |
| 3. Outbound third-party | Payment, email, LLM, identity provider, SIEM | A vendor | Outage, quota, silent API change, deprecation | IV |
| 4. Inbound integration | Webhooks, partner calls, callbacks | A vendor or partner | Forged, replayed, out-of-order, bursty requests | V |
| 5. Infrastructure control plane | Kubernetes API, cloud provider APIs, Argo CD, Terraform | Platform team or cloud provider | Drift, ownership conflict, rate limits, blast radius | VI |
| 6. Data integration | CDC, shared topics, exports to warehouse, backfills | Mixed | Schema drift, duplicates, PII leakage | VII |
| 7. Runtime infrastructure | Databases, brokers, caches, object storage | Platform team | Failover, saturation, version upgrade | VI, IX |

**How to read this contract.** Parts 0, I, VIII–XIV apply to every class. Parts II–VII are class-specific. Every rule has an ID prefixed `I-` and maps to an enforcement check in Part XIV.

### Diagram and placeholder conventions

Every ASCII diagram and tree in this contract uses the same notation. Nothing in a diagram is an example value; every name in braces is declared by you in the registry.

```text
NOTATION
├── {name}        placeholder: a value you declare in integrations.yml or integration-policy.yml
├── `param.key`   a declared parameter from Part 0.6; this contract supplies no default
├── [ext]         language file extension (Structure Contract 4.0, Appendix A)
├── (Rnn)         Structure Contract 4.0 role number, e.g. (R11) adapter, (R16) lifecycle
├── ◄ GEN         generated from the registry; hand edits fail CI
├── ──►           synchronous call or control flow
├── ══►           asynchronous message or event
├── ✓  / ✗        required / forbidden
└── STOP          the flow ends; nothing is built or sent
```

## Part 0: Classifying an Integration Before Building It

Before any code is written, an integration is classified, placed in a trust zone, given exactly one owning feature, and registered; an unregistered integration fails CI.

### 0.1 The design questions (I-00, MUST)

Answer these in the integration's registry entry (Part XIII) before implementation:

1. **Class.** Which of the seven classes (Header table)?
2. **Direction.** Outbound (we call), inbound (they call), or bidirectional (two registry entries).
3. **Channel.** ASK (synchronous), TELL (event), SHARE (copy of data), or RECONCILE (declarative desired state, Part VI).
4. **Criticality.** What happens to our users when the other side is down for 5 minutes, 1 hour, 1 day? The answers decide the degradation mode (Part IX).
5. **Data.** Which data classes cross the boundary (public, internal, personal, secret)? In which region does the other side store them?
6. **Contract.** Where is the contract, who owns it, how is it versioned, and how will we learn about changes?
7. **Identity.** How does each side prove who it is, and with what minimum privilege?
8. **Exit.** How would we remove or replace this integration? If the answer is "rewrite many features", the adapter boundary is wrong.

### 0.2 Trust zones (I-01, MUST)

| Zone | Who is on the other side | What we trust | What we never trust |
| --- | --- | --- | --- |
| Z0 In-process | Another feature in the same deployment | Types, kernel contracts | Its data model or tables |
| Z1 Internal | Another package or platform service in our organization | Authenticated workload identity | Payload validity, availability, version |
| Z2 Partner | Contracted third party with credentials we issued or received | Authenticated identity after signature or token check | Payload content, ordering, uniqueness, rate |
| Z3 Public | Internet, unauthenticated callers, vendor content we cannot verify | Nothing | Everything |

- [INT-001.01] Data entering from a lower-trust zone MUST pass an anti-corruption adapter that validates and maps it into our types before any service sees it.
- [INT-001.02] Data leaving to a lower-trust zone MUST pass an egress mapping that removes fields the receiver is not entitled to.
- A zone is a property of the connection, not of the vendor: the same vendor can be Z2 for a signed webhook and Z3 for content inside it (user-provided text, URLs, files).

&#91;embedded content: trust zones · Z3 to Z0, one adapter per crossing\]

Trust narrows toward the core: whatever zone data comes from, it reaches a feature service only through the owning adapter, and leaves only through the same adapter's egress filter.

### 0.3 Ownership (I-02, MUST)

- Every integration has exactly one owning feature. The adapter, its ports, its credentials reference, its tests and its runbook live in or are referenced from that feature.
- [INT-001.03] If several features need the same third-party system, the owning feature exposes it through a kernel capability or events (Structure Contract Part IV). Other features never hold their own client to the same vendor account.
- [INT-001.04] Every integration has an owning team in `CODEOWNERS` and an on-call route. "Shared" or ownerless integrations are forbidden.

### 0.4 The decision flow

```text
START: the change reads, writes, calls or configures something this feature does not own
│
├── Q1  Same package, another feature?
│       └── yes ──► CLASS 1    Part II    kernel capability │ port + bridge │ event │ projection
├── Q2  Another package or service in our organization?
│       └── yes ──► CLASS 2    Part III   published contract + generated client
├── Q3  We call a vendor or partner API?
│       └── yes ──► CLASS 3    Part IV    capability port + vendor adapter + idempotency key
├── Q4  A vendor or partner calls us?
│       └── yes ──► CLASS 4    Part V     verify ──► store ──► acknowledge ══► process
├── Q5  We change infrastructure or platform state?
│       └── yes ──► CLASS 5/7  Part VI    declarative desired state + one writer per field
├── Q6  We move bulk data or streams?
│       └── yes ──► CLASS 6    Part VII   data contract + throttled, replay-marked flows
├── several yes ──► one registry entry per matching class
└── none match  ──► STOP: classify with the architecture owner first

THEN, FOR EVERY CLASS, IN ORDER
│
├── 1  Part 0.1    design questions answered
├── 2  Part 0.6    parameters declared with sources; integrations.yml entry = proposed
├── 3  Part VIII   identity, secrets, network
├── 4  Part IX     degradation mode + deadline budget
├── 5  Part X      change phase + rollback safety
├── 6  Part XI     tests at all five layers
├── 7  Part XII    signals, SLO, runbook
├── 8  Part XVII   lifecycle-level risks
└── any step incomplete ──► STOP: nothing is merged (Part 0.5)
```

### 0.5 Zero-compromise enforcement policy (I-19, MUST)

This contract is written for systems people pay to depend on. Its default is refusal: whatever is not declared, verified and owned does not ship.

[INT-001.05] **1. Levels.** Every rule in Parts I–XVII is MUST unless it is explicitly labelled MAY. There are no SHOULD rules in this contract.

**2. Deny by default.** An endpoint, egress host, secret, credential scope, webhook route, topic, controller or cloud permission that is not declared in `integrations.yml` is blocked by policy, not merely flagged.

**3. Non-waivable rules.** No waiver, exception or deadline pressure can suspend these:

| Area | Non-waivable rules |
| --- | --- |
| Timeouts, retries, idempotency | I-04, I-05, I-14, I-43 |
| Input validation, data classes, region | I-07, I-12, I-140 to I-145 |
| Identity, secrets, transport | I-09, I-80, I-81, I-82, I-83, I-146 to I-149 |
| Inbound safety | I-51, I-56 |
| Infrastructure ownership and protection | I-61, I-63, I-162 to I-168 |
| Coordination, tenancy, time | I-150 to I-161 |
| Change safety | I-102, I-103 |
| Audit and evidence | I-85, I-188 |
| Lifecycle-level risks (Part XVII) | I-170 to I-187, I-189 |

**4. Other waivers.** Duration and renewals are bounded by policy.waiver.max\_duration and policy.waiver.max\_renewals (Part 0.6); approved by both the architecture owner and the security owner, recorded in the feature's `context.yml` with a tracking issue; the registry references the waiver ID (Harmonization H-03). An expired waiver fails CI and blocks deploys of that package.

**5. Two-person rule.** Every change to a boundary (adapter, contract, registry entry, permission, controller ownership, migration on a shared contract) needs approval from the integration owner and from an architecture reviewer who is not the author.

[INT-001.06] **6. Gates are blocking.** CI checks in Part XIV run without `allow-failure`. A failed gate is never bypassed by re-running until green, by merging with admin rights, or by disabling a check in the same PR. The only bypass is break-glass (rule 8).

**7. No production traffic without the launch checklist.** An integration reaches production only when Appendix A.3 is complete and linked from its registry entry.

**8. Break-glass.** Bypassing any gate requires an open incident, a named approver from the on-call leadership rotation, an audit record, and a follow-up PR within policy.break\_glass.follow\_up\_deadline that either makes the change compliant or reverts it.

**9. Violation severity.**

| Severity | Examples | Consequence |
| --- | --- | --- |
| S1 | Missing signature verification, leaked secret, cross-tenant data path, unprotected deletion of stateful resource | Release blocked, incident opened, fix before any other work on the package |
| S2 | Missing timeout, retries in two layers, unregistered integration, no degradation mode | Merge blocked |
| S3 | Missing dashboard label, stale runbook link, review overdue | Merge blocked for that integration's changes; tracked |

[INT-001.07] **10. Agents.** AI agents MUST refuse to write boundary code for an integration without a registry entry, MUST NOT weaken, reword or delete any rule in this contract, and MUST stop and ask when a request conflicts with a rule.

### 0.6 Declared parameters: no assumed values (I-19a, MUST)

[INT-001.08] This contract fixes rules, never numbers. Every duration, threshold, size and interval it refers to is a named parameter that the organization or the integration MUST declare, with the source of the value. CI fails when a referenced parameter is missing or has no source.

**Where parameters live.**

```text
<repository root>/
├── integration-policy.yml       organization-wide parameters (owner: architecture + security)
└── <package>/
    └── integrations.yml         per-integration parameters; may tighten, never loosen, the policy
```

**Every value carries its source.** One of:

```text
source:
├── vendor_doc:   <URL of the vendor page the value is taken from>
├── regulation:   <law, standard or contract clause reference>
├── measured:     <link to the load test or production measurement>
└── decision:     <ADR link, or the contract row that records it, with owner and date>
```

[INT-001.09] A value without a source is treated as missing. Values are never copied from another integration without re-establishing their source.

**Parameters referenced by this contract.**

| Parameter | Used by | Declared in |
| --- | --- | --- |
| `policy.waiver.max_duration`, `policy.waiver.max_renewals` | Part 0.5 rule 4 | policy |
| `policy.break_glass.follow_up_deadline` | Part 0.5 rule 8 | policy |
| `route.deadline`, `budget.{hop}` | I-04, Part IX.5 | registry |
| `timeout.connect`, `timeout.request` | I-04 | registry |
| `retry.max_attempts`, `retry.backoff`, `retry.budget_ratio` | I-14, Structure Contract R-01 | registry |
| `limits.rps`, `limits.burst`, `limits.tenant_share` | I-13, I-44, I-157 | registry, from vendor documentation |
| `quota.alert_thresholds`, `budget.alert_thresholds`, `budget.monthly` | I-44 | registry |
| `vendor.idempotency_key_lifetime` | I-43, XV.1 | registry, from vendor documentation |
| `vendor.sunset_alert_lead_time` | I-41 | policy |
| `webhook.timestamp_tolerance`, `webhook.vendor_ack_timeout` | I-51, I-52 | registry, from vendor documentation |
| `inbox.retention`, `dlq.retention` | D-04 (Structure Contract), I-154 | registry |
| `deprecation.zero_usage_period`, `deprecation.min_support_window` | I-33, I-105 | policy |
| `data.destructive_change_buffer` | I-74 | policy |
| `secret.rotation_interval`, `secret.rotation_overlap` | I-83, I-149 | registry |
| `certificate.expiry_alert_lead_times` | I-148 | policy |
| `clock.max_drift` | I-161 | policy |
| `saga.deadline`, `saga.step_deadline` | I-151 | registry |
| `shadow.promotion_criteria` | I-22 | registry, per change |
| `slo.success`, `slo.latency` | I-121 | registry |
| `review.integration_interval`, `review.permission_interval` | I-82, I-124 | policy |
| `gameday.interval` | I-114 | policy |
| `broker.max_message_bytes` | I-180 | read from broker configuration |
| `k8s.max_object_bytes` | I-166 | read from cluster configuration |
| `rpo`, `rto` | I-175 | registry |
| `cache.last_known_good_max_age` | I-172 | registry |
| `registry.retired_retention` | I-131 | policy |

[INT-001.10] Agents MUST NOT fill a missing parameter with a number from memory, from another project, or from a vendor's typical value. They stop and ask for the value and its source.

## Part I: Universal Integration Invariants

These sixteen invariants hold for every class; most production incidents at boundaries come from violating one of the first six.

| ID | Level | Invariant | Reason |
| --- | --- | --- | --- |
| I-03 | MUST | Every boundary crossing goes through one adapter that implements a port we own. Vendor SDK types, wire formats and error types never appear outside that adapter | Vendor changes stay inside one file; replacement is possible |
| I-04 | MUST | Every outbound call has a timeout derived from the caller's remaining deadline. No call waits forever | One slow dependency must not hold threads, connections and user requests |
| I-05 | MUST | Every operation that may be retried, redelivered or replayed is idempotent, by design or by idempotency key | Networks deliver at-least-once; "exactly once" exists only as idempotent effects |
| I-06 | MUST | Every integration declares its degradation mode: fail closed, fail open, serve stale, queue for later, or disable feature (Part IX) | Undeclared degradation becomes an outage or a security hole decided at 3 a.m. |
| I-07 | MUST | Inputs from any other zone are validated against a schema at the adapter before mapping into our types | Bad input is cheapest to reject at the edge |
| I-08 | MUST | Every contract is versioned and changes follow Part X compatibility rules | Unversioned contracts make every change a coordinated release |
| I-09 | MUST | Identities are per workload and least-privilege; credentials are short-lived or rotated and never in code, images or logs (Part VIII) | Boundary credentials are the most valuable thing to steal |
| I-10 | MUST | Every crossing propagates trace context and records a span with dependency name, operation, outcome and latency | You cannot debug what you cannot see across a boundary |
| I-11 | MUST | Every integration has a registry entry, an owner, an SLO or explicit "no SLO", alerts and a runbook (Parts XII, XIII) | Ownerless integrations rot until they fail |
| I-12 | MUST | Data crossing a boundary is classified; personal and secret data crosses only to destinations approved for that class and region | Compliance and residency are boundary properties |
| I-13 | MUST | Rate limits and quotas of the other side are known, encoded in the adapter (client-side limiting) and alerted on before they are hit | Hitting a vendor quota is an outage you scheduled yourself |
| I-14 | MUST NOT | Retries happen outside the layers of Harmonization H-40, or without backoff, jitter and a budget | Retry amplification turns a brownout into a full outage |
| I-15 | MUST | Every integration can be disabled at runtime by a kill switch without a deploy | The fastest mitigation for a misbehaving dependency is turning it off |
| I-16 | MUST | Changes that alter behaviour at a boundary ship behind a flag or a versioned path and can be rolled back independently of other changes | Boundary changes are the hardest to roll back after the fact |
| I-17 | MUST | Use asynchronous (TELL) across boundaries. Synchronous (ASK) is allowed only with a registry justification that the caller cannot proceed without the answer | Async decouples availability; sync multiplies it |
| I-18 | MUST | Infrastructure changes use declarative reconciliation (desired state + controller). Imperative sequences only under Part VI.1's exception, through an audited workflow | Reconciliation is self-healing and idempotent by construction |

### I.1 Availability arithmetic (why I-17 matters)

A synchronous chain is only as available as the product of its parts. A request that synchronously depends on five services that each achieve 99.9% has at most about 99.5% availability before counting its own failures. Each added ASK lowers your ceiling; each TELL removes a dependency from the request path.

```latex
A_{\text{chain}} = \prod_{i=1}^{n} A_i \qquad 0.999^{5} \approx 0.995
```

