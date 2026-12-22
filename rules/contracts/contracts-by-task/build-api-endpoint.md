# Build an API endpoint

> **Do not trust this file on its own.** It is a copy and can be out of date. Check the cited rule, and `config/default.yaml` for numbers, before relying on a line. Update it in the same commit whenever the `api` contract or those settings change, and re-check it from time to time.

Exact steps from the `api` contract, in build order. Each line cites its rule; the rule wins if a line here differs from it. This covers `api/` only: the other TASK-03 contracts (structure, domain, observability, testing, security) still apply through `TASKS.md`.

## 0. Before writing code

- Build only what was requested; if unclear, ask (AP-00).
- `context.yml`, the rules register, the feature's OpenAPI file, `<feature>.service` and `<feature>.types` exist; if the service or types are missing, stop and ask (AP-72).

## 1. Contract first (AP-60, AP-72)

Change `contracts/openapi/<feature>/v<n>/openapi.yaml` before code. Declare for the operation: path, method, headers, request schema, every status with its schema, security, idempotency, pagination, deadline class, rate-limit class. Also `operationId`, summary, description, a description and example for every field (AG-01, AG-02). New problem types go in `contracts/problems/problem-types.yaml`.

## 2. Files (AP-70, AP-71)

| File under `src/features/<feature>/` | Does | Never |
| --- | --- | --- |
| `api/rest/v<n>/<feature>.router` | Routes and route declarations | Logic, IO |
| `api/rest/v<n>/<feature>.rest.handler` | `schema.fromApi` → service → `schema.toApi` | SQL, vendor SDK, broker, hand-built error bodies, identity from headers |
| `contracts/<feature>.schema` | Strict parse; envelope; error mapping | IO |
| `service/<feature>.service` | Use case, unit of work, outbox, says when an effect starts | HTTP types or status codes |
| `database/migrations/` | Includes `<feature>.outbox` | |

## 3. Request (AP-20, AP-21)

| Header | Rule | If broken |
| --- | --- | --- |
| `Authorization` | Required unless the route is public | 401 |
| `Idempotency-Key` | Required on POST and PATCH that change state | 400 |
| `If-Match` | Required on PUT, PATCH, DELETE of versioned resources | missing 428, stale 412 |
| `Content-Type` | `application/json`; PATCH `application/merge-patch+json` | 415 |
| `X-Tenant-Id`, `X-User-Id`, `X-Client-Id`, `X-Audit-Actor-Id` | Never a source; if sent, must equal the credential | 403 |
| `X-Api-Version` | Not needed; if sent, must equal the path | 400 |

- Unknown field, missing field or coercion (`"5"` for 5) is rejected with field paths (AP-06).
- Money is `{ "amountMinor": "24950", "currency": "USD" }`; integers beyond 2^53 are strings; times are RFC 3339 UTC; only `public_id` on the wire (AP-05).
- Server-owned fields (`public_id`, `tenant`, `version`, `created_at`, `created_by`) are not accepted (AP-82).

## 4. Response (AP-30 to AP-33)

- Success: `{ success: true, statusCode, data, meta }` with `meta.traceId`. `data` is never null; writes return the stored entity with its new `version`.
- Failure: `application/problem+json` with `type, title, status, detail, instance, code, retryable, traceId, requestId, errors[]`. Never echo the rejected value.
- Headers: `X-Trace-Id`, `X-Request-Id`, `X-Correlation-Id` always; `ETag` on versioned resources; `Location` on 201 and 202; `Retry-After` on 429, 503 and in-progress 409.

## 5. Errors: check in this order, first failure answers (III-A.3)

| # | Check | Status |
| --- | --- | --- |
| 1 | Deadline already expired | 504 |
| 2 | Body, header, decompression limit | 413, 431 |
| 3 | Client rate limit | 429 |
| 4 | Credential | 401 |
| 5 | Tenant | 403 |
| 6 | Principal or tenant rate limit | 429 |
| 7 | Route authorization | 403 |
| 8 | Idempotency: missing, reused, running | 400, 422, 409 |
| 9 | Method, media type | 405, 415, 406 |
| 10 | Request shape | 400 |
| 11 | `If-Match` missing | 428 |
| 12 | Not found, including another tenant's | 404 |
| 13 | Resource authorization | 404 or 403 |
| 14 | `If-Match` stale | 412 |
| 15 | State conflict, duplicate | 409 |
| 16 | Business rule, plan limit | 422 |
| 17 | Dependency down, overload, unknown outcome | 503, 202 |
| 18 | Anything else | 500 |

A dependency's status is never passed through; its `throttled` is 503, not 429 (III-A.6).

## 6. Idempotency, concurrency, events (AP-40 to AP-43)

1. Insert the record `in_progress` in `platform.idempotency_record`, unique on principal, route, key; never a separate lock.
2. Same key: other fingerprint 422; still running 409; completed replays; `pending_confirmation` 202.
3. Failure before any effect: delete the record, 504 or 503. After an effect: keep it, 202 with an operation, never run again.
4. Update with `WHERE tenant_id AND public_id AND version`, `version + 1`; 0 rows means 404 or 412.
5. Entity and event are written in one transaction to `<feature>.outbox`; handlers never call a broker.
6. Work longer than the route deadline returns 202 and `GET /v1/operations/{id}` (AP-51).

## 7. Lists and batch (AP-50, AP-52)

Opaque signed cursor bound to tenant and filter; unique tie-breaker in the sort; `meta.page = { nextCursor, hasMore }`; undeclared filter or sort is 400. Batch: at most `api.batch.max_items`, one result per item.

## 8. Numbers

No literal in code (AP-12). Current values in `internal-developer-platform/config/default.yaml` under `api:`; the config is the source, this table is a copy:

| Setting | Value |
| --- | --- |
| `idempotency.retention_seconds` | 86400 |
| `idempotency.lease_seconds` | 30 |
| `idempotency.retry_after_seconds` | 1 |
| `idempotency.key_max_length` | 128 |
| `limits.max_body_bytes` | 1048576 |
| `limits.max_header_bytes` | 65536 |
| `limits.max_json_depth` | 32 |
| `limits.max_array_items` | 1000 |
| `ratelimit.pre_auth_rps` / `burst` | 200 / 400 |
| `ratelimit.principal_rps` / `burst` | 100 / 200 |
| `request_id.format` | `^[A-Za-z0-9_.:-]{1,128}$` |

Read page sizes, batch size and the rest from the same block. If a setting has no value, ask.

## 9. Tests (AP-95), then verify (TS-50)

Contract conformance; closed schema; identity (401, 403); authorization matrix; tenant isolation (404); idempotency including crash before and after an effect; two writers (one 200, one 412); pagination under inserts; error bodies; deadlines and rate limits. No fakes. Test names cite rule IDs. Verify in order: network, API, database, tracing, services.

## Open: ask before implementing

1. **`limit` above the maximum.** V.1 says it is capped; API-EC-28 says it returns 400.
2. **Retry after 412 with the same key and a new `If-Match`.** API-EC-41 says the 412 is replayed because the fingerprint has no `If-Match`; IV.1 and H-81 put `If-Match` in the fingerprint, which gives 422.
