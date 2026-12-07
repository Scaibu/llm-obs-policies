# Decision Tables

> A decision table is the *what* of branching logic: every combination of conditions and the action for each. Completeness and consistency become **arithmetic checks**, not code review opinions. Plan the table first; the decision tree ([Decision Trees](03-decision-trees.md)) and the code come after.

---

## 1. Anatomy

| Region | Rows | Content |
|---|---|---|
| **Condition stub** | one per condition $c_i$ | Condition names |
| **Condition entries** | same rows | Values per rule: Y / N / value / – (don't care) |
| **Action stub** | one per action $a_j$ | Action names |
| **Action entries** | same rows | X (perform), or an order number 1, 2, … if actions are sequenced |
| **Rules** | columns $r_1, r_2, \dots$ | One complete case each |

Each rule is a conjunction (one DNF term from [Logic and Truth Tables](01-logic-and-truth-tables.md)):

$$r_k \equiv \bigwedge_{i \,:\, e_{ik} \ne \text{–}} (c_i = e_{ik})$$

Each action is the disjunction of the rules that fire it:

$$a_j \equiv \bigvee_{k \,:\, X_{jk}} r_k$$

---

## 2. Table types

| Type | Condition entries | Full rule count | Example |
|---|---|---|---|
| Limited entry | Y / N | $2^n$ | valid?, duplicate? |
| Extended entry | values from finite domains $D_i$ | $\prod_i \lvert D_i\rvert$ | tier ∈ {free, pro, ent} |
| Mixed entry | some binary, some extended | $2^{b} \prod_{i \in \text{ext}} \lvert D_i\rvert$ | |
| With "else" rule | explicit rules + catch-all | — | Use only with documented first-match semantics |

**Numeric conditions** must be turned into a finite domain first by partitioning. For example, `amount` becomes $\{<100,\ 100\text{–}999,\ \ge 1000\}$, so $\lvert D\rvert = 3$. Boundary values are then tested separately ([Planning Tables Catalog](../01-foundations/02-planning-tables-catalog.md) §3).

---

## 3. The core equations

### 3.1 Size of the full table

$$R = \prod_{i=1}^{n} \lvert D_i\rvert \qquad \text{(limited entry: } R = 2^n\text{)}$$

### 3.2 Coverage of a reduced rule

A rule with dashes in the conditions $i \in \Delta(r)$ covers

$$\mathrm{cov}(r) = \prod_{i \in \Delta(r)} \lvert D_i\rvert \qquad \text{(limited entry: } \mathrm{cov}(r) = 2^{\lvert \Delta(r)\rvert}\text{)}$$

### 3.3 Completeness

Every combination is covered by at least one rule:

$$\Big\lvert \bigcup_k \mathrm{match}(r_k) \Big\rvert = R$$

If the rules are pairwise disjoint (the usual case after correct reduction), this simplifies to the **coverage sum**:

$$\boxed{\;\sum_{k} \mathrm{cov}(r_k) = R\;}$$

| Result | Meaning |
|---|---|
| $\sum \mathrm{cov} < R$ | Missing cases: some input has no defined action |
| $\sum \mathrm{cov} = R$ | Complete, if rules are disjoint |
| $\sum \mathrm{cov} > R$ | Overlapping rules: check consistency (§3.4) |

If rules overlap, use inclusion–exclusion:

$$\Big\lvert \bigcup_k M_k \Big\rvert = \sum_k \lvert M_k\rvert - \sum_{k < l} \lvert M_k \cap M_l\rvert + \sum_{k<l<m} \lvert M_k \cap M_l \cap M_m\rvert - \cdots$$

### 3.4 Consistency

Rules that can match the same input must prescribe the same actions:

$$\forall k \ne l : \mathrm{match}(r_k) \cap \mathrm{match}(r_l) \ne \emptyset \;\Rightarrow\; \mathrm{act}(r_k) = \mathrm{act}(r_l)$$

**Overlap test for two rules:** they overlap iff, for every condition, their entries are compatible (equal, or at least one is "–"):

$$\mathrm{overlap}(r_k, r_l) \iff \forall i : e_{ik} = e_{il} \,\vee\, e_{ik} = \text{–} \,\vee\, e_{il} = \text{–}$$

### 3.5 Redundancy

A rule is redundant if its matches are already covered by other rules with the same actions:

$$\mathrm{match}(r_k) \subseteq \bigcup_{l \ne k} \mathrm{match}(r_l) \;\wedge\; \text{same actions} \;\Rightarrow\; r_k \text{ removable}$$

### 3.6 Constraints (impossible combinations)

Let $C(x)$ be the constraint predicate ("this combination can occur"). Completeness is then measured against the feasible space:

$$R_C = \big\lvert \{ x \in D_1 \times \cdots \times D_n : C(x) \} \big\rvert$$

$$\sum_k \mathrm{cov}_C(r_k) = R_C$$

Mark impossible rows explicitly as "impossible", or as don't-care in the reduction. **Never** leave them silently empty: an "impossible" row that occurs in production is an unhandled case.

---

## 4. Planning procedure

| Step | Action | Check |
|---|---|---|
| 1 | List conditions; make each atomic and independent | No condition is a function of others |
| 2 | Define each domain $D_i$ (partition numerics) | Domains are exhaustive and disjoint |
| 3 | Compute $R = \prod \lvert D_i\rvert$ | If $R > \sim 64$, decompose (§8) |
| 4 | Enumerate all $R$ rules systematically (§5) | Exactly $R$ columns |
| 5 | Mark impossible rules using constraints $C$ | Feasible count $R_C$ |
| 6 | Assign actions to every feasible rule | No empty action column |
| 7 | Reduce (§6) | Fewer columns, same meaning |
| 8 | Verify completeness: $\sum \mathrm{cov} = R_C$ | Equation balances |
| 9 | Verify consistency (§3.4) | No conflicting overlaps |
| 10 | Derive tests: at least 1 per reduced rule, plus boundary values | Test count $\ge$ number of reduced rules |

---

## 5. Systematic enumeration

For limited entry, write the condition rows as a binary counter. Row $i$ (counting from the top, $i = 1..n$) alternates in blocks of

$$\text{block}_i = 2^{\,n-i}$$

| Condition | Block size ($n=3$) | Pattern over 8 rules |
|---|---|---|
| $c_1$ | 4 | N N N N Y Y Y Y |
| $c_2$ | 2 | N N Y Y N N Y Y |
| $c_3$ | 1 | N Y N Y N Y N Y |

For extended entry, the block size of row $i$ is $\prod_{j > i} \lvert D_j\rvert$.

---

## 6. Reduction

### 6.1 The merge rule (limited entry)

Two rules can be merged if

1. they differ in **exactly one** condition $c_i$ (one has Y, the other N), and
2. they have **identical** actions.

The merged rule has "–" for $c_i$. This is the same operation as Quine–McCluskey step 2 ([Logic and Truth Tables](01-logic-and-truth-tables.md) §6.2).

### 6.2 The merge rule (extended entry)

A set of rules can be merged if

1. they agree on all conditions except $c_i$,
2. their $c_i$ entries together cover **all** of $D_i$, and
3. their actions are identical.

### 6.3 Reduction preserves coverage

$$\mathrm{cov}(r_{\text{merged}}) = \mathrm{cov}(r_1) + \mathrm{cov}(r_2)$$

The coverage sum is invariant under correct reduction. Check it after every merge.

---

## 7. Worked example (limited entry)

**Conditions:**

- $V$: the event is schema-valid;
- $D$: its key has been seen within the dedupe window;
- $T$: its event time is $\ge$ the watermark (on time).

**Constraint:** $D$ is undefined when $V = $ N, so those rules must not depend on $D$.

### 7.1 Full table ($R = 2^3 = 8$)

| | r1 | r2 | r3 | r4 | r5 | r6 | r7 | r8 |
|---|---|---|---|---|---|---|---|---|
| $V$ | N | N | N | N | Y | Y | Y | Y |
| $D$ | N | N | Y | Y | N | N | Y | Y |
| $T$ | N | Y | N | Y | N | Y | N | Y |
| Dead-letter | X | X | X | X | | | | |
| Drop + count dup | | | | | | | X | X |
| Write main | | | | | | X | | |
| Write late output | | | | | X | | | |

### 7.2 Reduction steps

| Merge | Differ in | Result | Coverage |
|---|---|---|---|
| r1 + r2 | $T$ | N N – | 2 |
| r3 + r4 | $T$ | N Y – | 2 |
| (r1r2) + (r3r4) | $D$ | N – – | 4 |
| r7 + r8 | $T$ | Y Y – | 2 |
| r5, r6 | — (different actions) | unchanged | 1 each |

### 7.3 Reduced table

| | R1 | R2 | R3 | R4 |
|---|---|---|---|---|
| $V$ | N | Y | Y | Y |
| $D$ | – | Y | N | N |
| $T$ | – | – | Y | N |
| Action | Dead-letter | Drop + count | Write main | Write late |
| $\mathrm{cov}$ | $2^2 = 4$ | $2^1 = 2$ | $2^0 = 1$ | $2^0 = 1$ |

### 7.4 Checks

**Completeness:** $4 + 2 + 1 + 1 = 8 = 2^3$ ✓

**Consistency:**

| Pair | Compatible on every condition? | Overlap? |
|---|---|---|
| R1, R2 | $V$: N vs Y ✗ | No |
| R1, R3 | $V$: N vs Y ✗ | No |
| R1, R4 | $V$: N vs Y ✗ | No |
| R2, R3 | $D$: Y vs N ✗ | No |
| R2, R4 | $D$: Y vs N ✗ | No |
| R3, R4 | $T$: Y vs N ✗ | No |

All rules are pairwise disjoint, so consistency holds trivially ✓

**Action equations (DNF per action):**

$$\text{DeadLetter} = \neg V \qquad \text{Drop} = V \wedge D \qquad \text{Main} = V \wedge \neg D \wedge T \qquad \text{Late} = V \wedge \neg D \wedge \neg T$$

**Exhaustiveness as an equation:** the actions partition the input space, so their disjunction is a tautology and they're pairwise exclusive:

$$\neg V \;\vee\; (V \wedge D) \;\vee\; (V \wedge \neg D \wedge T) \;\vee\; (V \wedge \neg D \wedge \neg T) \equiv 1$$

---

## 8. Worked example (extended entry)

**Conditions:**

- tier $\in$ {Free, Pro, Ent}, so $\lvert D\rvert = 3$;
- overdue $\in$ {Y, N}, so $\lvert D\rvert = 2$;
- usage $\in$ {Under, Over}, so $\lvert D\rvert = 2$.

$$R = 3 \times 2 \times 2 = 12$$

### 8.1 Reduced table

| | R1 | R2 | R3 | R4 | R5 |
|---|---|---|---|---|---|
| tier | – | Free | Free | Pro | Ent |
| overdue | Y | N | N | N | N |
| usage | – | Under | Over | – | – |
| Action | Suspend | Allow | Throttle | Allow + bill overage | Allow |
| $\mathrm{cov}$ | $3 \cdot 2 = 6$ | 1 | 1 | 2 | 2 |

**Completeness:** $6 + 1 + 1 + 2 + 2 = 12$ ✓

**Note:** R4 and R5 have different actions, so they cannot merge even though they share a "–" pattern.

---

## 9. Hit policies (when rules may overlap)

| Policy | Semantics | Consistency requirement | Risk |
|---|---|---|---|
| **Unique** | Exactly one rule matches each input | Rules pairwise disjoint | None; this is the safest |
| **Any** | Overlaps allowed if their actions are equal | §3.4 | Low |
| **First** | The first matching rule in column order wins | None | Reordering columns changes behaviour |
| **Priority** | The highest-priority matching action wins | Priority ordering is total | Hidden precedence |
| **Collect** | All matching actions are performed (or aggregated) | Actions must commute or be ordered | Side-effect interactions |

**Planning rule:** default to **Unique**. Use First/Priority only when the overlap is intentional, and document the order as part of the specification.

---

## 10. Scaling: when the table gets too large

| Symptom | Equation | Technique |
|---|---|---|
| Too many rules | $R = \prod \lvert D_i\rvert > \sim 64$ | Decompose |
| Some conditions only matter under one value of another | rules split cleanly on that condition | **Nested tables:** an action of table 1 is "evaluate table 2" |
| Conditions split into independent groups | $R = R_A \times R_B$ with independent actions | **Factor** into two tables of size $R_A$ and $R_B$ (total work $R_A + R_B$ instead of $R_A R_B$) |
| Many conditions, few rules | most rules are "–" | **Rule list** with Unique policy |

**Factoring saving:**

$$\text{work}_{\text{factored}} = R_A + R_B \ll R_A \cdot R_B = \text{work}_{\text{flat}}$$

---

## 11. From the table to tests

| Test set | Count | Purpose |
|---|---|---|
| One per reduced rule | $\#\text{rules}_{\text{reduced}}$ | Every behaviour exercised |
| One per full-table rule | $R$ (or $R_C$) | Every combination exercised |
| Boundary values per partitioned numeric condition | $\approx 2(\lvert D_i\rvert - 1)$ per condition, plus extremes | Partition edges correct |
| Impossible-rule probes | number of impossible rules | Defensive handling verified |

---

## 12. Decision-table review checklist

| Check | Equation / question |
|---|---|
| Size computed | $R = \prod \lvert D_i\rvert$ |
| Constraints explicit | $R_C$ computed; impossible rows labelled |
| Complete | $\sum_k \mathrm{cov}(r_k) = R_C$ |
| Consistent | No overlapping rules with different actions |
| Minimal | No two rules satisfy the merge rule |
| Hit policy stated | Unique / Any / First / Priority / Collect |
| Dependencies respected | Conditions that require others appear as "–" where undefined |
| Each action is a DNF | $a_j = \bigvee r_k$ written out |
