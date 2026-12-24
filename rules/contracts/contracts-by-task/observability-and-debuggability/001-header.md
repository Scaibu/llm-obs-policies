# Observability and Debuggability Contract

Nov 30, 2026 · @Chief

## Header and Scope

This contract makes every request, message, and background run produce a complete, navigable runtime tree: every layer recorded as a span, every span tagged with the exact function, file, line, and build revision that produced it, and every error stamped where it started with its full call stack.

```yaml
contract_metadata:
  agent_role: "Observability and Debuggability Enforcer"
  trigger:
    - ON_FEATURE_CREATION
    - ON_API_CREATION
    - ON_SERVICE_CREATION
    - ON_CODEGEN
    - ON_OBSERVABILITY_AUDIT
  scope:
    - traces
    - span_trees
    - code_location
    - error_capture
    - span_events
    - structured_logs
    - metric_exemplars
    - cpu_span_profiles
    - export_pipeline
  enforcement_mode: "Strict: mandatory rules block merge and deploy; no optional recommendations"
  default_detail_level: "full (lowered later by configuration only)"
```

**Priority order of this contract:** safety first, debuggability second, performance third. Detail is maximal by default and reduced later only through runtime configuration, without touching feature code.

### Core Observability Requirements

#### Definitions
- **Source Location & Build Stamp:** Every recorded execution step carries its function name, repository-relative file path, caller line number, and immutable source-control revision so investigators locate the exact executing code directly from trace views.
- **Full Execution Depth:** Requests default to full detail—recording middleware, handlers, validation, business services, pure-code wrappers, database queries, outbox writes, cache checks, and external retry attempts—while keeping pure business logic isolated from telemetry SDK imports via generated wrappers.
- **Single-Origin Error Capture:** Failures record an exception event and full stack trace once at the deepest span where the failure originated or entered from an external dependency; outer spans mark failure and reference that origin span without duplicating stack traces.
- **Sanitized Inputs & Decision Events:** At full detail, business decisions, state transitions, and privacy-filtered input summaries are attached as span events so engineers see why a branch failed without exposing secrets or unhashed personal identifiers.
- **Async & Verified Tenant Continuity:** Trace context travels inside database outbox headers and message headers (never business payloads) while tenant identity comes strictly from verified authentication claims, keeping synchronous and asynchronous steps linked under one trace.
- **Error-Preserving Tail Sampling:** Applications export all spans asynchronously; collectors wait until a request completes and retain every error, rejection (`error.type` set even when server status remains unset on client rejections), slow path, and authorized debug trace.
- **Automated Completeness Proof:** Expected span trees declared per feature are verified continuously against real infrastructure in CI and monitored in production alongside blind fault-injection drills.

#### Data Model (`yaml`)
```yaml
core_observability_contract:
  source_location_fields:
    - code.function.name
    - code.file.path
    - code.line.number
    - app.build.revision
  execution_depth_levels:
    - disabled
    - boundaries
    - layers
    - full
  error_origin_fields:
    - error.type
    - app.error.origin_span_id
    - app.error.fingerprint
    - exception.type
    - exception.message
    - exception.stacktrace
  privacy_data_classes:
    - public
    - internal
    - personal_keyed_hash
    - secret_excluded
  tenant_identity_source: "verified_authentication_principal_only"
  diagnostic_response_echo_headers:
    - X-Trace-Id
    - X-Tenant-Id
  tail_sampling_keep_reasons:
    - error_status
    - error_type_set
    - authorized_debug_flag
    - latency_budget_exceeded
    - baseline_sample
  completeness_verification:
    ci_golden_trees: required
    injected_port_error_tests: required
    blind_time_to_origin_drill: required
```

#### Technical Mechanics
- `[OBS-001.01]` Incident diagnosis happens inside traces rather than by scanning repositories; every span points directly to the function, file, caller line, and build revision that executed it.
- `[OBS-001.02]` Pure rules, state machines, and workflow step definitions never import tracing SDKs (Structure Contract OT-01); instrumentation wrappers generated around them open the span, attach decision events, and close the span cleanly.
- Verified tenant identity populates `tenant.id` on spans and logs; `X-Tenant-Id` is echoed only in diagnostic responses and is never trusted as an identity input.
- On client-input rejections, HTTP server spans follow semantic conventions by leaving server span status unset while the rejecting span records `error.type` and error status, ensuring tail sampling retains the trace without inflating server-fault SLO counts.

---

## Diagnostic Signals and Scope

`[OBS-001.03]` A span tree shows only code wrapped with spans. Reaching the exact failing line, inputs, and running code version without reading source repositories requires joining five signals on shared trace and step identifiers.

### Diagnostic Signals

#### Definitions
- **Span Tree:** The parent-child execution timeline showing which steps ran, in what order, and how long each step took.
- **Code Location Attributes:** The exact function name, repository-relative file path, starting line number, and build revision attached to each span.
- **Exception at Origin:** The single exception event (with error type, scrubbed message, full call stack, and top-frame failing line) stamped on the deepest span where failure occurred.
- **Span Events & Snapshots:** Structured event records capturing validation results, rule matches, state transitions, retry attempts, and privacy-filtered input/output summaries.
- **Span Profiles:** Periodic CPU stack samples tagged with the active step identifier to show where execution time was spent inside slow steps.

#### Data Model (`yaml`)
```yaml
diagnostic_signal_bundle:
  shared_keys:
    trace_id: hex_identifier
    span_id: hex_identifier
  signals:
    span_tree:
      captures: [execution_order, parent_child_hierarchy, step_duration]
      source: instrumentation_wrappers_at_declared_layers
    code_location_attributes:
      captures: [code.function.name, code.file.path, code.line.number, app.build.revision]
      source: caller_frame_inspection_and_build_pipeline
    exception_at_origin:
      captures: [exception.type, exception.message, exception.stacktrace, error.type, app.error.origin_span_id]
      source: error_constructor_and_boundary_wrapper
    span_events_and_snapshots:
      captures: [decision_events, retry_events, sanitized_value_snapshots]
      source: role_wrappers_and_data_class_scrubber
    span_profiles:
      captures: [cpu_call_stacks_tagged_by_span_id]
      source: continuous_runtime_cpu_profiler
```

#### Technical Mechanics
- **Start line versus failing line:** A span's `code.line.number` marks where that span began; the exact line that threw or returned an error comes from the top application frame of `exception.stacktrace` at the error's origin span.
- `[OBS-001.04]` **Visibility below instrumented layers:** Uninstrumented private helpers inside a single function do not generate spans during healthy execution; they appear automatically in `exception.stacktrace` if they fail and in CPU span profiles if they run long enough to be sampled.
- **Profiler sampling interval:** Continuous CPU profilers sample periodically (`profiler_sampling_interval`), so spans shorter than the profiler's `minimum_observable_span_duration` are not captured in CPU profiles (profiler vendor documentation recommends linking profiles primarily for slower spans).
- `[OBS-001.05]` **Zero dropped error traces:** A dropped trace explains nothing; the tail-sampling pipeline must retain every trace carrying an error or `error.type`.

### Diagnosis Path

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

### Scope of the Guarantee (OB-06, MUST)

```mermaid
flowchart TD
    CALL["Function Executes Inside a Request"] --> CHECK{"Is it a major layer, external I/O call, branching decision, slow step, or unbounded loop?"}
    CHECK -->|"Yes"| WRAP["Wrapper Opens Dedicated Step (records start time, source line, build version & outcome)"]
    CHECK -->|"No (small internal helper)"| STAY["Runs Inside Caller's Existing Step (zero extra span overhead)"]
    STAY -->|"If helper throws an error"| STACK["Captured Inside Error Call Stack (exact failing line preserved)"]
    STAY -->|"If helper consumes CPU time"| PROF["Captured by Periodic CPU Profiler (linked to caller's Step ID)"]
```

> **Summary:** Internally, the wrapper only opens a new timeline step at architectural boundaries, external calls, key business decisions, or slow/unbounded work. Smaller private helpers avoid span overhead during normal traffic and still appear via stack traces if they fail or via CPU profile samples if they run slowly.

- **Rule for internal helper spans:** A function outside declared feature layers creates its own span through the instrumentation library when it calls anything outside the process (database, cache, broker, network, file system, external service), can exceed the declared `obs.span_threshold` latency parameter, makes an outcome-changing business decision, or loops over an input without a declared upper bound. Deliberate omissions require a recorded exception and reason in `context.yml`.

---

## Debug Depth Levels

Detail is governed by runtime configuration rather than code edits. Every wrapper reads the active depth from process memory and emits or skips non-error spans accordingly.

### Depth Levels (OB-01, MUST)

#### Definitions
- **Disabled (`disabled`):** Records only the top-level ingress span for local benchmarking; forbidden in production.
- **Boundaries (`boundaries`):** Records ingress, business service entrypoint, and every outbound I/O call (database, cache, broker, HTTP, external vendors) along with code locations and origin errors; intended only for mature, high-volume routes after stability proof.
- **Layers (`layers`):** Adds middleware steps, routers, handlers, schema validation, rules, state machines, workflow steps, ports, adapters, individual retry attempts, and decision events; standard reduced production tier once proven stable.
- **Full (`full`):** Default production depth; adds lifecycle runs, outbox/inbox steps, cache lookups, SQL statement templates, sanitized value snapshots, and linked CPU span profiles.

#### Data Model (`yaml`)
```yaml
debug_depth_levels:
  disabled:
    spans_created: [ingress_only]
    extra_detail: []
    allowed_environments: [local_benchmark_only]
  boundaries:
    spans_created: [ingress, service_operation, all_outbound_io_calls]
    extra_detail: [code_location, origin_exceptions]
    intended_use: stable_high_volume_routes_after_proof
  layers:
    spans_created: [boundaries_spans, middleware, router, handler, schema, rules, machine, workflow_steps, ports, adapters, retry_attempts]
    extra_detail: [code_location, origin_exceptions, rule_decision_events, state_transition_events]
    intended_use: reduced_production_tier_after_proof
  full:
    spans_created: [layers_spans, lifecycle_runs, outbox_and_inbox_steps, cache_lookups, individual_queries]
    extra_detail: [code_location, origin_exceptions, decision_events, sanitized_value_snapshots, linked_cpu_profiles]
    intended_use: default_for_all_services
```

#### Technical Mechanics
- `[OBS-001.06]` `disabled` depth is prohibited in production environments.
- `[OBS-001.07]` At every active level (including `boundaries` and `layers`), exceptions are still captured once at origin with full stack traces and every error trace is retained by tail sampling; lowering detail never degrades error capture.

### Depth Precedence and Configuration (OB-02 to OB-05, MUST)

```mermaid
flowchart TD
    CFG["Central Config Service"] -->|"Pushes updates asynchronously (never called mid-request)"| MEM["Local In-Memory Config Cache Inside Each Service Instance"]
    CFG -.->|"If unreachable"| FALLBACK["Keep Last-Known Level (or Full Detail on fresh start)"]
    REQ["Incoming Request Arrives"] --> RESOLVE["Single In-Memory Priority Check: Authorized Debug Flag -> Customer -> Endpoint -> Service -> Platform Default"]
    RESOLVE --> STAMP["Stamp Active Detail Level onto Root Record & Propagate via Trace Header"]
    STAMP --> WRAP["Each Layer Wrapper Compares Active Level Against Its Minimum Threshold in Memory"]
```

> **Summary:** Internally, configuration updates are pushed asynchronously to each service instance's memory so checking the detail level costs one fast memory read per step and never slows requests. The most specific active override wins and travels inside the trace header so downstream services honor it too.

- **OB-02 Precedence:** The most specific scope wins (`authorized_request_debug_flag > tenant > route_or_consumer > service > global_default`). Unauthorized or unauthenticated debug flags are ignored and logged; the active level is recorded on the root span (`debug.depth`).
- **OB-03 / `[OBS-001.08]` Single instrumentation library:** Feature code calls only `src/infra/observability/instrument` and never imports tracing SDKs directly. Each wrapper stores its minimum depth threshold and acts as a pass-through error carrier below that threshold.
- **OB-04 Zero request-path config I/O:** Depth checks perform one in-memory read per wrapper call; configuration is pushed asynchronously and never fetched synchronously during request handling.
- **OB-05 Fail-safe default:** If the configuration service is unreachable, instances retain their last-known depth; fresh instances with no configuration start at `full` detail.

### Proven Readiness Status (OB-07, MUST)

```mermaid
flowchart TD
    NI["Not Connected (service writes no standard trace data)"] -->|"Integrate shared wrapper + pass automated structure tests in CI"| INST["Connected & Tested (every expected layer appears in test traces)"]
    INST -->|"Run blind fault drill: inject real faults in logic & external dependency"| DRILL["Unfamiliar Engineer Investigates Using Only Trace, Logs & Profile"]
    DRILL -->|"Correct failing line found within target time & zero gaps"| PROV["Proven Status Granted in Service Registry"]
    PROV -->|"Golden tree changes, library upgrades, or an incident cannot be traced"| INST
```

> **Summary:** Internally, services track an explicit readiness state in the registry. Passing automated trace-structure tests only earns Tested status; Proven status requires passing a blind failure drill, and any structural change or untraceable real incident automatically demotes the service for re-verification.

- Only services marked `PROVEN` may be described as fully traceable; `PROVEN` status requires passing a blind fault drill (failures seeded in both a declared layer and an external dependency, diagnosed within the declared `time_to_origin_target` using only traces, events, logs, and profiles, with zero orphan spans or missing error stacks). Any golden-tree change, instrumentation library upgrade, or untraceable production incident reverts status to `INSTRUMENTED` until the drill passes again.

---

## Complete Span Tree and Naming

At `full` detail, every structural layer, outbound dependency call, and retry attempt emits one span under its true parent.

### Request Execution Tree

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

### Span Naming and Kinds (OB-10, MUST)

#### Definitions
- **Span Name Template:** A low-cardinality structural label identifying the operation without embedding variable IDs or user inputs.
- **Span Kind:** The OpenTelemetry role classification (`SERVER` for inbound requests, `CONSUMER` for queue message processing, `PRODUCER` for queue publishing, `CLIENT` for outbound calls, and `INTERNAL` for in-process layers).

#### Data Model (`yaml`)
```yaml
span_naming_rules:
  http_ingress:
    template: "{METHOD} {route_template}"
    kind: SERVER
    forbidden: "raw URL paths containing entity identifiers"
  message_consumer:
    template: "process {topic_or_queue}"
    kind: CONSUMER
  middleware_step:
    template: "middleware.{step_name}"
    kind: INTERNAL
  feature_layer:
    template: "{feature}.{role}.{operation}"
    kind: INTERNAL
  database_call:
    template: "db.{operation} {table}"
    kind: CLIENT
    recorded_statement: "parameterized statement template only, never raw parameter values"
  cache_call:
    template: "cache.{operation} {key_family}"
    kind: CLIENT
    forbidden: "full instance cache keys containing identifiers"
  broker_publish:
    template: "publish {topic}"
    kind: PRODUCER
  outbound_http_or_vendor:
    template: "{METHOD} {vendor} {operation}"
    kind: CLIENT
    retry_structure: "one child span per individual attempt"
  lifecycle_iteration:
    template: "{feature}.lifecycle.{name}.run"
    kind: INTERNAL
    parenting: "root span linked to processed batch items"
```

#### Technical Mechanics
- `[OBS-001.09]` HTTP ingress spans use low-cardinality route templates rather than raw paths containing unique identifiers.
- `[OBS-001.10]` Database spans record parameterized SQL templates without parameter values.
- `[OBS-001.11]` Cache spans record key families without unique entity identifiers; non-secret identifiers belong in span attributes, and personal data is excluded or hashed.
- `[OBS-001.12]` **OB-11 Pure code wrapping:** Rules, state machines, and workflow step definitions contain zero tracing imports (Structure Contract OT-01); wrappers generated from `context.yml` open the span, emit decision events, and close it.
- **OB-12 Retries & decorators:** Each retry attempt is a child span carrying `attempt.number`; non-I/O decorator outcomes (`cache.hit`, `breaker.open`, `bulkhead.rejected`, `retry.budget_exhausted`) emit span events on the adapter span.
- **OB-13 Completeness:** Wrappers guarantee span closure in cleanup blocks on all exit paths and inherit active context so no orphan root spans are created.

---

## Code Location on Every Span

Every span identifies the function, file, source line, and build revision that created it so trace viewers link straight to exact source lines.

### Location Attributes (OB-20, MUST)

#### Definitions
- **Caller Code Attributes:** Per-span attributes (`code.function.name`, `code.file.path`, `code.line.number`) identifying the exact call site that started the span.
- **Build & Role Resource Attributes:** Startup and wrapper attributes (`service.name`, `service.version`, `app.build.revision`, `app.feature`, `app.role`) binding runtime telemetry to a reproducible release revision and architectural role.

#### Data Model (`yaml`)
```yaml
code_location_schema:
  per_span_attributes:
    code.function.name:
      value: "fully qualified function or method name without arguments"
      standard: "OpenTelemetry stable code semantic conventions"
    code.file.path:
      value: "file path relative to repository root, never build-machine absolute path"
      standard: "OpenTelemetry stable code semantic conventions"
    code.line.number:
      value: "source line number of the wrapper call that started the span"
      policy: "mandatory on every span"
    app.feature:
      value: "declared feature name"
    app.role:
      value: "declared architectural role identifier"
  resource_attributes:
    service.name: "deployed service identifier"
    service.version: "released semantic version"
    app.build.revision: "immutable source-control commit revision set at build time"
  forbidden_legacy_attributes:
    - code.function
    - code.filepath
    - code.lineno
    - code.namespace
```

#### Technical Mechanics
- `[OBS-001.13]` File paths must be repository-relative, never build-machine absolute paths.
- `[OBS-001.14]` Deprecated OpenTelemetry code attribute names (`code.function`, `code.filepath`, `code.lineno`, `code.namespace`) are forbidden and rejected by CI lint.
- **OB-21 / `[OBS-001.15]` / `[OBS-001.16]` Automatic frame inspection:** Wrappers capture caller frames once at span start using the runtime's stack inspection API with a fixed internal skip depth—feature code never passes line numbers manually, and release builds must retain line tables.
- **OB-22 Source linking & reproducible builds:** Trace viewers construct clickable code-host links from `app.build.revision`, `code.file.path`, and `code.line.number`; builds with uncommitted changes are blocked above development, and generated code records both its generated line and `app.generated_from`.
