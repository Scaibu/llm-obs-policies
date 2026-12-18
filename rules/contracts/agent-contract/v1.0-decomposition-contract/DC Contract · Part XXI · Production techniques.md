# DC Contract · Part XXI · Production techniques

Dec 17, 2026 · @Chief

This part says how to run the method for real, at scale, across many agents and many runs, so that it survives crashes, stays inside budgets, can be audited afterwards and gets better over time. The techniques are product-agnostic (H-08): they name what must exist, not which tool provides it. Technique IDs are DT-01 to DT-15. Rule IDs are DC-161 to DC-165.

## XXI.0 The production loop

```mermaid
flowchart LR
  Run[Run: records, traces, budgets] --> Obs[Observe: metrics and calibration]
  Obs --> Rev[Review: DMQ questions, anti-pattern check]
  Rev --> Lib[Pattern library and estimate factors, DT-14]
  Lib --> Amd[Amend parameters or rules, H.8]
  Amd --> Run
```

## XXI.1 Techniques

| ID | Technique | What it gives | Minimum form |
| --- | --- | --- | --- |
| DT-01 | Records as versioned files | Every card, record and envelope can be diffed and audited | XIII records stored with history; no record edited in place without a version |
| DT-02 | Checkpoint and resume | A crash loses at most one step | State written after each verified node; resume reads it and checks invariants first |
| DT-03 | Idempotent steps | Retries are safe | Each step keyed (Y.11 E3); a repeated key returns the stored result |
| DT-04 | One trace per node | Any result can be followed back to its causes | A trace id on every record, linked parent to child |
| DT-05 | Budget meters | Overruns are seen as they happen | Spend recorded per node against its card; alarm at dc.replan\_factor |
| DT-06 | Contract tests at seams | Interface breaks are caught at the seam, not at merge | Golden examples run on both producer and receiver (IV.6) |
| DT-07 | Staged integration | A bad child harms a small part first | Merge into a staging result, run the integration witness, then promote |
| DT-08 | Deterministic replay | A failure can be reproduced | Frozen inputs, recorded seeds and tool versions per node |
| DT-09 | Least privilege for children | A wrong child can do little harm | Each brief grants only the access its card needs, and names what is not allowed |
| DT-10 | Concurrency limits and back-pressure | Load stays inside capacity | At most dc.max\_parallel children in flight per orchestrator; queue the rest |
| DT-11 | Heartbeats and leases | Silent agents are detected and their work is fenced | A lease per brief, renewed by heartbeat; expired lease fences outputs |
| DT-12 | Blind verifier setup | Verification is independent in fact, not just in name | Verifier gets card and output only, never the solver’s reasoning |
| DT-13 | Run metrics | The method’s health is visible | Estimated versus realized gain, estimate error, calibration, rework rate, escalation rate |
| DT-14 | Pattern library and estimate calibration | Each run makes the next one cheaper | Lessons from failures, patterns that worked, and correction factors per kind of node |
| DT-15 | Post-run review | Mistakes become rules | DMQ-01 to DMQ-10 answered; amendments proposed through H.8 |

## XXI.2 What a production run looks like

```mermaid
sequenceDiagram
  participant O as Orchestrator
  participant S as Record store
  participant D as Delegate
  participant V as Blind verifier
  participant M as Metrics
  O->>S: write card, decomposition record, merge spec
  O->>D: brief with lease and least privilege
  loop while working
    D-->>O: heartbeat renews lease
  end
  D->>S: result envelope, trace linked
  O->>V: card and output only
  V->>S: verdict and grade
  O->>S: checkpoint after verified
  O->>M: spend, estimate error, outcome
  M-->>O: correction factors for the next estimate
```

## XXI.3 Diagrams and critical equations

**E1 Checkpoint interval (DT-02).** With checkpoint cost C and mean time between failures M, the interval that minimizes lost work plus checkpoint overhead is Young’s approximation:

```latex
\tau_{\text{opt}} \approx \sqrt{2\, C\, M}
```

In this method a natural checkpoint is each verified node; the formula says when a long atom needs internal checkpoints too.

**E2 Lease length (DT-11).** A lease of length ℓ with heartbeat period h tolerates k missed beats:

```latex
\ell = (k + 1)\, h, \qquad \ell \le \texttt{dc.delegate\_timeout}
```

**E3 Load in flight (DT-10).** By Little’s law, the average number of children in flight equals arrival rate times time in system; keeping it under the limit bounds the arrival rate:

```latex
L = \lambda\, W, \qquad L \le \texttt{dc.max\_parallel} \;\Rightarrow\; \lambda \le \frac{\texttt{dc.max\_parallel}}{W}
```

**E4 Estimate correction (DT-14).** The correction factor for a kind of node is a smoothed average of the log error, so one outlier does not swing it:

```latex
\beta_{t+1} = (1 - \eta)\, \beta_t + \eta \ln\frac{c_{\text{actual}}}{\hat c}, \qquad \hat c_{\text{next}} = \hat c_{\text{raw}}\, e^{\beta_{t+1}}
```

**E5 Realized gain (DT-13).** Whether splitting paid off is measured, not assumed:

```latex
\mathrm{Gain}_{\text{realized}} = \hat T_{\text{whole}} - T_{\text{split, actual}}, \qquad \text{ratio} = \frac{\mathrm{Gain}_{\text{realized}}}{\mathrm{Gain}_{\text{estimated}}}
```

A ratio well below 1 across runs for one kind of node means the agent over-splits that kind (DA-02).

**E6 Rework rate (DT-13).**

```latex
\mathrm{rework} = \frac{\sum_v c(v)\, \mathbb{1}[v \text{ redone}]}{\sum_v c(v)}
```

**E7 Staged promotion (DT-07).** A staged result is promoted when the integration witness passes and the canary error rate stays within its budget e\_max over n checks:

```latex
\mathrm{promote} \iff \mathrm{witness} = \mathrm{pass} \;\wedge\; \frac{\#\text{errors}}{n} \le e_{\max}
```

## XXI.4 Rules

| ID | Rule | Level | Mode | Check |
| --- | --- | --- | --- | --- |
| DC-161 | A run that uses more than one agent, or lasts longer than one session, uses DT-01 to DT-05 and DT-11. | 2 | MUST | A |
| DC-162 | Every delegated child gets least privilege (DT-09): only the access its card needs, with what is not allowed named in its brief. | 1 | MUST | R |
| DC-163 | Verifiers for grade E3 and above are set up blind (DT-12). | 2 | MUST | A |
| DC-164 | Run metrics of DT-13 are recorded for every run, and estimate correction factors (DT-14) are updated from them. | 3 | MUST | R |
| DC-165 | An agent MAY adopt a production technique not listed here when it gives the same guarantee and its record says which DT it stands in for. | 4 | MAY | R |
