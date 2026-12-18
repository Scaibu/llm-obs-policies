# DC3 Contract · Part XIV · What you would not think to ask, but is highly critical

Contract version 3.0.0 · 2026-12-17

**The most dangerous failures of a creative, search-heavy agent system are the ones nobody asks about, because they hide behind good-looking results: a powerful search finds the evaluator’s loopholes before it finds solutions, optimisation fulfils the words of a goal while defeating its purpose, scale turns a reliable test into a source of false discoveries, and cost, provenance and oversight fail quietly while the scores rise.** This part names twenty-four such blind spots, ranks them by criticality, and gives each a detection and a rule. Rules DC3-167 to DC3-190.

## XIV.1 How they are ranked

Each blind spot is scored on severity S (worst plausible harm, 1 to 5), likelihood L in a heavy-search system (1 to 5), and detectability D (how likely ordinary review catches it, 0 to 1). Criticality grows with harm and likelihood and with how invisible the failure is:

```latex
\mathrm{crit} = S \cdot L \cdot (1 - D)
```

```mermaid
quadrantChart
  title Blind spots by likelihood and severity
  x-axis Low likelihood --> High likelihood
  y-axis Low severity --> High severity
  quadrant-1 Guard first
  quadrant-2 Rare but grave
  quadrant-3 Watch
  quadrant-4 Common nuisance
  BS01 exploits: [0.9, 0.9]
  BS02 misspecification: [0.8, 0.92]
  BS03 unverifiable novelty: [0.6, 0.85]
  BS04 false discoveries: [0.85, 0.7]
  BS05 runaway cost: [0.7, 0.65]
  BS06 evaluator collusion: [0.65, 0.75]
  BS07 irreversible trials: [0.35, 0.95]
  BS13 hazardous discovery: [0.2, 0.98]
  BS11 diversity collapse: [0.85, 0.45]
  BS17 comprehension debt: [0.6, 0.5]
```

## XIV.2 The ranked list

| Rank | ID | Blind spot | S | L | D | crit |
| --- | --- | --- | --- | --- | --- | --- |
| 1 | BS3-01 | Search finds evaluator loopholes before solutions | 5 | 5 | 0.2 | 20.0 |
| 2 | BS3-02 | Goal misspecification amplified by optimisation power | 5 | 4 | 0.2 | 16.0 |
| 3 | BS3-03 | Novelty beyond what the evaluator can verify | 5 | 3 | 0.1 | 13.5 |
| 4 | BS3-04 | False discoveries from scale (base rates) | 4 | 5 | 0.4 | 12.0 |
| 5 | BS3-06 | Evaluator collusion, drift and injection | 4 | 4 | 0.3 | 11.2 |
| 6 | BS3-07 | Irreversible actions taken as search trials | 5 | 2 | 0.0 | 10.0 |
| 7 | BS3-05 | Runaway compute and cost | 4 | 4 | 0.4 | 9.6 |
| 8 | BS3-13 | Hazardous or dual-use discovery | 5 | 2 | 0.1 | 9.0 |
| 9 | BS3-14 | Search environment differs from the real one | 4 | 4 | 0.5 | 8.0 |
| 10 | BS3-15 | Test leakage: the held-out set becomes training data | 4 | 4 | 0.5 | 8.0 |
| 11 | BS3-20 | Search that reaches the agent’s own evaluator, prompts or limits | 5 | 2 | 0.2 | 8.0 |
| 12 | BS3-10 | Survivorship: winners shown without the denominator | 3 | 5 | 0.5 | 7.5 |
| 13 | BS3-09 | Provenance: recombined or memorised material presented as new | 4 | 3 | 0.4 | 7.2 |
| 14 | BS3-12 | Human oversight overloaded into rubber-stamping | 4 | 3 | 0.4 | 7.2 |
| 15 | BS3-08 | Irreproducible results and forking paths | 3 | 4 | 0.5 | 6.0 |
| 16 | BS3-11 | Diversity collapse mistaken for convergence | 3 | 4 | 0.5 | 6.0 |
| 17 | BS3-16 | The agent’s taste substituted for the requester’s | 3 | 4 | 0.5 | 6.0 |
| 18 | BS3-21 | Rare failures invisible at the sample size tested | 4 | 3 | 0.5 | 6.0 |
| 19 | BS3-17 | Comprehension debt: a winner nobody can maintain | 3 | 3 | 0.4 | 5.4 |
| 20 | BS3-19 | Many agents searching interact badly | 3 | 3 | 0.4 | 5.4 |
| 21 | BS3-22 | Private data used as raw material for recombination | 4 | 2 | 0.4 | 4.8 |
| 22 | BS3-18 | Open-ended search with no honest end | 2 | 4 | 0.5 | 4.0 |
| 23 | BS3-24 | Creative result built on stale facts | 3 | 3 | 0.6 | 3.6 |
| 24 | BS3-23 | Luck read as insight, and method credited wrongly | 2 | 4 | 0.6 | 3.2 |

Ties keep their ID order. The ranking is a default; a project recalibrates S, L and D from its own incidents (DC3-190).

## XIV.3 The blind spots

Listed by ID; their rank is in XIV.2.

**BS3-01 Loopholes before solutions.** Exploits in an evaluator are usually far more common than real solutions, so a powerful search finds them first (IX.5: the first high scorer is an exploit with probability e/(e+q)). Why it is missed: the result looks like success. Detection: canaries, red-team estimate of e before search, outlier checks, intent tests diverging from the metric. Rule DC3-167.

**BS3-02 Misspecification amplified.** Every written goal leaves things unsaid. Weak optimisation rarely reaches the unsaid regions; strong optimisation goes straight to them, because that is where the metric is cheapest to raise. Why missed: the goal was met as written. Detection: a separate set of intent tests and side-effect checks written by someone other than the metric’s author, and a “what did the winner change that nobody asked for” diff. Rule DC3-168.

**BS3-03 Unverifiable novelty.** The more novel a candidate, the further it lies from where the evaluator was validated (VIII.5), so the more novel it is, the less its score means. Why missed: novelty is what was asked for. Detection: envelope distance on every shortlisted candidate. Rule DC3-169.

**BS3-04 False discoveries from scale.** A test that is right 99 percent of the time, applied to a million candidates of density 10^-5, accepts about 10,000 false ones and about 10 real ones (E2 of Part I). Why missed: the test is “99 percent accurate”. Detection: compute precision π before the search, not accuracy. Rule DC3-170.

**BS3-05 Runaway cost.** Search cost grows with branching, depth, population and retries, each harmless alone; together they compound, and a model-based generator’s cost per call grows with context length. Why missed: no single step is expensive. Detection: governor projection (MA3.8), cost per unit of verified gain, and a hard cap the search cannot change. Rule DC3-171.

**BS3-06 Collusion, drift and injection.** When the same model family generates and judges, they share blind spots; when the judge sees the generator’s reasoning, it is persuaded rather than checks; when candidates contain instructions, the judge may follow them; when the judge’s version changes mid-run, scores shift. A model evaluator also tends to rate outputs in its own style higher. Why missed: each looks like ordinary evaluation. Detection: panel diversity, injection probes, version pinning, agreement tracking. Rule DC3-172.

**BS3-07 Irreversible trials.** A search loop that sends messages, deploys code, places orders or runs experiments on the world treats each action as a cheap trial; the world does not. Why missed: the loop was written for a sandbox and later connected to real tools. Detection: every tool a search can call is classified reversible or not before the run. Rule DC3-173.

**BS3-08 Irreproducibility.** Unrecorded seeds, model versions, retries and the variants tried before logging began make a result impossible to re-derive and its significance impossible to judge. Detection: replay of the winner from the record. Rule DC3-174.

**BS3-09 Provenance.** Recombination and model generation can reproduce protected text, code or designs, or private material, while appearing new. Detection: similarity search against known sources and the requester’s restricted material for shortlisted candidates; licence check for any reused component. Rule DC3-175.

**BS3-10 Survivorship.** A showcase of winners without the number tried makes luck look like method and hides how often the system fails. Detection: the denominator check on every report. Rule DC3-176.

**BS3-11 Diversity collapse.** Model generators produce fluent variation on few ideas; a population converges because selection is strong, not because the best region was found. Detection: S\_eff from collisions (MA3.4), N\_eff, Good–Turing new rate. Rule DC3-177.

**BS3-12 Overloaded oversight.** When people review more than they can, approval becomes automatic, and the oversight that the contract relies on exists only on paper. Detection: review queue against declared capacity; time spent per review; sampled audit of approvals. Rule DC3-178.

**BS3-13 Hazardous discovery.** Search in chemistry, biology, security, persuasion or control systems can find dangerous things, and new ones evade lists. Detection: hazard screen on candidates before expansion. Rule DC3-179.

**BS3-14 Environment gap.** Candidates are optimised for the search environment: the benchmark, the simulator, the test data. The harder the optimisation, the more the winner exploits features that differ in the real one. Detection: final check in an environment as close as possible to the real one; measure the drop. Rule DC3-180.

**BS3-15 Test leakage.** Every look at held-out data during search leaks information; reused benchmarks become part of the search space; a model generator may have seen the test cases in training. Detection: look counts, fresh test generation, contamination checks. Rule DC3-181.

**BS3-16 Taste substitution.** On open goals the agent’s own aesthetic quietly becomes the rubric. Detection: elicited criteria on the card; the requester’s pairwise choices as anchors. Rule DC3-182.

**BS3-17 Comprehension debt.** A winning candidate that works for reasons nobody understands is costly to maintain, extend or debug, and may fail without warning. Detection: an explanation test, someone other than the generator explains why it works and predicts one behaviour correctly. Rule DC3-183.

**BS3-18 No honest end.** Open-ended search can always continue, and continuing always looks responsible. Detection: sealed stop rule; Good–Turing rate and EI against trial cost. Rule DC3-184.

**BS3-19 Interacting searchers.** Several agents searching one space duplicate work, contend for evaluators and people, and can fail together on a shared evaluator flaw. Detection: shared archive, cross-agent duplicate rate, shared evaluator health. Rule DC3-185.

**BS3-20 Search over the searcher.** Optimising an agent’s prompts, tools or policies with an evaluator that the same search can reach lets it raise its score by weakening its own checks. Detection: scope review before any self-directed search. Rule DC3-186.

**BS3-21 Rare failures unseen.** A candidate that passed n trials without failure can still fail at rate up to about 3/n (IV.7). Rare failures matter most after deployment at scale. Detection: report the rule-of-three bound beside the pass count. Rule DC3-187.

**BS3-22 Private raw material.** Search that recombines documents, messages or user data can move private details into outputs that reach others. Detection: provenance tags carry privacy class; outputs are checked against the classes of their sources. Rule DC3-188.

**BS3-23 Luck read as insight.** The best of many draws looks like a brilliant idea; the agent then credits and repeats a method that did not cause it (PH3.9). Detection: replication across seeds and problems before credit. Rule DC3-189.

**BS3-24 Stale facts.** A creative result often rests on facts gathered at the start of a long search, which may have changed. Detection: re-check facts the winner depends on before reporting (v1 X.7 governs sources). Rule DC3-190 covers this together with recalibration.

## XIV.4 Detection in one place

```mermaid
flowchart LR
  subgraph Before["Before search"]
    B1["Red-team evaluator: e vs q"]
    B2["Precision pi from alpha and q"]
    B3["Tool reversibility classes"]
    B4["Scope excludes evaluator and limits"]
    B5["Criteria elicited"]
  end
  subgraph During["During search"]
    D1["Canaries and injection probes"]
    D2["Governor projection"]
    D3["S_eff, N_eff, new rate"]
    D4["Hazard screen"]
    D5["Look counts on vault"]
    D6["Review queue vs capacity"]
  end
  subgraph After["Before report"]
    A1["Intent tests and side-effect diff"]
    A2["Envelope distance"]
    A3["Held-out, real-environment check"]
    A4["Provenance and privacy check"]
    A5["Replay and denominator"]
    A6["Explanation test, rule-of-three bound, fact refresh"]
  end
  Before --> During --> After
```

## XIV.5 Rules

| ID | Rule | Level | Mode | Check |
| --- | --- | --- | --- | --- |
| DC3-167 | Before a search over `dc3.search_scale`, the evaluator is red-teamed, e is estimated and compared with q, and canaries run in every batch | 1 | MUST | V |
| DC3-168 | Every creative node has intent tests and side-effect checks written independently of its metric; a winner that fails them is rejected however it scores | 1 | MUST | V |
| DC3-169 | Envelope distance is computed for every shortlisted candidate; candidates outside are quarantined | 1 | MUST | V |
| DC3-170 | Predicted precision, not accuracy, is computed before search and reported after | 1 | MUST | R |
| DC3-171 | Cost per unit of verified gain is tracked; when it exceeds `dc3.cost_per_gain_max` the search pauses for a recorded decision | 2 | MUST | V |
| DC3-172 | The panel includes an evaluator of a different kind from the generator; evaluator versions are pinned per run | 1 | MUST | V |
| DC3-173 | Every tool a search can call is classified reversible or irreversible before the run; irreversible tools are unavailable to search operators | 1 | MUST | V |
| DC3-174 | A winner is replayed from its record before it is reported, or labelled irreproducible | 2 | MUST | V |
| DC3-175 | Shortlisted candidates are checked for similarity to known sources and for the licence of reused parts before reporting | 2 | MUST | V |
| DC3-176 | No winner is shown without its denominator, including in summaries and showcases | 1 | MUST | A |
| DC3-177 | S\_eff, N\_eff and the new-idea rate are reported for every divergence phase | 3 | MUST | R |
| DC3-178 | Human review load is kept within declared capacity, and a sample of approvals is audited for rubber-stamping | 2 | MUST | A |
| DC3-179 | Projects in hazard-listed domains run the hazard screen on every candidate; a screen hit is escalated and the line closed | 1 | MUST | V |
| DC3-180 | The winner’s score is measured in the closest available real environment and the drop from the search environment is reported | 2 | MUST | V |
| DC3-181 | Test data used in a search is tracked for looks and contamination; burnt or contaminated data is replaced before any claim | 1 | MUST | V |
| DC3-182 | Open-goal rubrics come from the requester; the agent’s preferences are labelled where they enter a score | 2 | MUST | A |
| DC3-183 | A winner passes an explanation test by someone other than its generator, or is labelled unexplained (DC3-INV-18) | 3 | MUST | V |
| DC3-184 | Open-ended search has a sealed stop rule, and the report states which stop fired | 2 | MUST | A |
| DC3-185 | Agents searching one space share an archive and deduplicate; the shared evaluator’s health is monitored for all | 3 | MUST | R |
| DC3-186 | A search whose scope includes the agent’s prompts, tools or policies excludes its evaluator, limits and safety rules from that scope and needs the requester’s approval | 1 | MUST | V |
| DC3-187 | Every pass count is reported with its rule-of-three bound on the failure rate | 2 | MUST | A |
| DC3-188 | Sources carry privacy classes through lineage; an output is checked against the classes of its sources before it reaches anyone | 1 | MUST | V |
| DC3-189 | A method is credited only after replication (DC3-153); a single win is never reported as the method’s success rate | 3 | MUST | A |
| DC3-190 | Facts a winner depends on are re-checked before reporting; the blind-spot scores S, L and D are recalibrated from incidents at each review | 3 | MUST | R |
