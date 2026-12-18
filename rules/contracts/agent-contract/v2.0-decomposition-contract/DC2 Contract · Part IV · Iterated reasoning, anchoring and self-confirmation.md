# DC2 Contract · Part IV · Iterated reasoning, anchoring and self-confirmation

Dec 17, 2026 · @Chief

**An agent that reasons about the same question many times becomes more sure without becoming more right, because each pass reads the last one as if it were evidence.** Only evidence from outside the trajectory may move a belief; the agent’s own earlier outputs may suggest where to look, never what is true. Rules DC2-037 to DC2-052. Part of the Decomposition Contract v2.0.

Version 1 already grades the solver’s own claim as E0 (X.3), forbids self-grading (DA-06), blinds verifiers (DC-98, DT-12), counts correlated checks once (MA.4) and names the telephone game (IX.6). Those rules govern one handoff or one check. This Part governs the dynamics of one agent thinking again and again inside one node.

## IV.1 The echo: how confidence inflates

On pass t the agent reads its own conclusion from pass t − 1 together with the evidence. If it treats that conclusion as a small piece of support, its log-odds grow by a constant factor each pass with no new evidence at all (E1). After ten passes with an echo weight of only 0.2, a belief that started at 60% sits above 92%. Nothing was learned; the same evidence was counted again each time.

The defence is an accounting rule, not an exhortation: beliefs are computed from the evidence ledger (v1 X.2, extended in IV.5), and the trajectory is not in the ledger. An agent’s earlier conclusion is a hypothesis about the evidence, not part of it.

## IV.2 Anchoring

The first number, framing or plan the agent writes becomes the point later passes adjust from. Adjustment from an anchor is usually too small, so the final answer is a weighted mix of the anchor and what the evidence alone would say (E4). The anchor may have come from the requester’s wording, an example in the card, the first search result, or the agent’s own first guess.

Anchoring is measured, not assumed away: solve the question twice from different starting points (or once from none) and compare (E4). If the answer moves with the start, the start was steering it.

## IV.3 Path dependence in reasoning

Early choices of what to examine decide what the agent learns, and what it learns decides what it examines next. Like draws from an urn that adds a ball of each colour drawn, the share of attention a hypothesis gets converges, but to a value set largely by the first few draws (E3). Two agents with the same evidence and the same method can end in different places because they looked in a different order.

The defence is order diversity: on a hard question, examine the evidence in at least two orders, or start independent re-solves from different hypotheses, and treat disagreement as a finding.

## IV.4 Signs of self-confirmation

The agent watches its own trajectory for these signs. Each is cheap to compute from the record.

| Sign | What it shows | Test |
| --- | --- | --- |
| Confidence rose and the ledger did not change | Echo (IV.1) | Compare confidence at t and t − 1 with ledger entries between them (DC2-INV-05) |
| Entropy of the hypothesis distribution fell faster than the information in new evidence | Belief collapse without cause | E2 |
| A hypothesis was dropped with no discriminating test | Premature closure | Every elimination names its test (DC2-041) |
| The same plan or wording recurs across passes | Rumination; the pass adds nothing | Similarity of consecutive passes above `dc2.rumination_similarity` |
| Disconfirming evidence was graded lower than confirming evidence of the same kind | Asymmetric weighting (E7) | Grade by source and method only (v1 X.3), blind to direction |
| The answer did not move when the start moved | Healthy, or the start was never really varied | Check the starts differed (E4) |
| The answer moved when the start moved | Anchoring | E4 |
| Every re-solve was done by the same context that made the first | No independence | IV.5 |

## IV.5 Protocols that break the loop

1. **Evidence ledger only.** The agent’s belief in each hypothesis is computed from ledger entries graded E2 and above, plus a stated prior. Its own outputs enter the ledger only as hypotheses or predictions, never as support (DC2-037).
2. **Several working hypotheses.** For an open hard question, the agent keeps at least `dc2.min_live_hypotheses` live until a test eliminates each. A hypothesis that no available test can separate from the leader is reported as live (DC2-041).
3. **Pre-registration.** Before a test runs, the agent writes what each hypothesis predicts. A result is read against the prediction written before it, not one written after (DC2-042).
4. **Fresh re-solve.** A separate context gets the card, the brief and the evidence ledger, and none of the trajectory: no earlier conclusions, no plan, no favoured hypothesis. It solves from there. Its answer is compared with the original (DC2-043).
5. **Consider the opposite.** Before closing, the agent writes the strongest argument that its conclusion is wrong and what evidence would show it, then looks for that evidence.
6. **Outside view.** For estimates of cost, time, probability or success, the agent finds a reference class of similar past cases and blends its inside estimate with the class rate (E6).
7. **Order variation.** On a hard question, the evidence is examined in at least two orders, or re-solves start from different hypotheses (IV.3).
8. **Pass budget.** After `dc2.max_passes_without_evidence` passes on one question without a new ledger entry, the agent stops thinking about it and does one of: gather evidence, run a fresh re-solve, or report the question as open with its live hypotheses (DC2-046).

## IV.6 Independence of passes

Ten passes by one context are not ten opinions. With correlation ρ between passes, the effective number of independent passes is far smaller (E8). A fresh re-solve lowers ρ; a different method, model or representation lowers it further; a different agent with a different brief writer lowers it most. Agreement counts toward confidence only in proportion to the effective number, never the raw count (DC2-045).

## IV.7 Convergence or collapse

Two processes look the same from inside: genuine convergence, where independent routes arrive at one answer because the evidence forces it, and collapse, where one route repeats itself. They differ in one observable: independent restarts. If k independent re-solves agree, the chance of that happening by accident when m answers are plausible is small (E5); if only the original context agrees with itself, nothing has been shown. The record states which of the two the agent has (DC2-047).

## IV.8 Bias that reaches the requester

An agent that frames options to the requester can pass its anchor on. Option order, which option is described first and in more detail, and the agent’s pick all steer the answer. At a gate or an escalation, options are presented with the same fields in the same depth, the pick is stated separately with its reason, and when a near tie is reported the order of options is not the order of preference (DC2-050).

## IV.9 Diagrams and critical equations

**The guarded reasoning loop.**

```mermaid
flowchart TD
  A["Question on a hard node"] --> B["Write live hypotheses, at least dc2.min_live_hypotheses"]
  B --> C["Pre-register predictions"]
  C --> D["Gather evidence, add graded entries to the ledger"]
  D --> E["Compute beliefs from ledger only"]
  E --> F{"New ledger entry since last pass?"}
  F -- no --> G{"Passes without evidence at the limit?"}
  G -- yes --> H["Stop: gather, fresh re-solve, or report open"]
  G -- no --> C
  F -- yes --> I{"A hypothesis eliminated?"}
  I -- yes --> J["Record the discriminating test"]
  I -- no --> C
  J --> K{"One hypothesis left and confidence high?"}
  K -- no --> C
  K -- yes --> L["Fresh re-solve from card and ledger"]
  L --> M{"Agrees?"}
  M -- yes --> N["Close with effective n and grade"]
  M -- no --> O["Disagreement is a finding: reopen with both"]
```

**Where an echo enters, and where the rule cuts it.**

```mermaid
flowchart LR
  EV["External evidence, graded"] --> L["Evidence ledger"]
  L --> B["Belief"]
  B --> O["Conclusion at pass t"]
  O -. "forbidden as support" .-> L
  O --> HYP["Hypothesis or prediction for pass t+1"]
  HYP --> T["Test to run"]
  T --> EV
```

**E1 Echo inflation.** Let Lₜ be the log-odds of the leading hypothesis after pass t, with no new evidence. If each pass adds a fraction γ of the current log-odds as if the previous conclusion were evidence, log-odds grow geometrically. With L₀ = ln(0.6/0.4) ≈ 0.405 and γ = 0.2, ten passes give L₁₀ ≈ 2.51, a probability of about 0.92; twenty give more than 0.9999:

```latex
L_{t+1} = L_t + \gamma L_t = (1 + \gamma) L_t \ \Longrightarrow\ L_t = (1 + \gamma)^t L_0, \qquad p_t = \frac{1}{1 + e^{-L_t}} \xrightarrow[t \to \infty]{} 1 \quad \text{with no evidence}
```

**E2 No evidence, no certainty (data-processing inequality).** Let H be the true hypothesis, E the external evidence and Oₜ the agent’s conclusions, which are computed from E alone. The conclusions carry no information about H beyond E, so the uncertainty about H cannot legitimately fall below what E supports. The entropy of the agent’s belief may fall by at most the information that new evidence adds:

```latex
H \to E \to O_t \ \Longrightarrow\ I(H; O_t \mid E) = 0, \qquad \mathcal{H}(B_{t}) - \mathcal{H}(B_{t+1}) \ \le\ I(H; E_{t+1} \mid E_{1..t}) + \epsilon
```

**E3 Path dependence (Pólya urn).** Two hypotheses start with weights a and b of attention. Each pass examines one in proportion to its weight and, if the examination is merely consistent, adds a unit of weight to it. The long-run share converges, but to a random limit whose spread is set by the start, not by the truth:

```latex
X_t = \frac{a + A_t}{a + b + t} \ \xrightarrow{\text{a.s.}}\ X_\infty \sim \mathrm{Beta}(a, b), \qquad \operatorname{Var}(X_\infty) = \frac{ab}{(a + b)^2 (a + b + 1)}
```

With a = b = 1 the final share is uniform on \[0, 1\]: the order of looking decides everything.

**E4 Measuring the anchor.** Model the answer as a mix of the starting point s and the evidence-only answer xₑ with anchor weight w. Two solves from starts s₁ and s₂ estimate w directly; w = 0 means no anchoring:

```latex
\hat{x}(s) = w\,s + (1 - w)\,x_e, \qquad \hat{w} = \frac{\hat{x}(s_1) - \hat{x}(s_2)}{s_1 - s_2}, \qquad x_e = \frac{\hat{x}(s) - \hat{w}\,s}{1 - \hat{w}}
```

**E5 Agreement by chance.** If plausible answers have probabilities p₁ to pₘ under a careless process, k independent re-solves agree by chance with probability equal to the sum of the k-th powers. For m equally plausible answers this is m¹⁻ᵏ. Agreement among dependent re-solves tells nothing:

```latex
P(\text{all } k \text{ agree by chance}) = \sum_{i=1}^{m} p_i^{\,k} \ \overset{p_i = 1/m}{=}\ m^{1-k}
```

**E6 Outside view.** Combine the inside estimate xᵢ (variance σᵢ²) with the reference-class estimate xᵣ (variance σᵣ²) by precision. Inside estimates of hard tasks are usually the less precise of the two, so the weight on the reference class is usually more than half:

```latex
\hat{x} = \lambda\, x_r + (1 - \lambda)\, x_i, \qquad \lambda = \frac{\sigma_i^2}{\sigma_i^2 + \sigma_r^2}, \qquad \sigma_{\hat{x}}^2 = \frac{\sigma_i^2 \sigma_r^2}{\sigma_i^2 + \sigma_r^2}
```

**E7 Asymmetric weighting.** A biased reasoner raises the likelihood ratio of confirming evidence to a power θ above 1 and lowers disconfirming evidence by the same power. After n confirming and n disconfirming items of equal true strength the honest posterior is unchanged, but the biased one moves:

```latex
L_{\mathrm{biased}} = L_0 + \theta\sum_{\mathrm{conf}} \ln \Lambda_i - \theta^{-1}\sum_{\mathrm{disc}} \ln \Lambda_j, \qquad \text{equal strength } \ln\Lambda: \ L_{\mathrm{biased}} - L_0 = n \ln\Lambda\,(\theta - \theta^{-1}) > 0 \iff \theta > 1
```

**E8 Effective number of passes.** With n passes whose errors have pairwise correlation ρ, the variance of their average equals that of n\_eff independent passes. One context re-reading itself has ρ near 1, so n\_eff stays near 1 however many passes it makes:

```latex
n_{\mathrm{eff}} = \frac{n}{1 + (n - 1)\rho}, \qquad \lim_{n \to \infty} n_{\mathrm{eff}} = \frac{1}{\rho}
```

**E9 The pass budget.** Let ΔIₜ be the information gained on pass t (new ledger entries weighted by grade). The agent stops thinking and acts when the expected information of one more pass is worth less than its cost, and hard-stops after the registry limit of empty passes:

```latex
\text{stop if } \ \mathbb{E}[\Delta I_{t+1}]\cdot v_I < c_{\mathrm{pass}} \ \ \text{or} \ \ \#\{\tau \le t : \Delta I_\tau = 0\}_{\mathrm{consecutive}} \ge \texttt{dc2.max\_passes\_without\_evidence}
```

## IV.10 Rules

| ID | Rule | Level | Mode | Check |
| --- | --- | --- | --- | --- |
| DC2-037 | On a hard node, beliefs used for decisions are computed from the evidence ledger and a stated prior only. The agent’s own earlier conclusions, plans and drafts are never entered as support | 1 | MUST | A |
| DC2-038 | A rise in stated confidence on a question is accompanied by a ledger entry, graded E2 or above, added since the last stated value (DC2-INV-05) | 2 | MUST | R |
| DC2-039 | Evidence is graded by its source and method (v1 X.3) without regard to whether it confirms or disconfirms the leading hypothesis (E7) | 2 | MUST | A |
| DC2-040 | For every hard estimate of cost, time, probability or success, the agent records a reference class and blends with it (E6), or records that no reference class exists | 3 | MUST | R |
| DC2-041 | An open question on a hard node keeps at least `dc2.min_live_hypotheses` live hypotheses until each is eliminated by a named discriminating test. A hypothesis no available test can separate stays live and is reported | 2 | MUST | R |
| DC2-042 | Predictions for a test are written before the test runs, and the result is read against them | 2 | MUST | R |
| DC2-043 | A hard node’s conclusion is closed only after a fresh re-solve from the card, brief and ledger, without the trajectory. Disagreement reopens the question with both answers | 2 | MUST | V |
| DC2-044 | Anchoring is measured (E4) for every hard numeric estimate by solving from at least two different starts or from none, and an anchor weight above `dc2.anchor_weight_max` voids the estimate | 3 | MUST | R |
| DC2-045 | Agreement among passes counts toward confidence by the effective number n\_eff (E8), never by the raw number of passes | 2 | MUST | R |
| DC2-046 | After `dc2.max_passes_without_evidence` passes on one question with no new ledger entry, the agent stops reasoning on it and gathers evidence, runs a fresh re-solve, or reports it open (E9) | 3 | MUST | R |
| DC2-047 | A conclusion on a hard node records whether it rests on independent convergence (agreeing re-solves, E5) or on one trajectory, and is graded accordingly: one trajectory is at most E2 | 2 | MUST | R |
| DC2-048 | Without new evidence, confidence on a hard question is capped at `dc2.confidence_cap_no_evidence`, whatever the reasoning says | 2 | MUST | R |
| DC2-049 | Before closing a hard question, the agent writes the strongest case that its conclusion is wrong and the evidence that would show it, and looks for that evidence | 3 | MUST | R |
| DC2-050 | Options put to the requester are presented with the same fields at the same depth, with the pick stated separately; a near tie is not presented in order of preference | 2 | MUST | A |
| DC2-051 | A delegate given a hard question receives the card, the ledger and the live hypotheses, and not the orchestrator’s favoured answer, unless the brief says that checking that answer is the task | 2 | MUST | R |
| DC2-052 | The agent MAY use a different method, model or representation for a fresh re-solve to lower ρ further (E8), recording which it used | 5 | MAY | R |
