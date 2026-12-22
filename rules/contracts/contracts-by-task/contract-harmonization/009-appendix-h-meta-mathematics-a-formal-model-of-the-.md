## Appendix H. Meta-mathematics: a formal model of the contract set

Appendix G is the mathematics of the system the contracts describe. This appendix is the mathematics of the contracts themselves: what a rule is, when two rules conflict, which one wins, when the set is consistent, and which changes are allowed. It turns the governance rules of Part 0 into statements that a check can decide. All parameters (limits, durations) are registry values and stay symbolic here (H-06).

### H.1 Objects

```latex
\begin{aligned}
\mathcal{C} &= \{H,\ S,\ I,\ O\} && \text{the contracts: Harmonization, Structure, Integration, Orchestration} \\
R &= R_H \cup R_S \cup R_I \cup R_O && \text{all rules} \\
\text{each } r \in R \text{ has:}\quad & \mathrm{id}(r),\ \ c(r) \in \mathcal{C},\ \ \lambda(r) \in \{1,\dots,6\},\ \ \tau(r) \in T,\ \ \varepsilon(r) \in \{\mathrm{AUTO},\ \mathrm{REVIEW}\},\ \ \varphi_r \\
M &= \{\, r \in R : r \text{ is a MUST or MUST NOT rule} \,\}
\end{aligned}
```

[HAR-009.01] `lambda(r)` is the priority level of H-02 (1 security and data integrity, down to 6 style). `tau(r)` is the subject the rule is about. `phi_r` is the condition a system state must satisfy to obey the rule. IDs are unique across the whole set because each contract has its own prefix (H-05):

```latex
\forall r, r' \in R:\quad \mathrm{id}(r) = \mathrm{id}(r') \;\Rightarrow\; r = r'
```

### H.2 Which rule wins (H-00, H-01, H-02)

Give each rule a sort key. Harmonization rules come first. After that the order is by level, then by load order (S, then I, then O), then by ID. The rule with the smaller key wins.

```latex
\kappa(r) = \big(\ \mathbf{1}[c(r) \ne H],\ \ \lambda(r),\ \ \mathrm{load}(c(r)),\ \ \mathrm{id}(r)\ \big)
\qquad
r \succ r' \iff \kappa(r) <_{lex} \kappa(r')
\qquad
\mathrm{load}(S) < \mathrm{load}(I) < \mathrm{load}(O)
```

```latex
\mathrm{Resolve}(r, r') = \arg\min_{x \in \{r,\ r'\}} \kappa(x)
\qquad
c(r) = H \wedge c(r') \ne H \;\Rightarrow\; \mathrm{Resolve}(r, r') = r \ \text{ whatever the levels}
```

**Property 1 (resolution is a function).** The key is a total order because IDs are unique (H.1). So the key never ties. It does not decide between two rules at the same level that point in different directions: there the agent stops and asks (HAR-001.06), whatever the key says.

### H.3 Subject ownership and the conflict count (H-00, 0.1)

Every subject has exactly one owning contract. Where a subject has no owner, or two, a conflict is waiting to happen.

```latex
\mathrm{own}: T \to \mathcal{C} \ \text{is a total function:}\qquad \forall \tau \in T:\ \big|\{\, c \in \mathcal{C} : c \text{ owns } \tau \,\}\big| = 1
```

```latex
K(R) \;=\; \sum_{\tau \in T}\ \sum_{\{r, r'\} \subseteq R_\tau} \mathbf{1}\big[\, \varphi_r \wedge \varphi_{r'} \ \text{is unsatisfiable} \,\big]
\qquad R_\tau = \{\, r \in R : \tau(r) = \tau \,\}
```

`K` is the number of pairs of rules on the same subject that cannot both hold. The three original contracts gave `K = 27` (the table K-01 to K-27 in this document). The goal of the whole document is `K = 0`:

```latex
K(R_{before}) = 27 \qquad\longrightarrow\qquad K(R_{after}) = 0
```

### H.4 Consistency, waivers and the waiver debt (H-03)

A waiver switches one rule off for one scope until a date. The active set at time t is the set minus the waived rules.

```latex
\begin{aligned}
W &= \{(r,\ \mathrm{scope},\ t_{grant},\ t_{exp})\} \\
R_{active}(t) &= R \setminus \{\, r : \exists w \in W,\ w.r = r \wedge t < w.t_{exp} \wedge \text{scope matches} \,\} \\
\text{Consistent}(t) &\iff \exists \sigma:\ \bigwedge_{r \in R_{active}(t)} \varphi_r(\sigma) \\
D(t) &= \big|\{\, w \in W : t < w.t_{exp} \,\}\big| \qquad D(t) \le D_{max} \\
t_{exp} - t_{grant} &\le \Delta_{waiver} \qquad \forall w \in W
\end{aligned}
```

[HAR-009.02] `D(t)` is the waiver debt: how many waivers are open. A waiver without an expiry, or with an expiry beyond `Delta_waiver`, is itself a violation, so a waiver can never become a permanent exception.

### H.5 Dependency graphs and isolation (Structure III and IV, H-13)

Let the code graph have one node per module and one edge for each import. The composition root (the place that wires features together) is the only node allowed to import features.

```latex
\begin{aligned}
G_{code} &= (V,\ E) \qquad V = F \cup K \cup A \cup X \qquad F = \text{features},\ K = \text{kernel},\ A = \text{adapters},\ X = \text{composition root} \\
E \cap (F \times F) &= \emptyset \qquad\qquad E \cap (K \times F) = \emptyset \\
G_{code} \setminus X &\ \text{is acyclic}
\end{aligned}
```

**Property 2 (isolation is transitive).** Take any two features f and g. A path from f to g in `G_code` without X would start with an edge out of f. That edge cannot go to another feature (first line). It goes to the kernel or to shared code, and the kernel has no edge back to any feature. So the path cannot reach g, and no feature depends on another through any chain of imports. This is why the check in F.15 only needs to look at single edges.

```latex
\text{contract graph:}\quad O \rightarrow I \rightarrow S \qquad\text{(each depends on the one to its right), and } H \text{ governs all three}
```

### H.6 Enforcement coverage (H-04)

```latex
\begin{aligned}
\mathrm{cov}(R) &= \frac{\big|\{\, r \in M : \exists\, k \in \mathrm{Checks},\ k \text{ covers } r \,\}\big|}{|M|} = 1 \\
\alpha(R) &= \frac{\big|\{\, r \in M : \varepsilon(r) = \mathrm{AUTO} \,\}\big|}{|M|} \qquad \text{(automation ratio, to be raised over time)} \\
\forall k \in \mathrm{Checks}:\ &\exists r \in R:\ k \text{ covers } r \qquad \text{(no orphan checks)}
\end{aligned}
```

`cov = 1` means every mandatory rule has a check. `alpha` measures how much of that is automatic and how much rests on human review. A rule with no check is a wish, not a rule, so a change that leaves `cov < 1` is rejected.

### H.7 Versions and retirement (Structure II, Integration X)

A version is a triple (a, b, c). A change is breaking if some consumer that worked before can fail now. Breaking changes raise `a`.

```latex
\begin{aligned}
\text{compatible}(c, p) &\iff m_c \in \mathrm{Supported}_p(t) \qquad \mathrm{Supported}_p(t) = \{\, m : t < t_{retire}(m) \,\} \\
\text{retire}(m) \text{ allowed at } t &\iff \mathrm{Pinned}(m, t) = \emptyset \ \wedge\ t \ge t_{deprecate}(m) + \Delta_{deprecation} \\
\Delta a &= 1 \iff \exists\, r \in \text{changes}: r \text{ added as MUST} \ \vee\ r \text{ removed} \ \vee\ \text{a path moved}
\end{aligned}
```

`Pinned(m, t)` is the set of consumers (and running process instances) still using major version m. A major can only be retired when nobody is pinned to it and the deprecation window has passed. The last line is why Structure goes from 3.0.0 to 4.0.0.

### H.8 Amendments are a ratchet (Integration 0.5 rule 10)

An amendment A adds rules `Add(A)` and removes rules `Del(A)`. Let the new set be `R' = (R minus Del(A)) union Add(A)`. An amendment is admissible only if all of these hold:

```latex
\begin{aligned}
&\text{Consistent}(R') \ \wedge\ K(R') = 0 \\
&\forall r \in \mathrm{Add}(A):\ \mathrm{id}(r) \notin \mathrm{ids}(R) \ \wedge\ \tau(r) \in \mathrm{dom}(\mathrm{own}) \ \wedge\ \exists\, k \text{ covers } r \\
&\mathrm{cov}(R') \ge \mathrm{cov}(R) = 1 \\
&\text{agent-origin amendment:}\quad \mathrm{Del}(A) \cap M = \emptyset \ \wedge\ \text{no rule's level or modality is weakened}
\end{aligned}
```

[HAR-009.03] **Property 3 (the ratchet).** For agent-made changes the set of mandatory rules `M` never shrinks and never gets weaker, so `cov` stays at 1 by induction on the sequence of amendments. Only a human-approved amendment that lists the deleted rule and its replacement can shrink `M`.

### H.9 Reference integrity (cross-contract checks)

A reference is a pair (rule, target rule or section in another contract). A broken reference is a rule that points at something that does not exist.

```latex
B(R) = \big|\{\, (r, x) : r \text{ refers to } x \ \wedge\ x \notin \mathrm{ids}(R) \cup \mathrm{sections}(R) \,\}\big| = 0
```

[HAR-009.04] Every section number that moves (the K-table lists several) must keep `B = 0`, which is why Part XII has a reference table next to the before and after text.

### H.10 Adoption gates and drift (Part XIV)

Let `V_p(t)` be the number of mandatory rules that package p violates at time t, and `M_p` the rules that apply to it. Compliance and the gate between two phases are

```latex
\mathrm{comp}(p, t) = 1 - \frac{V_p(t)}{|M_p|}
\qquad
\text{phase } k+1 \text{ may start} \iff \bigwedge_{g \in \mathrm{Gate}_k} g = \mathrm{true}
\qquad
V_p(t+1) \le V_p(t) + N_{new}(t)
```

The last inequality says violations may rise only by the number of newly added rules. Any other rise is drift: a regression that a check should have caught first.

### H.11 What the model guarantees

| Property | Needs | Guarantees |
| --- | --- | --- |
| 1. Resolution is a function | Unique IDs (H-05), levels on every rule (H-02) | Two conflicting rules have one winner, except same-level rules pointing different ways, which go to the owner (HAR-001.06) |
| 2. Isolation is transitive | No feature to feature edge, no kernel to feature edge | No chain of imports links two features |
| 3. Ratchet | Admissibility rules of H.8 | Mandatory coverage never falls below 1 [HAR-009.05] |
| 4. Waivers expire | Expiry bound in H.4 | The active rule set returns to the full set after `Delta_waiver` |
| 5. Safe retirement | Pinned set empty (H.7) | No consumer is broken by retiring a major |

Property 4 follows from H.4: every waiver ends by `t_grant + Delta_waiver`, so once all waivers have lapsed `R_active = R`.

## Appendix I. Meta diagrams

These diagrams show how the contract set itself works: who wins a disagreement, how a rule is born and kept honest, how it is enforced, and how a conflict is settled. They are the picture form of Appendix H.

### I.1 Precedence and ownership

&#91;embedded content: precedence · 4 contracts, 6 levels\]

The top row is the load order and the subject each contract owns. Harmonization is highlighted because it wins every conflict (H-00). The six bars are the levels of H-02, with the rules that sit at each level. When two rules disagree, find each rule's bar and compare. A smaller level number wins, and the load order only breaks a tie inside one level (H.2).

### I.2 The life of a rule

&#91;embedded content: life of a rule · 5 stages, rejection and waiver paths\]

[HAR-009.06] A rule enters through an amendment and must pass admission (H.8): the set stays consistent, the ID is new, the subject has an owner, a check exists and coverage stays at 1. A rejected amendment goes back to its author in the same PR. Once registered, the check blocks at the gate named by its enforcement class. When a check finds a violation there are two honest paths. Either the change is fixed, or a waiver is recorded in `context.yml` with an owner and an expiry (H-03). At expiry the rule is enforced again, which is what stops a waiver from becoming a permanent exception (H.4).

### I.3 Enforcement map

&#91;embedded content: enforcement map · 4 rule kinds, checks and gates\]

Each row follows one kind of rule through its check to the place where it blocks. The highlighted row is the only one where a person is the gate, so it needs two approvers and kept evidence (I-188). The more rules move from the last row to the first three, the higher the automation ratio alpha in H.6.

### I.4 Settling a conflict

&#91;embedded content: conflict resolution · 3 questions and a stop\]

Three questions, asked in order, settle every conflict between two contracts or two levels. The fourth case is not a tie to be broken by taste. Two rules of the same contract and the same level that disagree are a defect in that contract. The work stops, the person is asked, and the contract is amended in the same PR (Integration 0.5 rule 10).

