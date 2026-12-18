# DC4 Contract · Part II · Knowing what you need to know

Contract version 4.0.0 · 2026-12-18

**The hardest step of a hard problem is often not finding a fact but knowing which facts the answer needs: an agent that gathers by topic instead of by decision collects much that does not matter, misses the one fact that does, and can answer the wrong question perfectly.** This part turns a question into a decision, the decision into an information requirement map, and the map into an ordered list of load-bearing facts with their identifiability and their unknown unknowns estimated, in Rules DC4-013 to DC4-026.

## II.1 Start from the decision, not the topic

v1 II.4 lists unknowns and resolves them in value order (DC-14), but it assumes the list is given. Here the list is derived. Every information need is derived from a **decision frame**: the actions A open to the decision owner, the states Θ that matter, the utility U(a, θ), the current beliefs P(θ), the owner and the deadline. When the requester asks only “what is true”, the frame is the requester’s downstream use; when that use is unknown, U is a proper score of the reported belief (log score, Part VII), so the value of a fact is the expected reduction in that loss.

The **question behind the question** is found by a means-ends ladder: ask what the answer will be used for until the chain reaches a decision with an owner. Example: “Which database is fastest?” is used to pick a store for one service, and the decision is “choose a store meeting a 50 ms p99 latency target under a cost cap”. The requirement changes from a benchmark ranking to p99 latency under that service’s own access pattern, and most of the benchmark literature drops out as irrelevant.

## II.2 The error of the third kind

A Type III error is the right answer to the wrong question; Mitroff and Featheringham (1974) named it “the error of the third kind” in problem solving. It is the most expensive wrong because every downstream check passes: the evidence is good, the inference valid, the answer correct, and none of it serves the requester. Three signals raise it:

| Signal | Test the agent runs |
| --- | --- |
| The question carries an unverified presupposition (“why did X fail” when X may not have failed) | Verify the presupposition as the first requirement |
| No answer to the literal question would change any action the requester can take | Climb the ladder of II.1 one step |
| Two plausible framings give different sets of load-bearing facts | Build both maps; if the load-bearing sets differ, the framing itself is load-bearing |

When the framing is load-bearing, the agent asks one minimal clarifying question whose answer selects the framing (value in Part III E7, within DC-15), or, when asking is not worth it, records the chosen framing as an assumption and states it at the top of the result.

## II.3 Decision entropy and the relevance of a fact

Uncertainty about the world is not uncertainty about the decision. Let D\* be the action that would be optimal if θ were known: D\* = argmax over a of U(a, θ), a random variable under P(θ).

**E1 Decision entropy.** The uncertainty about which action is right, measured in bits:

```latex
H(D^{*}) = -\sum_{a \in A} \Pr(D^{*} = a)\, \log_2 \Pr(D^{*} = a), \qquad \Pr(D^{*} = a) = \Pr_{\theta}\Big( a = \arg\max_{a'} U(a', \theta) \Big)
```

When H(D\*) = 0 the same action wins in every plausible state, so the world can stay uncertain and no information is needed for this decision: the agent decides and records why. A node with large uncertainty about θ and zero decision entropy is common, and gathering facts there is pure waste.

**E2 Relevance as mutual information.** A fact X is relevant to the decision to the extent it reduces decision entropy; when the decision is a reported belief under log loss, the expected loss reduction equals the mutual information exactly:

```latex
I(X; D^{*}) = H(D^{*}) - H(D^{*} \mid X), \qquad \mathbb{E}_{x}\big[\mathrm{LogLoss}_{\mathrm{prior}} - \mathrm{LogLoss}_{\mathrm{post}}(x)\big] = H(\theta) - H(\theta \mid X) = I(X; \theta)
```

Mutual information ignores stakes. A fact can have I(X; D\*) above zero and value zero: if X moves the probability that “launch” is right from 0.7 to 0.6 or 0.8, launch remains the choice either way and v1 MA.8 gives VOI = 0. Mutual information is therefore a screen, never a reason to acquire.

**E3 The Pinsker screen.** With R the range of U, the value of information about θ is bounded by the mutual information, so a fact can be dropped without a full VOI computation when the bound is below its cost:

```latex
\mathrm{VOI}(X) = \mathbb{E}_{x}\Big[\max_a \mathbb{E}[U(a) \mid x] - \mathbb{E}[U(a_0) \mid x]\Big] \ \le\ 2R\, \mathbb{E}_{x}\big[\mathrm{TV}(P_{\theta \mid x}, P_{\theta})\big] \ \le\ R\sqrt{2\, I(X; \theta)}
```

Derivation: a\_0 is the prior choice, so E over x of E\[U(a\_0) | x\] equals E\[U(a\_0)\]; the gain at x is at most twice R times the total-variation distance between posterior and prior; Pinsker’s inequality bounds that distance by the square root of half the Kullback–Leibler divergence; Jensen’s inequality moves the expectation inside the root, and the expected divergence is I(X; θ) in nats. Worked case: R = 100 units, I = 0.001 nats, bound = 100 × √0.002 ≈ 4.5. A source costing 10 is dropped unread.

## II.4 Load-bearing facts: the flip test

v1 X E8 defines a load-bearing assumption as one whose negation changes the chosen action. v4 extends it in two ways: to answers that are beliefs, and to continuous facts.

**E4 The flip test.** A fact f is load-bearing when its negation changes the decision, or moves the answer’s posterior by at least `dc4.load_bearing_delta`; a continuous fact x is load-bearing when its tipping value lies near its estimate:

```latex
\mathrm{load}(f) \iff \arg\max_a \mathbb{E}[U(a) \mid f] \ne \arg\max_a \mathbb{E}[U(a) \mid \neg f] \ \ \lor\ \ \big|\Pr(H \mid f) - \Pr(H \mid \neg f)\big| \ge \delta_{\mathrm{lb}}, \qquad \mathrm{load}(x) \iff \frac{|\hat x - x^{\dagger}|}{\sigma_x} < \texttt{dc2.flip\_margin\_sigma}
```

Here x† solves E\[U(a\*) − U(b) | x†\] = 0 for the runner-up b (v2 III E3). Load-bearing status is conditional: once f\_1 resolves, f\_2 may become load-bearing or stop being so, so the flip tests of the remaining requirements are re-run after every resolution (DC4-025). A fact that fails the flip test gets the cheap scan of Part IV and nothing more.

## II.5 Identifiability: can any obtainable data answer it?

Some questions cannot be answered by more of the data at hand, however much. Let a model give, for each parameter θ, the distribution P\_θ of the data the agent can obtain, and let Q(θ) be the quantity the decision needs.

**E5 Identifiability.** Q is identified by the obtainable data when equal data distributions force equal answers; otherwise only a set of values is consistent with infinite data:

```latex
Q \text{ identified} \iff \big( P_{\theta} = P_{\theta'} \Rightarrow Q(\theta) = Q(\theta') \big), \qquad \mathcal{Q}_{\mathrm{id}}(P) = \{\, Q(\theta) : P_{\theta} = P \,\}
```

The identified set is a point, an interval (partial identification) or everything. Worked case (Manski worst-case bounds): a survey reaches 70 percent of a population, and 40 percent of respondents report outcome Y. With no assumption about non-respondents, P(Y) lies in \[0.7 × 0.4, 0.7 × 0.4 + 0.3\] = \[0.28, 0.58\]. A larger survey with the same 30 percent non-response narrows sampling error but never this interval, because its width is a property of the design, not of sample size.

| Class | Meaning | What the agent does |
| --- | --- | --- |
| Identified | Obtainable data pins Q | Acquire by value (Part III) |
| Identified with a new source | A different instrument, an experiment or a person pins Q | Add that source to the map; acquisition is an action (DC4-INV-09) |
| Partially identified | Data pins an interval | Report the bounds; check whether the decision is the same across them |
| Not identified | No obtainable data narrows Q | State an assumption with its test, or decide robustly (v2 III.7) |

Causal questions from observational data are the standard case of the last two classes (Part VI). The common failure is to keep buying data of a kind that cannot answer the question.

## II.6 The information requirement map

```mermaid
flowchart TD
  Q["Requester's question"] --> L["Means-ends ladder to a decision with an owner"]
  L --> F["Decision frame: actions, states, utility, owner, deadline"]
  F --> T{"Two framings, same load-bearing set?"}
  T -- no --> C["Minimal clarifying question or recorded framing assumption"]
  C --> F
  T -- yes --> H{"Decision entropy zero?"}
  H -- yes --> Z["Decide now and record why"]
  H -- no --> R["Requirements: facts each candidate needs, and facts that would refute each candidate"]
  R --> P["Flip test per requirement"]
  P --> I["Identifiability class per load-bearing requirement"]
  I --> U["Unknown-unknown review with capture-recapture estimate"]
  U --> O["Order by value per cost, Part III"]
  O --> A["Acquire and vet, Parts III and IV"]
```

| Field | Content |
| --- | --- |
| Fact | The proposition or quantity, stated so that it can be true or false |
| Why needed | The candidate answer or the decision it serves |
| Flip result | Load-bearing or not, with E4’s numbers |
| Holder | Who or what can supply it: person, document, data, instrument, experiment, other agent |
| Freshness | Maximum age, from `dc4.freshness_halflife` or the domain map |
| Identifiability | One of the four classes of II.5 |
| Value estimate | Screen (E3) and VOI or EVSI (Part III) |
| Status | Open, screened, queued, acquiring, resolved, unobtainable, dropped |

For every live candidate answer the map also holds its **disconfirmation requirements**: what the agent would need to see to know the candidate is wrong. These are the most valuable entries in most maps, because confirming observations are usually predicted by several candidates (likelihood ratio near 1, Part V), while a refuting observation removes a candidate outright.

## II.7 Unknown unknowns: estimating what nobody listed

v1 X.6 gives the pre-mortem, the red-team pass and the edge-case sweep, and v1 X E6 the Good–Turing estimate for one reviewer. v4 adds techniques aimed at missing information and an estimator that uses several reviewers.

| Technique | Prompt | Feeds |
| --- | --- | --- |
| Information pre-mortem | “The answer turned out wrong because we did not know \_\_\_” | New requirements |
| Disconfirmation | “What would I need to see to be wrong?” per candidate | Disconfirmation requirements |
| Question storming | Generate questions only, no answers, for a fixed time | New requirements |
| Perspective rotation | Re-read the frame as adversary, regulator, operator, end user | Missing states and actions |
| Independent reviewers | Two or more reviewers list missing facts without seeing each other’s lists (DC4-INV-11) | E6 estimate |

**E6 Capture–recapture estimate of the unlisted.** If reviewer A lists n\_1 missing facts, reviewer B lists n\_2, and m appear on both lists, the Lincoln–Petersen estimate of the total, Chapman’s bias-corrected form, and the estimated number still unfound are:

```latex
\hat N_{\mathrm{LP}} = \frac{n_1 n_2}{m}, \qquad \hat N_{\mathrm{C}} = \frac{(n_1 + 1)(n_2 + 1)}{m + 1} - 1, \qquad \hat U = \hat N - (n_1 + n_2 - m)
```

Worked case: A lists 12, B lists 10, 6 overlap. Then N̂\_LP = 20, N̂\_C ≈ 19.4, and 16 are found, so about 3 to 4 remain unlisted: another round is warranted. When m = 0 the estimate is unbounded and the review is not finished. The estimator assumes independent reviewers with equal chance of spotting each item. Reviewers who share a base model, a prompt or a training corpus tend to find the same items; positive dependence inflates m and the estimate falls below the truth. So same-model reviewers yield a lower bound only, and the reviewers used for E6 differ in model family or role (DC4-024).

## II.8 Information needs change while solving

The map is a living record. It is re-evaluated on five triggers: a new candidate answer appears; a load-bearing fact resolves (conditional flip tests, II.4); the decision frame changes (new action, new owner, new deadline); a surprise exceeds the node’s threshold (v3 VIII, Bayesian surprise); or the requester adds or withdraws a constraint.

```mermaid
stateDiagram-v2
  [*] --> open
  open --> screened: flip test and identifiability
  screened --> dropped: not load-bearing
  screened --> reframed: not identified from current sources
  reframed --> queued: new source or stated assumption
  screened --> queued: load-bearing and identified
  queued --> acquiring: value passes, Part III
  acquiring --> resolved
  acquiring --> unobtainable: budget or deadline
  resolved --> open: re-plan trigger
  dropped --> open: re-plan trigger
  resolved --> [*]
  unobtainable --> [*]
```

## II.9 Rules

| ID | Rule | Level | Mode | Check |
| --- | --- | --- | --- | --- |
| DC4-013 | Before acquiring for an epistemic node, the agent writes the decision frame: actions, states, utility or proper score, owner, deadline and stakes | 2 | MUST | R |
| DC4-014 | The means-ends ladder from the literal question to a decision with an owner is recorded; when the requester’s use is unknown, that is stated and a proper score stands in for U | 3 | MUST | R |
| DC4-015 | The Type III check of II.2 runs before heavy acquisition; when the framing is load-bearing the agent asks one minimal clarifying question (within DC-15) or records the framing as an assumption shown at the top of the result | 2 | MUST | R |
| DC4-016 | The node keeps an information requirement map with every field of II.6, including disconfirmation requirements for each live candidate | 2 | MUST | R |
| DC4-017 | Every requirement carries a flip test (E4) with its numbers; only load-bearing requirements receive acquisition beyond the cheap scan | 3 | MUST | R |
| DC4-018 | When decision entropy is zero over the plausible states (E1), the agent decides without acquisition and records the states checked | 3 | MUST | R |
| DC4-019 | Requirements are ordered by value per cost (Part III); mutual information is used only as a screen, and a requirement whose E3 bound is below `dc4.voi_margin` times its cost may be dropped with the bound recorded | 3 | MUST | R |
| DC4-020 | Every load-bearing requirement has an identifiability class (II.5); a not-identified requirement is never pursued with more data of the same kind, and gets a new source, a stated assumption with a test, bounds or a robust decision | 2 | MUST | R |
| DC4-021 | A partially identified quantity is reported as its bounds with the assumptions behind them, never as a point estimate stated as fact | 2 | MUST | A |
| DC4-022 | For each live candidate answer, the agent writes at least one observation that would refute it and adds it to the map | 2 | MUST | R |
| DC4-023 | At a node with K1 set, at least two reviewers list missing facts independently; the E6 estimate and residual are recorded; with no overlap the review is not finished | 3 | MUST | V |
| DC4-024 | Reviewers used for E6 differ in model family or role; an estimate from same-model reviewers is labelled a lower bound | 3 | MUST | R |
| DC4-025 | The map is re-evaluated on every trigger of II.8, and the flip tests of all open requirements are re-run after each load-bearing resolution | 2 | MUST | R |
| DC4-026 | The agent MAY skip the full map at a node where K1 is 0 and the answer is a lookup it can verify directly at grade E3, recording the decision frame and the verification | 5 | MAY | R |
