## Part III-A: Error Model and Mapping

[API-002.01] At scale, clients and agents treat errors as part of the API: they branch on them, retry on them and alert on them. Every error must therefore be predictable: the same cause always produces the same status, type and code, from every replica and every version, and the response says exactly what the caller may do next.

### III-A.1 Predictability rules (AP-34 to AP-39, MUST)

| ID | Rule |
| --- | --- |
| AP-34 | **One cause, one answer.** A given cause maps to exactly one problem type, one status and one code, declared in `contracts/problems/problem-types.yaml`. Two routes that hit the same cause return the same type |
| AP-35 | **One problem per response, chosen by precedence.** When several problems exist, the response carries the one earliest in the precedence order of III-A.3. RFC 9457 recommends representing the most relevant or urgent problem when types differ ([RFC 9457](https://www.rfc-editor.org/rfc/rfc9457)) **\[checked\]** |
| AP-36 | **All field errors at once.** Within one validation problem, `errors` lists every field problem found, sorted by `pointer`, so a client fixes everything in one round and two identical requests return identical bodies |
| AP-37 | **Load never changes the answer.** Except 429 and 503, a status never depends on load, timing or which replica answered. A request that is valid at low load is valid at high load |
| AP-38 | **The response says what to do next.** `retryable`, `Retry-After`, and the problem type's documented client action (III-A.4) together tell a person or an agent whether to fix the input, re-read, wait, or stop |
| AP-39 | **Types are part of the contract.** Adding a problem type is a MINOR change; changing the status, code or meaning of an existing type is breaking (Part VI.2). Codes are stable identifiers and are never reused |

### III-A.2 How an error travels from its origin to the response

[API-002.02] The layers and their conversions are the Structure Contract's (VIII error table); this tree adds what each layer must hand to the next.

```text
ORIGIN
├── middleware (limits, rate, authentication, tenant, authorization, idempotency)
│     └── produces a problem type directly ─────────────────────────────────────────┐
├── schema.fromApi (strict parse, Data DC-100)                                      │
│     └── ValidationError { pointer, detail, rule }[] ──► VALIDATION_FAILED ───────┤
├── service (rules, machine guards, preconditions)                                  │
│     └── domain error declared in contracts/<feature>.types ─────────────────────┤
├── repository adapter (database)                                                   │
│     └── SQLSTATE + constraint name ──► PortError kind (Data DC-105) ──► service ──┤
├── vendor or service adapter                                                       │
│     └── status, timeout, body ──► PortError kind (Integration vendor mapping) ───┤
└── anything uncaught, panics                                                       │
      └── recover middleware ──► INTERNAL_ERROR, full detail to logs and span only ─┤
                                                                                    ▼
MAPPING   domain error or PortError ──► problem type (problem-types.yaml)
          problem type ──► status, code, retryable, client action, log level, error.type
                                                                                    ▼
RESPONSE  application/problem+json  { type, title, status, detail, instance,
                                      code, retryable, traceId, requestId, errors[] }
          + Retry-After when the type says so; + X-Trace-Id always
          + span: exception recorded once at origin (Observability IV.1)
          + log: WARN or ERROR by the type's level (Observability IV.6)
```

Rules of the tree:

- [API-002.03] Handlers never build an error body; they return the typed error and the mapping produces the body (Structure VIII).
- [API-002.04] Business code never inspects database or vendor error text; it receives a `PortError` kind or a domain error (Data DC-105, Structure VIII).
- A cause with no declared problem type is a defect: it is returned as `INTERNAL_ERROR`, alerts, and fails the contract test that seeds it (AP-34).

### III-A.3 Precedence: which error wins (AP-35, MUST)

The order follows the middleware chain (Structure VI.1), then the handler, then the service. The first failing check answers; later checks do not run.

Steps 12 to 16 are DM-40 steps 1 to 5 of the Core Domain Contract; the two orders change together.

```text
 1  deadline already expired on arrival ................................ 504 DEADLINE_EXCEEDED
 2  body, header or decompression limit ................................. 413 PAYLOAD_TOO_LARGE · 431 HEADERS_TOO_LARGE
 3  client rate limit (before identity) ................................. 429 RATE_LIMITED
 4  credential missing, invalid or expired .............................. 401 UNAUTHENTICATED
 5  tenant cannot be resolved, or a tenant header differs ............... 403 TENANT_MISMATCH
 6  principal or tenant rate limit ...................................... 429 RATE_LIMITED
 7  route not allowed for this principal ................................ 403 FORBIDDEN
 8  idempotency: key missing · reused with another body · still running
        ............................................................... 400 IDEMPOTENCY_KEY_MISSING · 422 IDEMPOTENCY_KEY_REUSED · 409 IDEMPOTENCY_IN_PROGRESS
        (a completed key replays its stored response here and nothing below runs)
 9  method or media type not supported .................................. 405 METHOD_NOT_ALLOWED · 415 UNSUPPORTED_MEDIA_TYPE · 406 NOT_ACCEPTABLE
10  request shape (unknown field, type, missing, array sizes) ........... 400 VALIDATION_FAILED
11  If-Match required but missing ....................................... 428 PRECONDITION_REQUIRED
12  resource does not exist in this tenant .............................. 404 NOT_FOUND
13  resource-level authorization (owner, scope) ......................... 404 NOT_FOUND when existence must not be revealed, else 403 FORBIDDEN
14  If-Match does not match the current ETag ............................ 412 PRECONDITION_FAILED
15  state conflict, duplicate natural key ............................... 409 STATE_CONFLICT · 409 DUPLICATE_RESOURCE
16  business rule, plan limit ........................................... 422 RULE_VIOLATED · 422 PLAN_LIMIT_REACHED
17  dependency unavailable, load shed, deadline after an effect ......... 503 DEPENDENCY_UNAVAILABLE · 503 OVERLOADED · 202 (Part IV)
18  anything else ....................................................... 500 INTERNAL_ERROR
```

Why this order: identity is settled before anything about a resource is revealed (an unauthenticated caller cannot learn whether a resource exists); cheap checks run before expensive ones; and the idempotency layer answers repeats before any work is attempted.

[API-002.05] Resource-level authorization (13) runs before the version check (14), so a caller without rights to a resource never learns, from a 412, that it exists.

### III-A.4 Problem catalogue (AP-34, MUST)

These are the platform-wide problem types every feature uses; features add their own business types beside them in `problem-types.yaml`. `type` URIs are `<api.problem_base_uri>/<code-in-kebab-case>`.

| Code | Status | `error.type` (traces) | Retryable | Client action | Log level |
| --- | --- | --- | --- | --- | --- |
| VALIDATION\_FAILED | 400 | validation | No | Fix every listed field and resend | WARN |
| IDEMPOTENCY\_KEY\_MISSING | 400 | validation | No | Add `Idempotency-Key` and resend | WARN |
| CURSOR\_INVALID | 400 | validation | No | Restart the listing without a cursor | WARN |
| API\_VERSION\_MISMATCH | 400 | validation | No | Remove `X-Api-Version` or match the path | WARN |
| UNAUTHENTICATED | 401 | denied | No | Obtain a valid credential | WARN |
| FORBIDDEN | 403 | denied | No | Stop; request access | WARN |
| TENANT\_MISMATCH | 403 | denied | No | Stop; the request names another tenant | WARN, and a security counter |
| NOT\_FOUND | 404 | not\_found | No | Check the identifier | WARN |
| METHOD\_NOT\_ALLOWED | 405 | validation | No | Use a method listed in `Allow` | WARN |
| NOT\_ACCEPTABLE | 406 | validation | No | Accept `application/json` | WARN |
| IDEMPOTENCY\_IN\_PROGRESS | 409 | conflict | Yes, after `Retry-After`, same key | Wait, then resend unchanged | WARN |
| STATE\_CONFLICT | 409 | conflict | No | Re-read the resource; the transition is not allowed from its state | WARN [API-002.06] |
| DUPLICATE\_RESOURCE | 409 | conflict | No | Use the existing resource (its `public_id` is in `existing`) | WARN |
| GONE | 410 | not\_found | No | Move to the replacement version or resource | WARN |
| PRECONDITION\_FAILED | 412 | conflict | No | Re-read, re-apply the change, resend with the new `ETag` | WARN |
| PAYLOAD\_TOO\_LARGE | 413 | validation | No | Reduce the body or use the batch or upload route | WARN |
| UNSUPPORTED\_MEDIA\_TYPE | 415 | validation | No | Use the declared content type | WARN |
| IDEMPOTENCY\_KEY\_REUSED | 422 | validation | No | Use a new key for a different request | WARN |
| RULE\_VIOLATED | 422 | rejected | No | Change the input; `errors[].rule` names the rule | WARN |
| PLAN\_LIMIT\_REACHED | 422 | rejected | No | Raise the limit or free capacity | WARN |
| PRECONDITION\_REQUIRED | 428 | validation | No | Read the resource and send `If-Match` | WARN |
| RATE\_LIMITED | 429 | throttled | Yes, after `Retry-After` | Slow down; respect `Retry-After` | WARN |
| HEADERS\_TOO\_LARGE | 431 | validation | No | Reduce header size | WARN |
| INTERNAL\_ERROR | 500 | internal | No | Report the `traceId` | ERROR |
| DEPENDENCY\_UNAVAILABLE | 503 | unavailable | Yes, after `Retry-After`, same key | Wait, then resend unchanged | ERROR |
| OVERLOADED | 503 | unavailable | Yes, after `Retry-After`, same key | Back off and resend unchanged | WARN |
| DEADLINE\_EXCEEDED | 504 | unavailable | Yes, same key | Resend unchanged; nothing was done | ERROR |

`existing` on DUPLICATE\_RESOURCE is an extension member carrying only the `public_id` the caller is allowed to see; if the caller may not see the existing resource, the type is RULE\_VIOLATED with no identifier.

### III-A.5 Storage errors (AP-37a, MUST)

Mapping is by constraint name first (Data DC-105); the SQLSTATE class decides only what has no named constraint. Codes are from the PostgreSQL error code appendix ([PostgreSQL docs](https://www.postgresql.org/docs/current/errcodes-appendix.html)) **\[checked\]**.

```text
SQLSTATE from the repository adapter
│
├── class 23  integrity constraint violation
│   ├── 23505 unique_violation
│   │   ├── constraint = natural key ──────────────────────────► conflict ──► 409 DUPLICATE_RESOURCE
│   │   └── constraint = (tenant_id, id) or public_id ─────────► internal ──► 500 (identifier generation bug)
│   ├── 23503 foreign_key_violation
│   │   ├── referenced row is a declared reference the client chose ► rejected ─► 422 RULE_VIOLATED
│   │   └── otherwise ─────────────────────────────────────────► internal ──► 500
│   ├── 23514 check_violation, 23P01 exclusion_violation ───────► rejected ──► 422 RULE_VIOLATED (rule = constraint's rule ID)
│   └── 23502 not_null_violation ──────────────────────────────► internal ──► 500 (the schema should have caught it)
│
├── class 40  transaction rollback
│   ├── 40001 serialization_failure, 40P01 deadlock_detected
│   │       ──► retried inside the unit of work within api.tx.retry_budget
│   │       ──► still failing ──► unavailable ──► 503 OVERLOADED, retryable
│   └── 40003 statement_completion_unknown ────────────────────► outcome unknown ──► Part IV (never assume failure)
│
├── class 08  connection exception
│   ├── failure before the commit was sent ────────────────────► unavailable ──► 503, retryable
│   └── failure after the commit was sent (08007 transaction_resolution_unknown)
│           ──► outcome unknown ──► re-read by idempotency key before answering ──► Part IV
│
├── 25006 read_only_sql_transaction (writing to a replica, or during failover)
│       ──► unavailable ──► 503, retryable (and an alert: routing bug if it persists)
├── 57014 query_canceled (statement timeout or request deadline) ──► 504 if no effect started, else Part IV
├── 53300 too_many_connections, class 53 insufficient resources ──► unavailable ──► 503 OVERLOADED
├── 42501 insufficient_privilege, including a row-level security refusal
│       ──► internal ──► 500 to the caller, SECURITY alert (a tenant context or grant is wrong; Data DC-72)
└── any other ─────────────────────────────────────────────────► internal ──► 500
```

### III-A.6 Dependency errors (AP-37b, MUST)

The adapter maps vendor and service responses to `PortError` kinds as Harmonization H-31 defines (network errors and 5xx are `unavailable`; a timeout after send is `unknown`; 429 is `throttled`; 4xx validation is `invalid`; a business decline is `rejected`; authentication errors are `credential`).

```text
PortError from an adapter (after the adapter's own retries)
│
├── unavailable, before any effect ────────────────────────► 503 DEPENDENCY_UNAVAILABLE, retryable
├── unknown (an effect may have happened) ─────────────────► outcome unknown ──► 202 + operation (Part IV)
├── throttled ──► honour the vendor's Retry-After inside the deadline; if it does not fit
│                 ──► 503 DEPENDENCY_UNAVAILABLE with Retry-After (our client is not the one being limited)
├── rejected (business decline) ───────────────────────────► 422 RULE_VIOLATED
├── invalid
│   ├── the vendor refused a value the client supplied, mapped by the adapter ACL ──► 422 RULE_VIOLATED
│   └── the vendor refused something we built ───────────────────────────────────► 500 INTERNAL_ERROR
├── not_found ──► 404 only when the client's identifier was passed through; else 500
├── conflict ──► 409 STATE_CONFLICT when caused by the client's request; else 500
└── credential ──► 503 DEPENDENCY_UNAVAILABLE to the caller; page the owner (our credential, not theirs)
```

[API-002.07] A dependency's status code is never passed through to our caller. Every answer comes from our catalogue, because the caller has no contract with our vendors.

### III-A.7 Errors at large scale (AP-37c, MUST)

```text
COUNTING
├── availability SLOs count 5xx only; 4xx are the caller's errors and are tracked per code, not counted as failures
├── 429 and 503 OVERLOADED are counted separately as capacity signals (Measurement M-58 to M-76)
└── a spike in 401, 403 or TENANT_MISMATCH is a security signal, routed to security monitoring

RETRY STORMS
├── every retryable error carries Retry-After from the limiter or load shedder, never a literal (AP-12)
├── the contract documents client backoff with jitter and a maximum attempt count per type
└── server-side retries live only in adapters, within the retry budget (Integration I-14, Measurement M-51)

STABILITY
├── error bodies are bounded in size; errors[] is capped at api.errors.max_items, with a truncated flag
├── error responses carry Cache-Control: no-store
├── a new problem code appearing in production raises an alert (it means an undeclared path)
└── metrics are labelled by code and route template, never by identifiers (Observability IX.2)
```

## Part IV: Idempotency, Concurrency and Unknown Outcomes

[API-002.08] A retried request must never cause a second effect, two concurrent writers must never overwrite each other, and a request whose effect may or may not have happened must never be run again blindly. All three are enforced in storage, not by timing.

### IV.1 The idempotency record (AP-40, MUST)

[API-002.09] The idempotency middleware (Structure VI.1 step 10) owns one table in the `platform` schema (Structure VII.1). Features never read or write it.

```text
platform.idempotency_record
├── principal_id, route_template, idempotency_key      UNIQUE together (Structure VI.1 step 10)
├── fingerprint          hash of method, route, If-Match, canonical body         (Internet-Draft: fingerprint)
├── state                in_progress | completed | pending_confirmation
├── fence                incremented on each takeover of an in_progress record
├── response_status, response_headers (allow-listed), response_body     for replay
├── operation_public_id  set when an effect was started and its outcome is unknown
├── created_at, lease_until, expires_at
└── retention            expires_at = created_at + api.idempotency.retention
```

[API-002.10] `api.idempotency.retention` is at least the longest time a client may retry, declared with its source; a record is never deleted while its state is `pending_confirmation`.

### IV.2 The request path (AP-41, MUST)

The diagram below shows the order. The ASCII form beneath it is the same flow, for agents.

&#91;embedded content: idempotency path · 4 steps, every ending decided in storage\]

```text
POST or PATCH with Idempotency-Key
│
├── key missing on a route that requires it ─────────────────────► 400
├── INSERT record (state in_progress, lease_until = now + api.idempotency.lease)
│   └── unique violation: read the existing record
│        ├── fingerprint differs ────────────────────────────────► 422
│        ├── in_progress and lease not expired ──────────────────► 409 + Retry-After
│        ├── in_progress and lease expired ──► take over: fence + 1, continue below
│        ├── completed ──────────────────────────────────────────► replay stored status and body
│        └── pending_confirmation ───────────────────────────────► 202 + current operation state
│
├── run the service within the request deadline
│   ├── success ──► store response, state completed ─────────────► 200 / 201
│   ├── deterministic client error (400, 404, 409 state, 412, 422)
│   │       ──► store response, state completed ─────────────────► same status, replayed on retry
│   ├── deadline or failure BEFORE any effect started
│   │       ──► delete the record ───────────────────────────────► 504 / 503, retryable with same key
│   └── deadline or failure AFTER an effect started (outcome unknown, Integration I-43)
│           ──► state pending_confirmation, link the operation ───► 202 + operation resource
│
└── a stale fence (another worker took over) cannot store its response
```

- [API-002.11] "Effect started" means the service has committed its own transaction or called an effectful adapter. The service reports this to the middleware through the kernel operation context; the middleware never guesses.
- Re-running after a lease takeover is safe because creation is keyed by the idempotency key and identifiers are generated once and stored before effects (Data DC-27), and every effectful vendor call reuses its stored key (Integration I-43).
- Status codes follow the Structure Contract (409 and 422) and the IETF Idempotency-Key Internet-Draft, which names 400 for a missing key, 422 for a reused key with a different payload, and 409 for a retry while the original is still processing ([draft-ietf-httpapi-idempotency-key-header](https://datatracker.ietf.org/doc/draft-ietf-httpapi-idempotency-key-header/)) **\[checked; still a draft\]**.

### IV.3 Optimistic concurrency (AP-42, MUST)

```text
PUT or PATCH or DELETE   If-Match: "<version>"
│
├── If-Match missing ─────────────────────────────────────────────► 428
└── UPDATE <feature>.<table>
      SET ..., version = version + 1
      WHERE tenant_id = :tenant_from_principal
        AND public_id = :public_id
        AND version   = :version_from_if_match
    ├── 1 row ──► return the persisted entity with its new ETag ──► 200
    └── 0 rows ──► read by tenant and public_id
                   ├── not found ─────────────────────────────────► 404
                   └── found, different version ──────────────────► 412
```

- The `ETag` is a strong tag derived from `version` (Data DC-62, DC-63 maintain `version`).
- Status 412 is used when the client's `If-Match` precondition fails; 409 is kept for state conflicts such as an invalid transition (Part III.3).

### IV.4 Effects and events (AP-43, MUST)

- [API-002.12] The entity change and its event are written in one transaction, the event to `<feature>.outbox` (Structure VII.3). Handlers and services never call a broker.
- [API-002.13] Long or effectful work that cannot finish within the route deadline returns 202 with an operation resource and runs as a workflow under a lifecycle (Structure VI.5), never by extending HTTP timeouts.
- [API-002.14] An operation in `pending_confirmation` is resolved by lookup or reconciliation (Integration I-43); its resource reports `pending_confirmation` until then, and the client polls it or is notified, never retries with a new key.

