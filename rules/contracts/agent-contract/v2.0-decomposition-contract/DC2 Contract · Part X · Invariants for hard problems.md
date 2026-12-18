# DC2 Contract · Part X · Invariants for hard problems

Dec 17, 2026 · @Chief

**Sixteen properties hold at every state transition of a hard node, alongside v1’s fourteen; a broken one stops the node, not just the report.** They turn the guards of Parts III to IX into facts a checker can test on the record. Invariants DC2-INV-01 to DC2-INV-16. Rules DC2-115 to DC2-120. Part of the Decomposition Contract v2.0.

Version 1’s invariants (DC-INV-01 to 14, Part XVII) remain in force on every node. The invariants here apply to hard nodes unless the table says all nodes.

## X.1 The invariants

| ID | Invariant | Formal statement | Checked at | When broken |
| --- | --- | --- | --- | --- |
| DC2-INV-01 | The hard flag matches the current card (all nodes) | hard(v) ⇔ H(v) ≥ 1 on current inputs | Every rescore; before split | Rescore; apply hard-layer guards |
| DC2-INV-02 | No critical decision without a closed gate; no R3 step without the requester’s approval | executed(d) ∧ D(d) > θ ⇒ gate(d) = closed; R3(d) ⇒ approval(d) recorded | Before the step executes | Block the step; open the gate |
| DC2-INV-03 | Beliefs rest on the ledger only | support(belief) ⊆ {ledger entries graded E2+} ∪ {prior} | Every belief update | Recompute from ledger; discard echo |
| DC2-INV-04 | Enough live hypotheses until tests eliminate them | open(q) ⇒ \|live(q)\| ≥ min(k, \|candidates\|), each removal has a test | Every elimination | Restore the hypothesis; run a test |
| DC2-INV-05 | Confidence rises only with evidence | cₜ₊₁ > cₜ ⇒ ∃ new ledger entry in (t, t+1\] | Every stated confidence | Revert to last supported value |
| DC2-INV-06 | Every bottleneck has a time-box and a fallback | B(v) > θ\_B ⇒ timebox(v) ∧ fallback(v) | Schedule commit; replan | Set both before work continues |
| DC2-INV-07 | Shared resources are not saturated | ∀ r: ρ(r) ≤ ρ\_max | Every scheduling decision | Batch, prioritise or add capacity |
| DC2-INV-08 | A hard merge is a node, and its order is declared where it matters | hardmerge(m) ⇒ card(m) ∧ budget(m); δ\_assoc > 0 ∨ δ\_comm > 0 ⇒ order(m) declared | Split; before merge | Plan the merge node; declare order |
| DC2-INV-09 | Every feedback loop is damped or broken | ∀ loops L: ∏ gains < g\_max ∨ breaker(L) | Plan commit; loop creation | Add damping, rate limit or breaker |
| DC2-INV-10 | Cascades cannot spread unchecked | R < R\_max ∨ firebreaks on the top-degree seams recorded | Plan commit; after adding a hub | Add firebreaks |
| DC2-INV-11 | Hard results carry their sensitivity | result(v) ⇒ (perturbation set, output range) recorded | Before verification | Run perturbations |
| DC2-INV-12 | Accidental decisions are declared (all nodes) | every default, tie-break, rounding, ordering, seed that can change a result is declared and deterministic | Before verification | Declare and rerun |
| DC2-INV-13 | No optimised metric is the sole evidence of the goal | optimised(m) ⇒ ∃ acceptance test t with t ⊥ m | Acceptance tests written; before verification | Add an independent goal check |
| DC2-INV-14 | No path to ruin without approval (all nodes) | P(ruin \| plan) > 0 ⇒ approval recorded for that step | Plan commit; before the step | Block the step; escalate |
| DC2-INV-15 | Quantitative results respect their bounds | value ∈ \[lower, upper\] ∨ explanation recorded | Before verification | Hold the result; explain |
| DC2-INV-16 | Reasoning does not loop without evidence | consecutive empty passes on q ≤ dc2.max\_passes\_without\_evidence | Every pass | Stop; gather, re-solve or report open |

## X.2 How the invariants relate

Some invariants protect others. DC2-INV-03 (ledger only) makes DC2-INV-05 (confidence with evidence) checkable; DC2-INV-12 (declared accidents) makes DC2-INV-11 (sensitivity) honest, because an undeclared seed hides spread; DC2-INV-09 (damped loops) and DC2-INV-10 (cascade threshold) together keep a local error local; DC2-INV-02 (gates) and DC2-INV-14 (ruin) together keep the worst outcomes in the requester’s hands. Breaking a protecting invariant voids the check of what it protects until both are restored.

```mermaid
flowchart LR
  I03["INV-03 ledger only"] --> I05["INV-05 confidence with evidence"]
  I03 --> I16["INV-16 no empty loops"]
  I04["INV-04 live hypotheses"] --> I05
  I12["INV-12 declared accidents"] --> I11["INV-11 sensitivity stated"]
  I09["INV-09 damped loops"] --> L["Local errors stay local"]
  I10["INV-10 cascade threshold"] --> L
  I02["INV-02 gates"] --> W["Worst outcomes stay with the requester"]
  I14["INV-14 no ruin path"] --> W
  I06["INV-06 time-box and fallback"] --> S["Schedule cannot be held hostage"]
  I07["INV-07 no saturated resource"] --> S
```

## X.3 Where they are checked

```mermaid
sequenceDiagram
  participant A as Agent
  participant C as Invariant checker
  participant R as Record
  A->>R: state transition (score, split, decide, pass, merge, verify)
  R->>C: changed entries
  C->>C: evaluate DC-INV and DC2-INV that the transition touches
  alt all hold
    C-->>A: proceed
  else one broken
    C-->>A: stop the node, name the invariant and the action from X.1
    C->>R: violation entry
  end
```

## X.4 Diagrams and critical equations

**E1 One conjunction.** The invariants of both versions form one safety property over the run: in every reachable state s, every invariant holds. A transition is allowed only if it keeps the conjunction true:

```latex
\mathrm{Inv}(s) = \bigwedge_{i=1}^{14} \mathrm{DC\text{-}INV}_i(s) \ \wedge\ \bigwedge_{j=1}^{16} \mathrm{DC2\text{-}INV}_j(s), \qquad \square\,\mathrm{Inv}, \qquad s \to s' \text{ allowed} \iff \mathrm{Inv}(s')
```

**E2 How often to check a running process.** Where a process runs between transitions (a long solve, a negotiation, a watch), violations arise at rate ν, each costs d per unit time while undetected, and a check costs c. Checking every Δ costs c/Δ per unit time in checks and about ν d Δ/2 in damage; the sum is least at:

```latex
\mathrm{cost}(\Delta) = \frac{c}{\Delta} + \frac{\nu\, d\, \Delta}{2}, \qquad \Delta^{*} = \sqrt{\frac{2c}{\nu\, d}}
```

**E3 Confidence follows the ledger (DC2-INV-03, 05).** With 𝓛ₜ the ledger at t and cₜ the stated confidence, confidence is a function of the ledger and prior only, so it cannot change while the ledger does not:

```latex
c_t = \Phi(\pi_0, \mathcal{L}_t) \ \Longrightarrow\ \big(\mathcal{L}_{t+1} = \mathcal{L}_t \Rightarrow c_{t+1} = c_t\big)
```

**E4 Loops are damped (DC2-INV-09).** For a loop linearised around its operating point with loop Jacobian J, the loop is stable when the spectral radius is below one; the product of gain magnitudes bounds the spectral radius from above:

```latex
\rho(J_{\mathrm{loop}}) \le \|J_{\mathrm{loop}}\| \le \prod_{i \in \mathrm{loop}} \|J_i\| < g_{\max} \le 1
```

**E5 Cascades are sub-critical (DC2-INV-10).** With per-edge spread probability p after firebreaks and the degree moments of the plan graph:

```latex
R = p\,\frac{\langle k^2 \rangle - \langle k \rangle}{\langle k \rangle} < R_{\max} < 1
```

**E6 No ruin without approval (DC2-INV-14).** With the plan as an absorbing chain (MA2.5) and ℛ the set of ruin states:

```latex
\sum_{r \in \mathcal{R}} B_{s_0, r} > 0 \ \Longrightarrow\ \forall \text{ steps } a \text{ on a path to } \mathcal{R}: \mathrm{approval}(a)
```

## X.5 Rules

| ID | Rule | Level | Mode | Check |
| --- | --- | --- | --- | --- |
| DC2-115 | Every DC2 invariant holds at every state transition that X.1 lists, alongside every DC invariant, and the checker evaluates them at those transitions (E1) | 1 | MUST | V |
| DC2-116 | A broken invariant stops the affected node until the action in X.1 restores it. Work never continues on a promise to fix it later | 1 | MUST | V |
| DC2-117 | DC2-INV-02, 03, 05, 13 and 14 are checked by a component other than the agent solving the node | 2 | MUST | V |
| DC2-118 | For a process that runs between transitions, the invariant check interval is set by E2 and recorded | 3 | MUST | R |
| DC2-119 | DC2-INV-02, 03, 13 and 14 are never waived. Any other DC2 invariant is waived only under v1’s waiver rules, with a compensating check and an expiry | 1 | MUST | A |
| DC2-120 | A project MAY add its own invariants with IDs DC2-INV-P-nn, each with a formal statement, a check point and an action | 5 | MAY | R |
