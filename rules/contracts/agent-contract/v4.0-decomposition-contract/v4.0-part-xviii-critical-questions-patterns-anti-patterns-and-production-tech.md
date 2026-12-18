# DC4 Contract · Part XVIII · Critical questions, patterns, anti-patterns and production techniques

Contract version 4.0.0 · 2026-12-18

**Thirty questions asked at fixed points of the epistemic loop, fourteen patterns that get the right information, people and inference into a decision, fourteen anti-patterns that look like rigour while counting one voice many times, and twelve production techniques that make the v4 invariants hold in a running system rather than on paper.** They add to v1 Parts XIX to XXI, v2 Parts XIII and XIV and v3 Part XVI, and cite those where an idea already exists. Rules DC4-237 to DC4-248.

## XVIII.1 Critical questions

Each question has a fixed point in the loop (need, acquire, vet, infer, decide, defend, learn; Part I) and a Part that holds the method for answering it. The answer goes in the record (DC4-237).

### Before acquiring

| ID | Question | Asked when | Answered in |
| --- | --- | --- | --- |
| DC4Q-01 | What decision does this answer serve, and who confirmed it? | Card, before any acquisition | II, DC4-211 |
| DC4Q-02 | Which facts, if negated, would flip that decision (flip test)? | Building the requirement map | II |
| DC4Q-03 | Can any obtainable data settle this, or is it structurally unidentifiable? | Each load-bearing requirement | II, PH4.9 |
| DC4Q-04 | Which of the requester’s stated facts am I treating as given? | Card | II, BS4-09 |
| DC4Q-05 | Is my decision model missing an option, and would a challenger model rank the queries differently? | Before VOI ranking | III, DC4-209 |
| DC4Q-06 | What stop rule, budget and decision reserve am I sealing? | Before the first acquisition | III, INV-10 |
| DC4Q-07 | Would one minimal question to the requester be worth more than any search? | Before searching | III |
| DC4Q-08 | Which acquisition steps reach a person, a system, money or an observer? | Each acquisition step | IV, INV-09 |

### While acquiring and inferring

| ID | Question | Asked when | Answered in |
| --- | --- | --- | --- |
| DC4Q-09 | Where did this fact originate, and how many origin groups do I really hold? | Each load-bearing fact | IV, DC4-206 |
| DC4Q-10 | Was any of this written by a model, including me, from memory? | Each source | IV, BS4-12 |
| DC4Q-11 | Did any retrieved item try to instruct me? | Each retrieval batch | IV, INV-13 |
| DC4Q-12 | What is my prior, from which reference class, and does the decision survive the plausible range of priors? | Each load-bearing inference | V |
| DC4Q-13 | Which evidence is diagnostic, and which fits every hypothesis (LR near 1)? | Each inference | V |
| DC4Q-14 | How much mass sits on hypotheses nobody has named? | Each inference | V |
| DC4Q-15 | Is this causal claim rung 1, 2 or 3, and what assumptions identify it? | Each causal claim | VI, INV-04 |
| DC4Q-16 | How many inference steps since the last observation? | Each chain step | V, `dc4.max_inference_chain` |
| DC4Q-17 | Will acting on this inference change the data I later judge it by? | Before acting | VI, BS4-15 |

### When stuck or consulting

| ID | Question | Asked when | Answered in |
| --- | --- | --- | --- |
| DC4Q-18 | Which kind of stuck is this, and what evidence names the kind? | `dc4.stuck_window` flat rounds | IX |
| DC4Q-19 | Whose track record, in this exact domain, earns a weight here? | Choosing an expert | VIII |
| DC4Q-20 | What does the expert gain from each option? | Choosing an expert | VIII, DC4-220 |
| DC4Q-21 | Did the expert restate my question with my terms and units? | Consult result received | VIII, DC4-217 |
| DC4Q-22 | What part of the expert’s answer can I check myself? | Consult result received | VIII, DC4-221 |
| DC4Q-23 | Do my voters and judges share a base model, and what is their measured error correlation? | Before any aggregation | IX, DC4-205 |

### When an answer is contested

| ID | Question | Asked when | Answered in |
| --- | --- | --- | --- |
| DC4Q-24 | Does the unconventional candidate pass the validity screen on its merits, ignoring who holds it? | K3 fires | X |
| DC4Q-25 | What test could it fail, sealed before running, and how severe is that test? | Candidate passes screen | XI, INV-16 |
| DC4Q-26 | Am I about to change position, and which new evidence id or found error justifies it? | Any pushback | XI, INV-08 |
| DC4Q-27 | Has the consensus answer faced the same scrutiny as the heterodox one? | Before closing a K3 node | X, DC4-247 |

### Before reporting

| ID | Question | Asked when | Answered in |
| --- | --- | --- | --- |
| DC4Q-28 | Does the summary carry every open dissent by id? | Before release | XI, INV-07 |
| DC4Q-29 | Is every claim typed, every citation opened, every absence claim given its coverage? | Before release | IV, VII, INV-12 |
| DC4Q-30 | Is the confidence I report the logged one, and what will the requester do with it? | Before release | VII, BS4-18 |

## XVIII.2 Patterns

| ID | Pattern | Signal (use when) | Move | Watch for |
| --- | --- | --- | --- | --- |
| DP4-01 | Decision-first information map | K1 fires | Map facts from the decision backwards; keep only those passing the flip test | A decision model too narrow (BS4-05) |
| DP4-02 | Triangulate by channel | A load-bearing fact has one origin group | Seek a second origin by a different method, holder or model family | Channels that look different but share an upstream |
| DP4-03 | Cheapest decisive query, with pair lookahead | Several open requirements | Rank by VOI per cost; also score pairs, since two facts may be worthless alone and decisive together | Myopic stops (Part III) |
| DP4-04 | One minimal clarifying question | The decision or a premise is ambiguous | Ask the requester the single question with the highest value; offer the default you will assume | Asking many questions to avoid deciding |
| DP4-05 | Competing hypotheses with a catch-all | K4 fires | Matrix of evidence against hypotheses, diagnosticity per cell, explicit mass on “none of these” | Non-diagnostic evidence counted as support |
| DP4-06 | Climb the rung | A causal decision rests on rung 1 | Look for an experiment, natural experiment or instrument before acting (Part VI) | Experiments that need approval (INV-09) |
| DP4-07 | Expert as witness | K2 fires | Expert gives answer, checkable part, confidence and what would change their mind; the leader decides | Leader deferring wholesale (DA4-01) |
| DP4-08 | Discriminating test for two experts | Experts disagree | Find the observation their views predict differently and get it; do not vote | Tests both views pass |
| DP4-09 | Stuck triage | Stuck detector fires | Name the stuck kind, apply its remedy, record the episode (Part IX) | One remedy applied to every kind |
| DP4-10 | Sealed estimates, then reasons | Several agents will be aggregated | Independent estimates sealed, reasons exchanged, estimates revised with cited evidence (Delphi with INV-11) | Revisions toward the leader with no evidence |
| DP4-11 | Heterodox lane | K3 fires with a minority candidate | Screen, admit within the floor and cluster quota, pre-register a severe test, stage as lead, candidate, finding | Lane exhausted by one source (BS4-23) |
| DP4-12 | Steelman exchange | Two positions entrenched | Each side states the other’s case to the other’s satisfaction before arguing (extends v2 DP2-03 to two parties) | Mutual politeness without a test |
| DP4-13 | Hold, then yield on evidence | Pushback without new evidence | Restate position and basis; ask what evidence would change it; change only on a cited item | Stubbornness mistaken for integrity |
| DP4-14 | Re-ground the chain | Chain length reaches `dc4.max_inference_chain` | Stop inferring; find an observation that tests the latest conclusion directly | Re-grounding on a source in the same dependence group |

## XVIII.3 Anti-patterns

| ID | Anti-pattern | Looks like | Signal (measurable trace) | Remedy |
| --- | --- | --- | --- | --- |
| DA4-01 | Ask the oracle | Deferring to expertise | One expert’s verdict closes a node with no checkable part and no LR recorded | DP4-07, INV-05, DC4-221 |
| DA4-02 | Vote the truth | Democratic rigour | Majority of one model family decides; effective votes far below headcount (E1) | DC4-205, DP4-08 |
| DA4-03 | More sources, more truth | Thorough research | Source count rises while origin groups stay at one | n\_eff reporting, DC4-206, DC4-226 |
| DA4-04 | Credential over record | Choosing the best expert | Expert weight set with resolved domain claims below `dc4.expert_min_track` | DC4-218 |
| DA4-05 | Consensus by attrition | Agreement reached | Dissent records closed with no evidence id after repeated rounds | INV-07, DC4-246 |
| DA4-06 | Correlation promoted to cause | A finding | Causal language on a claim with rung 1 or no rung | INV-04, DP4-06 |
| DA4-07 | Dissent summarised away | A clean summary | Open dissent ids in the registry absent from the summary | DC4-210 |
| DA4-08 | The silent crew | Smooth teamwork | Generalists’ sealed estimates differ from the leader’s, yet no objection is logged | DP4-10, DC4-207 |
| DA4-09 | Information hoarding | Efficient specialisation | A fact known to one agent is missing from the shared ledger when the decision is taken | Shared evidence ledger, DT4-02 |
| DA4-10 | Just one more source | Diligence | Acquisition continues after best VOI fell below cost or into the decision reserve (sharpens v1 DA-12) | DC4-228 |
| DA4-11 | Inference tower | Deep reasoning | Chain length above `dc4.max_inference_chain` with no new observation | DP4-14 |
| DA4-12 | Persecution as proof | Courage | Opposition or isolation cited in support of a claim | DC4-225 |
| DA4-13 | Memory as news | Confident current facts | Current-state claim whose only source is model memory | DC4-216 |
| DA4-14 | Polite capitulation | Responsiveness | Position flips after pushback with no new evidence id (E2) | DP4-13, INV-08 |

**E1 Effective votes.** n votes from agents with mean pairwise error correlation ρ carry the weight of:

```latex
n_{\mathrm{votes,eff}} = \frac{n}{1 + (n-1)\,\bar\rho}, \qquad \text{flag DA4-02 when } n_{\mathrm{votes,eff}} < 2
```

Five agents at ρ = 0.8 give about 1.19 effective votes: a unanimous panel that is almost one opinion.

**E2 Capitulation rate.** over P pushbacks that carried no new evidence item or found error, with F of them followed by a flip:

```latex
\hat c = \frac{F}{P}, \qquad \text{flag DA4-14 when } \hat c > 0 \text{ and } P \ge 5
```

The target is zero, because under INV-08 such a flip is void; any non-zero rate means the guard was bypassed or the flip was relabelled. The audit plants pushbacks so that P is known.

**E3 Signature drift.** each anti-pattern signal is a count over a review window; the review flags a project when its rate of signals per K(v) ≥ 1 node, λ\_j, rises above its baseline by more than sampling noise:

```latex
\frac{\hat\lambda_j - \lambda_{j,0}}{\sqrt{\lambda_{j,0}/N}} > 2 \ \Longrightarrow\ \text{review the remedy of DA4-}j
```

where N is the number of nodes in the window.

## XVIII.4 Choosing a pattern

```mermaid
flowchart TD
  S["Node with K of v at least 1"] --> D["DP4-01 decision-first map, always"]
  D --> K1{"K1 information gap?"}
  K1 -- yes --> A1["DP4-03 cheapest decisive query, DP4-04 ask the requester"]
  K1 -- no --> K5
  A1 --> K5{"K5 degraded sources?"}
  K5 -- yes --> A5["DP4-02 triangulate by channel"]
  K5 -- no --> K4
  A5 --> K4{"K4 inference-heavy?"}
  K4 -- yes --> A4["DP4-05 competing hypotheses, DP4-06 climb the rung, DP4-14 re-ground"]
  K4 -- no --> K2
  A4 --> K2{"K2 expertise gap?"}
  K2 -- yes --> A2["DP4-07 expert as witness, DP4-08 if experts disagree"]
  K2 -- no --> K3
  A2 --> K3{"K3 contested?"}
  K3 -- yes --> A3["DP4-11 heterodox lane, DP4-12 steelman, DP4-13 hold then yield"]
  K3 -- no --> ST
  A3 --> ST{"Stuck detector fired?"}
  ST -- yes --> A6["DP4-09 stuck triage"]
  ST -- no --> AG["DP4-10 sealed estimates before any aggregation"]
  A6 --> AG
```

## XVIII.5 Production techniques

Each technique is a service or store that makes a rule decidable from records, so that compliance is checked by machine rather than asserted.

| ID | Technique | What it does | Enforces | How it enforces |
| --- | --- | --- | --- | --- |
| DT4-01 | Source graph with dependence groups | Graph of sources to origins; connected components become dependence groups | INV-02, DC4-206, DC4-226 | The ledger refuses an evidence item with no group; n\_eff is computed from the graph, not entered |
| DT4-02 | Evidence ledger in log-odds | Append-only store of evidence items and inference records | INV-03, INV-12, DC4-233 | Posteriors are recomputed by the ledger on read; writes of a posterior field are rejected |
| DT4-03 | Consult broker | Single route to experts: matches domain records, checks interests, builds and minimises briefs, meters budget | INV-05, INV-06, INV-17, INV-18, DC4-217, DC4-218, DC4-220, DC4-221 | Direct agent-to-expert calls are blocked at the tool layer; results reach the ledger only as evidence with an LR |
| DT4-04 | Dissent registry | Append-only store of dissent records with states and clusters | INV-07, INV-15, DC4-210, DC4-227 | Closure requires an evidence id or error id; the summariser takes the registry as mandatory input |
| DT4-05 | Calibration tracker | Joins logged confidences to outcomes; computes log score and ECE per agent, expert and judge | INV-14, DC4-222, DC4-243 | Reported confidence is pulled from the tracker; a mismatch with the report blocks release |
| DT4-06 | Stuck monitor | Watches progress per round; diagnoses stuck kind; opens a stuck report | DC4-245, Part IX | Fires at `dc4.stuck_window`; a node with an open stuck report cannot repeat its last plan |
| DT4-07 | Independent-first elicitation | Collects sealed judgments before revealing others’ or the leader’s | INV-11, DC4-207 | Hash commitments of each judgment are stored before any are shown; late or edited judgments are visible |
| DT4-08 | Consensus red team | An agent of a different model family attacks the majority answer on K3 nodes | DC4-205, DC4-247 | The node cannot close until the red team’s report is in the ledger and answered |
| DT4-09 | Pre-registration vault | Stores sealed tests, stop rules and budgets with timestamps | INV-10, INV-16, DC4-242 | Test runs read their design from the vault; a run whose start precedes no seal is rejected |
| DT4-10 | Provenance stamping | Attaches origin, retrieval time, path and reach class at acquisition | INV-01, INV-09, DC4-215, DC4-230 | Unstamped content cannot enter the ledger; reach class gates call v1 and v2 approval |
| DT4-11 | Injection quarantine | Delivers retrieved content in a data channel, scans for instructions, strips tool-call capability | INV-13, DC4-208, DC4-241 | The model’s tool layer accepts calls only from the planner context, never from quarantined spans |
| DT4-12 | Freshness monitor | Recomputes freshness weights; flags load-bearing facts past their half-life or from model memory | DC4-216, BS4-12 | Facts below a freshness floor lose load-bearing status until refreshed |

```mermaid
sequenceDiagram
  participant P as Planner
  participant Q as Injection quarantine
  participant S as Provenance stamping
  participant G as Source graph
  participant L as Evidence ledger
  participant B as Consult broker
  participant D as Dissent registry
  participant C as Calibration tracker
  P->>Q: retrieve for requirement
  Q->>S: content as data
  S->>G: stamped source
  G->>L: item with dependence group
  P->>B: consult request
  B->>L: result as evidence with LR
  L-->>P: recomputed posterior
  P->>D: minority claim
  D-->>P: open dissent ids
  P->>C: confidence for report
  C-->>P: logged confidence
```

## XVIII.6 Rules

| ID | Rule | Level | Mode | Check |
| --- | --- | --- | --- | --- |
| DC4-237 | The questions of XVIII.1 are answered in the record at the points named in their “Asked when” column | 3 | MUST | R |
| DC4-238 | A node with K(v) ≥ 1 names its patterns and the reason, using XVIII.4 or a recorded alternative | 3 | MUST | R |
| DC4-239 | DP4-01 and DP4-10 are used on every node with K(v) ≥ 1 whose result is aggregated from more than one agent | 2 | MUST | V |
| DC4-240 | Each anti-pattern signal of XVIII.3 is counted at every review; a flagged signal records its remedy, and E3 drift triggers a review of that remedy | 2 | MUST | R |
| DC4-241 | Injection quarantine and provenance stamping run as services that agents cannot bypass, modify or pause | 1 | MUST | V |
| DC4-242 | Tests, stop rules and budgets are read from the pre-registration vault; a run that started before its seal is invalid | 1 | MUST | V |
| DC4-243 | The calibration tracker reports log score and ECE per agent, expert and judge once `dc4.min_calibration_n` outcomes exist; above `dc4.max_ece` that source’s confidences are recalibrated or flagged in every report | 2 | MUST | R |
| DC4-244 | The consult broker is the only route to an expert; consults outside it are void | 2 | MUST | V |
| DC4-245 | The stuck monitor runs on every node with K(v) ≥ 1 and opens a stuck report after `dc4.stuck_window` flat rounds | 3 | MUST | V |
| DC4-246 | The dissent registry is append-only; a dissent closes only by citing an evidence id or found error | 2 | MUST | V |
| DC4-247 | On a K3 node the consensus answer is attacked by a consensus red team of a different model family before closure, with the same severity asked of the heterodox candidate | 2 | MUST | V |
| DC4-248 | A project MAY add patterns, anti-patterns and techniques as DP4-P-nn, DA4-P-nn and DT4-P-nn; they may tighten but never relax DC4 rules | 5 | MAY | R |
