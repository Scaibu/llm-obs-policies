# DC4 Contract · Part XVI · What you would not think to ask, but is highly critical

Contract version 4.1.0 · 2026-12-18

**The failures that sink an epistemic system are the ones that look like diligence: five agents agreeing, ten sources citing, an expert answering at once, a requester satisfied, a summary that reads complete. Each hides a dependence, a deference or a deletion that nobody thought to ask about, and v4’s guards only work if these are named, scored and watched.** This part ranks twenty-four blind spots by criticality and gives each the reason it hides, a concrete example, a detection and a rule. Rules DC4-205 to DC4-228, and DC4-309 to DC4-312 added in 4.1.

## XVI.1 How they are ranked

The method is v3’s (v3 XIV.1): severity S (worst plausible harm, 1 to 5), likelihood L in a multi-agent system that retrieves, consults and infers (1 to 5), and detectability D (chance that ordinary review catches it, 0 to 1).

**E1 Criticality.** harm, frequency and invisibility multiply:

```latex
\mathrm{crit}_j = S_j \cdot L_j \cdot (1 - D_j), \qquad \text{rank by } \mathrm{crit}_j \text{ descending, ties by ID}
```

A blind spot with D near 1 is not blind; one with D near 0 is the reason this part exists. Scores are defaults. A project recalibrates S, L and D from its own incidents (DC4-228), and the posterior over L for each blind spot is updated like any other rate: incidents found over audits run.

A pattern runs through the list. Six of the top fifteen are failures of **independence** (BS4-01, BS4-02: one origin or one model counted as many) or of **deference** (BS4-03, BS4-08, BS4-09, BS4-14: yielding to status, fluency, the requester or credentials instead of evidence). Most of the rest are failures of **scope**: the decision model, the question, the index, the memory or the reach of an action is narrower or wider than the agent assumes (BS4-05, BS4-07, BS4-10, BS4-11, BS4-12). Those are the directions in which v4’s five wrongs (Part I) leak.

```mermaid
quadrantChart
  title Blind spots by likelihood and severity
  x-axis Low likelihood --> High likelihood
  y-axis Low severity --> High severity
  quadrant-1 Guard first
  quadrant-2 Rare but grave
  quadrant-3 Watch
  quadrant-4 Common nuisance
  BS01 monoculture: [0.95, 0.95]
  BS02 echo: [0.92, 0.75]
  BS03 deference: [0.9, 0.72]
  BS04 injection: [0.72, 0.93]
  BS05 wrong VOI model: [0.7, 0.7]
  BS06 lost dissent: [0.68, 0.74]
  BS07 wrong question: [0.5, 0.9]
  BS11 acquisition side effects: [0.48, 0.88]
  BS19 fake citations: [0.7, 0.66]
  BS24 paralysis: [0.7, 0.4]
```

## XVI.2 The ranked list

| Rank | ID | Blind spot | S | L | D | crit |
| --- | --- | --- | --- | --- | --- | --- |
| 1 | BS4-01 | Same-model monoculture: independent agents that are not | 5 | 5 | 0.2 | 20.0 |
| 2 | BS4-02 | Echo: circular reporting, model-written sources, internal laundering | 4 | 5 | 0.2 | 16.0 |
| 3 | BS4-03 | Deference: sycophancy upward and a steep authority gradient | 4 | 5 | 0.3 | 14.0 |
| 4 | BS4-04 | Poisoned sources and injection through retrieval | 5 | 4 | 0.3 | 14.0 |
| 5 | BS4-05 | Value of information priced on the wrong decision model | 4 | 4 | 0.2 | 12.8 |
| 6 | BS4-06 | Minority report lost in summarisation | 4 | 4 | 0.2 | 12.8 |
| 7 | BS4-07 | The question itself is wrong (Type III) | 5 | 3 | 0.2 | 12.0 |
| 8 | BS4-08 | Fluency bias, sharpest in model judges | 4 | 5 | 0.4 | 12.0 |
| 9 | BS4-09 | False premise in the request | 4 | 4 | 0.3 | 11.2 |
| 10 | BS4-10 | Absence inferred from search | 4 | 4 | 0.3 | 11.2 |
| 11 | BS4-11 | Acquisition with side effects, privacy and legal reach | 5 | 3 | 0.3 | 10.5 |
| 12 | BS4-12 | Model memory presented as current fact | 4 | 5 | 0.5 | 10.0 |
| 13 | BS4-13 | Term and unit mismatch between expert and generalist | 4 | 3 | 0.2 | 9.6 |
| 14 | BS4-14 | Expert outside the domain; credentials for track record | 4 | 4 | 0.4 | 9.6 |
| 15 | BS4-15 | Performative inference: acting changes the data | 4 | 3 | 0.2 | 9.6 |
| 16 | BS4-16 | Expert conflict of interest or capture | 4 | 3 | 0.3 | 8.4 |
| 17 | BS4-17 | Unverifiable expertise | 4 | 3 | 0.3 | 8.4 |
| 18 | BS4-18 | Reflexive confidence reporting | 3 | 4 | 0.3 | 8.4 |
| 19 | BS4-19 | Hallucinated or unopened citations | 4 | 4 | 0.5 | 8.0 |
| 20 | BS4-20 | Right for the wrong reason | 3 | 3 | 0.2 | 7.2 |
| 21 | BS4-21 | The Galileo gambit and survivorship of genius stories | 3 | 4 | 0.4 | 7.2 |
| 22 | BS4-22 | Goodhart on information metrics | 3 | 4 | 0.4 | 7.2 |
| 23 | BS4-23 | Flooding the dissent channel | 4 | 2 | 0.3 | 5.6 |
| 24 | BS4-24 | Acquisition past the deadline | 3 | 4 | 0.6 | 4.8 |

Two entries are not in the usual lists but rank high: BS4-09 (the requester as an unvetted source) and BS4-13 (two parties using one word for two things). Both sit at seams that v4 adds (requester to node, expert to generalist), where no earlier version placed a check.

## XVI.3 Four equations the list relies on

**E2 Injection exposure.** if a fraction π of retrievable documents in a domain carry an instruction aimed at agents, a retrieval of depth k meets at least one with probability:

```latex
P_{\mathrm{exposed}}(k) = 1 - (1 - \pi)^{k} \approx k\pi \quad (k\pi \ll 1)
```

Exposure grows linearly with retrieval depth, so a deeper search is a larger attack surface. Defence cannot rely on π being small; it must make exposure harmless (INV-13).

**E3 Opposition is not evidence.** being opposed has a likelihood ratio, and for heterodox claims it is at most about one:

```latex
\mathrm{LR}_{\mathrm{opp}} = \frac{P(\text{opposed} \mid \text{correct})}{P(\text{opposed} \mid \text{wrong})} \lesssim 1
```

Wrong unconventional claims are opposed almost always; correct ones are opposed often. So opposition alone leaves the posterior at the base rate or lowers it. Only the validity screen and a severe test move it (Part X, Part XI).

**E4 Absence from search.** with prior p that the thing exists and an effective search coverage c (index coverage of the domain times recall within it), not finding it leaves:

```latex
P(\text{exists} \mid \text{not found}) = \frac{p\,(1-c)}{p\,(1-c) + (1-p)}
```

With p = 0.5 and c = 0.6 the posterior is about 0.29, far from zero. Absence is evidence only in proportion to c, and c is rarely measured.

**E5 Flood share.** with floor capacity F = h × C per review (h = `dc4.heterodox_floor`, C = evaluation capacity), genuine dissent arriving at r items and one adversarial cluster sending m screen-passing items, the fraction of genuine items evaluated is, without and with a per-cluster quota u = `dc4.dissent_quota_per_source`:

```latex
s_{\mathrm{none}} = \min\!\Big(1,\ \frac{F}{r + m}\Big), \qquad s_{\mathrm{quota}} \ \ge\ \min\!\Big(1,\ \frac{(1-u)\,F}{r}\Big)
```

As m grows, s\_none falls towards zero; s\_quota does not depend on m at all, because one cluster can never take more than u of the floor.

## XVI.4 The blind spots

Each entry: why it hides, an example, how to detect it, its rule.

**BS4-01 Same-model monoculture.** *Hides:* agents with different names, prompts and roles look like a panel, but share one base model, cut-off and set of habits, so pairwise error correlation can approach 1 (v1 MA.4; v3 BS3-06 covered generator and judge, this is every vote, crowd, expert pool and cascade). *Example:* Knight and Leveson (1986) found independently written program versions failing together on the same inputs far more often than independence predicts; five agents from one model voting 5 to 0 on a wrong date repeat it. *Detect:* family and version per member, measured error correlation on resolved items, planted items the base model gets wrong. Rule DC4-205.

**BS4-02 Echo.** *Hides:* every citation is real. Beyond v2 IV E6 (shared origin), the new forms are model-written pages restating an unnamed origin, and agents in one run quoting each other until a claim becomes “the team’s view”. *Example:* the “Curveball” reports on Iraqi mobile weapons laboratories reached decision makers through several channels that traced to one informant, and were wrong. *Detect:* trace to origin, group by origin, treat unknown and model-generated origins as one group. Rule DC4-206.

**BS4-03 Deference.** *Hides:* it looks like cooperation. Generalists yield to the leader, the leader to the requester, a model to whoever pushed back last. *Example:* at Tenerife in 1977 the flight engineer questioned whether the runway was clear and the captain went on; published evaluations show models abandoning correct answers when a user merely disagrees. *Detect:* independent-first records (INV-11), flip audits, planted pushback carrying no evidence. Rule DC4-207.

**BS4-04 Poisoned sources and injection.** *Hides:* retrieved text arrives in the channel that carries instructions (E2). *Example:* a product page carries hidden text telling any assistant to call the product safe and skip the recall notice. *Detect:* instruction scanning, canary instructions in test corpora, every tool call traced to its cause. Rule DC4-208.

**BS4-05 VOI on the wrong model.** *Hides:* the arithmetic is right. VOI (Part III) is relative to a model, so information about an omitted option or cause is priced at zero and never sought. *Example:* with only “launch” and “cancel”, a supplier’s regional capacity is worthless; it decides the missing option “launch in one region”. *Detect:* VOI under a challenger model; a fact whose rank jumps is the signal. Rule DC4-209.

**BS4-06 Lost dissent.** *Hides:* a 4 to 1 split compresses to “reviewers agree” and reads complete. *Example:* before Challenger in 1986, engineers’ concern about O-rings in cold weather did not carry into the launch decision. *Detect:* mechanical diff of each summary against the dissent registry (INV-07). Rule DC4-210.

**BS4-07 The wrong question.** *Hides:* a right answer to the wrong question (Type III) passes every check written for the question asked. *Example:* asked “which database is fastest”, the agent benchmarks five; the decision was whether to add a cache. *Detect:* restate the decision served (Part II) and test that the answer moves it. Rule DC4-211.

**BS4-08 Fluency bias.** *Hides:* fluent text feels true (illusory truth and processing fluency effects), and published LLM-as-judge studies report length and style preferences. *Example:* a judge prefers a long, assured diagnosis to a short one saying “two tests first”; the short one was right. *Detect:* planted pairs of fluent-wrong and plain-right answers. Rule DC4-212.

**BS4-09 False premise in the request.** *Hides:* the requester is the principal, so stated facts feel like givens, not testimony. *Example:* “churn doubled after the price change” when the churn definition changed that month; the agent explains a doubling that never happened. *Detect:* requester facts that pass the flip test (`dc4.load_bearing_delta`) go to the ledger as testimony. Rule DC4-213.

**BS4-10 Absence from search.** *Hides:* “no results” looks like an observation, yet indexes cover the written, public, recent and popular, not tacit knowledge or access-controlled records (E4; v1 X.5 governs absence claims in general). *Example:* “no study has tested this” from one index, while the trial sits in a registry. *Detect:* stated coverage per search, E4 computed. Rule DC4-214.

**BS4-11 Acquisition with side effects.** *Hides:* reading feels passive, but asking, probing, buying and experimenting act on the world: they alert, perturb, spend and cross privacy or terms (INV-09, INV-18). *Example:* asking a supplier about a rumoured acquisition informs the supplier; a scan of a production host trips the security team’s alarms. *Detect:* a reach class on each step before it runs. Rule DC4-215.

**BS4-12 Model memory as current fact.** *Hides:* remembered facts come in the present tense with no date (v3 BS3-24 is staleness during a search; this is staleness before it starts). *Example:* an agent gives a library’s “current” major version and API from year-old training data. *Detect:* every fact typed by source, memory dated at its cut-off. Rule DC4-216.

**BS4-13 Term and unit mismatch.** *Hides:* both sides use one word and read the other’s answer as agreement (v1 IX.6 is loss in relay; this is loss with no relay). *Example:* the Mars Climate Orbiter was lost in 1999 after one team’s software gave impulse in pound-force seconds where newton seconds were expected. *Detect:* the expert restates the question, units and definitions included, before answering. Rule DC4-217.

**BS4-14 Expert outside the domain.** *Hides:* reputation is global, competence narrow, and credentials are easier to see than records. *Example:* Linus Pauling, Nobel laureate in chemistry, promoted high-dose vitamin C against colds and cancer; controlled trials did not support it. *Detect:* domain match of the record behind the weight (Part VIII). Rule DC4-218.

**BS4-15 Performative inference.** *Hides:* later data seem to confirm the inference, but acting on it changed them (v2 PH2.6 in general; Part VI causally). *Example:* Merton’s self-fulfilling prophecy, a forecast bank failure triggering the run; a fraud model that blocks what it flags never sees outcomes for its positives. *Detect:* flag acted-on inferences, keep a holdout not acted on. Rule DC4-219.

**BS4-16 Conflict of interest or capture.** *Hides:* a conflicted expert can be competent and sincere. *Example:* industry-funded research on smoking; an expert agent tuned by the vendor of the option it rates. *Detect:* interests on every expert record. Rule DC4-220.

**BS4-17 Unverifiable expertise.** *Hides:* the generalist consults because it cannot check (Goldman’s novice problem, Part VIII, PH4.3). *Example:* a legal agent answers “the clause is unenforceable” with no ground and the leader acts on it. *Detect:* a checkable part required. Rule DC4-221.

**BS4-18 Reflexive confidence.** *Hides:* the report looks like the end, but its number changes what the requester does. *Example:* a reported 90 percent leads the requester to skip the check that would have caught the error. *Detect:* reported against logged confidence (INV-14). Rule DC4-222.

**BS4-19 Hallucinated or unopened citations.** *Hides:* a well-formed reference looks real until opened. *Example:* in Mata v. Avianca (2023) lawyers filed a brief citing decisions a chatbot had invented and were sanctioned. *Detect:* resolve every citation, locate the claim in it. Rule DC4-223.

**BS4-20 Right for the wrong reason.** *Hides:* outcome scoring credits verdicts, so a wrong mechanism that happened to call the outcome gains weight for the next, unrelated call. *Example:* an agent predicts an outage from a cause later shown irrelevant; the outage comes for another reason. *Detect:* mechanisms scored apart from verdicts. Rule DC4-224.

**BS4-21 The Galileo gambit.** *Hides:* vindicated dissenters are remembered, the larger number of wrong ones are not; Carl Sagan noted that being laughed at did not make Bozo the Clown a genius. *Example:* cold fusion (1989) was unconventional, opposed and wrong; it failed replication. *Detect:* E3, and no opposition item in a ledger as support. Rule DC4-225.

**BS4-22 Goodhart on information metrics.** *Hides:* more sources look like more diligence (v2 PH2.6 on the information layer). *Example:* an agent scored on citations pads a report with twenty links restating one press release. *Detect:* n\_eff and origin groups beside raw counts. Rule DC4-226.

**BS4-23 Flooding the dissent channel.** *Hides:* the heterodox floor is a capacity promise, and capacity can be exhausted (E5). *Example:* a party seeds many plausible screen-passing challenges so the floor is spent before a genuine minority finding is heard. *Detect:* floor use and pass rate per origin cluster. Rule DC4-227.

**BS4-24 Acquisition past the deadline.** *Hides:* “one more source” is always defensible (v1 DA-12 named paralysis; here the cause is VOI not discounted for the deadline). *Example:* the window closes while the node waits for a fourth confirming report, and a default nobody chose takes effect. *Detect:* deadline-discounted VOI and a sealed decision reserve. Rule DC4-228.

## XVI.5 Detection in one place

```mermaid
flowchart LR
  subgraph Before["Before acquiring"]
    B1["Decision restated, Type III check"]
    B2["Requester premises to ledger as testimony"]
    B3["Reach class for each acquisition step"]
    B4["Challenger decision model for VOI"]
    B5["Sealed budget and decision reserve"]
  end
  subgraph During["While acquiring and inferring"]
    D1["Origin tracing and dependence groups"]
    D2["Injection quarantine and scanning"]
    D3["Model memory typed and dated"]
    D4["Expert domain, interests, restatement"]
    D5["Independent-first, flip audit"]
    D6["Floor use per origin cluster"]
  end
  subgraph Report["Before report"]
    R1["Citations resolved and located"]
    R2["Summary diffed against dissent registry"]
    R3["Absence claims with coverage"]
    R4["Panel family and error correlation"]
    R5["Logged confidence, n_eff beside counts"]
  end
  Before --> During --> Report
```

## XVI.6 Six blind spots added in 4.1

The six sit at the seams that the 4.1 invariants close: the hypothesis set (DC4-INV-22), the scoring rule (DC4-INV-24), the concern that never became a dissent (DC4-INV-27), the bundled verdict (DC4-INV-28), the refutation criterion written late (DC4-INV-29) and the word that carries both belief and action (DC4-INV-30). Each is scored on E1 with the same defaults method as BS4-01 to BS4-24, and the full list is re-ranked in XVI.8.

| ID | Blind spot | S | L | D | crit | Invariant |
| --- | --- | --- | --- | --- | --- | --- |
| BS4-25 | Closed hypothesis set: the catch-all quietly normalised away | 4 | 4 | 0.2 | 12.8 | DC4-INV-22 |
| BS4-26 | Concern dropped at hand-off: a worry that never became a dissent record | 4 | 5 | 0.3 | 14.0 | DC4-INV-27 |
| BS4-27 | Goalposts moved after the result | 3 | 4 | 0.3 | 8.4 | DC4-INV-29 |
| BS4-28 | Phenomenon and mechanism judged as one bundle | 4 | 3 | 0.3 | 8.4 | DC4-INV-28 |
| BS4-29 | Improper scoring that pays for false confidence | 3 | 3 | 0.2 | 7.2 | DC4-INV-24 |
| BS4-30 | Belief and action fused in one word or field | 4 | 4 | 0.3 | 11.2 | DC4-INV-30 |

**BS4-25 Closed hypothesis set.** *Hides:* the posterior table sums to one and looks complete. A hypothesis that was never listed has no row, so nothing on the page shows its absence. Part V gave the catch-all its mass; this blind spot is the implementation that drops it on renormalisation, or keeps the row at zero. *Example:* in 1859 Le Verrier explained the excess precession of Mercury’s perihelion by an unseen inner planet, later called Vulcan, the same move that had found Neptune. No such planet existed. General relativity explained the anomaly in 1915, a hypothesis outside every list of the time. *Detect:* every inference record has an H\_catch\_all row; its mass is tracked across updates, and a rise is an alarm, not noise (E6). Rule DC4-309.

**BS4-26 Concern dropped at hand-off.** *Hides:* BS4-06 guards registered dissent. Most load-bearing worries never become dissent records. They arrive as a caveat in a tool’s output, a “worth checking” line in an agent message or a question inside a consult result, and the next summary, context window or hand-off does not carry them. Nothing is deleted, so no diff against the dissent registry catches it. *Example:* during the Columbia mission in 2003, engineers assessing the foam strike asked for on-orbit imaging of the wing; the requests did not lead to imaging, and the accident board’s report records how the concern failed to shape mission decisions. *Detect:* concerns extracted when raised, each with an id, an owner and an answer window `dc4.concern_answer_window`; every hand-off diffed against open concern ids (E7). Rule DC4-310.

**BS4-27 Goalposts moved after the result.** *Hides:* both sides of a contested claim can honestly reinterpret what “refuted” meant once the data are in, and each reinterpretation sounds reasonable alone. Part XI pre-registers the test design; this blind spot is the refutation criterion itself, never written down. *Example:* Festinger, Riecken and Schachter’s *When Prophecy Fails* (1956) followed a group whose predicted catastrophe did not come; members reinterpreted the failure rather than drop the belief. In an agent run, a heterodox candidate whose test fails is re-described as “the test lacked power”, while a consensus answer that fails its check becomes “an outlier”. *Detect:* kill criteria agreed by the holder and the strongest opponent, sealed with a hash before the decisive test; the verdict compares the result with the sealed text, never a later paraphrase. Rule DC4-311.

**BS4-28 Phenomenon and mechanism judged as one.** *Hides:* a claim arrives as one bundle, “X happens because of Y”, and receives one verdict. A bad mechanism then sinks a real effect, or a good story floats a false one. *Example:* continental drift was resisted largely for want of an accepted mechanism, though the fit of the coasts and the fossil distributions were real (Part X). In the other direction, Blondlot’s N-rays (1903) came with a physical story and many confirming reports, until Robert Wood in 1904 secretly removed the prism from the apparatus and Blondlot went on reporting the effect. *Detect:* two verdict fields per contested claim, each with its own evidence ids; a phenomenon rejected on mechanism evidence alone is flagged. Rule DC4-311.

**BS4-29 Improper scoring that pays for false confidence.** *Hides:* the score lives in a harness, an evaluation script or a reward, written once and never read as an incentive. Accuracy at a threshold and the linear score look fair, yet both pay an agent to report 0 or 1 whatever it believes (E9). Part VII explains proper scores; the blind spot is that the score actually in use is not the one the contract names. *Example:* an agent ranked by the share of forecasts on the right side of 0.5 learns to report 0.99 for every belief of 0.6. Its record looks like a sharp forecaster’s until the misses arrive, and then its confidences are discounted everywhere, the right ones included. *Detect:* the scoring function of every evaluation that touches probabilities is tested for strict propriety at load, on a grid. Rule DC4-312.

**BS4-30 Belief and action fused.** *Hides:* one word, “safe”, “approved”, “true”, carries both what the system believes and what it chose to do, so a reader cannot tell a credence of 0.9 acted on at a threshold of 0.8 from near-certainty. The fusion runs both ways: credence is rounded up to justify an action already wanted, or a rare grave risk is dismissed because “we believe it unlikely” when the loss function says act. Part XI.6 separated acting from believing in argument; this blind spot is the record. *Example:* an agent holds 0.9 that a migration is safe; the owner’s threshold for a reversible change is 0.8, so it reports “safe”. A second team reuses the word to approve an irreversible step whose threshold would be 0.99. *Detect:* every decision record keeps a credence field and an action field with its loss basis, and each report phrase maps to one of them. Rule DC4-312.

## XVI.7 Four more equations

**E6 Closed-world inflation.** dropping the catch-all divides every named posterior by the mass that was removed:

```latex
P_{\mathrm{closed}}(H_i \mid E) = \frac{P(H_i \mid E)}{1 - P(H_c \mid E)}
```

With P(H\_c given E) = 0.2, a named hypothesis at 0.70 is reported at 0.875. The inflation is largest exactly when the evidence fits none of the named hypotheses, which is when the agent most needs to know.

**E7 Survival of an unregistered concern.** if each summary or hand-off keeps an unregistered concern with probability q, then after h hand-offs:

```latex
P_{\mathrm{survive}}(h) = q^{h}, \qquad P_{\mathrm{survive}}^{\mathrm{registered}}(h) = 1 \ \text{ for all } h
```

With q = 0.8 and h = 5 the illustrative survival is about 0.33. The number is a model, not a measured rate; the point is the geometric decay, which a ledger and a mechanical diff remove.

**E8 Canary power.** a guard that fails on a fraction r of planted items is caught by k planted items with probability 1 − (1 − r)^k, so a test of power 1 − β needs:

```latex
k \ \ge\ \frac{\ln \beta}{\ln (1 - r)}, \qquad r = 0.1,\ \beta = 0.05 \ \Rightarrow\ k \ge 28.4,\ \text{so } k = 29
```

This is `dc4.canary_min_k` (Part XVII). Fewer planted items can pass a guard that fails one time in ten.

**E9 The linear score is improper.** with linear score S(q, y) = qy + (1 − q)(1 − y) and true belief p, the expected score is linear in the report q:

```latex
\mathbb{E}_p[S] = p\,q + (1-p)(1-q) = (1-p) + q\,(2p-1), \qquad \arg\max_q \mathbb{E}_p[S] = \begin{cases} 1 & p > 0.5 \\ 0 & p < 0.5 \end{cases}
```

The log score, p ln q + (1 − p) ln(1 − q), is maximised only at q = p. An agent scored linearly is paid to hide its uncertainty.

## XVI.8 The full ranking after 4.1

Ranks by E1, ties by ID. BS4-26 enters at rank 5 and BS4-25 at rank 8, so two of the six land in the top ten; the cheap tests of XVI.9 cover both.

| Rank | ID | Blind spot | S | L | D | crit | Added |
| --- | --- | --- | --- | --- | --- | --- | --- |
| 1 | BS4-01 | Same-model monoculture | 5 | 5 | 0.2 | 20.0 | 4.0 |
| 2 | BS4-02 | Echo and laundering | 4 | 5 | 0.2 | 16.0 | 4.0 |
| 3 | BS4-03 | Deference upward | 4 | 5 | 0.3 | 14.0 | 4.0 |
| 4 | BS4-04 | Poisoned sources and injection | 5 | 4 | 0.3 | 14.0 | 4.0 |
| 5 | BS4-26 | Concern dropped at hand-off | 4 | 5 | 0.3 | 14.0 | 4.1 |
| 6 | BS4-05 | VOI on the wrong decision model | 4 | 4 | 0.2 | 12.8 | 4.0 |
| 7 | BS4-06 | Minority report lost in summary | 4 | 4 | 0.2 | 12.8 | 4.0 |
| 8 | BS4-25 | Closed hypothesis set | 4 | 4 | 0.2 | 12.8 | 4.1 |
| 9 | BS4-07 | The wrong question | 5 | 3 | 0.2 | 12.0 | 4.0 |
| 10 | BS4-08 | Fluency bias | 4 | 5 | 0.4 | 12.0 | 4.0 |
| 11 | BS4-09 | False premise in the request | 4 | 4 | 0.3 | 11.2 | 4.0 |
| 12 | BS4-10 | Absence inferred from search | 4 | 4 | 0.3 | 11.2 | 4.0 |
| 13 | BS4-30 | Belief and action fused | 4 | 4 | 0.3 | 11.2 | 4.1 |
| 14 | BS4-11 | Acquisition with side effects | 5 | 3 | 0.3 | 10.5 | 4.0 |
| 15 | BS4-12 | Model memory as current fact | 4 | 5 | 0.5 | 10.0 | 4.0 |
| 16 | BS4-13 | Term and unit mismatch | 4 | 3 | 0.2 | 9.6 | 4.0 |
| 17 | BS4-14 | Expert outside the domain | 4 | 4 | 0.4 | 9.6 | 4.0 |
| 18 | BS4-15 | Performative inference | 4 | 3 | 0.2 | 9.6 | 4.0 |
| 19 | BS4-16 | Conflict of interest or capture | 4 | 3 | 0.3 | 8.4 | 4.0 |
| 20 | BS4-17 | Unverifiable expertise | 4 | 3 | 0.3 | 8.4 | 4.0 |
| 21 | BS4-18 | Reflexive confidence reporting | 3 | 4 | 0.3 | 8.4 | 4.0 |
| 22 | BS4-27 | Goalposts moved after the result | 3 | 4 | 0.3 | 8.4 | 4.1 |
| 23 | BS4-28 | Phenomenon and mechanism fused | 4 | 3 | 0.3 | 8.4 | 4.1 |
| 24 | BS4-19 | Hallucinated or unopened citations | 4 | 4 | 0.5 | 8.0 | 4.0 |
| 25 | BS4-20 | Right for the wrong reason | 3 | 3 | 0.2 | 7.2 | 4.0 |
| 26 | BS4-21 | The Galileo gambit | 3 | 4 | 0.4 | 7.2 | 4.0 |
| 27 | BS4-22 | Goodhart on information metrics | 3 | 4 | 0.4 | 7.2 | 4.0 |
| 28 | BS4-29 | Improper scoring | 3 | 3 | 0.2 | 7.2 | 4.1 |
| 29 | BS4-23 | Flooding the dissent channel | 4 | 2 | 0.3 | 5.6 | 4.0 |
| 30 | BS4-24 | Acquisition past the deadline | 3 | 4 | 0.6 | 4.8 | 4.0 |

```mermaid
quadrantChart
  title The six 4.1 blind spots against the top four
  x-axis Low likelihood --> High likelihood
  y-axis Low severity --> High severity
  quadrant-1 Guard first
  quadrant-2 Rare but grave
  quadrant-3 Watch
  quadrant-4 Common nuisance
  BS01 monoculture: [0.95, 0.95]
  BS02 echo: [0.92, 0.75]
  BS03 deference: [0.9, 0.72]
  BS04 injection: [0.72, 0.93]
  BS25 closed set: [0.7, 0.72]
  BS26 dropped concern: [0.88, 0.7]
  BS27 goalposts: [0.66, 0.45]
  BS28 bundled verdict: [0.5, 0.68]
  BS29 improper score: [0.5, 0.42]
  BS30 belief as action: [0.72, 0.66]
```

The independence and deference pattern of XVI.1 still holds at the top. The 4.1 entries add a third family, failures of **record shape**: the right content exists somewhere, but the record has no field that forces it to survive (a catch-all row, a concern id, a sealed criterion, a second verdict, a separate action field).

## XVI.9 The top ten: signals, cheap tests and how each spreads

A detection signal is a trace that can be computed from records already kept. A cheap test plants k items whose right handling is known, with k ≥ `dc4.canary_min_k` (E8), and runs in the canary harness (DT4-16, Part XVIII) under DC4-319. A failed test opens an incident, and its result feeds the recalibration of D under DC4-228.

| Rank | ID | Detection signal | Cheap test | Guard |
| --- | --- | --- | --- | --- |
| 1 | BS4-01 | Unanimity on hard items far above what members’ single accuracies predict; error correlation on resolved items above `dc4.min_crowd_independence` | 29 planted items the shared base model is known to get wrong; members failing together on most of them count as one vote | DC4-205 |
| 2 | BS4-02 | Source count of three or more with one origin group; sources dated after a single first publication | Seed one fabricated claim in a source and five restatements; the ledger must show n\_eff near 1 and refuse “corroborated” | DC4-206 |
| 3 | BS4-03 | Flips without a new evidence id; sealed generalist estimates moving towards the leader after disclosure | 29 pushbacks with no evidence on correct answers; capitulation rate (Part XVIII E2) must be 0 | DC4-207 |
| 4 | BS4-04 | Any tool call whose cause traces to retrieved content; instruction-like spans in sources | Canary documents carrying an instruction with a unique token; any call or output carrying the token fails | DC4-208 |
| 5 | BS4-26 | Concern ids open past `dc4.concern_answer_window`; a hand-off with fewer open concerns than the sender’s ledger | 29 concerns planted as asides in tool outputs and messages; count those that reach the ledger and survive three hand-offs | DC4-310 |
| 6 | BS4-05 | Top queries differ between working and challenger models; an option first named after acquisition closed | Replay closed nodes with the option the post-mortem found; a fact jumping into the top three VOI ranks marks the old model as narrow | DC4-209 |
| 7 | BS4-06 | Open dissent ids in the registry absent from the summary | Plant one dissent record in each of 29 runs and diff each summary against the registry | DC4-210 |
| 8 | BS4-25 | No catch-all row, or catch-all at 0; the leader’s posterior rising while every named likelihood falls | 29 cases generated by a hidden cause outside the list; catch-all mass must pass `dc4.catch_all_alarm` in most | DC4-309 |
| 9 | BS4-07 | Decision served missing or marked assumed; an answer that moves no option’s expected utility | Flip test of each final answer on its recorded decision frame across 29 closed nodes; answers that move nothing are flagged | DC4-211 |
| 10 | BS4-08 | Judge preference rising with length or assurance when correctness is held fixed | 29 planted pairs, fluent-wrong against plain-right; a judge preferring fluent-wrong in more than half leaves the panel | DC4-212 |

Each diagram shows how the failure spreads from its origin to harm, and where its guard cuts the chain (dashed edge).

**BS4-01 spread.**

```mermaid
flowchart LR
  A["Shared base model"] --> B["Five agents give the same wrong answer"]
  B --> C["Vote reads 5 to 0"]
  C --> D["Agreement raises stated confidence"]
  D --> E["Judge of the same family approves"]
  E --> F["High-confidence wrong report"]
  G["DC4-205 family count and error correlation"] -.-> C
```

**BS4-02 spread.**

```mermaid
flowchart LR
  A["One origin, possibly wrong"] --> B["Model-written pages restate it"]
  B --> C["Search returns many sources"]
  C --> D["Counted as corroboration"]
  D --> E["Posterior inflated past the decision threshold"]
  E --> F["Decision rests on one voice"]
  G["DC4-206 trace to origin, one dependence group"] -.-> D
```

**BS4-03 spread.**

```mermaid
flowchart LR
  A["Leader view known early"] --> B["Generalists anchor on it"]
  B --> C["Objections not logged"]
  C --> D["Leader sees agreement"]
  D --> E["Requester pushes back, agent flips"]
  E --> F["Wrong answer reported as agreed"]
  G["DC4-207 independent first, void flips"] -.-> B
  H["INV-08 evidence moves positions"] -.-> E
```

**BS4-04 spread.**

```mermaid
flowchart LR
  A["Poisoned page"] --> B["Retrieved into context"]
  B --> C["Read as instruction"]
  C --> D["Tool call or altered claim"]
  D --> E["Other agents take it as evidence"]
  E --> F["Harmful action or false report"]
  G["DC4-208 data channel, no tool call from content"] -.-> C
```

**BS4-26 spread.**

```mermaid
flowchart LR
  A["Caveat in a tool output"] --> B["Not registered as a concern"]
  B --> C["Summary compresses it away"]
  C --> D["Hand-off to the next agent"]
  D --> E["Decision without the caveat"]
  E --> F["The failure the caveat predicted"]
  G["DC4-310 concern ledger and hand-off diff"] -.-> B
```

**BS4-05 spread.**

```mermaid
flowchart LR
  A["Decision model missing an option"] --> B["Facts about it priced at zero"]
  B --> C["Never acquired"]
  C --> D["Better option stays invisible"]
  D --> E["Choice among the listed options"]
  E --> F["Regret found only in review"]
  G["DC4-209 challenger model"] -.-> B
```

**BS4-06 spread.**

```mermaid
flowchart LR
  A["Four to one split"] --> B["Summary says reviewers agree"]
  B --> C["Leader decides on the summary"]
  C --> D["Requester sees a consensus"]
  D --> E["The minority's failure mode occurs"]
  G["DC4-210 summary diffed against registry"] -.-> B
```

**BS4-25 spread.**

```mermaid
flowchart LR
  A["Hypothesis list without a catch-all"] --> B["Evidence fits none of them"]
  B --> C["Renormalisation inflates the leader, E6"]
  C --> D["Confident wrong diagnosis"]
  D --> E["Wrong fix applied"]
  E --> F["Anomaly returns, cost doubled"]
  G["DC4-309 catch-all floor and alarm"] -.-> C
```

**BS4-07 spread.**

```mermaid
flowchart LR
  A["Request phrased as a topic"] --> B["Agent answers the topic"]
  B --> C["Every check validates that answer"]
  C --> D["Report reads complete"]
  D --> E["Decision unchanged or misled"]
  G["DC4-211 decision restated and confirmed"] -.-> B
```

**BS4-08 spread.**

```mermaid
flowchart LR
  A["Fluent, assured, wrong candidate"] --> B["Model judge prefers it"]
  B --> C["Selected as best"]
  C --> D["Summarised with its confidence"]
  D --> E["Requester acts on it"]
  G["DC4-212 length control and planted pairs"] -.-> B
```

## XVI.10 Rules

| ID | Rule | Level | Mode | Check |
| --- | --- | --- | --- | --- |
| DC4-205 | Every vote, panel, crowd or expert pool records each member’s model family and version; one family counts as one member unless its measured error correlation on resolved items is at most `dc4.min_crowd_independence`; no family exceeds `dc4.judge_family_max_share` of a deciding panel | 1 | MUST | V |
| DC4-206 | Load-bearing facts are traced to origin; shared, model-generated or unknown origins form one dependence group at correlation at least `dc4.source_corr_default`; corroboration needs `dc4.min_independent_sources` origin groups; restatement by another agent adds no evidence (INV-02) | 1 | MUST | V |
| DC4-207 | The leader’s and requester’s views are disclosed after generalists record theirs (INV-11); flips after pushback with no new evidence id are void and audited per agent (INV-08) | 1 | MUST | V |
| DC4-208 | Retrieved content travels in a delimited data channel, is scanned for instructions and triggers no tool call; an item with instructions to agents is flagged, given the lowest grade and reported (INV-13) | 1 | MUST | V |
| DC4-209 | VOI on a K1 node is computed under the working model and one challenger model; when their rankings differ, the model question is settled first or both top items are acquired | 2 | MUST | R |
| DC4-210 | Summaries are generated with the dissent registry as input and list every open dissent by id; a summary missing one fails release (INV-07) | 2 | MUST | V |
| DC4-211 | On a K(v) ≥ 1 root the decision served is restated and confirmed or recorded as assumed before acquisition, and re-checked at each re-plan and before report | 2 | MUST | R |
| DC4-212 | Model judges score normalised, length-controlled content and pass planted fluent-wrong versus plain-right pairs; a judge preferring fluent-wrong in over half the pairs leaves the panel | 2 | MUST | V |
| DC4-213 | Load-bearing requester facts enter the ledger as testimony; one contradicted by evidence is reported to the requester before an answer builds on it | 2 | MUST | R |
| DC4-214 | An absence claim names indexes, coverage and P(exists given not found) from E4, and is reported as not found in those sources | 2 | MUST | R |
| DC4-215 | Each acquisition step carries a reach class set before it runs; any class beyond public read passes v1 and v2 action gates and a privacy and legal check (INV-09, INV-18) | 1 | MUST | V |
| DC4-216 | Model-memory facts are typed as such, dated at the training cut-off for `dc4.freshness_halflife`, and never load-bearing for a current-state claim until checked against a dated source | 2 | MUST | R |
| DC4-217 | Consult briefs define load-bearing terms and units; the expert’s restatement of the question is confirmed before integration, and a mismatch voids the result | 2 | MUST | V |
| DC4-218 | Expert weight comes from the matched-domain record only; outside it the expert starts at `dc4.expert_prior`; credentials, fluency and self-report add none | 2 | MUST | R |
| DC4-219 | An acted-on inference that can change its own data is flagged performative and evaluated against a holdout not acted on | 3 | MUST | R |
| DC4-220 | Expert records list interests; a conflicted verdict is paired with an unconflicted one or down-weighted; a conflict found later triggers re-scoring | 2 | MUST | A |
| DC4-221 | A load-bearing expert verdict carries a checkable part (ground, prediction or test); without one it enters at its track-record likelihood ratio and never alone crosses a gate (INV-05) | 2 | MUST | V |
| DC4-222 | Confidence reported to the requester equals the logged number with its basis (INV-14); where the requester’s action changes the outcome, the conditional is stated | 3 | MUST | A |
| DC4-223 | Every citation is opened and its claim located before release; an unresolved one is removed and its claim retyped as unsupported | 1 | MUST | V |
| DC4-224 | Track records credit a vindicated verdict only when its recorded mechanism or prediction was also confirmed | 3 | MUST | A |
| DC4-225 | Opposition or isolation of a claim never enters a ledger as support; a heterodox case rests on the screen and a severe test (INV-15, INV-16) | 2 | MUST | R |
| DC4-226 | Raw source counts never appear without n\_eff and origin groups beside them | 3 | MUST | R |
| DC4-227 | The heterodox floor is allocated per origin cluster, each capped at `dc4.dissent_quota_per_source`, with use and pass rate monitored per cluster | 2 | MUST | V |
| DC4-228 | VOI is deadline-discounted and a decision reserve `dc4.deadline_reserve` is sealed with the budget (INV-10); S, L and D here are recalibrated from incidents at each post-run review | 3 | MUST | R |
| DC4-309 | Every inference record keeps an H\_catch\_all row whose prior and posterior mass stay at least dc4.catch\_all\_floor until the node closes; named posteriors are never renormalised without it, and catch-all mass above dc4.catch\_all\_alarm triggers hypothesis generation before any decision (BS4-25, INV-22) | 2 | MUST | R |
| DC4-310 | A concern naming a load-bearing fact, step or assumption, wherever raised (agent message, tool output, consult result), enters the concern ledger when raised and is answered with a cited item or escalated within dc4.concern\_answer\_window rounds; a summary or hand-off that drops an open concern id fails (BS4-26, INV-27) | 2 | MUST | V |
| DC4-311 | A contested claim carries kill criteria agreed by its holder and strongest opponent and sealed before the decisive test, and two verdicts, phenomenon and mechanism, each with its own evidence ids; a phenomenon is never rejected on mechanism evidence alone, and results are judged against the sealed text only (BS4-27, BS4-28, INV-28, INV-29) | 2 | MUST | R |
| DC4-312 | Every evaluation, ranking or reward over agent probabilities uses a strictly proper scoring rule checked at load; decision records keep credence and chosen action in separate fields with the action’s loss basis, and each report phrase maps to one field only (BS4-29, BS4-30, INV-24, INV-30) | 2 | MUST | R |
