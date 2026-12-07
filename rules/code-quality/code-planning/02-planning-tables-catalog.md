# Planning Tables Catalog

> Every planning artifact in this handbook is a table. This chapter gathers all of them in one place. For each table you get its purpose, the phase where it's used, a column template, its **governing equation**, its **completeness check** (when it's finished), and its most common failure.

---

## 0. Summary

| # | Table | Phase | Completeness equation |
|---|---|---|---|
| 1 | Decision log | 1 | Every operator/branch traces to a row |
| 2 | Edge-case partition grid | 2 | $\bigcup_k P_{ik} = D_i$, $P_{ik} \cap P_{il} = \emptyset$ |
| 3 | Example (oracle) table | 2 | Each-choice coverage: rows $\ge \max_i \lvert P_i\rvert$ |
| 4 | State inventory | 5 | Every variable has meaning, range, mutator |
| 5 | Invariant table | 6 | Init, Maint (every branch), Term, Variant all proven |
| 6 | Trace table | 8 | Rows $= V_0 + 2$; invariant ✓ on every row |
| 7 | Line-cost table | 9 | $T(n) = \sum c_i t_i$, every $t_i$ bounded |
| 8 | Truth table | 6 | $2^n$ (or $\prod d_i$) rows |
| 9 | Karnaugh map | 6 | Every 1-cell covered by a maximal group |
| 10 | Decision table | 6 | $\sum_r \mathrm{cov}(r) = R_C$; consistent |
| 11 | Decision-tree cost table | 7 | $\sum p_\ell = 1$; $E[\text{cost}]$ minimised |
| 12 | State-transition table | 4–6 | All $\lvert S\rvert \cdot \lvert \Sigma\rvert$ cells filled |
| 13 | DP specification table | 4–5 | All 9 fields filled |
| 14 | DP fill table | 8 | Fill order is a topological order |
| 15 | Complexity comparison table | 4 | Every candidate has every column |
| 16 | Selection decision matrix | 4 | $\sum w_i = 1$; sensitivity checked |
| 17 | Aggregation algebra table | 4–5 | Assoc / comm / idem / inverse classified |
| 18 | Traceability matrix | 8 | Coverage $= 1$ |
| 19 | Failure-mode table (FMEA) | 10 | Every mode with RPN above threshold has a mitigation |

---

## 1. Decision log

**Purpose:** turn every ambiguity in the spec into an explicit decision.

| # | Question | Options | Decision | Rationale | Consequence in code |
|---|---|---|---|---|---|
| D1 | | | | | |

**Equation (traceability):**

$$\text{trace ratio} = \frac{\lvert\{\text{operators and branches traced to a } D_k\}\rvert}{\lvert\{\text{operators and branches}\}\rvert} = 1$$

**Common failure:** the decision is made implicitly in code (for example, `<` vs `<=`) and never recorded.

---

## 2. Edge-case partition grid

**Purpose:** split every input dimension into equivalence classes, so that one test per class is representative.

| Dimension $i$ | Class $P_{i1}$ | Class $P_{i2}$ | … | Boundaries |
|---|---|---|---|---|
| size $n$ | 0 | 1 | many | 0, 1, max |

**Partition equations (per dimension):**

$$\bigcup_{k} P_{ik} = D_i \qquad P_{ik} \cap P_{il} = \emptyset \;\; (k \ne l)$$

**Test counts:**

| Strategy | Count |
|---|---|
| Weak (each class once) | $\max_i \lvert P_i\rvert$ |
| Strong (all combinations) | $\prod_i \lvert P_i\rvert$ |
| Boundary value, normal ($m$ variables) | $4m + 1$ |
| Boundary value, robust | $6m + 1$ |
| Worst-case boundary | $5^m$ |
| Robust worst-case | $7^m$ |

**Boundary points for a range $[a, b]$:** $a-1,\ a,\ a+1,\ \text{nominal},\ b-1,\ b,\ b+1$.

---

## 3. Example (oracle) table

**Purpose:** fix the expected outputs by hand **before** designing the algorithm.

| # | Input | Expected output | Classes exercised | Decision(s) exercised | Pass? |
|---|---|---|---|---|---|
| E1 | | | | | |

**Completeness:**

$$\forall i, k : \exists \text{ row exercising } P_{ik} \qquad \forall D_k : \exists \text{ row exercising } D_k$$

**Common failure:** expected values are computed by running the code. The oracle must be independent of the code.

---

## 4. State inventory

**Purpose:** declare everything the algorithm remembers.

| Variable | Type | Meaning (one sentence) | Valid range / invariant | Initialised | Mutated by | Aliases? |
|---|---|---|---|---|---|---|

**State-space size:**

$$\lvert \text{State}\rvert = \prod_v \lvert \mathrm{dom}(v)\rvert$$

**Check:** each extra boolean flag doubles $\lvert\text{State}\rvert$. If the meaning needs "and", split the variable.

---

## 5. Invariant table

**Purpose:** state and discharge the loop's proof obligations.

| Part | Statement | Init proof | Maintenance (case 1) | Maintenance (case 2) | Used at termination for |
|---|---|---|---|---|---|
| (a) | | | | | |
| Guard $B$ | | | | | |
| Variant $V$ | | $V_0 =$ | $\Delta V \le -1$ | $\Delta V \le -1$ | bound |

**Equations:**

$$Pre \Rightarrow I \qquad \{I \wedge B\}\,S\,\{I\} \qquad I \wedge \neg B \Rightarrow Post$$

$$I \wedge B \Rightarrow V > 0 \qquad \{I \wedge B \wedge V = v\}\,S\,\{V < v\} \qquad \#\text{iter} \le V_0$$

**Completeness:** one maintenance column per branch of the loop body (case analysis, [Logic and Truth Tables](../02-logic-and-decisions/01-logic-and-truth-tables.md) §3).

---

## 6. Trace table (desk check)

**Purpose:** execute the plan by hand on the example table's hardest rows.

| Step | Guard / branch | $v_1$ | $v_2$ | … | Invariant holds? | Variant $V$ |
|---|---|---|---|---|---|---|
| init | — | | | | ✓ | $V_0$ |
| iter 1 | | | | | | |
| end | $\neg B$ | | | | ✓ | 0 |

**Equations:**

$$\text{rows} = V_0 + 2 \qquad V_{\text{row } k+1} < V_{\text{row } k}$$

**Check:** the final row equals the oracle's expected output (table 3).

---

## 7. Line-cost table

**Purpose:** derive $T(n)$ line by line.

| Line | Statement | Cost $c_i$ | Times $t_i$ (best) | Times $t_i$ (worst) |
|---|---|---|---|---|

**Equation:**

$$T(n) = \sum_i c_i\, t_i$$

**Times rules:**

- a loop header runs $(\text{iterations} + 1)$ times;
- a nested loop with a dependent bound gives $\sum_i (\text{inner count})$;
- a data-dependent branch gets a symbol ($k$, $t_j$) that is bounded later.

---

## 8. Truth table

**Purpose:** define a condition's meaning on every input combination.

| $c_1$ | $c_2$ | … | $c_n$ | $f$ | Possible? |
|---|---|---|---|---|---|

**Equations:**

$$\text{rows} = 2^n \;\text{(binary)}, \qquad 3^n \;\text{(with unknown/NULL)}, \qquad \prod_i d_i \;\text{(general)}$$

$$f = \bigvee_{m : f(m) = 1} \text{minterm}_m$$

**Checks:**

- a column that's all 1s is a tautology (the test can be removed);
- a column that's all 0s is a contradiction (the branch is dead).

---

## 9. Karnaugh map

**Purpose:** minimise a condition of 2–4 variables.

| $ab \backslash cd$ | 00 | 01 | 11 | 10 |
|---|---|---|---|---|
| 00 | | | | |
| 01 | | | | |
| 11 | | | | |
| 10 | | | | |

**Equations:**

$$\text{group size} = 2^k \;\Rightarrow\; \text{literals} = n - k$$

**Completeness:** every 1-cell is in at least one group, every group is as large as possible, and the number of groups is minimal.

---

## 10. Decision table

**Purpose:** assign an action to every combination of conditions.

| | $r_1$ | $r_2$ | … |
|---|---|---|---|
| $c_1$ | | | |
| $c_2$ | | | |
| Action $a_1$ | | | |
| $\mathrm{cov}(r)$ | | | |

**Equations:**

$$R = \prod_i \lvert D_i\rvert \qquad \mathrm{cov}(r) = \prod_{i \in \Delta(r)} \lvert D_i\rvert \qquad \sum_r \mathrm{cov}(r) = R_C$$

$$\mathrm{overlap}(r_k, r_l) \Rightarrow \mathrm{act}(r_k) = \mathrm{act}(r_l) \qquad a_j = \bigvee_{r \,:\, X_{jr}} r$$

**Checks:**

- hit policy stated;
- impossible rows labelled;
- no two rules satisfy the merge rule (the table is minimal).

---

## 11. Decision-tree cost table

**Purpose:** choose the order of tests.

| Leaf | Path (tests) | $p_\ell$ | Path cost $\sum c_t$ | $p_\ell \times$ cost |
|---|---|---|---|---|
| **Total** | | $1.0$ | | $E[\text{cost}]$ |

**Equations:**

$$E[\text{cost}] = \sum_\ell p_\ell \sum_{t \in \text{path}(\ell)} c_t \qquad E[d] \ge H(p) \qquad d_{\text{worst}} \ge \lceil \lg L\rceil$$

**Check:** fill one cost table per candidate order, and pick the minimum that respects the dependencies.

---

## 12. State-transition table (finite-state machine)

**Purpose:** plan any logic with **memory across events**: protocols, lifecycles, leases, parsers, retries.

### 12.1 Template (Mealy machine: next state / output)

| State \ Event | $e_1$ | $e_2$ | … |
|---|---|---|---|
| $s_1$ | $s' \,/\, o$ | | |
| $s_2$ | | | |

### 12.2 Equations

**Transition and output functions:**

$$\delta : S \times \Sigma \to S \qquad \lambda : S \times \Sigma \to O$$

**Cells to fill (completeness):**

$$\lvert S\rvert \cdot \lvert \Sigma\rvert \quad \text{(every cell: a next state, or an explicit "error/ignore")}$$

**Reachable states (fixpoint):**

$$R_0 = \{s_0\}, \qquad R_{k+1} = R_k \cup \{\delta(s, e) : s \in R_k,\ e \in \Sigma\}, \qquad R = R_{\lvert S\rvert}$$

States in $S \setminus R$ are dead design and should be removed or explained.

**Composition (state explosion):** running machines $M_1$ and $M_2$ together gives

$$\lvert S_{1 \times 2}\rvert = \lvert S_1\rvert \cdot \lvert S_2\rvert$$

**Equivalence (minimisation):** states $s, t$ are equivalent iff for every event sequence $w$, $\lambda^*(s, w) = \lambda^*(t, w)$. Hopcroft's algorithm merges all equivalent states in $O(\lvert\Sigma\rvert\, n \lg n)$.

### 12.3 Worked example: lease lifecycle

$\lvert S\rvert = 3$, $\lvert \Sigma\rvert = 3$, so 9 cells.

| State \ Event | acquire | release | ttl_elapsed |
|---|---|---|---|
| **Free** | Held / grant | Free / error: not-held | Free / – |
| **Held** | Held / reject | Free / ok | Expired / notify |
| **Expired** | Held / grant | Expired / error: late-release | Expired / – |

| Check | Result |
|---|---|
| Cells filled | 9 / 9 ✓ |
| Reachable from Free | {Free, Held, Expired} ✓ |
| Equivalent states | Free and Expired agree on acquire and ttl_elapsed but differ on the **output** for release, so they're distinct. If the outputs were the same, they would merge, and the "late release" diagnostic would be lost. |
| Per-state invariant | Held ⇒ an owner is set; Free/Expired ⇒ no owner may write |

**Common failure:** blank cells. Every blank cell is an unhandled event, which typically shows up in production as a race.

---

## 13. DP specification table

**Purpose:** design a DP before writing its recurrence code.

| Field | Content |
|---|---|
| Cell meaning | $T[\cdot] = $ … (one sentence) |
| Dimensions | ranges |
| Recurrence | $T[s] = \bigoplus_{c} (\mathrm{cost}(c) \otimes T[\mathrm{prev}(s,c)])$ |
| Base cases | |
| Fill order | |
| Answer cell | |
| Reconstruction | choice table $C[s]$ |
| Time | $\#\text{states} \times \text{transition}$ |
| Space | $\#\text{states}$, or rolling rows |

**Check:** the fill order is a topological order of the dependency DAG, and every dependency chain ends in a base case.

---

## 14. DP fill table

**Purpose:** desk-check a DP on a small input (the DP equivalent of a trace table).

| $i \backslash j$ | 0 | 1 | … | $m$ |
|---|---|---|---|---|
| 0 | base | base | | |
| 1 | base | value + arrow | | |

**Checks:**

- every cell is computed only from cells already filled;
- the answer cell matches the oracle;
- following the arrows back from the answer cell reconstructs a valid solution.

---

## 15. Complexity comparison table

**Purpose:** compare candidate algorithms on the same columns.

| Candidate | Best | Average | Worst | Extra space | Stable | In-place | Online | Preconditions |
|---|---|---|---|---|---|---|---|---|

**Filter equation:** discard candidate $a$ if $T_{\text{worst}}(a, n_{\max}) > B$ or $\text{space}(a, n_{\max}) > M$.

---

## 16. Selection decision matrix

**Purpose:** break ties among the candidates that survive the filter.

| Criterion | Weight $w_i$ | Cand. A | Cand. B | Cand. C |
|---|---|---|---|---|
| **Score** | $\sum w_i = 1$ | $S(A)$ | $S(B)$ | $S(C)$ |

**Equations:**

$$S(a) = \sum_i w_i\, s_i(a)$$

$$\Delta\text{gap}_{ab} = \Delta \big[(s_i(a) - s_i(b)) - (s_j(a) - s_j(b))\big] \quad \text{(effect of moving weight } \Delta \text{ from } j \text{ to } i\text{)}$$

**Check:** re-run with the uncertain weights perturbed. If the winner flips, resolve the underlying requirement first.

---

## 17. Aggregation algebra table

**Purpose:** decide what can be parallelised, retried, and windowed.

| Aggregation | Associative | Commutative | Identity | Idempotent | Inverse | Class | Partial state |
|---|---|---|---|---|---|---|---|
| sum | ✓ | ✓ | 0 | ✗ | ✓ | distributive | value |
| max | ✓ | ✓ | $-\infty$ | ✓ | ✗ | distributive | value |
| avg | via $(\Sigma, n)$ | ✓ | $(0,0)$ | ✗ | ✓ | algebraic | $(\Sigma x, n)$ |
| median | ✗ | — | — | — | — | holistic | data or sketch |

**Capability rules:**

| Needs | Required properties |
|---|---|
| Parallel / partial aggregation | Associative + identity |
| Out-of-order input | + Commutative |
| Retry-safe (at-least-once) | + Idempotent, or deduplicate upstream |
| $O(1)$ sliding window | + Inverse |

---

## 18. Traceability matrix

**Purpose:** prove that every requirement, decision and decision-table rule has a test.

| Requirement / rule | T1 | T2 | T3 | … | Covered? |
|---|---|---|---|---|---|
| $O_1$ disjoint | ✓ | | ✓ | | ✓ |
| Rule R2 | | ✓ | | | ✓ |

**Equation:**

$$\text{coverage} = \frac{\lvert\{r \in \text{Req} : \exists t,\ t \text{ covers } r\}\rvert}{\lvert \text{Req}\rvert} = 1$$

**Check:** rows include all spec conditions ($O_k$), decisions ($D_k$), decision-table rules ($R_k$), and FSM cells.

---

## 19. Failure-mode table (FMEA)

**Purpose:** rank what can go wrong, and mitigate the most important risks first.

| Failure mode | Cause | Effect | Severity $S$ (1–10) | Occurrence $O$ (1–10) | Detection $D$ (1–10, 10 = hardest to detect) | RPN | Mitigation |
|---|---|---|---|---|---|---|---|

**Equation:**

$$\mathrm{RPN} = S \times O \times D \qquad (1 \le \mathrm{RPN} \le 1000)$$

### 19.1 Worked example

| Failure mode | $S$ | $O$ | $D$ | RPN | Mitigation |
|---|---|---|---|---|---|
| Containment case loses data (`end = next.end`) | 9 | 4 | 6 | 216 | Derive `max` from the invariant; example E6 |
| Final interval not appended | 8 | 5 | 3 | 120 | Termination obligation; trace table |
| Input mutated through alias | 6 | 6 | 7 | 252 | Decision D5; copy or document |
| Comparator not a strict weak order | 7 | 2 | 8 | 112 | Comparator axiom check ([Discrete Mathematics for Planning](../03-mathematics/02-discrete-mathematics.md) §2.6) |

**Check:** sort by RPN in descending order. Every row above the agreed threshold must have a mitigation **and** a traceability-matrix test. Also treat any row with $S \ge 9$ as mandatory, regardless of its RPN.
