## Part XVI: Hard Invariants for Critical Edges

These 29 invariants close the gaps where boundary systems fail in ways tests rarely catch: money, time, identity mapping, coordination, tenancy, transport and platform upgrades. All are non-waivable (Part 0.5).

### XVI.1 Data correctness at the boundary

| ID | Invariant |
| --- | --- |
| I-140 | Money is an integer in minor units plus an ISO 4217 currency code, everywhere: storage, events, contracts, vendor mapping. Unit prices and metered quantities are rates, not money (Data DAT-002.31). Floats for money are forbidden. Currencies with 0 or 3 decimal places are covered by mapping tests |
| I-141 | Timestamps crossing a boundary are UTC in RFC 3339 with an explicit offset. Local time never crosses a boundary. Durations are measured with monotonic clocks, never by subtracting wall-clock times |
| I-142 | Integer IDs and counters that can exceed 2^53 travel as strings in JSON, because JavaScript and many JSON parsers lose precision above it |
| I-143 | Every integration that links our entities to external ones keeps an ID-mapping table with unique constraints, over active mappings only, on `(integration, external_id)` and `(tenant, internal_id, integration)`. A replaced mapping is marked revoked with its time and kept, never deleted or overwritten. Duplicate creation is prevented by the constraint, not by application checks |
| I-144 | Text crossing a boundary is UTF-8. Identifiers and lookup keys are Unicode-normalized (NFC) and case rules are declared before comparison. Signatures are always verified on raw bytes, never on normalized text |
| I-145 | Responses with HTTP 200 that carry errors (GraphQL `errors`, batch partial failures, SOAP faults, `success: false` bodies) are parsed and mapped as errors by the adapter |

### XVI.2 Transport

| ID | Invariant |
| --- | --- |
| I-146 | HTTP clients do not follow redirects to a different host. On any redirect, `Authorization`, cookies and API-key headers are dropped. Redirect targets pass the same SSRF checks as the original URL |
| I-147 | Every adapter caps response size, streams large bodies, limits decompression ratio and archive expansion, and scans files received from outside before any other component opens them |
| I-148 | TLS certificates on every endpoint we expose or call (including partner endpoints and the mesh) are monitored for expiry, with alerts at certificate.expiry\_alert\_lead\_times |
| I-149 | Long-lived connections (database, broker, gRPC streams, WebSockets) have a maximum lifetime shorter than the credential-rotation overlap, so rotated credentials are picked up without restarts |

### XVI.3 Coordination and sagas

| ID | Invariant |
| --- | --- |
| I-150 | Any worker that holds a lease or leadership and causes external effects passes a fencing token (monotonic lease epoch) with each effect, and the receiving side or our operation record rejects stale epochs. Leases alone do not prevent split-brain. Where the receiver can check a precondition (version or resource version), the effect carries it; where it cannot, every attempt reuses the operation's idempotency key (I-43) and reconciliation checks the result |
| I-151 | Every saga has a total deadline and per-step deadlines. A saga past its deadline is detected, alerted and moved to compensation or a manual-resolution queue; sagas never wait forever |
| I-152 | Compensations are idempotent, retried with backoff, and their own failure creates a manual-resolution item with full context and an owner. A failed compensation is an S1 incident for money, access and provisioning flows |
| I-153 | An ordered consumer that hits a poison message parks that key (holds later events for the same aggregate in a parking table) and continues other keys. A whole partition is never blocked by one message |
| I-154 | Consumers process every schema version still present in any DLQ or retained topic. A version is dropped from consumers only after DLQs and retention windows contain none of it |
| I-155 | Producers and consumers cache schemas from the schema registry so a registry outage does not stop serialization of already-known versions |

### XVI.4 Tenancy

| ID | Invariant |
| --- | --- |
| I-156 | Vendor credentials, accounts and endpoints are resolved by tenant ID from the registry or secret store, never from request input. A cross-tenant test proves tenant A's call cannot use tenant B's credentials |
| I-157 | Shared vendor quotas are divided into per-tenant shares with a fair-share limiter; one tenant cannot exhaust a shared quota |
| I-158 | Tenant ID is part of every idempotency key, cache key, inbox key, external ID mapping and audit record that crosses a boundary |

### XVI.5 Time and scheduling

| ID | Invariant |
| --- | --- |
| I-159 | Schedules are declared in UTC or with an explicit IANA time zone, and the behaviour on DST gaps and repeats is defined (skip or run once). A local-time cron without a zone is forbidden |
| I-160 | Scheduled outbound work is jittered across its window; no fleet-wide calls exactly on the hour or minute |
| I-161 | Hosts sync clocks with NTP and alert on drift beyond the smallest timestamp tolerance used by any verifier (for example webhook windows and token expiry) |

### XVI.6 Platform and control plane

| ID | Invariant |
| --- | --- |
| I-162 | Before any Kubernetes upgrade, every manifest, Helm chart and generated object is scanned for API versions removed in the target version, and control-plane to node and management to workload cluster version skew stays within the supported window |
| I-163 | Admission webhooks declare `failurePolicy`, timeouts and namespace selectors. Selectors exclude system namespaces and the webhook's own namespace, so a down webhook cannot block its own recovery. Webhooks run with at least 2 replicas and a disruption budget |
| I-164 | CRDs with multiple versions run highly available conversion webhooks, migrate stored objects to the storage version before a version is removed, and are tested for round-trip conversion |
| I-165 | Controllers handle watch expiry (HTTP 410 Gone, resource version too old) by relisting, and never assume watch continuity |
| I-166 | Large payloads are never stored in Kubernetes objects (ConfigMaps, Secrets, custom resources); the cluster's request-size limit (k8s.max\_object\_bytes, read from the cluster's configuration) caps them. Large data goes to object storage and the object holds a reference |
| I-167 | Every cloud resource we create is tagged with owner feature, tenant, operation ID and environment. An orphan sweeper finds untracked resources and alerts; it deletes only after a tag match, a grace period and an audit record |
| I-168 | When an IP-based allow-list exists on a partner or vendor side, our egress addresses are fixed (NAT gateways, reserved IPs) per region, including disaster-recovery regions, and listed in the registry. Failover must not change our source IPs unannounced |

### XVI.7 Content and automation safety

- [INT-006.01] Content from vendors, partners and models (including LLM outputs) is Z3 data. It never triggers tool execution, infrastructure changes, permission changes or outbound calls without validation against an allow-list of actions and parameters (I-07, I-12).
- Legal holds override deletion, erasure and retention workflows. A hold is recorded in the registry for each affected copy, and deletion workflows check it before acting.

## Part XVII: Lifecycle-Level Integration Risks

The parts above govern a single call; this part governs what happens to all integrations at once: startup, health probes, control-plane dependencies, restore and failover, tenant lifecycle, broker limits, supply chain, telemetry, capacity and ownership. All rules are non-waivable (Part 0.5).

### XVII.1 Health probes and startup (I-170, I-171)

- **I-170.** Liveness probes check only the process itself. Readiness checks only dependencies without which no request can be served, declared per package. A vendor, partner or optional dependency never appears in a probe, so its outage cannot cause restarts, evictions or traffic drain across the fleet.
- **I-171.** A service starts and serves in its declared degraded mode when a non-critical dependency is down. Startup never waits on a synchronous call to another package. CI builds the package startup graph from `integrations.yml` and fails on cycles.

```text
PROBE        MAY CHECK                                   MUST NOT CHECK
├── liveness   the process itself (deadlock, event loop)   any dependency
├── readiness  dependencies without which NO request can   vendors, partner APIs, optional
│              be served (declared per package)            dependencies, other packages' health
└── startup    one-time local initialization               remote availability
```

### XVII.2 Control dependencies (I-172, I-173)

- **I-172.** The flag service, secret manager, KMS, DNS, service discovery, schema registry and configuration service are dependencies of every integration. Each has declared behaviour when unavailable: the last-known-good value is served for at most `cache.last_known_good_max_age`, and then the declared degradation mode applies. Kill switches (I-15) are readable from a local fallback, so they work when the flag service is down.
- **I-173.** Encryption uses envelope encryption with cached data keys whose lifetime is declared. KMS unavailability behaviour is declared per integration. Key rotation never makes previously written data unreadable; old key versions are retained until no data encrypted with them remains.

### XVII.3 Restore and failover (I-174, I-175, I-176)

- **I-174.** Restoring a database from backup is an integration event. External systems may hold state newer than the restored data, and already-published outbox rows may republish. Every integration with `has_external_state: true` in the registry is reconciled before its external effects, and the traffic that depends on them, resume. An unreconciled integration keeps only its own effects, and those that depend on its state, held.
- **I-175.** Region failover with asynchronous replication can lose up to `rpo` of our writes that vendors already executed. Post-failover reconciliation by operation records and vendor lookup is mandatory before external effects resume.
- **I-176.** The disaster-recovery region has its own registered vendor endpoints, credentials, egress IPs (I-168) and webhook URLs, registered with vendors before any failover. The procedure is exercised in game days (I-114).

```text
RESTORE OR REGION FAILOVER
│
├── 1  hold external effects: outbound queues paused; kill switches set to queue mode
├── 2  outbox rows may republish ══► consumers deduplicate (Structure Contract D-04)
├── 3  for each integration with has_external_state: true
│      └── reconcile operation records against {vendor} by our reference
│          ├── vendor has it, we do not ─────────► import, mark reconciled
│          ├── we have it, vendor does not ──────► requeue with the SAME idempotency key
│          └── both have it, states differ ──────► manual-resolution item (I-152)
├── 4  verify credentials, egress IPs and webhook URLs for the active region
└── 5  release effects integration by integration; record evidence (I-188)
       └── any step incomplete for an integration ──► STOP: its effects and its dependents' stay held
```

### XVII.4 Tenant lifecycle across integrations (I-177, I-178, I-179)

- **I-177.** Tenant onboarding is a saga across every integration the tenant uses (accounts, credentials, webhooks, quota shares), with a compensation per step.
- **I-178.** Tenant offboarding cascades to every integration and finishes only with proof from each. A tenant is never marked deleted while any integration lacks proof.
- **I-179.** Tenant suspension stops outbound effects for that tenant (queued or rejected, as declared) while inbound verification, audit and legal holds continue.

```text
TENANT OFFBOARDING SAGA ─ owned by the feature that owns tenant lifecycle
│
├── 1  suspend outbound effects for the tenant (I-179)
├── 2  for each integration where the tenant is enabled (registry + external ID map)
│      ├── revoke tenant credentials and keys
│      ├── deregister tenant webhooks at {vendor}
│      ├── export or delete tenant data at {vendor}, as the contract requires
│      └── record proof: request ID, vendor confirmation, timestamp
├── 3  delete tenant projections, caches, inbox and outbox rows (legal holds checked first)
└── 4  mark the tenant deleted ONLY when every integration has proof
       └── any integration without proof ──► STOP + alert the owner
```

### XVII.5 Messaging platform limits (I-180, I-181, I-182)

- **I-180.** Every event fits within `broker.max_message_bytes`, read from the broker's configuration. Larger payloads use a claim check: the payload goes to object storage, and the event carries a reference whose access control and retention match the event's.
- **I-181.** Changing the partition count of a keyed topic breaks per-key ordering. It is a migration (new topic, dual-publish, consumer cutover), never an in-place change.
- **I-182.** Every topic declares its producers and consumers by workload identity, and the broker enforces those ACLs. Wildcard topic ACLs are forbidden.

### XVII.6 Supply chain of integration code (I-183, I-184)

- **I-183.** Vendor SDKs, client libraries, code generators and images are pinned by version and checksum, come from approved registries, and are scanned for vulnerabilities and licences before merge. Provenance is verified wherever the ecosystem provides it.
- **I-184.** Production builds never resolve floating versions. A change in an SDK's transitive dependencies is reviewed like a change to the SDK itself.

### XVII.7 Telemetry is an integration (I-185)

- **I-185.** Observability backends (tracing, logging, metrics, error tracking) are registered integrations with data classes, region and retention. Personal and secret data is scrubbed before export. Export failure never blocks requests: buffers are bounded and drops are counted.

### XVII.8 Capacity and vendor schedules (I-186, I-187)

- **I-186.** Each synchronous integration on a user path has a load test against a sandbox, within the vendor's documented limits, and its capacity headroom is recorded with `source: measured`.
- **I-187.** Vendor maintenance windows and announced changes are recorded in the registry. Before an announced maintenance window, the integration switches to its declared degradation mode.

### XVII.9 Evidence and ownership (I-188, I-189)

- **I-188.** Every MUST in this contract produces retained evidence (CI result, test report, review record, reconciliation report) linked to the release. Audits are answered from evidence, never from memory.
- **I-189.** When an integration changes owner, the registry, `CODEOWNERS`, on-call routes, secret access and vendor contacts move in one change. An integration whose owner team no longer exists raises an alert.

## Appendix: Integration Review Checklists

Use these four checklists at the four gates of an integration's life; copy the relevant one into the PR or design review and tick every line or link a waiver.

### A.1 Design review (before code)

- [ ] Class, direction and channel chosen (Part 0.1); ASK justified if used
- [ ] Owning feature and owning team named; no second client to the same vendor elsewhere
- [ ] Trust zone set; data classes and region recorded; DPA referenced for personal data
- [ ] Contract located, versioning understood, change notifications subscribed
- [ ] Degradation mode and user-visible effect decided
- [ ] Deadline budget fits the route; retry plan stays inside it
- [ ] Idempotency strategy defined for every effectful call
- [ ] Quotas and cost limits known
- [ ] Identity and least-privilege permissions listed
- [ ] Exit plan written
- [ ] Registry entry created with `status: proposed`

### A.2 Pre-merge (every PR touching a boundary)

- [ ] Vendor and wire types stay inside the adapter
- [ ] Timeouts on every outbound call; retries only in the adapter, only for idempotent operations
- [ ] Unknown values and malformed payloads handled and tested
- [ ] Port conformance suite passes for every real adapter (sandbox)
- [ ] Failure-injection tests for the starred cases in Part IX.2
- [ ] Contract diff and consumer contract verification green
- [ ] Change phase stated (expand, migrate or contract); rollback safety stated
- [ ] Behaviour change behind a flag with owner and expiry
- [ ] Registry entry matches code (`check` green)
- [ ] No secrets, personal data or tokens in logs, spans, events or fixtures

### A.3 Pre-launch (before production traffic)

- [ ] Production credentials in the secret manager with rotation configured
- [ ] Egress rule and ingress gateway rules deployed from the registry
- [ ] Dashboard, SLO and burn-rate alerts live; runbook linked from alerts
- [ ] Kill switch tested in staging
- [ ] Webhook verification, dedupe and polling fallback tested end to end (if inbound)
- [ ] Reconciliation job scheduled for critical objects (if async vendor)
- [ ] Rollout plan: internal → canary → ramp, with metrics to compare
- [ ] On-call briefed; vendor support contact and account ID in runbook
- [ ] Registry entry moved to `status: active` with `review_due` set

### A.4 Retirement

- [ ] Registry entry `deprecated` with sunset date; consumers notified
- [ ] Usage metrics at zero for the declared period
- [ ] Code, adapters, lifecycles and routes removed
- [ ] Credentials revoked at the vendor and deleted from the secret manager
- [ ] Egress and ingress rules removed
- [ ] Data held by the vendor exported or deleted per contract; deletion confirmed
- [ ] Copies listed in the registry cleaned up or retention confirmed
- [ ] Registry entry `status: retired`, kept for registry.retired\_retention
