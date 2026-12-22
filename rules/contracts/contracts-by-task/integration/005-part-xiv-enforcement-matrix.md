## Part XIV: Enforcement Matrix

[INT-005.01] Each MUST rule here maps to a check; rules marked REVIEW are enforced by the PR template and integration review because no reliable automatic check exists.

| Rule | Check | How | Runs |
| --- | --- | --- | --- |
| I-00, I-11, I-130, I-131 | Registry completeness and code ↔ registry consistency | `check` command: every adapter, webhook route, lifecycle and generated client maps to a registry entry with all required fields | Pre-commit, CI [INT-005.02] |
| I-03, I-40 | Vendor SDK imports only inside that integration's adapter and `src/infra/clients/{vendor}` | Import-boundary rules (Structure Contract XII.1 tooling) | CI |
| I-04, I-34 | No outbound call without timeout | Forbidden-construct lint (clients built without timeout config) + adapter decorator test | CI [INT-005.03] |
| I-05, I-43 | Effectful vendor calls pass an idempotency key derived from operation ID | Adapter conformance case: replay with same key yields one effect | CI and nightly (sandbox) |
| I-06, I-90 | Degradation mode declared and tested | Registry field required + failure-injection test asserting the declared mode | CI [INT-005.04] |
| I-07, I-42 | Inbound and vendor payloads validated; unknown enums mapped | Mapping-function tests with unknown values and malformed bodies as input | CI |
| I-08, I-32, I-101 | Contract compatibility | Schema diff tools + consumer contract verification + deploy gate | CI, deploy |
| I-09, I-80–I-84 | Identity, secrets, egress | Secret scanning on commits and images; IAM policy lint (no wildcards); egress policy generated from registry | CI, admission |
| I-10 | Trace propagation across boundaries | Integration test asserts trace ID continuity through adapter and webhook paths | CI |
| I-13, I-44 | Client-side limits configured | Registry `limits` required; adapter wiring test asserts limiter present | CI [INT-005.05] |
| I-14 | No retries outside adapters | Forbidden retry-library imports outside `infrastructure/adapters/` and `src/infra/clients/` | CI |
| I-15 | Kill switch exists and works | Test toggles the flag and asserts the integration is bypassed per degradation mode | CI |
| I-50–I-54 | Webhook verification, durable ack, dedupe | Tests: bad signature → 401; stale timestamp → rejected; duplicate → single processing; storage failure → 5xx | CI |
| I-56 | SSRF protection on data-derived URLs | Tests with private, loopback and metadata addresses | CI |
| I-60–I-66 | Declarative infra, single writer, protection | Policy checks on manifests and IaC (deletion protection, ownership labels, no default contexts); field-manager conflict test in envtest | CI |
| I-65 | Drift | Scheduled drift jobs with alerts | Production |
| I-100, I-102, I-103 | Expand/contract, readers first, rollback safety | REVIEW: PR template fields "phase", "rollback-safe", "readers deployed" | PR |
| I-104 | Flags have owners and expiry | Flag registry lint | CI |
| I-110, I-111 | No fake adapters | Conformance suite runs against every real adapter; CI fails on any fake, in-memory, stub or mock adapter | CI |
| I-120–I-123 | Signals, SLO, alerts, runbook | Dashboard and alert rules generated from registry; runbook link must resolve | CI [INT-005.06] |

New integrations enter with zero violations; the Structure Contract ratchet (`violations.todo.yml`) applies only to integrations that existed before this contract was adopted.

### XIV.2 Enforcement for Parts 0.6, XVI and XVII

| Rule | Check | How | Runs |
| --- | --- | --- | --- |
| I-19a | Every referenced parameter declared with a source | `check` resolves each parameter key used by a registry entry against `integration-policy.yml` and `integrations.yml`; missing value or missing `source` fails | Pre-commit, CI |
| I-140 | No floating-point money | Forbidden-type lint on contract schemas and domain types for amount fields; mapping tests per declared currency | CI |
| I-141, I-159 | UTC timestamps with offset; zoned schedules | Contract lint for date-time formats; schedule lint rejects cron without a zone | CI |
| I-142 | Large integers as strings | Contract lint on 64-bit integer fields in JSON contracts | CI |
| I-143 | External ID uniqueness | Migration check: mapping tables carry the required partial unique constraints | CI |
| I-145 | 200-with-error bodies mapped | Mapping-function tests per adapter with error-shaped success bodies as input | CI |
| I-146, I-147 | Redirect, size and decompression limits | Adapter tests with cross-host redirect, oversized body and archive bomb fixtures | CI |
| I-148 | Certificate expiry | Inventory of exposed and called endpoints from the registry; expiry alerts at declared lead times | Production |
| I-149 | Connection lifetime below rotation overlap | `check` compares declared connection max lifetime with `secret.rotation_overlap` | CI |
| I-150 to I-153 | Fencing, saga deadlines, compensation, poison parking | Workflow tests: stale epoch rejected; saga past deadline escalates; failing compensation creates a manual item; poison key parked while other keys proceed | CI |
| I-154, I-155 | Old versions consumable; registry outage tolerated | Consumer tests with every schema version present in DLQ and retention; tests with the schema registry unavailable | CI |
| I-156 to I-158 | Tenant isolation | Cross-tenant tests: credentials, quota shares, keys | CI |
| I-161 | Clock drift | Drift metric with alert below the smallest declared tolerance | Production |
| I-162 to I-166 | Kubernetes upgrade and control-plane safety | Removed-API scan against the target version; webhook selector and replica policy checks; CRD round-trip tests; relist-on-410 test; object size policy | CI, pre-upgrade |
| I-167 | Tagged cloud resources, orphan sweep | Policy check on IaC and controller-created resources for required tags; scheduled sweeper report | CI, production |
| I-168, I-176 | Fixed egress IPs and DR registration | Registry check that each region in use, including DR, lists egress IPs, endpoints and webhook URLs | CI |
| I-170, I-171 | Probes and startup | Probe-definition lint: no dependency checks in liveness; startup test with each optional dependency down; startup graph cycle check | CI |
| I-172, I-173 | Control-dependency outage behaviour | Tests with flag service, secret manager, KMS, DNS and schema registry unavailable; kill switch readable from local fallback | CI |
| I-174, I-175 | Post-restore and post-failover reconciliation | Restore drill in an isolated environment; reconciliation report as evidence | Game day |
| I-177 to I-179 | Tenant lifecycle | Saga tests for onboarding, offboarding with proof per integration, suspension | CI |
| I-180 to I-182 | Broker limits and ACLs | Event-size check against `broker.max_message_bytes`; partition-change PRs blocked unless marked as migration; ACL policy generated from registry | CI |
| I-183, I-184 | Supply chain | Lock-file checksum verification, vulnerability and licence scanning, provenance verification where available, floating-version lint | CI |
| I-185 | Telemetry export | Scrubbing tests on exported spans and logs; export-failure test proves requests are unaffected | CI |
| I-186, I-187 | Capacity and maintenance | Load test report linked from the registry; maintenance windows present for each vendor | Release |
| I-188 | Evidence | Release pipeline attaches CI, test and review evidence; release blocked when evidence is missing | Release |
| I-189 | Ownership | `CODEOWNERS` and registry owner agree; alert when an owner team no longer exists | CI, scheduled |

## Part XV: Edge-Case Register and Reference Practice

These are the boundary situations that most often cause incidents; each has a decided resolution so nobody improvises during one.

### XV.1 Outbound and vendor

| Situation | Resolution | Rules |
| --- | --- | --- |
| Vendor call timed out; did the charge happen? | Outcome unknown → `pending_confirmation` → lookup by our reference or idempotent retry with the **same** key | I-43 |
| Retry window longer than the vendor keeps idempotency keys (Stripe prunes keys after at least 24 hours, then treats a reused key as a new request) | Retries beyond the vendor's key lifetime first look the object up by our reference; never blind-retry after the window | I-43 [INT-005.07] |
| Retried request sends different parameters with the same key | Bug: keys are bound to one operation's parameters; Stripe errors on mismatched parameters. Generate the key from the operation, store parameters with it | I-43 |
| Idempotency key contains an email or user ID | Forbidden: keys are logged by vendors; use opaque operation IDs | I-43, I-46 [INT-005.08] |
| Vendor adds a new status value overnight | Mapped to `unknown`, counted, alerted, queued for reconciliation; never crashes the adapter | I-42 [INT-005.09] |
| Vendor returns 400 or 402 whose documented error type is a business decline (card declined, insufficient funds) | Mapped to `rejected` with a stable reason (compensate, 422), by the vendor's documented error type, listed in the adapter's mapping table. A 4xx whose error type is not in the table is `invalid` and alerts; it is never guessed as `rejected`, which would end a process as a valid business refusal. Test: mapping-function test per error type, and a sandbox test for each type the sandbox can produce, Testing Contract tier 2 | Harmonization H-31, H-32; I-112 [INT-005.10] |
| Vendor adds a response field whose name matches one of ours (`id`, `status`, `tenant_id`, `version`) | The ACL maps vendor fields by an explicit list from the vendor schema; fields not on the list are dropped, never spread or merged into our objects. Tenant, identifiers and versions come from our own records only. Inbound vendor data is the one place unknown fields are ignored; our own API ingress still rejects them (Data DC-100). Test: mapping-function test with an added colliding field as input, tier 2 | I-42, I-156; Data DC-100 [INT-005.11] |
| Vendor silently changes behaviour within the same API version | Detected by nightly sandbox conformance and production probes; raise with vendor; pin or adapt in the ACL | I-110 |
| Two replicas each think they have the full vendor rate limit | Shared limiter or partitioned quota | I-44 |
| Vendor sunsets an API version we use | Registry alert at vendor.sunset\_alert\_lead\_time; upgrade PR per Part X.7 | I-41 |
| Credentials rotated by vendor or leaked | Two-version rotation; on leak: revoke, rotate, audit usage | I-83 |

### XV.2 Inbound

| Situation | Resolution | Rules |
| --- | --- | --- |
| Webhook arrives before our own record exists (race with the API response) | Inbox processing retries with backoff until the record exists or a deadline passes, then reconciles | I-53 |
| Webhook endpoint disabled by vendor after our outage | Alert on webhook silence; polling fallback continues; re-enable and replay from vendor's event list | I-45, I-54 |
| Signature fails only for some requests | Usually body normalization or a proxy re-encoding the body; verify on raw bytes before any middleware touches the body | I-51 |
| Partner sends 10× normal traffic | Per-partner quota returns 429 with `Retry-After`; other partners unaffected | I-55, I-92 |

### XV.3 Internal and cross-package

| Situation | Resolution | Rules |
| --- | --- | --- |
| Provider deployed a breaking change; consumers already failing | Roll back provider (it must be rollback-safe), then reship via expand/contract | I-31, I-103 [INT-005.12] |
| Consumer needs a field the provider does not expose | Provider adds it (expand); consumer never reads the provider's database or internal topics | I-35, I-70 [INT-005.13] |
| Exhaustive switch breaks on a new enum value | Consumers default unknown values; provider announces enum additions | I-31 |
| Mixed versions during rolling deploy write two formats | Readers-before-writers ordering | I-102 |

### XV.4 Infrastructure

| Situation | Resolution | Rules |
| --- | --- | --- |
| GitOps keeps reverting a field a controller sets | Declare the controller as field owner; exclude the field from GitOps diffing | I-61 |
| Server-side apply returns 409 conflict | A second owner exists: fix ownership in the registry; only the registered sole-owner controller force-applies | I-61 |
| Cloud resource created but `get` returns not found | Eventual consistency: retry read with backoff within a deadline; never recreate | I-64 [INT-005.14] |
| Namespace stuck terminating on a finalizer | Runbook: identify the controller, fix it, and only then remove the finalizer manually with an audit record | I-62 |
| Prune would delete a database | Stateful resources are excluded from pruning and deletion-protected | I-63 |
| Code runs against the wrong cluster | Explicit target on every call; no default contexts; per-target credentials | I-66 |

### XV.5 Data correctness

| Situation | Resolution | Rules |
| --- | --- | --- |
| Vendor returns amounts as decimals, we store minor units | Adapter converts with the currency's exponent and rejects amounts with more precision than the currency allows | I-140 |
| A 64-bit ID arrives in JSON and the frontend shows a different number | IDs above 2^53 are strings in every contract | I-142 |
| Same customer created twice at the vendor after a retry race | Unique `(integration, external_id)` constraint on active mappings plus vendor idempotency key; second insert fails and resolves to the existing mapping | I-143, I-43 |
| Vendor returns HTTP 200 with `errors` in the body | Mapped as an error by kind; never treated as success | I-145 [INT-005.15] |
| Batch call: 80 items succeed, 20 fail | Per-item results recorded; failed items resubmitted with their own idempotency keys; batch never retried whole | I-05, IX.2 [INT-005.16] |
| Vendor reverses a completed operation days later (refund, chargeback, revoked certificate, deleted resource) | State machines include reversal transitions from terminal-looking states; reconciliation detects reversals that arrive without webhooks | I-45 |
| Pagination over a list that changes while we page (items skipped or repeated) | Use vendor cursors that snapshot or sort by immutable keys; deduplicate by external ID; full reconciliation runs as a separate job | I-143 |
| Usernames differ only by Unicode form or case and map to two identities | Normalize and case-fold per declared rules before lookup; unique index on the normalized form | I-144 |

### XV.6 Time, ordering and clocks

| Situation | Resolution | Rules |
| --- | --- | --- |
| Our clock drifts and valid webhooks fail the timestamp window | NTP drift alerting below the smallest tolerance; tolerance declared in the registry | I-161 |
| Daily vendor sync scheduled at 02:30 local time on a DST change day | Schedules in UTC or with a declared zone and DST rule | I-159 |
| Many tenants sync at the same scheduled minute and hit the vendor's rate limit | Jitter across the window; per-tenant fair-share quota | I-160, I-157 |
| `Retry-After` asks us to wait longer than the operation's deadline | Honour it; operation moves to `queued` with the resume time; user-facing state says delayed, not failed | IV.5 |
| Timestamps from two systems used to order events | Order by aggregate version or vendor sequence; timestamps are informational only | D-05 (Structure Contract) |

### XV.7 Coordination and sagas

| Situation | Resolution | Rules |
| --- | --- | --- |
| Old leader pauses (GC, network) and wakes up after a new leader took over, then sends a provisioning call | Fencing token on every effect; stale epoch rejected by the operation record | I-150 |
| Saga step succeeded at vendor but our process crashed before recording it | Step is resumed from the operation record; vendor lookup by our reference finds the result; idempotency key prevents a duplicate | I-43, I-151 |
| Compensation fails (vendor refuses to cancel) | Manual-resolution item with full context; S1 incident for money, access and provisioning flows | I-152 |
| Poison event for one tenant's aggregate blocks an ordered partition | Park that key; continue others; alert owner | I-153 |
| DLQ holds v1 events after consumers moved to v2 | Consumers keep v1 support until DLQ and retention contain no v1 | I-154 |
| Schema registry down | Cached schemas keep known versions flowing; new schema registration waits | I-155 |

### XV.8 Tenancy and isolation

| Situation | Resolution | Rules |
| --- | --- | --- |
| Bug passes tenant B's vendor account into tenant A's request | Credentials resolved by tenant ID server-side only; cross-tenant test in CI | I-156 |
| One tenant's bulk import consumes the whole vendor quota | Per-tenant fair-share limiter | I-157 |
| Two tenants generate the same idempotency key | Tenant ID is part of every key | I-158 |
| A tenant moves region for data residency | Treated as a migration saga: new vendor account or region, data copied, old copies deleted with proof, registry updated | I-12, VII.6 |

### XV.9 Security edges

| Situation | Resolution | Rules |
| --- | --- | --- |
| Vendor endpoint redirects to another host and our client forwards the API key | Cross-host redirects not followed; credentials dropped on any redirect | I-146 |
| Vendor sends a 2 GB response or a zip bomb | Size caps, streaming parse, decompression limits, scanning before use | I-147 |
| Partner's TLS certificate expires; our callbacks fail | Expiry monitoring includes partner endpoints; partner notified at certificate.expiry\_alert\_lead\_times | I-148 |
| Database password rotated; long-lived pool connections keep using the old one until revoked, then fail all at once | Connection max lifetime below rotation overlap | I-149 |
| LLM output contains instructions to call a tool or change a permission | Treated as Z3 content; no action without allow-list validation | XVI.7 |
| Test environment accidentally configured with production vendor keys | Non-production egress blocks production vendor endpoints; secrets scoped per environment | I-47, I-84 |

### XV.10 Platform, control plane and business continuity

| Situation | Resolution | Rules |
| --- | --- | --- |
| Cluster upgrade removes an API version still used by generated manifests | Pre-upgrade scan blocks the upgrade | I-162 |
| Admission webhook is down and blocks creation of its own pods | Namespace selector excludes its own namespace; 2+ replicas; disruption budget | I-163 |
| CRD version removed while objects are still stored in it | Storage-version migration before removal; round-trip tests | I-164 |
| Controller misses events after a long watch disconnect | Relist on 410 Gone; level-triggered reconcile | I-165, I-60 |
| Provisioning saga creates cloud resources, then fails before recording them | Resources tagged with operation ID; orphan sweeper finds and reports them; compensation deletes after tag match | I-167 |
| DR failover changes our egress IPs and partners' allow-lists reject us | Fixed egress IPs per region, pre-registered with partners | I-168 |
| Vendor is acquired, changes terms, or shuts down | Exit plan executed; second adapter fills the same port | I-48 |
| Monthly vendor budget exhausted mid-month | Alerts at budget.alert\_thresholds; declared degradation mode at 100%, never silent overspend or silent failure | I-44, I-06 [INT-005.17] |
| Legal hold placed on data that a deletion workflow is about to erase | Deletion checks the hold registry first | XVI.7 |

### XV.11 Reference practice

| Source | Practice | Rules it informs |
| --- | --- | --- |
| [Stripe API: idempotent requests](https://docs.stripe.com/api/idempotent_requests) | Stripe stores the status and body of the first request per key, returns that same result to retries (including 500 errors), compares parameters with the original, advises against sensitive data in keys, and may prune keys after 24 hours | I-43, XV.1 |
| [Kubernetes: Server-Side Apply](https://kubernetes.io/docs/reference/using-api/server-side-apply/) | The API server tracks a field manager per field; an apply that changes a field managed by someone else is rejected unless forced; controllers are advised to force-apply their own fields | I-61 |
| [RFC 9745: Deprecation header](https://www.rfc-editor.org/rfc/rfc9745.html) and [RFC 8594: Sunset header](https://datatracker.ietf.org/doc/draft-wilde-sunset-header/) | A standard response header announces deprecation with a date and a link to documentation; the Sunset header announces when the resource may stop responding and must not be earlier than the deprecation date | I-33, I-105 [INT-005.18] |
| Structure Contract 4.0, Part XIII.5 | Kubernetes `import-boss`, Grafana Wire, Backstage plugin isolation, Shopify Packwerk lessons | Part II, I-30 |

