## Error Capture at the Line of Origin

An error is recorded once with its full call stack on the deepest span where it originated or entered from an external call. Every outer span it passes through marks itself failed and points back to that single origin span without duplicating the exception event.

### Record Once at Origin and Propagate Upward (OB-30, OB-31, MUST)

#### Definitions
- **Origin Span:** The deepest span in the request tree where an error was constructed inside our code or first returned from an external library, driver, or remote service.
- **Ancestor Error Flagging:** Marking outer spans (`status: ERROR`, `error.type`, and `app.error.origin_span_id`) without writing duplicate exception events.
- **Boundary Error Wrapping:** Catching raw errors from third-party libraries or drivers at the first receiving line of our code so the stack trace starts at our boundary line while preserving the external error as the inner cause.

#### Data Model (`yaml`)
```yaml
origin_exception_event:
  required_attributes:
    exception.type: string
    exception.message: string_redacted
    exception.stacktrace: full_captured_stack
    code.function.name: top_stack_frame_function
    code.file.path: top_stack_frame_file
    code.line.number: top_stack_frame_line
  origin_span_fields:
    status: ERROR
    error.type: enum [validation, rejected, denied, not_found, conflict, throttled, unavailable, credential, unknown, internal]
    app.error.fingerprint: sha_hash_of_error_type_function_and_line
  ancestor_span_fields:
    status: ERROR_unless_http_server_client_rejection
    error.type: copied_from_origin
    app.error.origin_span_id: origin_span_id
    duplicate_exception_event: forbidden
```

#### Technical Mechanics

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

- `[OBS-002.01]` Once recorded, the instrumentation library tags the error object so ancestor wrappers set `ERROR` status, `error.type`, and `app.error.origin_span_id` without emitting a second exception event. On HTTP `SERVER` spans answering client rejections, status stays unset per OpenTelemetry HTTP conventions while `error.type` remains set for searchability and tail sampling.
- **OB-32 / `[OBS-002.02]` / `[OBS-002.03]` Stack preservation:** Feature code creates errors solely via instrumentation library constructors; bare language error constructors are forbidden. External library errors are wrapped at the boundary (`fromExternal`), preserving the external error as cause and never overwriting the earliest captured stack on subsequent wraps. Unwrapped exceptions without a library-captured stack drop the production error-capture ratio below `1` and surface the missing wrapper.
- **OB-33 & OB-34 Panics & swallowed errors:** Recovery middleware and concurrent task launchers catch panics/uncaught exceptions, record the full stack on the active span, mark the root span `ERROR`, and execute declared crash/response behavior. Empty catches, discarded error variables, and logging without returning or recording are forbidden and blocked by lint.
- **OB-35 Recovered errors:** When a retry succeeds or fallback handles an error, the failing child keeps `ERROR` status while the parent emits an `error.recovered` event referencing `origin_span_id` and finishes `OK`.

### Error Classification, Logging Severity, and Error Index (OB-36, OB-37, MUST)

#### Definitions
- **Client-Fault Outcomes (`WARN`):** Expected caller rejections, missing resources, concurrency conflicts, and rate limits where the span failed at origin (`ERROR`) and logs record `WARN`.
- **System & Unknown Faults (`ERROR`):** Dependency outages, credential failures, unresolved outcomes, panics, and internal bugs logged at `ERROR`.
- **Error Fingerprint:** A stable hash built exclusively from `error.type`, origin `code.function.name`, and origin `code.line.number` (never variable error messages) to group identical incidents across releases.

#### Data Model (`yaml`)
```yaml
error_classification_map:
  validation:
    log_level: WARN
    origin_span_status: ERROR
    http_outcome_category: client_validation_or_unprocessable_input
  rejected:
    log_level: WARN
    origin_span_status: ERROR
    http_outcome_category: business_rule_refusal
  denied:
    log_level: WARN
    origin_span_status: ERROR
    http_outcome_category: unauthenticated_or_forbidden
  not_found:
    log_level: WARN
    origin_span_status: ERROR
    http_outcome_category: resource_missing
  conflict:
    log_level: WARN
    origin_span_status: ERROR
    http_outcome_category: version_or_fencing_conflict
    extra_context: [current_version_or_token, expected_version_or_token]
  throttled:
    log_level: WARN
    origin_span_status: ERROR
    http_outcome_category: rate_limit_exceeded
  unavailable:
    log_level: ERROR
    origin_span_status: ERROR
    http_outcome_category: dependency_unavailable_or_gateway_timeout
  credential:
    log_level: ERROR
    origin_span_status: ERROR
    http_outcome_category: upstream_credential_failure
  unknown:
    log_level: ERROR
    origin_span_status: ERROR
    http_outcome_category: accepted_pending_resolution
  internal:
    log_level: ERROR
    origin_span_status: ERROR
    http_outcome_category: internal_server_fault_or_panic
```

#### Technical Mechanics
- Every error carries `app.error.fingerprint` indexed with first-seen timestamp, last-seen timestamp, occurrence count, affected tenant count (never raw tenant lists on aggregate error index entries), build revisions, and sample trace links so teams immediately detect regressions introduced by a release.

---

## Span Events and Value Snapshots

`[OBS-002.04]` At `layers` detail and above, key decisions and state transitions emit structured span events; at `full` detail, sanitized value snapshots attach input/output context without exposing sensitive data.

### Span Event Catalogue (OB-40, MUST)

#### Definitions
- **Span Event:** A timestamped structured annotation attached to an active span describing a discrete decision, state change, cache outcome, or retry transition.

#### Data Model (`yaml`)
```yaml
span_event_catalogue:
  validation.result:
    emitted_by: schema_wrapper
    attributes: [outcome, failing_field_names_only]
  rule.decision:
    emitted_by: rules_wrapper
    attributes: [rule.table, rule.id, decision, deny_override_applied]
  state.transition:
    emitted_by: machine_wrapper
    attributes: [from_state, to_state, event, guard_result, version_before, version_after]
  workflow.step:
    emitted_by: workflow_wrapper
    attributes: [step_id, outcome, compensation_planned]
  cache.lookup:
    emitted_by: cache_wrapper
    attributes: [key_family, outcome_hit_miss_tombstone, entry_version]
  retry.scheduled:
    emitted_by: retry_decorator
    attributes: [attempt_number, delay_duration, reason_error_type]
  breaker.state:
    emitted_by: circuit_breaker_decorator
    attributes: [state, failure_ratio, window_size]
  idempotency.check:
    emitted_by: idempotency_middleware
    attributes: [outcome_new_replay_mismatch]
  outbox.appended:
    emitted_by: outbox_writer
    attributes: [event_type, event_id]
  error.recovered:
    emitted_by: handling_parent_span
    attributes: [origin_span_id, recovery_kind]
```

#### Technical Mechanics
- Emitted events flow through the in-process attribute scrubber before serialization so disallowed fields or raw personal data never leave the service.

### Value Snapshots at Full Detail (OB-41, OB-42, MUST)

#### Definitions
- **Snapshot Point:** A predefined boundary (handler input, rule inputs, entity pre-transition state, external port call summary, or repository query summary) where `snapshot.<point>` records bounded execution values.
- **Data-Class Filtering:** Mandatory redaction rules (`public`, `internal`, `personal`, `secret`) applied to every snapshot field prior to export.

#### Data Model (`yaml`)
```yaml
snapshot_specification:
  snapshot_points:
    handler: "typed validated input summary, never raw HTTP request body"
    rules: "specific input fields evaluated by the matched rule"
    machine: "entity state and version immediately before transition"
    port_call: "request shape and response summary: status, size, count, error kind"
    repository: "SQL statement template, parameter types, parameter count, rows affected"
  data_class_handling:
    public: "plain value truncated to declared attribute length limit"
    internal: "plain value truncated to declared attribute length limit"
    personal: "keyed HMAC hash with rotating key for correlation without readability"
    secret: "excluded completely, never hashed or emitted"
```

#### Technical Mechanics
- `[OBS-002.05]` Personal identifiers are hashed with a rotating keyed HMAC so identical values correlate across a trace without becoming readable in storage.
- `[OBS-002.06]` Secret values are stripped unconditionally and never appear even in hashed form.
- `[OBS-002.07]` Snapshots never include full payloads or unbounded collections; they record counts and up to a declared limit of non-personal identifiers, emitting `snapshot.truncated` if SDK attribute/event caps are reached. Snapshots run only at `full` detail or when an authorized per-request debug flag is active.

---

## Continuity Across Async Boundaries

A request that writes an outbox event, relays it to a broker, and executes downstream consumers stays connected in one navigable trace.

### Propagation and Outbox Rules (OB-50 to OB-54, MUST)

- **OB-50 Propagation:** Concurrent tasks inside a request launch strictly via instrumentation helpers (`launch`) that copy active context; bare concurrency primitives lose parent context and fail lint. HTTP/RPC clients inject and servers extract W3C `traceparent` and `tracestate`. `[OBS-002.08]` Messages carry trace context in headers/attributes only, never inside business payloads.

```mermaid
flowchart TD
    TX["Request Transaction Commits Business Change + Outbox Row (saves active Trace Context in row headers)"] -.->|"Polled later by background job"| RELAY["Relay Lifecycle Run (creates own root trace linked to batch rows)"]
    TX -->|"Parent context restored from outbox row"| PUB["Publish Span (hangs directly under original Outbox Append step)"]
    PUB -->|"Injects Trace Context into message headers (never payload)"| BROKER["Message Broker Delivers Message"]
    BROKER -->|"Consumer extracts context from headers"| CON["Consumer Span Continues Same Request Trace"]
    CON --> CH["Downstream Feature Steps Execute Under Original Timeline"]
```

> **Summary:** Internally, trace continuity across queues works by saving the active trace header inside the database outbox row during the original commit, then copying it into message headers when published. Background relay runs link to the batch while individual publish and consumer spans attach directly to the original request tree.

- **OB-51 Outbox & Broker:** Single-message consumers make their processing span a child of the message's header context. Batch consumers create one batch span linked to every message context plus one child span per message parented to that message's context.
- **OB-52 Inbox, Webhooks & Lifecycles:** Webhook ingress persists span context in the inbox row for worker continuation. Scheduled lifecycle runs create root spans named `{feature}.lifecycle.{name}.run` linked to processed rows with child spans per item. Triggered background jobs link back to the triggering span and record `app.operation.id`.
- **OB-53 Sagas:** Long-running multi-step sagas run each step as its own linked trace stamped with `app.saga.id`, `app.saga.step`, and `correlation_id`.
- **OB-54 Scheduled Retries:** Asynchronous retries start a new trace linked to the failed attempt span sharing `app.operation.id`, whereas in-request retries stay sibling attempt spans in the original tree.

---

## Logs, Metrics, and Span Profiles

Every structured log, metric exemplar, and CPU profile sample carries trace and span identifiers so investigators pivot seamlessly across signals.

### Unified Log Schema and Signal Rules (OB-60 to OB-63, MUST)

- `[OBS-002.09]` All fields in the structured log schema are populated automatically from active context by the instrumentation logger, never constructed manually:

```json
{
  "timestamp": "<RFC 3339 UTC>",
  "level": "<DEBUG | INFO | WARN | ERROR>",
  "service": "<service.name>",
  "service_version": "<service.version>",
  "build_revision": "<app.build.revision>",
  "message": "<constant message template>",
  "trace_id": "<32 hex>",
  "span_id": "<16 hex>",
  "tenant_id": "<from verified identity>",
  "code": { "function": "<code.function.name>", "file": "<code.file.path>", "line": "<code.line.number>" },
  "error": { "type": "<error.type>", "fingerprint": "<app.error.fingerprint>", "origin_span_id": "<span id>" },
  "attributes": { "<redacted per policy>": "<value>" }
}
```

- `[OBS-002.10]` `message` uses constant templates (variables belong in `attributes`). `tenant_id` derives strictly from verified principal claims (`X-Tenant-Id` is never trusted as identity input). Responses echo `X-Trace-Id`, and log viewers configure derived trace-ID links.
- `[OBS-002.11]` **OB-61 Logs vs spans:** Structured logs emit on every `WARN`, `ERROR`, and lifecycle milestone; routine `full`-depth progress lives in span events to bound log volume. Unstructured stdout/print calls are forbidden.
- **OB-62 Exemplars:** Latency histograms and error counters attach exemplars pointing solely to traces retained by tail sampling.
- **OB-63 / `[OBS-002.12]` Span profiles:** Continuous CPU profiles carry active span labels so slow spans open matching flame graphs ([Grafana Pyroscope span profiles](https://grafana.com/docs/pyroscope/v2.2.x/configure-client/trace-span-profiles.md)). Profiles identify where CPU time went on slower spans and never replace error capture.

---

## Export Pipeline and Tail Sampling

`[OBS-002.13]` Applications export every span asynchronously without blocking user traffic; collectors compute metrics on all spans first, group traces by ID, and apply tail sampling after traces complete.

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

### Pipeline Rules and Collector Configuration (OB-70 to OB-74, MUST)

- **OB-70 Same collector per trace:** Tier-1 load balancing routes by `trace_id` so every span of a trace reaches the exact same Tier-2 tail-sampling instance ([OpenTelemetry tail sampling processor](https://pkg.go.dev/github.com/open-telemetry/opentelemetry-collector-contrib/processor/tailsamplingprocessor), [tail-sampling routing guide](https://dzone.com/articles/tail-based-opentelemetry-collector-sampling)).
- **OB-71 Metrics before sampling:** Request rate, error rate, and duration metrics compute at Tier-1 across all spans to prevent tail-sampling error bias ([Dynatrace sampling guidance](https://docs.dynatrace.com/managed/ingest-from/opentelemetry/collector/use-cases/sampling)).
- **OB-72 Measured wait window:** `decision_wait` is sized at or above the measured trace-duration quantile plus the SDK export-batch delay quantile for connected services.
- **OB-73 Non-blocking telemetry:** Exports run asynchronously over OTLP gRPC or HTTP with bounded memory; backend outages drop telemetry, increment monitored drop counters, and raise alerts without slowing or failing application requests.
- **OB-74 Class retention:** Error and debug traces retain longer than baseline samples per declared retention policies and data-residency rules.

```yaml
# Illustrative Tier-2 collector tail-sampling structure (all thresholds come from declared parameters)
processors:
  tail_sampling:
    decision_wait: <declared_from_measured_duration_plus_export_delay>
    num_traces: <declared_from_peak_rate_times_decision_wait>
    expected_new_traces_per_sec: <measured>
    policies:
      - { name: errors,      type: status_code,      status_code: { status_codes: [ERROR] } }
      - { name: error-type,  type: string_attribute, string_attribute: { key: error.type, values: [".+"], enabled_regex_matching: true } }
      - { name: debug,       type: string_attribute, string_attribute: { key: debug.depth, values: [full] } }
      - { name: slow,        type: latency,          latency: { threshold_ms: <route_latency_budget> } }
      - { name: baseline,    type: probabilistic,    probabilistic: { sampling_percentage: <declared> } }
```

---

## Telemetry Safety and Privacy

Maximum runtime detail is permitted only because sensitive data is filtered twice before persistence and telemetry stores follow strict access and residency controls.

### Two-Layer Redaction, Limits, and Access (OB-80 to OB-82, MUST)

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

- **OB-80 Two redaction layers:** Any redaction caught at Layer 2 in the collector is an S2 defect in the emitting service.
- **OB-81 Limits & cardinality:** SDK span attribute, value length, event, and link limits are bounded by volume budgets with truncation counters enabled. Span names, metric labels, and log templates remain low-cardinality. `[OBS-002.14]` Personal identifiers never appear as metric labels.
- **OB-82 Access & residency:** Telemetry stores enforce per-team, per-environment audited role access, honor tenant regional data residency, audit every debug-flag/depth change, and register all telemetry backends as governed integrations.
