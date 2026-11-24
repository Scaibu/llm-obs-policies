# Feature Implementation Guide

Function structure, design patterns, and request flow for every file in a backend feature.

- **Scope:** the shared kernel, the 21 system design patterns it provides, 9 database design patterns, 9 deployment design patterns, and the complete file structure and function structure of every feature file: middleware, handlers, schema, service, rules, ports, and adapters.
- **Failure focus:** every pattern includes a failure analysis: the failures it handles, the failures it causes when misused, how to configure it, the signals to watch, and how to test it.
- **Relationship to other documents:** this guide implements the Feature Structure Contract (v2.1) and the Composable Parts Architecture. Where it depends on the proposed v2.2 amendments, it says so.
- **Language:** none assumed. Every structure here is a function structure, not code.

---

## Contents

1. [How to read this guide](#1-how-to-read-this-guide)
2. [The path of a request](#2-the-path-of-a-request)
3. [Anatomy of a feature file](#3-anatomy-of-a-feature-file)
4. [Kernel foundations](#4-kernel-foundations)
5. [The 21 design patterns](#5-the-21-design-patterns)
6. [Where each pattern belongs](#6-where-each-pattern-belongs)
7. [Database design patterns](#7-database-design-patterns)
8. [Deployment design patterns](#8-deployment-design-patterns)
9. [Middleware](#9-middleware)
10. [Handlers](#10-handlers)
11. [Schema](#11-schema)
12. [Service](#12-service)
13. [Rules](#13-rules)
14. [Ports](#14-ports)
15. [Adapters](#15-adapters)
16. [Cross-feature and cross-domain usage](#16-cross-feature-and-cross-domain-usage)
17. [Key rules and corrections](#17-key-rules-and-corrections)
18. [Open items](#18-open-items)
---

## 1. How to read this guide

The guide follows the same order a request does. It starts with the shared kernel that every feature depends on, describes the 21 design patterns that kernel provides, then the database and deployment design patterns, and then walks through each feature file from the outermost layer (middleware) to the innermost (adapters). Each file is shown twice: its file structure (what it contains) and its function structure (what its functions call).

Every structure block uses the same notation.

- `name(params) → Return` is a function and what it returns.
- Indented children are the functions it calls, listed in **execution order**.
- `(error path)` groups functions that run only when something fails.
- `(rejected path)` groups functions that run when work is refused before it starts.
- Tags describe the concern each function serves:
  - `[trace]` tracing
  - `[error]` error creation, classification, recording, or mapping
  - `[log]` structured logging
  - `[metric]` metrics
  - `[kernel]` provided by the shared kernel
  - `[cross]` a call into another file, layer, or feature
  - `[v2.2]` depends on the proposed v2.2 contract amendments

Placeholders stand for names that change from feature to feature.

- `<f>` and `<F>`: the feature name, lowercase and capitalized
- `<Entity>` and `<Entities>`: the feature's main entity, singular and plural
- `<Operation>` and `<operation>`: an operation name
- `<TRANSITION>`: a state machine transition
- `<Event>`: an event this feature emits
- `<ExternalEvent>`: an event this feature consumes from another domain
- `<Effect>`: an action scheduled to run after commit
- `<Dependency>` and `<Action>`: an external system and the operation called on it
- `<Process>`: a long-running, multi-step process
- `<otherF>`: another feature in the same system
- `<db>`, `<cache>`, `<store>`, `<engine>`: implementation names, as in Invariant A

Names that never change come from the kernel or the contract: `Result`, `UnitOfWork`, `RuleTable`, `StateMachine`, `RequestContext`, `ctx`, `span`, and the `FLOW_*` query constants.

---

## 2. The path of a request

Every request travels through the same layers, and each layer has exactly one job. A layer only calls the layer below it.

```mermaid
flowchart TD
    IN["Ingress<br/>HTTP, gRPC, event, CLI, another feature"] --> MW["Middleware<br/>trace, errors, context, auth, admission"]
    MW --> HD["Handler<br/>decode, validate, dispatch, encode"]
    HD --> SC["Schema<br/>raw input to typed input"]
    SC --> SV["Service<br/>idempotency, transaction, decisions, save, outbox"]
    SV --> DM["Rules, machine, workflow<br/>pure decisions"]
    SV --> PT["Ports<br/>abstract outbound contracts"]
    PT --> AD["Adapters<br/>real I/O wrapped in resilience patterns"]
    AD --> OW["Outside world<br/>database, cache, external systems,<br/>storage, search, other features"]
```

Two more flows run after the response has been sent. The outbox relay publishes the events and effects the service recorded inside its transaction, and event handlers receive those messages, whether they come from other domains or are effects the feature scheduled for itself.

```mermaid
sequenceDiagram
    participant S as Service
    participant DB as Database
    participant R as Outbox relay
    participant L as Durable log
    participant H as Event handler
    S->>DB: one transaction: state + events + effects + idempotency record
    S-->>S: respond to caller
    R->>DB: claim unpublished rows
    R->>L: publish (ordered per entity)
    R->>DB: mark published
    L->>H: deliver message
    H->>H: deduplicate, dispatch to service, decide acknowledgement
```

Every function in this guide exists to make one of these steps correct, observable, or resilient to failure.

---

## 3. Anatomy of a feature file

Every file in a feature is described in two parts, because they answer two different questions.

- **File structure** answers *what does this file contain?* It lists the file's header, imports, constants, local types, injected dependencies, and exports. None of these are functions; they are the file's layout.
- **Function structure** answers *what happens when this file runs?* It lists the public functions, the private functions grouped by purpose, and what each function calls, in execution order.

Every file has the same file structure, in the same order, so anyone can open any file and know where to look.

```
File structure
<file>
├── header          the algorithm blueprint: public functions in call order
│                   (the contract forbids inline comments, so this is the documentation)
├── imports         one entry per line, grouped by origin
│   ├── kernel
│   ├── contracts
│   ├── domain
│   ├── ports
│   └── external libraries
├── constants       span names, metric names, limits, policies, tables (one per line)
├── local types     types used only inside this file (one per line)
├── dependencies    what the constructor or factory receives (one per line)
└── exports         what other files may use
```

Every file also has the same function structure: public functions first, then private functions grouped by purpose.

```
Function structure
├── public
│   └── <publicFunction>(params) → Return
│       └── the functions it calls, in execution order
└── private
    ├── <purpose group>
    │   └── <privateFunction>(params) → Return
    └── <purpose group>
        └── <privateFunction>(params) → Return
```

Two rules apply to both structures.

- **Names explain intent.** Because the contract forbids inline comments, a well-named private function is the only documentation a step gets. A reader should understand what a function does from its name and the names of the functions it calls.
- **One verb means one thing.** The same verb is used for the same kind of step across every feature.
  - `extract`: read a raw value from a carrier (header, envelope, arguments)
  - `resolve`: derive a value from several possible sources
  - `decode`: transport format to plain object
  - `validate`: plain object to typed input, or field errors
  - `ensure`: check a precondition and return an error if it fails
  - `check`: query something and return one of several outcomes
  - `authorize`: make a permission decision
  - `load`: read through a port
  - `transition`: take a state machine step
  - `evaluate`: run a rule table
  - `apply`: compute a new entity value, purely
  - `save` and `insert`: write through a port
  - `enqueue`: add to the outbox inside a transaction
  - `record`: store a fact (idempotency record, span error, audit entry)
  - `dispatch`: call the service from a handler
  - `encode` and `emit`: produce output for the caller
  - `map`: convert one shape or error into another

---

## 4. Kernel foundations

The shared kernel in `src/shared/kernel` contains the plumbing every feature needs. The contract says features must never redefine plumbing, so tracing, error types, request context, and every design pattern live here once.

This section covers the three foundations the patterns are built on: observability, errors, and context.

### 4.1 Observability

Observability answers three different questions.

- **Tracing** shows the path one request took and where its time went.
- **Logging** records what happened where a decision or failure was handled.
- **Metrics** show how the whole system behaves over time.

The central function is `withSpan`. It opens a span, runs a function, records the outcome, catches anything unexpected, and always closes the span. Every layer uses it, which makes the contract's rule of one span per layer automatic. `recordErrorOnce` prevents a single error from being recorded again at every layer it passes through.

```
kernel/telemetry/tracing
├── startSpan(name, ctx, kind) → Span
├── withSpan(name, ctx, kind, fn) → Result
│   ├── startSpan(name, ctx, kind)                          [trace]
│   ├── baseAttributes(ctx) → map                           [trace]
│   ├── setSpanAttributes(span, map)                        [trace]
│   ├── fn(span, childCtx)
│   ├── setSpanResult(span, result)                         [trace]
│   ├── (error path)
│   │   ├── recordErrorOnce(span, thrown)                   [trace][error]
│   │   ├── internal(thrown)                                [error]
│   │   ├── logError(ctx, "unexpected", fields)             [log]
│   │   └── incrementCounter("<layer>.unexpected", attrs)   [metric]
│   ├── recordDuration("<layer>.duration", ms, attrs)       [metric]
│   └── endSpan(span)                                       [trace]
├── setSpanResult(span, result) → void
├── recordErrorOnce(span, err) → void
│   └── redactError(err) → SafeError                        [error]
├── setSpanAttributes(span, map) → void
├── addSpanEvent(span, name, attrs) → void
├── endSpan(span) → void
├── injectTraceContext(carrier, span) → carrier
├── extractTraceContext(carrier) → TraceParent | none
└── linkSpan(span, otherTraceParent) → void

kernel/telemetry/logging
├── logInfo(ctx, message, fields) → void
├── logWarn(ctx, message, fields) → void
├── logError(ctx, message, fields) → void
├── withLogFields(ctx, fields) → ctx
└── redactFields(fields) → fields

kernel/telemetry/metrics
├── incrementCounter(name, attrs) → void
├── recordDuration(name, ms, attrs) → void
├── setGauge(name, value, attrs) → void
└── boundedAttribute(value, allowed) → string
```

Three placement rules keep observability useful instead of noisy.

- **Spans:** one per layer, per public function. Private steps inside a layer add events and attributes to the layer's span instead of opening new spans. Span kinds are `SERVER` for HTTP and gRPC ingress, `CONSUMER` for events, `INTERNAL` for the CLI, internal calls, service, rules, machine, and workflow, `CLIENT` for adapters, and `PRODUCER` for the outbox relay.
- **Logs:** each handler writes exactly one completion log per request. Adapters log a warning for each failure they convert. Unexpected errors are logged once, where they are caught. Payloads, secrets, raw queries, and raw driver messages are never logged.
- **Metrics:** label values must come from a bounded set. User identifiers, entity identifiers, and raw URLs never appear as labels, because each unique value creates a new time series.

### 4.2 Errors and results

Expected outcomes, such as "not found" or "a business rule rejected this," are not exceptions. They are returned as `Result.err(...)` values that every layer can inspect and pass on. Exceptions are reserved for things that are genuinely unexpected; they are caught at layer boundaries and converted into an `internal` error.

There are two families of errors.

- **Domain errors** are returned by the service and translated by handlers for each kind of caller.
- **Port errors** are returned by adapters. Each one states whether retrying could help and whether it counts as an infrastructure failure, which decides whether it affects circuit breakers.

```
kernel/errors
├── results
│   ├── ok(value) → Result
│   ├── err(error) → Result
│   ├── isOk(result) → bool
│   ├── isErr(result) → bool
│   ├── mapResult(result, fn) → Result
│   └── andThen(result, fn) → Result
├── domain errors
│   ├── invalidInput(fieldErrors) → DomainError
│   ├── invalidContext(field) → DomainError
│   ├── unauthenticated() → DomainError
│   ├── forbidden() → DomainError
│   ├── notFound(code) → DomainError
│   ├── businessRule(code) → DomainError
│   ├── conflict() → DomainError
│   ├── idempotencyConflict() → DomainError
│   ├── rateLimited(retryAfter) → DomainError
│   ├── overloaded(retryAfter) → DomainError
│   ├── dependencyUnavailable(retryAfter?) → DomainError
│   ├── deadlineExceeded() → DomainError
│   └── internal(cause) → DomainError
├── port errors
│   ├── retryablePortError(code, cause, retryAfter?) → PortError
│   ├── permanentPortError(code, cause) → PortError
│   └── circuitOpenError(dependency) → PortError
├── classification
│   ├── isRetryable(err) → bool
│   ├── isInfrastructureFailure(err) → bool
│   ├── mapPortError(err) → DomainError
│   └── redactError(err) → SafeError
└── safety
    └── tryCatch(fn, onThrow) → Result
```

How errors are caught, by layer:

- **Adapters** catch raw input/output failures and convert them to `PortError`. This is the only place driver and network exceptions are expected.
- **Every layer** catches unexpected exceptions at its boundary (the contract's Rule 9), records them once, and converts them to `internal`.
- **Expected outcomes** are never thrown and never caught; they travel as `Result` values.
- **Each error is recorded on a span once and logged once,** at the layer that handles it.

### 4.3 Context and deadlines

Every request carries a context: who is calling, which tenant, the trace, the idempotency key, and the deadline. The deadline is an absolute timestamp, not a duration. As a request passes through layers and calls other systems, the time left shrinks naturally, and every timeout is derived from what actually remains. This prevents a request from continuing long after its caller has given up.

```
kernel/context
├── buildRequestContext(ingress, route) → RequestContext                [v2.2]
│   └── fields: traceId, requestId, correlationId, causationId,
│               deadline, idempotencyKey, principal, tenant, now
├── deriveChildContext(callerCtx, span) → RequestContext
├── withIdempotencyKey(ctx, key) → RequestContext
├── ensureDeadline(ctx) → Result<void, DeadlineExceeded>
├── remainingTime(ctx) → Duration
├── effectiveTimeout(limit, ctx) → Duration
└── cancellationFor(ctx) → CancellationSignal
```

The kernel also provides security and configuration functions used by middleware and services.

```
kernel/security
├── verifyToken(token) → Result<Claims, Unauthenticated>
│   ├── keySet.get(keyId) → Key | none
│   ├── refreshKeySetOnce() → void
│   ├── verifySignature(token, key) → bool
│   ├── verifyExpiry(claims, now) → bool
│   └── verifyAudience(claims) → bool
├── verifyProducer(source, allowList) → Result<Claims, Unauthenticated>
├── toPrincipal(claims) → Principal
├── resolveTenant(claims) → TenantId
├── hasScopes(principal, required) → bool
└── ensureNoEscalation(callerPrincipal, principal) → Result<void, Forbidden>

kernel/config
├── getConfig(namespace) → TypedConfig
├── onConfigChange(namespace, handler) → void
├── validateConfig(config, schema) → errors
├── isEnabled(flag, ctx) → bool
├── getVariant(flag, ctx) → Variant
└── recordExposure(flag, variant, ctx) → void

kernel/handler
├── mapErrorToHttp(err) → {status, problem}
├── mapErrorToGrpc(err) → {code, details}
├── mapErrorToAck(err, attempt, maxAttempts) → Commit | Retry | DeadLetter
├── mapErrorToExitCode(err) → int
├── buildProblem(err, traceId) → ProblemDetails
└── buildEnvelope(dataOrProblem, traceId) → Envelope
```

---

## 5. The 21 design patterns

The kernel provides 21 system design patterns. Each one solves a specific failure mode of distributed systems, and each one causes harm when used in the wrong place. This section describes each pattern on its own terms; [Section 6](#6-where-each-pattern-belongs) says where each one belongs.

The patterns fall into six groups.

- **Protecting outbound calls:** 1 Timeout, 2 Retry with backoff and jitter, 3 Retry budget, 4 Circuit breaker, 5 Bulkhead, 6 Fallback, 7 Hedged requests
- **Protecting the service:** 8 Rate limiting, 9 Load shedding, 10 Backpressure
- **Data access:** 11 Cache-aside with single-flight, 12 Optimistic concurrency, 13 Unit of work
- **Exactly-once effects:** 14 Idempotency key, 15 Transactional outbox, 16 Idempotent consumer, 17 Dead-letter queue
- **Coordination:** 18 Saga, 19 Leader election with fencing
- **Lifecycle:** 20 Health checks, 21 Graceful shutdown

Each pattern is described the same way: the problem, the solution, when to use it, when not to, where it lives, its function structure, and a failure analysis covering the failures it handles, the failures it causes when misused, configuration, signals to watch, and how to test it. Database patterns are in [Section 7](#7-database-design-patterns) and deployment patterns in [Section 8](#8-deployment-design-patterns).

### 5.1 Protecting outbound calls

#### Pattern 1: Timeout

**Problem.** A dependency that hangs, rather than failing, holds a request open indefinitely. Nothing downstream ever records a failure, so nothing reacts.

**Solution.** Bound every outbound call by the smaller of a fixed limit and the time remaining before the request's deadline, and cancel the call when that time is up.

- **Use when:** every outbound call, without exception.
- **Do not use:** a fixed timeout that ignores the request deadline.
- **Lives in:** `kernel/resilience/timeout`, applied innermost in every adapter pipeline.

```
withTimeout(port, limit) → Port
└── executeWithTimeout(fn, ctx, limit) → Result
    ├── effectiveTimeout(limit, ctx) → Duration                 [kernel]
    ├── cancellationFor(ctx) → CancellationSignal               [kernel]
    ├── fn(signal)
    └── (error path)
        ├── retryablePortError("timeout")                       [error]
        ├── addSpanEvent(span, "timeout", {limitMs})            [trace]
        └── incrementCounter("resilience.timeouts", attrs)      [metric]
```

**Failure analysis**

- **Failures it handles**
  - A dependency that accepts the connection and then never responds.
  - A slow query or call that would otherwise hold a worker, a connection, and the caller's request indefinitely.
  - A request that continues working after its caller has already given up, wasting capacity on an answer nobody will read.
- **Failures it causes when misused**
  - A timeout longer than the caller's deadline: work continues after the caller has left, and capacity is consumed for nothing.
  - A timeout shorter than the dependency's normal latency: healthy calls fail, retries multiply, and load rises.
  - A timeout without cancellation: the caller stops waiting but the work keeps running in the background.
- **Configuration**
  - Set the fixed limit near the dependency's 99th-percentile latency plus a margin, never above the route's timeout budget.
  - Keep a small safety margin before the deadline so the error can still be returned in time.
- **Signals**
  - `resilience.timeouts` by dependency, and the share of calls that time out.
  - Latency percentiles approaching the limit, which indicate the limit is too tight or the dependency is degrading.
- **How to test**
  - Inject a dependency that never responds; the call must fail with `timeout` within the limit.
  - Start a call with an almost-expired deadline; it must fail with `deadlineExceeded` without calling.

#### Pattern 2: Retry with backoff and jitter

**Problem.** Many failures are transient: a dropped connection, a brief overload, a leader election in the dependency. Failing the whole request on the first transient error is unnecessary.

**Solution.** Retry, but only when all four conditions hold: the error is retryable, repeating the call is safe (a read, or a write carrying an idempotency key), there is enough time left before the deadline, and the retry budget (Pattern 3) allows it. Delays grow exponentially with random jitter, so that many callers do not retry in lockstep. A `Retry-After` hint from the dependency is always respected.

- **Use when:** reads, and writes that carry an idempotency key, outside a database transaction.
- **Do not use:** inside a database transaction, where a retried statement may run on a connection whose transaction is already gone; on writes without an idempotency key; at ingress.
- **Lives in:** `kernel/resilience/retry`.

```
createRetryPolicy(config) → RetryPolicy
    config: maxAttempts · baseDelay · maxDelay · retryOn(err)

withRetry(port, policy, budget) → Port
└── executeWithRetry(fn, policy, budget, ctx, span) → Result
    ├── fn()
    ├── shouldRetry(err, ctx, attempt, policy) → bool           [error]
    │   ├── isRetryable(err) → bool                             [kernel]
    │   ├── isSafeToRepeat(operation, ctx) → bool
    │   ├── withinMaxAttempts(attempt, policy) → bool
    │   └── remainingTime(ctx) → Duration                       [kernel]
    ├── budget.tryAcquire() → bool                              (Pattern 3)
    ├── computeBackoff(attempt, policy, err) → Duration
    │   ├── exponentialDelay(attempt, base, max) → Duration
    │   ├── fullJitter(delay) → Duration
    │   └── respectRetryAfter(err, delay) → Duration
    ├── sleepUntil(delay, ctx) → void
    ├── addSpanEvent(span, "retry", {attempt, delayMs, code})   [trace]
    ├── incrementCounter("resilience.retries", attrs)           [metric]
    └── (error path)
        └── addSpanEvent(span, "retry.exhausted" | "retry.budget_exhausted")   [trace]
```

**Failure analysis**

- **Failures it handles**
  - Dropped connections, connection resets, and brief network partitions.
  - Short overloads that return 429 or 503 and recover within seconds.
  - A dependency failover or leader election that makes a few calls fail.
- **Failures it causes when misused**
  - **Duplicate side effects:** retrying a write without an idempotency key can charge, send, or create twice.
  - **Broken atomicity:** retrying a statement inside a transaction runs it on a new connection outside the original transaction.
  - **Retry storms:** retries at several layers multiply load on a dependency that is already struggling.
  - **Lockstep retries:** without jitter, many callers retry at the same instant and recreate the overload.
  - **Retrying permanent errors:** wasted time and load for a call that can never succeed.
- **Configuration**
  - Two or three attempts is usually enough; more attempts mainly add latency.
  - Base delay of tens of milliseconds, a maximum delay well below the timeout budget, full jitter.
  - Retry only on errors classified as retryable; always honor `Retry-After`.
- **Signals**
  - `resilience.retries` by dependency and attempt number; a rising share of second and third attempts means the dependency is degrading.
  - Span events `retry.exhausted` and `retry.budget_exhausted`.
- **How to test**
  - Fail the first attempt with a retryable error; the second must succeed and exactly one side effect must occur.
  - Fail with a permanent error; no retry may happen.
  - Run a write without an idempotency key; no retry may happen.

#### Pattern 3: Retry budget

**Problem.** Fixed retry counts multiply across layers. Three retries at each of four hops can turn one request into dozens on the deepest service, which is how retry storms turn a partial outage into a total one.

**Solution.** Allow retries only up to a fixed share of normal traffic, for example ten percent, with a small minimum per second. When the budget is spent, failures are returned immediately instead of retried.

- **Use when:** together with every retry policy.
- **Do not use:** as a replacement for checking whether a retry is safe.
- **Lives in:** `kernel/resilience/retry`.

```
createRetryBudget(ratio, minPerSecond) → RetryBudget
├── recordRequest() → void
├── tryAcquire() → bool
│   ├── currentRequestRate() → number
│   ├── currentRetryRate() → number
│   └── allowedRetries(ratio, minPerSecond) → number
└── (rejected path)
    └── incrementCounter("resilience.retry_budget.exhausted", attrs)   [metric]
```

**Failure analysis**

- **Failures it handles**
  - Retry amplification across layers during a widespread outage.
  - A dependency being pushed from partial failure into total failure by retry traffic.
- **Failures it causes when misused**
  - A ratio set too low: transient errors that a retry would have hidden reach users.
  - A budget shared across unrelated dependencies: one failing dependency exhausts the budget for all.
- **Configuration**
  - A ratio around 10 percent of requests, with a small minimum per second so low-traffic services can still retry.
  - One budget per dependency.
- **Signals**
  - `resilience.retry_budget.exhausted`; sustained exhaustion means the dependency is failing broadly, not transiently.
- **How to test**
  - Fail every call to a dependency under load; retries must stop at the budget and total calls must stay close to request volume.

#### Pattern 4: Circuit breaker

**Problem.** When a dependency is clearly failing, continuing to call it wastes the caller's time and resources, and the extra load prevents the dependency from recovering.

**Solution.** Measure outcomes over a rolling window. When the failure rate passes a threshold, open the circuit and reject calls immediately. After a cooling period, allow a few probe calls through; their results decide whether to close the circuit or open it again. Only infrastructure failures (timeouts, connection errors, server errors) and very slow calls count. A business rule rejection means the dependency is working correctly and must never open the circuit.

- **Use when:** calls to external systems, caches, storage, search, and database reads outside a transaction.
- **Do not use:** per statement inside a database transaction; on in-process calls between features.
- **Lives in:** `kernel/resilience/circuitBreaker`.

```mermaid
stateDiagram-v2
    [*] --> Closed
    Closed --> Open : failure rate above threshold
    Open --> HalfOpen : open duration elapsed
    HalfOpen --> Closed : probe calls succeed
    HalfOpen --> Open : probe calls fail
```

```
createCircuitBreaker(name, config) → Breaker
    config: failureRateThreshold · minimumCalls · rollingWindow
            openDuration · halfOpenMaxCalls · slowCallThreshold

withCircuitBreaker(port, breaker) → Port
└── executeWithBreaker(fn, breaker, span) → Result
    ├── breaker.allowRequest() → Allow | Reject
    │   ├── currentState() → Closed | Open | HalfOpen
    │   ├── openDurationElapsed() → bool
    │   └── tryAcquireHalfOpenSlot() → bool
    ├── (rejected path)
    │   ├── circuitOpenError(name)                              [error]
    │   ├── addSpanEvent(span, "circuit.rejected")              [trace]
    │   └── incrementCounter("resilience.circuit.rejected")     [metric]
    ├── fn()
    └── breaker.recordOutcome(result, durationMs) → void
        ├── shouldCount(err) → bool                             (infrastructure failures only)
        ├── isSlowCall(durationMs) → bool
        ├── rollingWindow.add(outcome) → void
        └── evaluateTransition() → void
            ├── failureRate() → percent
            └── transitionTo(state) → void
                ├── onStateChange(from, to)
                ├── logWarn(ctx, "circuit state change", {name, from, to})   [log]
                ├── setGauge("resilience.circuit.state", state, {name})      [metric]
                └── addSpanEvent(span, "circuit.transition", {from, to})     [trace]
```

**Failure analysis**

- **Failures it handles**
  - A dependency that is down or severely degraded: callers fail fast instead of waiting for timeouts.
  - Thread, connection, and memory exhaustion caused by many callers waiting on a dead dependency.
  - Slow recovery of a dependency that keeps receiving full traffic while it restarts.
- **Failures it causes when misused**
  - **Counting business errors:** validation failures or business rejections open the circuit for a healthy dependency.
  - **Thresholds on tiny samples:** a few failures at low traffic open the circuit; always require a minimum number of calls.
  - **One breaker for many endpoints:** a single failing endpoint blocks every endpoint of that dependency.
  - **Breaker per statement inside a transaction:** a statement is rejected midway, the transaction aborts in an unexpected state.
  - **Half-open floods:** too many probe calls overwhelm a dependency that has just recovered.
- **Configuration**
  - Failure-rate threshold around 50 percent over a rolling window of tens of seconds, with a minimum of 20 or more calls.
  - Open duration of several seconds, a handful of half-open probes.
  - Slow-call threshold near the dependency's timeout.
- **Signals**
  - `resilience.circuit.state` per breaker, state transitions in logs, and `resilience.circuit.rejected`.
  - Frequent open and close cycles (flapping) indicate thresholds that are too sensitive.
- **How to test**
  - Fail a dependency until the threshold; the next call must be rejected without reaching the dependency.
  - Restore the dependency; after the open duration, probes must succeed and the circuit must close.
  - Return business errors at a high rate; the circuit must stay closed.

#### Pattern 5: Bulkhead

**Problem.** If one dependency slows down, calls to it pile up and consume every available worker or connection, so calls to healthy dependencies starve as well.

**Solution.** Give each dependency a fixed number of concurrent slots and a small waiting queue. When the slots are full, reject quickly instead of waiting indefinitely. A database connection pool is a bulkhead.

- **Use when:** every external dependency, and the database pool.
- **Do not use:** a single shared pool across unrelated dependencies.
- **Lives in:** `kernel/resilience/bulkhead`.

```
createBulkhead(name, maxConcurrent, maxQueue) → Bulkhead

withBulkhead(port, bulkhead) → Port
└── executeWithBulkhead(fn, bulkhead, ctx, span) → Result
    ├── acquirePermit(ctx) → Permit | Rejected
    │   └── waitForPermit(until: ctx.deadline) → Permit | Rejected
    ├── (rejected path)
    │   ├── overloaded(retryAfter)                              [error]
    │   └── incrementCounter("resilience.bulkhead.rejected")    [metric]
    ├── fn()
    ├── releasePermit(permit) → void
    └── setGauge("resilience.bulkhead.in_use", inUse, {name})   [metric]
```

**Failure analysis**

- **Failures it handles**
  - One slow dependency consuming every worker or connection and starving calls to healthy dependencies.
  - Database pool exhaustion spreading from one slow query pattern to every request.
- **Failures it causes when misused**
  - A limit too small: healthy traffic is rejected as overloaded.
  - A long waiting queue: requests wait their whole deadline in the queue and then fail anyway.
  - A pool size multiplied across many instances that exceeds what the database can accept.
- **Configuration**
  - Concurrency near peak throughput multiplied by typical latency, with headroom.
  - A short queue; waiting is always bounded by the request deadline.
  - Database pool sizes allocated from a fleet-wide budget, not chosen per service.
- **Signals**
  - `resilience.bulkhead.in_use` approaching the limit, and `resilience.bulkhead.rejected`.
- **How to test**
  - Make one dependency slow under load; calls to other dependencies must keep their normal latency.

#### Pattern 6: Fallback

**Problem.** Some failures are better answered with a degraded result than with an error: a recommendation list, a cached profile, or "accepted, will complete later."

**Solution.** When a call fails in a specific, expected way, return a substitute instead: a cached value, a safe default, or a deferred-completion acknowledgement. The fallback is always recorded so degraded responses are visible.

- **Use when:** a degraded answer is genuinely more useful than an error, and the caller can tolerate it.
- **Do not use:** for writes whose result the caller relies on; to hide failures that should be fixed.
- **Lives in:** `kernel/resilience/fallback`.

```
withFallback(port, fallbackFn, when) → Port
└── executeWithFallback(fn, fallbackFn, when, span) → Result
    ├── fn()
    ├── when(err) → bool
    ├── fallbackFn(err)
    ├── addSpanEvent(span, "fallback.used", {reason})           [trace]
    └── incrementCounter("resilience.fallbacks", attrs)         [metric]
```

**Failure analysis**

- **Failures it handles**
  - A non-essential dependency failing while the main response can still be produced.
  - A dependency outage where a slightly stale answer is acceptable.
- **Failures it causes when misused**
  - **Silent degradation:** fallbacks hide an outage for days because nothing records them.
  - **Wrong decisions:** a stale or default value is used for a decision that needed current data.
  - **Fallback on writes:** the caller believes an action happened when it did not.
- **Configuration**
  - Define explicitly which errors trigger the fallback; never fall back on validation or business errors.
  - Mark degraded responses so callers and dashboards can see them.
- **Signals**
  - `resilience.fallbacks` by dependency and reason; any sustained rate is an incident, not normal operation.
- **How to test**
  - Take the dependency down; the fallback result must be returned and recorded.
  - Return a business error; the fallback must not be used.

#### Pattern 7: Hedged requests

**Problem.** A small share of calls is much slower than the rest, and that tail latency dominates the experience of requests that make many calls.

**Solution.** If a read has not answered within a short delay (for example, its 95th-percentile latency), send a second copy to another instance and use whichever answers first, cancelling the other.

- **Use when:** idempotent reads with high tail latency, against replicated backends.
- **Do not use:** writes; dependencies that are already overloaded, because hedging can double their load.
- **Lives in:** `kernel/resilience/fallback`.

```
withHedging(port, hedgeDelay, maxHedges) → Port
└── executeHedged(fn, hedgeDelay, ctx, span) → Result
    ├── launchPrimary() → Attempt
    ├── launchHedgeAfter(hedgeDelay) → Attempt
    ├── firstSuccess(attempts) → Result
    ├── cancelOthers(attempts) → void
    └── addSpanEvent(span, "hedge.won", {attempt})              [trace]
```

**Failure analysis**

- **Failures it handles**
  - Tail latency caused by one slow replica, a garbage-collection pause, or a noisy neighbor.
- **Failures it causes when misused**
  - **Duplicate writes:** hedging a non-idempotent call performs it twice.
  - **Load amplification:** hedging against an overloaded dependency doubles its load exactly when it can least afford it.
  - **No cancellation:** the losing request keeps consuming capacity.
- **Configuration**
  - Hedge delay near the 95th-percentile latency, at most one hedge, and a cap on the share of hedged requests.
- **Signals**
  - Share of hedged requests and which attempt won; a high hedge rate means the delay is too low.
- **How to test**
  - Make one replica slow; the hedge must win, the slow call must be cancelled, and total calls must stay within the cap.

### 5.2 Protecting the service

#### Pattern 8: Rate limiting

**Problem.** One busy tenant, user, or client can consume capacity that others need. In the other direction, calling a third-party system faster than its quota allows gets the caller blocked.

**Solution.** A token bucket per key (tenant, user, or calling service) allows short bursts while enforcing an average rate. Requests over the limit are rejected with a retry hint. The same mechanism, applied on the client side, keeps outbound calls within a dependency's quota.

- **Use when:** at ingress, per tenant or caller; on outbound calls to rate-limited third parties.
- **Do not use:** as a substitute for load shedding, since rate limits protect fairness rather than capacity.
- **Lives in:** `kernel/resilience/rateLimit`.

```
createTokenBucket(rate, burst) → Bucket
createRateLimiter(policyResolver, bucketStore) → RateLimiter
├── resolveKey(principal, tenant, route) → string
├── resolvePolicy(key, rateClass) → {rate, burst}
├── tryConsume(key, cost) → Allowed | Limited(retryAfter)
│   ├── refill(bucket, now) → Bucket
│   └── consume(bucket, cost) → Allowed | Limited
├── syncWithShared(key) → void
└── (rejected path)
    ├── rateLimited(retryAfter)                                 [error]
    └── incrementCounter("ingress.rate_limited", {rateClass})   [metric]

withClientRateLimit(port, limiter) → Port
```

**Failure analysis**

- **Failures it handles**
  - One tenant or client consuming capacity intended for everyone.
  - Abusive or runaway clients (a retry loop, a misconfigured script).
  - Being blocked by a third party for exceeding its quota.
- **Failures it causes when misused**
  - Limits enforced only per instance: the real limit grows with every instance added.
  - Limits keyed on values a caller controls, which can be rotated to bypass the limit.
  - Rejections without `Retry-After`, which invite immediate retries.
- **Configuration**
  - Key on authenticated identity (tenant, principal, or calling service), never on raw headers.
  - Sync local buckets with a shared store periodically for fleet-wide accuracy.
- **Signals**
  - `ingress.rate_limited` by rate class; a single tenant dominating rejections indicates abuse or a client bug.
- **How to test**
  - Exceed the limit for one key; that key must be rejected with `Retry-After` while other keys are unaffected.

#### Pattern 9: Load shedding

**Problem.** Near full capacity, a service that accepts every request slows down for everyone, and eventually fails for everyone.

**Solution.** Track how many requests are in flight against a limit that adapts to observed latency. When the limit is reached, refuse low-priority work first, so critical work keeps completing.

- **Use when:** at ingress of every service.
- **Do not use:** a fixed concurrency number chosen by guesswork; shedding health checks.
- **Lives in:** `kernel/resilience/loadShedding`.

```
createAdaptiveLimiter(config) → Limiter
├── admit(priority) → Admitted | Shed
│   ├── currentLimit() → int
│   ├── inFlight() → int
│   └── priorityAllows(priority, inFlight, limit) → bool
├── onComplete(latencyMs, outcome) → void
│   └── adjustLimit(latencyMs) → void
└── (rejected path)
    ├── overloaded(retryAfter)                                  [error]
    └── incrementCounter("ingress.shed", {priority})            [metric]

requestPriority(route, principal) → Critical | Normal | Background
```

**Failure analysis**

- **Failures it handles**
  - Overload that would otherwise raise latency for every request until the service collapses.
  - Traffic spikes beyond provisioned capacity.
- **Failures it causes when misused**
  - Shedding health checks: the orchestrator removes healthy instances, making the overload worse.
  - Shedding critical work before background work.
  - A fixed limit that is wrong after any change in hardware or code.
- **Configuration**
  - Assign priorities per route; health and critical routes are never shed.
  - Use an adaptive limit based on observed latency rather than a fixed number.
- **Signals**
  - `ingress.shed` by priority, the current adaptive limit, and in-flight requests.
- **How to test**
  - Drive load above capacity; background requests must be shed first and critical-request latency must stay within its objective.

#### Pattern 10: Backpressure

**Problem.** An event consumer that keeps pulling messages while its downstream dependency is failing either piles up retries in memory or floods the dead-letter queue with messages that would have succeeded a minute later.

**Solution.** Bound consumer concurrency, schedule retries with backoff instead of retrying immediately, and pause consumption while a downstream circuit breaker is open. The backlog then waits safely in the durable log.

- **Use when:** every event consumer.
- **Do not use:** unbounded in-memory buffers as a substitute.
- **Lives in:** `kernel/consistency/consumer`.

```
createConsumerController(config) → Controller
├── setConcurrency(perPartition) → void
├── pauseWhen(condition) → void
│   └── downstreamCircuitOpen() → bool
├── resume() → void
├── scheduleRetry(delivery, delay) → void
├── backoffFor(attempt) → Duration
└── setGauge("messaging.consumer.paused", state)                [metric]
```

**Failure analysis**

- **Failures it handles**
  - A consumer buffering unbounded work in memory while its downstream is failing, then crashing and losing it.
  - Dead-letter queues filling with messages that would have succeeded a minute later.
  - A consumer hammering a dependency that is already down.
- **Failures it causes when misused**
  - Pausing without alerting: lag grows silently until retention expires and messages are lost.
  - Concurrency per message on ordered data: events for the same entity are processed out of order.
- **Configuration**
  - Concurrency per partition (or per key) wherever ordering matters.
  - Log retention comfortably longer than the longest pause you can tolerate.
- **Signals**
  - Consumer lag, `messaging.consumer.paused`, and the age of the oldest unprocessed message.
- **How to test**
  - Open the downstream circuit; consumption must pause, lag must grow, and processing must resume without loss once it closes.

### 5.3 Data access

#### Pattern 11: Cache-aside with single-flight

**Problem.** Reading the same data from the database again and again is slow and expensive. Naive caching introduces its own failures: when a popular entry expires, thousands of requests miss at once and hit the database together (a cache stampede).

**Solution.** Read from the cache first. On a miss, only one request per key loads from the source (single-flight); the others wait for its result. Entries expire with random jitter, so they do not all expire at the same moment. Slightly stale entries can be served while a background refresh runs. A cache failure is treated as a miss, never as an error.

- **Use when:** frequently read data that tolerates brief staleness.
- **Do not use:** on write paths; for data where a stale value would cause an incorrect decision.
- **Lives in:** `kernel/resilience/cache`.

```
withCache(port, cachePort, keyFn, ttlPolicy) → Port
└── readThrough(key, loader, ctx, span) → Result
    ├── cachePort.get(key) → Value | Miss                       [cross]
    ├── isFresh(entry, now) → bool
    ├── isStaleAllowed(entry, now) → bool
    ├── staleWhileRevalidate(key, loader) → void
    ├── singleFlight(key, loader) → Result
    │   ├── joinInFlight(key) → Pending | none
    │   └── registerInFlight(key, pending) → void
    ├── loader() → Result
    ├── cachePort.set(key, value, jitteredTtl(ttl))             [cross]
    ├── negativeCache(key, shortTtl) → void                     (for NotFound)
    ├── setSpanAttributes(span, {cache.result})                 [trace]
    └── incrementCounter("cache.lookups", {result})             [metric]

jitteredTtl(ttl) → Duration
invalidate(keys) → void
```

**Failure analysis**

- **Failures it handles**
  - Database load from repeated reads of the same data.
  - Cache stampedes when a popular entry expires.
  - Read latency during short database slowdowns, when stale values are allowed.
- **Failures it causes when misused**
  - **Stale decisions:** a cached value is used for a decision that required current data.
  - **Cache as a hard dependency:** a cache outage fails reads instead of falling through to the source.
  - **Unbounded keys:** keys built from user input fill memory and evict useful entries.
  - **Cross-tenant leaks:** keys without a tenant prefix return one tenant's data to another.
  - **Invalidation races:** updating the cache on write can store an older value after a newer one; delete instead.
- **Configuration**
  - Short TTLs with jitter; stale-while-revalidate only where staleness is explicitly acceptable.
  - Keys include tenant and schema version; invalidate by deleting after successful writes.
- **Signals**
  - `cache.lookups` by result (hit, stale, miss), `cache.failures`, and database load per read path.
- **How to test**
  - Expire a hot key under concurrent load; exactly one load must reach the source.
  - Take the cache down; reads must succeed from the source.

#### Pattern 12: Optimistic concurrency

**Problem.** Two writers read the same entity, both change it, and the second save silently overwrites the first.

**Solution.** Every entity carries a version number. A save succeeds only if the stored version still matches the version that was read, and increments it. If another writer got there first, the save reports a conflict, and the service reloads and decides again.

- **Use when:** every update to an owned entity.
- **Do not use:** last-write-wins updates on data that more than one writer can change.
- **Lives in:** the repository port and adapter (`saveIfVersion`), and `kernel/consistency/unitOfWork` for the retry.

```
saveIfVersion(entity, expectedVersion, tx) → Result<Entity, Conflict | PortError>   [v2.2]
├── executeCommand(FLOW_UPDATE_<ENTITY>_IF_VERSION, params, tx) → affectedRows
├── affectedRows == 1 → ok(entity with version + 1)
└── (error path)
    └── conflict()                                              [error]

retryTransaction(fn, ctx, span, policy) → Result                (see Pattern 13)
```

**Failure analysis**

- **Failures it handles**
  - Lost updates from concurrent writers.
  - Retries or redeliveries applying an older change on top of a newer one.
- **Failures it causes when misused**
  - Reading the version in one transaction and saving in another, which reopens the race.
  - Unbounded conflict retries on a very hot entity, which turns into a livelock.
  - Exposing conflicts to callers that the service could have resolved by reloading.
- **Configuration**
  - A small, bounded number of transaction retries, stopped by the request deadline.
  - For entities with very high write contention, redesign (split the entity or use append-only records) rather than retrying more.
- **Signals**
  - `service.conflict.retries` and `service.transaction.retries` per operation; a hot spot appears as one entity or operation dominating.
- **How to test**
  - Run two concurrent updates on the same version; exactly one must succeed, and the other must reload and reapply or report a conflict.

#### Pattern 13: Unit of work

**Problem.** A single business operation often changes several records: the entity, an outbox entry, an idempotency record. If some of those writes succeed and others fail, the system is left inconsistent.

**Solution.** Run all the writes of one operation inside a single transaction that commits or rolls back as a whole. When the transaction fails for a transient reason (a serialization failure, a lost connection, a version conflict), the service retries the **entire unit**, never a single statement.

- **Use when:** every write operation.
- **Do not use:** network calls to other systems inside the transaction; per-statement retries.
- **Lives in:** `kernel/consistency/unitOfWork`.

```
createUnitOfWork(connectionProvider) → UnitOfWork
run(fn, ctx, span) → Result
├── beginTransaction(ctx) → Tx
│   └── setStatementTimeout(tx, remainingTime(ctx)) → void
├── attachOutbox(tx) → void                                     [v2.2]
├── attachIdempotency(tx) → void                                [v2.2]
├── fn(tx)
├── commitTransaction(tx) → void
├── addSpanEvent(span, "tx.committed")                          [trace]
└── (error path)
    ├── rollbackTransaction(tx) → void
    └── addSpanEvent(span, "tx.rolled_back", {reason})          [trace]

retryTransaction(fn, ctx, span, policy) → Result
├── run(fn, ctx, span)
├── isTransientTransactionFailure(err) → bool
├── executeWithRetry(...)                                       [kernel]
├── addSpanEvent(span, "tx.retry", {attempt})                   [trace]
└── incrementCounter("service.transaction.retries", attrs)      [metric]
```

**Failure analysis**

- **Failures it handles**
  - Partial writes: the entity saved without its outbox entry or idempotency record.
  - Transient transaction failures (serialization failures, lost connections, deadlocks) that succeed on a full retry.
- **Failures it causes when misused**
  - **Network calls inside the transaction:** locks are held across a slow call, and the call cannot be rolled back.
  - **Long transactions:** lock contention, deadlocks, and replication lag grow with transaction length.
  - **Retrying single statements:** see Pattern 2.
- **Configuration**
  - A statement timeout derived from the remaining deadline.
  - Retry the whole unit only on failures classified as transient.
- **Signals**
  - Transaction duration percentiles, rollback reasons, and `service.transaction.retries`.
- **How to test**
  - Kill the connection midway through a unit; nothing must be visible, and a full retry must succeed.
  - Inject a serialization failure; the unit must be retried once and commit exactly one change.

### 5.4 Exactly-once effects

At-least-once delivery is the most any network can guarantee. These four patterns turn at-least-once delivery into an effectively-once outcome.

#### Pattern 14: Idempotency key

**Problem.** When a call times out, the caller does not know whether the action happened. Retrying without protection either loses the action or performs it twice.

**Solution.** Every write carries a key chosen by the caller. The first time a key is seen, the operation runs, and the key, a hash of the input, and the result are recorded in the same transaction as the change. Later requests with the same key and the same input receive the stored result without running again. The same key with different input is rejected as a caller error.

- **Use when:** every write, from every surface (HTTP header, event id, effect id, CLI flag).
- **Do not use:** keys generated by the server on behalf of the caller, since a retry would generate a new one.
- **Lives in:** `kernel/consistency/idempotency`.

```
get(key) → Result<Record | none, PortError>
record(tx, key, inputHash, result, ttl) → void
markInProgress(key, ttl) → Acquired | AlreadyInProgress
hashInput(input) → string

checkIdempotency(store, key, inputHash, span) → Stored | Proceed | Conflict | InProgress   [v2.2]
├── store.get(key)                                              [cross]
├── compareHash(record.hash, inputHash) → bool
├── addSpanEvent(span, "idempotency.hit" | "idempotency.miss" | "idempotency.conflict")   [trace]
├── incrementCounter("idempotency.hits", attrs)                 [metric]
└── (error path)
    └── addSpanEvent(span, "idempotency.lookup_failed")         [trace]
```

**Failure analysis**

- **Failures it handles**
  - A caller retrying after a timeout without knowing whether the first attempt succeeded.
  - Duplicate submissions from users, scripts, and message redelivery.
- **Failures it causes when misused**
  - Records that expire before the longest possible retry window, allowing a late retry to execute again.
  - Hashing only part of the input, so different requests are treated as duplicates.
  - Recording the key outside the transaction, so a crash leaves a key without a result or a result without a key.
- **Configuration**
  - Retention longer than the longest client retry window, typically at least 24 hours.
  - Mark keys as in progress so concurrent duplicates wait or receive `InProgress` instead of running twice.
- **Signals**
  - `idempotency.hits` and `idempotency.conflict` events; a high conflict rate indicates a client reusing keys incorrectly.
- **How to test**
  - Send the same request twice; one change must occur and both responses must match.
  - Send the same key with different input; the second must be rejected.

#### Pattern 15: Transactional outbox

**Problem.** Saving a change and then publishing an event are two separate operations. If the process crashes between them, the change is saved and nobody is ever told.

**Solution.** Write the event (or a scheduled effect) into an outbox table in the same transaction as the change. A separate relay reads committed outbox rows, publishes them to the durable log in order per entity, and marks them published. A crash at any point loses nothing; the relay simply resumes.

- **Use when:** every event a write produces, and every effect that must run after commit.
- **Do not use:** direct publishing to a broker from inside the service.
- **Lives in:** `kernel/consistency/outbox` and `src/infra/outbox/outbox.relay`.

```
outbox.add(tx, message) → void                                  [v2.2]
├── assignMessageId() → id
├── injectTraceContext(message, span)                           [trace]
└── insertOutboxRow(tx, message)                                (FLOW_INSERT_OUTBOX_RECORD)

startRelay(config) → RelayHandle
├── registerHealthCheck("outbox.relay", relayHealth)            [kernel]
└── loop relayCycle(ctx)

relayCycle(ctx) → void
├── withSpan("outbox.relay.cycle", ctx, PRODUCER, fn)           [trace]
│   ├── claimBatch(limit) → Row[]                               (oldest first, skip locked rows)
│   ├── groupByOrderingKey(rows) → Map<key, Row[]>
│   ├── publishGroup(key, rows) → Result                        (in sequence per key)
│   │   ├── toEnvelope(row) → Envelope
│   │   ├── linkSpan(span, row.traceparent)                     [trace]
│   │   └── producer.send(topic, key, envelope)                 [cross]
│   ├── markPublished(ids) → void
│   ├── releaseClaims(failedIds) → void
│   ├── setGauge("outbox.lag_seconds", oldestUnpublishedAge())  [metric]
│   └── (error path)
│       ├── computeBackoff(attempt) → Duration                  [kernel]
│       └── logWarn(ctx, "relay publish failed", fields)        [log]
└── idleWait(pollInterval) → void

stopRelay(handle, deadline) → void
├── stopClaiming() → void
└── finishInFlight(deadline) → void
```

**Failure analysis**

- **Failures it handles**
  - A crash between saving and publishing.
  - A broker outage: events wait in the outbox until the broker returns.
- **Failures it causes when misused**
  - A relay that publishes out of order for the same entity, so consumers see an older state last.
  - An unbounded outbox table during a long broker outage, which slows every write.
  - Several relays claiming the same rows, which multiplies duplicates (harmless only if consumers are idempotent).
- **Configuration**
  - Claim rows with skip-locked semantics, publish in sequence per ordering key, and prune published rows on a schedule.
  - Alert on outbox lag well before it threatens write performance.
- **Signals**
  - `outbox.lag_seconds` (age of the oldest unpublished row), relay publish failures, and table size.
- **How to test**
  - Kill the process between commit and publish; the event must be published exactly once after restart from the consumer's point of view.
  - Stop the broker; writes must still succeed and events must flow after it returns.

#### Pattern 16: Idempotent consumer

**Problem.** The relay and the broker both deliver at least once, so a consumer will sometimes receive the same message twice.

**Solution.** Record each processed message id in the same transaction as the state change it causes. A message whose id is already recorded is acknowledged and skipped. Old records are pruned once they are older than any possible redelivery.

- **Use when:** every event handler and every effect handler.
- **Do not use:** deduplication in memory, which is lost on restart.
- **Lives in:** `kernel/consistency/inbox`, used through the idempotency check in the service.

```
checkProcessed(tx, messageId, consumer) → bool
recordProcessed(tx, messageId, consumer) → void
pruneProcessed(olderThan) → count                               (scheduled job)
```

**Failure analysis**

- **Failures it handles**
  - At-least-once redelivery from the relay, the broker, or consumer rebalancing.
  - A consumer crash after processing but before committing its offset.
- **Failures it causes when misused**
  - Recording the message as processed in a separate transaction from the state change.
  - Pruning processed ids sooner than the broker could redeliver them.
- **Configuration**
  - Record processed ids in the same transaction; keep them longer than log retention.
- **Signals**
  - Duplicate-skip counts per consumer; a sudden rise points to rebalancing or relay problems.
- **How to test**
  - Deliver every message twice; each must cause exactly one state change.

#### Pattern 17: Dead-letter queue

**Problem.** Some messages can never be processed: malformed input, or a permanent rejection by a dependency. Retrying them forever blocks every message behind them in the same partition.

**Solution.** After a bounded number of attempts, or immediately for permanent failures, move the message to a dead-letter topic with its reason and trace, acknowledge it, and alert. A replay command can reprocess dead-lettered messages once the cause is fixed.

- **Use when:** every consumer.
- **Do not use:** for business rule rejections, which are valid outcomes and should be acknowledged normally.
- **Lives in:** `kernel/consistency/deadLetter`.

```
sendToDeadLetter(envelope, reason, attempt, ctx) → void
├── buildDeadLetterEnvelope(envelope, reason, attempt) → Envelope
├── injectTraceContext(envelope, span)                          [trace]
├── producer.send(deadLetterTopic, key, envelope)               [cross]
├── logWarn(ctx, "dead-lettered", {type, reason})               [log]
└── incrementCounter("messaging.dead_lettered", {type, reason}) [metric]

replayDeadLetters(filter, targetTopic, ctx) → count             (CLI command, audited)
├── readDeadLetters(filter) → Envelope[]
├── republish(envelope, targetTopic) → void
└── recordAudit(operator, filter, count)
```

**Failure analysis**

- **Failures it handles**
  - Poison messages blocking a partition indefinitely.
  - Permanent failures consuming retry capacity forever.
- **Failures it causes when misused**
  - **Silent data loss:** dead-lettered messages that nobody watches or replays.
  - **Dead-lettering business outcomes:** rejections that are valid results are treated as errors and lost from the normal flow.
  - Dead-lettering transient failures too early, turning a short outage into a manual recovery.
- **Configuration**
  - Dead-letter immediately only for malformed or permanently rejected messages; otherwise after the retry limit.
  - Include the reason, attempt count, original topic, and trace in every dead-letter entry.
- **Signals**
  - `messaging.dead_lettered` by type and reason; any non-zero rate should alert someone.
- **How to test**
  - Send a malformed message; it must be dead-lettered, the partition must continue, and a replay must reprocess it after a fix.

### 5.5 Coordination

#### Pattern 18: Saga

**Problem.** Some business processes span several features or systems and cannot run inside one transaction, for example reserving stock, charging a payment, and scheduling a shipment.

**Solution.** Model the process as an ordered sequence of steps, each run as its own transaction, with saved progress after every step. Each step is triggered by an effect, so a crash resumes from the last saved step. If a step fails permanently, the completed steps are compensated in reverse order. Compensation is a new business action (a refund), not an undo, because others may already have acted on earlier events.

- **Use when:** multi-step processes across features or external systems.
- **Do not use:** for work that fits in one transaction; with compensations that assume earlier steps can simply be erased.
- **Lives in:** the service (`start<Process>`, `advance<Process>`) and `domain/workflows/<f>.workflow`.

```mermaid
flowchart LR
    S["start process"] --> A["Step 1 effect"]
    A -- "succeeded" --> B["Step 2 effect"]
    B -- "succeeded" --> C["Step 3 effect"]
    C -- "succeeded" --> D["completed"]
    C -- "failed permanently" --> X2["Compensate step 2"]
    B -- "failed permanently" --> X1["Compensate step 1"]
    X2 --> X1
    X1 --> E["compensated"]
```

```
start<Process>(input, ctx) → Result<<Process>, DomainError>
advance<Process>(outcome, ctx) → Result<<Process>, DomainError>
├── load<Process>(processId, tx)
├── ensureStepMatches(process, outcome.stepId) → Result
├── nextStep(process, outcome) → Next | Done | Compensate
│   └── workflow.next(state, outcome)                           [cross]
├── save<Process>Progress(process, next, tx)
├── enqueueStepEffect(process, next, ctx, tx)                   [v2.2]
├── complete<Process>(process, tx)
├── mark<Process>Compensating(process, tx)
├── enqueueCompensations(process, completedSteps, ctx, tx)      [v2.2]
└── addSpanEvent(span, "process.advanced", {from, to})          [trace]
```

**Failure analysis**

- **Failures it handles**
  - A failure partway through a multi-step process across features or systems.
  - A crash in the middle of a process: it resumes from the last saved step.
- **Failures it causes when misused**
  - Compensations that assume earlier steps can be erased, when others have already acted on them.
  - Non-idempotent steps that run twice when an outcome is redelivered.
  - Missing timeouts on steps, leaving processes stuck forever.
  - Compensations that can themselves fail with no escalation path.
- **Configuration**
  - Every step and compensation idempotent, keyed by process id and step id.
  - A timeout per step that triggers compensation or escalation.
- **Signals**
  - Processes by state, age of the oldest running process, and compensation rates.
- **How to test**
  - Fail step 3 permanently; steps 2 and 1 must be compensated in reverse order.
  - Deliver a step outcome twice; the process must advance once.

#### Pattern 19: Leader election with fencing

**Problem.** Some work must run on exactly one instance at a time, such as scheduled jobs or singleton processors. A network partition can make two instances believe they are the leader, and both write.

**Solution.** The leader holds a lease with an expiry and renews it periodically. Each lease carries a fencing token, a number that increases with every new lease. Every write made under the lease includes the token, and storage rejects writes carrying an older token. A former leader that has lost its lease, but does not know it yet, can no longer cause damage.

- **Use when:** singleton jobs, scheduled work, single-writer roles.
- **Do not use:** a lease without fencing tokens.
- **Lives in:** `kernel/coordination`.

```mermaid
sequenceDiagram
    participant A as Instance A
    participant L as Lease store
    participant B as Instance B
    participant S as Storage
    A->>L: acquireLease (token 7)
    A->>S: write with token 7 (accepted)
    Note over A: A pauses (network partition)
    B->>L: acquireLease after expiry (token 8)
    B->>S: write with token 8 (accepted)
    A->>S: late write with token 7
    S-->>A: rejected, stale token
```

```
acquireLease(name, ttl, ctx) → Lease{holderId, fencingToken, expiresAt} | NotAcquired
renewLease(lease) → Lease | Lost
releaseLease(lease) → void
isLeaseValid(lease, now) → bool
onLeaseLost(lease, handler) → void
├── logWarn(ctx, "lease lost", {name})                          [log]
└── incrementCounter("coordination.lease_lost", attrs)          [metric]

withFencing(write, fencingToken) → write
rejectStaleToken(token, currentToken) → Result<void, Conflict>

runAsSingleton(name, job, ttl, ctx) → void
├── acquireLease(name, ttl, ctx)
├── job(ctx, fencingToken)
├── renewLease(lease)                                           (periodic)
└── releaseLease(lease)
```

**Failure analysis**

- **Failures it handles**
  - Two instances running the same singleton job.
  - A paused or partitioned former leader writing after a new leader has taken over.
- **Failures it causes when misused**
  - A lease without fencing tokens: the stale leader's writes are still accepted.
  - Lease durations shorter than normal pauses (garbage collection, network hiccups): leadership flaps constantly.
  - Long work without renewal checks: the job continues after its lease has expired.
- **Configuration**
  - Lease duration several times the renewal interval; check lease validity before each unit of work.
- **Signals**
  - `coordination.lease_lost`, leadership changes per hour, and rejected stale-token writes.
- **How to test**
  - Pause the leader past its lease; a new leader must take over and the old leader's writes must be rejected.

### 5.6 Lifecycle

#### Pattern 20: Health checks

**Problem.** Orchestrators need to know whether to restart an instance and whether to send it traffic. Conflating the two causes outages: if a liveness check also checks the database, a brief database blip restarts every instance at once.

**Solution.** Three separate checks with separate meanings. **Liveness** answers "is the process functioning?" and never checks dependencies. **Readiness** answers "should this instance receive work now?" and checks critical dependencies and draining state. **Startup** covers slow initialization. Dependency checks run in the background and are cached, so a probe never waits on a slow dependency.

- **Use when:** every deployable unit.
- **Do not use:** dependency checks in liveness; synchronous dependency calls inside a probe.
- **Lives in:** `kernel/lifecycle/health`.

```
registerHealthCheck(name, checkFn, critical) → void
runHealthChecksInBackground(interval) → void
├── for each check: checkFn() → Healthy | Unhealthy(reason)
├── cacheResult(name, result) → void
└── setGauge("health.check", status, {name})                    [metric]

liveness() → Ok
readiness() → Ready | NotReady(reasons)
├── startupComplete() → bool
├── isDraining() → bool
└── criticalChecksHealthy() → bool
startup() → Started | Starting
setReady(bool) → void
setDraining(bool) → void
```

**Failure analysis**

- **Failures it handles**
  - Traffic sent to an instance that is not ready, still starting, or shutting down.
  - Hung processes that never recover on their own.
- **Failures it causes when misused**
  - **Dependency checks in liveness:** a database blip restarts every instance at once.
  - **Synchronous checks in probes:** a slow dependency makes probes time out and marks instances unhealthy.
  - **Soft dependencies in readiness:** an optional dependency's outage removes all capacity.
- **Configuration**
  - Liveness checks the process only; readiness checks critical dependencies from cached background results.
  - Probe timeouts and failure thresholds tolerant of brief hiccups.
- **Signals**
  - `health.check` per check, readiness transitions per instance, and restarts per hour.
- **How to test**
  - Take a critical dependency down; readiness must fail and liveness must stay healthy.

#### Pattern 21: Graceful shutdown

**Problem.** Stopping an instance abruptly drops requests in flight, abandons half-processed messages, and loses buffered telemetry.

**Solution.** On a shutdown signal, stop advertising readiness, wait briefly for load balancers to notice, stop accepting new work, finish work in flight up to a deadline, commit consumer offsets, stop the relay, close ports in reverse order of opening, and flush telemetry last. The total deadline must be shorter than the orchestrator's grace period.

- **Use when:** every deployable unit.
- **Do not use:** a shutdown deadline longer than the orchestrator allows, which ends in a forced kill.
- **Lives in:** `kernel/lifecycle/shutdown`.

```
onShutdownSignal(handler) → void
gracefulShutdown(deadline) → void
├── setReady(false)
├── waitForLoadBalancerDrain(delay)
├── stopAcceptingIngress()
├── waitForInFlight(deadline)
├── stopConsumers(deadline)                                     (finish batch, commit offsets)
├── stopRelay(handle, deadline)
├── closePorts(reverseOrder)
├── logInfo(ctx, "shutdown complete", {durationMs})             [log]
└── flushTelemetry()                                            (always last)
```

**Failure analysis**

- **Failures it handles**
  - Requests dropped during deployments and scale-downs.
  - Messages processed but never acknowledged when a consumer is killed.
  - Telemetry lost at the end of an instance's life.
- **Failures it causes when misused**
  - A shutdown deadline longer than the orchestrator's grace period: the process is killed mid-drain.
  - Closing the database before finishing in-flight requests.
  - Removing readiness and stopping intake at the same moment, before load balancers notice.
- **Configuration**
  - Drain delay of a few seconds, then a total shutdown deadline comfortably below the grace period.
  - Close resources in reverse order of opening; flush telemetry last.
- **Signals**
  - Shutdown duration, requests failed during deployments, and forced-kill counts.
- **How to test**
  - Send traffic during a rolling restart; no requests may fail and no messages may be lost or duplicated in effect.

---

## 6. Where each pattern belongs

Every pattern is correct in some places and harmful in others. This section states where each one is applied, so that adapter authors do not choose patterns case by case.

### 6.1 Placement by location

- **Ingress (middleware):** rate limiting (8), load shedding (9), deadline check. Never retry at ingress; the caller decides whether to retry.
- **Database inside a transaction:** timeout (1) only. A failure aborts the whole transaction, and the service retries the entire unit of work (13). Never retry or circuit-break individual statements inside a transaction.
- **Database reads outside a transaction:** timeout (1), bulkhead (5, the connection pool), circuit breaker (4), retry (2, 3), cache-aside (11).
- **Cache:** short timeout (1), circuit breaker (4), no retry. The cache fails open: a failure is treated as a miss.
- **External systems:** timeout (1), bulkhead (5), circuit breaker (4), client-side rate limit (8), retry with budget (2, 3) only when safe to repeat, fallback (6) where a degraded answer is acceptable, hedging (7) for idempotent reads with high tail latency.
- **Other features, in-process:** the deadline only. There is no network to fail, so no retry or circuit breaker. They are added when the in-process adapter is replaced with a network adapter.
- **Storage and search:** timeout (1), circuit breaker (4), retry (2, 3). Search is never the source of truth, so its failures degrade gracefully.
- **Writes:** unit of work (13), optimistic concurrency (12), idempotency key (14), transactional outbox (15).
- **Event consumers:** backpressure (10), idempotent consumer (16), dead-letter queue (17).
- **Multi-step processes:** saga (18).
- **Singleton work:** leader election with fencing (19).
- **Every deployable unit:** health checks (20) and graceful shutdown (21).

### 6.2 Composition pipelines

Adapters never assemble decorators by hand. They use one of three pipelines from `kernel/resilience/compose`, so the order is the same everywhere. The outermost decorator is listed first.

```
composeReadPipeline(raw, config) → Port
└── withTracing → withCache → withFallback → withRetry
    → withCircuitBreaker → withBulkhead → withTimeout → raw

composeWritePipeline(raw, config) → Port                       (outside a transaction only)
└── withTracing → withRetry → withCircuitBreaker → withBulkhead → withTimeout → raw
    withRetry is active only when isSafeToRepeat(operation, ctx) holds

composeTransactionalPipeline(raw, config) → Port                (inside a unit of work)
└── withTracing → withTimeout → raw
```

The order matters for three reasons.

- **Retry wraps the circuit breaker.** When the breaker is open, each retry attempt fails instantly instead of reaching a dependency that is known to be down.
- **Cache wraps retry.** A cache hit returns without any retry or network activity.
- **Timeout is innermost.** Every attempt is individually bounded, and the remaining deadline is respected on every attempt.

### 6.3 Failure map

The same failures recur in every distributed system. This map lists each failure and the patterns that handle it, so that when an incident happens, or when a design review asks "what happens if this fails?", the answer can be found by failure rather than by pattern.

- **A dependency hangs instead of failing:** Timeout (1).
- **A dependency fails briefly:** Retry with backoff and jitter (2), within a Retry budget (3).
- **A dependency is down for minutes:** Circuit breaker (4), Fallback (6), Backpressure (10) for consumers.
- **A dependency is slow and consumes all capacity:** Bulkhead (5), Timeout (1).
- **Retries multiply into a storm:** Retry budget (3), Circuit breaker (4), jitter in (2).
- **Tail latency on reads:** Hedged requests (7), Cache-aside (11).
- **One tenant consumes everyone's capacity:** Rate limiting (8), Partitioning (D5), Cell-based deployment (R9).
- **The service itself is overloaded:** Load shedding (9), Rate limiting (8).
- **The database connection limit is reached:** Connection pooling with a fleet budget (D1), Bulkhead (5).
- **The primary database is overloaded by reads:** Read and write splitting (D2), Cache-aside (11), Read models (D6).
- **Concurrent writers overwrite each other:** Optimistic concurrency (12).
- **A write is only partly saved:** Unit of work (13).
- **A caller retries after a timeout:** Idempotency key (14).
- **A crash between saving and publishing:** Transactional outbox (15).
- **A message is delivered twice:** Idempotent consumer (16).
- **A message can never be processed:** Dead-letter queue (17).
- **A multi-step process fails halfway:** Saga (18).
- **Two instances both act as leader:** Leader election with fencing (19).
- **Traffic reaches an instance that is not ready:** Health checks (20).
- **Requests or messages are lost during deployment:** Graceful shutdown (21), Rolling deployment (R2).
- **A schema change breaks running code:** Expand and contract migrations (D4), Migration-safe release ordering (R7).
- **Deep pages time out or skip items:** Keyset pagination (D3).
- **A table outgrows one machine:** Partitioning and sharding (D5).
- **One tenant sees another tenant's data:** Row-level tenant isolation (D7).
- **Deleted data reappears in copies or caches:** Soft delete and tombstones (D8).
- **Data is corrupted or deleted and the change has replicated:** Backup and point-in-time recovery (D9).
- **A bad release reaches every user:** Canary release (R4), Cell-based deployment (R9), Automated rollback (R8).
- **A feature misbehaves after release:** Feature flags (R5).
- **A rewrite returns different results without errors:** Shadow traffic (R6).
- **Production differs from what was tested:** Immutable artifacts (R1).

---

## 7. Database design patterns

The patterns in Section 5 protect calls to the database. The patterns in this section decide how data is stored, read, changed, and scaled. Most data incidents in large systems come from a missing database pattern rather than a missing resilience pattern: a migration that locks a table, an offset query that scans millions of rows, a replica read that returns data the user just changed.

There are nine database patterns.

- **D1 Connection pooling with a fleet budget**
- **D2 Read and write splitting**
- **D3 Keyset pagination**
- **D4 Expand and contract migrations**
- **D5 Partitioning and sharding**
- **D6 Read models (CQRS projections)**
- **D7 Row-level tenant isolation**
- **D8 Soft delete, tombstones, and retention**
- **D9 Backup and point-in-time recovery**

Each pattern follows the same format as Section 5.

### 7.1 D1: Connection pooling with a fleet budget

**Problem.** Every database has a hard limit on connections. Each instance of each service opens its own pool, so pool size multiplied by instance count multiplied by service count quickly exceeds that limit. When it does, new connections fail and every service that uses the database fails together.

**Solution.** Allocate pool sizes from a fleet-wide budget, place an external connection pooler between services and the database, and treat the pool as a bulkhead (Pattern 5) with a bounded wait.

- **Use when:** every service that uses a relational database.
- **Do not use:** pool sizes chosen per service without a shared budget; unbounded waits for a connection.
- **Lives in:** `kernel/consistency/unitOfWork` (connection provider) and the adapter factory.

```
createConnectionPool(config) → Pool
├── resolvePoolSize(serviceBudget, instanceCount) → int
├── connectThroughPooler(poolerAddress, credentials) → Pool
├── setAcquireTimeout(pool, maxWait) → void
├── setMaxLifetime(pool, duration) → void
├── registerHealthCheck("db.pool", poolHealth, critical: true)      [kernel]
└── exportPoolMetrics(pool) → void
    ├── setGauge("db.pool.in_use", inUse)                           [metric]
    ├── setGauge("db.pool.waiting", waiting)                        [metric]
    └── recordDuration("db.pool.acquire", ms)                       [metric]

acquireConnection(pool, ctx) → Result<Connection, PortError>
├── effectiveTimeout(acquireTimeout, ctx)                           [kernel]
├── pool.acquire(timeout) → Connection | Timeout
└── (error path)
    ├── retryablePortError("pool_exhausted")                        [error]
    └── incrementCounter("db.pool.exhausted")                       [metric]
```

**Failure analysis**

- **Failures it handles**
  - Database connection limit exhaustion during scale-out or traffic spikes.
  - Connection storms when every instance restarts at once.
  - Stale connections after a database failover (handled by maximum lifetime).
- **Failures it causes when misused**
  - A pool too small: requests queue for connections and time out while the database is idle.
  - Transaction-level pooling with session state (prepared statements, session variables) that is lost between transactions.
- **Configuration**
  - Total connections across the fleet below the database limit, with headroom for administration and migrations.
  - Acquire timeout well below the request deadline.
- **Signals**
  - Pool in-use and waiting gauges, acquire latency, and pool exhaustion counts.
- **How to test**
  - Scale instances to the maximum planned count; total connections must stay within the budget.

### 7.2 D2: Read and write splitting

**Problem.** A single primary database handles every read and write. Read traffic usually dominates, and the primary becomes the bottleneck long before writes do.

**Solution.** Send writes and strongly consistent reads to the primary, and send reads that tolerate a small delay to replicas. Replicas lag behind the primary, so a read that follows the caller's own write must either go to the primary or wait until the replica has caught up (read-your-writes).

- **Use when:** read-heavy workloads where some reads tolerate slight staleness.
- **Do not use:** replica reads for decisions inside a write (load for update always uses the primary); replica reads immediately after the caller's own write without a consistency check.
- **Lives in:** the repository adapter, chosen per call by the service.

```
resolveReadTarget(readConsistency, ctx) → Primary | Replica
├── readConsistency == strong → Primary
├── ctx.lastWritePosition present
│   └── replicaHasCaughtUp(replica, lastWritePosition) → bool
└── otherwise → Replica

recordWritePosition(ctx, commitPosition) → void                     (for read-your-writes)

get(id, tx, readConsistency) → Result<<Entity>, NotFound | PortError>
├── tx present → use tx connection (primary)
├── resolveReadTarget(readConsistency, ctx)
├── executeQuery(FLOW_SELECT_<ENTITY>_BY_ID, [id], target)
├── setSpanAttributes(span, {db.target})                            [trace]
└── (error path)
    └── replica unavailable → retry on primary                      [error]
        └── incrementCounter("db.replica.fallback")                 [metric]
```

**Failure analysis**

- **Failures it handles**
  - Primary overload from read traffic.
  - Replica failure: reads fall back to the primary.
- **Failures it causes when misused**
  - **Stale read after own write:** a user saves a change and the next page shows the old value.
  - **Decisions on stale data:** a balance or stock check on a replica approves something the primary would reject.
  - **Replica lag spikes** during heavy writes silently making every replica read stale.
- **Configuration**
  - Default to the primary for anything inside a write path; opt in to replicas per read.
  - Remove a replica from rotation when its lag exceeds a threshold.
- **Signals**
  - Replica lag in seconds, share of reads per target, and replica fallback counts.
- **How to test**
  - Write, then read with read-your-writes; the read must return the new value even with artificial replica lag.

### 7.3 D3: Keyset pagination

**Problem.** Offset pagination (`skip N, take 20`) forces the database to read and discard every skipped row. It gets slower with every page, and rows inserted or deleted between requests cause items to be skipped or repeated.

**Solution.** Paginate by a stable, indexed sort key. Each page returns an opaque cursor encoding the last row's key; the next page asks for rows after that key. Every page costs the same, and concurrent changes do not shift the results.

- **Use when:** every list endpoint and every batch job that walks a table.
- **Do not use:** offset pagination on large or growing tables; sorting on columns that are not indexed or not unique.
- **Lives in:** the service (`list<Entities>`), the repository adapter, and `FLOW_SELECT_*` queries.

```
list<Entities>(input, ctx) → Result<Page<<Entity>>, DomainError>
├── decodeCursor(input.cursor) → Result<Cursor, InvalidInput>
│   ├── verifyCursorSignature(cursor) → bool                        [error]
│   └── ensureCursorMatchesSort(cursor, sort) → Result              [error]
├── applySortAllowlist(query) → Result<Query>                       (indexed sorts only)
├── clampPageSize(query, MAX_PAGE_SIZE) → Query
├── repository.find(queryAfter(cursor), pageSize + 1)               [cross]
├── hasMore(rows, pageSize) → bool
└── encodeCursor(lastRow.sortKey, lastRow.id) → string
    └── signCursor(payload) → string
```

**Failure analysis**

- **Failures it handles**
  - Deep pages timing out on large tables.
  - Items skipped or repeated when data changes between page requests.
- **Failures it causes when misused**
  - A non-unique sort key without a tie-breaker: rows with equal keys are skipped.
  - Unsigned cursors that clients can edit to read beyond their scope.
- **Configuration**
  - Always add the primary key as the final tie-breaker; back every allowed sort with a matching index.
- **Signals**
  - List query latency by page depth (should be flat) and rejected cursors.
- **How to test**
  - Insert rows while paging through a list; no row may be returned twice and no row present at the start may be skipped.

### 7.4 D4: Expand and contract migrations

**Problem.** A schema change that renames, retypes, or removes a column breaks every running instance that still uses the old shape. Large migrations also lock tables and block live traffic.

**Solution.** Break every breaking change into backward-compatible steps, each deployed separately. First expand (add the new structure), then write to both, then backfill old rows in small throttled batches, then switch reads, then stop writing the old structure, and finally contract (remove it). Each step works with both the previous and the next version of the code, so deployments and rollbacks are always safe. Migrations run as a separate command, never during application start-up.

- **Use when:** every schema change that is not purely additive.
- **Do not use:** renames or drops in a single step; migrations inside application start-up; long-running locks on live tables.
- **Lives in:** the migration command (CLI handler `migrate`) and the backfill job.

```mermaid
flowchart LR
    E["1. Expand<br/>add new column"] --> W["2. Deploy<br/>write old and new"]
    W --> B["3. Backfill<br/>throttled batches"]
    B --> R["4. Deploy<br/>read new"]
    R --> S["5. Deploy<br/>stop writing old"]
    S --> C["6. Contract<br/>drop old column"]
```

```
runMigrations(db, migrationSet, ctx) → Result<Applied[], MigrationError>
├── acquireMigrationLock(db) → Lock | Busy                          [error]
├── listPendingMigrations(db, migrationSet) → Migration[]
├── for each migration
│   ├── ensureBackwardCompatible(migration) → Result                [error]
│   ├── setLockTimeout(db, short) → void
│   ├── setStatementTimeout(db, bounded) → void
│   ├── applyMigration(migration) → Result                          [error]
│   ├── recordAppliedVersion(migration) → void
│   └── addSpanEvent(span, "migration.applied", {version})          [trace]
├── releaseMigrationLock(lock) → void
└── (error path)
    ├── logError(ctx, "migration failed", {version})                [log]
    └── stop; never continue past a failed migration

runBackfill(job, ctx) → Result<count, PortError>
├── runAsSingleton(job.name, ttl, ctx)                              [kernel]
├── loadCheckpoint(job.name) → Cursor
├── loop
│   ├── fetchBatch(cursor, batchSize) → Row[]
│   ├── transformBatch(rows) → Row[]
│   ├── writeBatch(rows, fencingToken) → Result
│   ├── saveCheckpoint(job.name, nextCursor) → void
│   ├── throttle(rateLimit) → void
│   └── setGauge("backfill.progress", percent, {job})               [metric]
└── markBackfillComplete(job.name) → void
```

**Failure analysis**

- **Failures it handles**
  - Running instances breaking because the schema changed underneath them.
  - Rollbacks that are impossible because the old code no longer matches the schema.
  - Table locks blocking production traffic during migrations.
- **Failures it causes when misused**
  - Skipping a step (dropping the old column before every reader has switched) brings back the original breakage.
  - Backfills without throttling saturate the database and slow every request.
  - Two instances running the same migration at once without a lock.
- **Configuration**
  - Short lock timeouts so a migration fails fast instead of queueing behind live traffic.
  - Backfill batch sizes small enough to keep each transaction short.
- **Signals**
  - Migration duration, lock wait time, backfill progress, and database load during backfills.
- **How to test**
  - Run the previous and next code versions against the schema at every step; both must work.

### 7.5 D5: Partitioning and sharding

**Problem.** A single table or database eventually outgrows one machine: queries slow down, maintenance takes hours, and one hot tenant affects everyone.

**Solution.** Partition large tables by a key that matches the main access pattern (time for append-heavy data, tenant or entity for lookups), so queries and maintenance touch only the relevant partitions. When one database is no longer enough, shard by the same key across several databases, with a routing function that maps each key to its shard.

- **Use when:** tables or tenants that grow without bound, or data with time-based retention.
- **Do not use:** before measurements show it is needed; partition keys that most queries do not filter on; cross-shard transactions.
- **Lives in:** the repository adapter (routing) and the migration command (partition management).

```
resolveShard(partitionKey) → ShardId
├── hashKey(partitionKey) → int
├── lookupShardMap(hash) → ShardId                                  (directory or hash ring)
└── setSpanAttributes(span, {db.shard})                             [trace]

connectionForShard(shardId) → Pool

managePartitions(table, policy, ctx) → void                         (scheduled job)
├── runAsSingleton("partitions.<table>", ttl, ctx)                  [kernel]
├── createUpcomingPartitions(table, policy.ahead) → void
├── detachExpiredPartitions(table, policy.retention) → void
└── archiveDetachedPartitions(partitions) → void

moveTenantToShard(tenant, fromShard, toShard, ctx) → Result
├── copyTenantData(tenant, fromShard, toShard)
├── replicateChanges(tenant) until lag ≈ 0
├── freezeWrites(tenant) → void
├── verifyCounts(tenant, fromShard, toShard) → Result               [error]
├── updateShardMap(tenant, toShard) → void
└── unfreezeWrites(tenant) → void
```

**Failure analysis**

- **Failures it handles**
  - Tables too large to query or maintain efficiently.
  - One tenant's load affecting all tenants.
  - Slow deletion of old data (dropping a partition replaces deleting millions of rows).
- **Failures it causes when misused**
  - Queries without the partition key scan every partition or every shard.
  - Hot partitions when the key is skewed (one huge tenant, or every write going to "today").
  - Cross-shard joins and transactions that cannot be made atomic.
- **Configuration**
  - Choose the key from the dominant query pattern; create time partitions well ahead of time.
- **Signals**
  - Load per partition or shard, queries without partition filters, and partition creation failures.
- **How to test**
  - Move a tenant between shards under write load; no write may be lost and reads must stay correct throughout.

### 7.6 D6: Read models (CQRS projections)

**Problem.** The shape that makes writes safe (normalized, versioned entities) is often the wrong shape for reads (lists, dashboards, search, joins across features). Complex read queries against the write model slow down writes and couple features together.

**Solution.** Keep the write model as the source of truth, and build separate read models from its events: denormalized tables, search indexes, or caches shaped for specific queries. Read models are eventually consistent and can be rebuilt from scratch at any time by replaying events.

- **Use when:** read patterns that differ substantially from the write shape; reads that combine data from several features.
- **Do not use:** read models for decisions that need current data; a read model as anyone's source of truth.
- **Lives in:** an event handler (H3) and a reaction (S3) that update the projection.

```
project<Event>(event, ctx) → Result
├── checkProcessed(tx, event.eventId, "projection.<name>")          [kernel]
├── upsertIfNewer(readModel, toReadRow(event), event.entityVersion) [cross]
├── recordProcessed(tx, event.eventId, "projection.<name>")         [kernel]
└── setGauge("projection.lag_seconds", now − event.occurredAt)      [metric]

rebuildProjection(name, ctx) → Result
├── runAsSingleton("projection.rebuild.<name>", ttl, ctx)           [kernel]
├── createShadowReadModel(name) → ReadModel
├── replayEvents(fromStart, into: shadow)
├── verifyShadow(shadow, sampleChecks) → Result                     [error]
└── swapReadModel(name, shadow) → void
```

**Failure analysis**

- **Failures it handles**
  - Expensive read queries slowing down the write path.
  - Corrupted or outdated read data: rebuild from events.
- **Failures it causes when misused**
  - Users seeing stale data right after their own change, unless the interface accounts for eventual consistency.
  - Projections that silently stop updating when their consumer fails.
- **Configuration**
  - Alert on projection lag; make every projection rebuildable.
- **Signals**
  - `projection.lag_seconds` per projection and rebuild duration.
- **How to test**
  - Rebuild a projection from scratch; it must match the incrementally maintained one.

### 7.7 D7: Row-level tenant isolation

**Problem.** In a shared database, every query must filter by tenant. A single query that forgets the filter, written in a hurry during an incident, leaks one tenant's data to another.

**Solution.** Enforce tenant filtering in two independent places: the repository adds the tenant filter to every query automatically, and the database enforces row-level security policies keyed on a session variable set at the start of each transaction. Either one alone is enough to prevent a leak; together they survive a mistake in either.

- **Use when:** any shared-schema multi-tenant data.
- **Do not use:** tenant ids taken from request input instead of the authenticated context; administrative queries that bypass policies without auditing.
- **Lives in:** the unit of work (session variable), the repository adapter (filter), and migrations (policies).

```
beginTenantTransaction(ctx) → Tx
├── beginTransaction(ctx)                                           [kernel]
├── setSessionTenant(tx, ctx.tenant) → void
└── ensureTenantSet(tx) → Result                                    [error]

scopeToTenant(query, ctx.tenant) → Query                            (repository, every query)

enableRowLevelSecurity(table) → Migration                           (migration)
└── createTenantPolicy(table, "tenant_id = session tenant") → void

runAdministrativeQuery(query, reason, ctx) → Result                 (bypasses policies)
├── ensureOperatorScope(ctx.principal, "admin.cross_tenant")        [error]
├── recordAudit(operator, query, reason, ctx.traceId)
└── executeWithoutPolicies(query)
```

**Failure analysis**

- **Failures it handles**
  - Cross-tenant data leaks from a missing filter in application code.
- **Failures it causes when misused**
  - Connection pooling that reuses a connection with the previous tenant's session variable still set.
  - Background jobs running without a tenant and either seeing nothing or bypassing policies.
- **Configuration**
  - Set the tenant per transaction (not per connection) and reset it on release.
- **Signals**
  - Queries executed without a tenant set, and administrative bypass counts.
- **How to test**
  - For every endpoint, request another tenant's resource with a valid token; the response must be not found.

### 7.8 D8: Soft delete, tombstones, and retention

**Problem.** Physically deleting rows immediately loses the ability to undo mistakes, breaks references held elsewhere, and leaves consumers of copies and caches unaware that the entity is gone. Keeping everything forever violates retention and privacy requirements.

**Solution.** Mark deleted entities with a deletion timestamp and publish a deletion event (a tombstone) so that copies, caches, and indexes remove them too. A scheduled purge job physically removes rows after the retention period. Personal data that must be erased everywhere, including backups, is encrypted with a per-subject key that is destroyed on erasure.

- **Use when:** user-facing deletes, data with legal retention rules, data copied to other features.
- **Do not use:** soft delete without filtering deleted rows from every query; retention without a purge job.
- **Lives in:** the service (delete command), the repository (default filter), and a scheduled purge job.

```
delete<Entity>(input, ctx) → Result<void, DomainError>              (S1 shape)
├── load<Entity>(id, tx, span)
├── authorize<Operation>(principal, entity, ctx)
├── markDeleted(entity, ctx.now) → <Entity>
├── save<Entity>(deleted, entity.version, tx, span)
├── enqueue<Entity>Deleted(deleted, ctx, tx, span)                  [v2.2]
└── recordIdempotency(key, input, ok, tx)                           [v2.2]

excludeDeleted(query) → Query                                       (repository default)

purgeExpired(policy, ctx) → count                                   (scheduled job)
├── runAsSingleton("purge.<f>", ttl, ctx)                           [kernel]
├── loop
│   ├── fetchExpiredBatch(policy.retention, batchSize) → Row[]
│   ├── hardDeleteBatch(rows) → void
│   └── throttle(rateLimit) → void
└── recordPurge(count, policy)                                      [log][metric]

eraseSubject(subjectId, ctx) → Result                               (privacy erasure)
├── destroySubjectKey(subjectId) → void
└── enqueueSubjectErased(subjectId, ctx)                            [v2.2]
```

**Failure analysis**

- **Failures it handles**
  - Accidental deletes that need to be undone.
  - Stale copies and caches still showing deleted entities.
  - Data kept longer than the law or policy allows.
- **Failures it causes when misused**
  - Deleted rows reappearing in queries that forget the filter.
  - Unique constraints blocking re-creation of an entity with the same natural key after a soft delete.
- **Configuration**
  - Default the repository to exclude deleted rows; include deletion status in unique indexes where re-creation is allowed.
- **Signals**
  - Rows awaiting purge, purge job duration, and erasure requests completed.
- **How to test**
  - Delete an entity; it must disappear from the owner, every copy, cache, and search index.

### 7.9 D9: Backup and point-in-time recovery

**Problem.** Replication protects against losing a machine, not against losing data. A bad migration, a buggy deployment, or an accidental delete is replicated to every replica within seconds.

**Solution.** Take regular full backups and continuously archive the write-ahead log, so the database can be restored to any moment within the retention window. Restores are tested on a schedule, and the ability to restore a single tenant or table is planned before it is needed.

- **Use when:** every database that holds data you cannot regenerate.
- **Do not use:** replicas as the backup strategy; backups that have never been restored.
- **Lives in:** platform operations, with a CLI command for verified restores.

```
scheduleBackups(policy) → void
├── takeFullBackup(db) → BackupId                                   (daily)
├── archiveWriteAheadLog(db) → void                                 (continuous)
├── verifyBackupIntegrity(backupId) → Result                        [error]
└── setGauge("backup.age_hours", age)                               [metric]

restoreToPointInTime(target, timestamp, ctx) → Result               (CLI command, audited)
├── ensureConfirmedForProduction(args, environment)                 [error]
├── restoreBaseBackup(target, nearestBefore(timestamp))
├── replayWriteAheadLog(target, until: timestamp)
├── verifyRestoredData(target, checks) → Result                     [error]
└── recordAudit(operator, target, timestamp, outcome)

restoreTenant(tenant, timestamp, ctx) → Result
├── restoreToPointInTime(scratchDatabase, timestamp, ctx)
├── extractTenantRows(scratchDatabase, tenant) → Rows
└── mergeIntoProduction(tenant, rows, conflictPolicy) → Result

drillRestore(schedule) → Report                                     (scheduled exercise)
└── measure actual recovery time and recovery point
```

**Failure analysis**

- **Failures it handles**
  - Data corruption or deletion that has already been replicated everywhere.
  - Loss of an entire database or region.
- **Failures it causes when misused**
  - Backups that fail silently for weeks.
  - Restores that take far longer than anyone assumed, discovered during an incident.
- **Configuration**
  - Retention long enough to catch problems noticed late; restore drills at least quarterly.
- **Signals**
  - Backup age, backup failures, and measured restore duration from drills.
- **How to test**
  - Restore to a timestamp just before a simulated bad migration; the data must match that moment.

---

## 8. Deployment design patterns

How code reaches production decides how often a defect reaches users, and how quickly it can be undone. These patterns make every release gradual, measured, and reversible.

There are nine deployment patterns.

- **R1 Immutable artifacts and externalized configuration**
- **R2 Rolling deployment**
- **R3 Blue-green deployment**
- **R4 Canary release with automated analysis**
- **R5 Feature flags for release**
- **R6 Shadow traffic**
- **R7 Migration-safe release ordering**
- **R8 Automated rollback**
- **R9 Cell-based deployment**

### 8.1 R1: Immutable artifacts and externalized configuration

**Problem.** If the artifact is rebuilt for each environment, or configuration is baked into it, what was tested is not what is deployed. Differences between environments become the source of production-only bugs.

**Solution.** Build one immutable, versioned artifact per commit and promote that same artifact through every environment. Everything that differs between environments (endpoints, limits, secrets) comes from configuration and secret stores at start-up, validated before the service accepts traffic.

- **Use when:** every deployable unit.
- **Do not use:** environment-specific builds; secrets inside artifacts or images.
- **Lives in:** the build pipeline and `kernel/config`.

```
buildArtifact(commit) → Artifact{version, digest}
├── compile(commit)
├── runTests(commit) → Result                                       [error]
├── scanDependencies(artifact) → Result                             [error]
├── signArtifact(artifact) → Signature
└── publishArtifact(artifact, registry)

promote(artifact, fromEnvironment, toEnvironment) → Result
├── verifySignature(artifact) → Result                              [error]
├── ensurePassedIn(artifact, fromEnvironment) → Result              [error]
└── deploy(artifact.digest, toEnvironment)                          (never rebuild)

startService(artifact, environment) → Result
├── getConfig(namespace)                                            [kernel]
├── validateConfig(config, schema) → errors                         [error]
├── loadSecrets(identity) → Secrets                                 [error]
└── refuse to become ready on any error
```

**Failure analysis**

- **Failures it handles**
  - Production-only bugs caused by different builds.
  - Unknown versions running in production.
- **Failures it causes when misused**
  - Configuration that is invalid in one environment only, discovered at deploy time; validate at start-up and in CI.
- **Signals**
  - Running version per instance, and configuration validation failures.
- **How to test**
  - Deploy the same artifact to two environments with different configuration; behavior must differ only where configuration differs.

### 8.2 R2: Rolling deployment

**Problem.** Replacing every instance at once makes the service unavailable during the switch and exposes all users to a defect at the same moment.

**Solution.** Replace instances in small batches. Each new instance must pass readiness before the next batch begins, and each old instance drains gracefully (Pattern 21) before it stops.

- **Use when:** the default for stateless services whose old and new versions can run side by side.
- **Do not use:** when old and new versions cannot coexist (incompatible contracts or schemas); see R7.
- **Lives in:** the orchestrator configuration and the release pipeline.

```
rollingDeploy(artifact, service, policy) → Result
├── for each batch of size policy.maxUnavailable
│   ├── startNewInstances(batch, artifact)
│   ├── waitForReadiness(newInstances, timeout) → Result            [error]
│   ├── drainOldInstances(batch)                                    (graceful shutdown)
│   ├── checkReleaseHealth(service, window) → Healthy | Degraded
│   └── Degraded → pauseRollout() → rollback(service)               (R8)
└── markRolloutComplete(service, artifact.version)
```

**Failure analysis**

- **Failures it handles**
  - Downtime during deployment.
  - A defect that crashes on start-up: the first batch never becomes ready and the rollout stops.
- **Failures it causes when misused**
  - Defects that appear only under load spread to every instance before anyone notices; pair with R4.
  - Version skew: old and new instances serving the same users with different behavior.
- **Signals**
  - Rollout progress, readiness failures, and error rate per version.
- **How to test**
  - Roll out a version that fails readiness; the rollout must halt with old instances still serving.

### 8.3 R3: Blue-green deployment

**Problem.** Some releases need an instant, complete switch and an equally instant way back, without a period of mixed versions.

**Solution.** Run two complete environments. Deploy the new version to the idle one, verify it with smoke tests, then switch all traffic at the router. The previous environment stays running, ready to take traffic back immediately.

- **Use when:** releases that must not run mixed versions; services where rollback speed matters more than infrastructure cost.
- **Do not use:** when the database schema is not compatible with both versions (R7 applies here as well).
- **Lives in:** the router or load balancer configuration and the release pipeline.

```
blueGreenDeploy(artifact, service) → Result
├── idle = idleEnvironment(service)
├── deploy(artifact, idle)
├── waitForReadiness(idle) → Result                                 [error]
├── runSmokeTests(idle) → Result                                    [error]
├── switchTraffic(service, to: idle)
├── checkReleaseHealth(service, window) → Healthy | Degraded
├── Degraded → switchTraffic(service, to: previous)                 (instant rollback)
└── retireAfter(previous, stabilityWindow)
```

**Failure analysis**

- **Failures it handles**
  - Mixed-version behavior during a release.
  - Slow rollbacks: switching back is a routing change.
- **Failures it causes when misused**
  - Long-lived connections or in-flight messages stranded on the old environment at switch time.
  - Double cost if the idle environment is kept running indefinitely.
- **Signals**
  - Traffic share per environment, and error rate immediately after switch.
- **How to test**
  - Switch to a broken version; the automated check must switch traffic back within the agreed time.

### 8.4 R4: Canary release with automated analysis

**Problem.** Many defects only show up with real traffic: unusual inputs, real load, real dependencies. A full rollout exposes every user before the defect is noticed.

**Solution.** Send a small share of real traffic to the new version, compare its error rate, latency, and saturation against the current version over the same period, and promote in steps only while the comparison stays within thresholds. Any significant regression stops the rollout and rolls back automatically.

- **Use when:** every production release of a user-facing or high-traffic service.
- **Do not use:** comparisons against a fixed threshold instead of against the current version under the same conditions; canaries too small to produce meaningful numbers.
- **Lives in:** the release pipeline and the traffic router.

```mermaid
flowchart LR
    D["Deploy canary"] --> C1["1 percent traffic"]
    C1 --> A1{"Analysis passes?"}
    A1 -- "yes" --> C2["10 percent"]
    C2 --> A2{"Analysis passes?"}
    A2 -- "yes" --> C3["50 percent"]
    C3 --> A3{"Analysis passes?"}
    A3 -- "yes" --> F["100 percent"]
    A1 -- "no" --> RB["Automated rollback"]
    A2 -- "no" --> RB
    A3 -- "no" --> RB
```

```
canaryRelease(artifact, service, plan) → Result
├── deployCanary(artifact, service) → CanaryGroup
├── for each step in plan.steps                                     (1%, 10%, 50%, 100%)
│   ├── shiftTraffic(service, canary, step.percent)
│   ├── observe(service, step.duration)
│   ├── analyzeCanary(canary, baseline, step.duration) → Pass | Fail | Inconclusive
│   │   ├── compareErrorRates(canary, baseline) → score
│   │   ├── compareLatency(canary, baseline, percentiles) → score
│   │   ├── compareSaturation(canary, baseline) → score
│   │   ├── checkSloBurn(service) → score
│   │   └── combineScores(scores, thresholds) → verdict
│   ├── Fail → rollback(service)                                    (R8)
│   └── Inconclusive → extend observation or hold
└── promoteCanary(service, artifact)
```

**Failure analysis**

- **Failures it handles**
  - Defects that only appear with real traffic, limited to a small share of users.
- **Failures it causes when misused**
  - Low-traffic services where a 1 percent canary sees too few requests to detect anything.
  - Canaries that receive different traffic than the baseline (only internal users, one region), producing misleading comparisons.
- **Configuration**
  - Step durations long enough to collect enough requests; route the canary a representative traffic mix.
- **Signals**
  - Canary versus baseline error rate, latency, and saturation, and the analysis verdict per step.
- **How to test**
  - Release a version with an injected error rate increase; analysis must fail and roll back at the first step.

### 8.5 R5: Feature flags for release

**Problem.** Deploying code and releasing behavior are tied together. Every new feature becomes visible the moment its code ships, and turning it off means another deployment.

**Solution.** Ship new behavior behind a flag that is off by default. Release it gradually by turning the flag on for internal users, then a percentage of users, then everyone. Turning it off is instant and needs no deployment. Remove the flag and the old code path once the release is complete.

- **Use when:** user-visible changes, risky logic changes, and kill switches for expensive features.
- **Do not use:** flags that are never removed; flags for configuration that belongs in config.
- **Lives in:** `kernel/config` (`isEnabled`, `getVariant`) and the service.

```
isEnabled(flag, ctx) → bool                                         [kernel]
├── readLocalSnapshot(flag) → Rules                                 (no network call per request)
├── evaluateTargeting(rules, ctx.tenant, ctx.principal) → match
├── evaluatePercentage(rules, stableHash(flag, subjectId)) → bool
├── (error path)
│   └── defaultValue(flag)                                          (safe default)
└── recordExposure(flag, variant, ctx)                              [metric]

flagLifecycle(flag) → void
├── createFlag(flag, owner, expiresOn)
├── rollout(flag, steps: internal → 1% → 10% → 50% → 100%)
├── removeOldCodePath(flag)
├── deleteFlag(flag)
└── failBuildIfExpired(flag)                                        (CI check)
```

**Failure analysis**

- **Failures it handles**
  - A released feature misbehaving: turn it off in seconds.
  - Big-bang releases: exposure grows gradually.
- **Failures it causes when misused**
  - Flag debt: hundreds of stale flags and untested combinations.
  - Kill switches whose safe default is "on," so a flag service outage enables the risky path.
  - Per-request remote flag evaluation adding latency and a new dependency.
- **Configuration**
  - Release flags default to off; kill switches default to the safe state; every flag has an owner and an expiry date.
- **Signals**
  - Exposures per variant, error rate per variant, and the number of expired flags.
- **How to test**
  - Make the flag service unavailable; every flag must evaluate to its safe default.

### 8.6 R6: Shadow traffic

**Problem.** Some changes, such as a rewritten query engine or a new storage backend, cannot be safely tested with a canary because any difference in results matters, even if no errors appear.

**Solution.** Copy real requests to the new version in the background, discard its responses, and compare them with the current version's responses. Users only ever see the current version's results.

- **Use when:** rewrites and replacements where correctness must be compared result by result.
- **Do not use:** for writes unless the shadow version writes to an isolated store; when the copied load could harm shared dependencies.
- **Lives in:** a traffic mirroring layer and a comparison job.

```
mirrorRequest(request, ctx) → void
├── shouldMirror(request, sampleRate) → bool
├── sendToShadow(request, ctx) → Response                           (asynchronous, never blocks)
└── recordPair(requestId, primaryResponse, shadowResponse)

compareShadowResults(pairs) → Report
├── normalize(response) → comparable                                (ignore timestamps, ids)
├── diff(primary, shadow) → Difference | Same
├── categorize(differences) → categories
└── setGauge("shadow.mismatch_rate", rate)                          [metric]
```

**Failure analysis**

- **Failures it handles**
  - Silent correctness regressions that produce no errors.
- **Failures it causes when misused**
  - Shadow writes reaching shared storage or sending real notifications.
  - Extra load on shared dependencies from mirrored traffic.
- **Signals**
  - Mismatch rate by category, and shadow latency.
- **How to test**
  - Mirror traffic with a deliberately changed result; the comparison must report the mismatch.

### 8.7 R7: Migration-safe release ordering

**Problem.** Code and schema change on different schedules. If a deployment requires a schema that does not exist yet, or a migration removes something the running code still uses, the release fails no matter which deployment pattern is used.

**Solution.** Order every release so that each step is compatible with both its neighbors. Additive migrations run before the code that uses them; destructive migrations run only after no running code uses the old structure (D4). Contract changes follow the same rule: providers add before consumers use, and consumers stop using before providers remove.

- **Use when:** every release that includes a schema or contract change.
- **Do not use:** a migration and its dependent code change in one step.
- **Lives in:** the release pipeline.

```
planRelease(changes) → OrderedSteps
├── classifyChange(change) → additive | destructive | code
├── additive migrations → before code that depends on them
├── destructive migrations → after every reader has switched
├── ensureEachStepCompatible(steps) → Result                        [error]
└── emit OrderedSteps

executeRelease(steps, ctx) → Result
├── for each step
│   ├── step is migration → runMigrations(db, step.set, ctx)        (D4)
│   ├── step is code → canaryRelease(artifact, service, plan)       (R4)
│   └── verifyStep(step) → Result                                   [error]
└── (error path)
    └── halt; roll back only code steps, never destructive migrations
```

**Failure analysis**

- **Failures it handles**
  - Releases that fail because code and schema are out of step.
  - Rollbacks that are impossible because the schema has already changed.
- **Failures it causes when misused**
  - Treating a rename as a single step; it is always several (D4).
- **Signals**
  - Release step durations and halted releases by reason.
- **How to test**
  - Roll the code back after each step of a release; every rollback must leave a working system.

### 8.8 R8: Automated rollback

**Problem.** When a release goes wrong, every minute spent noticing and deciding is a minute of user impact. Manual rollbacks at night are slow and error-prone.

**Solution.** Define release health signals in advance (error rate, latency, objective burn rate, crash loops). When they breach thresholds during or shortly after a release, roll back automatically to the last known good version and notify the owning team. Rollback restores code and flags, never destructive schema changes.

- **Use when:** every automated release.
- **Do not use:** rollback for data problems; those need repair or point-in-time recovery (D9).
- **Lives in:** the release pipeline.

```
watchRelease(service, version, window) → Healthy | Breached(reason)
├── checkErrorRate(service, version) → score
├── checkLatency(service, version) → score
├── checkSloBurnRate(service) → score
├── checkCrashLoops(service, version) → score
└── combine(scores, thresholds) → verdict

rollback(service, reason, ctx) → Result
├── lastKnownGood(service) → Version
├── deploy(lastKnownGood, service, strategy: fastest safe)
├── revertFlags(changedDuring: release) → void
├── waitForReadiness(service) → Result                              [error]
├── recordAudit("rollback", service, reason, version)
├── logWarn(ctx, "automated rollback", {service, reason})           [log]
└── notifyOwner(service, reason)
```

**Failure analysis**

- **Failures it handles**
  - Bad releases staying live while people investigate.
- **Failures it causes when misused**
  - Rollback loops when the previous version is also broken (for example, after a schema change it cannot use).
  - Rolling back unrelated changes because health signals are not scoped to the release.
- **Configuration**
  - Thresholds relative to the pre-release baseline; a cap of one automated rollback per release before paging a person.
- **Signals**
  - Automated rollbacks per week and time from breach to recovery.
- **How to test**
  - Release a version that breaches thresholds; it must be rolled back automatically within the agreed time.

### 8.9 R9: Cell-based deployment

**Problem.** When every customer is served by the same deployment, any bad release, bad configuration change, or noisy tenant affects everyone at once.

**Solution.** Divide the system into cells, each a complete, independent copy of the services and their data serving a subset of tenants. A thin routing layer maps each tenant to its cell. Releases go to one cell at a time, so a defect affects only that cell's tenants, and large or regulated tenants can have dedicated cells.

- **Use when:** large multi-tenant platforms where blast radius matters, or tenants with isolation or residency requirements.
- **Do not use:** before the operational tooling to create, release, and move tenants between cells is automated.
- **Lives in:** the routing layer, the tenant directory, and the release pipeline.

```
routeToCell(request, ctx) → Endpoint
├── resolveTenant(ctx) → TenantId                                   [kernel]
├── lookupTenantCell(tenant) → CellId                               (cached directory)
└── endpointFor(cellId, ctx.region) → Endpoint

releaseByCell(artifact, cells, plan) → Result
├── orderCells(cells) → [internal, low-risk, …, high-risk]
├── for each cell
│   ├── canaryRelease(artifact, cell, plan)                         (R4)
│   ├── watchRelease(cell, version, bakeTime)                       (R8)
│   └── Breached → rollback(cell) and halt
└── markReleased(artifact, all cells)

moveTenantToCell(tenant, fromCell, toCell, ctx) → Result
└── same structure as moveTenantToShard (D5), plus updateTenantCell(tenant, toCell)
```

**Failure analysis**

- **Failures it handles**
  - A bad release, configuration change, or noisy tenant affecting every customer.
  - Residency and isolation requirements for specific tenants.
- **Failures it causes when misused**
  - Cross-cell dependencies that let a failure in one cell spread to others.
  - Manual cell operations that drift apart over time.
- **Signals**
  - Health per cell, tenants per cell, and load per cell.
- **How to test**
  - Break one cell; tenants in other cells must be unaffected.

---

## 9. Middleware

Middleware runs before any feature code, for every kind of ingress. It lives in `src/shared/middleware/` and is shared by all features. Five middlewares run in this order.

```mermaid
flowchart LR
    I["Ingress"] --> T["Trace"]
    T --> E["Error"]
    E --> C["Context"]
    C --> A["Auth"]
    A --> D["Admission"]
    D --> H["Handler"]
```

Each middleware handles five kinds of ingress (HTTP, gRPC, events, CLI, and calls from other features), but gets its inputs from a different place for each.

Every file in this section and the following ones is described in two parts, as explained in [Section 3](#3-anatomy-of-a-feature-file): its **file structure** (what the file contains) and its **function structure** (what its functions call, in order).

### 9.1 `trace.middleware`

Starts the root span for the request, or continues the caller's trace when one is present, and ends it with the outcome.

**File structure**

```
src/shared/middleware/trace.middleware
├── header
│   └── Extract or start the root span, bind it to the request scope,
│       and end it with the request outcome.
├── imports
│   └── kernel/telemetry
│       ├── extractTraceContext
│       ├── startSpan
│       ├── setSpanAttributes
│       └── endSpan
├── constants
│   ├── SPAN_KIND_BY_INGRESS
│   └── ROOT_SPAN_NAME_FORMAT
├── local types
│   └── IngressKind = http | grpc | event | cli | internal
├── dependencies
│   └── tracer
└── exports
    └── TraceMiddleware
```

**Function structure**

```
public
└── handle(ingress, next) → Output
    ├── extractTraceContext(ingress.carrier)                           [trace][kernel]
    ├── rootSpanName(ingress)
    ├── spanKindFor(ingress)
    ├── startSpan(name, parentCtx, kind)                               [trace][kernel]
    ├── setSpanAttributes(rootSpan, transportAttributes(ingress))      [trace][kernel]
    ├── bindSpan(scope, rootSpan)
    ├── next()
    ├── setSpanAttributes(rootSpan, {outcome})                         [trace][kernel]
    └── endSpan(rootSpan)                                              [trace][kernel]

private
├── naming
│   ├── rootSpanName(ingress) → string
│   └── spanKindFor(ingress) → SpanKind
├── attributes
│   ├── transportAttributes(ingress) → map
│   └── outputOutcome(output) → string
└── scope
    ├── bindSpan(scope, span) → void
    └── currentSpan(scope) → Span
```

Where each ingress gets its parent trace:

- **HTTP and gRPC:** the `traceparent` header or metadata.
- **Events:** the `traceparent` field in the envelope.
- **CLI:** no parent; a new root trace starts.
- **Internal calls:** no new root; a child of the calling feature's span.

### 9.2 `error.middleware`

The global safety net. Anything that escapes every other layer is caught here, recorded, and turned into a safe response. Internal details never leak.

**File structure**

```
src/shared/middleware/error.middleware
├── header
│   └── Global safety net for anything not handled by an inner layer;
│       never leaks internal details to the caller.
├── imports
│   ├── kernel/telemetry
│   │   ├── recordErrorOnce
│   │   ├── logError
│   │   └── incrementCounter
│   ├── kernel/errors
│   │   └── internal
│   └── kernel/handler
│       ├── buildProblem
│       └── buildEnvelope
├── constants
│   └── FALLBACK_BY_INGRESS
├── local types
│   └── none
├── dependencies
│   └── none
└── exports
    └── ErrorMiddleware
```

**Function structure**

```
public
└── handle(ingress, next) → Output
    ├── next()
    └── (error path)
        ├── recordErrorOnce(currentSpan(scope), thrown)                [trace][error][kernel]
        ├── logError(ctx, "unhandled", fields)                         [log][kernel]
        ├── incrementCounter("ingress.unhandled", attrs)               [metric][kernel]
        └── buildFallbackOutput(ingress.kind, traceId)

private
└── fallback
    └── buildFallbackOutput(kind, traceId) → Output
        ├── fallbackHttp(traceId)          → 500 envelope
        ├── fallbackGrpc(traceId)          → INTERNAL
        ├── fallbackEvent(traceId)         → retry, then dead-letter
        ├── fallbackCli(traceId)           → exit 1
        └── fallbackInternal(traceId)      → err(internal)
```

### 9.3 `context.middleware` [v2.2]

Builds the request context, then enforces two preconditions before any feature code runs: a write must carry an idempotency key, and the deadline must not already have passed.

**File structure**

```
src/shared/middleware/context.middleware
├── header
│   └── Build the RequestContext; require an idempotency key on writes;
│       reject requests whose deadline has already passed.
├── imports
│   ├── kernel/context
│   │   ├── buildRequestContext
│   │   └── ensureDeadline
│   ├── kernel/errors
│   │   ├── invalidContext
│   │   └── deadlineExceeded
│   ├── kernel/telemetry
│   │   ├── setSpanAttributes
│   │   ├── setSpanResult
│   │   ├── logWarn
│   │   └── incrementCounter
│   └── kernel/handler
│       └── encoders for early rejection
├── constants
│   ├── DEFAULT_TIMEOUT_BUDGET
│   ├── MAX_TIMEOUT_BUDGET
│   └── DEADLINE_SAFETY_MARGIN
├── local types
│   └── none
├── dependencies
│   ├── clock
│   └── routeTable
└── exports
    └── ContextMiddleware
```

**Function structure**

```
public
└── handle(ingress, next) → Output
    ├── buildRequestContext(ingress, route)                            [kernel]
    ├── setSpanAttributes(rootSpan, contextAttributes(ctx))            [trace][kernel]
    ├── ensureWriteHasKey(route.isWrite, ctx.idempotencyKey)           [error]
    ├── ensureDeadline(ctx)                                            [error][kernel]
    ├── (rejected path)
    │   └── emitEarlyRejection(ingress, err)
    ├── bindContext(scope, ctx)
    └── next()

private
├── resolution
│   ├── resolveCorrelationId(ingress) → string
│   ├── resolveCausationId(ingress) → string
│   ├── resolveDeadline(ingress, timeoutBudget) → Timestamp
│   ├── resolveIdempotencyKey(ingress, isWrite) → string | none
│   └── clampTimeoutBudget(budget) → Duration
├── guards
│   └── ensureWriteHasKey(isWrite, key) → Result<void, InvalidContext>
├── rejection
│   └── emitEarlyRejection(ingress, err) → Output
│       ├── setSpanResult(rootSpan, err)                               [trace][kernel]
│       ├── logWarn(ctx, "rejected at ingress", {code})                [log][kernel]
│       ├── incrementCounter("ingress.rejected", {code})               [metric][kernel]
│       └── encodeRejection(ingress.kind, err) → Output                [error]
└── attributes
    └── contextAttributes(ctx) → map
```

Where each ingress gets its deadline and idempotency key:

- **HTTP:** deadline from the `x-deadline` header, otherwise now plus the route's budget; key from the `Idempotency-Key` header.
- **gRPC:** the native call deadline; key from metadata.
- **Events:** now plus the handler's budget; key is the envelope's event id.
- **CLI:** now plus the `--timeout` flag; key from `--idempotency-key`, required for write commands.
- **Internal calls:** inherited from the caller and never extended; key supplied by the caller.

### 9.4 `auth.middleware`

Authenticates the caller in the way that fits each kind of ingress, and resolves the principal and tenant. For calls from other features, it inherits the caller's principal and refuses any attempt to escalate it.

**File structure**

```
src/shared/middleware/auth.middleware
├── header
│   └── Authenticate per ingress kind; resolve principal and tenant;
│       prevent privilege escalation on internal calls.
├── imports
│   ├── kernel/security
│   │   ├── verifyToken
│   │   ├── verifyProducer
│   │   ├── toPrincipal
│   │   ├── resolveTenant
│   │   └── ensureNoEscalation
│   ├── kernel/errors
│   │   ├── unauthenticated
│   │   └── forbidden
│   └── kernel/telemetry
│       └── setSpanAttributes
├── constants
│   ├── ALLOWED_PRODUCERS
│   └── OPERATOR_ROLES
├── local types
│   └── Credential
├── dependencies
│   ├── keySet
│   ├── producerAllowList
│   └── operatorDirectory
└── exports
    └── AuthMiddleware
```

**Function structure**

```
public
└── handle(ingress, next) → Output
    ├── extractCredential(ingress)
    ├── authenticateByKind(ingress, credential) → Result<Claims>
    ├── toPrincipal(claims)                                            [kernel]
    ├── resolveTenant(claims)                                          [kernel]
    ├── ensureNoEscalation(callerPrincipal, principal)                 (internal only)   [error][kernel]
    ├── setSpanAttributes(rootSpan, {principal.type, tenant})          [trace][kernel]
    ├── (rejected path)
    │   └── emitEarlyRejection(ingress, err)
    ├── bindPrincipal(scope, principal, tenant)
    └── next()

private
├── extraction
│   └── extractCredential(ingress) → Credential
└── per kind
    └── authenticateByKind(ingress, credential) → Result<Claims>
        ├── verifyToken(credential)              (HTTP, gRPC)          [kernel]
        ├── verifyProducer(source, allowList)    (events)              [kernel]
        ├── resolveOperator(environment)         (CLI)
        └── inheritPrincipal(callerCtx)          (internal)
```

### 9.5 `admission.middleware`

Applies load shedding (Pattern 9) and rate limiting (Pattern 8) before the handler runs. Health check routes are always admitted.

**File structure**

```
src/shared/middleware/admission.middleware
├── header
│   └── Shed load by priority; enforce per-tenant quotas; never retry here.
├── imports
│   ├── kernel/resilience/rateLimit
│   │   └── rateLimiter
│   ├── kernel/resilience/loadShedding
│   │   ├── adaptiveLimiter
│   │   └── requestPriority
│   └── kernel/errors
│       ├── overloaded
│       └── rateLimited
├── constants
│   ├── PRIORITY_BY_ROUTE
│   └── ALWAYS_ADMIT_ROUTES
├── local types
│   └── none
├── dependencies
│   ├── rateLimiter
│   └── adaptiveLimiter
└── exports
    └── AdmissionMiddleware
```

**Function structure**

```
public
└── handle(ingress, next) → Output
    ├── isAlwaysAdmitted(route) → bool
    ├── requestPriority(route, principal)                              [kernel]
    ├── adaptiveLimiter.admit(priority)                                [kernel]
    ├── rateLimiter.tryConsume(resolveKey(...), cost)                  [kernel]
    ├── (rejected path)
    │   └── emitEarlyRejection(ingress, overloaded | rateLimited)
    ├── next()
    └── adaptiveLimiter.onComplete(latency, outcome)                   [kernel]

private
└── isAlwaysAdmitted(route) → bool
```

---

## 10. Handlers

A handler receives a request from one kind of ingress and translates it into a call to the service, then translates the result back. Handlers contain no business logic. That rule is what allows one feature to have five entry points that behave identically.

Every handler follows the same frame. Only the way it receives input and the way it emits output differ.

```mermaid
flowchart LR
    R["Receive"] --> D["Decode<br/>transport to plain object"]
    D --> V["Validate<br/>schema"]
    V --> S["Dispatch<br/>service"]
    S --> E["Encode<br/>result to transport"]
    E --> C["Complete<br/>metric and log"]
```

```
handler frame (every handler, every public function)
├── withSpan("handler.<transport>.<f>.<operation>", ctx, INTERNAL, fn)   [trace][kernel]
│   ├── decode → plain object
│   ├── schema validation                                              [cross]
│   └── dispatch → service                                             [cross]
├── encode success or failure for the transport
└── complete: one metric and one completion log                        [metric][log]
```

The five handlers and their files:

- **H1 REST:** `api/rest/v1/handlers/<f>.handler`
- **H2 gRPC:** `api/grpc/v1/handlers/<f>.grpc.handler`
- **H3 Events:** `api/events/v1/handlers/<f>.event.handler`
- **H4 CLI:** `api/cli/v1/handlers/<f>.cli.handler` (requires an Invariant C extension, see [Section 18](#18-open-items))
- **H5 Internal:** `api/internal/v1/handlers/<f>.internal.handler` (requires an Invariant C extension)

### 10.1 H1: REST handler

**File structure**

```
api/rest/v1/handlers/<f>.handler
├── header
│   └── Per operation: decode, validate, dispatch, encode.
│       One completion log and one metric per request.
├── imports
│   ├── kernel
│   │   ├── withSpan
│   │   ├── addSpanEvent
│   │   ├── setSpanAttributes
│   │   ├── mapErrorToHttp
│   │   ├── buildProblem
│   │   ├── buildEnvelope
│   │   ├── logInfo
│   │   └── incrementCounter
│   ├── contracts
│   │   ├── <f>.schema
│   │   └── <f>.types
│   └── feature
│       └── <f>.service (through index)
├── constants
│   ├── SPAN_PREFIX = "handler.http.<f>"
│   └── METRIC_REQUESTS = "http.requests"
├── local types
│   ├── HttpRequest
│   └── HttpResponse
├── dependencies
│   └── service: <F>Service
└── exports
    └── <F>HttpHandler
```

**Function structure**

```
public
├── handleCreate<Entity>(request) → HttpResponse
├── handleGet<Entity>(request) → HttpResponse
├── handleList<Entities>(request) → HttpResponse
└── handle<Operation>(request) → HttpResponse
    ├── withSpan(SPAN_PREFIX + ".<operation>", ctx, INTERNAL, fn)      [trace][kernel]
    │   ├── decode<Operation>Request(request, span)
    │   ├── schema.validate<Operation>Input(plain, ctx)                [cross]
    │   ├── (error path)
    │   │   └── addSpanEvent(span, "validation.failed", {fieldCount})  [trace][kernel]
    │   ├── setSpanAttributes(span, {entity.id})                       [trace][kernel]
    │   └── dispatch<Operation>(input, ctx)
    ├── emitSuccess(entity, ctx, status)
    ├── (error path)
    │   └── emitFailure(err, ctx)
    └── completeRequest(ctx, route, status, err?)

private
├── decoding
│   └── decode<Operation>Request(request, span) → Result<PlainObject>
│       ├── extractPathParams(request) → map
│       ├── extractQueryParams(request) → map
│       ├── extractJsonBody(request) → Result<map>                     [error]
│       └── addSpanEvent(span, "request.decoded", {bodyBytes})         [trace][kernel]
├── dispatch
│   └── dispatch<Operation>(input, ctx) → Result
│       └── service.<operation>(input, ctx)                            [cross]
├── encoding
│   ├── emitSuccess(entity, ctx, status) → HttpResponse
│   │   ├── schema.toApi<Entity>(entity)                               [cross]
│   │   ├── buildEnvelope(shape, traceId)                              [kernel]
│   │   └── setEntityHeaders(response, entity)                         (ETag, Location, X-Trace-Id)
│   └── emitFailure(err, ctx) → HttpResponse
│       ├── mapErrorToHttp(err)                                        [error][kernel]
│       ├── buildProblem(err, traceId)                                 [error][kernel]
│       └── setRetryAfter(response, err)                               (429, 503)
└── completion
    └── completeRequest(ctx, route, status, err?) → void
        ├── incrementCounter(METRIC_REQUESTS, {route, status})         [metric][kernel]
        └── logInfo(ctx, "request completed", fields)                  [log][kernel]
```

How domain errors become HTTP responses:

- `invalidInput`, `invalidContext`: 400 with field errors
- `unauthenticated`: 401
- `forbidden`: 403
- `notFound`: 404
- `conflict`: 409, after internal retries are exhausted
- `businessRule`, `idempotencyConflict`: 422 with a reason code
- `rateLimited`: 429 with `Retry-After`
- `dependencyUnavailable`, `overloaded`: 503 with `Retry-After`
- `deadlineExceeded`: 504
- `internal`: 500 with the trace id only

### 10.2 H2: gRPC handler

**File structure**

```
api/grpc/v1/handlers/<f>.grpc.handler
├── header
│   └── Per RPC: decode, validate, dispatch, encode; map domain errors
│       to gRPC status codes.
├── imports
│   ├── kernel
│   │   ├── withSpan
│   │   ├── addSpanEvent
│   │   ├── mapErrorToGrpc
│   │   ├── logInfo
│   │   └── incrementCounter
│   ├── contracts
│   │   ├── <f>.schema
│   │   └── <f>.types
│   └── feature
│       └── <f>.service (through index)
├── constants
│   ├── SPAN_PREFIX = "handler.grpc.<f>"
│   └── METRIC_CALLS = "grpc.requests"
├── local types
│   └── RpcCall
├── dependencies
│   └── service: <F>Service
└── exports
    └── <F>GrpcHandler
```

**Function structure**

```
public
└── handle<Operation>(message, call) → <Operation>Response
    ├── withSpan(SPAN_PREFIX + ".<operation>", ctx, INTERNAL, fn)      [trace][kernel]
    │   ├── decode<Operation>Message(message)
    │   ├── schema.validate<Operation>Input(plain, ctx)                [cross]
    │   ├── (error path)
    │   │   └── addSpanEvent(span, "validation.failed")                [trace][kernel]
    │   └── dispatch<Operation>(input, ctx)
    ├── encode<Operation>Response(entity)
    ├── (error path)
    │   └── emitRpcError(err, call)
    └── completeCall(ctx, method, code)

private
├── decoding
│   └── decode<Operation>Message(message) → PlainObject
├── dispatch
│   └── dispatch<Operation>(input, ctx) → Result
│       └── service.<operation>(input, ctx)                            [cross]
├── encoding
│   ├── encode<Operation>Response(entity) → <Operation>Response
│   │   └── schema.toApi<Entity>(entity)                               [cross]
│   └── emitRpcError(err, call) → void
│       ├── mapErrorToGrpc(err)                                        [error][kernel]
│       ├── attachTraceMetadata(call, traceId)                         [trace]
│       └── failCall(call, code, details)
└── completion
    └── completeCall(ctx, method, code) → void
        ├── incrementCounter(METRIC_CALLS, {method, code})             [metric][kernel]
        └── logInfo(ctx, "call completed", fields)                     [log][kernel]
```

How domain errors become gRPC status codes:

- `invalidInput`, `invalidContext`, `idempotencyConflict`: `INVALID_ARGUMENT`
- `unauthenticated`: `UNAUTHENTICATED`
- `forbidden`: `PERMISSION_DENIED`
- `notFound`: `NOT_FOUND`
- `businessRule`: `FAILED_PRECONDITION` with a reason code
- `conflict`: `ABORTED`
- `rateLimited`, `overloaded`: `RESOURCE_EXHAUSTED`
- `dependencyUnavailable`: `UNAVAILABLE`
- `deadlineExceeded`: `DEADLINE_EXCEEDED`
- `internal`: `INTERNAL`

### 10.3 H3: Event handler

Receives messages from the durable log: events from other domains, and effects this feature scheduled for itself. Its output is an acknowledgement decision: commit the offset, retry later, or dead-letter.

**File structure**

```
api/events/v1/handlers/<f>.event.handler
├── header
│   └── Decode, upcast, route, dispatch, decide acknowledgement.
│       One message in flight per entity key.
├── imports
│   ├── kernel
│   │   ├── withSpan
│   │   ├── addSpanEvent
│   │   ├── setSpanAttributes
│   │   ├── mapErrorToAck
│   │   ├── sendToDeadLetter
│   │   ├── withIdempotencyKey
│   │   ├── createConsumerController
│   │   ├── logInfo
│   │   └── incrementCounter
│   ├── contracts
│   │   └── <f>.schema
│   └── feature
│       └── <f>.service
├── constants
│   ├── SUBSCRIPTIONS
│   │   ├── <ExternalEvent>@version
│   │   └── <Effect>@version
│   ├── MAX_ATTEMPTS
│   ├── DEAD_LETTER_TOPIC
│   └── SPAN_PREFIX = "handler.event.<f>"
├── local types
│   ├── DecodedEnvelope
│   └── AckDecision
├── dependencies
│   ├── service: <F>Service
│   ├── consumerController
│   └── deadLetterProducer
└── exports
    └── <F>EventHandler
```

**Function structure**

```
public
├── subscriptions() → Subscription[]
├── start(consumer) → void
│   ├── consumerController.setConcurrency(perPartition = 1)            [kernel]
│   └── consumerController.pauseWhen(downstreamCircuitOpen)            [kernel]
└── onMessage(envelope, delivery) → AckDecision
    ├── setSpanAttributes(rootSpan, messagingAttributes(delivery))     [trace][kernel]
    ├── withSpan(SPAN_PREFIX + ".<type>", ctx, INTERNAL, fn)           [trace][kernel]
    │   ├── decodeEnvelope(envelope)
    │   ├── schema.fromEvent(type, version, payload, ctx)              [cross]
    │   ├── (error path)
    │   │   └── addSpanEvent(span, "event.malformed")                  [trace][kernel]
    │   ├── routeByType(type)                                          [error]
    │   └── handlerFn(plain, ctx)
    ├── decideAck(result, delivery)
    ├── emitAck(decision, delivery, envelope)
    └── completeMessage(ctx, type, decision)

private
├── decoding
│   └── decodeEnvelope(envelope) → DecodedEnvelope
├── routing
│   └── routeByType(type) → Result<HandlerFn>
├── per message type
│   ├── handle<ExternalEvent>(plain, ctx) → Result
│   │   ├── schema.validate<ExternalEvent>(plain)                      [cross]
│   │   ├── withIdempotencyKey(ctx, eventId)                           [kernel]
│   │   └── service.on<ExternalEvent>(input, ctx)                      [cross]
│   └── handle<Effect>(plain, ctx) → Result                            [v2.2]
│       ├── schema.validate<Effect>(plain)                             [cross]
│       ├── withIdempotencyKey(ctx, effectId)                          [kernel]
│       └── service.run<Effect>(input, ctx)                            [cross]
├── acknowledgement
│   ├── decideAck(result, delivery) → AckDecision
│   │   └── mapErrorToAck(err, attempt, MAX_ATTEMPTS)                  [error][kernel]
│   └── emitAck(decision, delivery, envelope) → void
│       ├── commitOffset(delivery)
│       ├── consumerController.scheduleRetry(delivery, backoffFor(attempt))   [kernel]
│       └── sendToDeadLetter(envelope, reason, attempt, ctx)           [kernel]
├── attributes
│   └── messagingAttributes(delivery) → map
└── completion
    └── completeMessage(ctx, type, decision) → void
        ├── incrementCounter("events.processed", {type, decision})     [metric][kernel]
        └── logInfo(ctx, "message handled", fields)                    [log][kernel]
```

How results become acknowledgement decisions:

- **Success:** commit the offset.
- **`businessRule`:** commit the offset. A rejection is a valid outcome, not a failure.
- **`conflict`, `dependencyUnavailable`, `deadlineExceeded`:** schedule a retry with backoff, without committing.
- **Retries exhausted:** dead-letter, commit, alert.
- **Malformed message, `notFound`, `idempotencyConflict`:** dead-letter immediately, commit, alert.

### 10.4 H4: CLI handler

Runs operational commands. Destructive commands in production require explicit confirmation, every command can run as a dry run, and every execution is audited.

**File structure**

```
api/cli/v1/handlers/<f>.cli.handler
├── header
│   └── Parse, guard, validate, plan or execute, output, audit, exit code.
├── imports
│   ├── kernel
│   │   ├── withSpan
│   │   ├── mapErrorToExitCode
│   │   ├── logInfo
│   │   └── incrementCounter
│   ├── contracts
│   │   ├── <f>.schema
│   │   └── <f>.types
│   └── feature
│       └── <f>.service (through index)
├── constants
│   ├── COMMANDS
│   ├── EXIT_CODES
│   └── OUTPUT_FORMATS = [json, table]
├── local types
│   ├── CliArgs
│   └── Io
├── dependencies
│   ├── service: <F>Service
│   ├── auditLog
│   └── environment
└── exports
    └── <F>CliHandler
```

**Function structure**

```
public
├── commands() → CommandSpec[]
└── run<Command>(argv, stdin, io) → ExitCode
    ├── withSpan("handler.cli.<f>.<command>", ctx, INTERNAL, fn)       [trace][kernel]
    │   ├── parseArgs(argv)                                            [error]
    │   ├── readInput(args, stdin)                                     [error]
    │   ├── ensureConfirmedForProduction(args, environment)            [error]
    │   ├── schema.validate<Operation>Input(plain, ctx)                [cross]
    │   ├── dispatchPlan<Operation>(input, ctx)                        (dry run)
    │   └── dispatch<Operation>(input, ctx)
    ├── emitPlan(io, plan, format) | emitResult(io, shape, format)
    ├── (error path)
    │   ├── emitError(io, err, traceId)
    │   └── mapErrorToExitCode(err)                                    [error][kernel]
    ├── recordAudit(operator, command, args, outcome, traceId)
    └── completeCommand(ctx, command, exitCode)

private
├── parsing
│   ├── parseArgs(argv) → Result<CliArgs>
│   └── readInput(args, stdin) → Result<PlainObject>
├── guards
│   └── ensureConfirmedForProduction(args, environment) → Result
├── dispatch
│   ├── dispatchPlan<Operation>(input, ctx) → Result<Plan>
│   │   └── service.plan<Operation>(input, ctx)                        [cross]
│   └── dispatch<Operation>(input, ctx) → Result
│       └── service.<operation>(input, ctx)                            [cross]
├── output
│   ├── emitPlan(io, plan, format)
│   ├── emitResult(io, shape, format)
│   │   └── schema.toApi<Entity>(entity)                               [cross]
│   ├── emitUsage(io, error)
│   ├── emitValidationErrors(io, errors)
│   └── emitError(io, err, traceId)
├── audit
│   └── recordAudit(operator, command, args, outcome, traceId)
│       └── redactArgs(args) → map
└── completion
    └── completeCommand(ctx, command, exitCode) → void
        ├── incrementCounter("cli.commands", {command, exitCode})      [metric][kernel]
        └── logInfo(ctx, "command completed", fields)                  [log][kernel]
```

How domain errors become exit codes:

- `0`: success
- `1`: `internal`
- `2`: usage error, `invalidInput`, `invalidContext`, `idempotencyConflict`, missing production confirmation
- `3`: `unauthenticated`, `forbidden`
- `4`: `notFound`
- `5`: `businessRule`
- `75`: `conflict`, `dependencyUnavailable`, `deadlineExceeded`, `rateLimited`, `overloaded` (temporary; safe to rerun with the same idempotency key)

### 10.5 H5: Internal handler

The entry point other features use, exported through the feature's `index`. An in-process call from another feature gets exactly the same validation, authorization, and error mapping as a network call, so that splitting the two features into separate deployments later changes nothing.

**File structure**

```
api/internal/v1/handlers/<f>.internal.handler
├── header
│   └── Entry point for other features: same validation and errors as
│       remote calls; inherits the caller's context.
├── imports
│   ├── kernel
│   │   ├── deriveChildContext
│   │   ├── withSpan
│   │   ├── addSpanEvent
│   │   ├── ensureDeadline
│   │   └── incrementCounter
│   ├── contracts
│   │   ├── <f>.schema
│   │   └── <f>.types
│   └── feature
│       └── <f>.service
├── constants
│   └── SPAN_PREFIX = "handler.internal.<f>"
├── local types
│   └── none
├── dependencies
│   └── service: <F>Service
└── exports
    └── <operation> (re-exported by index)
```

**Function structure**

```
public
└── <operation>(input, callerCtx) → Result<<Operation>Output, DomainError>
    ├── deriveChildContext(callerCtx, callerSpan)                      [kernel]
    ├── withSpan(SPAN_PREFIX + ".<operation>", ctx, INTERNAL, fn)      [trace][kernel]
    │   ├── ensureDeadline(ctx)                                        [error][kernel]
    │   ├── schema.validate<Operation>Input(input, ctx)                [cross]
    │   ├── (error path)
    │   │   └── addSpanEvent(span, "validation.failed")                [trace][kernel]
    │   ├── dispatch<Operation>(input, ctx)
    │   └── shapeOutput(result)
    └── completeInternalCall(ctx, callerFeature, operation, outcome)

private
├── dispatch
│   └── dispatch<Operation>(input, ctx) → Result
│       └── service.<operation>(input, ctx)                            [cross]
├── output
│   └── shapeOutput(result) → Result<<Operation>Output>
│       └── schema.toApi<Entity>(entity)                               [cross]
└── completion
    └── completeInternalCall(ctx, callerFeature, operation, outcome) → void
        └── incrementCounter("internal.calls", attrs)                  [metric][kernel]
```

---

## 11. Schema

`contracts/<f>.schema` is the anti-corruption layer between the outside world and the domain. One schema file serves all five handlers, because each handler decodes its own transport into a plain object first. The schema then validates that plain object the same way regardless of where it came from.

It has four responsibilities.

- **Validate input** for each operation, collecting every field error rather than stopping at the first.
- **Upcast events** from older versions to the current version, step by step.
- **Shape public output**, exposing only public fields.
- **Shape event payloads** for the outbox.

**File structure**

```
contracts/<f>.schema
├── header
│   └── Per-operation validation, event upcasting, public output shapes,
│       and event payload shapes.
├── imports
│   ├── kernel
│   │   ├── withSpan
│   │   ├── invalidInput
│   │   ├── setSpanAttributes
│   │   ├── addSpanEvent
│   │   └── injectTraceContext
│   └── contracts
│       └── <f>.types
├── constants
│   ├── <OPERATION>_SPEC                      (field rules, one per operation)
│   ├── CURRENT_EVENT_VERSIONS
│   └── UPCASTERS
│       └── <Event>: [v1 to v2, v2 to v3]
├── local types
│   ├── FieldSpec
│   ├── FieldError
│   └── PlainObject
├── dependencies
│   └── none
└── exports
    └── every public function
```

**Function structure**

```
public
├── validate<Operation>Input(plain, ctx) → Result<<Operation>Input, ValidationError>
│   └── withSpan("schema.<f>.validate<Operation>", ctx, INTERNAL, fn)  [trace][kernel]
│       ├── checkRequiredFields(plain, spec)
│       ├── checkFieldTypes(plain, spec)
│       ├── checkFieldRanges(plain, spec)
│       ├── checkFieldEnums(plain, spec)
│       ├── checkFieldLengths(plain, spec)
│       ├── collectFieldErrors(lists)
│       ├── (error path)
│       │   ├── invalidInput(fieldErrors)                              [error][kernel]
│       │   └── setSpanAttributes(span, {validation.errors})           [trace][kernel]
│       ├── normalize<Operation>Input(plain)
│       └── to<Operation>Input(plain)
├── validate<ExternalEvent>(plain) → Result<<ExternalEvent>Input, ValidationError>
│   └── same steps as validate<Operation>Input
├── validate<Effect>(plain) → Result<<Effect>Input, ValidationError>   [v2.2]
│   └── same steps as validate<Operation>Input
├── fromEvent(type, version, payload, ctx) → Result<PlainObject, ValidationError>
│   └── withSpan("schema.<f>.fromEvent", ctx, INTERNAL, fn)            [trace][kernel]
│       ├── ensureKnownType(type)                                      [error]
│       ├── ensureSupportedVersion(type, version)                      [error]
│       ├── upcastToCurrent(type, version, payload)
│       │   └── addSpanEvent(span, "event.upcast", {from, to})         [trace][kernel]
│       └── (error path)
│           └── invalidInput(fieldErrors)                              [error][kernel]
├── toApi<Entity>(entity) → PublicShape
└── toEvent<Event>(entity, ctx) → EventPayload                         [v2.2]

private
├── field checks
│   ├── checkRequiredFields(plain, spec) → FieldError[]
│   ├── checkFieldTypes(plain, spec) → FieldError[]
│   ├── checkFieldRanges(plain, spec) → FieldError[]
│   ├── checkFieldEnums(plain, spec) → FieldError[]
│   ├── checkFieldLengths(plain, spec) → FieldError[]
│   └── collectFieldErrors(lists) → FieldError[]
├── normalization
│   ├── normalize<Operation>Input(plain) → PlainObject
│   ├── trimStrings(plain) → PlainObject
│   └── normalizeUnits(plain) → PlainObject
├── construction
│   ├── to<Operation>Input(plain) → <Operation>Input
│   └── to<ExternalEvent>Input(plain) → <ExternalEvent>Input
├── versioning
│   ├── ensureKnownType(type) → Result
│   ├── ensureSupportedVersion(type, version) → Result
│   ├── upcastToCurrent(type, version, payload) → PlainObject
│   ├── upcast<Event>V1ToV2(payload) → PlainObject
│   └── upcast<Event>V2ToV3(payload) → PlainObject
├── public shape
│   ├── pickPublicFields(entity) → map
│   └── formatPublicValues(map) → PublicShape
└── event shape
    ├── pickEventFields(entity) → map
    └── attachEventMetadata(map, version, ctx) → EventPayload
        └── injectTraceContext(payload, ctx.span)                      [trace][kernel]
```

---

## 12. Service

`service/<f>.service` is the domain orchestrator. It never performs input or output itself; it coordinates rules, the state machine, the workflow, and ports, inside a unit of work. The contract's Invariant B allows one service file per sub-domain responsibility; within each file, public functions take one of five shapes.

- **S1 Command:** writes to the feature's own entity.
- **S2 Query:** reads, never writes.
- **S3 Reaction:** reacts to another domain's event.
- **S4 Effect:** calls a dependency after commit and feeds the outcome back as a command.
- **S5 Process:** advances a multi-step saga.

```mermaid
flowchart TD
    subgraph S1["S1 Command"]
        A1["Check idempotency"] --> A2["Load entity"]
        A2 --> A3["Authorize"]
        A3 --> A4["Transition (machine)"]
        A4 --> A5["Evaluate policy (rules)"]
        A5 --> A6["Apply change"]
        A6 --> A7["Save if version matches"]
        A7 --> A8["Enqueue event and effect"]
        A8 --> A9["Record idempotency"]
    end
    A7 -- "conflict" --> A2
```

### 12.1 File structure

```
service/<f>.service
├── header
│   └── Blueprint for every public function, grouped by shape:
│       S1 command, S2 query, S3 reaction, S4 effect, S5 process.
├── imports
│   ├── kernel
│   │   ├── withSpan
│   │   ├── ensureDeadline
│   │   ├── setSpanAttributes
│   │   ├── addSpanEvent
│   │   ├── mapPortError
│   │   ├── retryTransaction
│   │   ├── checkIdempotency
│   │   ├── hashInput
│   │   ├── withIdempotencyKey
│   │   ├── logWarn
│   │   ├── incrementCounter
│   │   ├── isEnabled
│   │   └── domain error constructors
│   ├── contracts
│   │   ├── <f>.types
│   │   └── <f>.schema (event shapes only)
│   ├── domain
│   │   ├── <f>.rules
│   │   ├── <f>.machine
│   │   └── <f>.workflow
│   └── ports
│       ├── <f>.repository.port
│       ├── <f>.<dependency>.port
│       └── <f>.<otherF>.port
├── constants
│   ├── SPAN_PREFIX = "service.<f>"
│   ├── TRANSACTION_RETRY_POLICY
│   ├── MAX_PAGE_SIZE
│   ├── FILTER_ALLOWLIST
│   └── SORT_ALLOWLIST
├── local types
│   ├── <Operation>PolicyCtx
│   ├── EffectOutcome
│   └── StepOutcome
├── dependencies
│   ├── repository: <f>.repository.port
│   ├── dependencyPort: <f>.<dependency>.port
│   ├── otherFeaturePort: <f>.<otherF>.port
│   ├── unitOfWork: UnitOfWork                                         [kernel]
│   ├── idempotency: IdempotencyStore                                  [kernel][v2.2]
│   ├── rules: <f>.rules
│   ├── machine: <f>.machine
│   ├── workflow: <f>.workflow
│   └── flags: FeatureFlags                                            [kernel]
└── exports
    └── <F>Service
```

### 12.2 Public functions

```
public
├── S1 command
│   ├── create<Entity>(input, ctx) → Result<<Entity>, DomainError>
│   └── <operation>(input, ctx) → Result<<Entity>, DomainError>
├── S2 query
│   ├── get<Entity>(input, ctx) → Result<<Entity>, DomainError>
│   └── list<Entities>(input, ctx) → Result<Page<<Entity>>, DomainError>
├── S3 reaction
│   └── on<ExternalEvent>(input, ctx) → Result<void, DomainError>
├── S4 effect
│   └── run<Effect>(effect, ctx) → Result<void, DomainError>           [v2.2]
├── S5 process
│   ├── start<Process>(input, ctx) → Result<<Process>, DomainError>
│   └── advance<Process>(outcome, ctx) → Result<<Process>, DomainError>
└── dry run
    └── plan<Operation>(input, ctx) → Result<Plan, DomainError>        (CLI, no writes)
```

### 12.3 The common frame

Every public function in the service runs inside the same frame, whatever its shape.

```
<anyPublicFunction>(input, ctx) → Result
└── withSpan(SPAN_PREFIX + ".<name>", ctx, INTERNAL, fn)               [trace][kernel]
    ├── ensureDeadline(ctx)                                            [error][kernel]
    ├── setSpanAttributes(span, {operation, entity.id})                [trace][kernel]
    ├── <shape-specific core>
    └── (error path)
        └── mapPortError(err)                                          [error][kernel]
```

### 12.4 S1: Command

```
<operation>(input, ctx) → Result<<Entity>, DomainError>
├── checkIdempotency(idempotency, key, hashInput(input), span)         [kernel][v2.2]
├── (error path)
│   └── idempotencyConflict()                                          [error][kernel]
└── retryTransaction(run<Operation>Transaction, ctx, span, policy)     [kernel]
    └── run<Operation>Transaction(input, ctx, span) → Result
        └── unitOfWork.run(tx, fn)                                     [kernel]
            ├── load<Entity>(id, tx, span)
            ├── authorize<Operation>(principal, entity, ctx)
            ├── transition<Entity>(entity, <TRANSITION>, ctx)
            ├── evaluate<Operation>Policy(entity, input, ctx)
            ├── apply<Operation>(entity, input, nextState)
            ├── save<Entity>(updated, entity.version, tx, span)
            ├── enqueue<Event>(updated, ctx, tx, span)                 [v2.2]
            ├── enqueue<Effect>(updated, ctx, tx, span)                [v2.2]
            └── recordIdempotency(key, input, updated, tx)             [v2.2]

create<Entity>(input, ctx) → Result<<Entity>, DomainError>
└── same as <operation>, with these steps replacing load and transition
    ├── ensure<Entity>NotExists(id, tx)
    ├── initial<Entity>(input, now)
    └── insert<Entity>(entity, tx, span)
```

### 12.5 S2: Query

```
get<Entity>(input, ctx) → Result<<Entity>, DomainError>
├── load<Entity>(id, none, span)                                       (cache-backed adapter)
└── authorizeRead(principal, entity, ctx)

list<Entities>(input, ctx) → Result<Page<<Entity>>, DomainError>
├── scopeQuery(input, tenant, principal)
├── applyFilterAllowlist(query)
├── applySortAllowlist(query)
├── clampPageSize(query, MAX_PAGE_SIZE)
├── decodeCursor(query.cursor)
├── find<Entities>(query, span)
└── encodeCursor(page)
```

No unit of work, no idempotency, and no outbox: a query never writes. Pagination follows D3 (keyset pagination), and reads may use a replica according to D2.

### 12.6 S3: Reaction

```
on<ExternalEvent>(input, ctx) → Result<void, DomainError>
├── checkIdempotency(idempotency, eventId, hashInput(input), span)     [kernel][v2.2]
└── retryTransaction(react<ExternalEvent>, ctx, span, policy)          [kernel]
    └── react<ExternalEvent>(input, ctx, span) → Result
        └── unitOfWork.run(tx, fn)                                     [kernel]
            ├── load<Entity>ForEvent(input, tx, span)
            ├── transition<Entity>(entity, <TRANSITION>, ctx)
            ├── evaluate<ExternalEvent>Policy(entity, input, ctx)
            ├── apply<ExternalEvent>(entity, input, nextState)
            ├── save<Entity>(updated, entity.version, tx, span)
            ├── enqueue<Event>(updated, ctx, tx, span)                 [v2.2]
            ├── recordIdempotency(eventId, input, ok, tx)              [v2.2]
            └── (error path)
                └── markRejectionAsOutcome(result, span)
```

A reaction never calls another domain synchronously. It uses the data in the event or a local copy.

### 12.7 S4 Effect and S5 Process

```
run<Effect>(effect, ctx) → Result<void, DomainError>                   [v2.2]
├── withIdempotencyKey(ctx, effect.effectId)                           [kernel]
├── call<Dependency><Action>(effect, ctx, span)
├── classifyEffectOutcome(result)
├── on<Effect>Succeeded(effect, output, ctx)                           (S1 structure)
├── (error path)
│   ├── dependencyUnavailable(retryAfter)                              [error][kernel]
│   ├── on<Effect>Failed(effect, reason, ctx)                          (S1 structure)
│   ├── logWarn(ctx, "effect failed", {type})                          [log][kernel]
│   └── incrementCounter("effects.failed", {type})                     [metric][kernel]
└── incrementCounter("effects.completed", {type})                      [metric][kernel]

start<Process>(input, ctx) → Result<<Process>, DomainError>
└── unitOfWork.run(tx, fn)                                             [kernel]
    ├── initial<Process>(input, now)
    ├── insert<Process>(process, tx)
    ├── firstStep(process)
    └── enqueueStepEffect(process, step, ctx, tx, span)                [v2.2]

advance<Process>(outcome, ctx) → Result<<Process>, DomainError>
└── retryTransaction(advance<Process>Transaction, ctx, span, policy)   [kernel]
    └── unitOfWork.run(tx, fn)                                         [kernel]
        ├── load<Process>(processId, tx)
        ├── ensureStepMatches(process, outcome.stepId)
        ├── nextStep(process, outcome)
        ├── save<Process>Progress(process, next, tx)
        ├── enqueueStepEffect(process, next, ctx, tx, span)            [v2.2]
        ├── complete<Process>(process, tx)
        ├── enqueue<Process>Completed(process, ctx, tx)                [v2.2]
        ├── mark<Process>Compensating(process, tx)
        └── enqueueCompensations(process, completedSteps, ctx, tx)     [v2.2]
```

An effect never changes the entity directly. Its outcome re-enters the service as a new command, so every state change goes through the same validation, versioning, and outbox steps.

### 12.8 Private functions, grouped by purpose

```
private
├── loading
│   ├── load<Entity>(id, tx, span) → Result<<Entity>, NotFound>
│   │   ├── repository.get(id, tx)                                     [cross]
│   │   └── addSpanEvent(span, "entity.loaded", {version})             [trace][kernel]
│   ├── load<Entity>ForEvent(input, tx, span) → Result<<Entity>>
│   ├── load<Process>(processId, tx) → Result<<Process>>
│   └── find<Entities>(query, span) → Result<Page<<Entity>>>
│       ├── repository.find(query)                                     [cross]
│       └── setSpanAttributes(span, {result.count})                    [trace][kernel]
├── authorization
│   ├── authorize<Operation>(principal, entity, ctx) → Result
│   └── authorizeRead(principal, entity, ctx) → Result
│       ├── rules.evaluate(authorizeTable, ruleCtx, ctx)               [cross]
│       └── (error path)
│           └── notFound("not_visible")                                [error][kernel]
├── lifecycle
│   └── transition<Entity>(entity, transition, ctx) → Result<State>
│       ├── machine.transition(status, transition, guardCtx)           [cross]
│       └── (error path)
│           └── businessRule("<operation>_not_allowed")                [error][kernel]
├── policy
│   ├── evaluate<Operation>Policy(entity, input, ctx) → Result
│   └── evaluate<ExternalEvent>Policy(entity, input, ctx) → Result
│       ├── rules.evaluate(policyTable, ruleCtx, ctx)                  [cross]
│       └── (error path)
│           └── businessRule(decision.code)                            [error][kernel]
├── computation (pure)
│   ├── apply<Operation>(entity, input, nextState) → <Entity>
│   ├── apply<ExternalEvent>(entity, input, nextState) → <Entity>
│   ├── initial<Entity>(input, now) → <Entity>
│   └── initial<Process>(input, now) → <Process>
├── persistence
│   ├── save<Entity>(updated, expectedVersion, tx, span) → Result
│   │   ├── repository.saveIfVersion(updated, expectedVersion, tx)     [cross][v2.2]
│   │   ├── addSpanEvent(span, "entity.saved", {version})              [trace][kernel]
│   │   └── (error path)
│   │       └── conflict()                                             [error][kernel]
│   ├── insert<Entity>(entity, tx, span) → Result
│   │   └── repository.insert(entity, tx)                              [cross]
│   ├── ensure<Entity>NotExists(id, tx) → Result
│   │   ├── repository.exists(id, tx)                                  [cross]
│   │   └── (error path)
│   │       └── conflict()                                             [error][kernel]
│   ├── insert<Process>(process, tx) → Result
│   ├── save<Process>Progress(process, next, tx) → Result
│   ├── complete<Process>(process, tx) → Result
│   └── mark<Process>Compensating(process, tx) → Result
├── messaging                                                          [v2.2]
│   ├── enqueue<Event>(entity, ctx, tx, span) → void
│   │   ├── schema.toEvent<Event>(entity, ctx)                         [cross]
│   │   ├── tx.outbox.add(event)                                       [kernel]
│   │   └── addSpanEvent(span, "event.enqueued", {type})               [trace][kernel]
│   ├── enqueue<Effect>(entity, ctx, tx, span) → void
│   │   ├── build<Effect>(entity, ctx) → Effect
│   │   ├── tx.outbox.add(effect)                                      [kernel]
│   │   └── addSpanEvent(span, "effect.enqueued", {type})              [trace][kernel]
│   ├── enqueueStepEffect(process, step, ctx, tx, span) → void
│   ├── enqueue<Process>Completed(process, ctx, tx) → void
│   └── enqueueCompensations(process, steps, ctx, tx) → void
├── idempotency                                                        [v2.2]
│   └── recordIdempotency(key, input, result, tx) → void
│       └── tx.idempotency.record(key, hashInput(input), result)       [kernel]
├── integration
│   ├── call<Dependency><Action>(effect, ctx, span) → Result
│   │   ├── build<Action>Request(effect) → <Action>Input
│   │   ├── dependencyPort.<action>(request, ctx)                      [cross]
│   │   └── addSpanEvent(span, "dependency.called", {outcome})         [trace][kernel]
│   ├── call<OtherF><Operation>(input, ctx, span) → Result
│   │   └── otherFeaturePort.<operation>(input, ctx)                   [cross]
│   └── classifyEffectOutcome(result) → Succeeded | Retryable | Failed [error]
├── process
│   ├── firstStep(process) → Step
│   │   └── workflow.first(process.definition)                         [cross]
│   ├── nextStep(process, outcome) → Next | Done | Compensate
│   │   └── workflow.next(process.state, outcome)                      [cross]
│   ├── ensureStepMatches(process, stepId) → Result                    [error]
│   └── completedSteps(process) → Step[]
├── querying
│   ├── scopeQuery(input, tenant, principal) → Query
│   ├── applyFilterAllowlist(query) → Result<Query>                    [error]
│   ├── applySortAllowlist(query) → Result<Query>                      [error]
│   ├── clampPageSize(query, max) → Query
│   ├── decodeCursor(cursor) → Result<Cursor>                          [error]
│   └── encodeCursor(page) → string
└── outcomes
    └── markRejectionAsOutcome(result, span) → Result
        └── addSpanEvent(span, "reaction.rejected", {code})            [trace][kernel]
```

---

## 13. Rules

`domain/rules/<f>.rules` holds business decisions as data. Each table is a list of rows, each with a priority, a condition, and an outcome. Evaluation is deterministic: rows are sorted by priority, any matching deny wins (deny-override), and if nothing matches the answer is deny (closed by default). Rules read time only from the context, never from a clock, so every decision can be tested exactly.

**File structure**

```
domain/rules/<f>.rules
├── header
│   └── Decision tables as data; priority order; deny-override;
│       closed by default.
├── imports
│   └── kernel
│       ├── withSpan
│       ├── setSpanAttributes
│       └── recordErrorOnce
├── constants
│   ├── authorizeTable
│   ├── <operation>PolicyTable
│   └── eligibilityTable
│       └── each row: {id, priority, when: predicate, then: Allow | Deny(code)}
├── local types
│   ├── Row
│   ├── Decision
│   ├── AuthorizeCtx
│   ├── PolicyCtx
│   └── EligibilityCtx
├── dependencies
│   └── none
└── exports
    ├── evaluate
    ├── authorizeTable
    ├── <operation>PolicyTable
    └── eligibilityTable
```

**Function structure**

```
public
└── evaluate(table, ruleCtx, ctx) → Decision
    └── withSpan("rules.<f>.<table>", ctx, INTERNAL, fn)               [trace][kernel]
        ├── sortByPriority(rows)
        ├── matchRows(rows, ruleCtx)
        ├── resolveDecision(matches)
        ├── setSpanAttributes(span, {rule.id, decision})               [trace][kernel]
        └── (error path, contract Rule 9)
            ├── recordErrorOnce(span, thrown)                          [trace][error][kernel]
            └── denyOnError()

private
├── engine
│   ├── sortByPriority(rows) → Row[]
│   ├── matchRows(rows, ruleCtx) → Row[]
│   ├── resolveDecision(matches) → Decision
│   ├── defaultDecision() → Deny("no_matching_rule")
│   └── denyOnError() → Deny("rule_error")
└── predicates (pure)
    ├── isOwner(ruleCtx) → bool
    ├── hasScope(ruleCtx, scope) → bool
    ├── isSameTenant(ruleCtx) → bool
    ├── isWithin<Window>(ruleCtx) → bool
    └── is<Condition>(ruleCtx) → bool
```

---

## 14. Ports

Ports are the outbound contracts the service depends on. They are interfaces only, with no implementation, and every method returns a `Result`. Methods that make calls on behalf of a request take the request context, so that deadlines, traces, and idempotency keys travel with the call.

**File structure** (the same for every port file)

```
infrastructure/ports/<f>.<kind>.port
├── header
│   └── Outbound contract: every method returns a Result and declares
│       the errors it can produce.
├── imports
│   ├── kernel/errors
│   │   ├── Result
│   │   ├── PortError
│   │   ├── Conflict
│   │   └── NotFound
│   └── contracts
│       └── <f>.types
├── constants
│   └── none
├── local types
│   └── query and value types used by the port
├── dependencies
│   └── none
└── exports
    └── <F><Kind>Port
```

**Function structure** (the interface of each of the six ports)

```
P1  <f>.repository.port                     system of record for <Entity>
├── get(id, tx?) → Result<<Entity>, NotFound | PortError>
├── find(query, tx?) → Result<Page<<Entity>>, PortError>
├── exists(id, tx?) → Result<bool, PortError>
├── insert(entity, tx) → Result<<Entity>, Conflict | PortError>
├── save(entity, tx?) → Result<<Entity>, PortError>
├── saveIfVersion(entity, expectedVersion, tx) → Result<<Entity>, Conflict | PortError>   [v2.2]
└── remove(id, tx?) → Result<void, PortError>

P2  <f>.cache.port                          read acceleration only
├── get(key) → Result<Value | Miss, PortError>
├── set(key, value, ttl) → Result<void, PortError>
└── delete(key) → Result<void, PortError>

P3  <f>.<dependency>.port                   an external system
└── <action>(input, ctx) → Result<<Action>Output, PortError>

P4  <f>.storage.port                        files and binary objects
├── issueUploadUrl(key, limits, ttl) → Result<SignedUrl, PortError>
├── issueDownloadUrl(key, ttl) → Result<SignedUrl, PortError>
├── head(key) → Result<ObjectInfo, NotFound | PortError>
└── delete(key) → Result<void, PortError>

P5  <f>.search.port                         search or vector index (eventually consistent)
├── upsertIfNewer(document, version) → Result<void, PortError>
├── remove(id) → Result<void, PortError>
└── query(q, tenant) → Result<SearchHit[], PortError>

P6  <f>.<otherF>.port                       another feature in the same system
└── <operation>(input, ctx) → Result<<Operation>Output, PortError>
```

P6 is how one feature depends on another without importing it. The dependency is declared in `context.yml`, can be replaced by an in-memory fake in tests, and can be pointed at a network adapter later without changing the service.

---

## 15. Adapters

Adapters implement ports and perform the actual input and output. Each one converts raw responses into domain types (the anti-corruption layer) and converts raw failures into `PortError`. They are the only place where driver, network, and client library exceptions are expected.

### 15.1 The adapter factory

Every adapter file exports one factory. The factory builds the raw adapter and wraps it in the pipeline that fits its kind, from [Section 6.2](#62-composition-pipelines). Adapter authors never compose decorators by hand.

```
create<F><Impl><Kind>Adapter(dependencies, config) → Port
├── new <F><Impl><Kind>Adapter(dependencies)
└── one of
    ├── composeReadPipeline(raw, config)                               [kernel]
    ├── composeWritePipeline(raw, config)                              [kernel]
    └── composeTransactionalPipeline(raw, config)                      [kernel]
```

The six adapters, one per port:

- **A1 Database:** `<f>.<db>.repository.adapter`, implements P1
- **A2 In-memory:** `<f>.memory.repository.adapter`, implements P1 for tests and local runs
- **A3 Cache:** `<f>.<cache>.cache.adapter`, implements P2
- **A4 External system:** `<f>.<dependency>.adapter`, implements P3
- **A5 Storage and search:** `<f>.<store>.storage.adapter` and `<f>.<engine>.search.adapter`, implement P4 and P5
- **A6 Cross-feature:** `<f>.<otherF>.internal.adapter`, implements P6

### 15.2 A1: Database adapter

Reads outside a transaction use the read pipeline. Everything inside a transaction uses the transactional pipeline, with a timeout only. Writes always happen inside a transaction, so they are never retried or circuit-broken per statement; the service retries the whole unit of work instead. Connection pooling follows D1, replica selection follows D2, and pagination follows D3.

**File structure**

```
infrastructure/adapters/<f>.<db>.repository.adapter
├── header
│   └── Persistence for <Entity> using FLOW_* queries only;
│       maps driver errors to PortError.
├── imports
│   ├── kernel
│   │   ├── tryCatch
│   │   ├── retryablePortError
│   │   ├── permanentPortError
│   │   ├── conflict
│   │   ├── notFound
│   │   ├── setSpanAttributes
│   │   ├── logWarn
│   │   ├── incrementCounter
│   │   ├── composeReadPipeline
│   │   └── composeTransactionalPipeline
│   ├── ports
│   │   └── <f>.repository.port
│   ├── queries
│   │   └── <f>.sql.queries
│   └── external
│       └── database driver
├── constants
│   ├── STATEMENT_TIMEOUT
│   ├── POOL_BULKHEAD_SIZE
│   ├── BREAKER_CONFIG
│   └── READ_RETRY_POLICY
├── local types
│   ├── Row
│   └── QueryParams
├── dependencies
│   └── connectionPool
└── exports
    └── create<F><Db>RepositoryAdapter
```

**Function structure**

```
public
├── create<F><Db>RepositoryAdapter(pool, config) → <F>RepositoryPort
│   ├── reads outside a transaction  → composeReadPipeline(raw, config)            [kernel]
│   └── everything in a transaction  → composeTransactionalPipeline(raw, config)   [kernel]
├── get(id, tx) → Result<<Entity>, NotFound | PortError>
│   └── tryCatch(fn, mapDbError)                                       [error][kernel]
│       ├── executeQuery(FLOW_SELECT_<ENTITY>_BY_ID, [id], tx)
│       ├── (error path)
│       │   └── notFound("<entity>")                                   [error][kernel]
│       └── mapRowTo<Entity>(row)
├── find(query, tx) → Result<Page<<Entity>>, PortError>
│   └── tryCatch(fn, mapDbError)                                       [error][kernel]
│       ├── buildFindParams(query)
│       ├── executeQuery(flow, params, tx)
│       ├── mapRowsTo<Entities>(rows)
│       └── buildNextCursor(rows, pageSize)
├── exists(id, tx) → Result<bool, PortError>
├── insert(entity, tx) → Result<<Entity>, Conflict | PortError>
│   └── tryCatch(fn, mapDbError)                                       [error][kernel]
│       ├── map<Entity>ToParams(entity)
│       └── executeCommand(FLOW_INSERT_<ENTITY>, params, tx)
├── saveIfVersion(entity, expectedVersion, tx) → Result<<Entity>, Conflict | PortError>   [v2.2]
│   └── tryCatch(fn, mapDbError)                                       [error][kernel]
│       ├── map<Entity>ToParams(entity)
│       ├── executeCommand(FLOW_UPDATE_<ENTITY>_IF_VERSION, params, tx)
│       └── (error path)
│           └── conflict()                                             [error][kernel]
├── save(entity, tx) → Result<<Entity>, PortError>
└── remove(id, tx) → Result<void, PortError>

private
├── execution
│   ├── executeQuery(flow, params, tx) → Row[]
│   ├── executeCommand(flow, params, tx) → affectedRows
│   ├── connectionFor(tx) → Connection
│   └── setSpanAttributes(span, {db.operation, db.rows})               [trace][kernel]
├── mapping
│   ├── mapRowTo<Entity>(row) → <Entity>
│   ├── mapRowsTo<Entities>(rows) → <Entity>[]
│   ├── map<Entity>ToParams(entity) → params
│   ├── buildFindParams(query) → {flow, params}
│   └── buildNextCursor(rows, pageSize) → Cursor | none
└── errors
    └── mapDbError(thrown) → PortError                                 [error]
        ├── isConnectionError(thrown) → bool
        ├── isTimeout(thrown) → bool
        ├── isSerializationFailure(thrown) → bool
        ├── isUniqueViolation(thrown) → bool
        ├── retryablePortError(code, cause)                            [error][kernel]
        ├── permanentPortError(code, cause)                            [error][kernel]
        ├── logWarn(ctx, "database error", {code, retryable})          [log][kernel]
        └── incrementCounter("adapter.db.errors", {code})              [metric][kernel]
```

### 15.3 A2: In-memory adapter

Implements the same port with an in-memory store, for tests and local runs. It must pass the same storage test kit as A1, including the conflict behavior of `saveIfVersion`; otherwise tests that use it prove nothing.

**File structure**

```
infrastructure/adapters/<f>.memory.repository.adapter
├── header
│   └── In-memory implementation with the same behavior and test kit as A1.
├── imports
│   ├── kernel/errors
│   │   ├── notFound
│   │   └── conflict
│   ├── ports
│   │   └── <f>.repository.port
│   └── contracts
│       └── <f>.types
├── constants
│   └── none
├── local types
│   └── Entry = {entity, version}
├── dependencies
│   └── none (owns its store)
└── exports
    └── create<F>MemoryRepositoryAdapter
```

**Function structure**

```
public
├── create<F>MemoryRepositoryAdapter() → <F>RepositoryPort
├── get(id, tx) → Result<<Entity>, NotFound>
│   ├── readFrom(source, id)
│   ├── (error path)
│   │   └── notFound("<entity>")                                       [error][kernel]
│   └── copyOf(entity)
├── find(query, tx) → Result<Page<<Entity>>>
│   ├── filterEntities(values, query)
│   ├── sortEntities(list, sort)
│   └── paginate(list, cursor, pageSize)
├── exists(id, tx) → Result<bool>
├── insert(entity, tx) → Result<<Entity>, Conflict>
│   ├── existsIn(source, id)
│   ├── (error path)
│   │   └── conflict()                                                 [error][kernel]
│   └── writeTo(tx, entity)
├── save(entity, tx) → Result<<Entity>>
├── saveIfVersion(entity, version, tx) → Result<<Entity>, Conflict>
│   ├── currentVersion(source, id)
│   ├── (error path)
│   │   └── conflict()                                                 [error][kernel]
│   └── writeTo(tx, entity)
├── remove(id, tx) → Result<void>
├── beginTransaction() → Tx
├── commitTransaction(tx) → void
└── rollbackTransaction(tx) → void

private
├── storage
│   ├── readFrom(source, id) → Entry | none
│   ├── writeTo(tx, entity) → void
│   ├── existsIn(source, id) → bool
│   ├── currentVersion(source, id) → int
│   └── copyOf(entity) → <Entity>
└── querying
    ├── filterEntities(values, query) → <Entity>[]
    ├── sortEntities(list, sort) → <Entity>[]
    └── paginate(list, cursor, pageSize) → Page
```

### 15.4 A3: Cache adapter

The cache fails open: if it is unavailable, the read is treated as a miss and goes to the source. It has a short timeout and a circuit breaker, and no retry, because a slow cache must never make a read slower than going directly to the database.

**File structure**

```
infrastructure/adapters/<f>.<cache>.cache.adapter
├── header
│   └── Cache access that fails open, with TTL jitter and tenant-scoped keys.
├── imports
│   ├── kernel
│   │   ├── tryCatch
│   │   ├── withTracing
│   │   ├── withCircuitBreaker
│   │   ├── withTimeout
│   │   ├── jitteredTtl
│   │   ├── setSpanAttributes
│   │   ├── logWarn
│   │   └── incrementCounter
│   ├── ports
│   │   └── <f>.cache.port
│   └── external
│       └── cache client
├── constants
│   ├── CACHE_TIMEOUT (short)
│   ├── BREAKER_CONFIG
│   └── KEY_FORMAT
├── local types
│   └── CacheEntry
├── dependencies
│   └── cacheClient
└── exports
    └── create<F><Cache>CacheAdapter
```

**Function structure**

```
public
├── create<F><Cache>CacheAdapter(client, config) → <F>CachePort
│   └── withTracing → withCircuitBreaker → withTimeout → raw           [kernel]
├── get(key) → Result<Value | Miss, PortError>
│   ├── buildCacheKey(key, tenant, schemaVersion)
│   ├── tryCatch(executeGet(cacheKey), onCacheFailure)                 [error][kernel]
│   ├── deserializeValue(bytes)
│   ├── setSpanAttributes(span, {cache.hit})                           [trace][kernel]
│   └── incrementCounter("cache.lookups", {hit})                       [metric][kernel]
├── set(key, value, ttl) → Result<void, PortError>
│   ├── serializeValue(value)
│   ├── jitteredTtl(ttl)                                               [kernel]
│   └── tryCatch(executeSet(cacheKey, bytes, ttl), onCacheFailure)     [error][kernel]
└── delete(key) → Result<void, PortError>
    └── tryCatch(executeDelete(cacheKey), onCacheFailure)              [error][kernel]

private
├── keys
│   └── buildCacheKey(key, tenant, schemaVersion) → string
├── encoding
│   ├── serializeValue(value) → bytes
│   └── deserializeValue(bytes) → Value
├── execution
│   ├── executeGet(cacheKey) → bytes | none
│   ├── executeSet(cacheKey, bytes, ttl) → void
│   └── executeDelete(cacheKey) → void
└── failure
    └── onCacheFailure(thrown) → Miss
        ├── logWarn(ctx, "cache unavailable", fields)                  [log][kernel]
        └── incrementCounter("cache.failures", attrs)                  [metric][kernel]
```

### 15.5 A4: External system adapter

The adapter with the full resilience pipeline. It propagates the trace, idempotency key, deadline, and correlation id to the dependency, translates the dependency's schema into domain types, and classifies every failure as retryable or permanent.

**File structure**

```
infrastructure/adapters/<f>.<dependency>.adapter
├── header
│   └── Call <Dependency>, propagate request context, map responses,
│       and apply the full resilience pipeline.
├── imports
│   ├── kernel
│   │   ├── composeReadPipeline
│   │   ├── composeWritePipeline
│   │   ├── withClientRateLimit
│   │   ├── withFallback
│   │   ├── injectTraceContext
│   │   ├── effectiveTimeout
│   │   ├── tryCatch
│   │   ├── retryablePortError
│   │   ├── permanentPortError
│   │   ├── setSpanAttributes
│   │   ├── logWarn
│   │   └── incrementCounter
│   ├── ports
│   │   └── <f>.<dependency>.port
│   └── external
│       └── HTTP or RPC client
├── constants
│   ├── TIMEOUT
│   ├── RETRY_POLICY
│   ├── RETRY_BUDGET
│   ├── BREAKER_CONFIG
│   ├── BULKHEAD_SIZE
│   ├── CLIENT_RATE_LIMIT
│   └── PEER_SERVICE
├── local types
│   ├── ExternalRequest
│   └── ExternalResponse
├── dependencies
│   ├── client
│   ├── credentials
│   └── fallbackSource (optional)
└── exports
    └── create<F><Dependency>Adapter
```

**Function structure**

```
public
├── create<F><Dependency>Adapter(client, config) → <F><Dependency>Port
│   ├── withClientRateLimit(raw, CLIENT_RATE_LIMIT)                    [kernel]
│   ├── read actions  → composeReadPipeline(limited, config)           [kernel]
│   │                   plus withFallback(port, fallbackFn, when)      [kernel]
│   └── write actions → composeWritePipeline(limited, config)          [kernel]
│                       (retries only when an idempotency key is present)
└── <action>(input, ctx) → Result<<Action>Output, PortError>
    ├── build<Action>Request(input)
    ├── attachOutboundHeaders(request, ctx)
    ├── tryCatch(sendRequest(request, effectiveTimeout(TIMEOUT, ctx)), mapTransportError)   [error][kernel]
    ├── setSpanAttributes(span, {http.status, peer.service})           [trace][kernel]
    └── map<Action>Response(response)

private
├── request
│   ├── build<Action>Request(input) → ExternalRequest
│   └── attachOutboundHeaders(request, ctx) → ExternalRequest
│       ├── injectTraceContext(headers, span)                          [trace][kernel]
│       ├── setIdempotencyHeader(headers, ctx.idempotencyKey)
│       ├── setDeadlineHeader(headers, ctx.deadline)
│       ├── setCorrelationHeader(headers, ctx.correlationId)
│       └── setServiceAuth(headers, credentials)
├── transport
│   └── sendRequest(request, timeout) → ExternalResponse
├── response
│   └── map<Action>Response(response) → Result<<Action>Output, PortError>
│       ├── isSuccess(response) → bool
│       ├── toDomain<Action>Output(body) → <Action>Output
│       └── (error path)
│           ├── isClientError(response)     → permanent (400, 401, 403, 404, 422)
│           ├── isConflict(response)        → retryable (409)
│           ├── isRateLimited(response)     → retryable (429)
│           ├── extractRetryAfter(response) → Duration
│           ├── isServerError(response)     → retryable (5xx)
│           ├── retryablePortError(code, cause, retryAfter)            [error][kernel]
│           └── permanentPortError(code, cause)                        [error][kernel]
├── errors
│   └── mapTransportError(thrown) → PortError                          [error]
│       ├── logWarn(ctx, "<dependency> call failed", fields)           [log][kernel]
│       └── incrementCounter("adapter.<dependency>.errors", {code})    [metric][kernel]
└── fallback
    └── fallback<Action>(err, input) → Result                          (only if defined)
```

### 15.6 A5: Storage and search adapters

**File structure: storage adapter**

```
infrastructure/adapters/<f>.<store>.storage.adapter
├── header
│   └── Signed URLs and object metadata with tenant-scoped keys;
│       deletes are idempotent.
├── imports
│   ├── kernel
│   │   ├── composeReadPipeline
│   │   ├── tryCatch
│   │   ├── retryablePortError
│   │   └── permanentPortError
│   ├── ports
│   │   └── <f>.storage.port
│   └── external
│       └── storage client
├── constants
│   ├── URL_TTL_MAX
│   ├── KEY_PREFIX_FORMAT
│   ├── TIMEOUT
│   ├── BREAKER_CONFIG
│   └── RETRY_POLICY
├── local types
│   └── ObjectMeta
├── dependencies
│   └── storageClient
└── exports
    └── create<F><Store>StorageAdapter
```

**Function structure: storage adapter**

```
public
├── create<F><Store>StorageAdapter(client, config) → <F>StoragePort
├── issueUploadUrl(key, limits, ttl) → Result<SignedUrl, PortError>
│   ├── buildObjectKey(tenant, "<f>", key)
│   └── tryCatch(signUploadUrl(objectKey, limits, ttl), mapStorageError)   [error][kernel]
├── issueDownloadUrl(key, ttl) → Result<SignedUrl, PortError>
│   └── tryCatch(signDownloadUrl(objectKey, ttl), mapStorageError)     [error][kernel]
├── head(key) → Result<ObjectInfo, NotFound | PortError>
│   ├── tryCatch(executeHead(objectKey), mapStorageError)              [error][kernel]
│   └── mapObjectInfo(meta)
└── delete(key) → Result<void, PortError>
    └── tryCatch(executeDelete(objectKey), mapStorageError)            (missing object is ok)

private
├── buildObjectKey(tenant, feature, key) → string
├── signUploadUrl(objectKey, limits, ttl) → SignedUrl
├── signDownloadUrl(objectKey, ttl) → SignedUrl
├── executeHead(objectKey) → ObjectMeta
├── executeDelete(objectKey) → void
├── mapObjectInfo(meta) → ObjectInfo
└── mapStorageError(thrown) → PortError                                [error]
```

**File structure: search adapter**

```
infrastructure/adapters/<f>.<engine>.search.adapter
├── header
│   └── Eventually consistent index with version-guarded writes;
│       the tenant filter is always applied here.
├── imports
│   ├── kernel
│   │   ├── composeReadPipeline
│   │   ├── composeWritePipeline
│   │   ├── tryCatch
│   │   ├── retryablePortError
│   │   └── permanentPortError
│   ├── ports
│   │   └── <f>.search.port
│   └── external
│       └── search client
├── constants
│   ├── INDEX_ALIAS
│   ├── TIMEOUT
│   ├── BREAKER_CONFIG
│   └── RETRY_POLICY
├── local types
│   ├── IndexDoc
│   └── RawHits
├── dependencies
│   └── searchClient
└── exports
    └── create<F><Engine>SearchAdapter
```

**Function structure: search adapter**

```
public
├── create<F><Engine>SearchAdapter(client, config) → <F>SearchPort
├── upsertIfNewer(document, version) → Result<void, PortError>
│   ├── toSearchDocument(document, version)
│   └── tryCatch(executeConditionalUpsert(doc, version), mapSearchError)   [error][kernel]
├── remove(id) → Result<void, PortError>
│   └── tryCatch(executeDelete(id), mapSearchError)                    (missing document is ok)
└── query(q, tenant) → Result<SearchHit[], PortError>
    ├── addTenantFilter(q, tenant)
    ├── tryCatch(executeSearch(query), mapSearchError)                 [error][kernel]
    └── mapHits(rawHits)

private
├── toSearchDocument(document, version) → IndexDoc
├── executeConditionalUpsert(doc, version) → void
├── addTenantFilter(q, tenant) → SearchQuery
├── executeSearch(query) → RawHits
├── executeDelete(id) → void
├── mapHits(rawHits) → SearchHit[]
└── mapSearchError(thrown) → PortError                                 [error]
```

### 15.7 A6: Cross-feature adapter

Calls another feature through its public index, which leads to that feature's internal handler (H5). It translates inputs and outputs in both directions, so neither feature's types leak into the other. Because the call stays in the same process, there is no network to fail: no retry and no circuit breaker, only the deadline carried in the context.

**File structure**

```
infrastructure/adapters/<f>.<otherF>.internal.adapter
├── header
│   └── Call <otherF> through its index; translate inputs and outputs
│       in both directions.
├── imports
│   ├── other feature
│   │   └── <otherF>/index (public facade only)
│   ├── kernel/errors
│   │   ├── retryablePortError
│   │   └── permanentPortError
│   └── ports
│       └── <f>.<otherF>.port
├── constants
│   └── none
├── local types
│   └── none
├── dependencies
│   └── otherFeatureFacade
└── exports
    └── create<F><OtherF>InternalAdapter
```

**Function structure**

```
public
├── create<F><OtherF>InternalAdapter(otherFeatureFacade) → <F><OtherF>Port
└── <operation>(input, ctx) → Result<<Operation>Output, PortError>
    ├── to<OtherF><Operation>Input(input)
    ├── <otherF>.index.<operation>(otherInput, ctx)                    [cross]
    ├── from<OtherF><Operation>Output(output)
    └── (error path)
        └── mapOtherFeatureError(domainError)                          [error]

private
├── translation
│   ├── to<OtherF><Operation>Input(input) → <OtherF><Operation>Input
│   └── from<OtherF><Operation>Output(output) → <Operation>Output
└── errors
    └── mapOtherFeatureError(domainError) → PortError
        ├── notFound              → permanentPortError("not_found")    [error][kernel]
        ├── businessRule          → permanentPortError(code)           [error][kernel]
        ├── conflict              → retryablePortError("conflict")     [error][kernel]
        └── dependencyUnavailable, deadlineExceeded
                                  → retryablePortError(code)           [error][kernel]
```

Replacing A6 with `<f>.<otherF>.http.adapter`, which implements the same P6 port using the A4 structure and pipeline, is how the two features are split into separate deployments. The service does not change.

---

## 16. Cross-feature and cross-domain usage

Four kinds of call cross a boundary, and each has exactly one permitted path.

- **Within a feature:** direct calls, downward only, from handler to schema to service to rules, machine, and workflow, to ports, adapters, and queries.
- **Feature to kernel:** every layer imports the kernel directly; it is shared plumbing.
- **Feature to feature, when an answer is needed now:** the service calls its P6 port, the A6 adapter calls the other feature's index, and the other feature's internal handler (H5) calls its service. A service never imports another feature.
- **Domain to domain, when something happened:** the service enqueues an event in its outbox, the relay publishes it, and the other domain's event handler (H3) calls its reaction (S3). This path is always asynchronous.

```mermaid
flowchart LR
    subgraph FA["Feature A"]
        AS["A.service"] --> AP["A.otherF.port (P6)"]
        AP --> AA["A.otherF.internal.adapter (A6)"]
        AS --> AO["outbox"]
    end
    subgraph FB["Feature B"]
        BI["B.index"] --> BH["B.internal.handler (H5)"]
        BH --> BS["B.service"]
    end
    subgraph DC["Other domain"]
        CH["C.event.handler (H3)"] --> CS["C.service (S3)"]
    end
    AA --> BI
    AO --> RL["outbox relay"]
    RL --> LG["durable log"]
    LG --> CH
```

The trace continues across every path.

- **Within a request:** the middleware root span is the parent of the handler, service, rules, and adapter spans.
- **In-process between features:** `deriveChildContext` keeps the same trace id, deadline, and principal.
- **Asynchronously through the outbox:** the trace context is stored with the outbox row, carried in the envelope, and extracted by the receiving event handler.

---

## 17. Key rules and corrections

The rules that hold the structure together:

1. **A service never imports another feature.** It depends on a P6 port, which makes the dependency visible, testable, and replaceable.
2. **Handlers contain no business logic.** That is what lets five entry points behave identically.
3. **Rules, the state machine, and computation functions are pure.** They read time from the context and perform no input or output.
4. **Every write runs in a unit of work** with optimistic concurrency, an idempotency record, and outbox entries for its events and effects.
5. **Adapters never compose resilience decorators by hand.** They use one of the three kernel pipelines.
6. **One span per layer, one completion log per request, bounded metric labels.**
7. **Expected outcomes are results, not exceptions.** Exceptions are caught at layer boundaries and recorded once.
8. **Business rule rejections are outcomes.** They never open circuit breakers, never trigger retries, and are never dead-lettered.
9. **Every schema change is backward compatible at every step.** Breaking changes follow expand and contract (D4) and migration-safe release ordering (R7).
10. **Every release is gradual and reversible.** Canary analysis (R4), feature flags (R5), and automated rollback (R8) apply to every production change.
11. **Every file is described in two parts.** File structure for what it contains, function structure for what it does.

Two corrections compared with earlier versions of this structure:

- **Database writes are no longer retried by the adapter.** A retried statement inside a transaction may run on a connection whose transaction is already gone, breaking atomicity. A transient failure now aborts the transaction, and the service retries the entire unit of work with `retryTransaction`.
- **The cache adapter has no retry and fails open.** A slow or unavailable cache must never make a read slower than going directly to the database.

---

## 18. Open items

These items must be decided before this guide fully matches the Feature Structure Contract.

- **v2.2 amendments:** the outbox, idempotency store, versioned repository, extended request context, and the error-recording refinement to Rule 9. Every line marked `[v2.2]` depends on them.
- **Invariant C extension:** add `api/cli/v1/handlers/{f}.cli.handler` and `api/internal/v1/handlers/{f}.internal.handler` to the permitted multi-ingress layout.
- **Index change:** the feature `index` should export the internal handler (H5) rather than the raw service, so that calls from other features cannot bypass validation and authorization.
- **Resilience placement as a contract rule:** adopting [Section 6](#6-where-each-pattern-belongs) as a contract rule, so pattern placement is enforced rather than left to each adapter author.
- **Database and deployment standards:** decide which of D1 to D9 and R1 to R9 become mandatory platform standards, and which remain per-team choices.
- **Library check (contract Rule 0):** before implementing the outbox relay, circuit breaker, rate limiter, or retry budget, confirm whether the stack already provides a production-grade implementation of each.