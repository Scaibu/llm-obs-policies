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

```mermaid
flowchart TD
    ALERT["Alert Fires or User Reports Issue"] --> TID["Extract Shared Tracking ID (from response header, error log, or alert)"]
    TID --> JOIN["Query Telemetry Store by Shared Tracking ID"]
    JOIN --> ROOT["Root Request Record (shows endpoint, customer identity, total duration, final status)"]
    ROOT --> WALK["Follow Child Steps Downward Through Each Layer"]
    WALK --> ORIGIN["Deepest Failed Step (first error recorded in the call chain)"]
    ORIGIN --> LOC["Attached Source Location (file path, function, exact line where step began)"]
    ORIGIN --> STK["Captured Call Stack (unwound path pointing to exact failing line)"]
    ORIGIN --> EVT["Attached Step Events (validated inputs, rule decisions, retry outcomes)"]
    ORIGIN --> VER["Build Stamp on Span (exact code version running when it failed)"]
    ORIGIN --> LOG["Correlated Logs & CPU Samples (joined by matching Trace and Step IDs)"]
    style ORIGIN fill:#fde8e8,stroke:#c53030,color:#742a2a
```

> **Summary:** Internally, every signal (traces, logs, metrics, and CPU profiles) is stamped with the same Trace ID and Step ID. During an incident, an investigator opens that single ID, walks down the recorded timeline to the deepest failed step, and inspects the exact source file, call stack, inputs, and software build together.

- **Line-level source accuracy:** A span's line number marks where that wrapper call started; the exact failing line comes from the top application frame of the captured call stack at the error's origin span.
- **Uninstrumented helper visibility:** Private helpers inside a single function do not emit spans during healthy traffic; they appear in error call stacks when something inside fails and in CPU profiles when they run slower than the profiler's sampling interval.
- **Helper span rule:** A function outside declared feature layers must still receive its own wrapper span when it calls external I/O, can exceed the declared span latency threshold, makes an outcome-changing business decision, or runs an unbounded loop—unless an explicit exception and reason are recorded in `context.yml`.

```mermaid
flowchart TD
    CALL["Function Executes Inside a Request"] --> CHECK{"Is it a major layer, external I/O call, branching decision, slow step, or unbounded loop?"}
    CHECK -->|"Yes"| WRAP["Wrapper Opens Dedicated Step (records start time, source line, build version & outcome)"]
    CHECK -->|"No (small internal helper)"| STAY["Runs Inside Caller's Existing Step (zero extra span overhead)"]
    STAY -->|"If helper throws an error"| STACK["Captured Inside Error Call Stack (exact failing line preserved)"]
    STAY -->|"If helper consumes CPU time"| PROF["Captured by Periodic CPU Profiler (linked to caller's Step ID)"]
```

> **Summary:** Internally, the wrapper only opens a new timeline step at architectural boundaries, external calls, key business decisions, or slow/unbounded work. Smaller private helpers avoid span overhead during normal traffic and still appear via stack traces if they fail or via CPU profile samples if they run slowly.

### 3.2 Depth Configuration, Precedence, and Readiness

```mermaid
flowchart TD
    CFG["Central Config Service"] -->|"Pushes updates asynchronously (never called mid-request)"| MEM["Local In-Memory Config Cache Inside Each Service Instance"]
    CFG -.->|"If unreachable"| FALLBACK["Keep Last-Known Level (or Full Detail on fresh start)"]
    REQ["Incoming Request Arrives"] --> RESOLVE["Single In-Memory Priority Check: Authorized Debug Flag -> Customer -> Endpoint -> Service -> Platform Default"]
    RESOLVE --> STAMP["Stamp Active Detail Level onto Root Record & Propagate via Trace Header"]
    STAMP --> WRAP["Each Layer Wrapper Compares Active Level Against Its Minimum Threshold in Memory"]
```

> **Summary:** Internally, configuration updates are pushed asynchronously to each service instance's memory so checking the detail level costs one fast memory read per step and never slows requests. The most specific active override wins and travels inside the trace header so downstream services honor it too.

- **Zero request-path config I/O:** Configuration pushes asynchronously into instance memory; if the config service is unreachable, instances keep their last-known depth (and fresh instances default to `full`).
- **Authorized debug flag only:** Unauthenticated or unauthorized debug headers are ignored and logged to prevent cost spikes or unintended data exposure.
- **Error capture invariant:** Lowering detail depth (`full` -> `layers` -> `boundaries`) disables routine spans only; error capture at origin and keep-all-errors tail sampling never turn off.
- **Disabled level restriction:** `disabled` depth is strictly limited to local benchmarking and is forbidden in production.

```mermaid
flowchart TD
    NI["Not Connected (service writes no standard trace data)"] -->|"Integrate shared wrapper + pass automated structure tests in CI"| INST["Connected & Tested (every expected layer appears in test traces)"]
    INST -->|"Run blind fault drill: inject real faults in logic & external dependency"| DRILL["Unfamiliar Engineer Investigates Using Only Trace, Logs & Profile"]
    DRILL -->|"Correct failing line found within target time & zero gaps"| PROV["Proven Status Granted in Service Registry"]
    PROV -->|"Golden tree changes, library upgrades, or an incident cannot be traced"| INST
```

> **Summary:** Internally, services track an explicit readiness state in the registry. Passing automated trace-structure tests only earns Tested status; Proven status requires passing a blind failure drill, and any structural change or untraceable real incident automatically demotes the service for re-verification.

### 3.3 Request Execution Tree, Pure Code, and Location Capture

```mermaid
flowchart TD
    REQ["Incoming Request Arrives (Server Root Span Starts)"] --> MW["Middleware Chain Runs Sequentially (crash guard -> timeout -> auth -> tenant -> access check -> idempotency)"]
    MW --> H["Handler Parses & Validates Input (records validation event)"]
    H --> SVC["Business Service Coordinates Operation"]
    SVC --> PURE["Wrappers Call Pure Rules, State Machine & Workflow Steps (emit decision events without SDK inside pure code)"]
    SVC --> TX["Database Unit of Work Opens Transaction"]
    TX --> DB["Repository Executes Query (records SQL template & row count)"]
    TX --> OUT["Outbox Append Stores Follow-Up Event + Trace Context Atomically"]
    SVC --> PORT["Outbound Port Calls External Adapter"]
    PORT --> CACHE["Cache Lookup (records hit or miss event)"]
    PORT --> ATT1["Initial Attempt Fails With Timeout (records single error + stack here)"]
    PORT --> ATT2["Retry Attempt Succeeds (parent adapter records error-recovered event & ends OK)"]
    style ATT1 fill:#fde8e8,stroke:#c53030,color:#742a2a
```

> **Summary:** Internally, wrappers wrap each architectural boundary around pure domain logic so rules and state machines remain clean of tracing imports. Database changes and outbox events commit together, while external retries appear as sibling attempt steps showing both the original timeout and the successful recovery.

- **Pure domain isolation:** Rules, state machines, and workflow step definitions never import tracing SDKs; generated wrappers open the span, record decision events, and guarantee span cleanup on every exit path.
- **Low-cardinality naming:** Span names use static templates (`{METHOD} {route_template}`, `db.{operation} {table}`, `cache.{operation} {key_family}`) without raw URL IDs, SQL parameter values, or full cache keys.
- **Retry & decorator visibility:** Each retry attempt opens its own child span carrying `attempt.number`; non-I/O outcomes (`cache.hit`, `breaker.open`, `bulkhead.rejected`, `retry.budget_exhausted`) emit events on the adapter span.
- **Automatic frame inspection:** The instrumentation wrapper captures caller function, repository-relative file path, and line number once at span start using a fixed internal frame skip depth—builds must retain line tables and must never ship uncommitted changes above development.
- **Source links:** Trace viewers combine `app.build.revision`, `code.file.path`, and `code.line.number` to open the exact source line at that exact revision; generated code also attaches `app.generated_from`.

### 3.4 Single-Origin Error Capture and Propagation

```mermaid
flowchart TD
    FAIL["External Call Fails or Error Constructor Runs"] --> WRAP["Boundary Wrapper Captures Call Stack & Failing Line Once"]
    WRAP --> MARK["Marks Error Object as Already Recorded & Saves Origin Span ID"]
    MARK --> ORIGIN["Deepest Span Writes Single Exception Event + Stack Trace + Failed Status"]
    ORIGIN -->|"Error returns upward"| ADP["Connector Wrapper Sees Recorded Flag (sets Failed Status + Origin Span ID, skips exception)"]
    ADP -->|"Error returns upward"| SVC["Service Wrapper Sees Recorded Flag (sets Failed Status + Origin Span ID, skips exception)"]
    SVC -->|"Error returns upward"| H["Handler Wrapper Sees Recorded Flag (sets Failed Status + Origin Span ID, skips exception)"]
    style ORIGIN fill:#fde8e8,stroke:#c53030,color:#742a2a
```

> **Summary:** Internally, the error object is wrapped at the exact boundary where it originates or enters our code, capturing the stack once and tagging itself as recorded. Every outer wrapper checks that tag as the error unwinds, propagating the failure status and origin pointer upward without duplicating the stack trace.

- **Create & boundary-wrap rules:** Feature code creates errors strictly via library constructors that capture the stack immediately; errors entering from third-party libraries, drivers, or remote calls are wrapped at the first boundary line (`fromExternal`), preserving the external error as inner cause and never overwriting the earliest captured stack.
- **HTTP client-rejection convention:** On client-input rejections, HTTP `SERVER` spans keep status unset per semantic conventions while the rejecting span records `error.type` and `ERROR` status so tail sampling keeps the trace without skewing server-fault SLOs.
- **Panics & swallowed errors:** Recovery middleware and task launchers catch panics, record the full stack on the active span, and mark the root `ERROR`. Empty catches, discarded errors, and logging without returning or recording are blocked by lint.
- **Recovered errors & error index:** Recovered retries/fallbacks leave the failing child marked `ERROR` and emit `error.recovered` on the parent (`OK`). Every error is fingerprinted strictly by error type, origin function, and origin line to track regressions per release without message cardinality noise.

### 3.5 Continuity Across Async Boundaries and Signals

```mermaid
flowchart TD
    TX["Request Transaction Commits Business Change + Outbox Row (saves active Trace Context in row headers)"] -.->|"Polled later by background job"| RELAY["Relay Lifecycle Run (creates own root trace linked to batch rows)"]
    TX -->|"Parent context restored from outbox row"| PUB["Publish Span (hangs directly under original Outbox Append step)"]
    PUB -->|"Injects Trace Context into message headers (never payload)"| BROKER["Message Broker Delivers Message"]
    BROKER -->|"Consumer extracts context from headers"| CON["Consumer Span Continues Same Request Trace"]
    CON --> CH["Downstream Feature Steps Execute Under Original Timeline"]
```

> **Summary:** Internally, trace continuity across queues works by saving the active trace header inside the database outbox row during the original commit, then copying it into message headers when published. Background relay runs link to the batch while individual publish and consumer spans attach directly to the original request tree.

- **Concurrent & messaging propagation:** In-process concurrent work uses `launch` helpers carrying active context (bare language concurrency fails lint). HTTP/RPC and broker messages transmit W3C `traceparent` and `tracestate` in headers/attributes only, never inside business payloads.
- **Batch consumers, webhooks, lifecycles & sagas:** Single-message consumers child off the message context; batch consumers link a batch span to all message contexts with per-message child spans. Webhook inboxes, lifecycle runs, background jobs, sagas, and scheduled retries attach via parent contexts or span links carrying `app.operation.id`, `app.saga.id`, and `correlation_id`.
- **Unified logs, exemplars & profiles:** Every `WARN`, `ERROR`, and lifecycle milestone emits a structured JSON log populated automatically by the logger using constant message templates (`message`) and verified `tenant_id`. Latency/error metric exemplars link strictly to retained traces, and CPU profiles tag slow spans for flame-graph inspection.

### 3.6 Non-Blocking Export, Tail Sampling, and Two-Layer Redaction

```mermaid
flowchart TD
    subgraph APP["Application Process (Non-Blocking Export)"]
        HEAD["Head Sampler Keeps All Spans Active"] --> QUEUE["Bounded Background Batch Queue (returns immediately to caller)"]
        QUEUE -->|"Queue full or collector down"| DROP["Drop & Increment Loss Counter (never block user traffic)"]
        QUEUE -->|"Background stream"| T1
    end
    subgraph T1["Collector Tier (Stateless Routing & Metrics)"]
        RED["Compute Request Rate, Error Rate & Latency Metrics Before Filtering"]
        LB["Hash Trace ID so All Spans of One Request Route to Same Sampling Node"]
    end
    LB --> T2
    subgraph T2["Sampling Tier (Stateful Tail Sampling)"]
        BUF["Hold Trace Spans in Memory Until Wait Timer Expires"]
        BUF --> EVAL{"Inspect Complete Trace"}
        EVAL -->|"Any error span or error kind set"| KEEP["Export to Trace Storage"]
        EVAL -->|"Authorized debug flag or slow duration"| KEEP
        EVAL -->|"Small baseline fraction of normal traffic"| KEEP
        EVAL -->|"Remaining healthy traffic"| DISC["Discard Trace"]
    end
```

> **Summary:** Internally, applications never make sampling decisions or wait on network exports; they push spans into a bounded memory queue and continue serving requests. The first collector layer computes accurate metrics across all traffic and groups spans by Trace ID onto one sampling node, which buffers each trace until it finishes so errors are never dropped.

- **Unbiased metrics & trace affinity:** Tier-1 collectors compute request/error/duration metrics before tail sampling and load-balance by `trace_id` so every span of a trace reaches one Tier-2 instance. Telemetry outages drop queued telemetry and alert via drop counters without ever blocking application requests.
- **Two-layer privacy scrubbing & access:** Every attribute, snapshot, URL, SQL statement, header, and exception message passes the in-process data-class scrubber first and the collector pattern/allow-list scrubber second. Any Layer-2 redaction is an upstream defect. Personal data never appears in metric labels, and telemetry stores enforce team/environment role access and tenant regional data residency.

```mermaid
flowchart LR
    VAL["Raw Attribute, SQL, URL, Header, or Error Text"] --> L1
    subgraph L1["First Scrubber: In-Process Library"]
        CLASS["Check Data Classification Policy"] -->|"Secret"| BLOCK["Drop Value Completely"]
        CLASS -->|"Personal"| HASH["Replace With Keyed Rotating Hash"]
        CLASS -->|"URL / SQL / Headers"| STRIP["Keep Route Template, SQL Parameter Types & Safe Headers Only"]
        CLASS -->|"Exception Message"| SCRUB["Run Same Text Scrubber Before Recording"]
    end
    BLOCK & HASH & STRIP & SCRUB --> L2
    subgraph L2["Second Scrubber: Collector Verification Processor"]
        PAT["Scan Strings for Token, Key & Card Patterns"] --> ALLOW["Drop Any Field Not on Platform Allow-List"]
        ALLOW --> ALERT["Count Every Collector Redaction as an Upstream Leak Bug"]
    end
    ALERT --> SAFE["Privacy-Safe Telemetry Store"]
```

> **Summary:** Internally, every value passes through two independent scrubbers before storage. The in-process scrubber classifies and strips sensitive fields inside the application before serialization, while the collector processor inspects outgoing telemetry—dropping any unapproved or secret-matching fields and counting hits so upstream leaks are caught and fixed.

---

## 4. Proving Completeness, Cost Controls, and AI Guardrails

### 4.1 Automated CI Golden Trees & Real-Failure Error Tests

- **Golden span-tree tests:** Each feature declares its architectural layers and optional branches in `context.yml`; undeclared features fail compliance. End-to-end tests execute real code through the real exporter, collector, and trace store, asserting exact span names, kinds, parent links, and caller line numbers.
- **Error-path fault injection:** For every external port, tests inject real dependency failures (stopped services, real timeouts, real constraint errors) and verify one origin exception with matching stack line, ancestor error pointers without duplicate exceptions, trace retention in the collector, and matching log correlation.

```mermaid
flowchart TD
    INJ["Test Harness Injects Real Port Failure (stopped dependency, timeout, or constraint error)"] --> RUN["Real Application Code Executes With Real Exporter & Test Collector"]
    RUN --> QUERY["Harness Queries Trace Store API & Log Store"]
    QUERY --> CHECK1["Verify Deepest Span Holds One Exception + Stack Line == Span Line"]
    QUERY --> CHECK2["Verify Every Ancestor Marks Failure + Origin Pointer Without Duplicating Exception"]
    QUERY --> CHECK3["Verify Collector Tail-Sampling Kept Trace & Log Shares Trace, Span & Fingerprint"]
    style CHECK1 fill:#fde8e8,stroke:#c53030,color:#742a2a
```

> **Summary:** Internally, error-path verification runs end-to-end against real infrastructure rather than mocks. The test suite injects a genuine dependency fault, waits for export through the real collector, and reads back both the trace store and log record to prove single-origin capture and correlation.

### 4.2 Production Completeness & Sizing Formulas

- **Orphan-span ratio** (catches lost async context; interpret alongside late spans and queue drop counters):

$$
r_{\text{orphan}} = \frac{N_{\text{spans with missing parent}}}{N_{\text{spans}}} \le r_{\text{orphan,max}}
$$

- **Tree completeness ratio** (sampled `full`-detail traces matching the route's declared golden tree):

$$
C = \frac{N_{\text{traces matching golden tree}}}{N_{\text{full traces checked}}} = 1
$$

- **Error capture ratio** (origin spans carrying both `exception.stacktrace` and `code.line.number`; values below `1` indicate an upstream defect):

$$
K = \frac{N_{\text{origin spans with exception.stacktrace and code.line.number}}}{N_{\text{origin spans}}} = 1
$$

- **Late-span ratio** (spans reaching tail sampling after `decision_wait`):

$$
r_{\text{late}} = \frac{N_{\text{late spans}}}{N_{\text{spans}}} \le r_{\text{late,max}}
$$

- **Time to origin** (blind seeded-fault diagnosis drill duration against the declared target):

$$
T_{\text{origin}} = t_{\text{line identified}} - t_{\text{alert}}, \qquad Q_q(T_{\text{origin}}) \le T_{\text{origin,target}}
$$

- **Tail-sampling buffer size** (Little's law sizing `num_traces` to prevent premature trace eviction):

$$
N_{\text{buffer}} \ge \lambda_{\text{traces,peak}} \cdot \text{decision\_wait}
$$

```mermaid
flowchart LR
    APP["App SDK Batch Queue (adds batch export delay)"] -->|"Queue overflow"| DROP1["Span Dropped Before Export (counted as pipeline loss)"]
    APP -->|"Exports batches"| T1["Tier-1 Collector Routes Trace ID to One Tier-2 Instance"]
    T1 -->|"First span starts wait timer"| BUF["In-Memory Trace Buffer (holds active traces during wait window)"]
    BUF -->|"Buffer too small for peak arrival rate x wait time"| EVICT["Early Eviction Before Decision (can silently drop errors)"]
    BUF -->|"Wait timer expires"| DEC{"Evaluate Complete Trace"}
    BUF -->|"Span arrives after timer expired"| LATE["Counted as Late Span (cannot trigger Keep)"]
    DEC -->|"Error, slow, debug, or baseline sample"| STORE["Persisted to Trace Store"]
    DEC -->|"Unmatched healthy trace"| DROP2["Discarded"]
```

> **Summary:** Internally, the Tier-2 collector opens a timer when a trace's first span arrives and holds all spans of that trace in memory until the wait timer expires (covering both trace execution and SDK batch delay). If the buffer fills before the timer fires, traces are evicted prematurely; if spans arrive after the timer fires, they become late spans that cannot save an error trace.

- **Telemetry volume, request overhead, and storage equations:**

$$
V = \lambda \cdot S(d) \cdot \bar{B}_{\text{span}}
$$

$$
\Delta L_q(d) = Q_q(L \mid d) - Q_q(L \mid \text{boundaries})
$$

$$
S_{\text{store}} = \sum_{\text{class}} V \cdot k_{\text{class}} \cdot R_{\text{class}}
$$

### 4.3 Step-Down Rules, Automatic Safety Limits, and AI Guardrails

- **Controlled depth reduction:** Routes only lower detail via configuration after meeting all `step_down_eligibility` checks over the declared observation window, and revert automatically on any new error fingerprint, severe incident, or golden-tree change. Removing an instrumentation layer permanently requires stepping down via config first, confirming completeness and drill targets, editing the wrapper's minimum depth in one central library location, and updating golden trees under two-person review.

```mermaid
flowchart TD
    MON["Continuous Monitor Tracks Telemetry Byte Rate & Instrumentation Latency Overhead"] -->|"Ceiling exceeded past breach window"| STEP["Config Controller Pushes One-Level Step-Down for Overloaded Routes Only"]
    STEP --> KEEP["Wrapper Continues Forcing Error Stacks, Code Location, Redaction & Error Retention"]
    STEP --> STAMP["Root Span Records Reduced Detail Level & Audit Log Records Change"]
    STEP --> ALERT["Owner Alerted With Measured Values & Affected Routes"]
    MON -->|"Both metrics stay below ceilings through recovery window"| RESTORE["Config Controller Automatically Restores Previous Detail Level"]
```

> **Summary:** Internally, a background control loop compares live telemetry volume and latency overhead against service ceilings. Sustained breaches push an automatic configuration downgrade only to overloaded routes while keeping core error and privacy safeguards untouched, then auto-restore detail once metrics stabilize.

```mermaid
stateDiagram-v2
    [*] --> Full_Detail: Default startup state
    Full_Detail --> Layer_Detail: Stability proven + cost justification OR safety ceiling breached
    Layer_Detail --> Boundary_Detail: Stability proven + cost justification OR safety ceiling breached
    Boundary_Detail --> Layer_Detail: Sustained recovery below safety ceilings
    Layer_Detail --> Full_Detail: Recovery OR new error fingerprint / incident / tree change
    Boundary_Detail --> Full_Detail: New error fingerprint / incident / tree change
```

> **Summary:** Internally, detail reduction is reversible state-driven configuration: routes only step down after proving completeness and stability (or when a safety brake fires), and any new error fingerprint, incident, or structural change automatically resets the route to Full Detail.

```mermaid
flowchart LR
    DEV["Feature Code (written by human or AI agent)"] -->|"Allowed API only"| LIB["Shared Instrumentation Library"]
    subgraph LIB_INTERNAL["Library Internals"]
        LIB --> FRAME["Inspects Caller Stack Frame Automatically"]
        LIB --> CTX["Carries Context Across Tasks & Errors"]
        LIB --> SCRUB["Enforces Data-Class Redaction & Template Names"]
    end
    LIB_INTERNAL --> SDK["Underlying Tracing SDK & Exporter"]
    CI["CI Gates & Linters"] -->|"Blocks direct SDK imports, swallowed errors, bare concurrency & missing golden-tree updates"| DEV
```

> **Summary:** Internally, all telemetry complexity lives inside a single shared library so feature code never touches raw tracing SDKs. The library automatically inspects caller frames, propagates context across async tasks, and enforces privacy redaction, while CI gates reject any code change that bypasses the library or omits golden-tree and error-path tests.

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

$$
\begin{aligned}
\Pr[\text{error trace lost}] &\le \Pr[A > \text{decision\_wait}] + \Pr[\text{error span dropped}] \le (1 - q) + r_{\text{drop}} \\
\text{decision\_wait} &\ge Q_q(A), \qquad A \le D_{\text{trace}} + t_{\text{export}}
\end{aligned}
$$

**Proof.** A trace is lost only if its error span arrives after `decision_wait` or is dropped in transit; the first occurs with probability at most $1 - q$, the second with probability at most $r_{\text{drop}}$, and the union bound adds them. Because $A$ includes both trace duration $D_{\text{trace}}$ and SDK batch export delay $t_{\text{export}}$, `decision_wait` must cover their combined quantile; late-span ratio $r_{\text{late}}$ measures the first term and dropped-span counters measure the second.
