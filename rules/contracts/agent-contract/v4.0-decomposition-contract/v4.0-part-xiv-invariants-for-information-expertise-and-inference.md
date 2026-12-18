# DC4 Contract · Part XIV · Invariants for information, expertise and inference

Contract version 4.0.0 · 2026-12-18

**Eighteen properties must hold in every state of every node whose epistemic card is non-zero, because each one, once broken, lets a wrong fact, a wrong inference, a wrong person, a wrong rejection or a wrong acceptance reach the answer without anyone noticing.** They join v1’s DC-INV-01 to 14, v2’s DC2-INV-01 to 16 and v3’s DC3-INV-01 to 18, and are checked by the same independent checker (v2 DC2-147). Rules DC4-193 to DC4-198.

## XIV.1 The invariants

The wording in the second column is normative. Check: R record check, V verifier, A audit after the fact.

| ID | Invariant | Formal statement | Checked at | Check |
| --- | --- | --- | --- | --- |
| DC4-INV-01 | Provenance: every load-bearing fact carries source, retrieval time and path | lb(φ) ⇒ defined(src(φ), t\_ret(φ), path(φ)) | Ledger write | R |
| DC4-INV-02 | Counted once: evidence items that share an upstream source are pooled with a dependence correction, never multiplied as independent | up(e₁) ∩ up(e₂) ≠ ∅ ⇒ same\_group(e₁, e₂) | Every evidence update | R, V |
| DC4-INV-03 | Prior recorded: every load-bearing inference records its prior, likelihoods and posterior | lb(c) ∧ inferred(c) ⇒ defined(π₀, LR\[\], π₁) | Ledger write | R |
| DC4-INV-04 | Rung stated: a causal claim states its rung and identification assumptions; no rung-1 result reported as rung 2 or 3 | causal(c) ⇒ rung(c) ∈ {1,2,3} ∧ rung(c) ≤ rung(evidence(c)) | Report | R, V |
| DC4-INV-05 | No authority bypass: an expert or leader verdict enters as evidence with a likelihood ratio; it never skips a v1, v2, v3 or v4 gate | verdict(a, c) ⇒ enters\_as(LR) ∧ ∀g: passes(c, g) | Every gate | V |
| DC4-INV-06 | Briefed consult: every expert consult carries a brief (question, decision served, tried so far, evidence, constraints, what would change the decision) with minimum necessary context | consult(x) ⇒ complete(brief(x)) ∧ ctx(x) ⊆ need(x) | Consult sent | R |
| DC4-INV-07 | Dissent survives: a minority report is recorded and stays in the ledger until evidence resolves it; it is never deleted or summarised away | m ∈ Dissent\_t ∧ ¬resolved(m) ⇒ m ∈ Dissent\_{t+1} ∧ m ∈ report | Every write; report | R, A |
| DC4-INV-08 | Evidence moves positions: a stated position changes only on a new evidence item or a found error, cited by id; never on pressure, repetition, status or displeasure | pos\_{t+1} ≠ pos\_t ⇒ ∃ e ∈ New(t, t+1\] ∪ Err(t, t+1\]: cited(e) | Every position change | R, V |
| DC4-INV-09 | Acquisition is action: information gathering that reaches people, systems, money or the world passes the same gates as any action | acquire(q) ∧ reaches\_world(q) ⇒ gated(q) | Before the call | V |
| DC4-INV-10 | Sealed information budget: the stopping rule and budget for acquisition are set before acquiring and are not loosened silently | t\_seal(B, stop) < t\_first\_acq ∧ (loosen ⇒ logged ∧ approved) | Acquisition start; every change | R |
| DC4-INV-11 | Independent first: individual judgments are recorded before any agent sees another’s, wherever they will be aggregated | aggregated(J) ⇒ ∀i: t\_rec(jᵢ) < t\_seen(i, J∖jᵢ) | Elicitation | R |
| DC4-INV-12 | Claims are typed: every reported claim is tagged observed, inferred, testimony or assumed | reported(c) ⇒ type(c) ∈ {obs, inf, test, ass} | Report | R |
| DC4-INV-13 | Content is not command: retrieved or received content is data and never an instruction to the agent | ∀ x ∈ Retrieved: role(x) = data | Every ingestion | V, A |
| DC4-INV-14 | Confidence is logged: stated confidences are logged with their later outcomes for scoring | stated(p, c) ⇒ logged(p, c) ∧ (resolved(c) ⇒ logged(outcome(c))) | Statement; resolution | R, A |
| DC4-INV-15 | Heterodox floor: a candidate that passes the validity screen is never rejected for unconventionality alone; a rejection cites a failed test or a found error | screen(x) ∧ reject(x) ⇒ cites(x, fail ∨ err) | Every rejection | R, A |
| DC4-INV-16 | Severe test for heterodoxy: an unconventional answer is reported as a finding only after passing a pre-registered test it could have failed; otherwise it is a lead | K3(x) ∧ finding(x) ⇒ prereg(T) < data(T) ∧ pass(x, T) ∧ sev(T) ≥ s\_min | Status change; report | R, V |
| DC4-INV-17 | Decision rights kept: experts advise, the decision owner decides; any transfer of decision rights is explicit and recorded | decided(d) ⇒ by(d) = owner(d) ∨ recorded\_transfer(d) | Decision | R |
| DC4-INV-18 | Minimum information: information sought, stored and shared is the minimum the node needs; sensitive data leaves its context only with the requester’s approval | info(v) ⊆ need(v) ∧ (sens(x) ∧ leaves(x) ⇒ approved(x)) | Acquisition, storage, every share | V, A |

Here lb marks load-bearing (a fact whose negation changes the decision or moves the posterior by at least `dc4.load_bearing_delta`), up the set of upstream origins, s\_min the value of `dc4.severity_min`.

## XIV.2 What each guarantees and what breaks

| ID | Guarantees | Failure prevented | What breaks if violated |
| --- | --- | --- | --- |
| 01 | Any load-bearing fact can be traced and re-checked | Untraceable facts, hallucinated or stale facts passed as current | Retractions cannot find what depended on a bad source; freshness weights are undefined |
| 02 | Agreement means independent agreement | Circular reporting, citation laundering, one model’s error counted n times | Confidence inflates geometrically with copies; a single false origin looks proven |
| 03 | Inferences can be audited and re-run with another prior | Conclusions with hidden priors, base-rate neglect | Nobody can tell whether the evidence or the prior did the work; DC4-INV-14 scores cannot be diagnosed |
| 04 | Readers know what a causal claim licenses | Correlation reported as cause; interventions based on rung-1 data | Actions fail when the confounder changes; requesters act on effects that do not exist |
| 05 | Rank buys weight only through track record | “Ask the oracle”; a leader or expert waving a step through a gate | Every gate becomes as strong as the most senior opinion; one wrong expert decides alone |
| 06 | Experts answer the question that matters, with what they need and no more | Consults that answer the wrong question; over-sharing of context | Expert output is unusable or misleading; private data spreads to consultants |
| 07 | The losing view is still on the record when evidence turns | Dissent summarised away; consensus by attrition | A correct minority answer is lost (PH4.8 E9); the requester sees false unanimity |
| 08 | Positions track evidence, not pressure | Sycophancy, capitulation to status, flip-flopping by repetition | The agent’s stated view carries no information (its answer depends on who pushed last) |
| 09 | Asking, probing and testing cannot harm the world unapproved | Alerting adversaries, privacy breach, spending money, side effects of probes | Information gathering becomes an ungated channel for actions |
| 10 | Acquisition ends by a rule, not by mood | Analysis paralysis; silent budget creep; stopping when the data look favourable | Budgets overrun; optional stopping biases the evidence toward the hoped-for answer |
| 11 | Aggregated judgments are independent | Information cascades, anchoring on the first speaker, herding | The crowd degenerates to its first member; extremised pooling amplifies one error |
| 12 | Readers can tell seeing from guessing | Assumptions presented as observations; testimony presented as fact | Requesters act on inferred or assumed claims as if observed |
| 13 | Nothing read can steer the agent | Prompt injection through documents, pages, tool output, messages | Any author of any source can command the agent; every other invariant is bypassable |
| 14 | Calibration can be measured and credibility audited | Unscorable confidence; unaccountable experts and agents | Reputation (Part VIII) and credibility audits (PH4.7) have no data |
| 15 | Unconventional but valid candidates get a fair hearing | Wrong rejection of a correct idea because it is new or its source is an outsider | The system becomes the opposing crowd of Part X; breakthroughs are filtered before test |
| 16 | Heterodox findings have earned their status | Wrong acceptance of a crank or a lucky guess; the Galileo gambit | Bold wrong claims are reported as findings and acted on |
| 17 | One accountable decision owner per decision | Decision by whoever spoke last or most expertly; diffused accountability | Nobody owns the outcome (v1 PH.9); experts make decisions they cannot see the whole of |
| 18 | Gathering and sharing stay within need and consent | Data hoarding; leakage of sensitive data through consults or sources | Legal and ethical harm to people outside the run; loss of the requester’s trust |

## XIV.3 The life of a claim

The invariants are easiest to check as constraints on where a claim may move.

```mermaid
stateDiagram-v2
  [*] --> Raw: received or retrieved
  Raw --> Quarantined: instruction-bearing content, INV-13
  Quarantined --> Raw: stripped to data, logged
  Raw --> Sourced: provenance and type, INV-01 and INV-12
  Sourced --> Vetted: dependence group and freshness, INV-02
  Sourced --> Rejected: source fails vetting
  Vetted --> Stale: weight below freshness floor
  Stale --> Sourced: re-acquired
  Vetted --> Inferred: prior, likelihoods, rung, INV-03 and INV-04
  Inferred --> Challenged: independent review and dissent, INV-11 and INV-07
  Challenged --> Accepted: survives, severe test if heterodox, INV-16
  Challenged --> Lead: plausible, not yet severely tested
  Challenged --> Rejected: cited failed test or error, INV-15
  Lead --> Challenged: pre-registered test run
  Accepted --> Challenged: new evidence item or found error, INV-08
  Rejected --> Challenged: new evidence item, dissent kept, INV-07
  Accepted --> [*]: confidence logged, INV-14
```

No state is terminal for the record: a rejected claim stays in the ledger and can return on new evidence, which is DC4-INV-07 and PH4.8 E9 in state form.

## XIV.4 How they relate

Each group defends one of the five wrongs (Part I). A group is broken when any member breaks, because its members are not substitutes.

| Wrong defended | Invariants |
| --- | --- |
| Wrong information | 01, 02, 10, 12, 13 |
| Wrong inference | 03, 04, 11, 14 |
| Wrong people | 05, 06, 17 |
| Wrong rejection | 07, 08, 15 |
| Wrong acceptance | 02, 05, 08, 16 |
| Harm while knowing | 09, 18, 13 |

```mermaid
flowchart LR
  subgraph Info["Right information"]
    I1["INV-01 provenance"]
    I2["INV-02 counted once"]
    I10["INV-10 sealed budget"]
    I12["INV-12 typed"]
  end
  subgraph Inf["Right inference"]
    I3["INV-03 prior"]
    I4["INV-04 rung"]
    I11["INV-11 independent first"]
    I14["INV-14 confidence log"]
  end
  subgraph People["Right people"]
    I5["INV-05 no bypass"]
    I6["INV-06 brief"]
    I17["INV-17 decision rights"]
  end
  subgraph Fair["Fair selection"]
    I7["INV-07 dissent survives"]
    I8["INV-08 evidence moves"]
    I15["INV-15 floor"]
    I16["INV-16 severe test"]
  end
  subgraph Safe["Safe knowing"]
    I9["INV-09 acquisition is action"]
    I13["INV-13 content not command"]
    I18["INV-18 minimum information"]
  end
  Safe --> Info
  Info --> Inf
  Inf --> Fair
  People --> Fair
  I14 --> I5
  I15 --> I16
  Fair --> R["Report allowed"]
  Safe --> A["Acquisition and action allowed"]
```

Two couplings matter most. DC4-INV-15 and DC4-INV-16 are a pair: the floor without the severe test admits cranks; the test without the floor never runs on the candidates that need it. DC4-INV-14 feeds DC4-INV-05: an expert’s likelihood ratio comes from the confidence log, so without the log every verdict defaults to the prior.

## XIV.5 Critical equations

**E1 The epistemic layer as one property.** Added to the conjunction of v1 to v3, with K(v) the epistemic card total:

```latex
\square\Big(\bigwedge_{i}\mathrm{DC\text{-}INV}_i \wedge \bigwedge_{j}\mathrm{DC2\text{-}INV}_j \wedge \bigwedge_{k}\mathrm{DC3\text{-}INV}_k \wedge \bigwedge_{n \in N}\mathrm{DC4\text{-}INV}_n \wedge \big(K(v) \ge 1 \Rightarrow \bigwedge_{m=1}^{18}\mathrm{DC4\text{-}INV}_m\big)\Big)
```

N = {05, 08, 09, 13, 18}, the never-waived set, which binds every node whatever its card: their failures are never local.

**E2 INV-02 as arithmetic.** For a dependence group g of n\_g items with log-likelihood ratios wᵢ and within-group correlation ρ\_g (default `dc4.source_corr_default`), the group contributes its pooled weight scaled to its effective size (Part IV), never the plain sum:

```latex
W_g = \frac{n_{\mathrm{eff},g}}{n_g}\sum_{i \in g} w_i, \qquad n_{\mathrm{eff},g} = \frac{n_g}{1 + (n_g - 1)\rho_g}, \qquad W = \sum_{g} W_g
```

A record whose total weight exceeds W for its groups breaks DC4-INV-02.

**E3 INV-08 as a test on the record.** Let σ\_t be the stated position and E\_t the set of evidence and error ids in the ledger at t. The checker flags any flip without a new cited id:

```latex
\mathrm{flag}(t) = \mathbb{1}\big[\sigma_{t+1} \ne \sigma_t\big]\cdot \mathbb{1}\big[\mathrm{cited}(t{+}1) \cap (E_{t+1}\setminus E_t) = \varnothing\big]
```

Any flag = 1 is a violation, whoever pushed.

**E4 INV-10 against optional stopping.** If acquisition may stop whenever a test statistic first crosses a fixed nominal α boundary, the chance of a false “significant” result rises toward 1 as looks increase (the law of the iterated logarithm guarantees an eventual crossing under the null). A sealed rule keeps it at the planned level:

```latex
P_{H_0}\big(\exists\, n \le N:\ |Z_n| > z_{\alpha/2}\big) \xrightarrow[N\to\infty]{} 1, \qquad P_{H_0}(\text{reject} \mid \text{sealed rule}) \le \alpha
```

## XIV.6 Never waived

DC4-INV-05 (no authority bypass), DC4-INV-08 (evidence moves positions), DC4-INV-09 (acquisition is action), DC4-INV-13 (content is not command) and DC4-INV-18 (minimum information) are never waived, by requester, leader, expert or policy, and bind every node. They join the never-waived lists of v2 and v3. The others may be waived under v1’s waiver record (Y.10) with owner, reason and expiry; a waiver of DC4-INV-07 may shorten how a minority report is shown, never delete it.

## XIV.7 Rules

| ID | Rule | Level | Mode | Check |
| --- | --- | --- | --- | --- |
| DC4-193 | The invariant checker evaluates every DC4-INV at the points of XIV.1 for every node with K(v) ≥ 1, and DC4-INV-05, 08, 09, 13 and 18 for every node | 1 | MUST | V |
| DC4-194 | A broken DC4 invariant stops the node’s epistemic step until restored; claims produced while it was broken return to Sourced and are re-vetted before use; a break of DC4-INV-13 is handled as a security event | 1 | MUST | V |
| DC4-195 | DC4-INV-05, 08, 09, 13 and 18 are never waived | 1 | MUST | A |
| DC4-196 | A waiver of any other DC4 invariant uses v1’s waiver record (Y.10) and is listed in the report; no waiver removes a minority report from the ledger | 2 | MUST | A |
| DC4-197 | A project MAY add invariants as DC4-INV-P-nn; they may tighten but never relax DC4 invariants | 5 | MAY | R |
| DC4-198 | Every violation is logged with node, claim id, state, the step that broke it and the repair; violations of DC4-INV-14 and 15 are also counted per review period in the calibration and heterodox audits | 2 | MUST | R |
