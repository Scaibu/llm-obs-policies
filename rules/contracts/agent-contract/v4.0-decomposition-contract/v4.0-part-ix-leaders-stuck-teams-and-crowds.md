# DC4 Contract · Part IX · Leaders, stuck teams and crowds

Contract version 4.0.0 · 2026-12-18

**A team is stuck when the leader does not know what to do and the generalists do not know either; trying harder at that moment only spends budget, so the contract detects stuck by measurement, names its kind, applies the move that fits the kind, and climbs a costed ladder (expert, crowd, decision rights, requester) until something moves.** It also fixes the authority gradient so that the agent who sees the problem speaks, and sets when many agents form a real crowd and when they only herd. Rules DC4-125 to DC4-140.

## IX.1 From a stuck agent to a stuck team

v1 VI.8 defined one agent stuck on an atom (no test moves for `dc.stuck_steps` steps) and sent control to the parent. That fails when the parent is stuck too: a leader cannot re-decompose what it does not understand, and more generalists on its model return the same blank. v4 measures stuck as a team state every round and diagnoses it before treating it.

**E1 Stuck detector.** With h ranging over the live hypotheses or plans, p\_t their probabilities at round t, κ\_t the plan completion share, w = `dc4.stuck_window` and ε = `dc4.stuck_progress_eps`:

```latex
\Delta_t = \max\Big(\max_h |p_t(h) - p_{t-1}(h)|,\ \kappa_t - \kappa_{t-1}\Big), \qquad \mathrm{stuck}_t = \mathbb{1}\big[\Delta_s < \varepsilon\ \forall s \in (t-w, t]\big] \vee \mathrm{repeat}_t \vee \mathrm{osc}_t
```

repeat\_t means the round’s plan matches an earlier plan (same steps, same inputs); osc\_t means the leading answer changed two or more times in the window. A second signal is diagnostic, not a trigger: **low and flat confidence across agents**, where every agent’s top hypothesis stays below 0.5 and the entropy over hypotheses does not fall. It points to information-stuck or expertise-stuck (DC4-125).

## IX.2 Kinds of stuck

| Kind | Signature in the record | First move |
| --- | --- | --- |
| Information-stuck | Hypotheses are well posed; posterior flat; some query has VOI above cost | Acquire (Parts III and IV) |
| Inference-stuck | Evidence is in hand; agents read it in conflicting ways; no model explains all of it | Change model or representation (DC2-015), ACH (Part V) |
| Expertise-stuck | K2 = 1; proposals all fail the same way; the team cannot say what it would need to know | Expert consult (Part VIII) |
| Authority-stuck | The answer is known or the options are clear, but the decision needs rights the leader lacks | Send to the holder of the rights |
| Coordination-stuck | Agents duplicate, wait on each other, or hold resources in a cycle | Re-decompose, single owner (v2 VI.4) |
| Oscillation | The leading answer flips back and forth | Freeze, run a discriminating test (Part VIII E7), or commit to the reversible option |
| Deadlock | Two parties each veto the other, no tie rule | Apply the declared tie rule or escalate |
| Goal-stuck | Requirements contradict or the goal cannot be evaluated | v1 F8 to the requester |

```mermaid
flowchart TD
  S["Stuck declared by E1"] --> G{"Goal evaluable and consistent?"}
  G -- no --> GS["Goal-stuck: v1 F8 to requester"]
  G -- yes --> A{"Options clear but rights missing?"}
  A -- yes --> AS["Authority-stuck: holder of rights"]
  A -- no --> C{"Agents blocked on each other?"}
  C -- yes --> CS["Coordination-stuck or deadlock: re-decompose, tie rule"]
  C -- no --> O{"Leading answer flipping?"}
  O -- yes --> OS["Oscillation: discriminating test or reversible commit"]
  O -- no --> V{"A query with VOI above cost exists?"}
  V -- yes --> IS["Information-stuck: acquire"]
  V -- no --> E{"Evidence in hand but no model fits?"}
  E -- yes --> NS["Inference-stuck: new model or representation"]
  E -- no --> XS["Expertise-stuck: consult, Part VIII"]
```

The diagnosis is written with its evidence before any move (DC4-126). “Same plan, more budget” is not a move. The first move matches the kind; another needs a recorded reason (DC4-127). Each attempt has its own budget and is re-measured by E1; failure climbs the ladder (DC4-128).

## IX.3 The escalation ladder

| Rung | Who | Typical use |
| --- | --- | --- |
| L0 | The agent itself: change method (v1 VI.3) | Single-agent stuck |
| L1 | Fresh independent re-solve by another generalist | Anchoring, one bad trajectory |
| L2 | Leader re-decomposes or changes representation | Coordination, inference |
| L3 | Expert consult | Expertise-stuck |
| L4 | Diverse panel or crowd, independent first | Estimation, many partial views |
| L5 | Parent leader takes decision rights | Authority-stuck within the system |
| L6 | The human requester | Rights only the requester holds, goal-stuck, or every rung failed |

Rungs need not be climbed in order. Each has a cost c\_k and a chance q\_k of unsticking a node of the diagnosed kind.

**E2 Expected cost of a ladder order.** Trying rungs in order k = 1, 2, … costs:

```latex
C(\text{order}) = \sum_{k} c_k \prod_{j<k} (1 - q_j), \qquad \text{minimised by sorting rungs by } \frac{q_k}{c_k}\ \text{descending}
```

The sort rule is the classic result for searching independent alternatives one at a time (Simon and Kadane 1975). Worked example for an expertise-stuck node: re-solve (c 1, q 0.1), expert (c 2, q 0.5), panel (c 4, q 0.4), requester (c 6, q 0.9, the cost including the requester’s attention). The habitual order re-solve, panel, expert, requester costs 7.3; the q/c order expert, requester, re-solve, panel costs 5.23. Diagnosis raises q for the right rung, which is why it comes first. Permissions bound the order: a rung that contacts a person passes its gates (INV-09), and an authority-stuck decision goes to whoever holds the rights, never to a majority of agents or to a leader without them (DC4-130). The requester is reached with a v1 VIII.5 decision request plus the stuck kind, what was tried at each rung, and what would unstick it (DC4-129).

```mermaid
flowchart LR
  K["Diagnosed kind"] --> Q["Estimate q and c per rung"]
  Q --> O["Order rungs by q over c, within permissions"]
  O --> T["Try next rung with its budget"]
  T --> M{"E1 shows progress?"}
  M -- yes --> D["Resume solving"]
  M -- no --> N{"Rungs left?"}
  N -- yes --> T
  N -- no --> R["Decision request to requester"]
```

## IX.4 The authority gradient

Crew resource management (CRM) came from accidents where someone saw the danger and the captain did not hear it. At Tenerife in 1977 the KLM flight engineer asked whether the Pan Am aircraft was clear of the runway and the captain overrode him. On United 173 in 1978 the crew circled over Portland working a landing gear problem until the fuel ran out, although fuel had been raised; the NTSB report on it led to CRM training. The lesson is a gradient: too steep, and juniors stay silent; too flat, and nobody decides.

Agents add sycophancy: a generalist given the leader’s hypothesis tends to elaborate it, and a model tends to agree with whoever framed the question. Guards:

- **Leader speaks last.** Each generalist records its estimate before seeing the leader’s or any other’s (INV-11, DC4-131).
- **Two-challenge rule.** Adapted from medical CRM: a generalist that raises a load-bearing concern twice without a cited answer sends it one rung up by itself, and the leader may not block it (DC4-132). Graded assertiveness (probe, alert, challenge, emergency) is the expected form.
- **Against the flat gradient.** The leader decides by the declared deadline on the best evidence. Unanimity is not required, and waiting for it is “consensus by attrition”. Dissent is recorded, not argued away (INV-07, DC4-133).

## IX.5 When many agents form a crowd

Surowiecki’s conditions for a wise crowd: diversity of private information, independence, decentralisation, sound aggregation. Each can be measured.

**E3 Diversity prediction theorem.** For estimates s\_i of truth θ with mean c (Page):

```latex
(c-\theta)^2 = \frac{1}{n}\sum_{i=1}^{n}(s_i-\theta)^2 - \frac{1}{n}\sum_{i=1}^{n}(s_i-c)^2
```

Proof: write s\_i − θ = (s\_i − c) + (c − θ) and square; the cross term sums to zero because the s\_i − c sum to zero. Estimates 10, 14, 18 with truth 15: average error 11.67, diversity 10.67, crowd error 1. It is an identity, so it cannot say diversity helps; diversity helps only if it is not bought with larger individual error.

**E4 Crowd error with shared error.** If estimates share a bias b and have error variance σ² with mean pairwise correlation ρ:

```latex
\mathbb{E}(c-\theta)^2 = b^2 + \sigma^2\Big(\rho + \frac{1-\rho}{n}\Big) \ \xrightarrow{\ n\to\infty\ }\ b^2 + \rho\,\sigma^2
```

With σ = 10: at ρ = 0.6, ten agents give 64 and infinitely many give 60, against 100 for one; at ρ = 0.1, ten give 19. Agents on one base model have high ρ and a common b. A group whose mean pairwise error correlation exceeds `dc4.min_crowd_independence` is treated as one judge with n\_eff = n/(1 + (n − 1)ρ) (v2 IV E8), at most 2 at the default (DC4-134).

**E5 Condorcet jury theorem under correlation.** Independent voters each right with p > 1/2 make majority accuracy tend to 1. In a simple common-cause model where, with probability ρ, all voters copy one shared judgment:

```latex
P_n(\text{majority right}) = \rho\,p + (1-\rho)\sum_{k > n/2}\binom{n}{k}p^{k}(1-p)^{n-k} \ \xrightarrow{\ n\to\infty\ }\ \rho\,p + (1-\rho)\,\mathbb{1}[p > \tfrac12]
```

With p = 0.6, eleven independent voters are right 75% of the time; with ρ = 0.5 they are right 68%, and no crowd size passes 80%. If a shared flaw puts p below 1/2 (p = 0.45), the independent majority is right only 37% at n = 11 and tends to 0: the crowd amplifies the error. v2 VI.5 covered Condorcet cycles in ranking; this is the jury theorem, and its premises (independence, p above 1/2 on this question class) are checked on resolved items before a vote is used as evidence (DC4-135).

## IX.6 Cascades and herding

In an information cascade (Bikhchandani, Hirshleifer and Welch 1992), agents act in sequence, each with a private signal right with probability q > 1/2, each seeing earlier actions. Once one action leads by two, the next agent’s posterior favours it whatever its own signal, so it copies, and so does everyone after: private information stops flowing.

**E6 Chance of a wrong cascade.** With the tie rule that an indifferent agent follows its own signal, agents decide in pairs: two right starts a correct cascade, two wrong a wrong one, a split resets:

```latex
P(\text{wrong cascade}) = \frac{(1-q)^2}{q^2 + (1-q)^2}
```

With q = 0.7 the whole crowd locks onto the wrong answer 15.5% of the time, and with q = 0.6, 30.8%, however large the crowd. Agents reading each other in a shared thread are this process. The guard is structural: hide earlier answers until every agent has recorded its own; where visibility cannot be avoided, aggregate the recorded private judgments, never the public actions (DC4-136).

```mermaid
sequenceDiagram
  participant L as Leader
  participant A as Agent A
  participant B as Agent B
  participant C as Agent C
  L->>A: question and evidence, no other answers
  L->>B: question and evidence, no other answers
  L->>C: question and evidence, no other answers
  A-->>L: sealed estimate
  B-->>L: sealed estimate
  C-->>L: sealed estimate
  L->>L: pool by E7, record spread
  L->>A: pooled view, invite rebuttal with new evidence only
```

## IX.7 Aggregating judgments

**E7 Extremised log-odds pooling.** With common prior π and a = `dc4.extremize_a`:

```latex
\operatorname{logit} p^{*} = \operatorname{logit}\pi + a\cdot\frac{1}{n}\sum_{i=1}^{n}\big(\operatorname{logit} p_i - \operatorname{logit}\pi\big), \qquad 1 \le a \le n_{\mathrm{eff}}
```

Why the bounds: if each of n agents holds independent evidence with log-likelihood ratio ℓ\_i, Bayes gives a posterior log-odds of logit π + Σℓ\_i, which is n times the mean, so a = n; if all hold the same evidence, the mean is already right and a = 1. Averaging probabilities therefore underweights independent evidence, which is why extremising improved aggregates of forecasters in the Good Judgment Project (Baron et al. 2014; Satopää et al. 2014). Worked example, π = 0.5: agents at 0.70, 0.75 and 0.80 pool to 0.75 with a = 1 and 0.90 with a = 2. Overlap is rarely known, so a stays 1 unless a larger value improved a proper score on at least `dc4.min_calibration_n` resolved questions (DC4-137).

**Delphi** (RAND, 1950s) runs anonymous rounds with feedback of group statistics and reasons. Later rounds converge partly by social pull, so the round-1 independent estimates stay in the record and the shift is reported; convergence alone is not evidence (DC4-138).

**E8 Market scoring reward.** Hanson’s logarithmic market scoring rule pays an agent that moves the consensus from p\_old to p\_new on outcome o:

```latex
\mathrm{reward} = \ln p_{\mathrm{new}}(o) - \ln p_{\mathrm{old}}(o)
```

Moving 0.6 to 0.8 earns 0.29 if the event happens and loses 0.69 if not. Copying the consensus earns exactly zero, so the rule pays for new information and gives herding nothing (DC4-140).

## IX.8 Expert or crowd

Hong and Page (2004) showed in a model that diverse problem solvers can beat the individually best, when the problem is hard, every solver capable, the pool large and heuristics truly different. Thompson (2014) argued the result is weaker than its popular reading. Diversity must lie in heuristics that reach different optima, not in noise; prompt variants of one model may not differ where it matters.

| Use | When |
| --- | --- |
| Expert (Part VIII) | High-validity domain with feedback (Kahneman and Klein), specialist knowledge needed, crowd shares a blind spot |
| Crowd | Estimation or forecasting, private information spread out, measured ρ at most `dc4.min_crowd_independence` |
| Both | Pool the expert at its record weight with the crowd’s n\_eff (Part VIII E3) |

The choice and its reasons (domain validity, measured ρ, records) are recorded (DC4-139).

## IX.9 Rules

| ID | Rule | Level | Mode | Check |
| --- | --- | --- | --- | --- |
| DC4-125 | Every team node computes Δ\_t each round and declares stuck by E1 (progress below `dc4.stuck_progress_eps` for `dc4.stuck_window` rounds, a repeated plan, or oscillation), recording the trigger | 3 | MUST | R |
| DC4-126 | A stuck declaration names one kind from IX.2 with its evidence before any unsticking move; adding budget to the same plan is not a move | 3 | MUST | R |
| DC4-127 | The first unsticking move is the one IX.2 gives for the diagnosed kind; any other first move carries a recorded reason | 4 | MUST | R |
| DC4-128 | Each unsticking attempt has its own budget and is re-measured by E1; an attempt that fails climbs the ladder | 3 | MUST | R |
| DC4-129 | Ladder rungs are ordered by q/c within permissions (E2); the requester is reached with a v1 VIII.5 decision request that adds the stuck kind, what each rung tried and what would unstick the node | 2 | MUST | R |
| DC4-130 | A decision outside the leader’s rights goes to the holder of those rights; it is never taken by the leader alone or by a majority of agents | 1 | MUST | V |
| DC4-131 | In every team judgment each generalist records its estimate before seeing the leader’s or any other agent’s, and the leader states its view last (INV-11) | 2 | MUST | R |
| DC4-132 | A load-bearing concern raised twice without a cited answer goes one rung up by itself; the leader may not block it | 2 | MUST | R |
| DC4-133 | The leader decides by the declared deadline on the best evidence; unanimity is never a precondition, and dissent is recorded (INV-07) | 3 | MUST | R |
| DC4-134 | A group counts as a crowd only if its mean pairwise error correlation, measured on resolved items or else set to `dc4.source_corr_default`, is at most `dc4.min_crowd_independence`; otherwise it counts as one judge with n\_eff | 2 | MUST | R |
| DC4-135 | A majority of agents is evidence for a load-bearing claim only when the independence check passes and members’ accuracy on resolved items of the class exceeds 1/2; vote counts are reported with n\_eff | 2 | MUST | R |
| DC4-136 | Earlier answers are hidden until every agent has recorded its own; where sequential visibility cannot be avoided, recorded private judgments are aggregated, never public actions | 2 | MUST | R |
| DC4-137 | Probabilities are pooled in log-odds (E7) with a = `dc4.extremize_a` = 1 unless a larger a, at most n\_eff, improved a proper score on at least `dc4.min_calibration_n` resolved questions | 3 | MUST | R |
| DC4-138 | Iterated rounds (Delphi) keep round-1 independent estimates in the record and report the shift; convergence alone is never evidence | 4 | MUST | R |
| DC4-139 | The choice of expert, crowd or both for a judgment is recorded with domain validity, measured correlation and track records | 4 | MUST | R |
| DC4-140 | The agent MAY weight or reward panel members by a logarithmic market scoring rule (E8), so that repeating the consensus earns nothing | 5 | MAY | R |
