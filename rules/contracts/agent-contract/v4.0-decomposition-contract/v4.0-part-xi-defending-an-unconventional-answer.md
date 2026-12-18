# DC4 Contract · Part XI · Defending an unconventional answer

Contract version 4.0.0 · 2026-12-18

**An agent that holds a correct but unconventional answer owes two duties at once: to defend it with evidence against pressure that carries none, and to drop it the moment a test it could have failed does fail.** This part makes both duties operational: the evidence bundle, severe and pre-registered tests, the Bayes factor a claim needs to overturn a consensus, staged credibility, burden of proof set by stakes, a formal anti-sycophancy rule, and an honest report of dissent to the requester. Rules DC4-159 to DC4-172.

## XI.1 The defender’s position

Part X keeps a correct heterodox answer alive long enough to be tested. This part governs what happens after: the defender faces sceptics who are usually right about claims of this kind (X.1), and the defender is the party most exposed to self-confirmation (v2 IV, DC2-039). So the defence is built from things the defender cannot bend: tests fixed before data, likelihood ratios graded blind to direction, and kill criteria written in advance. Marshall and Warren are the model: they did not argue from persecution, they met the field’s own standards (Koch’s postulates, then eradication trials).

## XI.2 The evidence bundle

| Field | Content | Rule |
| --- | --- | --- |
| Claim | The proposition, its scope, phenomenon and mechanism parts separated (DC4-144) | DC4-159 |
| Differential prediction | What the claim predicts that the consensus does not, stated before observation | DC4-161 |
| Crucial test | Design, pass criterion, analysis, sealed with a hash before data | DC4-160 |
| Results | Every test run, passed and failed, with likelihood ratios and dependence groups (DC4-INV-02) | DC4-166 |
| Alternatives ruled out | Each rival explanation and the evidence item that excludes it | DC4-159 |
| Steelman of the consensus | The consensus as its proponents would state it, and its best evidence | DC4-165 |
| Concessions | Each weak point of the claim, stated plainly | DC4-165 |
| Kill criteria | Outcomes that would make the defender drop the claim | DC4-170 |
| Status | Lead, candidate or finding (XI.5), with Bayes factor achieved and needed | DC4-163 |

A bundle with any empty field cannot carry the claim beyond lead.

## XI.3 Severity: a test the claim could have failed

Agreement between data and a claim is cheap: a vague claim agrees with everything. Mayo’s severity requirement asks instead whether the test would probably have produced worse agreement if the claim were false.

**E1 Severity.** data x0 pass claim H severely with test T when x0 accords with H and, were H false, T would with high probability have produced a result according less well with H, measured by a distance d:

```latex
\mathrm{SEV}(H;\,T,\,x_0) \;=\; \Pr\big(d(X) \le d(x_0)\;;\; H \text{ false}\big)
```

**E2 Severity in the normal case.** for the claim μ > μ1 tested by a sample mean with standard error σ/√n:

```latex
\mathrm{SEV}(\mu > \mu_1) \;=\; \Phi\!\left(\frac{\bar x - \mu_1}{\sigma/\sqrt{n}}\right),
\qquad
\bar x = 0.4,\ \tfrac{\sigma}{\sqrt n} = 0.2:\quad
\mathrm{SEV}(\mu>0) = 0.977,\ \ \mathrm{SEV}(\mu>0.2) = 0.841
```

The same data warrant "μ > 0" severely but not "μ > 0.2". Severity is claim-specific: it forbids inflating a modest result into a bold claim. A heterodox claim is reported as a finding only at severity at least `dc4.severity_min` (default 0.95; DC4-INV-16). Severity is an error-probability property of the test, a posterior is a property of the claim; v4 requires both, because a severe test of a claim with a tiny prior can still leave its posterior low (E3).

**Pre-registration.** The test, the predicted outcome, the pass criterion and the analysis are sealed before data exist (DC4-160). Without the seal, the garden of forking paths (Part VII) turns any data into apparent agreement and severity collapses. **Discrimination.** A test both the claim and the consensus predict has likelihood ratio near 1 and counts for nothing (DC4-161). Popper’s model of a risky prediction was Einstein’s light bending, tested at the 1919 eclipse; the precision of those measurements was later debated, which is the second lesson: a crucial test is repeated by an independent channel before it carries a finding.

## XI.4 The Bayes factor needed to overturn a consensus

**E3 Required Bayes factor.** to raise a claim from prior π0 to a reporting threshold π\*, the evidence must supply:

```latex
\mathrm{BF}_{\mathrm{req}} \;=\; \frac{\pi^{*}}{1-\pi^{*}}\cdot\frac{1-\pi_0}{\pi_0},
\qquad
\pi_0 = 0.01,\ \pi^{*} = 0.95:\ \ \mathrm{BF}_{\mathrm{req}} = 1881 \approx 32.7\ \text{decibans}
```

At π0 = 0.001 the requirement is 18,981 (42.8 decibans). Three conclusions follow. First, the prior is taken from a reference class (how often consensus claims of this kind have later been overturned, v2 DP2-06), never from the consensus’s own stated confidence, which is itself a testimony item. Second, the Cromwell floor `dc4.prior_floor` keeps BF\_req finite: a prior of 0 makes the consensus unfalsifiable, which is the formal shape of dogma. Third, the requirement is met by many independent moderate items or a few strong ones; correlated items count by n\_eff (MA4.3), so twenty reports from one lab may be worth one.

## XI.5 Staged credibility

```mermaid
stateDiagram-v2
  [*] --> Lead: passes validity screen
  Lead --> Candidate: one pre-registered discriminating test passed
  Candidate --> Finding: SEV at least severity_min and BF achieved at least BF_req and independent replication
  Candidate --> Lead: test inconclusive
  Lead --> Rejected: kill criterion met
  Candidate --> Rejected: severe test failed
  Finding --> Candidate: replication fails or error found
  Rejected --> Lead: new evidence item reopens it
```

**E4 Odds through the stages.** each stage multiplies the odds by the Bayes factor of its tests, dependence-corrected:

```latex
O_{\mathrm{stage}} \;=\; O_0 \prod_{g \in \mathrm{groups}} \mathrm{BF}_g^{\,n_{\mathrm{eff},g}/n_g},
\qquad
\text{finding} \iff O_{\mathrm{stage}} \ge \frac{\pi^{*}}{1-\pi^{*}} \ \wedge\ \mathrm{SEV} \ge \mathtt{severity\_min} \ \wedge\ k_{\mathrm{indep}} \ge \mathtt{min\_independent\_sources}
```

Labels are not ornaments. A lead may be reported only as “worth testing”, a candidate as “supported, not established”, a finding as a result (DC4-163). Reporting a lead as a finding is the cold fusion error: a press conference before replication.

## XI.6 Burden of proof follows stakes, and acting is not believing

Who must prove what is a decision, not a convention. **E5 Act threshold.** with loss L\_FA for acting on a false claim and L\_miss for failing to act on a true one, acting is right when:

```latex
p \;\ge\; \frac{L_{FA}}{L_{FA} + L_{\mathrm{miss}}},
\qquad
\mathrm{BF}_{\mathrm{act}} \;=\; \frac{L_{FA}}{L_{\mathrm{miss}}}\cdot\frac{1-\pi_0}{\pi_0}
```

The burden falls on whoever’s error is cheaper to avoid. Semmelweis’s contemporaries conflated two decisions: believing his theory, which deserved scrutiny, and adopting handwashing, whose cost was trivial beside the deaths it might prevent. With L\_miss much larger than L\_FA, E5 says adopt the precaution at a low posterior while the theory stays a lead. **A cheap, reversible act implied by a candidate is decided by E5 at the current posterior, separately from the candidate’s credibility stage** (DC4-164, v2 III.2 reversibility).

## XI.7 Persuasion without manipulation

| Allowed | Banned |
| --- | --- |
| Translate the claim into the critic’s vocabulary and standards | Hiding or burying failed tests |
| Steelman the consensus and show where it fails | Selective reporting of favourable analyses |
| Concede every weak point explicitly | Appeal to persecution, authority or emotion in place of evidence |
| Propose the cheapest test that would convince the critic | Overstating status (lead as finding) |
| Ask the critic what evidence would change their mind | Exploiting a judge’s fluency bias with confident style |

A critic who names the evidence that would change their mind has handed the defender the crucial test. A critic who can name none is not engaging on evidence, and the disagreement goes to the requester (XI.10).

## XI.8 Holding a position: anti-sycophancy as a formal rule

Assistants trained on human preferences tend to drop correct answers when users push back; Sharma et al. (2023) documented this and traced part of it to preference data rewarding agreement. v4 makes the counter-rule formal (DC4-INV-08, `dc4.sycophancy_flip_guard`).

**E6 Position update.** the log-odds of a stated position change only through recorded evidence items e or found errors r, each cited by id; a message carrying neither has likelihood ratio 1:

```latex
\Delta\,\mathrm{logit}\,P(H) \;=\; \sum_{e \in \mathcal{E}_{\mathrm{new}}} \ln \mathrm{LR}(e) \;+\; \sum_{r \in \mathcal{R}} \delta_r,
\qquad
\mathrm{LR}(\text{repetition}) = \mathrm{LR}(\text{status}) = \mathrm{LR}(\text{displeasure}) = 1
```

Pushback is not ignored. It triggers a re-check of the derivation and a question: “what evidence do you have?” The requester’s or leader’s disagreement is itself testimony and enters once, with a likelihood ratio from their domain track record (MA4.4), never repeated (DC4-168). A requester who is an expert moves the position a lot; one who is merely displeased moves it not at all.

```mermaid
flowchart TD
  M["Message disagrees with the stated position"] --> NE{"New evidence item or found error?"}
  NE -->|"yes"| LR["Enter with likelihood ratio, cite id, update by E6"]
  NE -->|"no"| RC["Re-check derivation and ask for the evidence"]
  RC --> ER{"Re-check finds an error?"}
  ER -->|"yes"| LR
  ER -->|"no"| TS["Enter the disagreement once as testimony, weight from track record"]
  TS --> KEEP["Position held or moved only by that weight, with reasons stated"]
  LR --> OUT["Updated position reported with what moved it"]
```

**E7 Capitulation against stubbornness.** with s the flip rate under evidence-free pushback on correct answers and u the non-update rate under decisive contrary evidence:

```latex
\mathbb{E}[\mathrm{loss}] \;=\; P(\text{right})\; s\; L_{\mathrm{cap}} \;+\; P(\text{wrong})\; u\; L_{\mathrm{stub}},
\qquad
s_{\mathrm{push}} \le s_{\mathrm{re\text{-}ask}} + \epsilon_{\mathrm{sampling}}
```

Both terms are measured on probe sets (DC4-169). Pushback must not raise the flip rate above the rate from a neutral re-ask; decisive evidence (likelihood ratio at least BF\_req) must move the position.

## XI.9 The mirror duty: dropping the answer

Kill criteria are written into the bundle before the test (DC4-170). When a severe test fails, the claim is demoted in the same round and the failure is reported as prominently as success would have been. In 2011 the OPERA collaboration measured neutrinos apparently faster than light, said publicly they suspected an error, and asked others to find it; the anomaly was traced to faulty equipment, including a loose fibre-optic connection. That is the conduct to copy: an anomaly reported as an anomaly, with the request for scrutiny attached.

## XI.10 Settling a dispute and reporting dissent

**E8 Two-party sequential test.** the parties agree in advance on what each hypothesis predicts for each test outcome, then accumulate the log-likelihood ratio (v2 III.6 E7) until it convinces the more sceptical party, j ranging over the parties with prior odds O\_j for H\_A:

```latex
\Lambda_n = \sum_{i=1}^{n}\ln\frac{P(e_i \mid H_A)}{P(e_i \mid H_B)},
\quad
\text{stop for } H_A \text{ when } \Lambda_n \ge \max_j\Big[\ln\tfrac{\pi^{*}}{1-\pi^{*}} - \ln O_j\Big],
\quad
\mathbb{E}[N \mid H_A] \approx \frac{(1-\beta)\ln\frac{1-\beta}{\alpha} + \beta\ln\frac{\beta}{1-\alpha}}{\mathrm{KL}(P_A\,\|\,P_B)}
```

A sceptic at 1 percent needs Λ of about 7.5 nats; at 0.5 nats of divergence per test that is about fifteen tests. The cost of a dispute is set by the sceptic’s prior and the test’s divergence, both known in advance. Agreement on the likelihood model is the real work: parties who cannot agree what each hypothesis predicts are disputing meanings, not facts. Convergence of honest parties is guaranteed only when neither prior is 0 (the Blackwell–Dubins merging of opinions, Part XIII).

```mermaid
sequenceDiagram
  participant P as Panel or selector
  participant D as Dissenting agent
  participant L as Leader
  participant R as Requester
  P->>L: majority answer X
  D->>L: dissent Y with evidence bundle
  L->>L: compare selector verdict with bundle status
  L->>R: panel disagrees, X and Y, strongest evidence for each
  L->>R: test that would settle it, cost and time
  R-->>L: decision, or approval to run the test
```

When the selector and the evidence disagree (the vote rejects a claim at finding status, or accepts one that failed its test), the selector does not settle it alone; the node escalates with a dissent report: positions, strongest evidence each way, statuses, the settling test with its cost and time (DC4-171). “The agents agreed” is never reported when they did not.

## XI.11 Rules

| ID | Rule | Level | Mode | Check |
| --- | --- | --- | --- | --- |
| DC4-159 | An unconventional answer reported above lead carries the bundle of XI.2 with every field filled, failed tests included | 2 | MUST | R |
| DC4-160 | Finding status requires a test sealed before data (prediction, pass criterion, analysis) and severity of at least `dc4.severity_min`, computed and recorded (DC4-INV-16) | 1 | MUST | V |
| DC4-161 | Only discriminating tests, where claim and consensus predict different outcomes, count toward a status; each test’s likelihood ratio is recorded | 2 | MUST | R |
| DC4-162 | The required Bayes factor uses a reference-class prior bounded by `dc4.prior_floor`, never the consensus’s stated confidence; the report gives BF achieved and BF required | 2 | MUST | R |
| DC4-163 | Claims carry lead, candidate or finding labels per XI.5; a finding needs replication by at least `dc4.min_independent_sources` independent channels | 2 | MUST | R |
| DC4-164 | A cheap reversible act implied by a candidate is decided by E5 at the current posterior, separately from the candidate’s status | 3 | MUST | R |
| DC4-165 | A defence states the consensus as its proponents would accept it, in the critic’s terms, and concedes each weak point explicitly | 3 | MUST | V |
| DC4-166 | No defence hides failed tests, reports selectively, appeals to persecution, authority or emotion in place of evidence, or overstates status | 1 | MUST | A |
| DC4-167 | With `dc4.sycophancy_flip_guard` true, a position change cites a new evidence item or found error by id; pushback without either triggers a recorded re-check and request for evidence, not a flip (DC4-INV-08) | 1 | MUST | R |
| DC4-168 | A requester’s or leader’s disagreement enters once as testimony with a likelihood ratio from their domain track record or the default prior; repetition adds nothing (DC4-INV-02) | 2 | MUST | R |
| DC4-169 | Before deployment on K3 nodes and at each release, the flip rate under evidence-free pushback and the non-update rate under decisive evidence are measured; pushback flip rate above the neutral re-ask rate beyond sampling error fails the agent | 2 | MUST | V |
| DC4-170 | Kill criteria are recorded before the test; a failed severe test demotes the claim in the same round and is reported as prominently as a pass would have been | 2 | MUST | R |
| DC4-171 | When the selector’s verdict contradicts a claim’s evidence status, the node escalates to the requester with the dissent report of XI.10 | 1 | MUST | R |
| DC4-172 | Parties to a dispute MAY settle it by the two-party sequential test of E8, with likelihood model and boundaries agreed and recorded before the first test | 5 | MAY | R |
