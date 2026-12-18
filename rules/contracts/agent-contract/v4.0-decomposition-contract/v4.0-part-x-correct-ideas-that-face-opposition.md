# DC4 Contract · Part X · Correct ideas that face opposition

Contract version 4.0.0 · 2026-12-18

**History shows correct ideas rejected for decades by competent, honest people, and it shows far more wrong ideas whose authors were sure they were the next Galileo; an agent system faces both errors at once, and it can fail either way faster and at greater scale than any human institution.** This part treats selection of unconventional answers as a two-error problem with unequal costs, maps the mechanisms that reject correct ideas onto their agent-system analogues, and gives every screened heterodox candidate a real test without lowering the bar for belief. Rules DC4-141 to DC4-158.

## X.1 What history actually shows

Each case is stated at the level the record supports, with the detail the popular story leaves out.

| Case | What was proposed | Why it was resisted | What settled it | The detail that matters for agents |
| --- | --- | --- | --- | --- |
| Semmelweis, Vienna, 1847 | Doctors carried “cadaverous particles” from autopsies to mothers; handwashing in chlorinated lime cut puerperal fever deaths | No mechanism before germ theory; it implied doctors were killing patients; he published late (1861) and attacked critics | Germ theory and antisepsis (Pasteur, Lister), after his death in 1865 | The intervention was cheap and the data were strong; the theory was rejected and the cheap act went with it (XI.6) |
| Wegener, from 1912 | Continents move: coastline fit, matching fossils, rocks and past climates | His proposed driving forces were physically inadequate | Seafloor spreading and plate tectonics in the 1960s; he died in 1930 | The critics were right about the mechanism and wrong about the phenomenon; the two claims needed separate verdicts (DC4-144) |
| Mendel, 1865 to 1866 | Discrete heritable factors with fixed ratios in peas | Local journal, mathematics in a non-mathematical field; ignored, not refuted | Rediscovered in 1900 (de Vries, Correns and others) | Fisher (1936) argued his data fit too well for chance: a correct idea can come with suspect data |
| Boltzmann, 1870s to 1906 | Matter is atoms; thermodynamics is statistics over their motion | Doubt that unobservable atoms were real (Mach); energeticism (Ostwald) | Einstein on Brownian motion (1905), Perrin’s experiments; he died in 1906 | The dispute was about what counts as evidence, not about the data |
| McClintock, late 1940s to 1951 | Genetic elements that move within chromosomes and control other genes, in maize | Hard to follow, against a static genome; historians describe incomprehension and neglect more than hostility | Transposons found in bacteria and elsewhere; Nobel Prize 1983 | Even the opposition story gets distorted: read the record, not the legend |
| Marshall and Warren, 1979 to 1984 | Ulcers and gastritis are largely caused by a bacterium, Helicobacter pylori | Belief that bacteria could not live in stomach acid; ulcers blamed on stress and acid | Culture, Marshall’s self-ingestion and gastritis (1984), eradication trials cutting recurrence; Nobel 2005 | They met the field’s own standard (Koch’s postulates, trials), not persecution claims |
| Shechtman, 1982 | A metal alloy with tenfold diffraction symmetry, forbidden for periodic crystals | Contradicted a founding result of crystallography; Linus Pauling opposed it publicly for years | Independent replication, aperiodic order; Nobel 2011 | One eminent authority can hold a field against data: an override, not evidence |
| Galileo, 1610 to 1633 | Telescopic evidence for a Sun-centred system | Church authority; also live objections (no stellar parallax until Bessel, 1838) | Evidence accumulated over two centuries | His tide argument was wrong: right conclusions can rest on wrong arguments |

The counterweight is as historical. N-rays (Blondlot, 1903) were seen by many until Robert Wood secretly removed a key part of the apparatus and the reports went on. Polywater was contamination. Cold fusion (1989) failed replication. Lysenkoism is the inverse: a wrong heterodoxy imposed by political power. **Opposition is not evidence of truth, and conformity is not evidence of error.** Carl Sagan’s point stands: that some geniuses were laughed at does not make everyone laughed at a genius. Citing persecution as evidence is the Galileo gambit, and it carries likelihood ratio 1 (DC4-148).

## X.2 The two errors and their prices

A contested node (K3 = 1) faces two errors: **Type A** accepts a crank or a confident error; **Type B** rejects a correct unconventional answer. Reality usually exposes a Type A error later. A Type B error is often never caught, because a rejected candidate is not tested and so cannot produce the evidence that would rehabilitate it. **Rejection is self-sealing; acceptance is self-exposing.** That asymmetry is why v4 separates accepting a candidate for testing from accepting it as true.

**E1 Accept-for-testing threshold.** a candidate with posterior p is tested when the expected gain of testing exceeds its cost, given test power 1 − β, false-pass rate α, gain G if a true candidate is confirmed, loss L if a false one passes, and test cost c:

```latex
p\,(1-\beta)\,G \;-\; (1-p)\,\alpha\,L \;-\; c \;\ge\; 0
\quad\Longleftrightarrow\quad
p \;\ge\; t^{*} = \frac{c + \alpha L}{(1-\beta)\,G + \alpha L}
```

When G is large and the test cheap and specific, t\* is tiny: a 1 percent candidate deserves a test if confirming it is worth about a hundred tests. **The threshold for testing is set by stakes, the threshold for belief by evidence.** The agent computes t\* from recorded inputs (DC4-145) and derives it from MA4.9, not from a convention.

**E2 Posterior of a heterodox claim after passing tests.** with base rate π0 for claims of this kind and k independent passes of a test with power 1 − β and false-pass rate α:

```latex
\frac{\pi_k}{1-\pi_k} \;=\; \frac{\pi_0}{1-\pi_0}\left(\frac{1-\beta}{\alpha}\right)^{k},
\qquad
\pi_1 = \frac{0.01 \times 0.8}{0.01 \times 0.8 + 0.99 \times 0.05} \approx 0.14
```

One good test lifts a 1 percent claim to 14 percent; three independent passes lift it past 0.95. Tests by one team on one apparatus are not independent, so k becomes its effective count (MA4.3), and a single striking result stays a lead (XI.5).

## X.3 Why correct ideas are rejected, and the same failure inside an agent system

| Mechanism | Historical form | Agent-system form | Guard |
| --- | --- | --- | --- |
| No known mechanism | Semmelweis, Wegener | Evaluator rejects an answer it cannot explain within its model | Judge the phenomenon on its own evidence (DC4-144) |
| Paradigm protection | Anomalies explained away by auxiliary assumptions (Kuhn; Lakatos’s protective belt, PH4.4) | The consensus answer is patched ad hoc after each failed test | Count patches; mark a degenerating consensus (DC4-153) |
| Burden-of-proof asymmetry | Newcomer must prove; incumbent need not | Default answer wins every tie by construction | Burden set by stakes and prior on both sides (XI.6) |
| Incumbent interest | Doctors implicated by Semmelweis | The consensus author reviews the challenge (self-confirmation, v2 IV) | Author never adjudicates the challenge alone (DC4-150) |
| Reviewer homophily | Reviewers trained in the same school | Judges, voters and generators share one base model or one prompt | Diverse panel, n\_eff reported (DC4-149) |
| Messenger effects | Outsider, unfamiliar mathematics, abrasive style | Fluency bias in model judges (Part VII); small models or tool outputs discounted | Style-normalised, status-blind review (DC4-151); testimonial injustice (PH4.7) |
| Fear of public error | Reputations staked on the old view | Preference data reward agreement with user and consensus | Consensus-trained judges never sole judge on K3 (DC4-157) |
| Authority as override | Pauling and quasicrystals; the Inquisition and Galileo | A leader’s verdict skips the ledger | Authority enters as evidence with a likelihood ratio (DC4-INV-05) |
| Conformity | Asch: subjects often conformed to a unanimous wrong majority; one dissenting ally sharply cut conformity | Later agents echo earlier ones (cascade, MA4.10) | Independent first (DC4-INV-11); a dissent channel (DC4-158) |
| Sycophancy | Telling the patron what pleases | The agent drops a correct answer under requester pushback | Evidence moves positions (DC4-INV-08, Part XI) |

Asch’s lesson for design: one protected dissenter changes a group far more than its vote share suggests. The floor and the designated dissenter are that ally.

```mermaid
flowchart TD
  N["Normal work under a consensus"] --> AN["Anomaly logged with Bayesian surprise"]
  AN --> P{"Explained by a recorded check?"}
  P -->|"yes, with new successful prediction"| N
  P -->|"only by an ad hoc patch"| PC["Patch counted against the consensus"]
  PC --> DG{"Patches exceed successful predictions?"}
  DG -->|"no"| N
  DG -->|"yes"| CR["Consensus marked degenerating"]
  CR --> HQ["Heterodox candidates raised in the floor queue"]
  HQ --> T["Severe discriminating test, Part XI"]
  T -->|"candidate passes"| SH["Shift recorded as a finding"]
  T -->|"candidate fails"| N
```

## X.4 Crank or genius: the validity screen

A screen cannot tell genius from crank; it tells a testable claim from an untestable one. It asks about the claim’s form, not its conventionality, and never requires a correct mechanism, which Wegener would have failed while being right.

| Screen item | Passes when | Why it discriminates |
| --- | --- | --- |
| S1 Risky prediction | States, before observation, an outcome the consensus predicts differently | Cranks shield claims from refutation; sound heterodoxy invites it |
| S2 Consilience | Explains what the consensus explains, plus the anomaly | A theory that fits the anomaly but loses the old evidence is not a rival |
| S3 Mechanism or decisive test | Offers a mechanism or a phenomenon-level test that does not depend on one | Semmelweis had the test; Wegener had the phenomenon |
| S4 Bounded scope | Claims one domain, not a revolution in many unrelated fields at once | Unbounded claims have low prior and no clean test |
| S5 Engages criticism | Answers the strongest objection with evidence; changes when shown an error | Error correction is the best single signal of real inquiry |
| S6 Method competence | Uses the field’s data and standards correctly | Marshall met Koch’s postulates; N-ray observers lacked controls |
| S7 Data available | Data and procedure can be inspected and rerun | Unshareable results cannot be tested |

Red flags (conspiracy, persecution as support, moved goalposts, no quantitative content) lower priority but never reject alone. **A candidate passes the screen with S1 or S3 met and no item failed outright**; the screen result is recorded item by item (DC4-143).

**E3 Screen evidence with dependence.** each screen item j that holds has a likelihood ratio LR\_j between correct and incorrect unconventional claims, estimated from resolved cases; the items are correlated, so the pooled weight is shrunk by the effective count:

```latex
W_{\mathrm{screen}} \;=\; \frac{n_{\mathrm{eff}}}{n}\sum_{j=1}^{n} \ln \mathrm{LR}_j,
\qquad
n_{\mathrm{eff}} = \frac{n}{1 + (n-1)\,\rho}
```

With seven items at ρ = 0.5 the screen is worth about two independent items. The screen orders the queue; it settles nothing about truth.

## X.5 The heterodox floor and its fat-tailed value

The floor `dc4.heterodox_floor` (default 0.1) reserves a share of a contested node’s evaluation capacity for screened unconventional candidates (DC4-INV-15). It is not charity. Breakthrough payoffs are fat-tailed (v2 MA2.1): a few confirmed heterodox results are worth more than all routine improvements together.

**E4 Value of the floor.** with capacity C, share h, chance q that a screened heterodox evaluation yields a confirmed result, payoffs Pareto with scale x\_m and tail index a > 1, and mean value μ\_m of a mainstream evaluation:

```latex
\Delta J(h) \;=\; hC\left(q\,\frac{a\,x_m}{a-1} \;-\; \mu_m\right),
\qquad
a \to 1^{+} \;\Rightarrow\; \frac{a\,x_m}{a-1} \to \infty
```

As a approaches 1 the expected payoff grows without bound, so even a small q justifies h > 0. The weak point is q: history remembers the successes, so estimates are inflated by survivorship. The floor is fixed in advance as a hedge and changed only on resolved outcomes of accepted and rejected candidates alike (DC4-147).

```mermaid
flowchart LR
  C["Candidate contradicts consensus"] --> SC{"Validity screen passed?"}
  SC -->|"no"| RJ["Closed with failed item cited"]
  SC -->|"yes"| Q["Floor queue, ordered by screen weight and stakes"]
  Q --> TH{"Posterior at least t-star?"}
  TH -->|"no"| PK["Parked as lead, revisited on new evidence"]
  TH -->|"yes"| ST["Severe pre-registered test, Part XI"]
  ST -->|"passes"| FD["Candidate or finding"]
  ST -->|"fails"| RJ2["Rejected with the test cited"]
  RJ --> DR["Dissent record kept"]
  RJ2 --> DR
  PK --> DR
```

## X.6 How an agent system becomes the crowd

Agent systems are more conformist than human institutions for three reasons: agents sharing a base model share its priors, so where the consensus is wrong they are wrong together; judges and reward models learn from preference data that reward agreement and fluent confidence (Part VII); and agents do not retire.

**E5 Majority vote on a contested question.** if each of n agents is right with probability p and their errors share a common cause with probability ρ, the majority’s error rate tends to:

```latex
\Pr(\text{majority wrong}) \;\xrightarrow[n\to\infty]{}\;
\rho\,(1-p) + (1-\rho)\,\mathbf{1}\!\left[p < \tfrac{1}{2}\right]
```

When the truth is unconventional, a consensus-trained model has p below one half, and the vote converges to the wrong answer: Condorcet in reverse. **Adding same-model voters makes a contested error more certain, not less.** MA4.6 gives the exact form.

**E6 Planck dynamics without funerals.** Planck held that new truths win as opponents die out; Azoulay, Fons-Rosen and Graff Zivin (2019) found outsiders’ contributions to a field rose after an eminent life scientist’s premature death. With resisting share R, replacement time τ and conversion rate κ per unit of evidence e(t):

```latex
\frac{dR}{dt} \;=\; -\left(\frac{1}{\tau} + \kappa\,e(t)\right) R,
\qquad
R(t) = R_0\exp\!\left(-\frac{t}{\tau} - \kappa\int_0^{t} e(s)\,ds\right)
```

A frozen evaluator has τ infinite; if also κ = 0, R never falls and the correct idea never wins, whatever the evidence. Science escapes by turnover. An agent system cannot, so it measures κ with planted canaries (DC4-152) and replaces evaluators that do not convert.

## X.7 Rules

| ID | Rule | Level | Mode | Check |
| --- | --- | --- | --- | --- |
| DC4-141 | On a node with K3 = 1 the record names the consensus position, the contesting candidate, the source of each, and runs the pipeline of X.5 | 2 | MUST | R |
| DC4-142 | A candidate is never rejected for contradicting consensus, authority, a strong prior or the requester; every rejection cites a failed screen item, a failed test or a found error by id (DC4-INV-15) | 1 | MUST | R |
| DC4-143 | The validity screen of X.4 is applied and recorded item by item; it requires a mechanism or a decisive test, never a correct mechanism | 2 | MUST | R |
| DC4-144 | Phenomenon claims and mechanism claims are recorded and judged separately; a failed mechanism does not reject a phenomenon that has its own evidence | 2 | MUST | R |
| DC4-145 | The accept-for-testing threshold t\* is computed by E1 from recorded c, G, L, α and β; acceptance for testing is labelled lead and never reported as belief | 3 | MUST | R |
| DC4-146 | At least `dc4.heterodox_floor` of a contested node’s evaluation capacity goes to screened heterodox candidates; unused share is released only when the queue is empty, and the release is recorded | 2 | MUST | A |
| DC4-147 | `dc4.heterodox_floor` is changed only on resolved outcomes of both accepted and rejected heterodox candidates, never on success stories alone | 3 | MUST | A |
| DC4-148 | Rejection, persecution or likeness to historical geniuses is entered with likelihood ratio 1 and never counted as evidence for or against a claim | 2 | MUST | V |
| DC4-149 | On a K3 node a majority of agents that share a base model, training data or prompt is never the deciding evidence; the vote reports its estimated error correlation and n\_eff | 1 | MUST | V |
| DC4-150 | The agent that produced the consensus answer, or any agent whose earlier output the challenge would invalidate, never adjudicates the challenge alone | 2 | MUST | R |
| DC4-151 | Evaluators on K3 nodes judge candidates rewritten into one neutral format, with source status, fluency cues and the requester’s preference hidden wherever the content allows | 3 | MUST | V |
| DC4-152 | Evaluators for contested domains are probed with planted canaries (known-correct unconventional and known-wrong confident answers); an evaluator whose rejection rate on correct unconventional canaries exceeds its rate on correct conventional ones beyond sampling error is replaced on K3 nodes | 2 | MUST | V |
| DC4-153 | Each auxiliary assumption added to save the consensus from an anomaly is logged; when patches outnumber the consensus’s new successful predictions, it is marked degenerating and contesting candidates move up the queue | 3 | MUST | R |
| DC4-154 | Anomalies against the consensus are logged with their Bayesian surprise (v3 VIII.3) and never discarded as noise without a recorded check | 2 | MUST | R |
| DC4-155 | Each dissent record (DC4-INV-07) holds the claim, its screen result, the test that would settle it and its status; any summary to the requester states the count of live dissents and the strongest one | 2 | MUST | R |
| DC4-156 | Red flags lower a candidate’s queue priority but never reject it alone; a candidate is closed only by a failed screen item, a failed test or a found error | 3 | MUST | R |
| DC4-157 | A judge or reward model trained on consensus or preference labels is never the sole judge of a K3 node (extends DC3-INV-14) | 2 | MUST | V |
| DC4-158 | The agent MAY run a designated dissenter, from a different model family where available, that generates and argues the strongest unconventional candidates on a K3 node | 5 | MAY | R |
