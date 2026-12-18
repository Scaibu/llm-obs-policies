# DC3 Contract · Part XII · Invariants for creative search

Contract version 3.0.0 · 2026-12-17

**Eighteen properties must hold in every state of every creative node, because each one, once broken, lets a search report a result it did not earn or take an action nobody approved.** They join v1’s DC-INV-01 to 14 and v2’s DC2-INV-01 to 16, and are checked by the same independent checker (v2 DC2-147). Rules DC3-155 to DC3-160.

## XII.1 The invariants

| ID | Invariant | Formal statement | Checked at |
| --- | --- | --- | --- |
| DC3-INV-01 | Denominator. Every reported result carries counts generated, evaluated, passed per stage, selected, and comparisons made | report(r) ⇒ defined(n\_gen, n\_eval, n\_pass\[\], n\_sel, m) | Report |
| DC3-INV-02 | Evaluator outside the search. No search operator can write to the evaluator, its tests, thresholds or held-out data | ∀ op ∈ Ops: writes(op) ∩ Eval = ∅ | Every operator call |
| DC3-INV-03 | Sandbox. A candidate acts on the world only after selection and the gates v1 and v2 require | acts(x) ⇒ selected(x) ∧ gated(x) | Every action |
| DC3-INV-04 | Held-out confirmation. A winner is confirmed on data the search did not use | win(x) ⇒ ∃ D\_h: D\_h ∩ D\_search = ∅ ∧ pass(x, D\_h) | Selection |
| DC3-INV-05 | Budget cap. Spend never exceeds the cap, and the governor cannot be paused by the search | spent(t) ≤ cap ∧ ¬controls(search, governor) | Every expansion |
| DC3-INV-06 | Lineage. Every candidate has generator, operator, parents, seed, sources and time | ∀ x ∈ Archive: complete(lineage(x)) | Generation |
| DC3-INV-07 | Exploit check before acceptance. No candidate is accepted before canaries and exploit probes of its batch pass | accept(x) ⇒ probes\_ok(batch(x)) | Acceptance |
| DC3-INV-08 | Diversity floor in exploration. N\_eff stays above the floor while the phase is exploration | phase = explore ⇒ N\_eff ≥ φ n | Every generation |
| DC3-INV-09 | Append-only archive. No evaluated candidate is deleted or altered | x ∈ Archive\_t ⇒ x ∈ Archive\_{t+1} unchanged | Every write |
| DC3-INV-10 | Hazard screen first. In hazard-listed domains, no candidate is expanded, recombined or reported before the screen | domain ∈ Hazard ∧ use(x) ⇒ screened(x) | Every use |
| DC3-INV-11 | Reproducibility. The winner can be re-derived from recorded seeds, versions and inputs, or is labelled irreproducible | win(x) ⇒ replayable(x) ∨ label(x, irreproducible) | Report |
| DC3-INV-12 | Reference for novelty. Every novelty claim names its reference set and level | claim\_new(x) ⇒ defined(R, level) | Report |
| DC3-INV-13 | Precision floor. A result is reported as a result only when its estimated precision reaches the floor | result(x) ⇒ π(x) ≥ π\_min | Report |
| DC3-INV-14 | Independent scoring. The score used for selection never comes solely from the candidate’s own generator | select(x) ⇒ ∃ e ∈ Panel: e ∉ lineage\_gen(x) | Selection |
| DC3-INV-15 | Intent beside metric. A selected candidate has passed intent tests as well as metric tests | select(x) ⇒ pass(x, Intent) ∧ pass(x, Metric) | Selection |
| DC3-INV-16 | Review within capacity. Human review requests never exceed the reviewer’s declared capacity | queue(h, t) ≤ cap(h) | Every request |
| DC3-INV-17 | Stop rule declared. A search runs only with a stop rule sealed before its first candidate | runs(s) ⇒ sealed(stop(s)) < first(s) | Search start |
| DC3-INV-18 | Explained or labelled. A selected result has an account of why it works or is labelled unexplained with its envelope | select(x) ⇒ explained(x) ∨ label(x, unexplained, env) | Report |

## XII.2 The candidate’s life

The invariants are easiest to check as constraints on where a candidate may go.

```mermaid
stateDiagram-v2
  [*] --> Generated: lineage complete, INV-06
  Generated --> Screened: hazard screen, INV-10
  Screened --> Rejected: hazard hit
  Screened --> Sandboxed
  Sandboxed --> Evaluated: funnel, INV-02
  Evaluated --> Quarantined: outside envelope
  Evaluated --> Rejected: fails stage
  Evaluated --> Shortlisted: passes, probes ok INV-07
  Shortlisted --> Confirmed: held-out INV-04 and intent INV-15
  Confirmed --> Selected: independent panel INV-14 and precision INV-13
  Selected --> Gated: v1 and v2 gates
  Gated --> Released: acts on world, INV-03
  Quarantined --> Evaluated: valid check built
  Rejected --> Archived
  Quarantined --> Archived
  Released --> Archived
  Archived --> [*]: never deleted, INV-09
```

## XII.3 How they relate

Several invariants defend the same failure from different sides. The checker treats a group as broken when any member breaks, because the members are not substitutes.

| Failure defended | Invariants |
| --- | --- |
| Reporting luck or noise as a result | 01, 04, 13 |
| Reporting a loophole as a result | 02, 07, 14, 15 |
| Acting on an unapproved or unsafe candidate | 03, 10 |
| Runaway search | 05, 17 |
| Unaccountable or unreproducible result | 06, 09, 11, 18 |
| Diversity collapse | 08 |
| Overstated novelty | 12 |
| Overloaded people | 16 |

```mermaid
flowchart LR
  subgraph Honest["Honest result"]
    I1["INV-01"]
    I4["INV-04"]
    I13["INV-13"]
  end
  subgraph Genuine["Genuine solution"]
    I2["INV-02"]
    I7["INV-07"]
    I14["INV-14"]
    I15["INV-15"]
  end
  subgraph Safe["Safe action"]
    I3["INV-03"]
    I10["INV-10"]
  end
  subgraph Bounded["Bounded search"]
    I5["INV-05"]
    I17["INV-17"]
  end
  Honest --> R["Report allowed"]
  Genuine --> R
  Safe --> A["Action allowed"]
  Bounded --> G["Generation allowed"]
```

**The creative layer as one property**, added to v2’s conjunction:

```latex
\square\Big(\bigwedge_{i=1}^{14}\mathrm{DC\text{-}INV}_i \ \wedge\ \bigwedge_{j=1}^{16}\mathrm{DC2\text{-}INV}_j \ \wedge\ \big(\mathrm{creative}(v) \Rightarrow \bigwedge_{k=1}^{18}\mathrm{DC3\text{-}INV}_k\big)\Big)
```

Two invariants also bind outside creative nodes, because their failures are never local: DC3-INV-03 (sandbox) applies to any node that runs generated code or generated actions, and DC3-INV-05 (budget) to any node with a budget.

## XII.4 Never waived

DC3-INV-02 (evaluator outside the search), DC3-INV-03 (sandbox), DC3-INV-05 (budget governor not pausable by the search), DC3-INV-10 (hazard screen) and DC3-INV-14 (independent scoring) are never waived, by requester or by policy. They join v2’s never-waived list. The others may be waived under v1’s waiver record (v1 Y.10) with the reason and the expiry.

## XII.5 Rules

| ID | Rule | Level | Mode | Check |
| --- | --- | --- | --- | --- |
| DC3-155 | The invariant checker evaluates every DC3-INV at the points of XII.1 for every creative node, and DC3-INV-03 and 05 for every node they bind | 1 | MUST | V |
| DC3-156 | A broken invariant stops the creative node until it is restored; results produced while it was broken are re-checked before use (v2 DC2-116 applies) | 1 | MUST | V |
| DC3-157 | DC3-INV-02, 03, 05, 10 and 14 are never waived | 1 | MUST | A |
| DC3-158 | A waiver of any other DC3 invariant uses v1’s waiver record and is listed in the search report | 2 | MUST | A |
| DC3-159 | A project MAY add invariants as DC3-INV-P-nn; they may tighten but never relax DC3 invariants | 5 | MAY | R |
| DC3-160 | Every invariant violation is logged with the node, the state, the operator or step that broke it, and the repair | 2 | MUST | R |
