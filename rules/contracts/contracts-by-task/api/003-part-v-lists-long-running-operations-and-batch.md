## Part V: Lists, Long-Running Operations and Batch

[API-003.01] Responses that can grow, work that outlives a request, and many items in one call each have a fixed shape, so clients never meet an unbounded response or a request that hangs.

### V.1 Lists (AP-50, MUST)

- Lists are paginated with opaque cursors (Integration I-34). The cursor encodes the sort key and the last position, is signed or encrypted so clients cannot forge it, and is bound to the tenant and filter it was issued for.
- The sort key ends in a unique tie-breaker and is immutable, or the listing reads one snapshot; otherwise a row whose key changes can repeat or be skipped (B.1).
- Request: `?limit=&cursor=` plus declared filters and a declared sort. `limit` is capped at `api.page.max_limit`; the default is `api.page.default_limit`.
- Response: `meta.page = { nextCursor, hasMore }`. A total count is returned only where the route declares it and its cost has been measured within the route's budget; otherwise it is absent rather than estimated.
- [API-003.02] Every sort includes a unique tie-breaker (for example `public_id`) so pages never repeat or skip rows when values tie.
- Filters and sorts are a declared allow-list per route; an undeclared filter or sort field is 400.
- Every list query runs within the tenant from the principal and uses an index declared for that access pattern (Data Contract Part IV).

### V.2 Long-running operations (AP-51, MUST)

```text
POST /v1/{resources}        work longer than the route deadline (Structure VI.5)
│
└──► 202 Accepted
     Location: /v1/operations/{operation_public_id}
     body: { success: true, statusCode: 202, data: { operation }, meta }

GET /v1/operations/{id}
└──► { state: queued | running | succeeded | failed | pending_confirmation | cancelled,
       result: <resource reference when succeeded>,
       problem: <Problem Details when failed> }
```

- [API-003.03] The operation is a workflow run under a lifecycle; the HTTP request never waits for it (Structure VI.5).
- Operation states map to the workflow's machine (Structure R08, R09); `pending_confirmation` means the outcome is unknown and is being reconciled (Integration I-43).
- Cancellation, where offered, is `POST /v1/operations/{id}:cancel` with its own `Idempotency-Key`, and follows the workflow's compensation rules.
- For your provisioning platform this is the normal shape of create, update and delete of infrastructure: the API records the intent and returns 202, and provisioning continues in the workflow.

### V.3 Batch (AP-52, MUST)

- [API-003.04] A batch endpoint takes at most `api.batch.max_items` items and is declared as such; unbounded fan-out from a user-supplied list is forbidden (Integration I-34).
- [API-003.05] The batch reports a result per item, each with its own status and Problem Details; partial success is explicit, never hidden behind a single 200 or 500.
- A batch with an `Idempotency-Key` replays as a whole; items inside carry their own client references so a client can reconcile item by item.

## Part V-A: Agent-Ready APIs and Call Sequences

When an AI model drives your platform, it calls many operations in a row, decides from what each returns, and recovers on its own. An API is agent-ready when every step is discoverable from the contract, every result is a handle the next step can use, every failure says exactly what to do, and nothing destructive happens without a reviewed plan.

### V-A.1 Why sequences need more than good single calls

If each call in a sequence succeeds, after any recovery the agent can perform, with probability p, then a chain of n calls succeeds with probability

```latex
P_{chain} = \prod_{i=1}^{n} p_i \;=\; p^{\,n} \text{ when all calls are alike}
```

[API-003.06] For n = 100: p = 0.999 gives about 0.905; p = 0.99 gives about 0.366. Small ambiguities per call (an unclear error, a lost handle, an unsafe retry) compound into a chain that usually fails. Every rule below exists to push p toward 1 by making recovery deterministic, not by hoping calls never fail.

### V-A.2 Rules (AG-01 to AG-14, MUST)

| ID | Rule | Why for agents |
| --- | --- | --- |
| AG-01 | Every operation has a stable `operationId` (verb and noun, for example `createCluster`), a summary, and a description written for a reader with no other context: what it does, when to use it, its preconditions, its effects, and which operation usually follows | The model chooses tools from these words |
| AG-02 | Every parameter and field has a description, a type, constraints and an example; enums list every value with its meaning; nothing relies on prose outside the contract | The model cannot read your wiki |
| AG-03 | State travels as explicit handles returned by one call and passed to the next: `public_id`, operation ID, `ETag`, cursor, plan ID. No hidden session state | Matches the stateless model of MCP 2026-07-28, where a tool mints a handle and the model passes it back as an argument ([MCP](https://blog.modelcontextprotocol.io/posts/2026-07-28/)) **\[checked\]** |
| AG-04 | Responses name the operations allowed next from the resource's current state, as `meta.next: [operationId, ...]`, generated from the state machine (Structure R08) | The agent never guesses an invalid transition |
| AG-05 | Every effectful operation has a validation twin (`POST .../{op}:validate`) that runs the same checks as the real call and changes nothing | The agent can test a step before committing to it |
| AG-06 | Changes to infrastructure use plan and apply: `:plan` returns a plan ID, a diff, a hash and an expiry; `:apply` takes the plan ID and the resource's `ETag`, and is refused if the world changed since the plan | What runs is exactly what was reviewed |
| AG-07 | Destructive operations (delete, revoke, scale to zero) require an applied plan and, for agent principals, an approval scope granted by a person for that plan | One wrong step cannot destroy a tenant |
| AG-08 | Agents authenticate as their own client principals with delegated, narrow scopes; they never use a person's long-lived credential. Audit records the agent and the person it acts for | Accountability and least privilege |
| AG-09 | Agent principals have their own rate limits, quotas and spend limits, separate from people | A looping agent cannot starve users |
| AG-10 | Responses are bounded: pagination (Part V.1), field selection with `fields=`, and declared maximum sizes | Large bodies overflow a model's context and get truncated silently |
| AG-11 | The same request in the same state returns the same body, with stable ordering of lists and of `errors` | The agent can compare and reason about results |
| AG-12 | Errors follow III-A: the code and `errors[].pointer` tell the agent what to fix; `retryable` and `Retry-After` tell it whether and when to retry; no decision needs the `detail` prose | Deterministic recovery |
| AG-13 | Fields that carry content written by users or vendors are marked in the contract (`x-untrusted-content: true`), so agent frameworks treat them as data, never as instructions | Prompt injection through API data |
| AG-14 | Common sequences are published as Arazzo workflows at contracts/openapi/\<feature>/v\<n>/workflows/\<workflow>.arazzo.yaml, with success criteria per step, and run in CI as end-to-end tests | The sequence is a contract, not tribal knowledge |

Arazzo is the OpenAPI Initiative specification for describing sequences of API calls, the data passed between them and what happens when each step succeeds or fails; version 1.1.0 adds AsyncAPI sources ([Arazzo 1.1.0](https://spec.openapis.org/arazzo/latest.html), [Arazzo explained](https://learn.openapis.org/arazzo/)) **\[checked\]**.

### V-A.3 Exposing operations as MCP tools (AG-15, MUST)

- [API-003.07] MCP tools are generated from the OpenAPI operations, never hand-written, so the tool and the API cannot drift (AP-10).
- Tool annotations are derived from HTTP semantics: GET and validate operations set `readOnlyHint: true`; PUT and DELETE with `If-Match`, and POST with `Idempotency-Key`, set `idempotentHint: true`; delete, revoke and scale-to-zero set `destructiveHint: true`; operations that reach outside systems set `openWorldHint: true`.
- [API-003.08] Hints are advice to clients, not protection. The MCP project states clients must treat annotations from untrusted servers as untrusted, and that annotations are not enforcement ([MCP blog](https://blog.modelcontextprotocol.io/posts/2026-03-16-tool-annotations/)) **\[checked\]**. Every rule in this contract is enforced by the API itself.
- Tool results return structured content matching the operation's response schema, so the model receives data, not text to parse.
- The MCP server is an OAuth 2.1 resource server publishing Protected Resource Metadata (RFC 9728), as MCP authorization requires ([WorkOS on MCP 2026-07-28](https://workos.com/blog/mcp-2026-spec-agent-authentication.md)) **\[checked, secondary\]**.
- Long-running operations map to the operation resource of Part V.2; MCP's Tasks capability is a Beta extension at the time of writing **\[checked, secondary\]**, so the operation resource remains the contract.

### V-A.4 A safe sequence: provisioning a cluster

The diagram below shows the order; the ASCII form is the same sequence with its handles.

&#91;embedded content: agent call sequence · 6 steps, handles passed explicitly\]

```text
agent                                   API                               handles passed on
│
├── 1 getQuota ───────────────────────► 200 { remaining }                 ─
├── 2 planCluster ────────────────────► 200 { planId, diff, hash, expiresAt }   planId
├── 3 validate:applyClusterPlan ──────► 200 or 422 with errors[]          ─ (fix, re-plan)
├── 4 applyClusterPlan  planId, Idempotency-Key
│                       ──────────────► 202 { operationId } Location       operationId
├── 5 getOperation  operationId ──────► running · Retry-After ──► wait
│                                    ► succeeded { clusterId }           clusterId
│                                    ► failed { problem }               ─ (act on code)
│                                    ► pending_confirmation              ─ (keep polling; never re-apply)
└── 6 getCluster  clusterId ──────────► 200 { ..., version } ETag        ETag for later changes

RETRY RULES THE AGENT CAN RELY ON
├── step 4 retried with the same key replays or reports the same operation (Part IV)
├── a stale plan or changed world is 412 or 409, never a silent partial apply
└── every failure names its next action (III-A.4)
```

## Part VI: Versioning, OpenAPI Contract and Compatibility

The OpenAPI file is the published promise; code, tests and clients are generated from it or checked against it, so the promise and the behaviour cannot drift apart.

### VI.1 The contract file (AP-60, MUST)

- One file per feature with REST ingress: `contracts/openapi/<feature>/v<n>/openapi.yaml` (Structure II.2, Integration Contract file tree).
- Request and response schemas in it are generated from the feature's field declarations (Data DC-13). Hand-written schemas that duplicate a declaration fail CI.
- Problem types referenced by the file come from `contracts/problems/problem-types.yaml` (Structure II.2).
- [API-003.09] The file declares for every operation: path template, method, required headers, request schema, every response status with its schema, security requirement, idempotency requirement, pagination, deadline class, and rate-limit class.
- The router is generated from, or verified against, this file: a route in code that is missing from the file, or a route in the file with no handler, fails CI (AP-10).
- [API-003.10] Route paths and the `/v<n>` prefix come from the contract and the route-mounting code in `src/api/` (Structure II.2). Configuration holds only values that differ per environment (hosts, ports, external base URLs), never route templates.

### VI.2 What may change within a major version (AP-61, MUST)

| Change | Within v\<n>? | Why |
| --- | --- | --- |
| Add an endpoint | Yes | Old clients never call it [API-003.11] |
| Add an optional request field | Yes | Old clients do not send it; the closed schema accepts it once declared |
| Add a required request field | No | Old clients' requests become invalid [API-003.12] |
| Add a response field | Yes, announced | Clients must ignore unknown response fields (Integration I-31 as read in Part 0.2) [API-003.13] |
| Remove or rename any field | No | Breaks parsers |
| Change a type, format or unit | No | Breaks parsers or silently changes meaning |
| Add an enum value in a response | Yes, as a MINOR change, announced | Consumers handle unknown values with a default branch (Integration I-31) |
| Tighten validation | No, unless existing valid data and requests still pass | Old clients' requests start failing |
| Change status codes or problem types | No | Clients branch on them |
| Change idempotency or pagination behaviour | No | Clients rely on retry and paging semantics |

A breaking change creates `v<n+1>`; both versions run side by side for at least `deprecation.min_support_window` (Integration I-33).

### VI.3 Deprecation (AP-62, MUST)

- [API-003.14] A deprecated version or resource returns `Deprecation` (RFC 9745, a structured date) and `Sunset` (RFC 8594) headers, plus `Link rel="deprecation"` to the migration notes. The Sunset date is never earlier than the Deprecation date, as RFC 9745 requires ([RFC 9745](https://www.rfc-editor.org/rfc/rfc9745)) **\[checked\]**.
- Usage of the deprecated version is measured per calling identity; removal waits until usage has been zero for `deprecation.zero_usage_period` and every registered consumer has confirmed (Integration I-33).

### VI.4 Compatibility checks (AP-63, MUST)

- A schema-diff check compares the changed OpenAPI file with the last released one and fails on any change in the "No" rows of VI.2 within the same major version.
- Consumer-driven contract tests from each registered consumer run in the provider's CI (Integration I-32).
- Generated client SDKs for other packages come from the published file (Structure G-01, Integration I-30).

## Part VII: Where API Code Lives and How an Agent Builds It

[API-003.15] Every file below is the role and path defined by the Structure Contract (V.6, II.2); this part only states what each must contain for an API.

### VII.1 Files (AP-70, MUST)

```text
contracts/
├── openapi/<feature>/v<n>/openapi.yaml                  published contract (Part VI)
└── problems/problem-types.yaml                          problem type URIs, codes, statuses (Part III.2)

src/api/                                                 shared plumbing only: server, route mounting under /v<n>, health
src/infra/middleware/                                    the Structure VI.1 chain, in its declared order

src/features/<feature>/
├── api/rest/v<n>/<feature>.router.[ext]                 (01) routes from the contract; no logic
├── api/rest/v<n>/<feature>.rest.handler.[ext]           (02) parse ─► service ─► map; no IO
├── contracts/<feature>.schema.[ext]                     (03) fromApi (strict parse) and toApi (envelope)
├── contracts/<feature>.types.[ext]                      (04) domain types the schema maps to
├── service/<feature>.service.[ext]                      (06) use cases; reports when an effect starts
├── database/migrations/                                 (17) includes <feature>.outbox (Structure VII.3)
└── tests/                                               feature tests (Part IX)
```

### VII.2 What each role may do (AP-71, MUST)

| Role | Does | Never |
| --- | --- | --- |
| Router (01) | Maps contract operations to handler methods; attaches route-level declarations (authorization rule, idempotency requirement, deadline class, rate-limit class) | Business logic, IO, reading configuration for paths |
| Handler (02) | Calls `schema.fromApi`, then the service, then `schema.toApi`; returns the envelope or lets a typed error reach the recover middleware | Database drivers, SQL, vendor SDKs, broker calls, building error bodies by hand, reading identity from headers |
| Schema (03) | Strict parse to domain types; maps results to the envelope; maps domain errors to problem types | Calling the service, IO |
| Service (06) | Runs the use case in a unit of work; writes the outbox; declares when an effect starts | HTTP types, headers, status codes |
| Middleware (infra) | Trace, deadline, limits, rate limits, authentication, tenant, authorization, idempotency, audit | Feature business logic |

### VII.3 Agent steps (AP-72, MUST)

```text
1  READ       the feature's context.yml, its rules register, and contracts/openapi/<feature>/v<n>/openapi.yaml
2  CONFIRM    service/<feature>.service and contracts/<feature>.types exist; if not, stop and ask (AP-00)
3  CONTRACT   change openapi.yaml first: operation, schemas (generated from field declarations),
              statuses, problem types, headers, idempotency, pagination, deadline and rate-limit classes
4  SCHEMA     regenerate or update <feature>.schema (fromApi, toApi, error mapping)
5  HANDLER    parse ─► service ─► map; header docblock describes the flow (comment rule C-01)
6  ROUTER     wire the operation to the handler with its route declarations
7  TESTS      add the tests in Part IX, written from the rules, not from the implementation
8  RUN        scripts/test/test.unit.sh, test.integration.sh, test.e2e.sh (Testing Contract);
              the contract diff and contract tests (Part VI.4)
9  REPORT     list the rules covered, the layers run, and what was not verified

AN AGENT MUST NOT
├── edit problem-types.yaml, middleware order, authorization policy or tests written by others without review
├── add a header, field, endpoint or status code the request did not ask for (AP-00)
└── read tenant, user or client identity from a header or body field (AP-02)
```

## Part VIII: API Security and Limits

The middleware chain of the Structure Contract does the coarse work for every route; these rules cover what is specific to API design and what the chain cannot see.

| ID | Rule | Rests on |
| --- | --- | --- |
| AP-80 | Every route declares one authorization rule. The router's coarse check runs in middleware; checks on a specific resource (owner, tenant, state) run in the service, every time | Structure VI.1 step 9 |
| AP-81 | A resource in another tenant and a resource that does not exist return the same 404, with indistinguishable bodies, and response times that do not reveal which | Security VIII.2 |
| AP-82 | Server-owned fields (`public_id`, `tenant`, `version`, `created_at`, `created_by`, status set by transitions) are not accepted in request bodies. The closed schema rejects them, which also stops mass assignment | Data DC-100, DC-21 |
| AP-83 | Secrets and personal data never appear in paths or query strings, because URLs are logged by proxies and stored in browser history | Observability IX.1 |
| AP-84 | Any input that makes the server fetch a URL passes the outbound URL validator (address-range blocking after name resolution, no cross-host redirects) | Integration I-56, I-146 |
| AP-85 | Rate limits run in two layers, per client before authentication and per principal and tenant after; limits come from `api.ratelimit.*` and return 429 with `Retry-After` | Structure VI.1 steps 5 and 8 |
| AP-86 | Body size, header size, nesting depth, array length and decompression ratio are bounded by `api.limits.*`, enforced before parsing completes | Structure VI.1 step 4; Integration I-147 |
| AP-87 | Cross-origin access lists exact origins per environment; wildcard origins with credentials are forbidden | New for APIs |
| AP-88 | Responses that contain tenant data carry `Cache-Control: no-store` unless the route declares a cache policy with its tenant key | Data Contract Part IX-A |
| AP-89 | Administrative and platform-operations routes are separate operations with their own authorization rules, audited per action with the reason supplied | Structure VI.1 step 11; Security XI.4 |
| AP-90 | Webhook ingress follows the Integration Contract's webhook path (signature on raw bytes, timestamp tolerance, inbox), not this API path | Integration Part V |
| AP-91 | Every value from a request that ends up in generated configuration (manifests, Terraform, resource names, labels) is validated against a declared pattern and escaped for its target, so a caller cannot change what is generated | Security VIII.2 |

## Part IX: Verifying APIs

[API-003.16] Every endpoint is tested against the published contract and against real infrastructure, including the ways it must fail. Tests are written from the contract and the rules, not from the handler code (Testing Contract; Security Contract Parts XVII to XXVII).

### IX.1 Required tests per endpoint (AP-95, MUST)

| Class | What must hold | Tier (Testing Contract) |
| --- | --- | --- |
| Contract conformance | Every documented status, header and schema is produced as documented; nothing undocumented is produced | Integration and E2E |
| Closed schema | Unknown field, missing required field, wrong type, coerced value, oversized body: each rejected with the right status and field path | Unit (schema) and integration [API-003.17] |
| Identity | Missing, expired and wrong-audience credentials are 401; a tenant, user or client header that differs from the principal is 403 | Integration |
| Authorization matrix | Every principal, tenant and operation cell matches the declared policy; a new route without its cells fails CI | Security VIII.3 |
| Tenant isolation | Another tenant's object is 404, identical to a missing one; lists never include it | Integration [API-003.18] |
| Idempotency | Same key and body replays; same key and different body is 422; concurrent duplicate is 409 with `Retry-After`; key missing on a required route is 400; crash before an effect allows a clean retry; crash after an effect returns 202 with the operation and never runs twice | Integration with fault injection [API-003.19] |
| Concurrency | Two writers on one version: exactly one 200, the other 412; missing `If-Match` is 428 | Integration (Testing Contract Tier 3 stale-version case, with the status from Part III.3) |
| Pagination | Walking all pages returns every row exactly once while rows are inserted concurrently; a cursor from another tenant or filter is rejected | Integration (property test) |
| Errors | Every error body is valid Problem Details with a declared type; no stack trace, SQL, host name, internal ID or rejected value appears | Integration |
| Deadlines and limits | A deadline exceeded before any effect gives 504; rate limits give 429 with `Retry-After` | Integration and load |
| Deprecation | Deprecated versions return `Deprecation`, `Sunset` and `Link` headers with correct dates | Integration |
| Generated configuration | Hostile names, labels and annotations are rejected or escaped and cannot change the generated output | Integration (property test) |

### IX.2 How the tests are run (AP-96, MUST)

- [API-003.20] Through the package runners `scripts/test/test.unit.sh`, `test.integration.sh`, `test.e2e.sh`, `test.real.sh` and `test.load.sh` (Testing Contract), never through a language-specific command written into this contract.
- Against real infrastructure for anything touching persistence or the network (Testing Contract Part I).
- Dynamic security scans import the same OpenAPI file and authenticate as declared test principals; route coverage is measured (Security Contract VIII.1, MS-12).
- Test names cite the rule IDs they verify, so the rule-to-test link can be generated.

