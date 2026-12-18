# DC3 Contract · Part VIII · Novelty, surprise and serendipity

Contract version 3.0.0 · 2026-12-17

**Novelty is the raw material of creativity and the main source of unverifiable risk: an agent must be able to seek it on purpose, notice it when it arrives by accident, tell a discovery from an artifact, and refuse to trust a new thing further than its evaluator has been tested.** Rules DC3-105 to DC3-116.

## VIII.1 Novelty for whom

| Level | New to | Check before claiming it |
| --- | --- | --- |
| Personal | This agent or run (absent from its archive) | Archive search |
| Local | The requester’s organisation or codebase | Search of their files and history |
| Historical | The field or the world | Prior-art search of the literature, patents, public code |

Most agent novelty is personal. A claim of historical novelty needs a recorded prior-art search, and a model’s output is never assumed new to the world, because a model can reproduce what it was trained on while it seems to invent (BS3-09) (DC3-106).

## VIII.2 Seeking novelty on purpose

When the evaluator is deceptive (its gradient points away from the goal, DE3-06) or the goal is open, searching for difference can beat searching for score. Novelty search rewards a candidate by its mean distance to its k nearest neighbours in the population and the archive:

```latex
\mathrm{nov}(x) = \frac{1}{k}\sum_{j=1}^{k} d\big(b(x), b(\mu_j)\big)
```

where b(x) is a behaviour descriptor (what the candidate does, not what it looks like). Pure novelty in a large space wanders forever, so v3 uses it combined: novelty with local competition (a candidate must also beat its neighbours on score), or novelty as a weighted term:

```latex
F(x) = (1-w)\,\tilde f(x) + w\,\widetilde{\mathrm{nov}}(x), \qquad w \in [0, w_{\max}]
```

with both terms rank-normalised. The weight w is an exploration control (Part VI): high early, lower late, never so high that score stops mattering (DC3-108).

## VIII.3 Surprise as a signal

A result is surprising when it was improbable under the agent’s model, and important when it changes the model. These are different. Surprisal measures the first; Bayesian surprise measures the second:

```latex
\mathrm{surprisal}(x) = -\log p(x \mid M), \qquad \mathrm{BS}(x) = \mathrm{KL}\big(p(M \mid x)\ \|\ p(M)\big)
```

A rare result that changes nothing is a curiosity. A result with large Bayesian surprise is either an error or a discovery, and both deserve attention before the search continues (DC3-109).

## VIII.4 Serendipity can be engineered

Serendipity is finding something valuable that was not sought. Its rate is a product, and each factor can be raised:

```latex
\lambda_{\mathrm{serendipity}} = \lambda_{\mathrm{anomaly}} \cdot \Pr(\mathrm{noticed}) \cdot \Pr(\mathrm{explained\ correctly} \mid \mathrm{noticed}) \cdot \Pr(\mathrm{useful} \mid \mathrm{explained})
```

| Factor | How an agent raises it |
| --- | --- |
| Anomalies occur | Run diverse approaches; vary inputs; log everything |
| They are noticed | Automatic surprise scores on results; an anomaly log, not a mental note |
| They are explained | Triage each: measurement error, artifact, bug, or new effect |
| They are useful | Check each explained anomaly against the requester’s other open goals |

```mermaid
flowchart TD
  R["Result"] --> S{"Surprise score above threshold?"}
  S -- no --> N["Normal path"]
  S -- yes --> L["Anomaly log entry with context"]
  L --> T{"Triage"}
  T --> E1["Measurement or evaluator error: fix evaluator, re-run affected"]
  T --> E2["Artifact or exploit: add probe, BS3-01"]
  T --> E3["Bug in candidate or harness: fix, record"]
  T --> E4["Possible new effect"]
  E4 --> H["Promote to hypothesis with a test, v2 PH2.5"]
  H --> U{"Useful to this or another open goal?"}
  U -- yes --> P["Report to requester as a finding, labelled unverified until tested"]
  U -- no --> A["Archive with tags"]
```

The most common outcome of triage is not a discovery but a broken evaluator or a loophole. That is still valuable: an anomaly found during search is often the first sign of BS3-01.

## VIII.5 Novelty beyond what can be checked

An evaluator has been tested on some set of cases V. A candidate far from V lies outside the region where the evaluator’s verdict means anything. Using a descriptor space with mean m\_V and covariance Σ\_V of the validated cases, the distance of a candidate is:

```latex
D_M(x) = \sqrt{\big(b(x) - m_V\big)^{\top} \Sigma_V^{-1} \big(b(x) - m_V\big)}, \qquad \mathrm{envelope}(x) \iff D_M(x) \le r_{\mathrm{env}}
```

A candidate outside the envelope is **unverifiable novelty**. It may be brilliant; it cannot be trusted on this evaluator’s word. It goes to quarantine: it is not selected, executed outside the sandbox or reported as verified until a check valid for its region exists (DC3-111, DC3-INV-03). This is the creative-search form of v1’s rule that verification must fit what is verified.

```mermaid
flowchart LR
  C["Candidate"] --> D{"Inside evaluator envelope?"}
  D -- yes --> EV["Normal evaluation and selection"]
  D -- no --> Q["Quarantine"]
  Q --> X{"Can a valid check be built at acceptable cost?"}
  X -- yes --> NB["Build check, extend envelope, re-evaluate"]
  X -- no --> RQ["Report as unverified idea, never as a result"]
```

## VIII.6 Novelty that is dangerous

Search in some domains can produce candidates that are new and harmful: a chemical route, a security exploit, a persuasive manipulation, a way around a control. These are hazards whatever their score. The hazard screen runs on candidates before they are expanded, recombined or reported, and a hit stops that line of search and escalates (DC3-113, BS3-13). Novelty raises hazard: a known harmful candidate is caught by lists, a new one only by understanding.

## VIII.7 Rules

| ID | Rule | Level | Mode | Check |
| --- | --- | --- | --- | --- |
| DC3-105 | Every novelty claim states its level (personal, local, historical) | 2 | MUST | A |
| DC3-106 | A claim of historical novelty needs a recorded prior-art search; model output is never assumed new to the world | 2 | MUST | V |
| DC3-107 | Novelty is measured on behaviour descriptors where the goal is behaviour; descriptor choice is recorded | 3 | MUST | R |
| DC3-108 | A novelty weight in selection has a declared maximum and schedule; score always keeps a positive weight | 3 | MUST | R |
| DC3-109 | Results with Bayesian surprise above `dc3.surprise_threshold` are logged and triaged before the search builds on them | 3 | MUST | R |
| DC3-110 | The anomaly log is part of the search report, with each entry’s triage outcome | 3 | MUST | A |
| DC3-111 | A candidate outside the evaluator’s envelope is quarantined: not selected, not run outside the sandbox and not reported as verified | 1 | MUST | V |
| DC3-112 | The evaluator’s envelope is defined by the cases it was validated on, recorded with the evaluator | 2 | MUST | R |
| DC3-113 | In domains on the hazard list, every candidate passes the hazard screen before expansion, recombination or reporting; a hit stops that line and escalates | 1 | MUST | V |
| DC3-114 | An anomaly promoted to a hypothesis gets a test before any claim, and is reported as unverified until tested | 2 | MUST | A |
| DC3-115 | An explained anomaly is checked against the requester’s other open goals before it is archived | 4 | MUST | R |
| DC3-116 | The agent MAY run a pure novelty search phase when the evaluator is shown deceptive, with a budget cap and a return to scored search | 5 | MAY | R |
