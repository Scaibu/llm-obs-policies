## Appendix

### A.1 Parameters

Every parameter is declared with its source (Integration Contract 0.6) before a route uses it.

| Parameter | Meaning | Derived from |
| --- | --- | --- |
| `api.idempotency.retention` | How long idempotency records are kept | At least the longest client retry window, declared per client class |
| `api.idempotency.lease` | How long an `in_progress` record blocks takeover | Measured high quantile of route execution time (Measurement M-41 method) |
| `api.idempotency.retry_after` | `Retry-After` for a duplicate that is still running | Measured median remaining execution time |
| `api.idempotency.key_max_length` | Longest accepted key | Declared |
| `api.request_id.format` | Accepted format of request, correlation and causation IDs | Declared |
| `api.timestamp.precision` | Precision of timestamps on the wire | Declared |
| `api.limits.*` | Body, header, nesting, array and decompression limits | Declared per route class from measured payloads |
| `api.ratelimit.*` | Client and principal rate limits | Measurement Contract quota and capacity formulas |
| `api.page.default_limit`, `api.page.max_limit` | Page sizes | Measured cost per page within the route's latency budget |
| `api.batch.max_items` | Largest batch | Measured cost within the route's deadline |
| Route deadline classes | Maximum time per route | Structure VI.1 step 3; Measurement deadline formulas |
| Used from other contracts | `deprecation.min_support_window`, `deprecation.zero_usage_period` | Integration I-33 |

| Parameter | Meaning | Derived from |
| --- | --- | --- |
| `api.problem_base_uri` | Base URI of problem types | Declared once per package |
| `api.tx.retry_budget` | Attempts inside a unit of work for serialization failures and deadlocks | Measurement retry formulas (M-51 family) within the route deadline |
| `api.errors.max_items` | Most entries in `errors[]` | Declared from the largest schema's field count |
| `api.plan.ttl` | How long a plan stays valid | Declared from the measured time between plan and apply in agent and human flows |
| `api.agent.ratelimit.*`, `api.agent.spend.*` | Limits for agent principals | Measurement quota and cost formulas |

### A.2 Edits needed in other contracts (applied)

A.2-1, A.2-2, A.2-4 and A.2-5 are applied. A.2-3 concerns a document outside this repository.

| ID | Contract | Edit |
| --- | --- | --- |
| A.2-1 | Integration Contract I-31 | Narrow "Requests and events MUST be accepted with unknown fields" to what we consume (provider responses and events); state that requests to our APIs follow Data DC-100 and are rejected on unknown fields [API-005.01] |
| A.2-2 | Testing Contract 3.0, Tier 3 and Part I item 6 | A stale `If-Match` returns 412; 409 remains for state conflicts |
| A.2-3 | API Writing Rules & Delivery Ingress Standards | Retire it and point to this contract, so agents do not load both |
| A.2-4 | Structure Contract II.2 and P-01 (`.package-meta.yaml`) | Declare Arazzo workflow files under `contracts/openapi/<feature>/v<n>/workflows/` as an allowed contract format |
| A.2-5 | Structure Contract VI.4 | Note that the success envelope's `meta` carries the fields of Part III.1 and `meta.next` (Part V-A) beside `traceId` |

### A.3 References

**Contracts this one builds on** (read on 4 December 2026)

| Contract | Link |
| --- | --- |
| Package & Feature Structure Contract 4.0 | [open](https://claude.ai/artifact/XdXfwnc95899A2zS7tKoJG) |
| Integration Contract 1.1 | [open](https://claude.ai/artifact/VKDXoQEfhKX67TE8dbMvS9) |
| Integration Measurement Contract 1.0 | [open](https://claude.ai/artifact/KeW4XbmGuEMxC9wPhLta4o) |
| Data Contract 2.0 | [open](https://claude.ai/artifact/NoufoQ9fRttP3ybZAHSwjG) |
| Observability and Debuggability Contract 4.0 | [open](https://claude.ai/artifact/2RbsBUVHayxjTwe6mmgwt4) |
| Security Scanning and Vulnerability Discovery Contract 1.0 | [open](https://claude.ai/artifact/DCmnW42cv3S6uaYemFKNx2) |
| Contract Adoption and Gap Register 1.0 | [open](https://claude.ai/artifact/7TWXnhnCRqGNR2C16ZhDUS) |
| Testing Contract 3.0 | `v3.0-testing-contract.md` |

**External standards**

| Standard | Used for | Link | Status |
| --- | --- | --- | --- |
| RFC 9457 Problem Details for HTTP APIs | Error bodies, extension members, choosing the most relevant problem | [rfc-editor.org](https://www.rfc-editor.org/rfc/rfc9457) | Checked; Proposed Standard, July 2023, obsoletes RFC 7807 |
| RFC 9110 HTTP Semantics | Status codes (412, 413, 415, 422), conditional requests | [rfc-editor.org](https://www.rfc-editor.org/rfc/rfc9110) | Status names checked in the IANA registry |
| RFC 6585 Additional HTTP Status Codes | 428, 429, 431 | [rfc-editor.org](https://www.rfc-editor.org/rfc/rfc6585) | Checked in the IANA registry |
| IANA HTTP Status Code Registry | Authoritative status list | [iana.org](https://www.iana.org/assignments/http-status-codes/http-status-codes.xhtml) | Checked |
| RFC 7396 JSON Merge Patch | PATCH semantics; null removes a member | [rfc-editor.org](https://www.rfc-editor.org/rfc/rfc7396) | Checked |
| RFC 9745 Deprecation header | Deprecation signalling | [rfc-editor.org](https://www.rfc-editor.org/rfc/rfc9745) | Checked; Proposed Standard, March 2025 |
| RFC 8594 Sunset header | Removal date | [rfc-editor.org](https://www.rfc-editor.org/rfc/rfc8594) | Cited through RFC 9745 |
| Idempotency-Key header | Header name, 400, 409, 422 behaviour | [IETF datatracker](https://datatracker.ietf.org/doc/draft-ietf-httpapi-idempotency-key-header/) | Checked; Internet-Draft 09, November 2026, not yet an RFC |
| RFC 3339 Date and Time on the Internet | Timestamps | [rfc-editor.org](https://www.rfc-editor.org/rfc/rfc3339) | Not re-checked |
| RFC 6901 JSON Pointer | `errors[].pointer` | [rfc-editor.org](https://www.rfc-editor.org/rfc/rfc6901) | Not re-checked |
| W3C Trace Context | `traceparent`, `tracestate` | [w3.org](https://www.w3.org/TR/trace-context/) | Not re-checked |
| RFC 9728 OAuth 2.0 Protected Resource Metadata | MCP server authorization | [rfc-editor.org](https://www.rfc-editor.org/rfc/rfc9728) | Checked through a secondary source |
| OpenAPI Specification | Contract format | [spec.openapis.org](https://spec.openapis.org/) | Version to adopt not checked; declare it in `.package-meta.yaml` |
| Arazzo Specification 1.1.0 | Call sequences | [spec.openapis.org](https://spec.openapis.org/arazzo/latest.html), [guide](https://learn.openapis.org/arazzo/) | Checked |
| Model Context Protocol 2026-07-28 | Exposing operations as tools; explicit handles | [release post](https://blog.modelcontextprotocol.io/posts/2026-07-28/), [tool annotations](https://blog.modelcontextprotocol.io/posts/2026-03-16-tool-annotations/) | Checked |
| PostgreSQL error codes | Storage error mapping | [postgresql.org](https://www.postgresql.org/docs/current/errcodes-appendix.html) | Checked |

## Appendix B: Proofs

### B.1 Cursor pagination returns every row exactly once (AP-50, API-EC-25)

**Claim.** Under concurrent inserts and deletes, a client that walks a list from the first page until `hasMore` is false receives every row that existed when the walk began and was not deleted before it ended exactly once, and any other row at most once.

**Assumptions.** P1: each row has a sort key k(r) = (declared sort fields, unique tie-breaker), so k is injective and totally ordered (V.1). P2: k(r) does not change while the walk runs. P3: page i returns, from the rows present when its query runs, the L smallest keys strictly greater than the cursor c\_(i−1) (c\_0 = −∞), and c\_i is the largest key it returned. P4: the last page is the one that returned every remaining row above its cursor.

```latex
\begin{aligned}
&\mathrm{Page}_i \subseteq \{\, r : c_{i-1} < k(r) \le c_i \,\}, \qquad c_0 < c_1 < c_2 < \cdots \\
&(c_{i-1}, c_i] \cap (c_{j-1}, c_j] = \emptyset \ \ (i \ne j) \;\Rightarrow\; \text{each row is returned at most once} \\
&r \text{ present throughout} \;\Rightarrow\; i^{*} = \min\{\, i : c_i \ge k(r) \,\} \text{ exists and } r \in \mathrm{Page}_{i^{*}}
\end{aligned}
```

**Proof.** By P3 every row of page i has a key above c\_(i−1) and at most c\_i, and c\_i > c\_(i−1) because the page is not empty, so the cursors strictly increase and the intervals are disjoint. With P1 a row has one key and by P2 it keeps it, so it lies in at most one interval: at most once. For a row r present during the whole walk, the last page covers every key above its cursor (P4), so some page has c\_i >= k(r); take the first one, i\*. Then c\_(i\*−1) < k(r) <= c\_(i\*). Page i\* returned the smallest keys above c\_(i\*−1) up to c\_(i\*), and r was present with a key in that range, so r is among them. ∎

[API-005.02] If P2 fails the claim fails: a row whose sort value moves from ahead of the cursor to behind it is never returned, and one that moves the other way is returned twice. A sort on a field that can change during a walk therefore needs the walk to read a snapshot, or the guarantee is limited to "at most once". A row inserted with a key below the current cursor is not returned by this walk, by design. The walk ends when inserts above the cursor stop outrunning the pages read; a client that must finish can stop at the high-water key it saw first.
