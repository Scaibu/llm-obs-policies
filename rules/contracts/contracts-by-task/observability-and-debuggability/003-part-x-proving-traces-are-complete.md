## Proving Traces Are Complete

Completeness is verified in two places: in CI, by running real code against a real collector and trace store to compare emitted span trees and fault paths against expected declarations; and in production, through six continuous measures catching orphan spans, missing layers, missing stacks, and late arrivals.

### Golden Span-Tree Tests (OB-90, MUST)

- **Declared layers decide the expected tree.** Each feature's `context.yml` declares the layers it owns (handler, schema, service, rules, machine, workflow steps, ports, adapters, lifecycles) and any optional branches (such as a cache hit skipping a database call). Expected trees are generated from that declaration so simpler features produce exact smaller trees.
- **Undeclared features are non-compliant, not skipped.** Any feature missing a layer declaration is flagged non-compliant by the completeness checker until declared.
- **Real code, real spans.** End-to-end tests execute real code with the real exporter, collector, and trace store, query the store API, and verify span names, kinds, and parent-child links without mocks.
- **Source location verified.** The same tests verify every span carries `code.function.name`, `code.file.path`, and `code.line.number` matching the exact line calling the wrapper.

### Error-Path Tests (OB-91, MUST)

`[OBS-003.01]` For every external port, injecting a real failure (stopped dependency, real timeout, or real constraint violation) must satisfy all assertions:

```yaml
error_path_test_assertions:
  - "Exactly one exception event recorded on the deepest span where the error appeared"
  - "exception.stacktrace present with top frame matching the origin span code.line.number"
  - "Every ancestor up to the handler marks status ERROR, error.type, and app.error.origin_span_id"
  - "No ancestor records a duplicate exception event for the same error"
  - "Tail-sampling policy in the test collector retains the complete trace"
  - "Matching WARN or ERROR log line carries the same trace_id, span_id, and error fingerprint"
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

### Production Completeness Measures (OB-92, MUST)

**E-O1 Orphan-span ratio.** Spans whose parent ID is missing from their trace, over all spans:

$$
r_{\text{orphan}} = \frac{N_{\text{spans with missing parent}}}{N_{\text{spans}}} \le r_{\text{orphan,max}}
$$

- **Variables:** Counts from the trace store over a window (MEASURED); $r_{\text{orphan,max}}$ DECLARED.
- **Use & limit:** Orphans indicate broken context propagation (such as bare background tasks); evaluate alongside `E-O4` and dropped-span counters because queue drops also create apparent missing parents.

**E-O2 Tree completeness ratio.** Traces at `full` detail whose actual tree contains every span in the route's golden tree:

$$
C = \frac{N_{\text{traces matching golden tree}}}{N_{\text{full traces checked}}} = 1
$$

- **Variables:** Sampled `full`-detail traces checked against golden trees by a scheduled verifier (MEASURED).
- **Use & limit:** Any value below `1` indicates an uninstrumented layer; optional branches such as cache hits must be declared optional in the golden tree.

**E-O3 Error capture ratio.** Error origins carrying both a stack trace and a code line:

$$
K = \frac{N_{\text{origin spans with exception.stacktrace and code.line.number}}}{N_{\text{origin spans}}} = 1
$$

- **Variables:** Origin spans are spans carrying an exception event (MEASURED).
- **Use & limit:** Measures whether failures pinpoint source lines without reading code; any value below `1` is an S2 defect. Static swallowed-error lint catches errors dropped before any span records them.

**E-O4 Late-span ratio.** Spans arriving at tail sampling after their trace's decision:

$$
r_{\text{late}} = \frac{N_{\text{late spans}}}{N_{\text{spans}}} \le r_{\text{late,max}}
$$

- **Variables:** Collector late-span counters (MEASURED).
- **Use & limit:** Rising late spans mean `decision_wait` is shorter than real trace duration plus export delay; long asynchronous sagas run as separate linked traces by design and do not count.

**E-O5 Time to origin.** Time from an alert or report to naming the failing line in drills on seeded faults:

$$
T_{\text{origin}} = t_{\text{line identified}} - t_{\text{alert}}, \qquad Q_q(T_{\text{origin}}) \le T_{\text{origin,target}}
$$

- **Variables:** Drill timings (MEASURED); $T_{\text{origin,target}}$ DECLARED (`declared_time_to_origin_target`).
- **Use & limit:** Primary measure of debuggability, run with engineers unfamiliar with the code.

**E-O6 Tail-sampling buffer size.** By Little's law, traces buffered concurrently equal peak new traces per second times wait duration:

$$
N_{\text{buffer}} \ge \lambda_{\text{traces,peak}} \cdot \text{decision\_wait}
$$

- **Variables:** $\lambda_{\text{traces,peak}}$ = new traces per second at one Tier-2 collector instance (MEASURED); `decision_wait` measured from trace duration plus export batch delay.
- **Use & limit:** Sizes `num_traces`; an undersized buffer evicts traces before their decision, silently losing errors.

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

---

## Lowering Detail Safely

`[OBS-003.02]` Full detail is the default starting point, not a permanent cost. Routes step down only via configuration when evidence proves stability, while error capture and error retention never decrease.

### Step-Down Criteria (OB-100, MUST)

All criteria must hold over a declared observation window before stepping down (`full -> layers -> boundaries`):

```yaml
step_down_eligibility_criteria:
  completeness_ratio_equals_one: true
  error_capture_ratio_equals_one: true
  zero_s1_or_s2_incidents_in_window: true
  zero_new_error_fingerprints_in_recent_releases: true
  lower_depth_drill_meets_time_to_origin_target: true
  cost_exceeds_budget_or_owner_requested: true
auto_revert_to_full_triggers:
  - new_error_fingerprint_detected
  - s1_or_s2_incident_touches_route
  - release_changes_golden_tree
```

### Cost and Overhead Equations

**E-O7 Telemetry volume.** Bytes per second leaving services for traces:

$$
V = \lambda \cdot S(d) \cdot \bar{B}_{\text{span}}
$$

- **Variables:** $\lambda$ = peak requests per second (MEASURED); $S(d)$ = mean spans per request at depth $d$ (MEASURED from golden trees and live traces); $\bar{B}_{\text{span}}$ = mean bytes per span including events and snapshots (MEASURED).
- **Use & limit:** Budget for incident peak retries and fan-out rather than steady average traffic.

`[OBS-003.03]` **E-O8 Request overhead of instrumentation.** Measured, never estimated:

$$
\Delta L_q(d) = Q_q(L \mid d) - Q_q(L \mid \text{boundaries})
$$

- **Variables:** Latency quantiles from the same load test at depth $d$ and at `boundaries` depth (MEASURED).
- **Use & limit:** If $\Delta L_q(d)$ fits inside the route's latency budget, keep detail; otherwise step down for that route only and re-measure after adding layers.

**E-O9 Kept storage.** With kept fraction $k$ from tail sampling and retention $R$ per class:

$$
S_{\text{store}} = \sum_{\text{class}} V \cdot k_{\text{class}} \cdot R_{\text{class}}
$$

- **Variables:** $k_{\text{class}}$ = kept fraction per class (`errors`, `debug`, `slow`, `baseline`, MEASURED); $R_{\text{class}}$ DECLARED.

### Removing an Instrumentation Layer (OB-101, MUST)

1. Lower depth by configuration first and run for the declared observation window.
2. Confirm `E-O2` golden-tree completeness and `E-O5` drill results at the lower depth.
3. Adjust the wrapper's minimum depth threshold in the shared instrumentation library (one place), never in feature code.
4. Update golden trees under two-person review.

`[OBS-003.04]` Error capture at origin, code locations on remaining spans, two-layer redaction, and keep-all-errors sampling are never removed.

### Automatic Safety Limit (OB-102, MUST)

#### Definitions
- **Ingest Ceiling (`obs.ingest_ceiling`):** Maximum safe telemetry byte rate per second and collector queue fill derived from collector and storage capacity.
- **Overhead Ceiling (`obs.overhead_ceiling`):** Maximum added instrumentation latency derived from the route's telemetry latency budget.

#### Data Model (`yaml`)
```yaml
automatic_safety_ceilings:
  obs.ingest_ceiling:
    measured_by: [service_telemetry_bytes_per_sec, collector_queue_fill]
    derived_from: maximum_safe_collector_and_storage_utilization
  obs.overhead_ceiling:
    measured_by: continuous_latency_delta_between_active_depth_and_boundaries
    derived_from: share_of_route_hop_budget_allocated_to_telemetry
```

#### Technical Mechanics

`[OBS-003.05]` Detail is the default, but telemetry must never degrade system stability. `[OBS-003.06]` Automatic step-down never drops below `boundaries`, never disables the instrumentation library, and never overrides an authorized per-request debug flag.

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

---

## Rules for AI Code Generators, Pre-Merge Checks, and CI Gates

`[OBS-003.07]` When code is generated by agents, humans review behavior through traces. Agents never write raw telemetry SDK calls; they use the shared wrapper library, and CI proves completeness with golden trees.

### Agent Rules & CI Verification (OB-110 to OB-112, MUST)

#### Definitions
- **Instrumentation Boundary:** Feature code interacts solely with `src/infra/observability/instrument`, preventing direct vendor SDK imports.
- **Pre-Merge & CI Gates:** Automated lint and end-to-end verification checks blocking merges on SDK boundary leaks, golden-tree mismatches, port error failures, swallowed errors, bare concurrency, secret leaks, or deprecated code attribute names.

#### Data Model (`yaml`)
```yaml
ci_observability_gates:
  sdk_import_boundary:
    mechanism: import_boundary_linter
    fails_on: tracing_or_logging_sdk_imported_outside_observability_library
  golden_span_trees:
    mechanism: end_to_end_tests_against_real_trace_store
    fails_on: [missing_span, extra_span, wrong_parent, missing_code_location_attributes]
  error_path_invariants:
    mechanism: real_port_failure_injection_tests
    fails_on: any_error_path_assertion_failure
  swallowed_errors_and_bare_concurrency:
    mechanism: static_language_lint_rules
    fails_on: [empty_catch, discarded_error_value, bare_concurrency_primitive]
  redaction_fuzzing:
    mechanism: attribute_fuzzing_with_declared_secret_patterns
    fails_on: any_secret_pattern_reaching_exporter
  deprecated_code_attributes:
    mechanism: attribute_name_lint
    fails_on: [code.lineno, code.filepath, code.function, code.namespace]
```

#### Technical Mechanics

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

- **OB-110 Agent rules:** Always use `src/infra/observability/instrument`, construct errors with stack capture, wrap every new role file, update golden trees and add port error-path tests in the same change, classify new attributes, and stop if a feature requires disallowed sensitive data. Never skip wrappers, swallow errors, spawn bare concurrency, or embed dynamic values in span names or log templates.
- **OB-111 Pre-merge checklist:**
  - [ ] All spans created via instrumentation library; SDK imports restricted to `src/infra/observability/`
  - [ ] Golden span trees updated and passing for every changed route, consumer, and lifecycle
  - [ ] Spans carry `code.function.name`, `code.file.path`, `code.line.number`; resources carry `service.version` and `app.build.revision`
  - [ ] Error-path tests pass: single origin exception with stack, ancestors flagged, zero duplicates, trace retained
  - [ ] Zero swallowed errors, bare concurrency primitives, or unstructured prints
  - [ ] Attributes classified and redaction tests passing with zero Layer-2 redactions in the test collector
  - [ ] Async hops propagate context via outbox rows and message headers; logs use constant templates with trace, span, code, and error fields

---

## Edge Cases That Break Span Trees

#### Definitions
- **Structural Tree Failures:** Code or pipeline misconfigurations (bare concurrency, dropped async context, stripped headers, mismatched head/tail sampling, unclosed spans, duplicate error events, swallowed errors, clock skew, unbounded loops) that fragment or blind traces.
- **Production Scale & Residency Failures:** Live operational conditions (span-budget overflows, collector restarts, store outages, multi-build mid-request deploys, high-cardinality keys, dynamic error messages, multi-tenant batches, regional data-residency boundaries) handled by library and collector safeguards.

#### Data Model (`yaml`)
```yaml
edge_case_resolutions:
  structural_cases:
    bare_concurrency_primitive:
      symptom: orphan_spans_or_truncated_tree
      resolution: launch_helpers_propagating_context_plus_lint
    lost_async_callback_context:
      symptom: child_spans_become_new_roots
      resolution: explicit_context_passed_into_wrapper_asserted_by_tests
    proxy_strips_traceparent:
      symptom: each_service_starts_new_trace
      resolution: gateway_header_allowlist_flagged_by_completeness_check
    inconsistent_head_sampling:
      symptom: partial_trees_with_missing_parent_or_child
      resolution: always_on_parent_based_head_sampling_tail_decisions_only
    split_tier2_routing:
      symptom: partial_traces_and_dropped_errors
      resolution: tier1_load_balancing_by_trace_id
    trace_longer_than_decision_wait:
      symptom: late_spans_missing_from_kept_traces
      resolution: size_decision_wait_from_measured_durations_and_split_long_sagas
    unbounded_fanout_or_loops:
      symptom: viewer_truncation_or_oversized_traces
      resolution: bounded_child_spans_then_counters_or_linked_batch_chunks
    unclosed_span:
      symptom: unbounded_durations_and_memory_growth
      resolution: wrapper_cleanup_on_all_paths_plus_leak_counter
    duplicate_error_recording:
      symptom: noisy_exception_events_hiding_origin
      resolution: record_once_mark_error_recorded_ancestors_flag_only
    swallowed_or_converted_error:
      symptom: green_trace_for_failed_request
      resolution: typed_results_lint_and_result_driven_span_status
    background_task_panic:
      symptom: silent_failure_or_untraced_crash
      resolution: task_wrapper_recovers_records_stack_and_marks_root_error
    host_clock_skew:
      symptom: child_appears_earlier_than_parent
      resolution: monotonic_host_clocks_plus_skew_monitoring
    library_or_generated_top_stack_frame:
      symptom: origin_points_inside_third_party_code
      resolution: boundary_wrap_records_application_frame_while_preserving_full_stack
    inlined_release_frames:
      symptom: slight_line_number_drift
      resolution: preserve_line_tables_in_builds_and_test_release_locations
    retries_masking_initial_failure:
      symptom: only_final_success_visible
      resolution: child_span_per_attempt_plus_error_recovered_event_on_parent
    telemetry_backend_outage:
      symptom: missing_telemetry_during_incident
      resolution: bounded_buffers_drop_counters_alerts_and_non_blocking_requests
    secret_in_exception_message:
      symptom: sensitive_data_leak_to_trace_store
      resolution: exception_messages_pass_scrubber_and_layer2_counters
  production_cases:
    span_budget_exceeded:
      symptom: store_rejects_or_truncates_complex_trace
      resolution: enforce_per_trace_span_budget_emitting_counters_and_trace_truncated_while_keeping_error_spans
    collector_policy_change_mid_incident:
      symptom: missing_error_traces_during_change_window
      resolution: audited_versioned_policies_with_immutable_keep_all_errors_rule
    collector_restart_pending_decisions:
      symptom: pending_traces_and_errors_lost
      resolution: graceful_shutdown_flushes_pending_as_kept_rolling_restarts_and_lost_trace_alerts
    trace_store_unavailable:
      symptom: empty_trace_viewer_during_outage
      resolution: collector_disk_buffer_plus_structured_logs_carrying_trace_span_code_and_error_fields
    user_report_without_trace_id:
      symptom: no_direct_trace_link
      resolution: response_X_Trace_Id_short_error_ref_and_tenant_route_window_fingerprint_search
    mid_request_deploy_two_builds:
      symptom: spans_from_mixed_versions_in_one_trace
      resolution: per_span_service_version_and_app_build_revision_driving_source_links
    high_cardinality_attribute:
      symptom: exploding_index_and_storage_cost
      resolution: allowlist_and_cardinality_counters_dropping_and_reporting_offending_keys
    identifiers_in_error_messages:
      symptom: fingerprint_flooding_per_occurrence
      resolution: constant_templates_and_fingerprint_computed_only_from_type_and_origin_location
    debug_flag_burst:
      symptom: telemetry_load_surge
      resolution: per_principal_rate_limits_counted_against_ingest_ceiling
    multi_tenant_batch_span:
      symptom: cross_tenant_visibility_leak
      resolution: batch_spans_hold_counts_only_item_children_carry_tenant_id_and_viewer_filters
    regional_tenant_data_residency:
      symptom: cross_region_telemetry_export
      resolution: regional_collectors_and_stores_routed_by_tenant_allowed_regions
```

#### Technical Mechanics
- `[OBS-003.08]` Wrappers guarantee span termination on every exit path and increment leak counters on anomalies.
- `[OBS-003.09]` Telemetry outages never block business requests; bounded queues drop and alert via drop counters.
- `[OBS-003.10]` Fingerprints exclude variable error messages and compute strictly from `error.type` and origin location.
- `[OBS-003.11]` Regional collectors route and store tenant telemetry strictly within allowed residency regions.

---

## Incident Records and Prevention Alerts (OB-113, OB-114)

#### Definitions
- **Incident Closure Record:** A mandatory record tying affected trace IDs to unblock, root-cause fix, and class-prevention steps with actors, timestamps, repair actions, and closing test/alert evidence.
- **Prevention Alerts:** Ten continuous operational alerts detecting stalled states, expired locks, unresolved outcomes, stale overrides, unparseable reads, replication lag, paused dependencies, boundary leaks, event version mismatches, and invariant violations.

#### Data Model (`yaml`)
```yaml
incident_and_prevention_governance:
  incident_record:
    rule_id: OB-113
    required_fields:
      - affected_trace_ids
      - unblock_step_with_time_and_actor
      - root_cause_fix_with_time_and_actor
      - prevent_class_step_with_time_and_actor
      - repair_commands_or_overrides_used
      - closing_test_and_alert
    closure_condition: "all three remediation steps recorded"
  prevention_alerts:
    rule_id: OB-114
    alert_triggers:
      - waiting_state_past_timeout
      - expired_reservation_lease_or_lock_still_held
      - unknown_outcome_older_than_resolve_deadline
      - override_past_expiry_still_read
      - release_reading_unparseable_data
      - copy_lag_above_core_sync_max_lag
      - dependency_paused_beyond_runbook_limit
      - write_outside_atomic_unit
      - event_version_mismatch_at_consumer
      - domain_invariant_violation
```

#### Technical Mechanics
- Incidents cannot be marked closed until affected `trace_id` values and all three Core Domain `DM-111` steps are recorded alongside the closing regression test and prevention alert.

---

## Appendix

### Instrumentation Library Interface

#### Definitions
- **Uniform Runtime Surface:** The single cross-language instrumentation interface exposed by `src/infra/observability/instrument` so feature code behaves identically across runtimes.

#### Data Model (`yaml`)
```yaml
instrumentation_library_api:
  operations:
    span:
      signature: "span(name, minDepth, fn)"
      behaviour: "opens span if active depth allows, captures caller location, runs fn, records or flags errors, closes span on every path"
    wrapRole:
      signature: "wrapRole(role, fn)"
      behaviour: "opens span named and attributed from feature context role declaration"
    newError:
      signature: "newError(type, message, cause?)"
      behaviour: "constructs error capturing full stack trace at creation site"
    fromExternal:
      signature: "fromExternal(err)"
      behaviour: "wraps external library, runtime, or remote error capturing boundary stack while preserving original cause"
    event:
      signature: "event(name, attrs)"
      behaviour: "attaches redacted span event"
    snapshot:
      signature: "snapshot(point, values)"
      behaviour: "attaches data-class-redacted value snapshot at full detail"
    launch:
      signature: "launch(fn)"
      behaviour: "starts concurrent work propagating active context and recording panics"
    log:
      signature: "log(level, template, attrs)"
      behaviour: "writes structured log populated with trace, span, code location, and error fields"
    activeDepth:
      signature: "activeDepth()"
      behaviour: "returns effective depth level for the current request"
```

#### Technical Mechanics
- Runtime-specific frame inspection, context carriers, and deterministic cleanup live exclusively inside the library implementation and are verified by the end-to-end golden-tree and error-path tests.

### Testing Contract Alignment

#### Definitions
- **Real-Infrastructure Verification Alignment:** Updates aligning companion Testing Contract expectations with zero-mock, declared-parameter, and telemetry-tier verification rules.

#### Data Model (`yaml`)
```yaml
testing_contract_alignment:
  mock_adapters:
    rule: "forbidden across every tier calling a port; real infrastructure containers required"
  polling_loops:
    rule: "bounded exponential backoff with declared total timeout instead of fixed sleeps"
  numeric_thresholds:
    rule: "all timing and error-rate budgets declared as sourced parameters rather than hardcoded constants"
  loopback_addressing:
    rule: "harness resolves declared test hostname rather than raw loopback IP"
  telemetry_test_tier:
    rule: "mandatory golden span-tree and error-path telemetry assertions executed with end-to-end tier"
  load_test_quantiles:
    rule: "report measured quantiles with confidence bounds and sample sizes"
```

#### Technical Mechanics
- `[OBS-003.12]` Every test tier exercising a port runs against real infrastructure rather than synthetic mocks, fakes, stubs, or in-memory adapters.

### Proof: Tail-Sampling Error-Trace Loss Bound

**Claim.** Tail sampling retains every error trace in the limit as the wait-window quantile $q \to 1$ and the pipeline drop rate $r_{\text{drop}} \to 0$. For finite systems, error-trace loss probability is bounded by $(1 - q) + r_{\text{drop}}$.

**Assumptions.** All spans of a trace reach one Tier-2 instance; a trace is kept if any error span reaches that instance before `decision_wait`; $A$ is the time from first span arrival to error span arrival with $\text{decision\_wait} \ge Q_q(A)$; and spans are dropped along the pipeline with probability at most $r_{\text{drop}}$.

$$
\begin{aligned}
\Pr[\text{error trace lost}] &\le \Pr[A > \text{decision\_wait}] + \Pr[\text{error span dropped}] \le (1 - q) + r_{\text{drop}} \\
\text{decision\_wait} &\ge Q_q(A), \qquad A \le D_{\text{trace}} + t_{\text{export}}
\end{aligned}
$$

`[OBS-003.13]` **Proof.** The trace is lost only if its error span arrives after the decision or is dropped in transit; the first event occurs with probability at most $1 - q$, the second with probability at most $r_{\text{drop}}$, and the union bound adds them.

`[OBS-003.14]` $A$ includes both trace duration $D_{\text{trace}}$ and SDK export batch delay $t_{\text{export}}$, so `decision_wait` must cover their combined quantile. Late-span ratio `E-O4` measures the first term of the bound and the dropped-span counter measures the second.
