# ADR-0001: Defaults delegated by the owner during harmonization

Dec 11, 2026 · status: accepted

## Context

While the contract set was harmonized, the owner asked for every open decision to be settled rather than left as `OWNER SETS`. The values below are policy choices, not measurements, so Harmonization H-06 allows them with the source `decision: ADR-0001`. Values that depend on measurement are formulas in their contracts and are not decided here.

## Decisions

| Parameter or rule | Value | Contract | Why |
| --- | --- | --- | --- |
| Unknown request fields | Rejected on our APIs (DC-100); ignored in what we consume (I-31) | API 0.2 | Strict ingress, tolerant consumption |
| Stale `If-Match` | 412; 409 only for state conflicts | API 0.3 | RFC 9110 meaning of a failed precondition |
| `If-Match` in the idempotency fingerprint | Included; a different `If-Match` under one key is 422 | API IV, H-81 | A different precondition is a different request |
| Migrating a running instance | Dispatched steps keep key and input; a changed step is compensated and re-dispatched under `<step key>:m:<migration-id>` | Orchestration O-93, H-81 | A key never carries two inputs |
| Version bump | Structure 4.0.0, Integration 1.1.0, Orchestration 1.1.0, API 2.0.0; file names unchanged | Harmonization H-120 | The amendments of Part XII are applied |
| `core.cas.retry.max` | 3, never above `retry.max_attempts_cap` | Core Domain A.1 | Same cap as every other retry; recompute by A.4.2 once conflict rates are measured |
| `core.release.revert_depth` | 1 | Core Domain A.1 | The minimum the rule allows |
| `<feature>.<rule>.rounding` | Half-even to the minor unit; splits use largest remainder so parts sum to the total; a regulation overrides | Core Domain A.1 | No bias across many operations; money is conserved |
| `test.mutation.min_score` | 0.80 | Testing TS-41 | Same level as the coverage gate |
| `test.confidence.alpha` | 0.05 | Testing Part VII | Conventional significance level |
| Feature size signals | The defaults in Structure V.8 | Structure F-06 | Kept as written; now declared parameters |

## Consequences

Each value can be changed by a later ADR that supersedes this one. Changing a value never needs a contract edit; the parameter source moves to the new ADR.
