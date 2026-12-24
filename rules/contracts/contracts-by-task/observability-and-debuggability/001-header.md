# Observability and Debuggability Contract v4.0

Nov 30, 2026 · @Chief

## Header and Scope

This contract makes every request, message and background run produce a complete, navigable runtime tree: every layer as a span, every span tagged with the exact function, file, line and build that produced it, and every error stamped where it started with its full stack. It replaces the Universal Distributed Tracing & Structured Telemetry Contract 3.0.

```yaml
---
agent_role: "Observability and Debuggability Enforcer"
trigger: "ON_FEATURE_CREATION | ON_API_CREATION | ON_SERVICE_CREATION | ON_CODEGEN | ON_OBSERVABILITY_AUDIT"
scope: "Traces, span trees, code location, error capture, span events, logs, metrics exemplars, profiles, export pipeline"
mode: "Zero-compromise. MUST blocks merge and deploy; no SHOULD rules"
contract_version: "4.0.0"
supersedes: ["Universal Distributed Tracing & Structured Telemetry Contract 3.0"]
companions: ["Package & Feature Structure Contract 4.0.0", "Integration Contract 1.1.0", "Integration Measurement Contract 1.0.0", "Data Contract 2.0.0"]
default_depth: "D3 (maximum detail), lowered later by configuration only (Part I)"
---
```

**Priority order of this contract:** safety first, debuggability second, performance third. Detail is maximal by default; Part XI states how to reduce it later, by configuration, without touching code.

### What changed from 3.0

| Area | 3.0 | 4.0 | Why |
| --- | --- | --- | --- |
| Code location | Not captured | `code.function.name`, `code.file.path`, `code.line.number` and the build revision on every span (Part III) | You read traces, not code; the trace must point at the line [OBS-001.01] |
| Span depth | Fixed four tiers | Depth levels D0 to D3, default D3: every layer, every rule evaluation, every retry attempt, every query (Parts I, II) | A four-tier tree hides where inside a layer things break |
| Error capture | Record on span at origin | Record once at origin with full stack and origin line; every parent marks ERROR without duplicating the exception; error chain preserved (Part IV) | Stops both missing and duplicated exceptions |
| Values | Not captured | Sanitized value snapshots as span events at D3 (Part V) | Seeing the inputs that caused a failure, without leaking data |
| Async | Headers on messages | Span links for batches, outbox carries trace context, lifecycle runs as their own roots with links (Part VI) | Trees no longer break at queues and workers |
| Sampling | Not specified | Every error trace and every debug-flagged trace kept by tail sampling (Part VIII) | A complete tree is useless if sampling dropped it |
| Proof | Manual Grafana check | Golden span-tree tests and production completeness metrics (Part X) | "Complete" is measured, not assumed |

### Contradictions resolved

| # | 3.0 said | Conflicts with | 4.0 rule |
| --- | --- | --- | --- |
| 1 | Every phase, including rule evaluation, gets a span | Structure Contract OT-01: pure rules carry no tracing dependency | Rules stay pure; spans are created by an instrumentation wrapper around them, never inside them (Part II.3) [OBS-001.02] |
| 2 | `X-Tenant-Id` header carries tenant identity | Structure Contract M-01 step 7 and Data Contract DC-103: tenant comes from verified identity only | The header is a diagnostic echo in responses; the tenant attribute is set from the verified principal (Part VII) |
| 3 | 4xx marks the server span ERROR | OpenTelemetry HTTP semantic conventions leave server spans for 4xx unset, so error-rate SLOs count only server faults | Server span follows the convention; the span where the rejection happened carries `error.type` and an ERROR status, and tail sampling keeps every trace with `error.type` set (Parts IV, VIII) |
| 4 | Diagnose within 60 seconds | No way to measure it | Kept as a target and measured as time-to-origin (Part X) |

## Part 0: What a Trace Can and Cannot Tell You

[OBS-001.03] A span tree shows only code that creates spans. To get from "this request failed" to "this line, with these inputs, in this build" without opening the code, four signals must be joined on the same trace and span IDs.

### 0.1 The four signals

| Question | Signal | Where it comes from |
| --- | --- | --- |
| Which steps ran, in what order, how long each took | **Span tree** | Instrumentation wrappers at every layer (Part II) |
| Which function, file and line each step is | **Code location attributes** | `code.function.name`, `code.file.path`, `code.line.number` + build revision (Part III) |
| Which exact line failed, and the call chain that led there | **Exception at origin** | Exception event with type, message and full stack trace, recorded once (Part IV) |
| Which inputs and decisions led there | **Span events and snapshots** | Sanitized values, rule decisions, state transitions, retry attempts (Part V) |
| Where time went inside a slow span | **Span profiles** | CPU profiles labelled with span IDs (Part VII) |

### 0.2 Honest limits

- **A line number on a span is where the span starts**, not every line it runs. The exact failing line comes from the exception's stack trace at its origin (Part IV).
- [OBS-001.04] **Code that never fails and is never instrumented is invisible** in traces. Depth D3 instruments every layer and every port call; anything below that (private helpers inside one function) is visible only through stack traces on failure and through span profiles when slow.
- **Span profiles are sampled.** Profilers sample stacks at intervals, so very short spans are not captured; Grafana's documentation notes that a CPU profiler sampling 100 times per second misses spans shorter than about 10 ms ([source](https://grafana.com/docs/pyroscope/v2.3.x/configure-client/trace-span-profiles/go-span-profiles.md)) and recommends span profiles for spans longer than 20 ms ([source](https://grafana.com/docs/pyroscope/v2.3.x/configure-client/trace-span-profiles.md)).
- [OBS-001.05] **A dropped trace explains nothing.** Every error trace must survive sampling (Part VIII).

### 0.3 The diagnosis path this contract guarantees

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

### 0.4 Scope of the guarantee (OB-06, MUST)

This contract guarantees two things and claims nothing beyond them:

```mermaid
flowchart TD
    CALL["Function Executes Inside a Request"] --> CHECK{"Is it a major layer, external I/O call, branching decision, slow step, or unbounded loop?"}
    CHECK -->|"Yes"| WRAP["Wrapper Opens Dedicated Step (records start time, source line, build version & outcome)"]
    CHECK -->|"No (small internal helper)"| STAY["Runs Inside Caller's Existing Step (zero extra span overhead)"]
    STAY -->|"If helper throws an error"| STACK["Captured Inside Error Call Stack (exact failing line preserved)"]
    STAY -->|"If helper consumes CPU time"| PROF["Captured by Periodic CPU Profiler (linked to caller's Step ID)"]
```

> **Summary:** Internally, the wrapper only opens a new timeline step at architectural boundaries, external calls, key business decisions, or slow/unbounded work. Smaller private helpers avoid span overhead during normal traffic and still appear via stack traces if they fail or via CPU profile samples if they run slowly.

**Rule for code below the declared layers.** A function gets its own span, through the instrumentation library, when any of these holds; otherwise it stays inside its caller's span:

- it calls anything outside the process (database, cache, broker, network, file system, another service);
- its measured duration can exceed the declared threshold `obs.span_threshold` (a parameter derived like every other, Integration Contract 0.6);
- it makes a business decision that changes the outcome (a branch on a rule, a state, a permission);
- it loops over input whose size is not bounded by a declared limit.

A function that meets a condition but is deliberately left without a span needs a recorded exception in the feature's `context.yml`, with a reason.

## Part I: Debug Depth Levels

Detail is controlled by one runtime setting, not by code. All instrumentation goes through one wrapper library that checks the active depth; raising or lowering detail is a configuration change that takes effect without a deploy.

### I.1 Levels (OB-01, MUST)

| Level | Spans created | Extra detail | Intended use |
| --- | --- | --- | --- |
| D0 Off | Ingress span only | None | Never in production; local benchmarks only [OBS-001.06] |
| D1 Boundaries | Ingress, service operation, every I/O call (database, cache, broker, HTTP, vendor) | Code location, exceptions at origin | Mature, stable, high-volume paths after Part XI's criteria are met |
| D2 Layers | D1 plus middleware steps, router, handler, schema mapping, rules, machine, workflow steps, ports, adapters, each retry attempt | Rule decisions and state transitions as events | Standard production depth once stable |
| D3 Full (default) | D2 plus every lifecycle iteration, every outbox and inbox step, cache lookups, every query with its statement template | Sanitized value snapshots (Part V), span profiles linked | Current default for every service, per your stated priority |

[OBS-001.07] At every level, errors are captured at origin with full stack traces (Part IV), and every error trace is kept (Part VIII). Lowering depth never lowers error capture.

### I.2 Where depth is set (OB-02, MUST)

The most specific setting wins:

```mermaid
flowchart TD
    CFG["Central Config Service"] -->|"Pushes updates asynchronously (never called mid-request)"| MEM["Local In-Memory Config Cache Inside Each Service Instance"]
    CFG -.->|"If unreachable"| FALLBACK["Keep Last-Known Level (or Full Detail on fresh start)"]
    REQ["Incoming Request Arrives"] --> RESOLVE["Single In-Memory Priority Check: Authorized Debug Flag -> Customer -> Endpoint -> Service -> Platform Default"]
    RESOLVE --> STAMP["Stamp Active Detail Level onto Root Record & Propagate via Trace Header"]
    STAMP --> WRAP["Each Layer Wrapper Compares Active Level Against Its Minimum Threshold in Memory"]
```

> **Summary:** Internally, configuration updates are pushed asynchronously to each service instance's memory so checking the detail level costs one fast memory read per step and never slows requests. The most specific active override wins and travels inside the trace header so downstream services honor it too.

- A debug flag from an unauthenticated or unauthorized caller is ignored and logged, because forcing D3 is a cost and data-exposure lever.
- The active depth is recorded on the root span (`debug.depth`), so a reader knows which spans to expect.

### I.3 One instrumentation library (OB-03, MUST)

- [OBS-001.08] Every span, event, snapshot and error record is created through `src/infra/observability/instrument` (Structure Contract layer 1). Feature code never calls the tracing SDK directly.
- Each wrapper declares the minimum depth at which it creates a span. Below that depth it does nothing except pass errors through to its parent's capture.
- This makes removal a configuration change: lowering depth disables wrappers; deleting the library later replaces it with no-op wrappers of the same signatures, with no change to feature code.

### I.4 Rules (OB-04, OB-05, MUST)

- **OB-04** The depth check costs one read of an in-memory value per wrapper call. The configuration is pushed to instances; wrappers never fetch it on the request path.
- **OB-05** If the configuration service is unreachable, instances keep their last-known depth (Integration Contract I-172); a fresh instance with no configuration starts at D3, because missing detail is worse than extra cost.

### I.5 Proven status (OB-07, MUST)

Configuring a depth is not the same as having it. Each service carries an observability status, recorded in its registry entry:

```mermaid
flowchart TD
    NI["Not Connected (service writes no standard trace data)"] -->|"Integrate shared wrapper + pass automated structure tests in CI"| INST["Connected & Tested (every expected layer appears in test traces)"]
    INST -->|"Run blind fault drill: inject real faults in logic & external dependency"| DRILL["Unfamiliar Engineer Investigates Using Only Trace, Logs & Profile"]
    DRILL -->|"Correct failing line found within target time & zero gaps"| PROV["Proven Status Granted in Service Registry"]
    PROV -->|"Golden tree changes, library upgrades, or an incident cannot be traced"| INST
```

> **Summary:** Internally, services track an explicit readiness state in the registry. Passing automated trace-structure tests only earns Tested status; Proven status requires passing a blind failure drill, and any structural change or untraceable real incident automatically demotes the service for re-verification.

- Only a PROVEN service may be described as fully traceable, internally or to customers.
- A service drops back to INSTRUMENTED when its golden tree changes, when the instrumentation library changes version, or when a real incident on it could not be traced to its line; the drill is then repeated.

## Part II: The Complete Span Tree

At D3 every layer of the Structure Contract's request flow is one span, every outbound call and every attempt is one span, and every span sits under its true parent. A reader can follow the tree from ingress to the failing query without opening a file.

### II.1 Reference tree for one HTTP request (D3)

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

Read top to bottom: the red span is where the error started, and its stack points at the failing line; the spans above it only carry the failure upward.

### II.2 Naming and kinds (OB-10, MUST)

| Layer | Span name | Kind |
| --- | --- | --- |
| HTTP ingress | `{METHOD} {route template}` (never the raw path with IDs) | SERVER [OBS-001.09] |
| Message consumer | `process {topic or queue}` | CONSUMER |
| Middleware step | `middleware.{name}` | INTERNAL |
| Feature layers | `{feature}.{role}.{operation}` using Structure Contract role names | INTERNAL |
| Database | `db.{operation} {table}` with the statement template, never parameter values | CLIENT [OBS-001.10] |
| Cache | `cache.{operation} {key family}`, never the full key | CLIENT [OBS-001.11] |
| Broker publish | `publish {topic}` | PRODUCER |
| Outbound HTTP or vendor | `{METHOD} {vendor} {operation}`; one child per attempt | CLIENT |
| Lifecycle iteration | `{feature}.lifecycle.{name}.run` | INTERNAL root with links (Part VI) |

Names are low-cardinality templates. Identifiers go into attributes, and only identifiers that are not personal data (Part IX).

### II.3 Spans around pure code (OB-11, MUST)

[OBS-001.12] Rules, machines and workflow step definitions stay free of tracing imports (Structure Contract OT-01). The service calls them through instrumentation wrappers generated from the role declaration in `context.yml`; the wrapper opens the span, records the decision as an event, and closes it. A pure function never sees a span.

### II.4 Retries and decorators (OB-12, MUST)

- Every attempt is its own child span with `attempt.number`; the parent adapter span shows the final outcome. A trace shows exactly how many attempts happened and why each failed.
- Decorator outcomes that create no I/O are events on the adapter span: `cache.hit`, `breaker.open` (call refused), `bulkhead.rejected`, `retry.budget_exhausted`.

### II.5 Span completeness rules (OB-13, MUST)

- Every span is ended on every path, by the wrapper's own cleanup, so it cannot be forgotten.
- Every span starts from the context it was given. A span started from a background or empty context becomes an orphan root and fails the completeness check (Part X).

## Part III: Code Location on Every Span

Every span says which function created it, in which file and on which line, in which build. With those four facts a reader goes from a span straight to the source line in the exact revision that ran.

### III.1 Attributes (OB-20, MUST)

| Attribute | Value | Source |
| --- | --- | --- |
| `code.function.name` | Fully qualified function or method name without arguments | OpenTelemetry code conventions, stable since semantic conventions v1.33.0 ([migration guide](https://opentelemetry.io/docs/specs/semconv/non-normative/code-attrs-migration/)) |
| `code.file.path` | File path relative to the repository root (never a build machine's absolute path) | Same ([spec](https://opentelemetry.io/docs/specs/semconv/code)) [OBS-001.13] |
| `code.line.number` | Line of the call that started the span | Same; this attribute is opt-in in the convention, and this contract opts in for every span |
| `service.name`, `service.version` | Service and its released version | Resource attributes, set once at startup |
| `app.build.revision` | Exact source-control revision of the running build | Resource attribute set from the build pipeline; organization-prefixed because it is ours |
| `app.feature`, `app.role` | Structure Contract feature and role (R01 to R19) | Set by the wrapper from the role it wraps |

[OBS-001.14] The older attribute names (`code.function`, `code.filepath`, `code.lineno`, `code.namespace`) are forbidden in new code; they were replaced in the stable convention.

### III.2 How the wrapper captures location (OB-21, MUST)

[OBS-001.15] The wrapper reads its caller's frame once, at span start, using the runtime's own mechanism; feature code never passes location by hand.

- The wrapper uses the runtime's own facility for inspecting its caller (a stack-frame or call-site API); every supported runtime has one.
- [OBS-001.16] The number of frames the wrapper skips is fixed inside the library, never chosen by feature code.
- Builds keep the line information this requires; a build that strips it cannot be deployed.

The skip depth is fixed by the wrapper and covered by a test that asserts the recorded line equals the calling line (Part X).

### III.3 From span to source (OB-22, MUST)

- The trace viewer has a data link built from `app.build.revision`, `code.file.path` and `code.line.number` that opens the source line at that revision in the code host.
- Builds are reproducible from their revision; a build with uncommitted changes cannot be deployed above development, so every revision in a trace exists in the repository.
- Generated code (Structure Contract role 19) records the location in the generated file, plus `app.generated_from` pointing to its source (contract or schema).

