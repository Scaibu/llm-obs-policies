## Part VI: Infrastructure and Cloud Control Planes (Classes 5 and 7)

Infrastructure is changed by declaring desired state and reconciling toward it, every field has exactly one writer, and every change is rolled out in waves with a blast radius you chose in advance.

### VI.1 Declarative over imperative (I-60, MUST)

- Code that changes infrastructure (Kubernetes objects, cloud resources, DNS, IAM) writes desired state and lets a reconciler converge, instead of issuing call sequences ("create, then wait, then patch").
- [INT-003.01] Reconcilers are **level-triggered**: each run reads current state and desired state and acts on the difference, regardless of which event woke them. They never assume they saw every event.
- Every reconcile step is idempotent and safe to repeat after a crash at any point.
- Imperative calls are allowed only for operations that have no declarative form (for example a one-off database failover), and they go through a workflow with an operation record and an audit event.

### VI.2 One writer per field (I-61, MUST)

The most common cause of infrastructure flapping is two systems fighting over the same object.

- For each managed resource type, the registry declares the owner: GitOps (Argo CD), a platform API or controller, Terraform, a cloud-native controller, or a human runbook. Exactly one owner per field.
- [INT-003.02] Kubernetes writes use **server-side apply** with a distinct field manager per writer, so conflicts are detected instead of silently overwritten. Controllers that are the registered sole owner of their fields MUST force-apply those fields, as Kubernetes recommends for controllers. GitOps tools, CI pipelines and humans MUST NOT force conflicts; for them a conflict means two owners exist and must be resolved in the registry, or handled by a documented takeover procedure.
- Fields legitimately owned by another controller (for example replica counts owned by an autoscaler) are excluded from GitOps diffing (`ignoreDifferences`) rather than fought over.
- [INT-003.03] A platform API that generates workload manifests either commits them to the GitOps repository (GitOps owns the apply), or applies them itself with those resources excluded from GitOps. Never both.
- [INT-003.04] Terraform and in-cluster cloud controllers (Config Connector, Crossplane) MUST NOT manage the same resource.

&#91;embedded content: field ownership · one registered writer per field\]

The highlighted row is the classic fight: if Git also sets `spec.replicas`, GitOps and the autoscaler overwrite each other forever. Registering one owner per field and excluding that field from GitOps diffing ends it.

### VI.3 Ownership metadata (I-62, MUST)

- Every managed object carries labels for owner, managing system and tenant (for example `app.kubernetes.io/managed-by`, `platform.example/owner-feature`, `platform.example/tenant`).
- Child objects carry owner references so garbage collection follows ownership.
- [INT-003.05] Finalizers are used only when external cleanup is required, have a documented timeout, and emit an alert when stuck; a runbook exists for removing a stuck finalizer safely.

### VI.4 Blast radius and rollout (I-63, MUST)

- Changes roll out in waves: development, staging, one canary cluster or region, then the rest, with automated health gates between waves.
- Before apply: schema validation, policy checks (admission policies such as OPA Gatekeeper or Kyverno run in CI too), and a server-side dry-run or plan whose diff is reviewed.
- [INT-003.06] One state boundary per blast radius: one Terraform state per environment and per component class (network, cluster, data), never one state for everything.
- Stateful resources (databases, volumes, buckets, KMS keys) have deletion protection enabled and are excluded from automatic pruning. Their deletion is a two-step workflow: mark for deletion, then delete after a grace period with approval.

### VI.5 Control-plane rate limits and consistency (I-64, MUST)

- Controllers read through watches and informer caches, not polling `list` calls. Requeues use exponential backoff with jitter and a maximum.
- Client-side QPS and burst limits are set per controller and respect the API server's priority and fairness configuration; cloud API clients respect per-project and per-region quotas (Part IV.5 rules apply).
- [INT-003.07] Cloud APIs are eventually consistent: a resource just created may not be readable yet, and IAM grants take time to propagate. Read-after-write is retried with backoff and a deadline; it is never treated as "resource missing, create again".
- Long-running cloud operations are tracked by their operation resource and polled; the operation ID is stored before polling begins so a crash can resume.

### VI.6 Drift (I-65, MUST)

- Drift detection runs on a schedule for every declarative system (GitOps out-of-sync status, Terraform plan in check mode, cloud asset inventory diff) and alerts the owner.
- [INT-003.08] Manual console or `kubectl edit` changes in production are forbidden except in a declared break-glass procedure, which records who, why, and the follow-up commit that makes the change declarative or reverts it.

### VI.7 Multi-cluster and multi-account safety (I-66, MUST)

- [INT-003.09] Every call names its target cluster, project or account explicitly. Code never relies on a default kubeconfig context or default cloud project.
- Credentials are per target and least-privilege; a component that manages workloads in tenant clusters cannot modify the management cluster.
- Tenant isolation is enforced at the control plane (namespaces, RBAC, network policies, separate projects), not only in application code.

### VI.8 Runtime infrastructure clients (I-67, MUST)

- Database, broker and cache clients are configured centrally in `src/infra/` with explicit connect, read and write timeouts, pool limits and keep-alives.
- Clients survive failover: reconnect with backoff, respect DNS TTLs (no permanent caching of resolved addresses), and surface `unavailable` during the switch.
- Server version upgrades of databases and brokers follow Part X: client compatibility is verified against both versions before the upgrade, and the upgrade is rolled per environment.

## Part VII: Data Integrations (Class 6)

[INT-003.10] Bulk data leaves a feature only through a published data contract, never as a copy of its internal tables, and every backfill or replay is throttled, idempotent and visible to consumers as a replay.

### VII.1 Data contracts (I-70, MUST)

- Every dataset or stream consumed outside its owning feature has a data contract: schema, semantics of each field, primary key, freshness SLO, volume expectations, data classes, owner, and compatibility mode.
- Contracts live with the producer (`contracts/data/{feature}/v{n}/`) and change under Part X rules.
- [INT-003.11] Consumers MUST NOT depend on fields that are not in the contract, even if they are present in the data.

### VII.2 Change data capture (I-71, MUST)

- CDC on a feature's **outbox** table is the preferred way to publish integration events (Structure Contract VII.3).
- [INT-003.12] CDC on a feature's **internal domain tables** exposes its private schema to the world. It is allowed only into a transformation step owned by the producer that emits a contracted stream; downstream consumers never read raw table CDC.
- CDC connectors have their own database role with read access to the declared tables only, and replication slot lag is monitored (an abandoned slot can fill the database disk).

### VII.3 Exports to analytics and warehouses (I-72, MUST)

- Exports carry only contracted fields and respect data classes: personal data is pseudonymized or excluded unless the destination is approved for it.
- Each export records lineage: source feature, contract version, run ID, row counts.
- Data quality checks (row counts, null rates, key uniqueness, freshness) run on every load; failures stop downstream publication and alert the producer.

### VII.4 Backfills and replays (I-73, MUST)

- [INT-003.13] Backfills are workflows (Structure Contract role 09) run by a lifecycle, or Processes when pausable or cross-feature (Harmonization H-21), never ad-hoc scripts against production.
- They are throttled (declared rows or events per second) and pausable, and they checkpoint progress so they resume after a crash.
- Replayed events carry `replay: true` and the replay run ID in their envelope. Consumers decide whether side effects (emails, charges, external calls) are suppressed during replays; by default they are.
- Large replays go to a dedicated replay topic or a time-boxed window, so live traffic is not starved.

### VII.5 Schema evolution in data (I-74, MUST)

- Additive changes only within a contract version. Renames are add-new, dual-populate, migrate consumers, drop-old.
- [INT-003.14] Type widening (int to long, required to optional) is announced and tested against every registered consumer.
- Destructive changes (drop, narrow, change meaning) require a new version and a deprecation window of at least the longest registered consumer's release cycle plus data.destructive\_change\_buffer.

### VII.6 Retention and deletion across copies (I-75, MUST)

- Every copy of data (projection, cache, export, vendor) is listed in the registry with its retention.
- Deletion and erasure requests propagate to all listed copies through events, and completion is tracked per copy. A copy that cannot delete (immutable logs) uses crypto-shredding (Structure Contract VII.9).

## Part VIII: Identity, Secrets and Network Security Across Boundaries

Every boundary crossing is authenticated by workload identity, authorized with least privilege, carried over encrypted transport, and leaves an audit record; network location alone grants nothing.

### VIII.1 Workload identity (I-80, MUST)

- [INT-003.15] Services authenticate to each other with workload identities (mTLS certificates issued by the mesh or platform, or short-lived signed tokens), never with shared static API keys inside the organization.
- [INT-003.16] Cloud access uses identity federation (for example GKE Workload Identity). Long-lived service-account key files are forbidden; existing ones are inventoried and removed.
- Each integration uses its own identity, so access can be revoked and audited per integration.

### VIII.2 Propagating the end user (I-81, MUST)

- When a call acts on behalf of a user, the user's identity travels with it as a verifiable token (token exchange or signed internal token), alongside the workload identity. The receiver authorizes both: "may this service call me" and "may this user do this".
- [INT-003.17] A service MUST NOT accept a user ID in a plain header or body field as proof of identity.
- [INT-003.18] Tokens forwarded across boundaries are narrowed (audience, scope, lifetime) for the receiver; a user's full session token is never passed to a third party.

### VIII.3 Least privilege (I-82, MUST)

- Each integration's permissions are declared in the registry and granted exactly: specific APIs, specific resources, specific verbs.
- [INT-003.19] Wildcard roles (`*` verbs, project owner, cluster-admin) are forbidden for integrations.
- Permissions are reviewed when the integration changes and at the interval review.permission\_interval; unused permissions are removed based on access logs.

### VIII.4 Secrets (I-83, MUST)

- [INT-003.20] Secrets live in a secret manager and are injected at runtime. Never in code, images, Git, CI logs, error messages, spans or events.
- Every secret has an owner, a rotation interval and a rotation procedure that works without downtime (two active versions during rotation).
- Secret access is audited. A leaked secret is revoked first and investigated second.
- Secret scanning runs on every commit and on container images.

### VIII.5 Network (I-84, MUST)

- All traffic crossing a process boundary is encrypted (TLS 1.2+; mTLS inside the platform).
- Egress is deny-by-default: each package declares the external hosts it may reach, enforced by egress policy or proxy. A new vendor requires a registry entry and an egress rule.
- Ingress for partners and webhooks goes through a dedicated gateway with request size limits, rate limits and WAF rules.
- Outbound requests to URLs that come from data (user input, partner registration, vendor responses) pass SSRF protection (Part V.7).

### VIII.6 Audit (I-85, MUST)

- Every boundary crossing that changes state records: caller workload, end user if any, target, operation, outcome, trace ID, timestamp.
- Audit records go through the outbox to a retained, append-only sink whose retention meets the compliance requirement of the platform.
- Administrative and break-glass access to integrations is audited with the reason given.

## Part IX: Resilience Across Boundaries

Every integration declares how it fails before it is built; at runtime each dependency is isolated so its failure degrades one capability instead of taking down the platform.

### IX.1 Degradation modes (I-90, MUST, declared per integration)

| Mode | Behaviour when the other side fails | Use for | Never use for |
| --- | --- | --- | --- |
| Fail closed | Reject the request with 503 and a clear error | Authorization, authentication, payment authorization, policy checks | Optional enrichments |
| Fail open | Proceed without the dependency, record that it was skipped | Non-security enrichments, recommendations, analytics | Anything security- or money-related |
| Serve stale | Use the last known value within a declared maximum age | Configuration, catalogs, projections, feature flags | Balances, permissions after revocation |
| Queue for later | Accept the request, store intent in the outbox, complete when the dependency returns | Notifications, provisioning, exports, partner callbacks | Operations the user must see succeed now [INT-003.21] |
| Disable capability | Hide or refuse the dependent feature while the rest works | Large optional features tied to one vendor | Core flows |

The registry records the mode and the user-visible effect. A runbook says how to switch modes manually (kill switch, I-15).

### IX.2 Failure-mode checklist per integration (I-91, MUST)

Each integration documents its behaviour for each case below and has a test for the ones marked with an asterisk:

| Failure | Expected behaviour |
| --- | --- |
| Connection refused, DNS failure\* | `unavailable`, breaker counts it, degradation mode applies |
| Timeout\* | Outcome unknown for writes (Part IV.4), retry for idempotent reads |
| Slow responses (latency above the declared budget)\* | Bulkhead caps concurrency; callers fail fast after deadline |
| 429 / quota exhausted\* | `throttled`; slow down; no breaker trip |
| 5xx burst | Retry within budget, then breaker opens |
| Wrong but well-formed data | Schema validation rejects; alert; never propagate [INT-003.22] |
| Partial success (batch half applied) | Per-item results recorded; idempotent resubmission of failed items |
| Credential expired or revoked\* | `credential`; page owner; no retry loop |
| Dependency returns after outage | Ramp traffic gradually (breaker half-open, limited concurrency); drain queued work at bounded rate |
| Duplicate or out-of-order delivery\* | Inbox and version checks absorb it |

### IX.3 Isolation (I-92, MUST)

- [INT-003.23] Each dependency has its own bulkhead (connection pool, concurrency limit, worker pool). A slow vendor must not consume the pool used by the database or another vendor.
- [INT-003.24] Queues per dependency: one stuck partner endpoint must not block deliveries to other partners.
- Critical and non-critical traffic to the same dependency are separated where volume justifies it (separate limiters or priority lanes).

### IX.4 Load shedding and backpressure (I-93, MUST)

- When saturated, a service sheds the least important work first (declared priority classes) and returns 503 with `Retry-After`, rather than slowing everything down.
- Consumers apply backpressure (pause partitions, bounded in-flight work) instead of buffering unboundedly in memory.
- Producers to a slow consumer are protected by the broker; producers to a slow synchronous API are protected by the bulkhead and deadline.

### IX.5 Deadline budgets across hops (I-94, MUST)

```text
route.deadline = D        declared per route in integrations.yml
│
├── budget.ingress        ingress middleware + authentication
├── budget.service        service logic
├── budget.ask            ASK {feature}; the callee receives budget.ask minus its own work
├── budget.vendor         {integration} = retry.max_attempts × timeout.request + backoff
└── budget.slack          response serialization + margin

INVARIANTS
├── budget.ingress + budget.service + budget.ask + budget.vendor + budget.slack ≤ D
├── retries live inside budget.vendor; they are never added after it
└── no attempt starts when the remaining deadline < the dependency's measured latency
                                                       (source: measured, Part 0.6)
```

- Budgets are written in the registry for each synchronous integration on a user path. The sum of a path's budgets stays below the route deadline.
- Retries are planned inside the budget, not added on top of it.

### IX.6 Recovery (I-95, MUST)

- After a dependency recovers, queued work drains at a bounded rate so the recovering system is not knocked down again.
- Caches warmed from a recovered dependency use request coalescing (one fetch per key) to prevent stampedes.
- [INT-003.25] Automated recovery actions (failover, restart, scale-out) are rate-limited and logged; they never loop.

## Part X: Change Management Without Breaking Existing Integrations

Every boundary change follows expand → migrate → contract across separate releases, readers ship before writers, and a change is only safe if the previous release can still run against what the new one writes.

### X.1 The universal pattern (I-100, MUST)

```text
              RELEASE 1               RELEASE 2               RELEASE 3
              EXPAND                  MIGRATE                 CONTRACT
        ┌────────────────────┐  ┌────────────────────┐  ┌────────────────────┐
        │ add the new shape  │  │ readers first,     │  │ remove the old     │
        │ beside the old;    │─►│ then writers;      │─►│ shape              │
        │ both work          │G1│ consumers move     │G2│                    │
        │                    │  │ behind flags       │  │                    │
        └────────────────────┘  └────────────────────┘  └────────────────────┘
old shape  ═══════════════════════════════════════════╡ removed after G2
new shape          ══════════════════════════════════════════════════════════►

G1    new shape deployed in every environment and region
G2    old-shape usage = 0 for deprecation.zero_usage_period
      AND every registered consumer has confirmed migration
RULE  no single release contains EXPAND and CONTRACT for the same boundary
```

&#91;embedded content: expand, migrate, contract · 3 releases, 2 gates\]

The overlap between the two bars is what makes rollback safe: at every point, the previous release can still read and serve what the current one writes.

No release combines EXPAND and CONTRACT for the same boundary. A change that cannot be split this way needs an architecture review and a written rollback plan.

### X.2 Compatibility by contract type (I-101, MUST)

| Change | Synchronous API | Event / stream | Database (shared via contract) | Infrastructure resource |
| --- | --- | --- | --- | --- |
| Add optional field | Safe | Safe | Safe (nullable column) | Safe |
| Add required field | Breaking: new version, or optional with default | Breaking: new version | Expand as nullable, backfill, then constrain | Breaking for existing objects: default it [INT-003.26] |
| Remove field | Breaking: deprecate, measure, remove in new major | Breaking: new version | Stop reading, stop writing, then drop | Remove from desired state only after no consumer reads it |
| Rename | Add new + dual-populate + remove old | Same | Same | Create new + migrate + delete old (never in-place for stateful) [INT-003.27] |
| Change type or meaning | Always a new field or version | Always a new version | New column | New resource |
| Add enum value | Minor, announced; consumers must default unknowns | Same | Same | Same [INT-003.28] |
| Tighten validation | Breaking for callers: shadow, then flag, then enforce | Breaking for producers | Constraint added as `NOT VALID`, validated later | Policy in audit mode first |
| Change error kind or latency class | Breaking behaviour (Part II.6) | — | — | — |

### X.3 Readers before writers (I-102, MUST)

- When a data format changes (event payload, stored document, cache entry, column meaning), release the code that can **read** both formats first, everywhere, then release the code that **writes** the new format.
- This keeps rollback safe: if the writer release is rolled back, readers still understand data already written.
- Caches and queues are drained or versioned (`cache key v2:`) when entry formats change.

### X.4 Rollback safety (I-103, MUST)

- Every boundary change states in its PR whether it is rollback-safe, and why. A change that is not rollback-safe requires a flag that can neutralize it, or approval from the integration owner and the on-call.
- [INT-003.29] Database migrations are never rolled back by running `down` in production once new data exists; they are rolled forward.
- Vendor-side changes that cannot be undone (deleted remote resources, sent messages) sit behind the queue-for-later mode during rollout so they can be paused.

### X.5 Flags and progressive delivery (I-104, MUST)

- Behaviour changes at a boundary ship behind a flag scoped by tenant, region or percentage. Flags have an owner and an expiry date; expired flags fail a CI check.
- Rollout order: internal tenants → canary tenants or one region → percentage ramp → all, with automated comparison of error rate, latency and business metrics at each step.
- [INT-003.30] Kill switches (I-15) are separate from rollout flags and are never removed.

### X.6 Deprecation procedure (I-105, MUST)

1. Announce: registry entry marked `deprecated` with a sunset date; consumers notified through their owners.
2. Signal: `Deprecation` / `Sunset` headers, event metadata, and log warnings for callers of the old shape.
3. Measure: usage per consumer identity, visible on the integration dashboard.
4. Migrate: consumers move; the owner tracks remaining callers.
5. Brownout (optional, for stragglers): scheduled short periods where the old shape returns errors, announced in advance.
6. Remove: after zero usage for the declared period; registry entry updated.

### X.7 Dependency and vendor upgrades (I-106, MUST)

- SDK, client library and infrastructure version upgrades come from automated update PRs, one integration per PR, with changelogs linked.
- Major upgrades run the integration's full contract and failure-mode test suite (Part XI) before merge, and roll out per environment like any other boundary change.
- Vendor-initiated changes (new API version, deprecations) are tracked in the registry with owner and deadline, not in someone's inbox.

