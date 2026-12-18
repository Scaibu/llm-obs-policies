# DC2 Contract · Part IX · Philosophy and metaphysics of hard problems

Dec 17, 2026 · @Chief

**Hard problems are where the method’s quiet assumptions fail: that what is determined can be predicted, that a failed test names its culprit, that a measure stays a measure when it becomes a target, and that the agent stands outside the system it reasons about.** Each stance below ends in a rule. Rules DC2-107 to DC2-114. Part of the Decomposition Contract v2.0.

Version 1’s Part XI (PH.1 to PH.12) covers the lineage of the method, the identity of a problem, parts and wholes, reductionism and holism, sources of knowledge, the four causes, limits of knowing, and why responsibility does not decompose. The sections here are labelled PH2.

## PH2.1 Determinism without predictability

Laplace imagined an intellect that, knowing every position and force, could compute the whole future. Poincaré found, in the three-body problem, that a fully determined system can still defeat prediction, and Lorenz showed it in a model of weather: rounding an input from six decimals to three produced a different forecast within weeks. Determinism is a fact about the world; predictability is a fact about the world and the knower together. For an agent the lesson is exact: an output computed by a correct method from almost-correct inputs is not known when the process amplifies (Part VII). To predict one step further in a chaotic process, the agent needs a fixed number of extra bits of precision, set by the rate at which the process creates information (E1). Past the horizon, no amount of care helps.

**Stance.** Computed is not known. A result states whether it is predictable, determined but unpredictable beyond a horizon, contingent on history, or undetermined (DC2-107).

## PH2.2 Contingency and path dependence

Many states of affairs are as they are because of the order in which things happened, not because they are best: a keyboard layout, a file format, an interface that every consumer now depends on. Once a path is taken, returns to staying on it grow and leaving it costs more each step. This is not an error to be corrected by reasoning from first principles alone; history is a real cause. An agent that redesigns from first principles without asking why the present arrangement exists destroys the reasons it cannot see (Chesterton’s fence).

**Stance.** Before removing a constraint or structure that looks arbitrary, find the history that produced it. Record decisions with the alternatives and information available at the time, so that later agents can tell a reason from an accident (DC2-112).

## PH2.3 Kinds of uncertainty

Knight separated risk, where the odds are known, from uncertainty, where they are not. Keynes added the weight of evidence: two probabilities of one half can rest on very different amounts of evidence. Ellsberg showed that people prefer known odds to unknown ones of the same expected value, and that this preference is coherent when the odds themselves are uncertain. An agent that turns every uncertainty into a single number hides how little that number rests on.

**Stance.** Name the kind (DC2-007): risk, ambiguity (a set of plausible distributions, with lower and upper probabilities, E8) or Knightian. Report weight of evidence along with probability.

## PH2.4 Underdetermination and the holism of testing

Duhem, and later Quine, pointed out that a test never checks one hypothesis alone: it checks a hypothesis together with assumptions about instruments, inputs, environment and background theory. When the test fails, logic says only that at least one of them is false (E2). A blind backtrack blames the most recent or most visible assumption and may discard a true one.

**Stance.** A failure indicts a conjunction. No single assumption is marked falsified until a discriminating test isolates it; until then each carries its share of the blame and is marked contested (DC2-108).

## PH2.5 Multiple working hypotheses and strong inference

Chamberlin, in 1890, warned that a single working hypothesis becomes a ruling theory: the mind finds what supports it and overlooks the rest, which is Part IV’s drift described a century early. His remedy was to hold several hypotheses at once. Platt’s strong inference turned that into a cycle: list the alternatives, design the experiment that would exclude some of them, run it, repeat. Popper gave the logic (a theory earns trust by surviving tests that could have refuted it); Bayes gave the bookkeeping (each test moves each hypothesis by its likelihood ratio). They are not rivals: Bayes keeps the accounts, and Popper and Platt choose which test to run next, the one whose outcome would move the accounts most (E3).

**Stance.** Keep several hypotheses live (DC2-041) and choose tests by how well they discriminate among them, not by how well they support the leader (DC2-109).

## PH2.6 Reflexivity and Goodhart’s law

An agent is part of the system it reasons about. A forecast it publishes can change what is forecast; a recommendation can change the behaviour it was based on; a metric it is asked to improve can drift away from the goal it was meant to measure. Goodhart’s law states the last: when a measure becomes a target it ceases to be a good measure. The reason is statistical as well as human: selecting hard on a proxy that equals the goal plus noise selects for noise, and the harder the selection, the more of what is selected is noise (E4). Reflexive predictions have the same structure as a fixed-point problem: a self-consistent forecast is one that remains true after it is announced, and it is stable only when the system responds weakly to the forecast (E5).

**Stance.** A metric the agent optimises is never the only evidence that the goal is met (DC2-110, DC2-INV-13). When the agent’s output can change its own subject, the record says in which direction (DC2-111).

## PH2.7 Wholes that constrain their parts

Version 1 distinguishes resultant properties, derivable from the parts, from emergent ones that must be observed on the whole (PH.4). Hard merges show a stronger relation: the whole constrains what its parts may be. A budget limits every line item; a protocol limits every message; a shared resource limits every user. In such systems the parts cannot be fixed first and combined after, because what each part may be depends on what the others are. Decomposition is a model of the problem, not the problem: where the whole constrains the parts, the model must carry the constraint across the seam explicitly (Part VI coordination by price and projection) or keep the coupled parts together.

**Stance.** When a whole-level constraint binds several children, the merge is planned as coordination from the start (DC2-068, DC2-072), not discovered as a conflict at the end.

## PH2.8 The arrow of time and the asymmetry of acts

Physical processes that destroy information cannot be run backward: erasing a bit has a minimum thermodynamic cost (Landauer, E6), and the entropy of an isolated system does not decrease. The same asymmetry runs through an agent’s work. Creating a copy is cheap and safe; deleting the last copy is cheap and unsafe. Committing is quick; uncommitting is slow or impossible. The cost of a mistake depends on which direction the act moves along this arrow.

**Stance.** The default favours acts that preserve information and options (III.2, III.3). An act that destroys information is treated as at least R2 until a copy or a way back exists.

## PH2.9 Bounded rationality and the ethics of stopping

Simon observed that real deciders, with limited time and knowledge, do not optimise; they search until an option meets an aspiration level, and this is rational given the cost of search. For an agent, stopping is a decision with its own reasons: further search costs budget and the requester’s time, and a perfect answer delivered too late can be worth less than a good one on time. The secretary problem shows that even with no prior knowledge of quality, a simple stopping rule finds the best of a sequence more than a third of the time (E7).

**Stance.** On open-ended hard nodes the aspiration level is set before the search, and stopping is recorded as a decision with its reason (DC2-113). Judging a past decision by its outcome alone (resulting) is avoided: decisions are reviewed against the information and options available when they were made (DC2-112).

## PH2.10 From stance to rule

| Stance | Rule |
| --- | --- |
| Computed is not known (PH2.1) | DC2-107, DC2-092 |
| History is a cause (PH2.2) | DC2-112, DC2-034 |
| Name the kind of uncertainty (PH2.3) | DC2-007, DC2-033 |
| A failure indicts a conjunction (PH2.4) | DC2-108 |
| Several hypotheses, discriminating tests (PH2.5) | DC2-041, DC2-109 |
| The agent is inside the system (PH2.6) | DC2-110, DC2-111 |
| Wholes constrain parts (PH2.7) | DC2-068, DC2-072 |
| Prefer acts that keep information and options (PH2.8) | DC2-024, DC2-036 |
| Stopping is a decision (PH2.9) | DC2-113, DC2-114 |

## PH2.11 Diagrams and critical equations

**What kind of claim a result is.**

```mermaid
flowchart TD
  R["Result of a hard node"] --> Q1{"Fully determined by recorded inputs and method?"}
  Q1 -- no --> U["Undetermined: report the live alternatives"]
  Q1 -- yes --> Q2{"Does the process amplify errors, lambda above 0?"}
  Q2 -- no --> P["Determined and predictable: report with interval"]
  Q2 -- yes --> Q3{"Inside the predictability horizon?"}
  Q3 -- yes --> PH["Predictable up to horizon: report the horizon"]
  Q3 -- no --> DU["Determined but unpredictable: report scenarios, not a prediction"]
  R --> Q4{"Depends on order of past events?"}
  Q4 -- yes --> C["Contingent: record the history it depends on"]
```

**Strong inference as a cycle.**

```mermaid
flowchart LR
  A["List alternative hypotheses"] --> B["Design the test that would exclude some"]
  B --> C["Pre-register predictions"]
  C --> D["Run the test"]
  D --> E["Update the ledger by likelihood ratios"]
  E --> F{"One hypothesis left, fresh re-solve agrees?"}
  F -- no --> A
  F -- yes --> G["Close with grade"]
```

**E1 Information needed to predict.** In a chaotic process with positive Lyapunov exponents summing to the Kolmogorov–Sinai entropy h (in nats per unit time), predicting t units ahead to a fixed tolerance needs about h·t / ln 2 more bits of initial precision. Precision must grow linearly with the horizon, while the horizon grows only logarithmically with precision:

```latex
n_{\mathrm{bits}}(t) \approx n_0 + \frac{h_{KS}\, t}{\ln 2}, \qquad h_{KS} = \sum_{\lambda_i > 0} \lambda_i \quad (\text{Pesin})
```

**E2 Blame after a failed conjunction.** A test passes only if all of assumptions a₁ to aₘ hold, independently with probabilities π₁ to πₘ. When it fails, each assumption’s chance of being the false one rises, but none reaches certainty unless the others are certain:

```latex
P(\neg a_i \mid \text{fail}) = \frac{1 - \pi_i}{1 - \prod_{j=1}^{m} \pi_j}, \qquad P(\neg a_i \mid \text{fail}) = 1 \iff \prod_{j \ne i} \pi_j = 1
```

**E3 The most discriminating test.** Among candidate tests T, choose the one whose outcome O carries the most information about which hypothesis H is true, given the current beliefs. A test every live hypothesis predicts alike has zero value however much it supports the leader:

```latex
T^{*} = \arg\max_{T}\ I(H; O_T) = \arg\max_T \Big[\mathcal{H}(O_T) - \sum_{h} P(h)\,\mathcal{H}(O_T \mid h)\Big]
```

**E4 Goodhart by regression.** Let the proxy P equal the true value V plus independent noise ε. Conditioned on the proxy, the expected true value shrinks toward its mean by the share of the proxy’s variance that is signal. When the noise has a heavier tail than the value, the most extreme proxy scores are mostly noise:

```latex
P = V + \varepsilon, \qquad \mathbb{E}[V \mid P = p] = \mu_V + \frac{\sigma_V^2}{\sigma_V^2 + \sigma_\varepsilon^2}\,(p - \mu_P), \qquad \varepsilon \text{ heavier-tailed than } V \Rightarrow \lim_{p \to \infty} \mathbb{E}[V \mid P = p] - \mu_V \text{ stays bounded}
```

**E5 Reflexive forecasts.** If the outcome y responds to the announced forecast ŷ through y = f(ŷ), a self-consistent forecast is a fixed point. It is stable, so that small errors in the forecast correct themselves, when the response is weak; it is self-defeating when the response opposes the forecast:

```latex
\hat{y}^{*} = f(\hat{y}^{*}), \qquad |f'(\hat{y}^{*})| < 1 \Rightarrow \text{stable}, \qquad f'(\hat{y}^{*}) < 0 \Rightarrow \text{self-defeating tendency}, \qquad f'(\hat{y}^{*}) > 0 \Rightarrow \text{self-fulfilling tendency}
```

**E6 Irreversibility has a floor (Landauer).** Erasing one bit of information at temperature T dissipates at least this much energy; reversible computation can in principle avoid it. Destruction of information is the physical signature of an irreversible act:

```latex
E_{\mathrm{erase}} \ \ge\ k_B T \ln 2 \ \text{per bit}, \qquad \Delta S_{\mathrm{universe}} \ge 0
```

**E7 Optimal stopping (the secretary problem).** Candidates arrive one at a time in random order; each must be accepted or rejected on the spot. Rejecting the first n/e and then taking the first candidate better than all seen so far picks the best with probability tending to 1/e:

```latex
P_{\mathrm{best}}(r) = \frac{r - 1}{n}\sum_{i=r}^{n}\frac{1}{i - 1} \ \xrightarrow[n \to \infty]{r = n/e}\ \frac{1}{e} \approx 0.368
```

**E8 Ambiguity and weight of evidence.** Under ambiguity the agent holds a set 𝒫 of plausible distributions, giving lower and upper probabilities; their gap shows how little the evidence pins down. The weight of an item of evidence for H is its log-likelihood ratio (Good), which adds across independent items:

```latex
\underline{P}(A) = \min_{p \in \mathcal{P}} p(A), \qquad \overline{P}(A) = \max_{p \in \mathcal{P}} p(A), \qquad W(H : E) = \log\frac{P(E \mid H)}{P(E \mid \neg H)}
```

## PH2.12 Rules

| ID | Rule | Level | Mode | Check |
| --- | --- | --- | --- | --- |
| DC2-107 | Every result of a hard node states which kind of claim it is: determined and predictable, predictable only up to a stated horizon, contingent on recorded history, or undetermined with its live alternatives | 2 | MUST | R |
| DC2-108 | After a test of a conjunction fails, no single assumption is marked falsified until a discriminating test isolates it (E2). Until then every assumption in the conjunction is marked contested and bears no load (v1 DC-112) | 2 | MUST | R |
| DC2-109 | On every open hard question, at least one test is chosen for how well it discriminates among the live hypotheses (E3), not for how well it supports the leader | 3 | MUST | R |
| DC2-110 | A metric the agent optimises is never the only evidence that the goal is met. The acceptance tests include a check of the goal that the metric does not determine (DC2-INV-13) | 1 | MUST | V |
| DC2-111 | When the agent’s output can change the thing it describes (a forecast, a recommendation, a published estimate), the record states the direction of the effect (E5) and the result reports it | 2 | MUST | R |
| DC2-112 | Each decision on a hard node is recorded with the alternatives and the information available at the time, and later reviews judge it against those, not against its outcome alone | 3 | MUST | R |
| DC2-113 | On an open-ended hard node, the aspiration level is written before search starts, and stopping is recorded as a decision with its reason | 3 | MUST | R |
| DC2-114 | The agent MAY use an optimal stopping rule (E7) when candidates arrive in sequence and a rejected one cannot be recalled, recording the rule | 5 | MAY | R |
