## Part II: Cross-Feature Integration (Class 1)

The compiler catches broken signatures between features, but not broken behaviour; this part makes behavioural changes safe through impact analysis, conformance suites, shadow mode and expand/contract.

Structure Contract Part IV defines the channels (ASK through kernel capabilities or consumer ports plus bridges, TELL through the outbox, SHARE through projections). This part defines how to change them.

### II.1 Impact analysis before any change (I-20, MUST)

- Before changing a kernel capability, a bridge-facing export, or an event, run `graph-scan` and list every consumer from `context.yml` (`asks:`, `events.consumes:`, `projections:`).
- The PR description includes that list. `CODEOWNERS` on `src/shared/kernel/capabilities/*` and `contracts/asyncapi/*` requires approval from each consuming feature's owner for breaking or behavioural changes.
- A change with zero listed consumers still needs the scan output attached, so reviewers can see it was checked.

### II.2 Capability conformance suites (I-21, MUST)

- Every kernel capability ships a conformance test suite in `src/shared/kernel/capabilities/{name}/conformance/` describing its behavioural contract: inputs, outputs, error kinds, idempotency, latency class.
- The providing feature runs that suite against its implementation. A second implementation (remote adapter after extraction, a second vendor) runs the same suite.
- Consumers write tests against the capability's real implementation on real infrastructure. This is how in-process integrations stay honest after extraction.

### II.3 Kinds of change and how to ship them

| Change | Example | How to ship without breaking |
| --- | --- | --- |
| Additive signature | New optional field on a capability request | Direct; conformance suite gains a case |
| Breaking signature | Rename or remove a method | Expand/contract: add `CheckV2`, provider implements both, consumers migrate one by one, remove `Check` when the scan shows zero users |
| Behaviour tightening | Authorization starts denying a previously allowed action | Shadow mode first (II.4), then flag-gated enforcement per tenant, then default on |
| Behaviour loosening | Validation accepts more inputs | Check every consumer that relied on the rejection; ship behind a flag |
| Event schema | Covered by Structure Contract X-07 | New version, dual-publish window |
| Provider swap | Authorization moves to a new policy engine | Dual-run: both evaluate, old one decides, differences logged, then switch (II.5) |
| Feature removal | Retiring a capability provider | Structure Contract XIII.4; plus a replacement provider or an explicit removal from all consumers first |

### II.4 Shadow mode (I-22, MUST for every behaviour change at a boundary)

- New logic runs beside the old one on real traffic. The old result is returned; the new result is only compared and logged as a metric (`shadow.mismatch{capability,reason}`). For a call with effects, the compared result is the request the new logic would send, which is not sent.
- [INT-002.01] Shadow mode MUST NOT cause side effects: no writes, no events, no outbound calls with effects.
- Promotion criteria are written before starting: declared in the registry as shadow.promotion\_criteria, with every mismatch class explained.

### II.5 Dual-run for provider swaps (I-23, MUST)

```text
                    ┌──────────────────────────────────────────────┐
  consumer ───────► │ dual-run decorator (src/infra/resilience/)   │
                    │ owns: comparison, switch flag                │
                    └───────┬──────────────────────────────┬───────┘
                            │ ──► decides                  │ ──► shadow call
                            │     result IS returned       │     own timeout, no side effects
                            ▼                              ▼     result NOT returned
                    ┌───────────────┐              ┌───────────────┐
                    │ old provider  │              │ new provider  │
                    └───────┬───────┘              └───────┬───────┘
                            └──────────► compare ◄─────────┘
                                            │
                                            ▼
                          metric  shadow.mismatch{capability, reason}
                          switch  runtime flag on the decorator; reversible without a deploy
```

- The dual-run decorator owns the comparison; the bridge only delegates (Harmonization H-82). The new provider's latency is excluded from the request path (fire-and-forget with its own timeout, or replayed asynchronously from logs).
- The switch is a runtime flag on the decorator, reversible without a deploy.

### II.6 Things that look harmless and are not

- **Changing error kinds.** Turning `not_found` into `rejected` changes consumers' retry and degradation behaviour. Treat as a breaking behaviour change.
- **Changing latency class.** A capability that was in-memory becoming a remote call breaks consumers' deadline budgets. Declare `latency_class` in the capability and treat changes as breaking.
- [INT-002.02] **Adding a synchronous dependency inside a provider.** Feature B starting to ASK feature C makes every consumer of B depend on C. Structure Contract X-06 (depth ≤ 2) catches this; the PR must show the new graph.

## Part III: Cross-Package and Internal Service Integration (Class 2)

[INT-002.03] Two deployables never release at the same instant, so every change between them must work with the previous version of the other side in both directions; consumer-driven contract tests prove that before deploy.

### III.1 Contracts and clients (I-30, MUST)

- The provider package publishes its contract in `contracts/{format}/{feature}/v{n}/` (Structure Contract Part II).
- [INT-002.04] Consumers use a client generated from that contract into `src/infra/clients/{provider}/generated/`, pinned to a contract version in the consumer's lock file. Hand-written clients for internal APIs are forbidden.
- [INT-002.05] Generated clients contain transport only. Retries, caching, mapping to domain types and degradation live in the consumer's adapter (Structure Contract R-01), never in a shared client library.
- [INT-002.06] Shared libraries between packages MAY contain only pure code (types, validation, math) under semantic versioning. A shared library containing business logic or network clients creates a distributed monolith and is forbidden.

### III.2 Version skew (I-31, MUST)

During a rolling deploy, old and new versions of both sides run at once.

```text
                         CONSUMER VERSION
                 ┌────────────────┬────────────────┐
                 │      N-1       │       N        │
┌────────────────┼────────────────┼────────────────┤
│ PROVIDER  N-1  │  ✓ current     │  MUST work     │
│                │                │  (1)           │
├────────────────┼────────────────┼────────────────┤
│ PROVIDER  N    │  MUST work     │  ✓ target      │
│                │  (2)           │                │
└────────────────┴────────────────┴────────────────┘
(1) consumer N tolerates the old provider: new fields optional, new calls behind flags
(2) provider N serves old consumers: nothing removed, renamed or retyped
```

- [INT-002.07] A provider change MUST serve consumers built against the previous contract version.
- [INT-002.08] A consumer change MUST work against the provider's previous version (new fields optional, new endpoints feature-flagged until the provider is deployed).
- [INT-002.09] Provider responses and events we consume MUST be accepted with unknown fields (ignore, never reject; requests to our own APIs reject them, Data DC-100) and MUST NOT depend on field order.
- [INT-002.10] Enum additions are breaking for consumers that switch exhaustively. Consumers MUST handle unknown enum values with a default branch; providers announce enum additions as MINOR changes.

### III.3 Consumer-driven contract tests (I-32, MUST for synchronous APIs and events)

- Each consumer publishes the interactions it relies on (requests it sends, fields it reads) as a contract file to a broker or the provider's repository.
- Provider CI replays every consumer's contract against the new build. A failure blocks the provider's deploy.
- A deploy gate checks that the version about to be deployed is verified against the versions of its consumers currently deployed in that environment.
- This complements schema diffing: diffing catches syntactic breaks; consumer contracts catch semantic ones ("we read `status` and expect `ACTIVE`").

### III.4 API versioning and deprecation (I-33, MUST)

- Major versions live in the path or package (`/v1/`, `rbac.v1`). Nothing breaks within a major version.
- A deprecated version returns `Deprecation` and `Sunset` response headers with dates, and the provider emits a metric per calling workload identity.
- An old version is removed only when its usage metric has been zero for a declared period (deprecation.zero\_usage\_period) and every registered consumer has confirmed migration.
- Minimum support: the previous major version for at least deprecation.min\_support\_window after the new one is generally available.

### III.5 Synchronous calls between services (I-34, MUST)

- [INT-002.11] Addresses come from `deploy/topology/network_map.yaml` and environment config, never hard-coded hosts.
- Deadlines propagate on every hop; each hop subtracts its own expected processing time before passing the remainder on.
- [INT-002.12] Fan-out per request is bounded and declared. Unbounded fan-out (one call per item in a user-supplied list) is forbidden; use batch endpoints.
- Hedged requests (sending a second copy after a delay) MAY be used only for idempotent reads, with a hedging budget.
- Responses that can grow are paginated with opaque cursors. Payload size limits are part of the contract.

### III.6 Asynchronous integration between packages (I-35, MUST)

- [INT-002.13] The producing package owns its topics and schemas. Consumers in other packages subscribe with their own consumer group; consumer groups are never shared across packages.
- Cross-package event schemas are registered in the schema registry with a compatibility mode (default `FULL_TRANSITIVE` for retained topics).
- [INT-002.14] Producers MUST NOT emit internal domain events directly to other packages. They publish integration events: stable, versioned, minimal, documented. Internal events may change freely; integration events follow Part X.

### III.7 Distributed consistency (I-36, MUST NOT)

[INT-002.15] Two-phase commit and distributed transactions across packages are forbidden. Multi-package processes are sagas with compensations, idempotent steps, and are Orchestration processes owned by one package (Harmonization H-21).

### III.8 Example: platform APIs calling each other

For a platform with separate cluster, cloud and workload APIs:

- [INT-002.16] Workload API needs cluster capacity to place a workload: **SHARE**, a cluster inventory projection built from Cluster API integration events, with declared staleness. A placement that must be exact re-validates with an **ASK** at commit time.
- Cluster API state changes (cluster degraded, node pool resized) are **TELL** integration events.
- Creating cloud resources for a workload is a **saga** owned by Workload API: request → Cloud API acknowledges → resource ready event → workload proceeds, with a compensation that releases resources on failure.

## Part IV: Outbound Third-Party Platforms (Class 3)

A vendor can change, throttle, fail or disappear without asking you, so every vendor sits behind a port named after the capability, every effectful call carries a deterministic idempotency key, and every vendor state you depend on is periodically reconciled.

### IV.1 Port and adapter naming (I-40, MUST)

- The port is named for **our capability**, not the vendor: `payments.gateway.port`, `notifications.email.port`, `assistant.llm.port`, `security.siem.port`.
- The adapter is named for the vendor: `{f}.{vendor}.{capability}.adapter` (for example `billing.stripe.gateway.adapter`).
- Vendor SDK types, enums, errors and pagination objects stay inside the adapter. Services see only our types.
- Do not design a lowest-common-denominator multi-vendor abstraction before a second vendor is real. The port describes what *we* need; a second adapter later fills the same port.

### IV.2 Pinning and change detection (I-41, MUST)

- Pin the vendor SDK version in the lock file and the vendor API version explicitly (header or URL) wherever the vendor supports it. The registry records both (Part XIII).
- SDK and API-version upgrades are separate PRs with the vendor changelog linked and the adapter's conformance tests green.
- Each vendor integration has an owner subscribed to the vendor's changelog, deprecation notices and status page. Announced sunset dates go into the registry with an alert at vendor.sunset\_alert\_lead\_time before.

### IV.3 Mapping vendor states (I-42, MUST)

- Every vendor status, error code and enum is mapped explicitly into our types in the adapter's ACL.
- Unknown vendor values map to a declared `unknown` state that is logged, counted and treated conservatively (for example a payment in an unknown state is neither "paid" nor "failed"; it is queued for reconciliation).
- [INT-002.17] Vendor error mapping (kinds of Harmonization H-30): network errors and 5xx become `unavailable` (retryable); a timeout after send becomes `unknown`; 429 becomes `throttled` (slow down, honour `Retry-After`); 4xx validation errors become `invalid` and business declines `rejected` (neither retried); authentication errors become `credential` (page the owner, never retried in a loop).

### IV.4 Idempotency with vendors (I-43, MUST)

- Every call with an effect (charge, send, create, provision) carries an idempotency key derived deterministically from our operation (templates: Harmonization H-81), stored with the operation before the call.
- [INT-002.18] Retries and replays reuse the stored key. A new random key per attempt defeats the purpose and is forbidden.
- If the vendor has no idempotency support, the adapter implements check-then-act: look up by our reference (vendor metadata field, client reference ID) before creating, and the operation record tracks `requested → confirmed`.
- [INT-002.19] When a call times out, its outcome is **unknown**, not failed. The operation moves to `pending_confirmation` and is resolved by lookup or reconciliation, never by blindly calling again with a different key.

&#91;embedded content: vendor operation states · 7 states, timeout path highlighted\]

[INT-002.20] Every effectful vendor call is an operation record with these states. A timeout or 5xx moves it to Outcome unknown, which is resolved by lookup or reconciliation, never by a fresh call with a new key.

### IV.5 Quotas, rate limits and cost (I-44, MUST)

- The adapter enforces the vendor's documented limits client-side with a token bucket per vendor account. When several replicas share one account, the limiter is shared (central store) or the quota is partitioned per replica.
- `throttled` responses slow the caller down; they do not open the circuit breaker (a breaker treats throttling as health failure and makes recovery slower).
- Per-vendor quota usage and cost are exported as metrics, attributed per tenant where billing allows, with alerts at quota.alert\_thresholds and budget.alert\_thresholds.
- Calls that can loop (retries inside workflows, LLM agent loops, recursive webhooks) have a hard per-operation cap on vendor calls.

### IV.6 Asynchronous vendor operations (I-45, MUST)

- When a vendor completes work later (provisioning, payment settlement, document processing), our operation enters a `pending` state.
- [INT-002.21] Completion arrives by webhook (Part V) **and** by a polling fallback in a lifecycle. Webhook-only designs are forbidden: webhooks get lost, delayed and disabled.
- A periodic reconciliation job compares our records with the vendor's for the integration's critical objects (payments, subscriptions, provisioned resources) and raises discrepancies as events and alerts.

### IV.7 Data sent to vendors (I-46, MUST)

- [INT-002.22] Send the minimum fields required. The egress mapping in the adapter is an explicit allow-list, not "send the entity".
- Personal and secret data go only to vendors approved for that data class and region, recorded in the registry with the data-processing agreement reference.
- For vendors that retain inputs (logs, prompts, analytics), redact or tokenize personal data before sending, and record the vendor's retention period.
- [INT-002.23] Vendor responses that contain user-generated or model-generated content are Z3 data: validate, size-limit, and never execute or render them unescaped.

### IV.8 Environments and credentials (I-47, MUST)

- Development and CI use vendor sandboxes. Production credentials exist only in production secret stores.
- Each environment uses a separate vendor account or project where the vendor supports it, so a test cannot touch production data or quotas.
- Credentials are scoped to the integration's needs (restricted API keys, scoped OAuth tokens) and rotated (Part VIII).

### IV.9 Exit plan (I-48, MUST)

Every vendor integration records how we would leave: data export path, the minimum second-adapter work, and contractual notice periods. An integration whose exit requires changing several features signals a leaking port.

## Part V: Inbound Integrations (Class 4)

An inbound request from a vendor or partner is verified on its raw bytes, stored durably and deduplicated, acknowledged fast, and processed asynchronously; its payload is a hint, not the truth.

### V.1 Webhook pipeline (I-50, MUST)

```text
REQUEST PATH ─ synchronous; finishes within webhook.vendor_ack_timeout
│
{vendor} ──► POST /webhooks/{vendor}/v{n}
│
├── 1  verify signature over raw body bytes
│      └── fail ──────────────────────────► 401 · log · metric           STOP
├── 2  check signed timestamp within webhook.timestamp_tolerance
│      └── fail ──────────────────────────► 401 · log · metric           STOP
├── 3  INSERT {owner}.webhook_inbox
│      unique (tenant, vendor, vendor_event_id)
│      ├── duplicate key ─────────────────► 200 · skip                   STOP
│      └── storage error ─────────────────► 5xx · vendor retries         STOP
└── 4  return 2xx

WORKER PATH ─ asynchronous lifecycle (R16); bounded concurrency
│
{owner}.webhook_inbox ◄══ polling fallback lifecycle inserts here too (I-45)
│
├── 5  claim a row with a lease and a fencing token (I-150)
├── 6  critical object type?
│      └── yes ──► fetch the current object from {vendor} API (I-53)
│                  └── vendor unavailable ──► row stays pending; retried by policy
├── 7  map through the ACL; unknown values flagged, never dropped (I-42)
├── 8  service applies by object state or version, never by arrival order
└── 9  mark processed in the same transaction as the service's writes
       └── failure ──► retry by policy ──► DLQ after the last attempt ──► owner alerted
```

&#91;embedded content: webhook handling · request path and worker path\]

[INT-002.24] The request path does only verification and a durable store; all business work happens on the worker path, which also receives events found by polling, so a lost webhook is never a lost event.

### V.2 Verification (I-51, MUST)

- Verify the signature over the **raw request body** before any parsing or JSON normalization; compare with a constant-time function.
- Reject requests whose signed timestamp is outside a tolerance window (webhook.timestamp\_tolerance, taken from the vendor's documentation) to stop replays.
- Support two active secrets during rotation; the registry records rotation dates.
- [INT-002.25] IP allow-lists MAY be added as defence in depth; they never replace signature verification.
- Endpoints are per vendor and versioned (`/webhooks/{vendor}/v1`), isolated from the user API: separate rate limits, separate authentication path, no user session handling.

### V.3 Durable acknowledgement (I-52, MUST)

- Return 2xx only after the raw event is durably stored in the owning feature's inbox. Return 5xx only when storage failed, so the vendor retries.
- [INT-002.26] Never do business processing synchronously inside the webhook request. Vendor timeouts are short, and slow responses cause duplicate deliveries and eventually endpoint disablement.
- Unknown event types are stored and acknowledged with 2xx, counted, and ignored by processing. Failing them makes vendors disable the endpoint.

### V.4 Treat the payload as a hint (I-53, MUST for money, access and provisioning events)

- For critical object types, the processor fetches the current object from the vendor API before acting ("fetch before process"). The webhook only says *something changed*.
- [INT-002.27] Webhooks arrive out of order and duplicated. Processing decides by the fetched object's state or version, never by arrival order.
- If the vendor API is down during processing, the inbox row stays pending and is retried by the lifecycle; the webhook is not "lost".

### V.5 Bursts and recovery (I-54, MUST)

- After our outage, vendors retry everything at once. The inbox absorbs the burst; processing concurrency is bounded and independent of ingress rate.
- Inbox depth and age are monitored like outbox lag (Structure Contract VII.3).
- Polling fallback and reconciliation (Part IV.6) catch events the vendor gave up delivering.

### V.6 Partners calling our APIs (I-55, MUST)

- [INT-002.28] Partner-facing APIs are a separate product surface with their own versioned contract, independent of internal APIs, so internal refactors never leak to partners.
- Each partner has its own credentials (OAuth client credentials or mTLS certificate), its own scopes, its own quotas, and its own usage metrics.
- Partner requests pass the full middleware chain (Structure Contract VI.1) with partner identity as the principal; partner actions are audited.
- [INT-002.29] Partner-visible errors are stable Problem Details types; internal error detail never reaches partners.

### V.7 Callbacks to partner-supplied URLs (I-56, MUST)

When partners register URLs that we call (their webhooks, callback URLs):

- Validate the URL at registration and at call time: HTTPS only, domain allow-list per partner where possible, and block private, loopback, link-local and metadata address ranges after DNS resolution (SSRF protection). Pin the resolved address for the call.
- Sign our outbound callbacks so partners can verify them, with timestamps and event IDs, following the same rules we demand of vendors.
- Deliver through our outbox with retries, backoff and a per-partner DLQ; disable a partner endpoint after a declared failure threshold and notify the partner.

