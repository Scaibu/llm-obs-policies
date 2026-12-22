# API Contract v2.0

Dec 4, 2026 · @Chief

## Header and Scope

This contract defines how every HTTP API in a package is shaped, validated, versioned, made safe to retry and verified. It replaces the "API Writing Rules & Delivery Ingress Standards" and keeps their intent, but where those rules disagreed with the contracts already in force, the existing contracts win and the disagreement is listed in Part 0.

```yaml
---
agent_role: "API Contract Enforcer"
trigger: "ON_API_CREATION | ON_API_CHANGE | ON_CONTRACT_CHANGE | ON_PR"
scope: "HTTP routes, handlers, request and response schemas, headers, error bodies, idempotency, pagination, versioning, OpenAPI contracts"
mode: "Zero-compromise. MUST blocks merge and deploy; no SHOULD rules (Integration Contract 0.5)"
contract_version: "2.0.0"
governed_by: "Contract Harmonization Contract 1.0.0"
replaces: ["API Writing Rules & Delivery Ingress Standards"]
rule_prefix: "AP-"
parameter_prefix: "api."
---
```

### Precedence

[API-001.01] This contract is a specialization under the Contract Harmonization Contract (H-00, H-01), which places wire status codes with this contract. It adds API detail and never overrides the contracts below. If any rule here ever reads as contradicting one of them, the rule in the list below applies and this contract is corrected.

| Contract | Governs, for APIs | Key rules this contract builds on |
| --- | --- | --- |
| Package & Feature Structure Contract 4.0 | Where routers and handlers live; middleware order; success envelope; error format; comment rule | VI.1 middleware chain, VI.4 outbound response, V.6 feature tree, VII.1 ownership, VII.3 outbox, C-01 comments |
| Integration Contract 1.1 | Versioning and deprecation; version skew; idempotency with vendors; outcome unknown; pagination; no assumed numbers | 0.5, 0.6, I-31, I-33, I-34, I-43, I-140 to I-142 |
| Data Contract 2.0 | Strict parse, single definition of valid, identifiers, money, tenant of external data, constraint error mapping | DC-13, DC-20 to DC-28, DC-30, DC-32, DC-100 to DC-106 |
| Observability Contract 4.0 | Trace headers, response trace ID, error capture and levels, redaction | VII.1, Part IV, IX.1 |
| Security Scanning and Vulnerability Discovery Contract 1.0 | Authorization matrix tests, DAST from the contract, correctness verification | VIII.2, VIII.3, Parts XVII to XXVII |
| Testing Contract 3.0 | Real-infrastructure test tiers and runners | Tiers 1 to 6, `scripts/test/` |

### Conventions

- [API-001.02] Every rule is MUST unless labelled MAY.
- Every number is a parameter `api.*` declared with its source (Integration Contract 0.6). No rule here contains a fixed time, size or count.
- External standards are cited with their status: RFC means published; **Internet-Draft** means still in progress and subject to change.

## Part 0: Conflicts Found and How They Are Resolved

Each row compares a rule from the API Writing Rules with the text of a contract already in force, checked on 4 December 2026. Twelve rules conflicted, and in every case this contract follows the existing contract. Two further conflicts need your decision: one between two existing contracts (0.2), and one between your API rules and the Testing Contract (0.3).

### 0.1 API Writing Rules against existing contracts

| # | API Writing Rules said | Existing contract says | This contract |
| --- | --- | --- | --- |
| 1 | Every response, including errors, is `{ success, statusCode, data, error, meta }` | Structure VI.4: success is the feature's envelope `{ success: true, data, meta: { traceId } }`; failure is RFC 9457 Problem Details with `traceId` as an extension member, types declared in `contracts/problems/problem-types.yaml` | Success keeps your envelope (adds `statusCode` and the `meta` fields). Errors are Problem Details carrying your `code`, `retryable` and field `errors` as extension members (Part III) |
| 2 | `x-tenant-id`, `x-user-id`, `x-client-id`, `x-audit-actor-id` are required request headers | Structure VI.1 step 7: tenant is resolved from verified claims only, never from the body or unverified headers; Data DC-103 and DC-28: tenant from verified identity | Identity, tenant, client and actor come only from the verified credential. Those headers are not required; if sent, they must equal the verified values or the request is refused (Part II) [API-001.03] |
| 3 | Header `x-idempotency-key` | Structure VI.1 step 10: `Idempotency-Key`, stored keyed by principal, route and key; 409 or 422 | `Idempotency-Key`, as in the Structure Contract and the IETF Internet-Draft (Part IV) |
| 4 | Dedup by `UNIQUE (tenant_id, idempotency_key)` in the feature's migrations; a unique violation becomes a `ConflictError` | Structure VII.1: idempotency records are infra state in the `platform` schema; VI.1 step 10: a repeat replays the stored response, a different body is rejected | Idempotency records stay in `platform`. A repeat with the same body replays; a different body is 422; a repeat while the first is still running is 409 (Part IV) |
| 5 | Distributed lock on the key with a 30-second TTL; on failure 409 with `Retry-After: 1` | Integration 0.6: no number without a declared source; a lock that expires mid-request lets a duplicate run | No separate lock. The idempotency record is inserted first in state `in_progress` under a unique constraint; a concurrent duplicate gets 409 with `Retry-After` from `api.idempotency.retry_after` (Part IV) |
| 6 | On a timeout, do not persist anything; return 504 so the client retries | Integration I-43: a timed-out effect has an **unknown** outcome, moves to `pending_confirmation`, and is resolved by lookup or reconciliation, never by calling again with a new key | Nothing started: 504, retry is safe. An effect started: the record keeps the operation; the response is 202 with an operation resource, and a retry with the same key returns that operation's state instead of running again (Part IV) [API-001.04] |
| 7 | Outbox table `infra_outbox` | Structure VII.3: each feature schema has its own `outbox` table | `<feature>.outbox` |
| 8 | Handlers at `src/api/rest/v1/handlers/{feature}.handler`, routers at `src/api/rest/v1/routers/` | Structure V.6 and II.2: `src/features/<feature>/api/rest/v1/<feature>.router` and `<feature>.rest.handler`; `src/api/` holds shared plumbing only, no feature routes | Feature-owned router and handler paths (Part VII) |
| 9 | One OpenAPI file `contracts/openapi/v1.yml` | Structure and Integration: `contracts/openapi/<feature>/v<n>/openapi.yaml`, one per feature with REST ingress | Per-feature files (Part VI) |
| 10 | Zero inline comments | Structure C-01: header docblock carries the design; inside bodies, tool directives and `WHY:` comments of at most two lines are allowed | C-01 applies unchanged |
| 11 | `meta.pagination` with page, pageSize, totalItems, totalPages | Integration I-34: responses that can grow are paginated with opaque cursors | Cursor pagination; totals only where declared and measured to be affordable (Part V) |
| 12 | Money as a decimal string object or integer cents; IDs as UUIDv7 or prefixed strings | Data DC-32 and Integration I-140: integer minor units plus ISO 4217 currency; DC-26 and I-142: large integers as strings; DC-20 to DC-23: entities are exposed by their public ID, internal IDs never leave the service | Money is `{ amountMinor: "<integer as string>", currency }`; resources are identified by `public_id` only (Part II) [API-001.05] |

Rules that already matched and are kept: closed request schemas (DC-100), optimistic concurrency with `ETag` and `If-Match`, outbox in the same transaction, deadlines and 504, PATCH absent-versus-null (DC-30), returning the persisted entity, `Retry-After` on 429 and 503, no stack traces or internals in responses, OpenAPI kept in step with code.

### 0.2 Unknown fields (decided)

| Contract | Text |
| --- | --- |
| Integration I-31 (version skew) | Requests and events MUST be accepted with unknown fields (ignore, never reject) [API-001.06] |
| Data DC-100 (strict parse) | Unknown fields are rejected at ingress |

Decided: requests that enter our APIs from outside (clients, partners) reject unknown fields (DC-100). I-31 governs what we consume (provider responses and events).

### 0.3 Stale `If-Match` (decided)

Decided: a failed `If-Match` returns **412** (RFC 9110). 409 is kept for state conflicts such as an invalid transition (Part III.3). The Testing Contract follows (A.2-2).

## Part I: Guardrails

Fifteen rules apply to every API. Each keeps the intent of the original guardrails and points at the contract rule it rests on.

| ID | Rule | Rests on |
| --- | --- | --- |
| AP-00 | Build only what was requested. No extra endpoints, fields, headers or behaviour without a stated requirement; an unclear requirement is asked, not guessed | Structure G-00 |
| AP-01 | Success responses use the feature envelope; error responses use Problem Details. Naked JSON objects or arrays are never returned | Structure VI.4 |
| AP-02 | Identity, tenant, client and actor come only from the verified credential. A header or body field that names them is checked against the verified value and refused on mismatch | Structure VI.1 steps 6 and 7; Data DC-28, DC-103 |
| AP-03 | Idempotency and concurrency are enforced in storage: the idempotency record with a unique constraint in `platform`, natural-key unique constraints in the feature schema, conditional updates on `version`, and the outbox in the same transaction | Structure VI.1 step 10, VII.1, VII.3; Data DC-27, DC-61 |
| AP-04 | Handlers call only the feature's service through its schema mapping. No driver, pool, query text or vendor SDK in routers or handlers | Structure V.3 roles, G-05; Integration I-40 |
| AP-05 | No floating-point money; money is integer minor units with a currency. Integers that can exceed 2^53 are strings. Resources are identified on the wire by `public_id` only | Data DC-26, DC-32, DC-20 to DC-23; Integration I-140, I-142 |
| AP-06 | Request schemas are closed: unknown fields are rejected, missing required fields are rejected, there is no coercion | Data DC-100 (see Part 0.2 for I-31) |
| AP-07 | Every write to a versioned resource is conditional on `If-Match` matching the current `ETag`, checked atomically in the same statement as the write | Data DC-61 |
| AP-08 | Comments follow the comment rule: design in the header docblock; inside bodies only tool directives and `WHY:` comments | Structure C-01 |
| AP-09 | No secret, credential, stack trace, SQL, internal host name or internal identifier appears in a response, log or span | Structure VI.4; Observability IX.1 |
| AP-10 | The OpenAPI file of the feature changes in the same pull request as the router or schema it describes, and CI fails when they differ | Structure II.2; Integration I-30, I-32 |
| AP-11 | Major versions live in the path; nothing breaks within a major version; deprecation is announced with headers and measured before removal | Integration I-33 |
| AP-12 | Every number (limits, timeouts, retry delays, page sizes, retention) is a declared `api.*` parameter with a source | Integration 0.6 |
| AP-13 | A timed-out effectful request never runs twice: its outcome is recorded as unknown and resolved by lookup or reconciliation | Integration I-43; Structure VI.5 |
| AP-14 | Every route has an authorization rule and appears in the generated authorization matrix, with a test per cell | Structure VI.1 step 9; Security VIII.3 |

## Part II: Request Contract

[API-001.07] A request carries transport context in headers and business input in a closed body. Headers that claim identity are never trusted; identity is what the authentication step verified.

### II.1 Request headers (AP-20, MUST)

| Header | Required | Source of truth | Validation | On violation |
| --- | --- | --- | --- | --- |
| `Authorization` | Yes, except routes declared public | The credential itself, verified by authentication (Structure VI.1 step 6) | Signature, expiry, audience, issuer | 401 |
| `traceparent`, `tracestate` | No | W3C Trace Context; if absent, the trace middleware starts a root span (Structure VI.1 step 2) | W3C format | Malformed value is ignored and a new trace is started |
| `X-Request-Id` | No | Client-chosen; if absent, the server generates one | Format declared in `api.request_id.format` | 400 |
| `X-Correlation-Id` | No | Client-chosen to tie several requests together; if absent, set to the request ID | Same format | 400 |
| `X-Causation-Id` | No | The request or event that caused this one | Same format | 400 |
| `Idempotency-Key` | Yes on POST and PATCH that create or change state; MAY on PUT and DELETE | Client-generated, unique per intended operation | Structured-field string; length within `api.idempotency.key_max_length` | 400 when missing on a route that requires it (Part IV) |
| `If-Match` | Yes on PUT, PATCH and DELETE of versioned resources | The `ETag` the client last saw | Strong entity tag | Missing: 428; stale: 412 (Part IV) |
| `Content-Type` | Yes on requests with a body | `application/json`, or `application/merge-patch+json` for PATCH | Exact media type | 415 |
| `X-Tenant-Id`, `X-User-Id`, `X-Client-Id`, `X-Audit-Actor-Id` | **No** | Never a source. The tenant, user, client and actor are taken from the verified principal | If present, must equal the verified value | 403 on mismatch (AP-02) [API-001.08] |
| `X-Api-Version` | **No** | The major version is in the path (Integration I-33) | If present, must equal the path version | 400 on mismatch [API-001.09] |

[API-001.10] Correlation and causation IDs are diagnostic only. They are stored and propagated (Data DC-20 role correlation; Structure VII.3 outbox headers), and never used for authorization, routing or deduplication.

### II.2 Body rules (AP-21, MUST)

| Topic | Rule | Rests on |
| --- | --- | --- |
| Shape | Closed schema: unknown fields and missing required fields are rejected with field paths; no coercion (`"5"` is not `5`, `""` is not null) | Data DC-100 [API-001.11] |
| Source | Request schemas are generated from the feature's field declarations, never written in parallel | Data DC-13, DC-104 [API-001.12] |
| Normalization | Declared normalizers only, in declared order; the canonical value is stored and returned | Data DC-101 |
| Identifiers | Resources are referenced by `public_id`; internal IDs and external IDs never appear in requests or responses | Data DC-20 to DC-23 [API-001.13] |
| Money | `{ "amountMinor": "24950", "currency": "USD" }`: minor units as a string, ISO 4217 code; the exponent comes from the currency table | Data DC-32, DC-26; Integration I-140, I-142 |
| Large integers | Any integer that can exceed 2^53 is a string | Data DC-26; Integration I-142 |
| Timestamps | RFC 3339 in UTC with `Z`, millisecond precision as declared in `api.timestamp.precision` | Integration I-141 |
| Booleans and enums | JSON booleans only; enums are declared closed sets, case-sensitive | Data DC-35 |
| Secrets | Write-only fields (passwords, tokens) are never echoed in responses, logs or spans | Observability IX.1 [API-001.14] |
| Size | Body, header and decompression limits from `api.limits.*`, enforced by the request-limits middleware | Structure VI.1 step 4 |
| PATCH | JSON Merge Patch (RFC 7396): an absent field is untouched, an explicit `null` clears it where the field is nullable | Data DC-30 |

## Part III: Response Contract

[API-001.15] A success returns the feature envelope; a failure returns RFC 9457 Problem Details with the fields your clients need as extension members. Both are produced by the feature's `schema.toApi` and the recover middleware, never assembled by hand in a handler.

### III.1 Success envelope (AP-30, MUST)

```json
{
  "success": true,
  "statusCode": 201,
  "data": { "publicId": "clu_01J...", "name": "...", "version": "7" },
  "meta": {
    "traceId": "5a4ef20c3a12da631202557893a9f739",
    "requestId": "...",
    "correlationId": "...",
    "causationId": "...",
    "timestamp": "2026-12-04T09:02:32.958Z",
    "executionTimeMs": 12,
    "apiVersion": "v1",
    "page": { "nextCursor": "...", "hasMore": true }
  }
}
```

- [API-001.16] `success`, `data` and `meta.traceId` are required (Structure VI.4). `statusCode` repeats the HTTP status for clients that lose it.
- [API-001.17] `data` is an object or a list, never `null` on success. Mutating requests return the persisted entity as stored, including its new `version` (read-your-writes).
- `meta.page` appears on list responses only (Part V).

### III.2 Error body: Problem Details (AP-31, MUST)

Content type `application/problem+json`, as Structure VI.4 requires. The five standard members are followed by extension members that carry what the original envelope's `error` object carried.

```json
{
  "type": "https://errors.example/problems/version-conflict",
  "title": "The resource changed since you read it",
  "status": 412,
  "detail": "Reload the resource and apply your change again.",
  "instance": "/v1/clusters/clu_01J.../requests/...",
  "code": "PRECONDITION_FAILED",
  "retryable": false,
  "traceId": "5a4ef20c3a12da631202557893a9f739",
  "requestId": "...",
  "errors": [
    { "pointer": "#/spec/replicas", "detail": "must be at most the plan limit", "rule": "CLU-R07" }
  ]
}
```

| Member | Rule |
| --- | --- |
| `type` | A stable URI declared in `contracts/problems/problem-types.yaml` (Structure II.2). A new type is a contract change |
| `title` | Stable per type; never contains request data [API-001.18] |
| `status` | Equals the HTTP status |
| `detail` | Safe, human-readable; never contains internals (AP-09) [API-001.19] |
| `code` | Stable machine code from the same file |
| `retryable` | `true` only when the same request, with the same `Idempotency-Key`, may be sent again |
| `traceId`, `requestId` | For support and tracing (Observability VII.1) |
| `errors` | One entry per problem found: \`pointer\` (a JSON Pointer into the request, the member name used in RFC 9457's own example), \`detail\`, and \`rule\` (the rule ID broken). The rejected value is **not** echoed, because it may be personal or secret data (AP-09) |

### III.3 Status codes (AP-32, MUST)

> [API-001.24] **Binding correction.** For 401 and 403 the trace `error.type` is `denied`, never `rejected` (API Part III-A and Observability Part IV). The `rejected` in the table below is wrong for those two rows only.

| Situation | Status | `error.type` in traces (Observability IV.6) | Retryable |
| --- | --- | --- | --- |
| Created | 201 with `Location` | — | — |
| Accepted, work continues asynchronously | 202 with an operation resource | — | — |
| Malformed request, unknown field, failed parse | 400 | validation | No |
| Missing or invalid credential | 401 | rejected | No |
| Authenticated but not allowed, or tenant mismatch | 403 | rejected | No [API-001.20] |
| Resource not found, or exists in another tenant | 404 (the two are indistinguishable, Security VIII.2) | not\_found | No |
| State conflict (invalid transition, duplicate natural key); idempotent request still running | 409 | conflict | Only the second, after `Retry-After` |
| `If-Match` does not match the current `ETag` | 412 | conflict | No; reload first |
| Body too large | 413 | validation | No |
| Unsupported media type | 415 | validation | No |
| Same `Idempotency-Key` with a different body | 422 | validation | No |
| Business rule violated | 422 | rejected | No |
| `If-Match` required but missing | 428 | validation | No [API-001.21] |
| Rate limit or quota | 429 with `Retry-After` | throttled | Yes, after `Retry-After` |
| Unexpected failure | 500 | internal | No, unless the problem type says otherwise |
| Dependency unavailable or load shed | 503 with `Retry-After` | unavailable | Yes |
| Deadline exceeded before any effect started | 504 | unavailable | Yes, same key |

[API-001.22] Constraint violations from the database reach the handler only as mapped domain errors (Data DC-105); the handler never inspects database error text.

### III.4 Response headers (AP-33, MUST)

| Header | When |
| --- | --- |
| `X-Trace-Id` | Every response (Structure VI.4) |
| `X-Request-Id`, `X-Correlation-Id` | Every response, echoing the request or the generated value |
| `ETag` | Every response that returns a versioned resource; a strong tag derived from `version` |
| `Location` | 201 and 202 |
| `Retry-After` | 429, 503, and 409 for an idempotent request still running; value from the limiter or from `api.idempotency.retry_after`, never a literal [API-001.23] |
| `Deprecation`, `Sunset`, `Link rel="deprecation"` | Deprecated versions or resources (Part VI) |
| `Content-Type` | `application/json` or `application/problem+json` |

