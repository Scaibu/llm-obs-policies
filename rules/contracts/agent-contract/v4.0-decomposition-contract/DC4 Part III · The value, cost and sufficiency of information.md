# DC4 Contract · Part III · The value, cost and sufficiency of information

Contract version 4.0.0 · 2026-12-18

**Information is worth what it changes in a decision, discounted by its noise, its delay and the chance it never arrives, and a decision has enough information when no further query pays for itself and the choice survives what is still unknown; an agent that cannot price information either gathers forever or stops at the first plausible answer.** This part prices noisy sources, bundles of facts, sources that run dry, deadlines, clarifying questions and model error, and defines “enough” as a two-pronged test, in Rules DC4-027 to DC4-042.

## III.1 What earlier versions price, and what they miss

v1 II.4 E5 and v1 MA.8 give the value of resolving one unknown perfectly. v2 III.3 E4 gives the option value of waiting for information that arrives anyway; v2 III.6 E7 gives the sequential probability ratio test for a stream of like evidence; v2 DE2-02 handles a measurement that cannot arrive in time. v4 adds what hard problems need: sources that are noisy, facts that are worthless alone and valuable together, sources whose yield decays, value that decays toward a deadline, a defined stopping test, the value of asking the requester, and the fact that every VOI is computed inside a model that may be wrong.

## III.2 Perfect and sample information

**E1 Expected value of perfect information.** The most any source about θ can be worth: the expected gain from choosing after learning θ exactly:

```latex
\mathrm{EVPI} = \mathbb{E}_{\theta}\Big[\max_{a} U(a, \theta)\Big] - \max_{a} \mathbb{E}_{\theta}\big[U(a, \theta)\big] \ \ge\ 0
```

**E2 Expected value of sample information.** What a real, noisy source with outcome y and likelihood P(y | θ) is worth; it never exceeds EVPI:

```latex
\mathrm{EVSI}(q) = \mathbb{E}_{y \sim P(y)}\Big[\max_{a} \mathbb{E}[U(a, \theta) \mid y]\Big] - \max_{a} \mathbb{E}[U(a, \theta)], \qquad 0 \le \mathrm{EVSI}(q) \le \mathrm{EVPI}
```

Worked case. A launch decision: θ is good with probability 0.7; launch pays +100 if good and −150 if bad; hold pays 0. Launch now is worth 0.7 × 100 − 0.3 × 150 = 25. EVPI = 0.7 × 100 − 25 = 45. A pilot test has sensitivity 0.8 and specificity 0.9. P(positive) = 0.56 + 0.03 = 0.59, and after a positive, launch is worth 56 − 4.5 = 51.5 in joint terms; after a negative, P(good) = 0.14 / 0.41 = 0.34 and launch is worth −64.7, so the agent holds (0). EVSI = 51.5 + 0 − 25 = 26.5. The test is worth buying for up to 26.5, never for more; no source of any quality is worth more than 45. EVPI is the cap that screens sources by price alone; EVSI is the number that decides.

## III.3 Myopic value fails: facts that only matter together

The usual practice ranks facts by their value one at a time and acquires greedily. Greedy selection carries the (1 − 1/e) guarantee of Nemhauser, Wolsey and Fisher (1978) only for monotone submodular objectives, and value of information is in general not submodular.

**E3 Complementarity of two facts.** The interaction of X and Y is the joint value minus the separate values; positive means complements, negative means substitutes:

```latex
\Delta(X, Y) = \mathrm{VOI}(X, Y) - \mathrm{VOI}(X) - \mathrm{VOI}(Y), \qquad \Delta > 0 \ \text{complements}, \qquad \Delta < 0 \ \text{substitutes}
```

Worked case: the right action depends on X ⊕ Y, with X and Y independent fair bits. Alone, each leaves the probability of either action at one half, so VOI(X) = VOI(Y) = 0; together they reveal the answer, so VOI(X, Y) = EVPI. A myopic agent never starts. Real cases: a sensor reading means nothing without its calibration offset; a log line means nothing without the deployment time; a contract clause means nothing without the jurisdiction. The opposite error is summing the values of substitutes: three reports from one upstream source are worth little more than one (Δ strongly negative, DC4-INV-02). So the agent screens singly, then evaluates pairs and small bundles among the top candidates, and computes joint value whenever sources may share an origin.

```mermaid
flowchart TD
  C["Candidate queries from the requirement map"] --> S["Screen: EVPI cap and Pinsker bound, Part II E3"]
  S --> E["EVSI per query with its noise model"]
  E --> B["Pairs and small bundles among the top queries: complementarity E3"]
  B --> D["Discount for arrival before the deadline and delay cost, E5"]
  D --> M{"Best query or bundle passes the margin test of DC4-028?"}
  M -- yes --> A["Acquire, passing action gates, Part IV"]
  A --> U["Update beliefs, re-run flip tests, Part II"]
  U --> C
  M -- no --> T{"Decision robust over the residual set?"}
  T -- yes --> Z["Sufficient: decide"]
  T -- no --> F["Fragile floor: robust choice, report the residual set"]
```

## III.4 When to leave a source: the marginal value theorem

A source (a database, a search family, a person, a document set) is a patch whose yield of load-bearing evidence falls as it is mined. Charnov’s marginal value theorem (1976) gives the optimal time in a patch, and Pirolli and Card (1999) applied it to human information seeking.

**E4 Marginal value condition.** With cumulative yield g(t) after time t in a source and switching cost τ to reach the next, the optimal stay t\* equates the marginal rate with the best average rate:

```latex
g'(t^{*}) = R^{*} = \frac{g(t^{*})}{\tau + t^{*}}
```

Worked case: g(t) = 10(1 − e^(−t/2)) items per hour of work, τ = 1 hour. The condition gives t\* ≈ 1.72 hours, about 5.8 items, and R\* ≈ 2.1 items per hour. If switching costs 4 hours, t\* ≈ 3.0; if it costs 15 minutes, t\* ≈ 0.9. The agent mines each source deeper when sources are far apart, and moves on sooner when the next one is cheap to reach. The common failure is to stay in the first source because it is familiar, long after its marginal yield fell below the average.

## III.5 Deadlines, delay and the option of waiting

A query’s answer is worth its EVSI only if it arrives before the decision is taken, and waiting for it costs something. v2 III.3 E4 treats the special case of information that arrives for free; v4 prices queries that must be bought and may arrive late.

**E5 Deadline-discounted value.** With F\_q the distribution of the query’s arrival time, T the decision deadline and λ the cost per unit of delay when the decision waits:

```latex
\mathrm{NV}(q) = \mathrm{EVSI}(q)\, F_q(T) - c_q - \lambda\, \mathbb{E}\big[\min(t_q, T)\big]
```

A query with F\_q(T) near zero is not run for this decision, however informative; the agent decides robustly as v2 DE2-02 directs. Two queries that each fail E5 alone can pass when run in parallel, because the delay cost is paid once. A deadline that is not in the card is not a reason to stop (DC2-030).

## III.6 Sufficiency: what “enough information” means

“Enough” has two prongs, and both must hold. The value prong: no query and no small bundle passes the margin. The robustness prong: the chosen action stays acceptable across what remains unknown.

**E6 The stopping inequality.** With Q the remaining queries and bundles, Θ\_r the residual credible set and ρ the regret the decision owner tolerates:

```latex
\mathrm{stop} \iff \underbrace{\max_{q \in Q}\big[\mathrm{NV}(q) - (\texttt{dc4.voi\_margin} - 1)\, c_q\big] < 0}_{\text{value prong}} \ \ \land\ \ \underbrace{\max_{\theta \in \Theta_r}\Big[\max_{a} U(a, \theta) - U(a^{*}, \theta)\Big] \le \rho}_{\text{robustness prong}}
```

With the default margin of 1, the value prong is simply that no query has positive net value. When the value prong holds and the robustness prong fails, no affordable information will make the decision safe: the decision is fragile at its information floor, and the agent applies v2’s remedies (staging, buying reversibility, minimax regret: DC2-029, DC2-033) and reports the residual set. When the evidence is a stream of like items, v2 III.6 E7 is the optimal stopping rule for that stream and replaces the value prong.

```mermaid
quadrantChart
  title Stopping state of a decision
  x-axis Low remaining value --> High remaining value
  y-axis Fragile choice --> Robust choice
  quadrant-1 Robust with cheap gains left - acquire if fast
  quadrant-2 Sufficient - stop and decide
  quadrant-3 Fragile floor - decide robustly and report
  quadrant-4 Keep acquiring
```

The two failures are mirror images. **Analysis paralysis** is acquiring in the “sufficient” quadrant: signals are queries with negative net value, repeated queries to an exhausted source, and spend past `dc4.max_info_share` with no checkpoint. **Premature closure** is stopping in the “keep acquiring” quadrant: signals are an open load-bearing requirement with net value above zero, no flip tests run, no disconfirmation requirement checked, and an EVPI large relative to the cheapest relevant source. The sealed budget and stopping rule (DC4-INV-10) are written before acquiring so that neither failure can be dressed up afterward as judgment.

## III.7 The value of asking the requester

The requester holds facts no source has: their purpose, their constraints, the framing they meant. Asking costs their attention and delays the work, which is why DC-15 restricts it. v4 prices it, including the Type III risk of Part II.

**E7 Value of a clarifying question.** With p\_m the probability that the current framing is wrong, L\_m the loss of solving under a wrong framing, r the probability the answer resolves the framing correctly, EVSI\_rest the value of the other facts the answer carries, and c\_ask the cost in attention and delay:

```latex
\mathrm{VCQ} = r\, p_m\, L_m + \mathrm{EVSI}_{\mathrm{rest}} - c_{\mathrm{ask}}
```

Worked case: p\_m = 0.25 that the requester means a different question, L\_m = 40 hours of misdirected work, r = 0.9, nothing else learned, c\_ask = 2.5 hours (half an hour of their attention plus two hours of delay). VCQ = 9 − 2.5 = 6.5 above zero: ask, once, in a form whose answer selects the framing. The same arithmetic forbids a stream of small questions: each pays c\_ask, and most carry little framing risk.

## III.8 Value is relative to a model

Every VOI is computed inside a decision model. A model that omits a state, an action or a mechanism assigns zero value to every fact about what it omits, so the facts that would reveal the omission are never bought. This is how an agent can be confidently wrong and see no reason to look further.

**E8 Model-averaged value.** When several decision models m are plausible with weights w\_m, the model identity is put into the state, so facts that discriminate between models acquire value of their own:

```latex
P(\theta, m) = w_m\, P(\theta \mid m), \qquad \mathrm{VOI}(X) = \mathbb{E}_{x}\Big[\max_a \sum_m P(m \mid x)\, \mathbb{E}[U(a) \mid x, m]\Big] - \max_a \sum_m w_m\, \mathbb{E}[U(a) \mid m]
```

A fact that only tells the models apart can then carry high value even though each model alone prices it at zero. Two guards follow: plausible alternative models are written down and averaged (DC4-040); and every requirement that looks decisive to someone but is priced at zero is reviewed by an independent agent for an omitted state or action (DC4-041). VOI computed on a wrong decision model is also a blind spot of Part XVI.

## III.9 Rules

| ID | Rule | Level | Mode | Check |
| --- | --- | --- | --- | --- |
| DC4-027 | Before acquiring from a source, the agent estimates its EVSI with a stated noise model (E2); EVPI serves only as a cap, and a source whose cost exceeds EVPI is never acquired | 3 | MUST | R |
| DC4-028 | A query is acquired only when its deadline-discounted value net of delay cost, EVSI(q) F\_q(T) minus the delay term of E5, is at least `dc4.voi_margin` times its cost c\_q, with cost counting money, time, attention and side effects | 3 | MUST | R |
| DC4-029 | The single-query screen is not final: pairs and small bundles among the top load-bearing queries are checked for complementarity (E3), and a bundle that passes DC4-028 jointly is acquired even when each part fails alone | 2 | MUST | R |
| DC4-030 | Values of queries that may share an upstream source are never summed; their joint value is computed with the dependence correction of Part IV | 2 | MUST | R |
| DC4-031 | The acquisition budget and the stopping rule (E6) are sealed in the ledger before the first acquisition and are not loosened without a recorded checkpoint decision (DC4-INV-10) | 2 | MUST | R |
| DC4-032 | When acquisition spend reaches `dc4.max_info_share` of the node budget, the agent holds a checkpoint and records one of: decide now, continue under a new sealed budget with its reason, or escalate | 3 | MUST | R |
| DC4-033 | For each source the agent tracks marginal yield of load-bearing evidence and leaves the source when the marginal rate falls below the average rate (E4), recording both rates | 4 | MUST | R |
| DC4-034 | Every query’s value is discounted by its chance of arriving before the deadline and its delay cost (E5); a query that cannot arrive in time is not run for that decision, and the decision is made robustly | 3 | MUST | R |
| DC4-035 | A decision is declared sufficiently informed only when both prongs of E6 hold, with the residual set and the tolerated regret recorded | 2 | MUST | V |
| DC4-036 | When the value prong holds and the robustness prong fails, the decision is reported as fragile at its information floor with the residual set, and v2 remedies are applied; it is never reported as settled | 2 | MUST | A |
| DC4-037 | Acquisition stops when the value prong of E6 holds or the sealed budget or deadline is reached; further acquisition needs a recorded new decision | 3 | MUST | R |
| DC4-038 | A decision with an open load-bearing requirement that passes DC4-028 is not final; a verifier checks the map for such requirements before the decision is released | 2 | MUST | V |
| DC4-039 | A clarifying question to the requester is asked only when E7 is positive, bundled into one question per round, within DC-15 | 4 | MUST | R |
| DC4-040 | When more than one decision model is plausible, the models and their weights are recorded and value is computed on the model-averaged state (E8) | 3 | MUST | R |
| DC4-041 | A requirement that any agent marks as possibly decisive but that is priced at zero value is reviewed by an independent agent for an omitted state, action or mechanism; an omission found revises the model and every value is recomputed | 3 | MUST | V |
| DC4-042 | The agent MAY acquire a fact below the margin for this node when the same fact serves other nodes, recording those nodes and the summed value across them | 5 | MAY | R |
