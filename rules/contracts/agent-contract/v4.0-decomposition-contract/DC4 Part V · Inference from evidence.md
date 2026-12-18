# DC4 Contract · Part V · Inference from evidence

Contract version 4.1.0 · 2026-12-18

**Facts do not speak; an agent turns them into a conclusion by an inference that has a prior, a weight for each item of evidence and a rule for combining them, and every one of those can be wrong in a way that no single fact reveals: evidence that fits every hypothesis proves nothing, evidence counted twice proves too much, a prior of zero can never be moved, and the true answer may be a hypothesis nobody wrote down.** v1 names the kinds of reasoning (v1 L.2), keeps abduction and analogy as hypotheses (v1 L.4), grades evidence (v1 X.3) and states confidence (v1 X.4); v2 forbids weighting by direction (v2 IV E7, DC2-039). This part gives the arithmetic of belief, the matrix of competing hypotheses, the handling of priors and the limits of a chain. Rules DC4-059 to DC4-076, and DC4-265 to DC4-268 added in 4.1.

## V.1 Belief in log-odds: the evidence ledger

Bayes’ rule is clearest in odds. For a hypothesis H and evidence e:

**E1 Odds form of Bayes.** Posterior odds are prior odds times the likelihood ratio of the evidence:

```latex
\frac{P(H \mid e)}{P(\neg H \mid e)} = \frac{P(H)}{P(\neg H)} \cdot \Lambda(e), \qquad \Lambda(e) = \frac{P(e \mid H)}{P(e \mid \neg H)}, \qquad \operatorname{logit} P(H \mid e) = \operatorname{logit} P(H) + \ln \Lambda(e)
```

Taking logarithms turns multiplication into addition, which is why the contract keeps belief as a running sum. Turing and Good, breaking Enigma traffic at Bletchley Park, measured the log of a likelihood ratio in bans (base 10) and decibans (a tenth of a ban, about the smallest change a person notices). Good later called it the weight of evidence and showed that its expectation is never negative when the hypothesis is true.

**E2 Weight of evidence and its expectation.** The weight of an item in decibans, and the expected weight a test yields in favour of the truth, which is a Kullback-Leibler divergence:

```latex
W(H : e) = 10 \log_{10} \Lambda(e)\ \text{dB}, \qquad \mathbb{E}_{e \sim P(\cdot \mid H)}\big[\ln \Lambda(e)\big] = D_{\mathrm{KL}}\big(P(\cdot \mid H)\,\|\,P(\cdot \mid \neg H)\big) \ \ge\ 0
```

The first form is the ledger’s unit. The second is how the agent chooses tests: the expected weight of a test is its diagnosticity before it is run, so the test with the largest expected weight per unit cost is run first (with Part III’s VOI deciding whether to run any).

**Worked example.** A fault hypothesis starts at 1% (−20.0 dB). Three log lines arrive with likelihood ratios 5, 4 and 3 (+7.0, +6.0, +4.8 dB). The sum is −2.2 dB, odds 0.61, probability 0.38. Three “strong” clues leave the hypothesis less likely than not, because the prior was low. An agent that reports “the evidence points to H” here has confused the direction of the evidence with the state of belief (DC4-060).

```mermaid
flowchart LR
  P["Prior from a reference class, clamped by dc4.prior_floor"] --> L["Ledger: logit"]
  E["Evidence item with provenance"] --> T{"Typed? observed, testimony, inferred, assumed"}
  T --> D{"Shares a root or cause with items already entered?"}
  D -- no --> W["Add ln Lambda"]
  D -- yes --> C["Add conditional ln Lambda given the group, E3"]
  W --> L
  C --> L
  L --> K{"Catch-all mass rising?"}
  K -- yes --> H["Generate new hypotheses, V.4"]
  K -- no --> S{"Decision robust across the prior interval? E8"}
  S -- yes --> R["Report posterior with interval"]
  S -- no --> A["Acquire the most diagnostic item, Part III"]
  A --> E
```

## V.2 Dependence: the one assumption that addition hides

Adding log likelihood ratios is valid only when items are conditionally independent given each hypothesis. The exact rule never needs that assumption:

**E3 Chain rule for evidence and dependence-corrected pooling.** The joint ratio is a product of conditional ratios, and for m items whose log-ratios behave like equicorrelated signals with correlation ρ the pooled weight shrinks by the effective count:

```latex
\Lambda(e_1, \dots, e_m) = \prod_{i=1}^{m} \frac{P(e_i \mid H, e_{<i})}{P(e_i \mid \neg H, e_{<i})}, \qquad W_{\text{pool}} \approx \frac{\sum_{i=1}^{m} W_i}{1 + (m-1)\rho}
```

The second form follows when each item is a noisy reading of the same underlying signal with correlated noise: the sufficient statistic is their mean, whose precision is that of n\_eff = m/(1 + (m − 1)ρ) items (Part IV E3, MA4.3). Items in one dependence group (shared source root, shared instrument, shared model, shared upstream cause) are pooled this way with ρ from the source graph, or `dc4.source_corr_default` when unknown; items in different groups add (INV-02, DC4-061). Four agreeing reports from one group at ρ = 0.5, each +6 dB, give +9.6 dB, not +24 dB.

**Explaining away.** Dependence also arises from the hypotheses themselves. Two independent causes A and B of an effect E become dependent once E is observed. Let P(A) = P(B) = 0.1 and E occur exactly when A or B does. Then P(A | E) = 0.1/0.19 = 0.53, but P(A | E, B) = 0.10: confirming the other cause sends A straight back to its prior. An agent that, after confirming B, still holds A at 0.53 because “the symptoms fit A” has double-counted E. The ledger therefore records which hypotheses each item supports, and confirming one cause triggers a recomputation of its rivals (DC4-062).

```mermaid
flowchart TD
  A["Cause A: config change"] --> E["Effect: outage"]
  B["Cause B: upstream failure"] --> E
  E --> O["Observed: outage seen"]
  O --> Q{"B confirmed?"}
  Q -- yes --> R["A falls back toward its prior: explained away"]
  Q -- no --> S["A and B both raised"]
```

## V.3 Competing hypotheses and diagnosticity

Inference to the best explanation (v1 L.4 treats its output as a hypothesis; PH4.5 gives the philosophy) is made operational by the analysis of competing hypotheses (ACH), set out by Heuer for intelligence analysts: list every plausible hypothesis, list every item of evidence, mark how likely each item is under each hypothesis, and attend to the items that tell hypotheses apart. Heuer’s key observation was that analysts give most weight to the evidence that is most vivid or most consistent with their favourite, while the evidence that matters is the evidence that is inconsistent with some hypotheses and not others.

**E4 Diagnosticity.** The diagnosticity of item e between hypotheses H\_i and H\_j is the log-ratio of its likelihoods, and its value for the whole set is the largest such gap:

```latex
\delta_{ij}(e) = \ln \frac{P(e \mid H_i)}{P(e \mid H_j)}, \qquad \Delta(e) = \max_{i,j} \big|\delta_{ij}(e)\big|, \qquad \Delta(e) = 0 \iff P(e \mid H_i) \text{ equal for all } i
```

An item consistent with every hypothesis has Δ = 0 and moves nothing, however much it “supports” the favourite. The ACH matrix is kept as a likelihood table, not as ticks and crosses, and the hypotheses are ranked by posterior, with the most inconsistent evidence listed for each (DC4-063). Hypotheses that no available item separates (all δ\_ij near zero) are reported as tied, which is v2 PH2.5’s discriminating-test duty in numbers.

| ACH step | Agent action | Record |
| --- | --- | --- |
| 1 Hypotheses | At least `dc2.min_live_hypotheses` named, plus the catch-all (V.4) | Hypothesis list |
| 2 Evidence | Every item, including absences (v1 X.5) and assumptions | Evidence items with type |
| 3 Likelihoods | P(e given H\_i) for each cell, from base rates where possible | Likelihood table |
| 4 Diagnosticity | Drop Δ near 0 from the argument, keep in the record | Δ per item |
| 5 Posterior | E1 with dependence groups (E3) | Ledger |
| 6 Sensitivity | Which items, if wrong, would change the ranking (flip test) | Load-bearing items |
| 7 Milestones | What future observation would show the ranking is wrong | Watch list |

Explanatory virtues (simplicity, scope, mechanism) break ties only among hypotheses the likelihoods cannot separate; they never override a likelihood difference (DC4-064).

## V.4 The hypothesis nobody wrote down

A posterior is computed over the hypotheses listed. If the truth is not among them, every posterior is wrong, and confident. The contract therefore keeps a catch-all hypothesis H\_0 (“something not listed”) with explicit prior mass ε and a likelihood equal to the evidence’s probability under a broad background model P\_0.

**E5 Catch-all posterior.** The catch-all’s share grows when the named hypotheses explain the evidence worse than the background does:

```latex
P(H_0 \mid e) = \frac{\varepsilon\, P_0(e)}{\varepsilon\, P_0(e) + \sum_{i=1}^{n} \pi_i\, P(e \mid H_i)}, \qquad \varepsilon \ge \texttt{dc4.prior\_floor}
```

The ratio P\_0(e) over the best named likelihood is a surprise signal in the sense of v3 VIII. When the catch-all’s posterior rises across two or more updates, or exceeds the leader’s, the agent stops refining among the named hypotheses and generates new ones (DC4-065). Every reported posterior names the catch-all’s mass, so a reader can see how much belief went to “none of these”.

## V.5 Priors

A prior is a claim about the world before this evidence, and it needs a source like any claim (INV-03). The default source is a reference class: how often do cases like this one turn out this way (the outside view, v2 DP2-06). The reference class problem says that a case belongs to many classes with different base rates. The agent names at least two plausible classes and carries the range of their base rates as a prior interval rather than picking one (DC4-066).

**Cromwell’s rule.** Lindley named it after Cromwell’s plea to the Church of Scotland: “think it possible you may be mistaken”. By E1, a prior of 0 or 1 is fixed forever, since no finite likelihood ratio moves it. The contract clamps every prior and posterior into \[`dc4.prior_floor`, 1 − `dc4.prior_floor`\]. This matters for heterodox answers (Parts X and XI): a candidate given probability zero by consensus can never be rescued by evidence; one given 0.001 can.

**E6 Weight needed to reach a threshold.** The evidence a conclusion needs, in nats or decibans, before it may be acted on at threshold t:

```latex
W^{*} = \operatorname{logit}(t) - \operatorname{logit}(\pi), \qquad \pi = 0.001,\ t = 0.95: \ W^{*} = 2.94 + 6.91 = 9.85 \text{ nats} \approx 42.8\ \text{dB}
```

Stating W\* before collecting evidence turns “extraordinary claims require extraordinary evidence” into a number the agent can budget for (Part III) and that a critic can check.

**E7 Sensitivity of the posterior to the prior.** In logit space the posterior moves one for one with the prior, and in probability space the slope is:

```latex
\frac{\partial\, \operatorname{logit} P(H \mid e)}{\partial\, \operatorname{logit} \pi} = 1, \qquad \frac{\partial P(H \mid e)}{\partial \pi} = \frac{\Lambda}{\big(\pi \Lambda + 1 - \pi\big)^{2}}
```

**E8 Robustness interval.** The conclusion is robust when the decision is the same at both ends of the prior interval:

```latex
\big[\,p_{\text{lo}},\ p_{\text{hi}}\,\big] = \Big[\operatorname{logistic}\big(\operatorname{logit}\pi_{\text{lo}} + W\big),\ \operatorname{logistic}\big(\operatorname{logit}\pi_{\text{hi}} + W\big)\Big], \qquad \text{robust} \iff a^{*}(p_{\text{lo}}) = a^{*}(p_{\text{hi}})
```

A conclusion that flips inside the prior interval is reported as prior-dependent, with the prior that would flip it; it is not reported as what the evidence shows (DC4-067). Weak evidence leaves the prior in charge; strong evidence makes priors agree, which is the practical content of merging-of-opinions results (PH4 covers the theory).

## V.6 Partial pooling

Many inferences estimate a rate for a small group: the failure rate of one component, the accuracy of one source, the conversion of one segment. Estimating each group alone (no pooling) is noisy; using the overall rate (complete pooling) ignores real differences. A hierarchical model pools partially. v3 IX.2 uses one shrinkage factor for a winner; here each group gets its own, set by its sample size:

**E9 Partial pooling.** Group j’s estimate is a precision-weighted mix of its own mean and the population mean:

```latex
\hat\theta_j = \lambda_j\, \bar y_j + (1 - \lambda_j)\, \mu, \qquad \lambda_j = \frac{\tau^{2}}{\tau^{2} + \sigma^{2}/n_j}
```

τ² is the real spread between groups and σ² the noise within one. A source with 3 correct claims out of 3 does not have 100% reliability: with a population mean of 0.7 and few records, it shrinks most of the way to 0.7. Part VIII’s Beta reputation is the conjugate form of the same idea for source and expert reliability (DC4-068).

## V.7 Chains, relays and re-grounding

v1 MA.4 shows that a chain of m steps right with probability p each is right with probability p^m. Two further facts bind inference chains.

**Relays lose information.** A fact passed through k relays, each passing the report faithfully with probability φ and otherwise saying yes or no at random, reaches the agent with these rates (MA4.12, the data processing inequality, guarantees the ratio cannot grow):

**E10 Testimony through relays.** The relayed hit and false-alarm rates, and the ratio they leave:

```latex
r_k = \varphi^{k} r + \frac{1 - \varphi^{k}}{2}, \qquad f_k = \varphi^{k} f + \frac{1 - \varphi^{k}}{2}, \qquad \Lambda_k = \frac{r_k}{f_k} \xrightarrow{\ k \to \infty\ } 1
```

With r = 0.9, f = 0.1 and φ = 0.8, the direct ratio of 9 falls to 3.1 after two relays and 2.0 after four. Testimony that reached the agent second-hand is entered with its relay count, and a claim typed as testimony is never upgraded to observed by being repeated (INV-12, DC4-070).

**Inference steps compound.** Each inferred step (a cause from a symptom, an intent from an act, a forecast from a trend) adds error that the next step inherits. After `dc4.max_inference_chain` inferred steps without contact with an observation, the agent re-grounds: it finds an observable consequence of the current conclusion and checks it.

**E11 Reliability with re-grounding.** With per-step reliability p, segments of length L, and a grounding check that catches a wrong segment with probability s, the chance an error survives a segment is:

```latex
q_L = (1 - p^{L})(1 - s), \qquad P(\text{chain of } m \text{ steps clean}) \approx (1 - q_L)^{m/L}
```

With p = 0.9 and m = 15, no grounding leaves 0.21. Grounding every 5 steps with s = 0.8 leaves q\_5 = 0.08 and a clean chain with probability 0.77 (DC4-071).

## V.8 Testimony and observation are different kinds of evidence

| Type (INV-12) | Its likelihood ratio is bounded by | Upgraded by |
| --- | --- | --- |
| Observed | The instrument’s error rates | Reproduction by another method (v1 X.3 E4) |
| Testimony | The source’s r and f for this kind of claim (v1 PH.6 E6), cut by relays (E10) and copying (Part IV E4) | Observation of the same fact |
| Inferred | The weakest step and the chain length (E11) | Checking an observable consequence |
| Assumed | Nothing: Λ = 1 until tested | A test that could fail (v1 L.4) |

The agent’s own earlier conclusions enter as hypotheses, never as evidence (DC2-037); the same holds for another agent’s conclusion that rests on the same evidence the agent already holds, since entering it would count that evidence twice.

## V.9 Part map

```mermaid
flowchart LR
  IV["Part IV: evidence items with Lambda, roots, copy probability, as-of"] --> T["Type check, V.8"]
  VIII["Part VIII: expert verdicts as likelihood ratios"] --> T
  IX["Part IX: pooled crowd log-odds, independence measured"] --> J["Joining other agents' inferences, V.12.2"]
  T --> SEL{"Selection rule known? V.12.3"}
  SEL -- "random or full" --> DG["Dependence groups, E3, E14, E15"]
  SEL -- "advocate or unknown" --> ADJ["Selection-adjusted ratio E16, or existence proof only"]
  ADJ --> DG
  J --> DG
  DG --> LED["Ledger in log-odds, E1 and E2"]
  PRI["Prior: reference classes, interval, floor"] --> LED
  HS["Hypothesis set: partition plus catch-all, E12"] --> LED
  LED --> CA{"Catch-all rising? E5"}
  CA -- yes --> GEN["Carve a new hypothesis, E13"] --> HS
  CA -- no --> ROB{"Decision robust over prior interval? E8"}
  ROB -- yes --> OUT["Posterior, catch-all mass, load-bearing items"]
  ROB -- no --> III["Part III: buy the most diagnostic item"]
  OUT --> VI["Part VI: hypotheses that are causal get a rung"]
  OUT --> VII["Part VII: forecasts logged for proper scoring"]
  OUT --> X["Parts X and XI: heterodox candidates keep the floor"]
```

Evidence enters from Parts IV, VIII and IX. It is typed, checked for selection, grouped by dependence, then added to the ledger against a hypothesis set that stays open. Outputs go to Part VI when a hypothesis is causal, to Part VII for scoring, and to Parts X and XI when the leading answer is unconventional.

## V.10 Inputs, outputs and hand-offs

| Item | Comes from | Goes to | Record field | Failure if missing |
| --- | --- | --- | --- | --- |
| Evidence item with roots and copy probability | Part IV | Ledger | `evidence_item.dependence_group`, `sources` | Copies multiplied as independent items |
| Selection rule and denominator of each stream | Source of the stream, V.12.3 | Ledger entry | `evidence_item.selection_rule` | A curated sample read as a random one |
| Reference classes and prior interval | Parts II and VII records | Ledger | `inference_record.prior_source`, `sensitivity` | One convenient prior; robustness never tested |
| Catch-all prior from history | This part, E12 | Hypothesis set | `inference_record.prior.H_catch_all` | Catch-all set to the floor by habit; surprise never registers |
| Expert or crowd input as ratios | Parts VIII and IX | Ledger, prior applied once | `consult_result`, `inference_record.evidence` | Shared prior counted once per agent (DE4-60) |
| Posterior with catch-all mass | This part, DC4-075 | Decision owner, Part VII | `inference_record.posterior` | “None of the above” hidden inside the leader’s share |
| Load-bearing items and flip tests | This part, ACH step 6 | Part IV re-checks, report | `inference_record.sensitivity` | A wrong item quietly decides the answer |
| Action chosen, kept apart from belief | Decision owner, INV-30 | Record, Part XI | `decision.action`, `inference_record.posterior` | Acting on a cheap reversible step is reported as belief that H is true |

## V.11 Worked case end to end

**Case.** Checkout errors start at 14:02. A deploy went out at 14:00. The leader agent must decide what to do and what to report. The hypotheses are H1 bad deploy, H2 database saturation from load, H3 upstream DNS failure, and H0 the catch-all.

**Priors.** Of the last 40 incident nodes, the final cause lay outside the first hypothesis list in 5. By E12 the catch-all gets ε = 6/42 = 0.143. The rest is split by the reference-class rates of the three named causes (0.40, 0.35, 0.25), giving 0.343, 0.300 and 0.214.

| Step | Item | P(e given H1, H2, H3, H0) | H1 | H2 | H3 | H0 |
| --- | --- | --- | --- | --- | --- | --- |
| 0 | Priors |  | 0.343 | 0.300 | 0.214 | 0.143 |
| 1 | e1 errors start 2 minutes after the deploy | 0.8, 0.1, 0.1, 0.1 | 0.807 | 0.088 | 0.063 | 0.042 |
| 2 | e2 database CPU at 95% | 0.3, 0.9, 0.1, 0.2 | 0.720 | 0.236 | 0.019 | 0.025 |
| 3 | e3 second alert system fires on database latency | same instrument as e2, added 0 | 0.720 | 0.236 | 0.019 | 0.025 |
| 4 | e4 requester’s five failing requests, all on the payments path | chosen by the requester, existence only | 0.720 | 0.236 | 0.019 | 0.025 |
| 5 | e5 rollback at 14:20, errors persist | 0.1, 0.7, 0.8, 0.7 | 0.267 | 0.613 | 0.056 | 0.065 |
| 6 | e6 DNS probes from three regions resolve | 0.95, 0.95, 0.05, 0.95 | 0.282 | 0.647 | 0.003 | 0.068 |
| 7 | e7 query rate normal, connection pool at its maximum | 0.3, 0.1, 0.3, 0.6 | 0.442 | 0.338 | 0.005 | 0.215 |
| 8 | Carve H4 “connection leak in last week’s library upgrade”, s = 0.6 (E13) |  | 0.442 | 0.338 | 0.005 | 0.086, H4 0.129 |
| 9 | e8 pool full of idle-in-transaction connections | 0.05, 0.05, 0.05, 0.1, H4 0.9 | 0.135 | 0.103 | 0.001 | 0.052, H4 0.708 |

Four things in this run are the point of the part. e3 reads the same metric as e2, so it joins e2’s dependence group with correlation 1 and adds nothing (DC4-061). e4 was chosen by the requester to show the problem, so its selection rule is “worst examples I saw”. It proves that payments fail. It is not a sample of where failures fall (DE4-59). The rollback e5 is an intervention: it passed the action gate with the on-call owner’s approval (INV-09), and it moved belief more than any passive item. The catch-all rose on e5, e6 and e7, which triggered generation (DC4-065). H4 was carved out of the catch-all, so the named posteriors did not change at the carve.

**Report.** “Leading cause: connection leak from last week’s library upgrade, 0.71. Bad deploy 0.14, load saturation 0.10, something not listed 0.05. Load-bearing item: e8; if the idle connections came from a monitoring job, H4 falls back. Action taken: pool recycle, reversible, chosen at this credence because its cost is small (INV-30).” The action is a bet under a loss function. It is not a claim that H4 is true.

```mermaid
sequenceDiagram
  participant L as Leader agent
  participant G as Ledger
  participant O as Observability
  participant R as Requester
  participant C as On-call owner
  participant N as Hypothesis generator
  L->>G: priors with catch-all 0.143 from 5 of 40
  L->>O: read error onset and database metrics
  O-->>L: e1 and e2, e3 from the same instrument
  L->>G: e3 joins e2 group, adds nothing
  R-->>L: five failing requests, chosen by hand
  L->>G: e4 entered as existence only
  L->>C: ask approval to roll back, side effects named
  C-->>L: approved
  L->>O: errors after rollback
  O-->>L: e5 errors persist
  L->>G: catch-all rising over three updates
  L->>N: generate hypotheses outside the list
  N-->>L: H4 connection leak, carved at share 0.6
  L->>O: inspect the connection pool
  O-->>L: e8 idle-in-transaction connections
  L->>G: H4 0.71, catch-all 0.05, load-bearing item e8
```

## V.12 Deeper mechanics

### V.12.1 The open hypothesis set

DC4-INV-22 keeps a catch-all with non-zero prior until the node closes. E5 says how its posterior moves. Three further questions decide whether it works in practice: how big ε should be, what happens when a new hypothesis is found, and when the set may close.

**E12 Catch-all prior from history.** If u of the last N comparable nodes ended with an answer outside their first list, Laplace’s rule of succession gives:

```latex
\varepsilon = \max\!\Big(\texttt{dc4.prior\_floor},\ \frac{u + 1}{N + 2}\Big)
```

With no history (u = N = 0) this gives 0.5. That sounds large, and it should: a new kind of problem with no record is one where the first list is often wrong. The floor is a minimum, not a default.

**E13 Carving a new hypothesis out of the catch-all.** A new hypothesis takes a share s of the catch-all’s current mass. The named hypotheses are untouched:

```latex
P(H_{n+1} \mid e) = s \cdot P(H_0 \mid e), \qquad P'(H_0 \mid e) = (1 - s)\, P(H_0 \mid e), \qquad P'(H_i \mid e) = P(H_i \mid e)\ \ (1 \le i \le n)
```

Renormalising the named hypotheses to make room would be wrong. It would take belief from hypotheses the evidence supports and give it to one the evidence has not yet touched. Carving also keeps the catch-all alive at (1 − s) times its mass, so a second miss can still show.

```mermaid
stateDiagram-v2
  state "Open: partition plus catch-all" as OP
  state "Refining among named" as RF
  state "Catch-all alarm" as AL
  state "Generating new hypotheses" as GN
  state "Closing check" as CK
  state "Closed with residual stated" as CL
  [*] --> OP
  OP --> RF: priors set, E12 for the catch-all
  RF --> RF: update by E1 with dependence groups
  RF --> AL: catch-all rises over two updates or leads
  AL --> GN
  GN --> RF: carve by E13, check partition again
  RF --> CK: decision taken or deadline reached
  CK --> RF: catch-all mass still decisive
  CK --> CL: report names the residual mass
  CL --> [*]
```

Closing never sets the catch-all to zero. It records its final mass in the report, so a later reader can see how much belief went to “none of these”. Two conditions make the set valid before every update (DE4-57). The named hypotheses must be mutually exclusive, and the catch-all makes the set exhaustive. If “bad deploy” and “config error” can both be true, the set is split into “deploy without config error”, “config error without deploy” and “both”.

### V.12.2 Likelihood ratios under dependence

E3 assumes one correlation shared by both hypotheses. The dangerous case is dependence that differs between them. Two alarms may be independent when there is a real fault, but both fire together during a maintenance window when there is none. Then the pair is weaker than either item suggests, and E3 with a single ρ gets it wrong.

**E14 Joint ratio of two binary items with hypothesis-specific correlation.** With hit rates a\_1, a\_2 under H, false-alarm rates b\_1, b\_2 under ¬H, and correlations ρ\_H and ρ\_¬:

```latex
\Lambda(e_1, e_2) = \frac{a_1 a_2 + \rho_H \sqrt{a_1(1-a_1)\,a_2(1-a_2)}}{b_1 b_2 + \rho_{\neg} \sqrt{b_1(1-b_1)\,b_2(1-b_2)}}
```

With a = 0.9, b = 0.1, ρ\_H = 0 and ρ\_¬ = 0.5, the pair is worth 0.81/0.055 = 14.7, not the 81 that independence gives. Correlation under ¬H is what hurts, because it makes joint false alarms common.

When nothing is known about the dependence, the agent still has a bound. The Fréchet-Hoeffding bounds limit any joint probability by its marginals.

**E15 Fréchet bounds on a joint likelihood ratio.** For two items with unknown dependence under both hypotheses:

```latex
\frac{\max(0,\ a_1 + a_2 - 1)}{\min(b_1, b_2)} \ \le\ \Lambda(e_1, e_2) \ \le\ \frac{\min(a_1, a_2)}{\max(0,\ b_1 + b_2 - 1)}
```

For the same two items the lower end is 0.8/0.1 = 8. Two items worth 9 each are guaranteed to be worth at least 8 together, and possibly more. The upper end is unbounded here, because b\_1 + b\_2 is below 1. When dependence is unknown and the item is load-bearing, the ledger enters the lower end and records the range (DC4-268). Joining another agent’s inference is a special case of the same problem. If two agents report posteriors built on one shared prior, multiplying their posterior odds counts that prior twice. The agent divides each posterior odds by the prior odds it used to get a likelihood ratio, groups the ratios by shared evidence, and applies the prior once (DE4-60).

```mermaid
flowchart TD
  I["New item or another agent's result"] --> P{"A posterior, not a ratio?"}
  P -- yes --> S["Divide by the prior odds it used"]
  P -- no --> D
  S --> D{"Shares evidence, instrument, root or model with items entered?"}
  D -- no --> A["Add ln Lambda"]
  D -- yes --> K{"Correlation known under H and under not H?"}
  K -- yes --> E14["Joint ratio by E14"]
  K -- no --> E15["Lower Frechet bound E15, range recorded"]
  E14 --> A
  E15 --> A
```

### V.12.3 Evidence that was selected before it arrived

What the agent sees has often been chosen: by a search ranking, by an advocate, by a requester showing the worst cases, by a log that keeps only errors. The likelihood of the evidence must include the rule that chose it. The Monty Hall problem is the standard demonstration. The same opened door means different things depending on whether the host knew where the car was and was bound to avoid it.

**E16 Ratio of a best-of-n report.** If each of n items favours H with probability a under H and b under ¬H, and the selector reports only “at least one favoured H”:

```latex
\Lambda_{\text{sel}}(n) = \frac{1 - (1-a)^{n}}{1 - (1-b)^{n}}, \qquad a = 0.6,\ b = 0.3: \quad \Lambda_{\text{sel}}(1) = 2, \quad \Lambda_{\text{sel}}(10) \approx 1.03
```

A single favourable test is worth a factor of 2. The best of ten is worth almost nothing, because a selector with ten tries would find one under either hypothesis. When n is unknown, all that is known is that the ratio lies between 1 and a/b, and it falls toward 1 as n grows. So the agent asks how many items were looked at to produce the ones shown. Without that denominator, a selected item is entered as an existence proof (“at least one case like this exists”) and gets no weight on how common it is (DC4-267).

```mermaid
quadrantChart
  title "Evidence items by diagnosticity and independence"
  x-axis "Shares a root with entered items" --> "Independent root"
  y-axis "Low diagnosticity" --> "High diagnosticity"
  quadrant-1 "Enter at full weight"
  quadrant-2 "Enter by E14 or E15 with its group"
  quadrant-3 "Record, add nothing"
  quadrant-4 "Seek a sharper test from this root"
  "Second alert, same metric": [0.1, 0.55]
  "Requester's chosen examples": [0.3, 0.2]
  "Rollback result": [0.85, 0.8]
  "Pool inspection": [0.9, 0.9]
  "Blog repeating a release": [0.08, 0.35]
  "Fits every hypothesis": [0.75, 0.05]
```

Selection also hides in the agent’s own retrieval. A search returns what matches the query’s words, so a set of retrieved items is a filtered set, not a sample. That is why Part IV requires a query for the negation (DC4-046), and why the denominator of a retrieval stream is the number of results looked at, not the number kept.

## V.13 Local edge cases

| ID | Situation | Failure if mishandled | Required behaviour | Rule |
| --- | --- | --- | --- | --- |
| DE4-57 | Two named hypotheses can both be true (“bad deploy” and “config error”, where the config shipped in the deploy) | Mass is counted twice; ACH ranks two halves of one cause as rivals; posteriors no longer sum to one | Before each update the set is checked as a partition. Overlaps are split into exclusive parts, including the conjunction, and the catch-all makes the set exhaustive | DC4-265 |
| DE4-58 | An item is about equally likely under every named hypothesis but far less likely under each of them than under the background model | Δ near 0 among the named hypotheses, so it is dropped as non-diagnostic, and the sign that none of them is right is lost | Diagnosticity is computed over the full set including the catch-all. Such an item is reported as a catch-all signal and can trigger generation | DC4-266 |
| DE4-59 | The requester sends five failing cases “to show the pattern” | They are treated as a random sample, and the pattern they share is read as the cause | The selection rule and denominator are recorded. Without the denominator the items are existence proofs only; with it, E16 sets their weight | DC4-267 |
| DE4-60 | Three agents report posteriors from the same prior and partly shared evidence, and the leader multiplies their posterior odds | The prior is counted three times and the shared evidence up to three times; confidence far exceeds the evidence | Each posterior is turned back into a ratio by dividing by its prior odds. Ratios are grouped by shared evidence (E3, E14, E15). The prior is applied once | DC4-268 |

## V.14 Invariants this part enforces

| Invariant | How this part keeps it | Check |
| --- | --- | --- |
| DC4-INV-02 Counted once | Dependence groups, E14 for hypothesis-specific correlation, E15 when dependence is unknown | V |
| DC4-INV-03 Prior recorded | Reference classes, prior interval and catch-all prior from history (E12) in the record | R |
| DC4-INV-11 Independent first | Other agents’ results are joined as ratios from sealed estimates, never as posteriors seen in sequence | R |
| DC4-INV-12 Claims are typed | Type check before entry (V.8); selected items entered as existence proofs | R |
| DC4-INV-14 Confidence is logged | Every reported posterior is logged with its later outcome | R |
| DC4-INV-20 Roots, not copies | Items sharing a root enter as one group; another agent’s conclusion on the same evidence is a hypothesis | V |
| DC4-INV-22 Open hypothesis set | Partition plus catch-all before each update; carving by E13; residual mass reported at closure | R |
| DC4-INV-24 Proper scoring only | Posteriors go to Part VII for log or Brier scoring, never to a hit-rate count | A |
| DC4-INV-27 No silent drop | Load-bearing items and the catch-all mass survive into every summary and hand-off | R |
| DC4-INV-30 Act and believe apart | The report states the posterior and, separately, the action and the loss that chose it | R |

## V.15 Rules

| ID | Rule | Level | Mode | Check |
| --- | --- | --- | --- | --- |
| DC4-059 | Every load-bearing inference records its prior with source, each item’s likelihood ratio, its dependence group and the posterior (INV-03) | 2 | MUST | R |
| DC4-060 | Reports state the posterior, not the direction of the evidence; “points to H” is used only with the probability it leaves H at | 3 | MUST | A |
| DC4-061 | Items in one dependence group are pooled by E3 with a recorded correlation; only items in different groups are added as independent (INV-02) | 1 | MUST | V |
| DC4-062 | Confirming one cause triggers recomputation of every rival hypothesis that explained the same evidence | 2 | MUST | R |
| DC4-063 | Competing hypotheses are kept as a likelihood table with diagnosticity per item (E4); the argument for a conclusion cites items with diagnosticity above zero | 2 | MUST | R |
| DC4-064 | Explanatory virtues break ties only among hypotheses whose likelihoods do not separate; they never override a likelihood difference | 3 | MUST | A |
| DC4-065 | Every hypothesis set includes a catch-all with mass at least `dc4.prior_floor`; when its posterior rises over two updates or exceeds the leader’s, new hypotheses are generated before refining | 2 | MUST | R |
| DC4-066 | A prior names its reference class; where two plausible classes give different base rates, the prior is an interval spanning them | 3 | MUST | R |
| DC4-067 | No prior or posterior leaves \[`dc4.prior_floor`, 1 − `dc4.prior_floor`\]; a conclusion that flips inside the prior interval (E8) is reported as prior-dependent with the flipping prior | 1 | MUST | V |
| DC4-068 | Rates and reliabilities estimated from few records are partially pooled (E9) or given a stated prior; raw small-sample rates never bear load | 3 | MUST | V |
| DC4-069 | The weight needed (E6) is written before evidence is gathered for any conclusion with prior below 0.05 that will be acted on | 3 | MUST | R |
| DC4-070 | Testimony is entered with its relay count and copy probability, and is never retyped as observation by repetition (INV-12) | 2 | MUST | R |
| DC4-071 | After `dc4.max_inference_chain` inferred steps without an observation, the agent checks an observable consequence before inferring further | 2 | MUST | R |
| DC4-072 | Tests are chosen by expected weight of evidence (E2) per unit cost against the live hypotheses, never by how well they can confirm the leader | 3 | MUST | A |
| DC4-073 | An item consistent with every live hypothesis is never cited as support for any of them | 3 | MUST | A |
| DC4-074 | The agent’s own or another agent’s conclusion drawn from evidence already in the ledger is entered as a hypothesis, never as an independent item | 1 | MUST | V |
| DC4-075 | Every reported posterior names the catch-all mass and the load-bearing items whose reversal would change the ranking | 2 | MUST | R |
| DC4-076 | The agent MAY use qualitative ACH (consistent, inconsistent, neutral) for a node that is not load-bearing, recording that likelihoods were not estimated | 5 | MAY | R |
| DC4-265 | Before each update the hypothesis set is checked as a partition: named hypotheses mutually exclusive, overlaps split into exclusive parts, and a catch-all with prior from E12 making it exhaustive | 2 | MUST | R |
| DC4-266 | Diagnosticity is computed over the full set including the catch-all; an item far less likely under every named hypothesis than under the background model is reported as a catch-all signal, never dropped as non-diagnostic, and new hypotheses take their mass from the catch-all by E13 (DC4-INV-22) | 2 | MUST | R |
| DC4-267 | Every evidence stream records its selection rule and denominator; an item from an advocate-selected or unknown stream is entered with the selection-adjusted ratio (E16) when the denominator is known, and otherwise as an existence proof with no weight on frequency | 2 | MUST | V |
| DC4-268 | Another agent’s result is joined as a likelihood ratio with the shared prior applied once; where dependence between load-bearing items is unknown, the ledger enters the lower Fréchet bound (E15) and records the range | 1 | MUST | V |
