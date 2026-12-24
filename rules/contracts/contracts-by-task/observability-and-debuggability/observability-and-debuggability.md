# Observability and Debuggability Specification

Every user request, queued message, and background job produces a complete, navigable execution tree. Every structural step is tagged with the exact function, repository-relative file path, source line, and released software build that ran it, and every failure records its full call stack once at the exact origin where it started.

**Priority order:** safety and privacy first, debuggability second, performance third. Full detail is enabled by default and reduced later only through runtime configuration, never by deleting instrumentation from application code.

---

## 1. Definitions

- **Trace:** The end-to-end timeline connecting every step of a single request, message flow, or background operation under one shared tracking identifier.
- **Span:** One named step inside a trace representing an execution layer, external call, retry attempt, or business decision, linked to its parent step.
- **Span Tree:** The complete parent-child hierarchy of spans showing what ran, in what order, and how long each step took.
- **Source Location:** The exact function name, repository-relative file path, starting line number, and immutable software build revision attached to a span so an investigator navigates directly from a trace to the exact source line.
- **Debug Depth Level:** A runtime configuration setting controlling how much detail is recorded—**disabled** (local benchmarking only), **boundaries** (ingress, service entrypoint, and outbound calls), **layers** (all architectural layers and decision events), or **full** (default, adding cache lookups, individual database queries, sanitized value snapshots, and linked CPU profiles).
- **Origin Span:** The deepest span in a trace where an error was first created in application code or first entered from an external library, driver, or remote service.
- **Ancestor Error Flagging:** Marking outer spans as failed and pointing back to the origin span identifier without repeating the exception message or stack trace.
- **Error Fingerprint:** A stable hash computed strictly from the error kind, origin function name, and origin line number (never variable error text) to group recurring failures across software releases.
- **Span Event:** A timestamped annotation on an active span capturing discrete outcomes such as input validation, business rule matches, state transitions, cache hits/misses, retry schedules, and error recovery.
- **Sanitized Value Snapshot:** A privacy-filtered summary of key inputs or responses attached at full detail—dropping secrets, hashing personal identifiers, stripping raw query parameters, and bounding payload size.
- **Data Classification:** The mandatory sensitivity label attached to every telemetry attribute: **public** (plain truncated value), **internal** (plain truncated value), **personal** (rotating keyed HMAC hash), or **secret** (excluded unconditionally).
- **Outbox & Async Continuity:** Saving the active trace header alongside business changes in the database outbox transaction and forwarding it in message headers so background relays and queue workers continue the same trace tree.
- **Head vs. Tail Sampling:** Applications export every span at the start (head); central collectors buffer each trace until completion (tail) and decide what to save—guaranteeing errors, rejections, slow paths, and authorized debug traces are never dropped.
- **Two-Layer Redaction:** Filtering sensitive data twice before storage: first inside the application library before serialization, and again inside the central collector as a verification safety net that alerts on upstream leaks.
- **Span Profile:** Continuous CPU stack sampling tagged with active step identifiers to expose where CPU time was spent inside slow steps.
- **Golden Span Tree:** The exact expected span hierarchy generated from a feature's declared layers and verified against real infrastructure in automated tests and production checks.
- **Time to Origin:** The elapsed time from an alert or user report to identifying the exact failing source line during a blind troubleshooting drill.
- **Safety Ceiling:** An upper bound on telemetry bandwidth or added request latency that automatically dials down non-essential detail on overloaded routes while keeping error capture and privacy filtering active.
- **Proven Status:** Formal readiness awarded only after a service passes automated golden-tree tests and a blind failure drill within the declared time-to-origin target.

---

## 2. Unified Data Model

All observability structures—depth policies, diagnostic signals, span naming rules, source attributes, error schemas, event catalogues, snapshot policies, log schema, collector tail-sampling policies, privacy filtering, safety ceilings, CI gates, edge-case resolutions, incident governance, and the shared library interface—follow one unified schema:

```yaml
observability_specification:
  enforcement:
    mode: "strict_mandatory_gates_block_merge_and_deploy"
    priority_order: [safety_and_privacy, debuggability, performance]
    tenant_identity_source: verified_authentication_principal_only
    diagnostic_echo_headers: [X-Trace-Id, X-Tenant-Id]

  debug_depth_levels:
    default: full
    precedence_highest_to_lowest:
      - authorized_single_request_debug_flag
      - tenant_override
      - route_or_consumer_override
      - service_override
      - global_default
    levels:
      disabled:
        spans_created: [ingress_only]
        extra_detail: []
        allowed_environments: [local_benchmark_only]
      boundaries:
        spans_created: [ingress, service_operation, all_outbound_io_calls]
        extra_detail: [code_location, origin_exceptions]
      layers:
        spans_created: [boundaries_spans, middleware, router, handler, schema, rules, machine, workflow_steps, ports, adapters, retry_attempts]
        extra_detail: [code_location, origin_exceptions, rule_decision_events, state_transition_events]
      full:
        spans_created: [layers_spans, lifecycle_runs, outbox_and_inbox_steps, cache_lookups, individual_queries]
        extra_detail: [code_location, origin_exceptions, decision_events, sanitized_value_snapshots, linked_cpu_profiles]

  diagnostic_signals:
    shared_join_keys: [trace_id, span_id]
    signals:
      span_tree: [execution_order, parent_child_hierarchy, step_duration]
      source_location:
        per_span_attributes: [code.function.name, code.file.path, code.line.number, app.feature, app.role]
        resource_attributes: [service.name, service.version, app.build.revision]
        forbidden_legacy_attributes: [code.function, code.filepath, code.lineno, code.namespace]
      error_origin:
        origin_attributes: [exception.type, exception.message, exception.stacktrace, code.function.name, code.file.path, code.line.number]
        span_fields: [status, error.type, app.error.origin_span_id, app.error.fingerprint]
      events_and_snapshots: [validation.result, rule.decision, state.transition, workflow.step, cache.lookup, retry.scheduled, breaker.state, idempotency.check, outbox.appended, error.recovered]
      cpu_profiles: [continuous_cpu_stacks_tagged_by_span_id]

  span_naming_templates:
    http_ingress: { template: "{METHOD} {route_template}", kind: SERVER }
    message_consumer: { template: "process {topic_or_queue}", kind: CONSUMER }
    middleware_step: { template: "middleware.{step_name}", kind: INTERNAL }
    feature_layer: { template: "{feature}.{role}.{operation}", kind: INTERNAL }
    database_call: { template: "db.{operation} {table}", kind: CLIENT }
    cache_call: { template: "cache.{operation} {key_family}", kind: CLIENT }
    broker_publish: { template: "publish {topic}", kind: PRODUCER }
    outbound_vendor_call: { template: "{METHOD} {vendor} {operation}", kind: CLIENT }
    lifecycle_iteration: { template: "{feature}.lifecycle.{name}.run", kind: INTERNAL }

  error_classification:
    validation: { log_level: WARN, origin_span_status: ERROR, http_outcome: client_validation_or_unprocessable_input }
    rejected: { log_level: WARN, origin_span_status: ERROR, http_outcome: business_rule_refusal }
    denied: { log_level: WARN, origin_span_status: ERROR, http_outcome: unauthenticated_or_forbidden }
    not_found: { log_level: WARN, origin_span_status: ERROR, http_outcome: resource_missing }
    conflict: { log_level: WARN, origin_span_status: ERROR, http_outcome: version_or_fencing_conflict }
    throttled: { log_level: WARN, origin_span_status: ERROR, http_outcome: rate_limit_exceeded }
    unavailable: { log_level: ERROR, origin_span_status: ERROR, http_outcome: dependency_unavailable_or_gateway_timeout }
    credential: { log_level: ERROR, origin_span_status: ERROR, http_outcome: upstream_credential_failure }
    unknown: { log_level: ERROR, origin_span_status: ERROR, http_outcome: accepted_pending_resolution }
    internal: { log_level: ERROR, origin_span_status: ERROR, http_outcome: internal_server_fault_or_panic }

  snapshot_and_redaction_policy:
    snapshot_points:
      handler: "typed validated input summary, never raw request body"
      rules: "specific input fields evaluated by the matched rule"
      machine: "entity state and version immediately before transition"
      port_call: "request shape and response summary: status, size, count, error kind"
      repository: "SQL statement template, parameter types, parameter count, rows affected"
    data_classes:
      public: "plain value truncated to declared attribute length limit"
      internal: "plain value truncated to declared attribute length limit"
      personal: "keyed HMAC hash with rotating key for correlation without readability"
      secret: "excluded completely, never hashed or emitted"
    two_layer_redaction:
      layer_one_in_process: [data_class_filtering, strip_url_queries, sql_parameter_templates_only, header_allowlist, scrub_exception_messages]
      layer_two_collector: [regex_scrub_tokens_keys_and_cards, drop_non_allowlisted_keys, count_leaks_as_upstream_defect]

  structured_log_schema:
    timestamp: rfc3339_utc
    level: enum [DEBUG, INFO, WARN, ERROR]
    service: string
    service_version: string
    build_revision: string
    message: constant_template_string
    trace_id: hex_identifier
    span_id: hex_identifier
    tenant_id: verified_principal_tenant
    code: [function, file, line]
    error: [type, fingerprint, origin_span_id]
    attributes: redacted_key_value_map

  collector_tail_sampling_pipeline:
    tier_one:
      compute_metrics_before_sampling: [request_rate, error_rate, latency_distribution]
      routing: load_balance_by_trace_id
    tier_two:
      decision_wait: declared_from_measured_duration_plus_export_delay
      num_traces: declared_from_peak_rate_times_decision_wait
      keep_policies:
        - status_code_ERROR
        - error_type_attribute_present
        - authorized_debug_depth_full
        - root_duration_exceeds_latency_budget
        - declared_baseline_sample_percentage

  safety_and_step_down_controls:
    step_down_eligibility:
      - completeness_ratio_equals_one
      - error_capture_ratio_equals_one
      - zero_severe_incidents_in_observation_window
      - zero_new_error_fingerprints_in_recent_releases
      - lower_depth_drill_meets_time_to_origin_target
      - cost_exceeds_budget_or_owner_requested
    auto_revert_to_full_triggers:
      - new_error_fingerprint_detected
      - severe_incident_touches_route
      - release_changes_golden_tree
    safety_ceilings:
      obs.ingest_ceiling: [service_telemetry_bytes_per_sec, collector_queue_fill]
      obs.overhead_ceiling: [continuous_latency_delta_between_active_depth_and_boundaries]

  verification_and_governance:
    ci_gates:
      - sdk_import_boundary_linter
      - real_trace_store_golden_span_trees
      - real_port_failure_injection_error_paths
      - static_swallowed_error_and_bare_concurrency_lint
      - secret_pattern_attribute_fuzzing
      - deprecated_code_attribute_name_lint
    incident_closure_requirements:
      - affected_trace_ids
      - unblock_step_with_time_and_actor
      - root_cause_fix_with_time_and_actor
      - prevent_class_step_with_time_and_actor
      - repair_commands_or_overrides_used
      - closing_regression_test_and_prevention_alert
    prevention_alerts:
      - waiting_state_past_timeout
      - expired_reservation_lease_or_lock_still_held
      - unknown_outcome_older_than_resolve_deadline
      - override_past_expiry_still_read
      - release_reading_unparseable_data
      - copy_lag_above_declared_sync_limit
      - dependency_paused_beyond_runbook_limit
      - write_outside_atomic_unit
      - event_version_mismatch_at_consumer
      - domain_invariant_violation

  instrumentation_library_api:
    operations:
      - "span(name, minDepth, fn)"
      - "wrapRole(role, fn)"
      - "newError(type, message, cause?)"
      - "fromExternal(err)"
      - "event(name, attrs)"
      - "snapshot(point, values)"
      - "launch(fn)"
      - "log(level, template, attrs)"
      - "activeDepth()"
```

---

## 3. Technical Mechanics and Guarantees

### 3.1 How Signals Join to Pinpoint Failure

> **Summary:** Every signal (traces, logs, metrics, and CPU profiles) shares the same Trace ID and Step ID so investigators jump straight to the deepest failed step. Smaller private helpers avoid span overhead during normal traffic and still appear via error call stacks if they fail or via CPU profile samples if they run slowly.

- **Line-level source accuracy:** A span's line number marks where that wrapper call started; the exact failing line comes from the top application frame of the captured call stack at the error's origin span.
- **Uninstrumented helper visibility:** Private helpers inside a single function do not emit spans during healthy traffic; they appear in error call stacks when something inside fails and in CPU profiles when they run slower than the profiler's sampling interval.
- **Helper span rule:** A function outside declared feature layers must still receive its own wrapper span when it calls external I/O, can exceed the declared span latency threshold, makes an outcome-changing business decision, or runs an unbounded loop—unless an explicit exception and reason are recorded in `context.yml`.

### 3.2 Depth Configuration, Precedence, and Readiness

> **Summary:** Configuration updates push asynchronously to instance memory so depth checks cost one memory read per step, with narrower scopes overriding broader ones and propagating via trace headers. Services advance from Tested to Proven only after passing a blind fault drill, and any structural change or untraceable incident resets status for re-verification.

- **Zero request-path config I/O:** Configuration pushes asynchronously into instance memory; if the config service is unreachable, instances keep their last-known depth (and fresh instances default to `full`).
- **Authorized debug flag only:** Unauthenticated or unauthorized debug headers are ignored and logged to prevent cost spikes or unintended data exposure.
- **Error capture invariant:** Lowering detail depth (`full` -> `layers` -> `boundaries`) disables routine spans only; error capture at origin and keep-all-errors tail sampling never turn off.
- **Disabled level restriction:** `disabled` depth is strictly limited to local benchmarking and is forbidden in production.

### 3.3 Request Execution Tree, Pure Code, and Location Capture

> **Summary:** Wrappers sit around each architectural boundary so pure domain logic stays clean of tracing imports. Database changes and outbox events commit together, while external retries appear as sibling attempt steps showing both the original timeout and the successful recovery.

- **Pure domain isolation:** Rules, state machines, and workflow step definitions never import tracing SDKs; generated wrappers open the span, record decision events, and guarantee span cleanup on every exit path.
- **Low-cardinality naming:** Span names use static templates (`{METHOD} {route_template}`, `db.{operation} {table}`, `cache.{operation} {key_family}`) without raw URL IDs, SQL parameter values, or full cache keys.
- **Retry & decorator visibility:** Each retry attempt opens its own child span carrying `attempt.number`; non-I/O outcomes (`cache.hit`, `breaker.open`, `bulkhead.rejected`, `retry.budget_exhausted`) emit events on the adapter span.
- **Automatic frame inspection:** The instrumentation wrapper captures caller function, repository-relative file path, and line number once at span start using a fixed internal frame skip depth—builds must retain line tables and must never ship uncommitted changes above development.
- **Source links:** Trace viewers combine `app.build.revision`, `code.file.path`, and `code.line.number` to open the exact source line at that exact revision; generated code also attaches `app.generated_from`.

### 3.4 Single-Origin Error Capture and Propagation

> **Summary:** The error object is wrapped at the exact boundary where it originates or enters application code, capturing the stack once and marking itself as recorded. Every outer wrapper checks that tag as the error unwinds, propagating failure status and the origin pointer upward without duplicating stack traces.

- **Create & boundary-wrap rules:** Feature code creates errors strictly via library constructors that capture the stack immediately; errors entering from third-party libraries, drivers, or remote calls are wrapped at the first boundary line (`fromExternal`), preserving the external error as inner cause and never overwriting the earliest captured stack.
- **HTTP client-rejection convention:** On client-input rejections, HTTP `SERVER` spans keep status unset per semantic conventions while the rejecting span records `error.type` and `ERROR` status so tail sampling keeps the trace without skewing server-fault SLOs.
- **Panics & swallowed errors:** Recovery middleware and task launchers catch panics, record the full stack on the active span, and mark the root `ERROR`. Empty catches, discarded errors, and logging without returning or recording are blocked by lint.
- **Recovered errors & error index:** Recovered retries/fallbacks leave the failing child marked `ERROR` and emit `error.recovered` on the parent (`OK`). Every error is fingerprinted strictly by error type, origin function, and origin line to track regressions per release without message cardinality noise.

### 3.5 Continuity Across Async Boundaries and Signals

> **Summary:** Trace continuity across queues saves the active trace header inside the database outbox row during the original commit, then copies it into message headers when published. Background relay runs link to the batch while individual publish and consumer spans attach directly to the original request tree.

- **Concurrent & messaging propagation:** In-process concurrent work uses `launch` helpers carrying active context (bare language concurrency fails lint). HTTP/RPC and broker messages transmit W3C `traceparent` and `tracestate` in headers/attributes only, never inside business payloads.
- **Batch consumers, webhooks, lifecycles & sagas:** Single-message consumers child off the message context; batch consumers link a batch span to all message contexts with per-message child spans. Webhook inboxes, lifecycle runs, background jobs, sagas, and scheduled retries attach via parent contexts or span links carrying `app.operation.id`, `app.saga.id`, and `correlation_id`.
- **Unified logs, exemplars & profiles:** Every `WARN`, `ERROR`, and lifecycle milestone emits a structured JSON log populated automatically by the logger using constant message templates (`message`) and verified `tenant_id`. Latency/error metric exemplars link strictly to retained traces, and CPU profiles tag slow spans for flame-graph inspection.

### 3.6 Non-Blocking Export, Tail Sampling, and Two-Layer Redaction

> **Summary:** Applications export spans asynchronously via a bounded queue without blocking user traffic. The first collector tier computes accurate metrics across all spans and routes by Trace ID onto one sampling node, which buffers each trace until completion so errors are never dropped.

- **Unbiased metrics & trace affinity:** Tier-1 collectors compute request/error/duration metrics before tail sampling and load-balance by `trace_id` so every span of a trace reaches one Tier-2 instance. Telemetry outages drop queued telemetry and alert via drop counters without ever blocking application requests.
- **Two-layer privacy scrubbing & access:** Every attribute, snapshot, URL, SQL statement, header, and exception message passes the in-process data-class scrubber first and the collector pattern/allow-list scrubber second. Any Layer-2 redaction is an upstream defect. Personal data never appears in metric labels, and telemetry stores enforce team/environment role access and tenant regional data residency.

> **Summary:** Every telemetry value passes through two independent scrubbers before storage. The in-process scrubber strips and hashes sensitive fields before serialization, while the collector processor inspects outgoing telemetry—dropping unapproved or secret-matching fields and raising upstream leak alerts on any catch.

---

## 4. Proving Completeness, Cost Controls, and AI Guardrails

### 4.1 Automated CI Golden Trees & Real-Failure Error Tests

- **Golden span-tree tests:** Each feature declares its architectural layers and optional branches in `context.yml`; undeclared features fail compliance. End-to-end tests execute real code through the real exporter, collector, and trace store, asserting exact span names, kinds, parent links, and caller line numbers.
- **Error-path fault injection:** For every external port, tests inject real dependency failures (stopped services, real timeouts, real constraint errors) and verify one origin exception with matching stack line, ancestor error pointers without duplicate exceptions, trace retention in the collector, and matching log correlation.

> **Summary:** End-to-end CI error tests inject real dependency failures against real collector and store infrastructure to prove single-origin capture and log correlation, while the Tier-2 collector holds traces in an in-memory waiting buffer sized for peak traffic times the wait window so error spans arrive before the keep/drop decision.

### 4.2 Production Completeness, Complete Step-by-Step Proofs & Sizing Formulas

> **Why proofs differ by formula type:** Completeness and latency metrics below are **indicator-based statistical ratios** paired with probability failure bounds, whereas buffer capacity, telemetry volume, overhead, storage, and error-loss formulas are **physical system laws** derived step by step from queueing theory (Little's law), expectation linearity, steady-state retention integration, and probability bounds.

- **Orphan-span ratio** (catches lost async context; interpret alongside late spans and queue drop counters):

$$
r_{\text{orphan}} = \frac{N_{\text{spans with missing parent}}}{N_{\text{spans}}} \le r_{\text{orphan,max}}
$$

  - **Step 1 (Define binary indicator):** For every span $i \in \{1, \dots, N_{\text{spans}}\}$ reaching storage, define $X_i = 1$ if `parent_span_id` points to no recorded parent span and $X_i = 0$ if its parent exists.
  - **Step 2 (Count & average):** Total broken links equal $N_{\text{spans with missing parent}} = \sum_{i=1}^{N_{\text{spans}}} X_i$. Dividing by total spans yields the empirical per-span context-loss probability:

$$
\hat{p}_{\text{orphan}} = \frac{1}{N_{\text{spans}}}\sum_{i=1}^{N_{\text{spans}}} X_i = r_{\text{orphan}}
$$

  - **Step 3 (Prove trace-tree breakage amplification):** Suppose a request spans $k$ nested steps (`Handler -> Service -> Repository -> Queue -> Worker`). The entire trace survives unbroken only if all $k$ hops preserve context cleanly: $\Pr[\text{intact tree}] \le (1 - r_{\text{orphan}})^k$. Using the complement and first-order Bernoulli bound $(1 - x)^k \le 1 - kx + \frac{k(k-1)}{2}x^2$:

$$
\Pr[\text{broken tree}] \ge 1 - (1 - r_{\text{orphan}})^k \approx k \cdot r_{\text{orphan}}
$$

  - **How this is useful:** A seemingly tiny `1%` orphan rate across a `10`-hop trace breaks nearly `10%` of end-to-end traces right where async context vanished. Watching $r_{\text{orphan}}$ immediately catches uninstrumented goroutines, stripped HTTP/broker headers, or thread-local drops—before an incident leaves you with half-trees.

- **Tree completeness ratio** (sampled `full`-detail traces matching the route's declared golden tree):

$$
C = \frac{N_{\text{traces matching golden tree}}}{N_{\text{full traces checked}}} = 1
$$

  - **Step 1 (Define strict structural predicate):** Let the route's declared golden tree specify required set $\mathcal{T}_{\text{gold}}$ of spans, parent-child edges, and `code.line.number` attributes. For each audited `full`-detail trace $t \in \{1, \dots, N\}$, set $Y_t = 1$ iff $\mathcal{T}_t \supseteq \mathcal{T}_{\text{gold}}$ (zero missing spans or lines), else $Y_t = 0$.
  - **Step 2 (Sample ratio):** Averaging across audited traces yields:

$$
C = \frac{1}{N_{\text{full traces checked}}}\sum_{t=1}^{N_{\text{full traces checked}}} Y_t \in [0, 1]
$$

  - **Step 3 (Prove determinism under $C = 1$):** Because each $Y_t \in \{0, 1\}$, notice $1 - C = \frac{1}{N}\sum_{t}(1 - Y_t) \ge 0$. Forcing $C = 1$ requires $\sum_t (1 - Y_t) = 0$; since every summand is non-negative, every checked trace must satisfy $Y_t = 1$ ($\forall t,\ Y_t = 1$).
  - **How this is useful:** Prevents silent observability rot. If someone bypasses a wrapper or forgets `context.yml` during a refactor, $C$ drops below `1` automatically instead of engineers discovering missing production spans during a live outage.

- **Error capture ratio** (origin spans carrying both `exception.stacktrace` and `code.line.number`):

$$
K = \frac{N_{\text{origin spans with exception.stacktrace and code.line.number}}}{N_{\text{origin spans}}} = 1
$$

  - **Step 1 (Joint capture indicator):** For every failing trace origin span $e \in \{1, \dots, N_{\text{origin spans}}\}$, define $A_e = \mathbf{1}[\text{stack captured}]$ and $B_e = \mathbf{1}[\text{line number captured}]$. Joint debuggability holds only when both exist: $Z_e = A_e \cdot B_e \in \{0, 1\}$.
  - **Step 2 (Empirical probability):** Summing over all $N_{\text{origin spans}}$ gives $K = \frac{1}{N_{\text{origin spans}}}\sum_{e} (A_e B_e) = \widehat{\Pr}[A_e = 1 \land B_e = 1]$.
  - **Step 3 (Completeness guarantee):** Setting $K = 1$ makes the unlocatable-error fraction $1 - K = 0$, ensuring zero origin errors omit either the stack trace or exact failing line.
  - **How this is useful:** Eliminates guesswork ("which line threw that error?"). Any dip below `1` pinpoints swallowed third-party errors (`fromExternal` missed) or stripped debug line tables immediately.

- **Late-span ratio** (spans reaching tail sampling after `decision_wait`):

$$
r_{\text{late}} = \frac{N_{\text{late spans}}}{N_{\text{spans}}} \le r_{\text{late,max}}
$$

  - **Step 1 (Define arrival lag):** Let $t_{\text{open}}(r)$ be when trace $r$ first enters Tier-2 collector memory and $t_{\text{arr}}(i)$ be when span $i$ of trace $r$ arrives. Its arrival lag is $A_i = t_{\text{arr}}(i) - t_{\text{open}}(r) \ge 0$.
  - **Step 2 (Timeout exceedance condition):** Tier-2 evaluates trace $r$ once $A_i = \text{decision\_wait}$, so span $i$ arrives too late iff $A_i > \text{decision\_wait}$. Let $L_i = \mathbf{1}[A_i > \text{decision\_wait}]$.
  - **Step 3 (Tail bound via quantile):** Summing gives $r_{\text{late}} = \frac{1}{N_{\text{spans}}}\sum_i L_i = \widehat{\Pr}[A > \text{decision\_wait}]$. By quantile definition $\Pr[A \le Q_q(A)] \ge q$, tuning $\text{decision\_wait} \ge Q_q(A)$ proves $\mathbb{E}[r_{\text{late}}] = \Pr[A > \text{decision\_wait}] \le 1 - q$.
  - **How this is useful:** Tells you directly when `decision_wait` is too short for slow jobs or batch queues. Example: if `p99.9` trace lag is `14s` and `decision_wait = 10s`, trailing error spans arrive after healthy-discard decisions fire—raising `r_late` gives you the exact tuning threshold before an error trace is silently lost.

- **Time to origin** (blind seeded-fault diagnosis drill duration against the declared target):

$$
T_{\text{origin}} = t_{\text{line identified}} - t_{\text{alert}}, \qquad Q_q(T_{\text{origin}}) \le T_{\text{origin,target}}
$$

  - **Step 1 (Decompose investigator workflow):** Break investigation into three sequential timestamps: alert fires ($t_0 = t_{\text{alert}}$), investigator locates failing trace ($t_1$), identifies deepest origin span ($t_2$), and opens exact source line ($t_3 = t_{\text{line identified}}$).
  - **Step 2 (Telescoping sum):** Total elapsed time adds the three sub-durations:

$$
T_{\text{origin}} = (t_1 - t_0) + (t_2 - t_1) + (t_3 - t_2) = t_3 - t_0 = t_{\text{line identified}} - t_{\text{alert}}
$$

  - **Step 3 (Quantile bound vs misleading mean):** By definition of the empirical $q$-quantile $Q_q(T) = \inf\{t : \Pr[T \le t] \ge q\}$, enforcing $Q_q(T_{\text{origin}}) \le T_{\text{origin,target}}$ guarantees at least fraction $q$ (e.g. `95%`) of unfamiliar engineers diagnose faults within deadline, rather than easy outages pulling down a deceptive average.
  - **How this is useful:** Prevents "telemetry theater" where dashboards look busy yet engineers spend an hour hunting bugs. Proves quantitatively that your signals actually guide humans quickly to the exact broken line.

- **Tail-sampling buffer size** (Little's law sizing `num_traces` to prevent premature trace eviction):

$$
N_{\text{buffer}} \ge \lambda_{\text{traces,peak}} \cdot \text{decision\_wait}
$$

  - **Step 1 (Integrate trace residency over observation window $[0, T]$):** Consider one Tier-2 collector instance buffering unfinished traces for window $W = \text{decision\_wait}$. Let $N(T)$ be total traces entering during $[0, T]$, let $W_r = \text{decision\_wait}$ be the exact time trace $r$ spends in the waiting buffer, and let $L(t)$ be the number of traces concurrently in memory at instant $t$. Integrating $L(t)$ over $[0, T]$ equals summing every trace's active duration inside the collector:

$$
\int_0^T L(t)\,dt = \sum_{r=1}^{N(T)} W_r + \text{boundary remainder } O(W)
$$

  - **Step 2 (Divide by $T$ and take steady-state limit $T \to \infty$):** Dividing both sides by $T$:

$$
\frac{1}{T}\int_0^T L(t)\,dt = \frac{N(T)}{T} \cdot \left(\frac{1}{N(T)}\sum_{r=1}^{N(T)} W_r\right) + \frac{O(W)}{T}
$$

  - Taking $T \to \infty$ makes $\frac{N(T)}{T} \to \lambda_{\text{traces}}$ (arrival rate), average wait converge to $W = \text{decision\_wait}$, and remainder vanish, proving **Little's law**: $L = \lambda_{\text{traces}} \cdot \text{decision\_wait}$.
  - **Step 3 (Worst-case capacity inequality):** Under peak sustained arrival rate $\lambda_{\text{traces,peak}}$, concurrent resident traces reach $L_{\text{peak}} = \lambda_{\text{traces,peak}} \cdot \text{decision\_wait}$. Because a bounded map evicts oldest active entries whenever slots $N_{\text{buffer}} < L_{\text{peak}}$, avoiding premature trace deletion requires $N_{\text{buffer}} \ge \lambda_{\text{traces,peak}} \cdot \text{decision\_wait}$.
  - **How this is useful:** Sizes collector RAM deterministically before launch. **Worked example:** If peak traffic brings `2,000 traces/s` per Tier-2 collector with `decision_wait = 10s`, you MUST allocate at least `2,000 * 10 = 20,000` trace slots; sizing `10,000` slots guarantees half your traces get evicted before their error spans even arrive.

- **Telemetry volume equation:**

$$
V = \lambda \cdot S(d) \cdot \bar{B}_{\text{span}}
$$

  - **Step 1 (Sum span bytes across window $T$):** Over interval $T$ receiving $R(T) \approx \lambda T$ requests, request $r$ emits $N_r(d)$ spans whose individual encoded byte sizes are $B_{r,1}, \dots, B_{r,N_r(d)}$. Total telemetry bytes produced equal $B_{\text{total}}(T) = \sum_{r=1}^{R(T)}\sum_{j=1}^{N_r(d)} B_{r,j}$.
  - **Step 2 (Normalize by time $T$ & apply linearity of expectation):** Dividing by $T$ and applying expectation $\mathbb{E}[\sum_{j=1}^{N_r} B_{r,j}] = \mathbb{E}[N_r(d)]\cdot\mathbb{E}[B_j]$ (Wald's identity for independent/weakly coupled span sizes around route average $S(d) = \mathbb{E}[N_r(d)]$ and $\bar{B}_{\text{span}} = \mathbb{E}[B_j]$):

$$
V = \lim_{T\to\infty}\frac{B_{\text{total}}(T)}{T} = \lim_{T\to\infty}\frac{R(T)}{T}\cdot\frac{1}{R(T)}\sum_{r=1}^{R(T)}\sum_{j=1}^{N_r(d)} B_{r,j} = \lambda \cdot S(d) \cdot \bar{B}_{\text{span}}
$$

  - **How this is useful:** Predicts exact network egress and collector CPU load before turning telemetry up. **Worked example:** `500 req/s * 24 spans/req * 1.2 KB/span = 14.4 MB/s`, letting you set concrete `obs.ingest_ceiling` and calculate required collector cores in seconds.

- **Request latency overhead equation:**

$$
\Delta L_q(d) = Q_q(L \mid d) - Q_q(L \mid \text{boundaries})
$$

  - **Step 1 (Decompose observed request duration):** Model end-to-end request time under active depth $d$ as business execution work plus cumulative instrumentation cost: $L(d) = L_{\text{biz}} + \sum_{s=1}^{S(d)} \tau_s$.
  - **Step 2 (Subtract baseline distribution floor):** Evaluating both configurations under identical workload at quantile $q$ (`boundaries` has minimal spans $S(\text{boundaries})$ and cost $\sum_{s=1}^{S(\text{boundaries})} \tau_s$). Because shared business latency $L_{\text{biz}}$ contributes identically to both quantiles under monotone shift:

$$
\Delta L_q(d) = Q_q(L \mid d) - Q_q(L \mid \text{boundaries}) \approx \sum_{s = S(\text{boundaries})+1}^{S(d)} \tau_s = \big(S(d) - S(\text{boundaries})\big)\bar{\tau}_{\text{span}}
$$

  - **How this is useful:** Isolates pure wrapper tax without confusing slow database queries for tracing overhead. Ensures `full` depth (`p99` overhead `< +2 ms`, for example) stays invisible to customers and triggers the automatic safety brake if a tight loop ever allocates thousands of child spans.

- **Telemetry storage footprint equation:**

$$
S_{\text{store}} = \sum_{\text{class}} V \cdot k_{\text{class}} \cdot R_{\text{class}}
$$

  - **Step 1 (Partition post-sampling byte rate by trace class):** Tail sampling splits total ingest stream $V$ (bytes/s) into disjoint retention classes $c \in \{\text{errors}, \text{debug}, \text{slow}, \text{baseline}\}$ where $\sum_{\text{class}} p_c = 1$ of raw volume enters class $c$ and tail sampling keeps effective fraction $k_{\text{class}} \in [0, 1]$ of $V$, giving write rate $V_{\text{write,class}} = V \cdot k_{\text{class}}$ bytes/s.
  - **Step 2 (Integrate over retention TTL $R_{\text{class}}$):** In steady state, every byte written to storage stays resident for $R_{\text{class}}$ seconds (e.g. `30 days = 2,592,000 s`) before TTL deletion. Applying Little's law ($L = \lambda W$) to stored bytes in class $c$:

$$
S_{\text{store,class}} = V_{\text{write,class}} \cdot R_{\text{class}} = V \cdot k_{\text{class}} \cdot R_{\text{class}}
$$

  - **Step 3 (Sum disjoint classes):** Total steady-state storage across all classes equals $S_{\text{store}} = \sum_{\text{class}} V \cdot k_{\text{class}} \cdot R_{\text{class}}$.
  - **How this is useful:** Lets you keep `100%` of error traces (`k_err`) for months while budgeting `5%` baseline traffic for days—proving mathematically that complete error capture costs almost nothing compared to naive `100%` head-sampled storage.

### 4.3 Step-Down Rules, Automatic Safety Limits, and AI Guardrails

- **Controlled depth reduction:** Routes only lower detail via configuration after meeting all `step_down_eligibility` checks over the declared observation window, and revert automatically on any new error fingerprint, severe incident, or golden-tree change. Removing an instrumentation layer permanently requires stepping down via config first, confirming completeness and drill targets, editing the wrapper's minimum depth in one central library location, and updating golden trees under two-person review.

> **Summary:** An automatic safety control loop steps down detail on overloaded routes while keeping error capture and privacy filtering active, restoring prior detail upon recovery (and immediately resetting to full detail on any new error fingerprint, incident, or structural change). Feature code calls only the shared instrumentation library, enforced by CI gates.

- **Pre-merge checklist for agents and reviewers:**
  - [ ] All spans created via `src/infra/observability/instrument`; direct tracing/logging SDK imports exist only inside `src/infra/observability/`
  - [ ] Golden span trees updated and passing for every modified route, consumer, and lifecycle
  - [ ] Spans carry `code.function.name`, `code.file.path`, and `code.line.number`; resources carry `service.version` and `app.build.revision`
  - [ ] Real port failure-injection tests pass: single origin exception with stack, ancestors flagged, zero duplicates, trace retained
  - [ ] Zero swallowed errors, bare concurrency primitives, unstructured prints, or deprecated code attribute names
  - [ ] New attributes classified with zero Layer-2 redactions; async hops propagate context via outbox rows/headers; logs use constant templates with trace, span, code, and error fields

---

## 5. Edge Cases, Incident Governance, Testing Alignment, and Proof

- **Structural & production edge cases:** Every known failure mode—bare concurrency, lost async context, stripped `traceparent` headers, split sampling, oversized fan-out, unclosed spans, duplicate error logging, swallowed errors, panics, host clock skew, library top stack frames, inlined release frames, hidden retries, backend outages, span-budget truncation (`trace.truncated`), collector restarts, store outages, missing report IDs, mixed-version mid-request deploys, high-cardinality keys, dynamic error messages, debug-flag bursts, multi-tenant batches, and regional tenant residency—is handled by the safeguards in `edge_case_resolutions` of the Unified Data Model above.
- **Incident closure & prevention alerts:** Incidents close only after trace IDs, all three remediation steps (unblock, root-cause fix, prevent class) with actors and timestamps, repair overrides, and closing tests/alerts are recorded, backed by continuous alerts for all ten operational prevention triggers in `verification_and_governance`.
- **Real-infrastructure testing alignment:** Every test tier exercising a port runs against real infrastructure containers rather than synthetic mocks, stubs, or in-memory adapters, uses bounded exponential backoff polling, declares sourced parameters instead of arbitrary constants, resolves declared test hostnames, runs the golden-tree and error-path telemetry tier with end-to-end tests, and reports load-test quantiles with confidence bounds and sample sizes.

### Proof: Tail-Sampling Error-Trace Loss Bound

**Claim.** Tail sampling retains every error trace in the limit as wait-window quantile $q \to 1$ and span drop rate $r_{\text{drop}} \to 0$. For finite systems, error-trace loss probability is bounded by $(1 - q) + r_{\text{drop}}$.

**Assumptions.** All spans of a trace reach one Tier-2 instance; a trace is kept if any error span arrives before `decision_wait`; $A$ is the time from first span arrival to error span arrival with $\text{decision\_wait} \ge Q_q(A)$; and spans drop along the pipeline with probability at most $r_{\text{drop}}$.

**Derivation step by step:**
- **Step 1 (Enumerate disjoint failure causes):** Define $E_1 = \{A > \text{decision\_wait}\}$ (error span arrives after the Tier-2 wait timer fires and drops a healthy-looking trace) and $E_2 = \{\text{error span dropped}\}$ (bounded app queue or collector channel drops the error span before Tier-2 ever sees it).
- **Step 2 (Apply Boole's union bound):** An error trace is lost only if $E_1$ or $E_2$ occurs:

$$
\Pr[\text{error trace lost}] = \Pr[E_1 \cup E_2] = \Pr[E_1] + \Pr[E_2] - \Pr[E_1 \cap E_2] \le \Pr[E_1] + \Pr[E_2]
$$

- **Step 3 (Bound timing term $E_1$ via quantile):** By hypothesis, $A \le D_{\text{trace}} + t_{\text{export}}$ and $\text{decision\_wait} \ge Q_q(A)$, meaning $\Pr[A \le \text{decision\_wait}] \ge q$. Taking the complement yields $\Pr[E_1] = 1 - \Pr[A \le \text{decision\_wait}] \le 1 - q$.
- **Step 4 (Substitute pipeline drop rate $E_2$):** Since pipeline span loss satisfies $\Pr[E_2] \le r_{\text{drop}}$, substituting both bounds gives:

$$
\Pr[\text{error trace lost}] \le (1 - q) + r_{\text{drop}}, \qquad \text{with } A \le D_{\text{trace}} + t_{\text{export}}
$$

- **Step 5 (Limit check):** As $\text{decision\_wait}$ pushes $q \to 1$ and non-overflow queues keep $r_{\text{drop}} \to 0$, $(1 - q) + r_{\text{drop}} \to 0$.

**How this is useful:** Turns "never drop error traces" from a vague slogan into two concrete engineering knobs you monitor continuously: watch $r_{\text{late}}$ for the $(1-q)$ term (too short `decision_wait`) and watch dropped-span counters for $r_{\text{drop}}$ (undersized batch queues or dead collectors). If either stays near zero, error capture is mathematically guaranteed.
