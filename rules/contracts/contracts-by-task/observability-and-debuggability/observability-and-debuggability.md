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

### 4.2 Production Completeness, Derivations & Sizing Formulas

> **Why proofs differ by formula type:** Completeness and latency metrics below are **indicator-based ratios** (sample averages over binary pass/fail outcomes paired with failure-propagation bounds), whereas buffer capacity, telemetry rate, overhead, storage, and error-loss formulas are **mathematical laws** derived from queueing theory (Little's law), expectation linearity, storage integration, and probability bounds.

- **Orphan-span ratio** (catches lost async context; interpret alongside late spans and queue drop counters):

$$
r_{\text{orphan}} = \frac{N_{\text{spans with missing parent}}}{N_{\text{spans}}} \le r_{\text{orphan,max}}
$$

  - *Derivation:* Assign each emitted span $i \in \{1, \dots, N_{\text{spans}}\}$ an indicator $X_i = 1$ when its recorded `parent_span_id` points to a missing parent (dropped context across a thread or queue hop) and $X_i = 0$ otherwise. Summing counts total orphans $N_{\text{spans with missing parent}} = \sum_{i=1}^{N_{\text{spans}}} X_i$, so the sample mean equals the per-span break probability $r_{\text{orphan}}$. Along any trace chain of $k$ steps, the full tree stays connected only if every link survives; hence a per-link break rate $r_{\text{orphan}}$ breaks traces at rate:

$$
\Pr[\text{broken tree}] \ge 1 - (1 - r_{\text{orphan}})^k \approx k \cdot r_{\text{orphan}}
$$

- **Tree completeness ratio** (sampled `full`-detail traces matching the route's declared golden tree):

$$
C = \frac{N_{\text{traces matching golden tree}}}{N_{\text{full traces checked}}} = 1
$$

  - *Derivation:* Define $Y_t = 1$ if checked trace $t$ contains every declared layer, required branch, and source location attribute specified in the route's golden span tree, and $Y_t = 0$ if any element is absent. Averaging over $N_{\text{full traces checked}}$ samples produces $C = \frac{1}{N_{\text{full traces checked}}}\sum_t Y_t$. Requiring $C = 1$ forces $Y_t = 1$ for every checked trace ($\forall t,\ Y_t = 1$), proving structural coverage is deterministic rather than probabilistic.

- **Error capture ratio** (origin spans carrying both `exception.stacktrace` and `code.line.number`; values below `1` indicate an upstream defect):

$$
K = \frac{N_{\text{origin spans with exception.stacktrace and code.line.number}}}{N_{\text{origin spans}}} = 1
$$

  - *Derivation:* Let $Z_e = 1$ if origin error span $e$ carries both the full captured call stack and the exact origin line number, and $Z_e = 0$ if either field is missing. Taking the average across all $N_{\text{origin spans}}$ failed origin spans yields the joint capture probability $K = \widehat{\Pr}[\text{stack} \land \text{line}]$. Setting $K = 1$ asserts zero unrecorded origin failures ($1 - K = 0$).

- **Late-span ratio** (spans reaching tail sampling after `decision_wait`):

$$
r_{\text{late}} = \frac{N_{\text{late spans}}}{N_{\text{spans}}} \le r_{\text{late,max}}
$$

  - *Derivation:* Let $A_i = t_{\text{arrive},i} - t_{\text{first span}}$ denote how long after a trace opens span $i$ arrives at Tier-2. Span $i$ misses the sampling decision window iff $A_i > \text{decision\_wait}$. Averaging the exceedance indicator $L_i = \mathbf{1}[A_i > \text{decision\_wait}]$ across $N_{\text{spans}}$ measures the empirical upper tail $\widehat{\Pr}[A > \text{decision\_wait}]$. Sizing `decision_wait` at or above quantile $Q_q(A)$ bounds expected late spans by $\mathbb{E}[r_{\text{late}}] \le 1 - q \le r_{\text{late,max}}$.

- **Time to origin** (blind seeded-fault diagnosis drill duration against the declared target):

$$
T_{\text{origin}} = t_{\text{line identified}} - t_{\text{alert}}, \qquad Q_q(T_{\text{origin}}) \le T_{\text{origin,target}}
$$

  - *Derivation:* Total diagnosis duration sums three sequential handoffs: alert-to-trace lookup, trace-walk to deepest error span, and span-to-source line inspection:

$$
T_{\text{origin}} = (t_{\text{trace}} - t_{\text{alert}}) + (t_{\text{origin span}} - t_{\text{trace}}) + (t_{\text{line identified}} - t_{\text{origin span}}) = t_{\text{line identified}} - t_{\text{alert}}
$$

  - Intermediate timestamps telescope out. Enforcing the quantile inequality $Q_q(T_{\text{origin}}) = \inf\{t : \Pr[T_{\text{origin}} \le t] \ge q\} \le T_{\text{origin,target}}$ guarantees at least fraction $q$ of blind drills succeed within budget without fast cases masking hard failures.

- **Tail-sampling buffer size** (Little's law sizing `num_traces` to prevent premature trace eviction):

$$
N_{\text{buffer}} \ge \lambda_{\text{traces,peak}} \cdot \text{decision\_wait}
$$

  - *Proof via Little's law:* Treat one Tier-2 sampling collector as a waiting system where every active trace holds one slot in the collector's trace map from first-span arrival until its wait timer expires at $W = \text{decision\_wait}$. By Little's law for stationary occupancy $L = \lambda \cdot W$, when new traces arrive at peak rate $\lambda_{\text{traces,peak}}$ traces per second and remain resident for $W = \text{decision\_wait}$ seconds, average concurrent held traces equal $L_{\text{peak}} = \lambda_{\text{traces,peak}} \cdot \text{decision\_wait}$. Because a bounded map evicts oldest uncompleted entries once full, setting $N_{\text{buffer}} < L_{\text{peak}}$ guarantees active traces are dropped before their outcome spans arrive; therefore $N_{\text{buffer}} \ge \lambda_{\text{traces,peak}} \cdot \text{decision\_wait}$.

- **Telemetry volume equation:**

$$
V = \lambda \cdot S(d) \cdot \bar{B}_{\text{span}}
$$

  - *Derivation:* Over a long window $T$ carrying $\lambda T$ requests, request $r$ emits $N_r(d)$ spans with individual encoded sizes $B_{r,1}, \dots, B_{r,N_r(d)}$. Summing total bytes and dividing by $T$ applies linearity of expectation:

$$
V = \lim_{T\to\infty}\frac{1}{T}\sum_{r=1}^{\lambda T}\sum_{j=1}^{N_r(d)} B_{r,j} = \lambda \cdot \mathbb{E}[N_r(d)] \cdot \mathbb{E}[B_j] = \lambda \cdot S(d) \cdot \bar{B}_{\text{span}}
$$

- **Request latency overhead equation:**

$$
\Delta L_q(d) = Q_q(L \mid d) - Q_q(L \mid \text{boundaries})
$$

  - *Derivation:* Model total request duration under detail $d$ as fixed business execution work $L_{\text{biz}}$ plus cumulative wrapper work $L_{\text{inst}}(d) = \sum_{s=1}^{S(d)} \tau_s$. Evaluating the $q$-quantile difference against the immutable production floor `boundaries` cancels identical business latency distributions and isolates the added tail cost of extra depth layers:

$$
Q_q(L \mid d) - Q_q(L \mid \text{boundaries}) \approx \big(S(d) - S(\text{boundaries})\big)\bar{\tau}_{\text{span}}
$$

- **Telemetry storage footprint equation:**

$$
S_{\text{store}} = \sum_{\text{class}} V \cdot k_{\text{class}} \cdot R_{\text{class}}
$$

  - *Derivation:* Tail sampling splits ingest stream $V$ (bytes/s) into mutually exclusive trace classes (error, debug, slow, healthy baseline), writing fraction $k_{\text{class}} \in [0, 1]$ per class into persistent storage at rate $V_{\text{kept,class}} = V \cdot k_{\text{class}}$. Integrating steady ingest over retention duration $R_{\text{class}}$ seconds (Little's law on stored bytes) gives $V \cdot k_{\text{class}} \cdot R_{\text{class}}$ bytes per class; summing disjoint classes yields total steady-state disk usage $S_{\text{store}}$.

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

**Derivation step by step:** Define $E_1 = \{A > \text{decision\_wait}\}$ (error span arrives after the timer expires) and $E_2 = \{\text{error span dropped in queue or transit}\}$. A trace fails retention only if $E_1$ or $E_2$ happens:

$$
\begin{aligned}
\Pr[\text{error trace lost}] &= \Pr[E_1 \cup E_2] \\
&\le \Pr[E_1] + \Pr[E_2] && \text{(Boole's union bound)} \\
\text{Since } \text{decision\_wait} \ge Q_q(A) &\implies \Pr[A \le \text{decision\_wait}] \ge q \implies \Pr[E_1] \le 1 - q, \\
\Pr[E_2] &\le r_{\text{drop}}, \\
\therefore\quad \Pr[\text{error trace lost}] &\le (1 - q) + r_{\text{drop}} \\
\text{with}\quad A &\le D_{\text{trace}} + t_{\text{export}}.
\end{aligned}
$$

**Conclusion.** Because $A$ spans total trace execution time $D_{\text{trace}}$ plus SDK batch export delay $t_{\text{export}}$, sizing `decision_wait` above $Q_q(D_{\text{trace}} + t_{\text{export}})$ forces $1 - q \to 0$. Late-span ratio $r_{\text{late}}$ directly measures the first error term and drop counters measure the second.
