## Part IV: Error Capture at the Line of Origin

An error is recorded once, with its full stack, on the deepest span where it appeared. Every span it then passes through is marked failed and points back to that origin, so the first red span from the bottom is always where the problem started.

### IV.1 Record once, at origin (OB-30, MUST)

The span where an error is created, or first received from a library or remote call, records one exception event:

| Attribute on the exception event | Value |
| --- | --- |
| `exception.type` | Language type or error kind |
| `exception.message` | Message, after redaction (Part IX) |
| `exception.stacktrace` | Full stack trace captured where the error was created |
| `code.function.name`, `code.file.path`, `code.line.number` | Top frame of that stack: the failing line |

The span also gets `error.type` (stable error kind: the `PortError` kinds of Harmonization H-30, with `invalid` caused by caller input traced as `validation`, and `denied` for 401 and 403 answered at ingress, which is not a `PortError` kind) and status ERROR.

### IV.2 Mark every ancestor, never duplicate (OB-31, MUST)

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

The picture is the rule in the code block above: record once with the stack, flag everywhere else.

- [OBS-002.01] The instrumentation library wraps the error once it is recorded, so ancestors know it is already recorded. They set status and `error.type` and add `app.error.origin_span_id`, but never record a second exception event.
- Exception: an HTTP SERVER span answering 4xx keeps status unset as the OpenTelemetry HTTP conventions require, but still carries `error.type` so it is searchable and kept by sampling (Part VIII).

### IV.3 Stacks for every error, including errors from outside our code (OB-32, MUST)

- [OBS-002.02] **Errors we create.** Feature code creates errors only through the instrumentation library's constructors, which capture the stack at creation. Language-native error constructors that do not capture a stack are forbidden in feature code.
- **Errors that enter from outside (OB-32a).** An error returned by a third-party library, the language runtime, a driver or a remote call is wrapped at the first line of our code that receives it, by the adapter or wrapper at that boundary. The wrap captures the stack at that point and records the external error as the cause. The origin line is then the boundary line in our code, and the cause carries the library's own detail.
- [OBS-002.03] **Wrapping keeps the origin.** Every later wrap keeps the original as its cause; the stack captured first is never replaced by a later one.
- **Unwrapped errors are detected.** An exception event without a stack captured by the library is counted (E-O3 drops below 1) and reported with the span that recorded it, so the missing boundary wrap is found and fixed.

### IV.4 Panics, crashes and lost errors (OB-33, OB-34, MUST)

- **OB-33** Recover middleware and every concurrent task launched by the instrumentation library catch panics and uncaught exceptions, record them at the span active at that moment with the full stack, mark the root ERROR, and then let the process behave as declared (return 500, or crash and restart).
- **OB-34** Swallowing is forbidden: empty catch blocks, discarded error values (`_ = err`), and logging without returning or recording are rejected by lint.

### IV.5 Recovered errors (OB-35, MUST)

When an error is handled (a retry succeeds, a fallback serves, a cache miss falls through), the failing child keeps status ERROR and the parent records an `error.recovered` event with the origin span ID, while ending OK. The tree then shows both the failure and the recovery.

### IV.6 Error levels (OB-36, MUST)

| error.type | Log level | Span status at origin | Typical HTTP |
| --- | --- | --- | --- |
| validation, rejected | WARN | ERROR | 400, 422 |
| denied | WARN | ERROR | 401, 403 |
| not\_found | WARN | ERROR | 404 |
| conflict | WARN, with current and expected version or fencing token | ERROR | 409 |
| throttled | WARN | ERROR | 429 |
| unavailable (including a timeout before send), credential | ERROR | ERROR | 503, 504 |
| unknown | ERROR | ERROR | 202 with operation (API Part IV) |
| internal (including panics), invalid (our bug) | ERROR | ERROR | 500 |

### IV.7 Error index (OB-37, MUST)

Every error gets `app.error.fingerprint` = hash of `error.type`, origin `code.function.name` and origin `code.line.number`. An error index groups occurrences by fingerprint with first seen, last seen, count, affected tenants (counts only), build revisions and links to example traces. This is the place to answer "is this new?" and "which release introduced it?".

## Part V: Span Events and Value Snapshots

[OBS-002.04] At D2 and above, decisions and state changes become span events; at D3, the values that drove them are attached as sanitized snapshots, so a reader sees why a branch was taken without seeing data they are not allowed to see.

### V.1 Event catalogue (OB-40, MUST)

| Event | Emitted by | Attributes |
| --- | --- | --- |
| `validation.result` | Schema wrapper (R03) | outcome, failing field paths (names only) |
| `rule.decision` | Rules wrapper (R07) | `rule.table`, `rule.id` matched, decision, deny-override applied |
| `state.transition` | Machine wrapper (R08) | from, to, event, guard result, version before and after |
| `workflow.step` | Workflow wrapper (R09) | step id, outcome, compensation planned |
| `cache.lookup` | Cache wrapper | key family, outcome (hit, miss, tombstone), entry version |
| `retry.scheduled` | Retry decorator | attempt number, delay, reason (error.type) |
| `breaker.state` | Breaker decorator | state, failure ratio, window size |
| `idempotency.check` | Idempotency middleware | outcome (new, replay, mismatch) |
| `outbox.appended` | Outbox writer | event type, event id |
| `error.recovered` | Any parent of a handled error | origin span id, recovery kind |

### V.2 Value snapshots at D3 (OB-41, MUST)

A snapshot is a span event `snapshot.{point}` with the values at a point in the flow. Snapshot points:

```text
handler      typed input after validation (never the raw request body)
rules        the fields of the input each rule read
machine      entity state and version before the transition
port call    request shape and response summary: status, size, count, error kind
repository   statement template, parameter TYPES and count, rows affected
```

Every value passes the redaction policy of Part IX by its declared data class (Data Contract DC-11):

| Data class | In a snapshot |
| --- | --- |
| public | Value, truncated to the declared attribute length limit |
| internal | Value, truncated |
| personal | Keyed hash (HMAC with a rotating key), never the value, so equal values can be correlated without being readable [OBS-002.05] |
| secret | Never present, not even hashed [OBS-002.06] |

### V.3 Limits (OB-42, MUST)

- [OBS-002.07] Snapshots never contain whole payloads, documents or collections: they record counts and the first N identifiers that are not personal data, N declared.
- Event count per span and attribute size are capped by SDK limits (Part IX); a span that hits the cap records `snapshot.truncated`.
- Snapshots are taken only at D3 or when the request carries an authorized debug flag (Part I.2).

## Part VI: Continuity Across Async Boundaries

A request that writes an event, which a relay publishes, which a consumer processes, stays one readable tree: context travels inside the outbox row and the message headers, and every later step attaches to the step that caused it.

### VI.1 Propagation rules (OB-50, MUST)

- **Concurrent work.** Work started inside a request is started only through the instrumentation library's launch helpers, which carry the current context into the new task. Starting concurrent work with a bare language primitive loses the parent and is rejected by lint.
- **HTTP and RPC.** Client wrappers inject W3C `traceparent` and `tracestate`; server middleware extracts them (W3C Trace Context Level 1, as in 3.0).
- [OBS-002.08] **Messages.** Trace context lives in message headers or attributes, never inside the business payload (as in 3.0).

### VI.2 Through the outbox and the broker (OB-51, MUST)

```mermaid
flowchart TD
    TX["Request Transaction Commits Business Change + Outbox Row (saves active Trace Context in row headers)"] -.->|"Polled later by background job"| RELAY["Relay Lifecycle Run (creates own root trace linked to batch rows)"]
    TX -->|"Parent context restored from outbox row"| PUB["Publish Span (hangs directly under original Outbox Append step)"]
    PUB -->|"Injects Trace Context into message headers (never payload)"| BROKER["Message Broker Delivers Message"]
    BROKER -->|"Consumer extracts context from headers"| CON["Consumer Span Continues Same Request Trace"]
    CON --> CH["Downstream Feature Steps Execute Under Original Timeline"]
```

> **Summary:** Internally, trace continuity across queues works by saving the active trace header inside the database outbox row during the original commit, then copying it into message headers when published. Background relay runs link to the batch while individual publish and consumer spans attach directly to the original request tree.

The request trace, the relay run and the consumer are separate runs in time, yet one search by trace ID follows the whole chain because each step stores the previous step's context.

- A consumer that processes one message makes its processing span a child of the message's context, so the request's tree continues across the queue.
- A consumer that processes a batch creates one batch span with a link to every message's context, plus one child span per message whose parent is that message's context.

### VI.3 Inbox, webhooks and scheduled work (OB-52, MUST)

- Webhook ingress stores the ingress span context in the inbox row; the worker's processing span is its child (Integration Contract Part V).
- A scheduled lifecycle run (Structure Contract L-04) is a root span named `{feature}.lifecycle.{name}.run`, with links to the events or rows it processes and a child span per item.
- Background jobs triggered by a request (backfills, exports) carry the triggering context as a link and the job's own operation ID as `app.operation.id`.

### VI.4 Sagas and long processes (OB-53, MUST)

- Each saga step execution is its own trace, because a process spanning minutes or days does not fit one viewable trace. Each step's root carries `app.saga.id`, `app.saga.step`, and a link to the previous step's span.
- `correlation_id` (Data Contract DC-20) is set on every root, so a search by saga ID or correlation ID returns the whole process in order.

### VI.5 Retries across time (OB-54, MUST)

A retry scheduled for later (queue mode, reconciliation) starts a new trace with a link to the failed attempt's span and the same `app.operation.id`. In-request retries stay as sibling attempt spans in the same tree (Part II.4).

## Part VII: Logs, Metrics and Profiles on the Same Tree

Every log line, metric exemplar and profile sample carries the trace and span it belongs to, so each signal opens the same tree from a different direction.

### VII.1 Log schema (OB-60, MUST)

[OBS-002.09] The 3.0 schema is kept and extended; every field below is filled by the instrumentation library's logger from the active context, never by hand.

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
  "attributes": { "<redacted per Part IX>": "<value>" }
}
```

- `message` is a constant template; variable parts go in `attributes`, so identical events group together.
- [OBS-002.10] `tenant_id` comes from the verified principal. The `X-Tenant-Id` header is never a source of identity; responses may echo the tenant for diagnosis.
- Responses carry `X-Trace-Id` (as in 3.0), so a user or partner can quote it.
- The Loki derived field for trace IDs from 3.0 is kept.

### VII.2 Logs versus spans (OB-61, MUST)

- Structured logs are written for every WARN and ERROR (as in 3.0's three-step failure invariant) and for lifecycle milestones.
- At D3, routine progress is recorded as span events, not logs, so the tree holds the detail and log volume stays bounded.
- [OBS-002.11] Unstructured prints remain forbidden (3.0 guardrail 2).

### VII.3 Metric exemplars (OB-62, MUST)

Latency histograms and error counters attach exemplars carrying the trace ID of a sampled observation, so a spike on a dashboard opens a matching trace directly. Exemplars point only at traces the sampling policy keeps (Part VIII).

### VII.4 Span profiles (OB-63, MUST at D3 for services in a supported language)

[OBS-002.12] Continuous CPU profiling is labelled with span IDs, so a slow span opens a flame graph of the code that ran inside it, down to function and line. Grafana Pyroscope provides this linking for several runtimes ([source](https://grafana.com/docs/pyroscope/v2.2.x/configure-client/trace-span-profiles.md)). Only CPU profiles are linked this way, and short spans are not captured (Part 0.2), so profiles answer "where did time go", never "why did it fail".

## Part VIII: Export Pipeline and Sampling

[OBS-002.13] Applications send every span; the collector decides what to keep after a trace is complete, keeping every trace that contains an error, a debug flag or a slow path. Telemetry never blocks or breaks the application.

### VIII.1 Pipeline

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

The decision sits at the highlighted step because only there the whole trace, including its errors, is known.

### VIII.2 Rules (OB-70 to OB-74, MUST)

- **OB-70 Same instance per trace.** Tail sampling decides correctly only when all spans of a trace reach the same collector instance ([collector docs](https://pkg.go.dev/github.com/open-telemetry/opentelemetry-collector-contrib/processor/tailsamplingprocessor)); tier 1 routes by trace ID to guarantee it ([guide](https://dzone.com/articles/tail-based-opentelemetry-collector-sampling)).
- **OB-71 Metrics before sampling.** Request rate, error rate and duration metrics are computed in tier 1 from all spans. Metrics computed from tail-sampled traces are biased toward errors and slow requests ([Dynatrace](https://docs.dynatrace.com/managed/ingest-from/opentelemetry/collector/use-cases/sampling)).
- **OB-72 Decision wait from measurement.** `decision_wait` is at least the measured q-quantile of trace duration (first span to last span) plus the SDK export delay at the same quantile, for the services feeding the instance; spans arriving after the decision are counted as late (Part X, E-O4).
- **OB-73 Telemetry never blocks.** Export runs in background with bounded memory; a telemetry outage drops data and raises an alert, it never slows or fails requests (3.0 guardrail 6). Dropped-span counters are themselves monitored.
- **OB-74 Retention by class.** Error and debug traces are retained longer than baseline traces; retention periods are declared with sources (Integration Contract Part 0.6), and traces containing personal-data hashes follow Data Contract Part XIII.

### VIII.3 Collector sketch

```yaml
# tier 2, illustrative structure; every value is a declared parameter
processors:
  tail_sampling:
    decision_wait: <declared, from OB-72>
    num_traces: <declared, from E-O6>
    expected_new_traces_per_sec: <measured>
    policies:
      - { name: errors,      type: status_code,      status_code: { status_codes: [ERROR] } }
      - { name: error-type,  type: string_attribute, string_attribute: { key: error.type, values: [".+"], enabled_regex_matching: true } }
      - { name: debug,       type: string_attribute, string_attribute: { key: debug.depth, values: [D3] } }
      - { name: slow,        type: latency,          latency: { threshold_ms: <route budget> } }
      - { name: baseline,    type: probabilistic,    probabilistic: { sampling_percentage: <declared> } }
```

## Part IX: Telemetry Safety

Maximum detail is allowed only because nothing sensitive can reach telemetry: values are filtered by data class before export, filtered again in the collector, and access to telemetry is controlled and audited like access to production data.

### IX.1 Two redaction layers (OB-80, MUST)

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

A redaction counted at layer 2 is an S2 defect in the service that produced it (Integration Contract 0.5).

### IX.2 Limits and cardinality (OB-81, MUST)

- SDK span limits are set for attribute count, attribute value length, event count and link count; values come from Part XI's volume budget, and every truncation is counted.
- Span names, metric labels and log message templates are low-cardinality templates (Part II.2); identifiers live in attributes only.
- [OBS-002.14] Personal identifiers never appear as metric labels (Measurement M-151).

### IX.3 Access (OB-82, MUST)

- Telemetry stores follow the role model of Data Contract XIII-A: read access per team and environment, audited, with no shared accounts.
- Data residency (Data Contract DC-78) applies to traces, logs and profiles of a tenant.
- The debug flag (Part I.2) and any change of depth are audited with who, when and why.
- Telemetry vendors and self-hosted stores are registered integrations (Integration Contract I-185).

