# DC Contract · Part XVII · Invariants

Dec 17, 2026 · @Chief

An invariant is a statement about the whole run that is true before the run starts, after every step, and at the end. Rules say what an agent does; invariants say what must never be false, whoever did what. A verifier or auditor checks them without knowing how the run unfolded. Invariant IDs are DC-INV-01 to DC-INV-14. Rule IDs are DC-145 to DC-149. A broken invariant is a level 1 or level 2 failure under H-02 and stops merge and deploy.

## XVII.1 The invariants

| ID | Invariant | When checked | Signal when broken | Level |
| --- | --- | --- | --- | --- |
| DC-INV-01 | Every node has exactly one card and exactly one owner. | Card written; delegation | Two cards or no owner for one id | 2 |
| DC-INV-02 | Every goal and constraint item of a decomposed node is owned by exactly one child (coverage defect 0, MA.3). | Before scheduling | Item with no owner or two owners | 2 |
| DC-INV-03 | The dependency graph is acyclic whenever a schedule is computed. | Before scheduling; after re-planning | Topological sort fails | 2 |
| DC-INV-04 | No unverified child is merged. | Merge | Merge input with status other than verified | 1 |
| DC-INV-05 | No stub is merged. | Merge | Merge input marked stub | 1 |
| DC-INV-06 | Budgets are conserved: children’s budgets plus the merge reserve never exceed the parent’s (MA.6). | Decomposition; re-planning | Sum exceeds parent budget | 2 |
| DC-INV-07 | Depth never exceeds dc.max\_depth and delegation depth never exceeds dc.max\_delegation\_depth. | Card written; delegation | Card with depth past the limit | 2 |
| DC-INV-08 | No claim’s grade exceeds the lowest grade of its premises (X.8 E2). | Ledger write | Derived claim graded above a premise | 2 |
| DC-INV-09 | Checks or sources that share a likely cause of error count as one when independence is claimed (MA.4). | Verification; report | Agreement claimed from correlated checks | 2 |
| DC-INV-10 | A tainted result is never marked verified, and anything merged from it is tainted too. | Backtrack; merge | Verified flag on a node in the taint set | 1 |
| DC-INV-11 | Producer and receiver of every interface edge agree on its major version. | Schedule; merge | Version mismatch at the seam | 2 |
| DC-INV-12 | The run’s termination measure never increases (MM.2). | Every step | Measure higher than at the last step | 2 |
| DC-INV-13 | No two delegates work at the same time on problems with the same identity key (IX.7). | Delegation | Two open briefs with one key | 2 |
| DC-INV-14 | Acceptance tests for an atom exist before its first solving step, and none is weakened without a recorded reason and review. | Solving; verification | Test written after the step it judges, or changed silently | 2 |

## XVII.2 How invariants are checked

An invariant is checked by reading records, never by trusting the agent that wrote them. Each check is a predicate over the records of XIII. A run that cannot produce the records needed for a check is treated as if the invariant were broken.

```mermaid
flowchart LR
  Step[Any step of the run] --> Rec[Records written, XIII]
  Rec --> Chk[Invariant checker reads records]
  Chk -->|all hold| Go[Step accepted]
  Chk -->|one broken| Stop[Run halts at this step]
  Stop --> Lvl{Level of the invariant}
  Lvl -->|1| Esc[Escalate to the owner; no waiver possible]
  Lvl -->|2| Fix[Return to the last state where it held, VIII.2]
```

## XVII.3 Why each invariant exists

- **01 and 13** stop duplicate work and orphaned work, the two ways a multi-agent run wastes most.
- **02** is the formal version of “nothing forgotten, nothing done twice”.
- **03** is the condition under which a schedule exists at all (MM.3).
- **04, 05 and 10** keep unproven work out of the result. Without them, one failed child can pass silently into the final answer.
- **06 and 07** make the run finite and affordable.
- **08 and 09** keep stated confidence honest: no conclusion is stronger than its weakest support, and the same blind spot counted twice is still one blind spot.
- **11** prevents the most common integration failure: two sides that agree on a name but not a meaning.
- **12** makes termination checkable from outside.
- **14** keeps the agent from grading its own homework after seeing the answer.

## XVII.4 Diagrams and critical equations

**Where in the lifecycle each invariant bites.**

```mermaid
stateDiagram-v2
  [*] --> carded: INV-01, INV-07
  carded --> decomposed: INV-02, INV-06
  decomposed --> scheduled: INV-03, INV-11, INV-13
  scheduled --> solving: INV-14
  solving --> verified: INV-08, INV-09
  verified --> merged: INV-04, INV-05, INV-10, INV-11
  merged --> done
  solving --> failed
  failed --> backtracked: INV-10, INV-12
  backtracked --> carded
```

**E1 The run’s invariant is a conjunction.** Write each invariant as a predicate on the run state σ:

```latex
\mathrm{Inv}(\sigma) = \bigwedge_{j=1}^{14} \mathrm{INV}_j(\sigma)
```

**E2 Inductive invariant.** An invariant holds throughout a run when it holds at the start and every allowed step preserves it:

```latex
\mathrm{Inv}(\sigma_0) \;\wedge\; \forall \sigma, \sigma': \big(\mathrm{Inv}(\sigma) \wedge \sigma \to \sigma'\big) \Rightarrow \mathrm{Inv}(\sigma') \quad\Longrightarrow\quad \square\, \mathrm{Inv}
```

The checker in XVII.2 enforces the second half by rejecting any step that would break Inv.

**E3 INV-02 as an equation.** With U the parent’s items and own the ownership map:

```latex
\forall u \in U: \; |\{ i : u \in U_i \}| = 1
```

**E4 INV-04, INV-05 and INV-10 together.**

```latex
\mathrm{merged}(v) \Rightarrow \mathrm{verified}(v) \wedge \neg\mathrm{stub}(v) \wedge v \notin \mathrm{Taint}
```

**E5 INV-08.**

```latex
\forall c: \; g(c) \le \min_{p \in \mathrm{prem}(c)} g(p)
```

**E6 INV-12.**

```latex
\forall \text{ steps } \sigma \to \sigma': \; \mu(\sigma') \le_{\text{lex}} \mu(\sigma), \text{ strictly unless the step returns}
```

## XVII.5 Rules

| ID | Rule | Level | Mode | Check |
| --- | --- | --- | --- | --- |
| DC-145 | Every invariant of XVII.1 is checked at the points listed, by reading records, before the step is accepted. | 1 | MUST | V |
| DC-146 | A broken invariant halts the run at that step; a level 1 invariant is escalated to the owner and is never waived. | 1 | MUST | A |
| DC-147 | A run that cannot produce the records needed to check an invariant is treated as having broken it. | 2 | MUST | A |
| DC-148 | A new invariant may be added by amendment (H.8); an existing one is never removed or weakened in a minor version. | 3 | MUST | A |
| DC-149 | A subject contract may add stricter invariants for its own subject; the stricter one applies. | 3 | MAY | A |
