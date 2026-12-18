# DC4 Contract · Part VIII · Experts and general agents

Contract version 4.0.0 · 2026-12-18

**When the competence a node needs is deeper than the leader and the generalists hold, the system must find an agent that has it, prove it has it by record rather than by credentials or fluency, hand it exactly the context it needs, and then weigh its answer as strong evidence: neither obeyed as an oracle nor quietly ignored, with the decision still owned by the leader.** This part sets the roles, measurable expertise, discovery and trust, the consult brief, how a generalist judges an expert it cannot check, integration and expert disagreement. Rules DC4-107 to DC4-124.

## VIII.1 Roles

v1 IX.1 defined roles by what they do; v4 adds roles that differ in what they know.

| Role | Holds | Does | Owes | May not |
| --- | --- | --- | --- | --- |
| Requester | The goal, approvals, final authority | Approves goal changes, contact with people, irreversible steps | Answers to decision requests | Be bypassed on rights only it holds |
| Leader (decision owner) | Decision rights for the node, the evidence ledger | Frames the question, chooses whom to consult, decides | A decision by the deadline, with reasons | Hand its rights away silently (INV-17) |
| Generalist agent | Broad competence, the plan, the context | Solves, translates, checks, challenges | Its independent estimate, its challenges | Defer without recording why |
| Expert agent | Deep competence in a narrow domain | Answers a consult brief | Checkable reasoning, a numeric confidence, its crux | Decide, widen scope, or speak outside its domain unmarked |
| Human expert | Domain knowledge no agent holds | Answers when the requester approves contact (DC3-026) | As expert agent | Be contacted without approval (INV-09) |
| Consult broker | The capability registry and track records | Finds and screens experts, runs probe sets | A ranked shortlist with records and conflicts | Choose the expert for the leader |

One agent may be an expert in one domain and a generalist everywhere else. Expert is a per-domain status, never a per-agent title.

## VIII.2 What expertise is, operationally

An agent is an expert in domain d for question class Q when, on resolved questions of class Q, its judgments are **discriminating** (it says yes more often when the answer is yes), **calibrated** (Part VII), and **shown on a record** of at least `dc4.expert_min_track` outcomes. Credentials, seniority, fluency, confidence and self-report are not on the list (DC4-108). Tetlock’s study of expert political judgment (2005) found specialists barely beat simple extrapolation on long-range political forecasts. Kahneman and Klein (2009) gave the condition under which intuitive expertise forms at all: an environment regular enough to be predictable, and enough practice with fast, valid feedback.

**E1 Likelihood ratio of an expert verdict.** With sensitivity s = P(expert says yes | true) and specificity c = P(expert says no | false), a verdict multiplies the odds:

```latex
\mathrm{LR}_{+} = \frac{s}{1-c}, \qquad \mathrm{LR}_{-} = \frac{1-s}{c}, \qquad \operatorname{logit} P(H \mid \text{yes}) = \operatorname{logit} \pi + \ln \mathrm{LR}_{+}
```

Worked example: s = 0.85, c = 0.80 gives LR+ = 4.25. With a prior of 0.30 the expert’s “yes” moves the posterior to 0.65, not to 0.85. The expert’s confidence is not the team’s posterior; it is one evidence item (INV-05). Reliability is tracked as sensitivity and specificity separately where claims are binary, because an expert who says “no fault” on a 95% base rate is right 95% of the time with no skill at all. “Correct” therefore means beating the base-rate forecast under a proper score (DC4-109).

## VIII.3 Track record as a Beta reputation

Reliability θ in domain d starts at `dc4.expert_prior` = Beta(1, 1). Each resolved domain claim adds to the successes or failures, weighted by age so an old record does not certify a changed agent (as in Jøsang and Ismail’s 2002 Beta reputation system).

**E2 Beta reputation with forgetting.** With outcome o\_i of claim i, age a\_i and the domain half-life h (default `dc4.freshness_halflife`):

```latex
\alpha = 1 + \sum_i w_i\,o_i, \qquad \beta = 1 + \sum_i w_i\,(1-o_i), \qquad w_i = e^{-\ln 2\, a_i / h}, \qquad \hat r = \frac{\alpha}{\alpha+\beta}
```

The verdict carries weight only if the weighted count reaches `dc4.expert_min_track` and the posterior mean reaches `dc4.expert_min_reliability` (DC4-108). Worked example, fresh records: 9 of 10 right gives Beta(10, 2), mean 0.83, trusted. 7 of 10 gives Beta(8, 4), mean 0.67, not trusted. 3 of 3 gives Beta(4, 1), mean 0.80, not trusted, because the track is too short. An agent below the track threshold is used only after a **probe set**: domain questions with known answers it has not seen, whose results enter its record; otherwise its verdict counts at the generalist’s prior reliability (DC4-110).

**E3 Dependence-weighted log-odds pooling.** For experts i with reliability r\_i in dependence groups g of size m\_g and error correlation ρ\_g, each member’s weight is cut so that a group counts as its effective number (v2 IV E8):

```latex
\operatorname{logit} p^{*} = \operatorname{logit}\pi + \sum_{g}\ \frac{1}{1+(m_g-1)\rho_g}\ \sum_{i\in g} \ln\frac{r_i}{1-r_i}\,v_i, \qquad v_i = \pm 1
```

Worked example: prior 0.20 that a bug is a race condition. Expert A (r = 0.85, log-LR 1.73) and expert B (r = 0.80, log-LR 1.39) both say yes, but both are the same base model with different prompts, so ρ = `dc4.source_corr_default` = 0.5 and each weight is 0.67. The pooled posterior is 0.67. Treating them as independent would give 0.85, a confidence the evidence does not hold. Same-model experts are never independent of each other or of the generalists until a measured ρ on resolved items says so (DC4-119).

## VIII.4 Finding the expert

```mermaid
flowchart TD
  K["K2 = 1: competence gap on the node"] --> Q["Name domain d and question class Q"]
  Q --> R["Broker searches capability registry"]
  R --> M{"Domain match on d and Q?"}
  M -- no --> H{"Human expert worth it? E6"}
  M -- yes --> T{"Track at least expert_min_track and mean at least expert_min_reliability?"}
  T -- no --> P["Probe set with withheld answers"]
  P --> T
  T -- yes --> C{"Conflict of interest?"}
  C -- yes --> CR["Allowed only with checked reasoning"]
  C -- no --> V{"Consult value E6 at least voi_margin times cost?"}
  CR --> V
  V -- yes --> B["Write consult brief VIII.6"]
  V -- no --> N["Decide without consult and record why"]
  H -- yes --> A["Ask requester to approve contact"]
  H -- no --> L["Escalate per Part IX ladder"]
```

**Domain match is narrow.** A security expert’s view on database indexing is a generalist’s view; the halo of its in-domain record must not lift it.

**E4 Overreach inflation.** Weighting an out-of-domain claim at in-domain reliability inflates the odds by:

```latex
\Phi_{\mathrm{over}} = \exp\!\Big(\ln\frac{r_{\mathrm{in}}}{1-r_{\mathrm{in}}} - \ln\frac{r_{\mathrm{out}}}{1-r_{\mathrm{out}}}\Big)
```

With r\_in = 0.85 and a true out-of-domain reliability of 0.60, the odds are inflated by a factor of 3.8. The consult result marks which parts of the answer fall outside the expert’s domain, and those parts are weighted at generalist reliability (DC4-111).

**Conflicts of interest.** An expert whose payoff depends on the answer (it owns the component under suspicion, it produced the plan under review, its vendor sells the fix) declares it, and its verdict enters only through reasoning the generalists have checked, never as a bare likelihood ratio (DC4-112).

## VIII.5 The novice–expert problem

A generalist often cannot check the expert directly; that is why it asked. Goldman (2001) named five sources a novice can still use to judge putative experts. Each becomes a check:

| Goldman’s source | What the generalist checks | Trap |
| --- | --- | --- |
| Arguments the experts give | Which steps it can verify; whether the expert answers rebuttals directly | Dialectical skill and fluency pass for truth (Part VII fluency) |
| Agreement of other experts | Agreement among experts with independent routes | Followers of one source add nothing; Goldman stresses this |
| Meta-expert appraisals, credentials | Registry ratings that are themselves scored | Credentials certify training, not current reliability |
| Interests and biases | Conflicts, stakes, ownership | A conflict lowers weight; it does not prove error |
| Past track record | E2 on resolved, similar questions | Record from another domain or another era |

Track record ranks first: it alone is scored against reality. Next is checkable reasoning: the generalist asks for the answer as steps a non-expert can check (a calculation, a cited fact, a reproducible run) and audits a random sample.

**E5 Spot-check catch probability.** If e of the expert’s m checkable steps are wrong and the generalist checks k at random, it finds at least one with probability:

```latex
P_{\mathrm{catch}} = 1 - \binom{m-e}{k} \Big/ \binom{m}{k}
```

With m = 10, e = 2: checking 3 steps catches an error with probability 0.53, checking 5 with 0.78. One failed step voids the verdict’s likelihood ratio until the expert explains or corrects it (DC4-116).

## VIII.6 The consult brief and the consult result

A consult brief extends the v1 IX.2 brief (INV-06). Its test is v1’s: could the expert answer well if this were all it had?

| Field | Content |
| --- | --- |
| Question | One sentence, answerable, with its question class |
| Decision served | The options and who decides |
| Decision threshold | What answer would change the decision (“if P(race) > 0.4 we freeze the release”) |
| Tried so far | Each attempt and its result, failures included |
| Evidence | Items with ids, provenance and type (INV-01, INV-12), without the team’s conclusion in stage 1 |
| Constraints | Scope, systems, budget, deadline |
| Privacy limits | What was withheld and why; minimum necessary context only (INV-18) |
| Return format | The consult result below |

**Two sealed stages.** Stage 1: the expert sees the evidence but not the team’s posterior or preferred answer, and records its answer. Stage 2: it sees the team’s view and is asked to rebut it. Both answers are kept (DC4-114). Without the seal, the expert anchors on the team (v2 IV) and its agreement adds nothing (INV-11).

```mermaid
sequenceDiagram
  participant L as Leader
  participant B as Broker
  participant E as Expert
  participant G as Generalist
  L->>B: domain d, question class Q, budget
  B-->>L: shortlist with records and conflicts
  L->>E: stage 1 brief, evidence only
  E-->>L: sealed answer, steps, confidence, crux
  L->>E: stage 2, team view to rebut
  E-->>L: rebuttal or revised answer with cited reason
  L->>G: spot-check k steps and read back
  G-->>E: read-back in decision terms
  E-->>G: confirm or correct
  G-->>L: check results and translation
  L->>L: update ledger by LR and decide
```

**The consult result** holds the answer, checkable steps, a numeric confidence, the crux (what evidence would change the expert’s mind), the domain boundary, declared conflicts and both stage answers; an incomplete result goes back (DC4-115).

**Read-back.** A generalist restates the answer in the decision’s terms (“freeze the release, because the lock order in step 3 can deadlock”) and the expert confirms or corrects, as in aviation read-back (DC4-122).

## VIII.7 Integration: not an oracle, not ignored

The verdict enters the evidence ledger as a likelihood ratio (E1, E3). It never closes a gate, skips verification or moves decision rights (INV-05, INV-17; DC4-117). Two failures are symmetric and both are violations:

- **Obeying blindly** (“Ask the oracle”): the expert’s confidence is copied into the team’s posterior, its out-of-domain parts are taken at in-domain weight, nothing is spot-checked.
- **Ignoring**: a verdict from an expert who meets the trust thresholds is dropped because it is inconvenient, unfamiliar, or contradicts the leader. The leader may decide against the expert, but only by citing an evidence item or a found error (DC4-118). This is INV-08 applied to the leader’s own position.

The generalist must challenge, on the record, when a checked step fails, when the expert’s crux is already met by evidence it did not see, or when the answer does not fit the decision threshold.

## VIII.8 When experts disagree

The two-expert problem is not settled by vote or by splitting the difference (DC4-120). In order:

1. **Same question?** Many disputes are equivocation (v1 L.5).
2. **Cruxes.** Each states what evidence would change its mind. Disagreement on the crux is the real dispute.
3. **Discriminating test.** Find an observation the two predict differently.
4. **Pool and record.** If no test is affordable, pool by E3 and record the minority view as dissent (INV-07). The disagreement widens the reported interval.

**E6 Consult value.** Consult only when the expected improvement in the decision is worth the cost and the node’s consult spend stays within its cap:

```latex
\mathrm{VOI}_{\mathrm{consult}} = \mathbb{E}_{y}\Big[\max_a \mathbb{E}[U \mid a, y]\Big] - \max_a \mathbb{E}[U \mid a] \ \ge\ \texttt{dc4.voi\_margin}\cdot c, \qquad \textstyle\sum c \le \texttt{dc4.consult\_budget\_share}\cdot B
```

Worked example: prior 0.30, the team acts if P > 0.5, payoff 1 for a right decision. Without a consult the team is right with probability 0.70. A symmetric expert with r = 0.85 says yes with probability 0.36 (posterior 0.71, act) and no with probability 0.64 (posterior 0.07, hold): expected rightness 0.85, so the consult is worth 0.15 of the stakes. An expert with r = 0.65 never moves the posterior past 0.5 (yes gives 0.44), so it never changes the decision and is worth exactly zero, however famous. Beyond v1 MA.8 and DC3-026: an expert is worth its power to flip the decision (DC4-121).

**E7 How much a test discriminates.** If expert A predicts the test outcome with distribution P\_A and expert B with P\_B, the expected weight of evidence for A per test, when A is right, is the KL divergence (Good and Turing’s expected weight of evidence):

```latex
\mathbb{E}_{P_A}\Big[\ln\frac{P_A(x)}{P_B(x)}\Big] = \mathrm{KL}(P_A \,\|\, P_B) = \sum_x P_A(x)\ln\frac{P_A(x)}{P_B(x)}
```

A pass/fail test that A gives 0.9 and B gives 0.2 yields 1.15 nats per run if A is right (1.36 if B is); one both give 0.85 yields almost nothing. The leader picks the test with most expected weight per unit cost.

```mermaid
flowchart LR
  D["Experts disagree"] --> S{"Same question and terms?"}
  S -- no --> F["Fix the question, re-ask both"]
  S -- yes --> X["Each states its crux"]
  X --> T{"Test with high KL per cost and VOI above margin?"}
  T -- yes --> R["Run it, update both records"]
  T -- no --> P["Pool by E3, record dissent, widen interval"]
  R --> U["Leader decides"]
  P --> U
```

After resolution, each expert claim’s outcome is written to that expert’s record, so E2 learns (DC4-123).

## VIII.9 Rules

| ID | Rule | Level | Mode | Check |
| --- | --- | --- | --- | --- |
| DC4-107 | A node with K2 = 1 names the expertise it needs as a domain and a question class before any expert is sought | 3 | MUST | R |
| DC4-108 | Expert status is granted per domain only from track record: a weighted count of at least `dc4.expert_min_track` resolved claims and a posterior mean of at least `dc4.expert_min_reliability` from `dc4.expert_prior`; credentials, fluency, seniority and self-report never grant it | 2 | MUST | R |
| DC4-109 | Reliability is scored on resolved claims against the base-rate forecast with a proper rule, with sensitivity and specificity kept separately for binary claims and old outcomes discounted by E2 | 3 | MUST | R |
| DC4-110 | An expert below the track threshold is used only after a probe set of withheld-answer domain questions whose results enter its record, or with its verdict weighted at generalist reliability | 3 | MUST | R |
| DC4-111 | Parts of an expert’s answer outside its domain are marked in the consult result and weighted at generalist reliability | 2 | MUST | R |
| DC4-112 | Conflicts of interest are declared and checked before a consult; a conflicted expert’s verdict enters only through reasoning the generalists have checked | 2 | MUST | V |
| DC4-113 | Every consult carries a consult brief with all VIII.6 fields, passes the v1 brief test, and holds only the minimum necessary context (INV-06, INV-18) | 1 | MUST | R |
| DC4-114 | A consult runs in two sealed stages: the expert’s stage-1 answer is recorded before it sees the team’s posterior or preferred answer, and both stages are kept | 3 | MUST | R |
| DC4-115 | A consult result holds the answer, checkable steps, numeric confidence, crux, domain boundary, conflicts and both stage answers; an incomplete result goes back before integration | 3 | MUST | R |
| DC4-116 | A generalist spot-checks at least one randomly chosen checkable step of every consult result, more as stakes rise (E5); a failed step voids the verdict’s likelihood ratio until resolved | 3 | MUST | V |
| DC4-117 | An expert verdict enters the ledger only as a likelihood ratio; it never closes a gate, skips verification or moves decision rights (INV-05, never waived) | 1 | MUST | V |
| DC4-118 | Discounting or rejecting the verdict of an expert who meets the trust thresholds requires a cited evidence item or found error; silent dismissal is a violation equal to blind obedience | 2 | MUST | R |
| DC4-119 | Experts that share a base model or upstream source with each other or with the generalists are pooled as one dependence group by E3, with measured ρ or `dc4.source_corr_default` | 2 | MUST | R |
| DC4-120 | Disagreeing experts are never settled by vote or plain average: the leader seeks a discriminating test (E7), runs it when its VOI is at least `dc4.voi_margin` × cost, and otherwise pools by E3 and records the dissent (INV-07) | 2 | MUST | R |
| DC4-121 | A consult is made only when E6 holds and the node’s total consult spend stays within `dc4.consult_budget_share`; contacting a human expert needs the requester’s approval (DC3-026, INV-09) | 2 | MUST | R |
| DC4-122 | Before integration a generalist reads the expert’s answer back in the decision’s terms and the expert confirms or corrects; both are recorded | 4 | MUST | R |
| DC4-123 | When a consulted question resolves, the outcome of each expert claim is written to that expert’s domain record | 3 | MUST | A |
| DC4-124 | The leader MAY transfer decision rights for a bounded sub-decision to an expert, explicitly and on the record, with scope and expiry (INV-17) | 4 | MAY | R |
