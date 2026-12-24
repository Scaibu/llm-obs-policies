## Part X: Proving Traces Are Complete

"Complete" is checked twice: in CI, by comparing every route's actual span tree with its expected tree; in production, by six measures that catch broken parents, missing layers, missing stacks and late spans.

### X.1 Golden span-tree tests (OB-90, MUST)

- **Declared layers decide the expected tree.** Each feature's `context.yml` declares the layers it actually has (handler, schema, service, rules, machine, workflow steps, ports, adapters, lifecycles) and which branches are optional (a cache hit skips the database). The golden tree for each route, consumer and lifecycle is generated from that declaration, so features with fewer layers have smaller, still exact, trees.
- **Undeclared features are non-compliant, not skipped.** A feature without a layer declaration, including any written before this contract, is listed as non-compliant by the completeness checker until its declaration exists. Nothing is silently exempt.
- **Real code, real spans.** End-to-end tests run the real code with the real exporter, collector and trace store, read the trace back through the store's API, and assert that the actual tree matches the golden tree in names, kinds and parent relations. Nothing is faked.
- **Location is checked too.** The same tests assert that every span has `code.function.name`, `code.file.path` and `code.line.number`, and that the recorded line equals the line that called the wrapper (Part III.2).

### X.2 Error-path tests (OB-91, MUST)

[OBS-003.01] For every port, an injected failure (real dependency stopped, real timeout, real constraint violation) must produce:

```text
✓ exactly one exception event, on the deepest span where the error appeared
✓ exception.stacktrace present; its top frame equals the origin span's code.line.number
✓ every ancestor up to the handler has status ERROR, error.type and app.error.origin_span_id
✓ no ancestor has its own exception event for the same error
✓ the trace is kept by the tail-sampling policy run in the test collector
✓ the WARN or ERROR log line carries the same trace_id, span_id and error fingerprint
```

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

### X.3 Production completeness measures (OB-92, MUST)

**E-O1 Orphan-span ratio.** Spans whose parent ID is not in their trace, over all spans:

$$
r_{\text{orphan}} = \frac{N_{\text{spans with missing parent}}}{N_{\text{spans}}} \le r_{\text{orphan,max}}
$$

- **Variables:** counts from the trace store over a window (MEASURED); r\_orphan,max DECLARED.
- **Use:** orphans mean context was lost (bare goroutines, missing propagation); find the services contributing most. **Limit:** spans dropped by queue overflow also look like missing parents; read with E-O4 and dropped-span counters.

**E-O2 Tree completeness ratio.** Traces at D3 whose actual tree contains every span in the route's golden tree:

$$
C = \frac{N_{\text{traces matching golden tree}}}{N_{\text{D3 traces checked}}} = 1
$$

- **Variables:** sampled D3 traces compared with golden trees by a scheduled checker (MEASURED).
- **Use:** any value below 1 means a layer stopped being instrumented; the checker reports which span is missing and from which build. **Limit:** branches not taken (a cache hit skips the database) are declared as optional in the golden tree.

**E-O3 Error capture ratio.** Error origins carrying both a stack trace and a code line:

$$
K = \frac{N_{\text{origin spans with exception.stacktrace and code.line.number}}}{N_{\text{origin spans}}} = 1
$$

- **Variables:** origin spans are those with an exception event (MEASURED).
- **Use:** this is the measure of "I can find the failing line without reading code"; anything below 1 is an S2 defect. **Limit:** errors swallowed before any span records them are invisible to it; OB-34 lint covers that case.

**E-O4 Late-span ratio.** Spans that reached tail sampling after their trace's decision:

$$
r_{\text{late}} = \frac{N_{\text{late spans}}}{N_{\text{spans}}} \le r_{\text{late,max}}
$$

- **Variables:** collector late-span counters (MEASURED).
- **Use:** a rising value means `decision_wait` is shorter than real trace durations (OB-72); raise it from the measured duration quantile. **Limit:** long async chains (Part VI) are separate traces by design and do not count.

**E-O5 Time to origin.** From an alert or report to naming the failing line, measured in drills on seeded faults:

$$
T_{\text{origin}} = t_{\text{line identified}} - t_{\text{alert}}, \qquad Q_q(T_{\text{origin}}) \le T_{\text{origin,target}}
$$

- **Variables:** drill timings (MEASURED); the target is DECLARED (3.0 stated 60 seconds).
- **Use:** the single measure of debuggability; run it with engineers who did not write the code. **Limit:** drills on seeded faults are easier than real incidents.

**E-O6 Tail-sampling buffer size.** By Little's law (Data Contract E-01), traces held at once equal new traces per second times the time each waits:

$$
N_{\text{buffer}} \ge \lambda_{\text{traces,peak}} \cdot \text{decision\_wait}
$$

- **Variables:** $\lambda_{\text{traces,peak}}$ = new traces per second at one tier-2 instance (MEASURED); `decision_wait` from OB-72.
- **Use:** sets `num_traces`; an undersized buffer evicts traces before their decision, silently losing errors. **Limit:** memory per trace varies with depth; size memory from the measured bytes per trace at D3.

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

## Part XI: Lowering Detail Later

[OBS-003.02] D3 is the starting point, not a permanent cost. A route moves to a lower depth only when evidence shows it no longer needs the detail, and only through configuration; error capture and error retention never go down.

### XI.1 When a route may move from D3 to D2, or D2 to D1 (OB-100, MUST)

All of these hold over a DECLARED observation window:

```text
✓ E-O2 tree completeness = 1 and E-O3 error capture = 1 for the route
✓ no S1 or S2 incident involving the route
✓ no new error fingerprint introduced by the route's last releases (Part IV.7)
✓ a drill at the lower depth still meets the time-to-origin target (E-O5)
✓ the measured cost of the current depth exceeds its budget (E-O7, E-O8), or the owner requests it
```

A route returns to D3 automatically when a new fingerprint appears, an S1 or S2 incident touches it, or a release changes its golden tree.

### XI.2 Cost equations

**E-O7 Telemetry volume.** Bytes per second leaving the services for traces:

$$
V = \lambda \cdot S(d) \cdot \bar{B}_{\text{span}}
$$

- **Variables:** $\lambda$ = requests per second (MEASURED, peak); $S(d)$ = mean spans per request at depth $d$ (MEASURED from the golden trees and real traces); $\bar{B}_{\text{span}}$ = mean bytes per span including events and snapshots (MEASURED).
- **Use:** compare $V$ with the declared ingest budget; lowering depth reduces $S(d)$, dropping snapshots reduces $\bar{B}_{\text{span}}$. **Limit:** retries and fan-out raise $S(d)$ during incidents, exactly when detail matters; budget for the incident peak, not the average.

[OBS-003.03] **E-O8 Request overhead of instrumentation.** Measured, never estimated:

$$
\Delta L_q(d) = Q_q(L \mid d) - Q_q(L \mid \text{D1})
$$

- **Variables:** latency quantiles from the same load test at depth $d$ and at D1 (MEASURED, Measurement M-71 method).
- **Use:** if $\Delta L_q(d)$ fits inside the route's hop budget (Measurement M-41), detail stays; if not, lower depth for that route only. **Limit:** overhead grows with spans per request, so re-measure after adding layers.

**E-O9 Kept storage.** With kept fraction $k$ from tail sampling and retention $R$ per class:

$$
S_{\text{store}} = \sum_{\text{class}} V \cdot k_{\text{class}} \cdot R_{\text{class}}
$$

- **Variables:** k\_class = kept fraction per class (errors, debug, slow, baseline) (MEASURED from sampler counters); R\_class DECLARED.
- **Use:** sizes trace storage and shows which class drives cost. **Limit:** an incident multiplies the error class's k; keep headroom for it.

### XI.3 Removing a layer of instrumentation entirely (OB-101, MUST)

1. Lower the depth by configuration first and run for the declared window.
2. Confirm E-O2 golden trees for the new depth, and E-O5 drill results.
3. Change the wrapper's minimum depth in the instrumentation library (one place), not feature code.
4. Update golden trees and keep the change behind the same review as any boundary change (two-person rule).

[OBS-003.04] Error capture (Part IV), code location on remaining spans (Part III), redaction (Part IX) and keep-all-errors sampling (Part VIII) are never removed.

### XI.4 Automatic safety limit (OB-102, MUST)

[OBS-003.05] Detail is the default, but it must never be what takes a system down. Two ceilings are declared per service, each with its source (Integration Contract 0.6):

| Ceiling | Measured by | Declared from |
| --- | --- | --- |
| `obs.ingest_ceiling` | Telemetry bytes per second from the service (E-O7), and collector queue fill | Collector and storage capacity at their maximum safe utilization (Measurement M-71) |
| `obs.overhead_ceiling` | Added latency from instrumentation (E-O8), measured continuously by comparing sampled requests at the active depth and at D1 | The share of the route's hop budget allowed for telemetry (Measurement M-41) |

```mermaid
flowchart TD
    MON["Continuous Monitor Tracks Telemetry Byte Rate & Instrumentation Latency Overhead"] -->|"Ceiling exceeded past breach window"| STEP["Config Controller Pushes One-Level Step-Down for Overloaded Routes Only"]
    STEP --> KEEP["Wrapper Continues Forcing Error Stacks, Code Location, Redaction & Error Retention"]
    STEP --> STAMP["Root Span Records Reduced Detail Level & Audit Log Records Change"]
    STEP --> ALERT["Owner Alerted With Measured Values & Affected Routes"]
    MON -->|"Both metrics stay below ceilings through recovery window"| RESTORE["Config Controller Automatically Restores Previous Detail Level"]
```

> **Summary:** Internally, a background control loop compares live telemetry volume and latency overhead against service ceilings. Sustained breaches push an automatic configuration downgrade only to overloaded routes while keeping core error and privacy safeguards untouched, then auto-restore detail once metrics stabilize.

[OBS-003.06] The automatic step-down never goes below D1, never disables the instrumentation library, and never overrides an authorized per-request debug flag (Part I.2).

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

## Part XII: Rules for AI Code Generators and Pre-Merge Checks

[OBS-003.07] When most code is written by agents, the trace is how humans review behaviour. Agents therefore never write instrumentation by hand; they use the library, and CI proves the result with golden trees.

### XII.1 Agent rules (OB-110, MUST)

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

### XII.2 Pre-merge checklist (OB-111, MUST)

- [ ] All spans created through the instrumentation library; SDK imports only in `src/infra/observability/`
- [ ] Golden span trees updated and passing for every changed route, consumer and lifecycle
- [ ] Every span carries `code.function.name`, `code.file.path`, `code.line.number`; resource carries `service.version` and `app.build.revision`
- [ ] Error-path tests pass: one exception at origin with stack, ancestors flagged, no duplicates, trace kept
- [ ] No swallowed errors; no bare concurrency; no prints
- [ ] New attributes classified; redaction tests pass; no new layer-2 redaction counts in the test collector
- [ ] Async hops carry context through outbox rows and message headers; consumer spans attach to their message's context
- [ ] Log lines use constant templates and carry trace, span, code and error fields

### XII.3 CI gates (OB-112, MUST)

| Check | How | Fails on |
| --- | --- | --- |
| SDK import boundary | Import lint (Structure Contract T-02 tooling) | Tracing or logging SDK imported outside the observability library |
| Golden trees | End-to-end tests against the real trace store | Missing, extra or re-parented span; missing code attributes |
| Error paths | Injected real failures per port | Any X.2 assertion |
| Swallowed errors and bare concurrency | Language lint rules | Empty catch, discarded error, bare concurrency primitive |
| Redaction | Attribute fuzzing with declared secret patterns | Any secret pattern reaching the exporter |
| Old attribute names | Lint | `code.lineno`, `code.filepath`, `code.function`, `code.namespace` |

## Part XIII: Edge Cases That Break Span Trees

| Situation | What you see | Resolution | Rule |
| --- | --- | --- | --- |
| Work started with a bare concurrency primitive | Orphan spans or a tree that stops halfway | Launch helpers that carry context; lint for bare primitives | VI.1, E-O1 |
| Async/await or callback loses the active context | Child spans appear as new roots | Context passed explicitly into the wrapper; tests assert parentage | II.5, X.1 |
| A proxy or gateway strips `traceparent` | Every request at a service starts a new trace | Gateway allow-lists trace headers; completeness check flags the hop | E-O2 |
| Services sample differently at the head | Parent kept, child dropped, or the reverse | Head sampling always-on, parent-based; decisions only at the tail | VIII.1 |
| Spans of one trace reach different tail-sampling instances | Partial traces; errors sometimes dropped | Trace-ID load balancing in tier 1 | OB-70 |
| Trace longer than `decision_wait` | Late spans missing from kept traces | Raise `decision_wait` from measured durations; long processes split into linked traces | OB-72, VI.4 |
| Very large trace (batch job, deep fan-out) | Trace viewer truncates or rejects it | One child span per item up to a declared limit, then counters; batch runs as linked traces per chunk | VI.3 |
| Span never ended | Spans missing or unbounded durations; memory growth | Wrapper ends spans on every path; leak counter | II.5 [OBS-003.08] |
| Same error recorded at every layer | Many exception events, unclear origin | Record once, mark recorded, ancestors only flag | IV.2 |
| Error converted to a value and returned as success | Green trace for a failed request | Typed results; lint for swallowed errors; status follows result kind | IV.4 |
| Panic in a background task | Process crash without a trace, or a silent failure | Task wrappers recover, record with stack, mark root | OB-33 |
| Clock skew between hosts | Child spans appear to start before parents | Durations from each host's monotonic clock; skew monitored (Measurement M-113) | VIII |
| Recursion or loops creating spans per iteration | Huge traces | Loop bodies get one span per batch plus counts, unless a declared exception | II.2 |
| Generated code or library frames on top of the stack | Error origin points at library code | Top application frame recorded as origin location; full stack kept | IV.1 |
| Inlined or optimized frames | Stack line slightly off | Builds keep line tables; release builds tested by the location test | III.2 |
| Retries hide the first failure | Only the final success is visible | Each attempt is a span; recovered errors are events on the parent | II.4, IV.5 |
| Telemetry backend outage | Missing data during an incident | Bounded buffers, drop counters and alerts; never block requests | OB-73 [OBS-003.09] |
| Secret appears in an exception message | Leak into trace storage | Exception messages pass the same scrubber; layer-2 counters | IX.1 |

### XIII.2 Production cases

| Situation | What you see | Resolution | Rule |
| --- | --- | --- | --- |
| A trace exceeds the trace store's or viewer's span or size limit | Trace rejected or truncated exactly when the request was complex | Per-trace span budget enforced by the library: beyond it, children become counters on their parent and the root records `trace.truncated`; error spans are always kept inside the budget | II.2, VIII |
| Sampling policy changed during an incident | Some error traces missing for the change window | Policy changes are audited and versioned; keep-all-errors cannot be removed by a change; the error index flags gaps in kept traces | VIII.2, IV.7 |
| Collector restarts while traces wait for a decision | Pending traces lost, including errors | Graceful shutdown flushes pending traces as kept; restarts are rolling; lost-trace counters alert | OB-70, OB-73 |
| Trace store unavailable during an incident | Nothing to look at when it matters | Collector buffers to disk within a declared limit; structured logs carry trace, span, code and error fields so they alone lead to the failing line | VII.1 |
| A user report without a trace ID | No direct link into traces | Every response carries `X-Trace-Id`; user-facing errors show a short reference that maps to it; search by tenant, route and time window, then by error fingerprint | VII.1, IV.7 |
| One trace contains two builds (deploy during a request) | Spans from different code versions | Each span carries its own `service.version` and `app.build.revision`; the source link uses the span's revision, not the root's | III.1, III.3 |
| An attribute starts carrying unique values | Index and storage cost explode | Attribute allow-list and cardinality counters; offending key dropped in the collector and reported | IX.2 |
| Error messages contain identifiers | Every occurrence gets a new fingerprint; the error index floods | Fingerprint uses error type and origin location only, never the message; message templates are constant | IV.7, VII.1 [OBS-003.10] |
| Debug flag used by many requests at once | Telemetry load surge | Debug flags are rate-limited per principal and counted against the ingest ceiling | I.2, XI.4 |
| A batch span covers several tenants | Cross-tenant data visible to a tenant-scoped viewer | Batch spans carry counts only; per-item child spans carry their own tenant; viewers filter by tenant | VI.2, IX.3 |
| Telemetry for a tenant must stay in a region | Spans exported to a central store elsewhere | Collectors and stores are regional; routing follows the tenant's allowed regions (Data Contract DC-78) | IX.3 [OBS-003.11] |

## Part XII-A: Incident Record and Prevention Alerts

| ID | Rule |
| --- | --- |
| OB-113 | Every incident has one record with: trace IDs of affected requests, the three steps of Core Domain DM-111 (unblock, fix the cause, stop the class) each with time and actor, the repair commands or overrides used, and the closing test and alert. It closes only when all three steps are recorded. |
| OB-114 | Each prevention rule P-01 to P-10 of Core Domain XVI.5 has an alert: a waiting state past its timeout (P-01); an expired reservation, lease or lock still held (P-02); an unknown outcome older than its resolve deadline (P-03); an override past expiry still read (P-04); a release reading data it cannot parse (P-05); copy lag above `core.sync.max_lag` (P-06); a dependency paused longer than its runbook allows (P-07); a write outside the unit (P-08); an event version mismatch at a consumer (P-09); an invariant violation (P-10). |

## Appendix

### A.1 Instrumentation library interface

The one library (OB-03) exposes these operations in every runtime, with the same names and behaviour. Feature code uses nothing else for telemetry.

| Operation | Does | Contract rules |
| --- | --- | --- |
| `span(name, minDepth, fn)` | Opens a span if the active depth allows, records code location, runs `fn`, records or flags its error, ends the span on every path | OB-03, OB-13, OB-20, OB-21, OB-30, OB-31 |
| `wrapRole(role, fn)` | Same as `span`, named and attributed from the feature's declared role | OB-11, OB-90 |
| `newError(type, message, cause?)` | Creates an error with the stack captured here | OB-32 |
| `fromExternal(err)` | Wraps an error entering from a library, runtime or remote call, capturing the stack at this boundary | OB-32a |
| `event(name, attrs)` | Adds a span event after redaction | OB-40, OB-80 |
| `snapshot(point, values)` | Adds a value snapshot at D3, redacted by data class | OB-41, OB-42 |
| `launch(fn)` | Starts concurrent work carrying the current context; records panics | OB-33, OB-50 |
| `log(level, template, attrs)` | Writes a structured log carrying trace, span, code and error fields | OB-60 |
| `activeDepth()` | Returns the depth in force for this request | OB-01, OB-02 |

How each runtime implements these (frame inspection, context carrier, cleanup) is an internal detail of the library, tested by Part X.

### A.3 Changes needed in Testing Contract 3.0 to match this contract (all met by TS-02, TS-07, TS-08, TS-30, TS-42 and tier 4)

| Testing Contract 3.0 says | Conflicts with | Change needed |
| --- | --- | --- |
| Never use synthetic mock adapters | Structure Contract Invariant A forbids fake, in-memory, stub and mock adapters | No tier uses one; every tier that calls a port uses real infrastructure [OBS-003.12] |
| Polling loops sleep a fixed second | Its own rule: bounded retry with exponential backoff | Harness polling uses backoff and a declared total timeout |
| Fixed numbers: unit tests under 1 ms, p95 under 250 ms, 0.00% errors | Integration Contract 0.6: no assumed values | Each becomes a declared parameter with a source (Measurement M-R2) |
| Harness calls `127.0.0.1` | Its own SSRF rule against loopback | Harness resolves the declared test hostname, as its Part IV table already requires |
| No telemetry tier | This contract, Part X | Add a telemetry tier: golden span trees and error-path telemetry tests, run with the end-to-end tier |
| Load tests report p50, p95, p99 only | Measurement M-02, M-03 | Report quantiles with confidence bounds and the sample size used |

### Proof: how often tail sampling can miss an error trace (OB-70, OB-72, OB-73)

**Claim.** Part VIII keeps "every error trace". What the pipeline can prove is a bound: an error trace is lost with probability at most (1 − q) + r\_drop, where q is the quantile used for `decision_wait` and r\_drop the span drop rate. "Every" holds only in the limit q → 1 and r\_drop → 0.

**Assumptions.** T1: all spans of a trace reach one tier-2 instance (OB-70). T2: a trace is kept if any span with an error reaches that instance before its decision, taken `decision_wait` after the first span arrives (VIII.1). T3: A is the time from the trace's first span arriving to its error span arriving, and `decision_wait` >= Q\_q(A). T4: a span is dropped on the way (full SDK queue, OB-73, or pipeline loss) with probability at most r\_drop, measured by the dropped-span counters.

$$
\begin{aligned}
\Pr[\text{error trace lost}] &\le \Pr[A > \text{decision\_wait}] + \Pr[\text{error span dropped}] \le (1 - q) + r_{\text{drop}} \\
\text{decision\_wait} &\ge Q_q(A), \qquad A \le D_{\text{trace}} + t_{\text{export}}
\end{aligned}
$$

[OBS-003.13] **Proof.** By T1 and T2 the trace is lost only if its error span arrives after the decision or never arrives. The first event has probability at most 1 − q by T3, the second at most r\_drop by T4, and the union bound adds them. A trace with several error spans is lost only if all are, so the bound holds for it too. ∎

[OBS-003.14] A is not the trace duration of OB-72 alone: a span reaches the collector after the SDK batch delay t\_export, so `decision_wait` must cover the quantile of duration plus export delay. The late-span ratio E-O4 measures the first term of the bound and the dropped-span counter the second.