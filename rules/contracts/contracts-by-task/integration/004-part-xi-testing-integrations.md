## Part XI: Testing Integrations

Integrations are tested in five layers, from port conformance to production probes, all against real infrastructure. No fake, in-memory, stub or mock adapter is allowed.

### XI.1 The five layers (I-110, MUST)

| Layer | What it proves | Runs against | Runs when |
| --- | --- | --- | --- |
| 1. Port conformance | Every adapter of a port behaves the same: outputs, error kinds, idempotency | Real adapter against the real database, broker or vendor sandbox | Every build / nightly |
| 2. Contract | Our expectations of a provider and a provider's obligations to us | Consumer contracts replayed against provider builds (Part III.3); schema diffs | Every contract or provider change |
| 3. Failure injection | The behaviours in Part IX.2 | Real adapter on its real connection through a fault proxy that only disturbs real traffic (latency, cuts, resets, truncation); it never writes a response | Every build for marked cases |
| 4. Sandbox integration | Real network, real auth, real vendor semantics | Vendor sandbox or ephemeral internal environment | Nightly and before releases touching the integration |
| 5. Production probes | The integration works now | Synthetic transactions in production with test tenants | Continuously |

### XI.2 Real adapters only (I-111, MUST)

- Each third-party and cross-package port is tested only through its real adapter, against the vendor sandbox or the real package.
- The unpleasant parts are tested too: idempotency-key replays, throttling, eventual consistency delays, unknown enum values, pagination. Faults a sandbox cannot produce are injected on the real connection (cut, delay).
- [INT-004.01] Fakes, mocks, stubs, in-memory or emulated adapters, canned responses and replayed recordings are forbidden in every tier. A case the real system or its sandbox cannot produce is a question for the owner; its test fails until it is answered.

### XI.3 Live vendor responses (I-112, MUST)

- ACL mapping is tested on responses the vendor sandbox returns during that test run, through the real adapter. No vendor response is recorded and replayed.
- A pure mapping function may also be tested with input values written in the test (unknown values, malformed bodies); no adapter, client or server is replaced to do it.
- A vendor API version change re-runs these tests before merge.

### XI.4 Infrastructure tests (I-113, MUST)

- Manifests and IaC are validated with schema checks, policy checks and a server-side dry-run or plan in CI.
- Controllers are tested against a real API server in an ephemeral environment (for example envtest or a kind cluster), including restart-mid-reconcile and conflicting-writer cases.
- Destructive paths (delete, prune, finalizer cleanup) have explicit tests that prove stateful resources are protected.

### XI.5 Game days (I-114, MUST)

Critical integrations run a scheduled exercise at the interval gameday.interval: the dependency is made unavailable in a staging or controlled production scope, and the team verifies the declared degradation mode, alerts, runbook and recovery ramp.

## Part XII: Observability, SLOs and Ownership

Each integration has its own dashboard, SLO, alerts and runbook, so the on-call can answer "is it us or them?" within minutes.

### XII.1 Standard signals per integration (I-120, MUST)

| Signal | Metric (labels: `integration`, `operation`, `outcome`) |
| --- | --- |
| Traffic | `integration_requests_total` |
| Errors by kind | \`integration\_errors\_total{kind=unavailable |
| Latency | `integration_duration_seconds` histogram |
| Circuit state | `integration_circuit_state` (closed, half-open, open) |
| Quota and cost | `integration_quota_used_ratio`, `integration_cost_total` |
| Async health | Outbox lag, inbox depth and age, DLQ depth, reconciliation discrepancies |
| Contract usage | Calls per contract version and per consumer identity (for deprecation) |
| Drift (infra) | Out-of-sync resources, failed reconciles, stuck finalizers |

Label names are identical across all integrations so one dashboard template serves them all.

### XII.2 SLOs (I-121, MUST)

- Each integration on a user path has an SLO on success rate and latency, measured at our adapter, not taken from the vendor's status page.
- [INT-004.02] Vendor SLAs are recorded beside our SLO. If our SLO is stricter than the vendor's SLA, the degradation mode must cover the gap.
- Alerts are on SLO burn rate (fast and slow windows), not on single errors.

### XII.3 "Us or them" in one view (I-122, MUST)

The integration dashboard shows, side by side: our request rate, the dependency's error rate by kind, latency at our adapter, circuit state, the vendor's public status, and recent changes on both sides (our deploys, flag flips, vendor API version). Most of the time to diagnose an integration incident goes into finding this information.

### XII.4 Runbooks (I-123, MUST)

Each integration's runbook, linked from its alerts, covers:

- How to confirm the problem is on the other side (dashboard, vendor status, a manual probe).
- How to switch degradation mode and use the kill switch.
- How to drain queued work safely after recovery.
- How to rotate or revoke its credentials.
- How to reach the vendor (support tier, account ID, escalation contact) or the owning internal team.
- How to replay DLQ and inbox items.

### XII.5 Ownership and review (I-124, MUST)

- The registry lists the owning team, the on-call rotation and the vendor relationship owner (commercial contact) for each integration.
- Integrations are reviewed at the interval review.integration\_interval: still needed, permissions still minimal, SLO met, vendor deprecations tracked, exit plan still valid. Unneeded integrations are retired (Appendix checklist).

## Part XIII: Integration Registry and Folder Placement

Every integration is one entry in the package's `integrations.yml`; CI generates egress rules, secret bindings, dashboards and alert routes from it, and fails when code and registry disagree.

### XIII.1 Registry schema (I-130, MUST)

```yaml
# integrations.yml (package root)
# Template only: every <...> is declared by the owner; every parameter value carries a source (Part 0.6).
integrations:
  - id: "{owner}-{vendor}-{capability}"
    class: <cross-feature | cross-package | outbound-third-party | inbound | control-plane | data | runtime-infra>
    status: <proposed | active | deprecated | retired>
    owner_feature: "{owner}"
    owner_team: <CODEOWNERS handle>
    oncall: <rotation name>

    vendor:                                   # classes 3 and 4 only
      name: "{vendor}"
      account_ref: <secret-manager reference, never the value>
      api_version: <pinned>                   # source: vendor_doc
      sdk_version: <pinned version + checksum> # I-183
      sla: <as contracted>                    # source: regulation | contract
      status_page: <URL>
      dpa_ref: <legal reference>
      maintenance_windows: <as published by the vendor>   # I-187
      sunset_dates: []

    direction: <outbound | inbound>
    channel: <ask | tell | share | reconcile>
    port: "{owner}.{capability}.port"
    adapters: ["{vendor}"]
    trust_zone: <Z0 | Z1 | Z2 | Z3>
    data_classes_sent: [<public | internal | personal | secret>]
    data_region: <declared>
    identity: <workload identity or scoped credential, listing exact scopes>
    secrets: [<secret-manager paths>]
    egress_hosts: [<exact hosts>]
    has_external_state: <true | false>        # true → post-restore and post-failover reconciliation (I-174, I-175)

    parameters:                               # Part 0.6: { value, source } for every key used
      timeout.connect:      { value: <declared>, source: <vendor_doc | measured | decision> }
      timeout.request:      { value: <declared>, source: <...> }
      retry.max_attempts:   { value: <declared>, source: <...> }
      retry.budget_ratio:   { value: <declared>, source: <...> }
      limits.rps:           { value: <declared>, source: vendor_doc }
      limits.tenant_share:  { value: <declared>, source: decision }
      slo.success:          { value: <declared>, source: decision }
      slo.latency:          { value: <declared>, source: measured }
      rpo:                  { value: <declared>, source: decision }
      rto:                  { value: <declared>, source: decision }

    idempotency: <key template built only from opaque identifiers, including tenant (I-158)>
    degradation: <fail-closed | fail-open | serve-stale | queue | disable>
    user_effect: <what the user sees in degraded mode>
    kill_switch: <flag key, readable from local fallback (I-172)>
    async_completion: { webhook: <integration id>, polling: <declared>, reconciliation: <declared> }
    budget_on_path: { route: <route>, budget: <parameter key> }
    runbook: <path>
    exit_plan: <path>
    review_due: <date>
```

Additional fields by class:

- **inbound:** `endpoint`, `signature_scheme`, `secret_versions`, `timestamp_tolerance`, `inbox_table`, `fetch_before_process`.
- **control-plane:** `targets` (clusters, projects), `managed_kinds`, `field_owner` / `field_manager`, `gitops_excluded`, `deletion_protection`, `rollout_waves`.
- **cross-package:** `contract`, `contract_version`, `consumer_contract_ref`, `min_supported_versions`.
- **data:** `data_contract`, `freshness_slo`, `lineage_sink`, `retention`.

### XIII.2 Where things live (Structure Contract 4.0 roles)

| Artifact | Location |
| --- | --- |
| Port for the capability we need | `features/{owner}/infrastructure/ports/{owner}.{capability}.port` |
| Vendor adapter | `features/{owner}/infrastructure/adapters/{owner}.{vendor}.{capability}.adapter` |
| Vendor adapter (passes conformance) | `features/{owner}/infrastructure/adapters/{owner}.{vendor}.{capability}.adapter` (Invariant A) |
| Vendor SDK client construction, HTTP client, shared limiter | `src/infra/clients/{vendor}/` |
| Generated internal clients | `src/infra/clients/{package}/generated/` |
| Webhook route and handler | `features/{owner}/api/webhooks/v1/{owner}.{vendor}.webhook.handler` (Invariant C) |
| Inbox processor, polling fallback, reconciliation job | `features/{owner}/infrastructure/lifecycle/` (role 16) running workflows in `domain/workflows/` |
| Inbox, outbox, operation tables | `features/{owner}/database/migrations/` |
| Kernel capability wrapping a vendor for many features | `src/shared/kernel/capabilities/{name}/` + provider = owning feature |
| Integration events published to other packages | `contracts/asyncapi/{owner}/v{n}/` |
| Egress policy, secret bindings, network rules | Generated into `deploy/` from `integrations.yml` |
| Runbook and exit plan | `docs/runbooks/`, `docs/exit/` (outside `src/`) |

### XIII.2a Package tree with integrations placed

The tree places every integration artifact in a Structure Contract 4.0 role. All names are placeholders from the Header conventions; nothing in it is an example of a real vendor or feature.

```text
<package>/
├── integrations.yml ............................... registry (Part XIII)
├── contracts/
│   ├── openapi/{owner}/v{n}/openapi.yaml .......... our published API, if declared
│   ├── asyncapi/{owner}/v{n}/{event}.json ......... integration events for other packages
│   └── data/{owner}/v{n}/{dataset}.contract.yaml .. data contracts (Part VII)
├── deploy/
│   ├── egress/ .................................... ◄ GEN egress allow-list (I-84)
│   ├── secrets/ ................................... ◄ GEN secret bindings (I-83)
│   └── alerts/ .................................... ◄ GEN dashboards + SLO alerts (Part XII)
├── docs/
│   ├── runbooks/{integration-id}.md ............... I-123
│   └── exit/{integration-id}.md ................... I-48
└── src/
    ├── infra/
    │   ├── clients/
    │   │   ├── {vendor}/
    │   │   │   ├── client.[ext] ................... transport only; no cross-host redirects (I-146)
    │   │   │   └── limiter.[ext] .................. account limit + tenant fair share (I-157)
    │   │   └── {pkg}/generated/ ................... ◄ GEN client for another package (I-30)
    │   ├── messaging/outbox-relay.[ext]
    │   └── middleware/
    ├── shared/kernel/capabilities/{capability}/ ... only when several features need it (Part II)
    │   ├── {capability}.capability.[ext]
    │   └── conformance/ ........................... suite every implementation passes (I-21)
    ├── app/bridges/{consumer}__{provider}.bridge.[ext]   translation only (Structure Contract IV.3)
    └── features/
        ├── {owner}/ ............................... OWNS the integration (Part 0.3)
        │   ├── context.yml
        │   ├── index.[ext] ........................ (R13)
        │   ├── {owner}.module.[ext] ............... (R15)
        │   ├── api/
        │   │   ├── rest/v{n}/{owner}.rest.handler.[ext] ................. (R02)
        │   │   └── webhooks/v{n}/{owner}.{vendor}.webhook.handler.[ext] . (R02) Part V
        │   ├── contracts/
        │   │   ├── {owner}.types.[ext] ............ (R04)
        │   │   └── {owner}.schema.[ext] ........... (R03) ACL in and out
        │   ├── service/{owner}.service.[ext] ...... (R06)
        │   ├── domain/
        │   │   ├── machines/{owner}.{entity}.machine.[ext] ... (R08) incl. reversal transitions
        │   │   └── workflows/
        │   │       ├── {owner}.{process}.workflow.[ext] ...... (R09) in-feature workflow; cross-feature sagas are Processes (H-21)
        │   │       └── {owner}.reconcile.workflow.[ext] ...... (R09) vendor reconciliation (I-45)
        │   ├── infrastructure/
        │   │   ├── ports/{owner}.{capability}.port.[ext] ..... (R10) named for OUR need (I-40)
        │   │   ├── adapters/
        │   │   │   └── {owner}.{vendor}.{capability}.adapter.[ext] .. (R11) ACL + idempotency
        │   │   ├── queries/{owner}.sql.queries.[ext] ............... (R12)
        │   │   └── lifecycle/
        │   │       ├── {owner}.webhook-inbox.lifecycle.[ext] ........ (R16) worker path
        │   │       ├── {owner}.vendor-polling.lifecycle.[ext] ....... (R16) polling fallback
        │   │       └── {owner}.reconciliation.lifecycle.[ext] ....... (R16)
        │   ├── database/migrations/ ........................ (R17)
        │   │   ├── <yyyymmddhhmmss>_operation_ledger.up.sql ........... operation records + idempotency keys (H-80)
        │   │   ├── <yyyymmddhhmmss>_step_results.up.sql ............... step results, when the feature provides steps (H-53)
        │   │   ├── <yyyymmddhhmmss>_external_id_map.up.sql ............ unique (integration, external_id) (I-143)
        │   │   ├── <yyyymmddhhmmss>_webhook_inbox.up.sql .............. unique (tenant, vendor, vendor_event_id)
        │   │   ├── <yyyymmddhhmmss>_outbox.up.sql
        │   │   └── each with its .down.sql, or an irreversible marker (Structure V.7)
        │   └── tests/
        │       ├── {owner}.port-conformance.test.[ext]
        │       ├── {owner}.failure-injection.test.[ext] .... Part IX.2 starred cases
        │       ├── {owner}.webhook.test.[ext] .............. bad signature, stale, duplicate, store failure
        │       ├── {owner}.tenant-isolation.test.[ext] ..... I-156
        │       └── {owner}.architecture.test.[ext]
        └── {consumer}/ ............................ CONSUMES another package
            └── infrastructure/
                ├── ports/{consumer}.{capability}.port.[ext]
                ├── adapters/{consumer}.{pkg}.{capability}.adapter.[ext]
                └── lifecycle/{consumer}.{projection}.lifecycle.[ext] ..... SHARE projection
```

### XIII.2b What never appears in the tree

```text
FORBIDDEN ─ CI fails on any match                          RULE    REASON
│
├── src/features/{f}/**  importing a {vendor} SDK           I-40    SDK types leak past the adapter
│     (outside infrastructure/adapters/{f}.{vendor}.*)
├── src/features/{other}/**/*.{vendor}.*.adapter.*          I-02    second client to a vendor another feature owns
├── src/shared/**  with network, retry or SDK imports        I-14    IO and retries outside adapters
├── src/**  retry libraries outside adapters and clients     I-14    retry amplification
├── deploy/egress/**  not generated from integrations.yml   0.5     unregistered egress
├── deploy/secrets/**  not generated from integrations.yml  0.5     unregistered secret
├── scripts/**  writing to production data stores           I-73    ad-hoc backfill
├── any file containing a secret value                      I-83    secrets live only in the secret manager
└── any boundary code without an integrations.yml entry     0.5     unregistered integration
```

### XIII.3 Registry rules (I-131, MUST)

- An outbound host not listed in any `egress_hosts` is blocked by egress policy.
- A secret not referenced by any registry entry fails the secrets audit; a referenced secret without a rotation interval fails CI.
- An adapter whose vendor or port is not registered fails the `check` command.
- `status: retired` entries stay in the file for registry.retired\_retention as history.

