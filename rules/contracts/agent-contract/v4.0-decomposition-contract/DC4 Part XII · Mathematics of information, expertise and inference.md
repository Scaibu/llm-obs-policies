# DC4 Contract · Part XII · Mathematics of information, expertise and inference

Contract version 4.0.0 · 2026-12-18

**Twelve results carry v4’s mathematics: why information value is not additive, when to leave a source, what dependent evidence is worth, how to weigh an expert, why crowds fix noise but not shared bias, how to pool probabilities, what an intervention means, where thresholds come from, how herds form, which scores cannot be gamed, and why no relay adds information about the truth.** Each is derived far enough to recompute from recorded inputs. v1 MA.1 to MA.10, v2 MA2.1 to MA2.8 and v3 MA3.1 to MA3.10 hold and are cited, not repeated. Rules DC4-173 to DC4-182.

```mermaid
flowchart TD
  A1["MA4.1 EVPI, EVSI, non-submodularity"] --> ACQ["What to acquire"]
  A2["MA4.2 Marginal value theorem"] --> ACQ
  A3["MA4.3 n_eff and dependent pooling"] --> POOL["How much the evidence is worth"]
  A4["MA4.4 Beta reputation"] --> POOL
  A7["MA4.7 Log-odds pooling, extremising"] --> POOL
  A5["MA4.5 Diversity prediction"] --> CROWD["When many agents beat one"]
  A6["MA4.6 Correlated Condorcet"] --> CROWD
  A10["MA4.10 Cascades"] --> CROWD
  A8["MA4.8 Backdoor and do-calculus"] --> INF["What the evidence licenses"]
  A9["MA4.9 Two-error threshold"] --> INF
  A11["MA4.11 Proper scoring"] --> CAL["Honest confidence"]
  A12["MA4.12 Data processing inequality"] --> RELAY["Handoffs never add truth"]
```

## MA4.1 Value of information is not additive

**E1 EVPI and EVSI.** v1 MA.8 defines VOI. With actions a, state θ, observation y and utility U, the expected value of perfect and of sample information are:

```latex
\mathrm{EVPI} = \mathbb{E}_{\theta}\Big[\max_a U(a,\theta)\Big] - \max_a \mathbb{E}_{\theta}\,U(a,\theta) \;\ge\; 0,
\qquad
\mathrm{EVSI}(y) = \mathbb{E}_{y}\Big[\max_a \mathbb{E}[U(a,\theta)\mid y]\Big] - \max_a \mathbb{E}\,U(a,\theta)
```

Non-negativity is Jensen’s inequality: the maximum is convex, so the expected maximum is at least the maximum of expectations. EVSI ≤ EVPI because y is a garbling of θ: by the tower rule, E\_y\[max\_a E\[U | y\]\] ≤ E\_y\[E\[max\_a U | y\]\] = E\_θ\[max\_a U\]. More generally, the value of an observation is a convex function of the posterior it induces, which is the content of Blackwell’s ordering of experiments.

**E2 Joint value of interacting facts.** Value is not submodular. Let θ = X xor Y with X and Y fair independent bits, and the agent must guess θ, scoring 1 if right. Alone, X tells nothing about θ, and neither does Y:

```latex
\mathrm{VOI}(X) = \mathrm{VOI}(Y) = 0,
\qquad
\mathrm{VOI}(X,Y) = 1 - \tfrac{1}{2} = \tfrac{1}{2} \;>\; \mathrm{VOI}(X) + \mathrm{VOI}(Y)
```

The gain from Y grows once X is known, so a greedy rule that buys the single fact with the highest myopic VOI never buys either. Diagnosis (two symptoms that matter only together), security (two log lines innocent alone) and debugging (two interacting settings) have this shape (DC4-173, Part III).

## MA4.2 When to leave a source: the marginal value theorem

**E3 Marginal value theorem.** Charnov’s marginal value theorem (1976) treats each source as a patch. Staying t in a patch yields cumulative value g(t), concave as the easy finds run out; moving to a new source costs switching time τ. The long-run rate and its maximum are:

```latex
R(t) = \frac{g(t)}{\tau + t},
\qquad
R'(t^{*}) = 0 \;\Longleftrightarrow\; g'(t^{*}) = \frac{g(t^{*})}{\tau + t^{*}} = R^{*}
```

Leave when the marginal yield of the current source falls to the best average rate achievable across sources. Two corollaries follow: a larger τ (an expensive switch, such as a new expert or a gated database) means staying longer; a richer environment (higher R\*) means leaving sooner. g is measured in VOI-weighted load-bearing facts, not in documents read, or the agent forages for volume (DC4-174).

## MA4.3 Dependent evidence and the effective number of sources

**E4 Effective number of sources.** Let n estimates each have variance σ² and pairwise correlation ρ. The variance of their mean, and the equivalent count of independent sources, are:

```latex
\mathrm{Var}(\bar x) = \frac{\sigma^2}{n^2}\Big(n + n(n-1)\rho\Big) = \frac{\sigma^2}{n}\big(1 + (n-1)\rho\big) \equiv \frac{\sigma^2}{n_{\mathrm{eff}}},
\qquad
n_{\mathrm{eff}} = \frac{n}{1 + (n-1)\rho} \;\xrightarrow[n\to\infty]{}\; \frac{1}{\rho}
```

**E5 Pooled discriminability.** For likelihood ratios: if the n log-LR items are jointly Gaussian with common mean shift μ between hypotheses and covariance Σ = σ²((1 − ρ)I + ρ11ᵀ), the optimal combined discriminant is 1ᵀΣ⁻¹x, and by Sherman–Morrison 1ᵀΣ⁻¹1 = n / (σ²(1 + (n − 1)ρ)). The pooled discriminability is therefore n\_eff times that of one item:

```latex
d'^{\,2}_{\mathrm{pooled}} = \mu^{2}\,\mathbf{1}^{\top}\Sigma^{-1}\mathbf{1} = n_{\mathrm{eff}}\, d'^{\,2}_{1},
\qquad
\ln \mathrm{LR}_{\mathrm{pooled}} \approx \frac{n_{\mathrm{eff}}}{n}\sum_{i=1}^{n} \ln \mathrm{LR}_i
```

At the default `dc4.source_corr_default` of 0.5, no number of sources is worth more than two independent ones. This is DC4-INV-02 in arithmetic, and why citation laundering works: one source becomes apparent many (DC4-175, Part IV).

## MA4.4 Beta reputation and expert weight

**E6 Beta reputation.** An expert’s reliability r in one domain has prior `dc4.expert_prior` Beta(α0, β0). After s correct and f incorrect resolved claims, conjugacy gives:

```latex
r \mid s,f \sim \mathrm{Beta}(\alpha_0 + s,\ \beta_0 + f),
\qquad
\mathbb{E}[r] = \frac{\alpha_0 + s}{\alpha_0+\beta_0+s+f},
\qquad
\mathrm{LR}_{\mathrm{verdict}} = \frac{\mathbb{E}[r]}{1-\mathbb{E}[r]}
```

The likelihood ratio uses the posterior mean because P(verdict correct | data) = ∫ r p(r | data) dr. With 9 of 10 right under Beta(1, 1): Beta(10, 2), mean 0.833, LR 5, weight ln 5 ≈ 1.61 nats; the mean clears `dc4.expert_min_reliability` (0.7), but the 5 percent quantile is 0.64, so ten resolved claims (`dc4.expert_min_track`) still leave real doubt: the weight is reported with its interval, and a high-stakes node may use the quantile in place of the mean. Where verdicts are asymmetric, sensitivity and specificity get separate Betas and LR⁺ = sens / (1 − spec). Each domain has its own Beta: a record in cardiology says nothing about tax law, and pooling domains is the halo error in arithmetic form (DC4-176, Part VIII).

## MA4.5 Diversity prediction: crowds fix noise, not shared bias

**E7 Diversity prediction.** For estimates s\_i of θ with crowd mean c, write s\_i − θ = (s\_i − c) + (c − θ), square, and average over i. The cross term vanishes because the deviations from c sum to zero:

```latex
(c-\theta)^2 \;=\; \frac{1}{n}\sum_{i}(s_i-\theta)^2 \;-\; \frac{1}{n}\sum_{i}(s_i-c)^2
```

**E8 Shared-bias floor.** Crowd error equals average error minus diversity (the equal-weight case of v3 MA3.9). The identity hides where diversity comes from. Model each error as shared bias b plus noise with variance σ² and pairwise correlation ρ:

```latex
\mathbb{E}\big[(c-\theta)^2\big] \;=\; b^{2} + \sigma^{2}\Big(\rho + \frac{1-\rho}{n}\Big) \;\xrightarrow[n\to\infty]{}\; b^{2} + \rho\,\sigma^{2}
```

Averaging removes only the independent part of the noise. The shared bias b, which is exactly the consensus error of Part X, survives any crowd size. Hong and Page’s “diversity trumps ability” result rests on strong conditions that have been disputed; v4 uses only the identity and this floor (DC4-177, Part IX).

## MA4.6 Condorcet with correlated voters

**E9 Independent Condorcet bound.** With n independent voters each right with probability p > 1/2, Hoeffding’s inequality (v2 MA2.7) bounds the majority’s error:

```latex
\Pr(\text{majority wrong}) \;\le\; \exp\!\Big(-2n\big(p-\tfrac12\big)^{2}\Big)
```

**E10 Correlated Condorcet limit.** Now let voters share a latent competence: p\_latent \~ Beta(a, b) with mean p, and given p\_latent votes are independent. Pairwise vote correlation is ρ = 1 / (a + b + 1). By the law of large numbers the share of correct votes converges to p\_latent, so:

```latex
\lim_{n\to\infty}\Pr(\text{majority right}) \;=\; \Pr\big(p_{\mathrm{latent}} > \tfrac12\big) \;=\; 1 - I_{1/2}(a,b),
\qquad a = p\Big(\frac{1}{\rho}-1\Big),\ \ b = (1-p)\Big(\frac{1}{\rho}-1\Big)
```

where I is the regularised incomplete beta function. At p = 0.7, independent voters give 0.95 with n = 15, but at ρ = 0.2 the limit with infinitely many voters is 0.82, and at ρ = 0.1 it is 0.90. At p = 0.45 and ρ = 0.2 the limit is 0.41, while 101 independent voters would give 0.16: correlation hurts the majority when it is competent and cushions it when it is not, and in both cases the vote stops learning from extra voters. Same-model agents have high ρ by construction (DC4-177).

## MA4.7 Log-odds pooling and extremising

**E11 Log-odds pooling.** k experts share a prior π0 and hold conditionally independent private evidence e\_i, each reporting p\_i = P(H | e\_i). Bayes’ rule in log-odds gives the exact pooled posterior:

```latex
\mathrm{logit}\,P(H\mid e_1,\dots,e_k) \;=\; \mathrm{logit}\,\pi_0 + \sum_{i=1}^{k}\big(\mathrm{logit}\,p_i - \mathrm{logit}\,\pi_0\big)
```

Three independent experts at 0.8 from π0 = 0.5 pool to logit 3 ln 4, or 0.985; the arithmetic mean, 0.8, discards two-thirds of the evidence. Had they seen the same evidence, 0.8 would be right. Writing the general pool as logit p̂ = logit π0 + a · mean\_i(logit p\_i − logit π0), the exponent a runs from 1 (fully shared evidence) to k (fully independent), and by MA4.3 the natural estimate is a ≈ n\_eff. That is why `dc4.extremize_a` defaults to 1 and is raised only when the evidence overlap is estimated and validation on resolved questions agrees, as the forecasting-tournament literature found. Logarithmic pooling is also externally Bayesian (pooling then updating equals updating then pooling, Genest and Zidek), which linear pooling is not (DC4-178).

## MA4.8 Backdoor adjustment and the do-calculus

**E12 Truncated factorisation and backdoor.** In a causal model with graph G, an intervention do(x) deletes the mechanism of X and keeps every other factor (the truncated factorisation):

```latex
P(v \mid do(x)) \;=\; \prod_{i:\,V_i \notin X} P(v_i \mid pa_i)\Big|_{X=x},
\qquad
P(y \mid do(x)) = \sum_{z} P(y \mid x,z)\,P(z)
```

**E13 Rules of the do-calculus.** The second form holds when Z meets the backdoor criterion: no element of Z descends from X, and Z blocks every path from X to Y that starts with an arrow into X. For the graph Z → X, Z → Y, X → Y it follows in one line from the truncated factorisation, and comparing it with P(y | x) = Σ\_z P(y | x, z) P(z | x) shows the whole confounding bias lives in the difference between P(z) and P(z | x). Pearl’s three rules generalise this. With G with arrows into X removed written G\_X̄, and with arrows out of Z removed G\_Z̲:

```latex
\begin{aligned}
&\text{R1: } P(y\mid do(x),z,w) = P(y\mid do(x),w) &&\text{if } (Y \perp Z \mid X,W)_{G_{\overline{X}}}\\
&\text{R2: } P(y\mid do(x),do(z),w) = P(y\mid do(x),z,w) &&\text{if } (Y \perp Z \mid X,W)_{G_{\overline{X}\underline{Z}}}\\
&\text{R3: } P(y\mid do(x),do(z),w) = P(y\mid do(x),w) &&\text{if } (Y \perp Z \mid X,W)_{G_{\overline{X}\,\overline{Z(W)}}}
\end{aligned}
```

where Z(W) is the set of Z-nodes that are not ancestors of any W-node in G\_X̄. The rules are complete (Shpitser and Pearl; Huang and Valtorta, 2006): if they cannot remove every do, the effect is not identifiable from observational data, and the agent must say so or run an experiment. Part VI’s rules govern use.

## MA4.9 Two-error thresholds from losses

**E14 Bayes decision cutoff.** For hypotheses H1 and H0 with prior π = P(H1), loss L\_FA for accepting H1 falsely and L\_miss for rejecting it falsely, the expected loss of accepting given data x is L\_FA P(H0 | x), of rejecting L\_miss P(H1 | x). Accept when the second exceeds the first:

```latex
\frac{P(x\mid H_1)}{P(x\mid H_0)} \;\ge\; k^{*} = \frac{1-\pi}{\pi}\cdot\frac{L_{FA}}{L_{\mathrm{miss}}}
\quad\Longleftrightarrow\quad
P(H_1\mid x) \;\ge\; \frac{L_{FA}}{L_{FA}+L_{\mathrm{miss}}}
```

By the Neyman–Pearson lemma the likelihood-ratio test is the most powerful at any false-alarm rate, so the only free choice is the cutoff, and losses and prior fix it. A convention such as p below 0.05 is someone else’s loss ratio for another problem. Part X E1 (accept for testing) and Part XI E5 (act) are this result with the losses of those decisions (DC4-179).

## MA4.10 Information cascades

**E15 Cascade probabilities.** Following Bikhchandani, Hirshleifer and Welch (1992): agents act in sequence on a binary state, each with a private signal of accuracy q > 1/2 worth ℓ = ln(q / (1 − q)) in log-odds, and each sees earlier actions only. Ties are broken here by the agent’s own signal. An action that reveals its signal carries weight ℓ. Once one action leads by two, the public log-odds 2ℓ exceed any single private signal, so every later agent imitates and reveals nothing:

```latex
\Pr(\text{no cascade after } 2m \text{ agents}) = \big(2q(1-q)\big)^{m},
\qquad
\Pr(\text{wrong cascade}) = \frac{(1-q)^{2}}{q^{2}+(1-q)^{2}}
```

The second follows because each pair of agents starts a right cascade with probability q², a wrong one with (1 − q)², and resets otherwise. At q = 0.6 the whole sequence locks onto the wrong answer 31 percent of the time; at q = 0.7, 16 percent; and no later evidence enters, because later private signals are never revealed. The cure is structural: agents share their signals (log-odds with provenance), not their verdicts, so evidence accumulates instead of freezing, and judgments are formed before seeing others’ (DC4-INV-11, DC4-180).

```mermaid
stateDiagram-v2
  [*] --> Balanced
  Balanced --> LeadOne: action follows own signal
  LeadOne --> Balanced: next action differs
  LeadOne --> Cascade: next action agrees, lead of two
  Cascade --> Cascade: later agents imitate, signals hidden
  Cascade --> Balanced: public release of private signals
```

## MA4.11 Proper scoring rules

**E16 Savage characterisation.** A score S(p, ω) for forecast p and outcome ω is strictly proper when the forecaster maximises expected score only by reporting its true belief q. Savage’s characterisation, in the form of Gneiting and Raftery, is that S is proper exactly when, for a convex G:

```latex
S(p,\omega) = G(p) + \big\langle \nabla G(p),\ \delta_\omega - p \big\rangle,
\qquad
\mathbb{E}_{\omega\sim q}\,S(p,\omega) = G(p) + \langle\nabla G(p),\, q-p\rangle \;\le\; G(q)
```

The inequality is the supporting-tangent property of convex G. G(p) = Σ p\_i ln p\_i gives the log score ln p\_ω; G(p) = Σ p\_i² − 1 gives the Brier score of v1 MA.9 up to sign. For more than two outcomes, the log score is the only proper score that depends on the probability given to the realised outcome alone (locality, Bernardo 1979). The linear score S = p\_ω is improper: its expected value Σ q\_i p\_i is maximised by putting all mass on the most likely outcome, so it trains overconfidence. Selecting or rewarding agents with an improper score teaches them to lie about their confidence (DC4-181, Part VII).

## MA4.12 Relaying cannot add information about the truth

**E17 Data processing inequality.** Let truth T, a first agent’s knowledge X and a relay’s output Y form a Markov chain T → X → Y: the relay sees T only through X. Expand I(T; X, Y) by the chain rule both ways:

```latex
I(T;X) + I(T;Y\mid X) \;=\; I(T;X,Y) \;=\; I(T;Y) + I(T;X\mid Y),
\qquad
I(T;Y\mid X) = 0 \;\Rightarrow\; I(T;Y) \le I(T;X)
```

**E18 Relay decay.** Equality holds only when Y is a sufficient statistic of X for T. Along a chain of k handoffs, information about the truth is non-increasing. For binary claims passed through hops that each flip with probability ε, the end-to-end flip rate and remaining capacity (v3 IX.1) are:

```latex
\varepsilon_k = \frac{1 - (1-2\varepsilon)^{k}}{2},
\qquad
C_k = 1 - H_2(\varepsilon_k) \;\xrightarrow[k\to\infty]{}\; 0
```

At ε = 0.05, five hops give ε\_5 ≈ 0.20 and capacity falls from 0.71 to about 0.27 bits. This is v1 IX.6’s telephone game as a theorem. A summary, a consensus statement or a relay may be more confident than its source only by error; the only way to gain information is to go back to T or to a fresh observation of it (DC4-INV-01, DC4-182).

## MA4.13 Rules

| ID | Rule | Level | Mode | Check |
| --- | --- | --- | --- | --- |
| DC4-173 | Where facts may interact, acquisition evaluates VOI of pairs before declaring any fact worthless; myopic VOI alone never drops a fact whose value could be joint (MA4.1) | 3 | MUST | R |
| DC4-174 | A source is left when its marginal VOI-weighted yield falls to the node’s best average rate across sources; both rates are recorded (MA4.2) | 4 | MUST | R |
| DC4-175 | Every pooling of evidence or estimates reports n alongside n\_eff, with ρ estimated or set to `dc4.source_corr_default`, and scales pooled log-likelihood ratios by n\_eff/n (MA4.3) | 1 | MUST | R |
| DC4-176 | Expert weights come from domain-specific Beta posteriors; a verdict carries weight only when the expert has at least `dc4.expert_min_track` resolved claims in the domain and posterior mean reliability at least `dc4.expert_min_reliability` (MA4.4) | 2 | MUST | R |
| DC4-177 | A crowd or vote reports average error, diversity and estimated error correlation, and its accuracy claim never exceeds the shared-bias floor of MA4.5 or the correlated limit of MA4.6; above `dc4.min_crowd_independence` it is not called a crowd judgment | 2 | MUST | V |
| DC4-178 | Probabilities are pooled in log-odds relative to a recorded common prior; `dc4.extremize_a` exceeds 1 only when estimated n\_eff and resolved-question validation support it (MA4.7) | 2 | MUST | R |
| DC4-179 | Test and decision thresholds are derived from recorded priors, losses and error rates (MA4.9); a conventional significance level alone is never the justification | 2 | MUST | R |
| DC4-180 | Agents in sequence share private signals as log-odds with provenance, not verdicts alone; a sequence where later agents saw only verdicts is checked for a cascade and re-elicited independently (MA4.10) | 2 | MUST | R |
| DC4-181 | Forecasts and confidences are scored only by strictly proper rules; an improper score never rewards, ranks or selects agents (MA4.11) | 2 | MUST | V |
| DC4-182 | No relay, summary or handoff states more confidence about the truth than its source supports; a load-bearing fact that passed through more than one relay is re-acquired from its primary source before a critical decision (MA4.12) | 1 | MUST | V |
