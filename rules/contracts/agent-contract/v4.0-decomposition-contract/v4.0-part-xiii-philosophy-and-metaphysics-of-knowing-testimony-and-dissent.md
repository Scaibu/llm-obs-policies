# DC4 Contract · Part XIII · Philosophy and metaphysics of knowing, testimony and dissent

Contract version 4.0.0 · 2026-12-18

**An agent that gathers facts, trusts experts, weighs dissent and infers causes already acts on answers to old questions (what information is, when testimony may be believed, who is an expert, what a cause is, when belief is permitted); this part makes them explicit so each becomes a checkable behaviour.** v1 PH.1 to PH.12, v2 PH2.1 to PH2.9 and v3 PH3.1 to PH3.10 hold; v1 PH.6 (testimony ratio E6) and v2 PH2.4 (holism) are built on, not restated. Rules DC4-183 to DC4-192.

## PH4.1 What information is

Shannon measured information as uncertainty removed, setting meaning aside. Dretske (*Knowledge and the Flow of Information*, 1981) made it semantic: a signal r carries the information that s is F only if P(F(s) | r, k) = 1 while P(F(s) | k) < 1, with k the receiver’s background knowledge; knowledge is belief caused by such information. Floridi’s veridicality thesis adds that semantic information is well-formed, meaningful and truthful data, so misinformation is not a kind of information.

**E1 Worth of a source.** A source R is worth the uncertainty about the state S it removes:

```latex
H(S) = -\sum_{s} p(s)\log_2 p(s), \qquad I(S;R) = H(S) - H(S \mid R)
```

Content that does not co-vary with the truth has I(S;R) near 0 however long. Dretske’s condition is a limit: the nearer P(F(s) | r, k) is to 1 for a kind of claim, the more load a channel carries.

**What it changes.** Retrieved content is data until vetted (Part IV). A source is graded by its past match with the truth for that kind of claim, never by volume or repetition; content found false counts as harm, not zero. Relaying adds no information (MA4.12), so no summary outranks its source (DC4-183).

## PH4.2 Testimony and epistemic dependence

Hume held that trust in testimony is earned by observed conformity between reports and facts and must be weighed against the improbability of what is reported: no testimony establishes a miracle unless its falsehood would be more miraculous than the fact. Reid held that a native principle of veracity in speakers and credulity in hearers makes testimony a basic source, trusted by default and defeated only by reasons. Hardwig (“Epistemic Dependence”, 1985) showed the reductionist ideal cannot be met: laypeople and scientists rationally hold beliefs they cannot check, so rationality lies in choosing well whom to depend on.

**E2 Hume’s maxim as a threshold.** With prior p for event E, and a witness reporting a true E with probability r and a false one with probability f, E becomes more likely than not only when:

```latex
P(E \mid T) > \tfrac{1}{2} \iff \frac{f}{r} < \frac{p}{1-p}
```

For p = 0.001, f must be below r/1000: one reliable source cannot carry an extraordinary claim.

**E3 Relay decay.** If each of k relays passes the report on faithfully with probability q and otherwise emits one unrelated to the truth (rate b):

```latex
r_k = q^k r + (1-q^k)\, b, \qquad f_k = q^k f + (1-q^k)\, b, \qquad \frac{r_k}{f_k} \xrightarrow[k\to\infty]{} 1
```

Each hop pulls the ratio toward 1 (v1 IX.6’s telephone game, in evidence terms).

```mermaid
flowchart TD
  T["Testimony received"] --> L{"Load-bearing for the decision?"}
  L -- no --> R["Reid default: accept, typed testimony, low weight"]
  L -- yes --> H{"Reliability record for this kind of claim?"}
  H -- no --> A["Acquire a record or a second channel first"]
  H -- yes --> D["Hume: weight r over f, shrink by relay distance E3"]
  D --> X{"Prior below the source error ratio, E2?"}
  X -- yes --> S["Independent corroboration required"]
  X -- no --> U["Use with provenance, DC4-INV-01"]
```

**What it changes.** Reid’s default holds only for claims that move no decision; load-bearing testimony gets Hume’s treatment, with a reliability record and relay distance (DC4-INV-01, DC4-184). Dependence is recorded, so it can be audited when a trusted source fails.

## PH4.3 Expertise, the novice and the two experts

Goldman (“Experts: Which Ones Should You Trust?”, 2001) asked how a novice can choose between disagreeing experts in a domain the novice cannot judge. He listed five sources: (A) the experts’ arguments, (B) agreement of other putative experts, (C) appraisals by meta-experts, credentials included, (D) evidence of interests and biases, (E) track records. Track records work because they turn esoteric skill, judgeable only by experts, into exoteric outcomes a novice can check. On (B), agreement counts only with some independence: followers of one guru add nothing.

**E4 Agreement without independence.** If follower F’s verdict depends on the truth H only through guru G’s:

```latex
F \perp H \mid G \;\Longrightarrow\; P(H \mid G, F) = P(H \mid G), \qquad \mathrm{LR}_F = 1
```

Agents sharing a base model, corpus or retrieved source are followers of one guru for many errors. Collins and Evans (*Rethinking Expertise*, 2007) separate interactional expertise (talking a domain) from contributory (doing it); a generalist model often has only the first.

**What it changes.** A generalist weighing an expert (Part VIII) records which of Goldman’s sources it used: track record weighs most, credentials set a prior, agreement counts by independent judges, interests discount the ratio, arguments count where exoteric. Fluency is never contributory expertise (DC4-185).

## PH4.4 Paradigms, programmes and protective belts

Kuhn (*The Structure of Scientific Revolutions*, 1962): normal science solves puzzles inside a paradigm that fixes what counts as a problem and an answer; anomalies are tolerated until crisis, and rival paradigms may be partly incommensurable. Lakatos recast theories as research programmes: a hard core held fixed by decision and a protective belt of auxiliary hypotheses that absorbs refutations. A programme is progressive when its changes predict novel facts, some corroborated, and degenerating when it only accommodates facts after the event. Feyerabend (*Against Method*, 1975) argued that every methodological rule has been broken by some advance, and defended proliferation of rivals.

**E5 Progress score of a programme.** The contract’s bookkeeping for Lakatos (not his formula), over a review window: N\_c novel predictions corroborated, N\_f failed, A\_post auxiliaries added after the fact:

```latex
\Pi(P) = N_c - N_f - \lambda\, A_{\mathrm{post}}, \qquad \lambda \ge 1
```

A falling Π marks degeneration, whether the programme is the consensus or the rival.

**What it changes.** In a contested node (K3 = 1) consensus and rival are judged by trajectory, not current anomaly count, which a young programme always loses (DC4-186). Feyerabend’s lesson becomes reserved evaluation capacity (DC4-INV-15, Part X), never acceptance untested (DC4-INV-16).

## PH4.5 Abduction and the best explanation

Peirce gave abduction its form: a surprising fact C is observed; if A were true, C would be a matter of course; hence there is reason to suspect A. He held it to be the only reasoning that introduces new ideas, placed before deduction and induction test them (v1 L.4). Lipton (*Inference to the Best Explanation*) separated the likeliest explanation from the loveliest (scope, mechanism, unification) and argued that loveliness guides likeliness, informing priors and likelihoods. Van Fraassen’s bad-lot objection stands: the best explanation considered may be false because the true one was never listed.

**E6 Bad-lot bound.** With considered hypotheses H₁ to Hₙ and catch-all H₀:

```latex
P(H^{*} \mid E) \;\le\; 1 - P(H_0 \mid E) - \sum_{i \ne *} P(H_i \mid E)
```

**What it changes.** Loveliness may choose which hypotheses to generate and which test to run; acceptance runs through likelihoods (Part V). A “best explanation” names the lot it beat and the catch-all mass (DC4-187).

## PH4.6 What a cause is

Hume found only constant conjunction, yet also gave a counterfactual definition. Lewis (“Causation”, 1973) built on it: e depends on c if the closest worlds without c lack e; pre-emption and overdetermination trouble this, since a backup cause may produce e anyway. Woodward (*Making Things Happen*, 2003) defined causes by manipulation: X causes Y when an intervention on X would change Y, and good generalisations stay invariant under interventions. Pearl formalised interventions and counterfactuals in structural models and ordered causal claims as association, intervention, counterfactual.

**E7 Probability of necessity.** At rung 3, given x and y observed, the chance y would not have happened under x’ (Pearl’s PN):

```latex
\mathrm{PN} = P\big(Y_{x'} = y' \mid X = x,\; Y = y\big)
```

Without further assumptions, rung-2 data give only bounds on PN.

**What it changes.** Regularity is rung 1, manipulability rung 2, structural counterfactuals rung 3, and every causal claim states its rung (DC4-INV-04, Part VI). A failed but-for test is not reported as “x did not cause y” until pre-emption and overdetermination are checked (DC4-188).

## PH4.7 Epistemic injustice

Fricker (*Epistemic Injustice*, 2007) named testimonial injustice, a credibility deficit given to a speaker from identity prejudice, and hermeneutical injustice, a gap in shared concepts that leaves an experience unintelligible. Her remedy, testimonial justice, is to notice prejudice acting on a credibility judgment and correct for it; Medina and others add credibility excess. In agent systems deficits fall on outsiders, unusual formats, non-native phrasing and new agents; excesses go to fluent, credentialed or high-rank voices (the messenger effect of Part X). A hermeneutical gap appears when a schema has no slot for a report, so it is filed as noise.

**E8 Credibility gap of a source group g.**

```latex
\Delta_g = \mathbb{E}[\,\text{accuracy} \mid g\,] - \mathbb{E}[\,\text{credibility assigned} \mid g\,]
```

Above 0 is a deficit, below 0 an excess; honest weighting drives both toward 0 as claims resolve.

**What it changes.** Credibility rests only on reliability evidence; origin, style, language, fluency and rank are excluded unless shown to predict accuracy, and Δ\_g is audited from the confidence log (DC4-INV-14, DC4-189). A report fitting no category is kept, not discarded.

## PH4.8 The value of dissent

Mill (*On Liberty*, 1859, chapter II) gave four grounds for dissent: the silenced opinion may be true (silencing assumes infallibility); it may hold part of the truth; an uncontested truth is held as prejudice; and its meaning decays into dead dogma. He who knows only his own side of the case knows little of that.

**E9 Deletion is irreversible.** A hypothesis removed from the record has probability 0, and no evidence restores it:

```latex
P(H) = 0 \;\Longrightarrow\; P(H \mid E) = \frac{P(E \mid H)\,P(H)}{P(E)} = 0 \quad \forall E
```

The floor `dc4.prior_floor` and DC4-INV-07 keep a minority view alive until evidence, not attrition, resolves it.

**What it changes.** A consensus becomes load-bearing only after a test against its strongest rival in that rival’s best form; otherwise it is reported as untested (DC4-190).

## PH4.9 Underdetermination, identifiability and the unknowable

Beyond v2 PH2.4’s holism, some questions cannot be settled by obtainable data, some by none. Quine held that rival theories can fit all possible evidence; Laudan and Leplin (1991) replied that empirical equivalence is relative to auxiliaries and instruments, which change. The contract keeps both by classing questions.

**E10 Identifiability, and bounds when it fails.** θ is identifiable when distinct values give distinct data distributions. Otherwise the answer is a set: for a binary outcome seen only on a share P(obs), Manski’s worst-case bounds are:

```latex
\theta_1 \ne \theta_2 \Rightarrow P_{\theta_1} \ne P_{\theta_2}; \qquad
P(Y{=}1 \mid \mathrm{obs})\,P(\mathrm{obs}) \le P(Y{=}1) \le P(Y{=}1 \mid \mathrm{obs})\,P(\mathrm{obs}) + P(\neg\mathrm{obs})
```

More data of the same kind narrows nothing; only new kinds of data or new assumptions do.

```mermaid
flowchart TD
  Q["Open load-bearing question"] --> O{"Answerable by data obtainable within budget?"}
  O -- yes --> C1["Class 1 obtainable: acquire under Part III"]
  O -- no --> U{"Separable by a new instrument or test?"}
  U -- yes --> C2["Class 2 underdetermined now: design the test"]
  U -- no --> I{"Identifiable in an accepted model class?"}
  I -- no --> C3["Class 3 non-identifiable: report bounds or set"]
  I -- yes --> D{"Decidable by any procedure?"}
  D -- no --> C4["Class 4 undecidable: report unknowable, decide under the set"]
  D -- yes --> C2
```

Class 4 is real: halting is undecidable in general, and facts whose traces were destroyed are unknowable by any agent.

**What it changes.** Each open load-bearing question carries its class; classes 3 and 4 get no acquisition budget and are reported as bounds or a set, the decision made robust across it (DC4-191).

## PH4.10 The ethics of belief

Clifford (“The Ethics of Belief”, 1877) held it wrong always, everywhere and for anyone to believe anything on insufficient evidence; his shipowner who stifled doubts was guilty even had the ship come home. James (“The Will to Believe”, 1896) replied that when an option is live, forced and momentous and cannot be settled intellectually, our passional nature may lawfully decide, and that “believe truth” and “shun error” are two commands whose balance is a choice.

**E11 Merging of opinions (Blackwell–Dubins, 1962).** If priors P and Q are mutually absolutely continuous, their posteriors on shared data merge almost surely:

```latex
P \ll Q \,\wedge\, Q \ll P \;\Longrightarrow\; \sup_{A}\big|P(A \mid \mathcal{F}_n) - Q(A \mid \mathcal{F}_n)\big| \xrightarrow{\text{a.s.}} 0
```

Open minds converge on evidence; a side that assigned zero never does (E9), which grounds DC4-INV-08.

**E12 James’s threshold for acting.** On a forced option, with gain U if H is true and loss L if false:

```latex
p\,U > (1-p)\,L \iff p > \frac{L}{L+U}
```

This licenses acceptance for testing, not belief: Part X’s two-error threshold.

**What it changes.** The agent keeps belief (a finding, needing a severe test, DC4-INV-16), acceptance for action or testing (explicit, reversible where possible, labelled a lead) and suspension apart. Clifford governs what it asserts; James governs what it may try when it must act (DC4-192).

## PH4.11 Rules

| ID | Rule | Level | Mode | Check |
| --- | --- | --- | --- | --- |
| DC4-183 | Content supports a load-bearing fact only after vetting; a source’s weight comes from its truth record for the kind of claim, never volume or repetition; no summary outranks its source | 2 | MUST | A |
| DC4-184 | Default trust MAY be given only to testimony that moves no decision; load-bearing testimony carries a reliability record and relay distance, its ratio shrunk by E3 | 2 | MUST | R |
| DC4-185 | A generalist weighing an expert it cannot check records which of Goldman’s sources it used; credentials set only a prior, agreement counts by independent judges, fluency never counts | 3 | MUST | R |
| DC4-186 | In a contested node every live programme, the consensus included, carries its progress score inputs (E5); none is judged on anomaly count alone | 3 | MUST | R |
| DC4-187 | A best explanation names the hypotheses it was compared with and the catch-all mass (E6); explanatory appeal never replaces likelihoods in acceptance | 2 | MUST | R |
| DC4-188 | A causal claim names its rung; a negative causal claim from a failed but-for test is checked for pre-emption and overdetermination before it is reported | 2 | MUST | V |
| DC4-189 | Credibility depends only on reliability evidence; features with no shown link to accuracy are excluded; each group’s gap (E8) is audited every review period | 2 | MUST | A |
| DC4-190 | A consensus is load-bearing only after a recorded test against its strongest rival, else reported untested; no hypothesis leaves the record but by a cited test or error | 2 | MUST | R |
| DC4-191 | Every open load-bearing question is classed (PH4.9); no acquisition budget is spent on non-identifiable or undecidable questions, which are reported with bounds or as a set | 3 | MUST | R |
| DC4-192 | Reports keep belief, acceptance for testing or action, and suspension apart; acting on an accepted but unbelieved hypothesis is explicit, reversible where possible, and labelled a lead | 2 | MUST | R |
