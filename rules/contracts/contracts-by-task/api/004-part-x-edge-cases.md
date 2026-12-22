## Part X: Edge Cases

Forty-three cases in nine groups. Each line reads: situation ──► resolution (rule).

```text
EDGE CASES
│
├── A  RETRIES AND IDEMPOTENCY
│   ├── API-EC-01 retry arrives while the first request is still running ──► 409 IDEMPOTENCY_IN_PROGRESS + Retry-After (AP-41)
│   ├── API-EC-02 crash after commit, before the response is stored ──► lease expires; takeover is safe by DC-27 keys (AP-41)
│   ├── API-EC-03 vendor times out mid-provisioning ──► pending_confirmation, 202 + operation, reconcile (AP-13, Integration I-43)
│   ├── API-EC-04 same key, different body ──► 422 IDEMPOTENCY_KEY_REUSED (AP-41)
│   ├── API-EC-05 new key on every retry ──► natural-key uniqueness still stops duplicates; 409 DUPLICATE_RESOURCE (AP-40, DC-27)
│   ├── API-EC-06 record expires while the client still retries ──► retention ≥ longest client retry window (AP-40)
│   ├── API-EC-07 deadline hits before any effect ──► record deleted, 504, clean retry with same key (AP-41)
│   └── API-EC-08 two workers take over the same expired lease ──► fence increments; the stale worker cannot store (AP-41)
│
├── B  CONCURRENCY AND VERSIONS
│   ├── API-EC-09 two clients edit one resource ──► exactly one 200, the other 412 (AP-42)
│   ├── API-EC-10 If-Match missing on a versioned write ──► 428 PRECONDITION_REQUIRED (AP-42)
│   ├── API-EC-11 weak tag or a tag from another resource ──► refused; only strong tags bound to the resource (AP-42)
│   ├── API-EC-12 forbidden caller sends a stale If-Match ──► 404 or 403 before 412, so existence is not revealed (III-A.3)
│   └── API-EC-13 plan applied after the world changed ──► 412 or 409; never a partial apply (AG-06)
│
├── C  IDENTITY AND TENANCY
│   ├── API-EC-14 X-Tenant-Id names another tenant ──► 403 TENANT_MISMATCH + security counter (AP-02)
│   ├── API-EC-15 resource exists in another tenant ──► 404 identical to missing, same timing class (AP-81)
│   ├── API-EC-16 token expires during a long request ──► the request completes under the identity checked at entry; the next call gets 401 (Structure VI.1)
│   ├── API-EC-17 row-level security refuses a write ──► 500 to the caller, SECURITY alert: context or grant bug (III-A.5)
│   └── API-EC-18 agent uses a person's long-lived token ──► refused by policy; agents use their own scoped principals (AG-08)
│
├── D  VALIDATION AND PAYLOADS
│   ├── API-EC-19 unknown field in a request ──► 400 VALIDATION_FAILED with its pointer (AP-06, DC-100)
│   ├── API-EC-20 several fields wrong at once ──► all listed in one response, sorted by pointer (AP-36)
│   ├── API-EC-21 PATCH sets null on a required field ──► 400; null clears only nullable fields (AP-21, RFC 7396)
│   ├── API-EC-22 large integer read by a JavaScript client ──► strings for values beyond 2^53 (AP-05)
│   ├── API-EC-23 money sent as a float ──► 400; amountMinor as a string with currency (AP-05)
│   └── API-EC-24 compressed body expands far beyond its size ──► 413 by decompression-ratio guard (AP-86)
│
├── E  LISTS AND PAGING
│   ├── API-EC-25 rows inserted while paging ──► cursor on sort key + unique tie-breaker; no repeats, no gaps (AP-50)
│   ├── API-EC-26 cursor reused under another tenant or filter ──► 400 CURSOR_INVALID (AP-50)
│   ├── API-EC-27 total count on a very large table ──► absent unless declared and measured (AP-50)
│   └── API-EC-28 limit above the maximum ──► 400, not silently capped, so the agent knows its page size (AP-50, AG-11)
│
├── F  ERRORS AND DEPENDENCIES
│   ├── API-EC-29 vendor returns 404 for our own resource ──► 500, not a 404 to the caller (III-A.6)
│   ├── API-EC-30 our credential to a vendor fails ──► 503 to the caller, page the owner (III-A.6)
│   ├── API-EC-31 deadlock or serialization failure ──► retried inside the unit of work, then 503 OVERLOADED (III-A.5)
│   ├── API-EC-32 failover makes the database read-only ──► 503 retryable; alert if it persists (III-A.5)
│   ├── API-EC-33 connection lost after commit was sent ──► outcome unknown; re-read by key before answering (III-A.5)
│   └── API-EC-34 a new error code appears in production ──► alert: an undeclared path exists (III-A.7)
│
├── G  AGENTS AND SEQUENCES
│   ├── API-EC-35 agent retries a step with a new key after a 504 ──► natural keys stop duplicates; contract tells it to reuse the key (AG-12)
│   ├── API-EC-36 response field contains instructions written by a user ──► marked x-untrusted-content; treated as data (AG-13)
│   └── API-EC-37 agent calls an operation not allowed in the current state ──► 409 STATE_CONFLICT with meta.next listing valid ones (AG-04)
│
├── H  CONTRACT AND EVOLUTION
│   └── API-EC-38 route exists in code but not in the contract ──► CI fails; no undocumented surface (AP-10, AP-60)
│
└── I  PRECONDITIONS AND DEPENDENCY ERRORS (Harmonization H-31)
    ├── API-EC-39 stale If-Match arrives while another request moves the resource to a state that also forbids the change
    │         ──► 412, never 409: step 14 runs before step 15, so the client re-reads instead of concluding the operation is invalid (III-A.3, AP-42)
    │         proof: <feature>.integration.test, two concurrent writers
    ├── API-EC-40 If-Match on a deleted resource ──► purged or hard-deleted: 404 (step 12); soft-deleted with a stale tag: 412;
    │         soft-deleted with the current tag: 409 STATE_CONFLICT (III-A.3, DM-EC-12) ── proof: <feature>.integration.test
    ├── API-EC-41 client retries after a 412 with the same Idempotency-Key and a fresh If-Match
    │         ──► the stored 412 is replayed (fingerprint has no If-Match, IV.2); the contract tells clients and agents to re-read
    │         and send a new key; a fresh If-Match never silently applies under the old key (AP-41, AG-12) ── proof: per-endpoint class, TS-21
    ├── API-EC-42 a dependency throttles us during a synchronous request ──► 503 DEPENDENCY_UNAVAILABLE + Retry-After, never 429,
    │         which tells the caller it exceeded its own limit (H-31 `throttled`, API-INV-37) ── proof: handler mapping test, tier 2
    └── API-EC-43 a vendor answers 400 or 422 to input our code built ──► `invalid` from a dependency: 500 INTERNAL_ERROR + alert,
              never 400 to the caller; 400 only when the failing value is in the caller's request (H-31, API-INV-38);
              a documented vendor business decline is `rejected` ──► 422 ── proof: recorded-fixture adapter test + handler mapping test
```

## Part X-A: Invariants

[API-004.01] An invariant is a statement that must be true for every request, every response and every stored record, at every moment. Each one below names how it is checked: in CI (a test that tries to break it), at runtime (a check or assertion in production), or both. A violated invariant is a defect, never an accepted behaviour.

```text
API INVARIANTS
│
├── CONTRACT
│   ├── API-INV-01 every route served is in the published OpenAPI file, and every operation in the file is served ........ CI
│   ├── API-INV-02 every response body validates against the schema declared for its status ............................. CI
│   ├── API-INV-03 every error body is Problem Details with a type declared in problem-types.yaml ...................... CI, runtime
│   └── API-INV-04 within a major version, no change in the "No" rows of Part VI.2 is ever released ..................... CI
│
├── IDENTITY AND TENANCY
│   ├── API-INV-05 the tenant of every read and write equals the tenant of the verified principal ........................ CI, runtime
│   ├── API-INV-06 no response contains data from a tenant other than the caller's ........................................ CI
│   ├── API-INV-07 a resource in another tenant and a missing resource produce identical responses ......................... CI
│   ├── API-INV-08 every effectful request has an audit record naming the principal and, for agents, the person behind it .. runtime
│   └── API-INV-09 no identity is ever taken from a header or body field .............................................. CI (lint)
│
├── IDEMPOTENCY
│   ├── API-INV-10 one idempotency key, for one principal and route, produces at most one effect ........................ CI, runtime
│   ├── API-INV-11 a completed key always returns the same status and body ............................................. CI
│   ├── API-INV-12 a key never maps to two different fingerprints ...................................................... runtime (unique)
│   ├── API-INV-13 a record in pending_confirmation is never deleted before its operation is resolved .................. runtime
│   └── API-INV-14 an entity created from a retried request has the same public_id as the first attempt ............... CI (DC-27)
│
├── CONCURRENCY
│   ├── API-INV-15 version strictly increases by one on every successful write ......................................... runtime (DB trigger)
│   ├── API-INV-16 N concurrent writes on one version produce exactly one success ...................................... CI
│   ├── API-INV-17 the ETag of a response always matches the version of the data in that response ..................... CI
│   └── API-INV-18 an entity change and its outbox event are committed together or not at all ......................... CI, runtime
│
├── ERRORS
│   ├── API-INV-19 one cause maps to one problem type, status and code ................................................. CI
│   ├── API-INV-20 the problem returned is the earliest failing check in the precedence order ......................... CI
│   ├── API-INV-21 every retryable error carries Retry-After or is documented as immediately retryable ................ CI
│   ├── API-INV-22 no response contains a stack trace, SQL, internal host, internal ID, secret or rejected value ...... CI, runtime
│   ├── API-INV-23 a status other than 429 or 503 never depends on load ................................................ CI (load tier)
│   ├── API-INV-24 no dependency's status code reaches the caller unmapped ............................................. CI
│   ├── API-INV-37 429 comes only from our own limiters (III-A.3 steps 3 and 6); a dependency's `throttled` is 503 ...... CI (AUTO)
│   ├── API-INV-38 a 400 names a value present in the caller's request; `invalid` raised by a dependency is 500 ......... CI (AUTO)
│   └── API-INV-39 a write that carries If-Match never commits against a version other than the one in If-Match,
│                  including after a DM-46 re-run ...................................................................... CI (AUTO)
│
├── WIRE DATA
│   ├── API-INV-25 no money is a float; every amount carries its currency ............................................. CI
│   ├── API-INV-26 every integer that can exceed 2^53 is a string ..................................................... CI
│   ├── API-INV-27 every timestamp is RFC 3339 UTC ..................................................................... CI
│   └── API-INV-28 no internal or external ID appears on the wire; only public_id ..................................... CI
│
├── LISTS
│   ├── API-INV-29 walking every page returns every row exactly once, even while rows change .......................... CI (property)
│   ├── API-INV-30 a cursor is valid only for the tenant, filter and sort it was issued for .......................... CI
│   └── API-INV-31 no response exceeds its declared maximum size ....................................................... CI, runtime
│
├── AGENTS AND SEQUENCES
│   ├── API-INV-32 the same request in the same state returns the same body .......................................... CI
│   ├── API-INV-33 meta.next lists only operations the state machine allows from the current state ................... CI
│   ├── API-INV-34 an applied plan executes exactly the diff that was planned, or nothing ............................ CI
│   ├── API-INV-35 a destructive operation by an agent principal never runs without an approval for that plan ........ CI, runtime
│   └── API-INV-36 every published Arazzo workflow passes its success criteria in CI .................................. CI
```

These extend the Data Contract's invariant register (INV-01 to INV-14) to the API boundary; where a Data invariant already guarantees the same thing in storage, the API invariant checks that the boundary does not undo it.

## Part XI: Enforcement Matrix

Each rule maps to a check that fails a merge or a release. Rules marked REVIEW have no reliable automatic check and use the two-person rule of Integration Contract 0.5.

| Rules | Check | Runs |
| --- | --- | --- |
| AP-00 | Contract diff shows only operations, fields and statuses named in the linked requirement | REVIEW |
| AP-01, AP-30, AP-31 | Response bodies validated against the envelope and Problem Details schemas in contract tests; lint for handlers that build error bodies | CI |
| AP-02, AP-20 | Lint forbids reading identity headers or body fields in handlers and services; integration tests for header mismatch | CI |
| AP-03, AP-40 to AP-43 | Idempotency and concurrency tests with fault injection (IX.1); migration check for `version` columns and outbox table | CI |
| AP-04, AP-71 | Import-boundary lint for routers and handlers (Structure Part XII) | CI |
| AP-05, AP-21 | Contract lint: no float money, large integers as strings, no internal ID fields, RFC 3339 UTC timestamps (Integration I-140 to I-142) | CI |
| AP-06 | Contract and schema tests with unknown fields | CI |
| AP-08 | Comment-rule lint (Structure C-01) | CI |
| AP-09, AP-83 | Leak tests on error bodies and URLs; Observability redaction tests | CI |
| AP-10, AP-60, AP-63 | Router-versus-contract check; schema diff against the last release; consumer contract tests | CI |
| AP-11, AP-62 | Deprecation header tests; usage metric per caller | CI, production |
| AP-12 | Parameter check: every `api.*` key used has a declared value and source (Integration I-19a) | CI |
| AP-14, AP-80, AP-81 | Generated authorization matrix tests and tenant-isolation tests | CI |
| AP-50 to AP-52 | Pagination property tests; batch limit tests | CI |
| AP-84 to AP-91 | Security tests from Part IX.1 and DAST against staging (Security Contract Part VIII) | CI, staging |
| AP-95, AP-96 | Each endpoint has the required test classes, named with rule IDs | CI [API-004.02] |

### XI.1 Checks for the error model, agents and invariants

| Rules | Check | Runs |
| --- | --- | --- |
| AP-34, AP-39 | Every problem type used in code is declared once in `problem-types.yaml`; a seeded undeclared cause fails its test; a changed status or code on an existing type fails the contract diff | CI |
| AP-35 | Precedence tests: requests that fail several checks at once return the earliest in III-A.3 | CI |
| AP-36 | Validation tests with several bad fields compare full bodies, including order | CI |
| AP-37 | Load tests assert status distributions: only 429 and 503 change with load | Load tier |
| AP-37a, AP-37b | Fault-injection tests per SQLSTATE class and per `PortError` kind, asserting the mapped response | CI |
| AP-37c | Error-code alert on first sight of an undeclared code; metric label lint | Production, CI |
| AG-01, AG-02 | Contract lint: every operation has `operationId`, summary, description, examples; every field has a description; every enum value is documented | CI |
| AG-03, AG-04 | Response schema check for handles; `meta.next` generated from the machine and tested per state | CI |
| AG-05 to AG-07 | Validation twin returns the same errors as the real call with no side effect; stale-plan tests; destructive-operation approval tests for agent principals | CI |
| AG-08, AG-09 | Policy tests: agent principals cannot use person tokens; separate limits apply | CI |
| AG-10, AG-11 | Size limits and determinism tests (same request, same state, same body) | CI |
| AG-13 | Contract lint: fields fed by users or vendors carry `x-untrusted-content` | CI |
| AG-14 | Arazzo workflows run against staging with their success criteria **\[runner tooling not checked\]** | CI, staging |
| AG-15 | MCP tools regenerated from the contract; annotation mapping tested; tools diff against the contract | CI |
| API-INV-01 to API-INV-36 | Each invariant has the check named beside it in Part X-A | CI, runtime |

