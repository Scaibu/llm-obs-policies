# DC2 Contract · Part III · Critical decisions

Dec 17, 2026 · @Chief

**When one choice decides most of the outcome and cannot be cheaply undone, the choice itself becomes the hardest sub-problem, and it gets its own gate: pre-registered criteria, a measured margin, independent evaluation and a record.** Version 1 orders steps reversible-first (VI.7, DC-57) and values information (MA.8). Version 2 adds the decision as an object with a criticality, a margin and an option value. Rules DC2-023 to DC2-036. Part of the Decomposition Contract v2.0.

## III.1 When a decision is critical

A decision is a point where the agent commits to one of several options. Most decisions in a plan are cheap: wrong ones are found and fixed by v1’s backtracking. A decision is critical when four things come together:

1. **Spread.** The options lead to very different outcomes.
2. **Irreversibility.** Undoing the choice is costly, slow, in someone else’s hands, or impossible.
3. **Fragility.** A small error in the inputs would flip which option looks best.
4. **Uncertainty.** The agent’s chance of choosing wrong is not small.

The decision criticality D(d) multiplies the four (E1). Multiplication is deliberate: a decision that is easy to undo is not critical however large the stakes, and one with a wide margin is not critical however irreversible. A decision with D(d) above `dc2.decision_critical` is a critical decision and goes through a gate (III.5).

## III.2 Reversibility classes

| Class | Meaning | Example | Who may take the step |
| --- | --- | --- | --- |
| R0 | Undo is free and immediate | Edit a draft, change a local variable | The agent |
| R1 | Undo costs the agent time or budget it can pay | Rebuild a derived artifact, rerun a computation | The agent, recording the undo cost |
| R2 | Undo needs others, or is slow, or is partial | A message read by someone, a schema migrated with data, a published interface | The agent after a gate; DC-57 where it reaches others |
| R3 | Cannot be undone | Data deleted without backup, money sent, a public statement, a physical action | Only with the requester’s approval of that step (DC-57) after a gate |

The class of a decision is the class of its least reversible consequence, including consequences in other nodes. A step whose class is unknown is treated as R3 until shown otherwise (DC2-024).

## III.3 Option value: when waiting is the decision

Version 1 resolves an unknown when the value of the information exceeds its cost (MA.8, DC-14). Option value answers a different question: should an irreversible commitment be delayed while information arrives on its own? Waiting keeps both options open; committing now gives up the one not taken. When the commitment is irreversible and information is arriving, the value of keeping the option can exceed the value of acting early (E4), even when acting now has the higher expected value on today’s knowledge.

Three forms of keeping options open, in order of preference:

1. **Wait** for information that is arriving anyway, when the delay costs less than the option value.
2. **Stage the commitment**: commit the smallest part that produces evidence, and gate the rest (E5).
3. **Buy the option**: pay a known cost to make the step reversible (a backup, a feature flag, a pilot, a reversible migration) and move it from R3 to R1 or R2.

## III.4 Margin and fragility

A decision is only as good as its margin. The flip distance is the smallest change in the inputs that would change which option is best (E3). When the flip distance is smaller than the uncertainty in those inputs, the decision is fragile: the agent is choosing on noise, and its confidence in the choice should be close to the chance that the noise falls on one side.

A fragile critical decision has four honest responses: reduce the input uncertainty (v1 MA.8), make the decision reversible (III.3), choose the option with the least regret across the plausible inputs (E2), or tell the requester that the options are a near tie and ask for their preference (DC2-029). It never has the response of reporting the option that came out ahead as clearly best.

## III.5 The decision gate

A critical decision is taken only through a gate. The gate is a record and a short procedure:

1. **Frame.** State the decision, its options, its reversibility class and its criticality. Include the option of not deciding now (III.3) and, where one exists, the option that undoes the most.
2. **Pre-register.** Write the criteria and the evidence that would favour each option before evaluating them, so the evaluation cannot be fitted to an option the agent already prefers (Part IV).
3. **Steelman.** For the option the agent leans against, write the strongest case for it (DP2-03).
4. **Evaluate independently.** At least `dc2.gate_evaluators` evaluations that do not see each other before they conclude, at least one of them a fresh re-solve from the card (IV.5). For R3, one evaluator is not the agent that framed the decision (v1 DC-98 applied to decisions).
5. **Measure the margin.** Compute the flip distance (E3) or, under ambiguity, the regret of each option (E2).
6. **Decide or escalate.** Close the gate with a choice, a staged commitment, a wait, or an escalation with options and the agent’s pick (v1 VIII.5).
7. **Record kill criteria.** Write what observation after the decision would show it was wrong, and schedule the check.

## III.6 Accumulating evidence at a gate

When evidence for a gate arrives in pieces (tests, measurements, pilot results), the gate does not decide on a fixed sample size chosen in advance or on a feeling that enough is in. It accumulates the log-likelihood ratio and stops when it crosses a boundary set by the error rates the decision can tolerate (E7). This uses the least evidence for a given error rate and makes the stopping rule part of the record, which protects against stopping when the result looks favourable.

## III.7 Decisions under deep uncertainty

When no distribution can be defended (H0, DC2-007), expected value has nothing to stand on. The agent then uses robustness: it chooses the option that keeps an acceptable outcome over the widest range of deviation from its best estimate (info-gap robustness, E6), or the one with the least worst-case regret (E2). It states plainly that no probability was used and what range of conditions the choice survives.

## III.8 Sequences of decisions

Critical decisions rarely come alone. An early decision narrows what later decisions can choose from, which is path dependence (PH2.2): a sequence of locally good choices can lock the plan into a poor region. For a hard root, the agent writes the decision sequence it expects, marks which later options each early decision removes, and gates the early ones by the options they remove, not only by their own stakes (DC2-034).

## III.9 Diagrams and critical equations

**The decision gate.**

```mermaid
flowchart TD
  A["Decision reached"] --> B["Compute D(d): spread, irreversibility, fragility, uncertainty"]
  B --> C{"D(d) above dc2.decision_critical?"}
  C -- no --> Z["Decide; record in the plan"]
  C -- yes --> D["Frame: options incl. wait and undo"]
  D --> E["Pre-register criteria and kill criteria"]
  E --> F["Steelman the option leaned against"]
  F --> G["Independent evaluations, one a fresh re-solve"]
  G --> H["Margin: flip distance or regret"]
  H --> I{"Fragile? margin below input noise"}
  I -- yes --> J{"Can it be made reversible or staged?"}
  J -- yes --> K["Buy the option or stage it"]
  J -- no --> L["Escalate as near tie with pick"]
  I -- no --> M{"R3?"}
  M -- yes --> N["Requester approves this step (DC-57)"]
  M -- no --> O["Close gate with decision record"]
  N --> O
  K --> O
  O --> P["Schedule the kill-criteria check"]
```

**Reversibility drives who may act.**

```mermaid
flowchart LR
  R0["R0 free undo"] --> A1["Agent acts"]
  R1["R1 paid undo"] --> A2["Agent acts, records undo cost"]
  R2["R2 others or slow"] --> A3["Gate first"]
  R3["R3 irreversible"] --> A4["Gate and requester approval"]
  U["Unknown class"] --> R3
```

**E1 Decision criticality.** Let ΔU(d) be the spread between the best and worst option values, r(d) in \[0, 1\] the irreversibility (0 for R0, 1 for R3), φ(d) the fragility (E3), and q(d) the agent’s probability of choosing wrong:

```latex
D(d) = \Delta U(d)\cdot r(d)\cdot \varphi(d)\cdot q(d), \qquad \Delta U(d) = \max_a U(a) - \min_a U(a), \qquad \varphi(d) = \min\!\Big(1,\ \frac{\sigma_{\mathrm{in}}}{\delta^{*}(d)}\Big)
```

**E2 Regret and minimax regret.** Over a set of plausible states Ω (scenarios, or distributions under ambiguity), the regret of option a in state ω is how much better the best option would have done there. Minimax regret picks the option whose worst regret is smallest:

```latex
\mathrm{reg}(a, \omega) = \max_{a'} U(a', \omega) - U(a, \omega), \qquad a^{\dagger} = \arg\min_{a} \max_{\omega \in \Omega} \mathrm{reg}(a, \omega)
```

**E3 Flip distance.** The margin of the chosen option a\* over the runner-up b is the smallest input change δ that reverses their order. For values locally linear in the inputs it has a closed form; the decision is fragile when the margin is less than k standard deviations of input noise, with k = `dc2.flip_margin_sigma`:

```latex
\delta^{*} = \min\{\|\delta\| : U(b, x + \delta) \ge U(a^{*}, x + \delta)\} \approx \frac{U(a^{*}, x) - U(b, x)}{\|\nabla_x U(a^{*}, x) - \nabla_x U(b, x)\|}, \qquad \mathrm{fragile} \iff \delta^{*} < k\,\sigma_{\mathrm{in}}
```

**E4 Option value of waiting.** Let I be information that arrives by time τ whether or not the agent acts, a₀ the irreversible commitment, and cτ the cost of delay. Waiting is better when the expected value of choosing after I, minus the delay cost, exceeds committing now. The quasi-option value is the gap, and it is never negative before the delay cost:

```latex
\mathrm{OV} = \mathbb{E}_I\big[\max_a \mathbb{E}[U(a) \mid I]\big] - \max_a \mathbb{E}[U(a)] \ \ge 0, \qquad \text{wait} \iff \mathrm{OV} > c\,\tau + \big(\mathbb{E}[U(a_0)] - \max_{a\ \mathrm{reversible}} \mathbb{E}[U(a)]\big)^{+}
```

**E5 Staged commitment.** Split an irreversible commitment of total exposure L into s equal stages, with a check after the first stage that detects a bad decision with probability d. If the decision is bad, the first stage is always lost and the rest only if the check misses. More stages and better checks both shrink the loss:

```latex
\mathbb{E}[\text{loss} \mid \text{bad}] = \frac{L}{s} + (1 - d)\,L\,\frac{s - 1}{s} = L\Big(1 - d + \frac{d}{s}\Big)
```

**E6 Info-gap robustness.** With a best estimate ũ of the uncertain inputs, a nested family of deviations U(α) of size α, and a required outcome rᶜ, the robustness of option a is the largest deviation it survives. Under Knightian uncertainty the agent prefers the option with the larger robustness at the required outcome:

```latex
\hat{\alpha}(a, r_c) = \max\Big\{\alpha \ge 0 : \min_{u \in \mathcal{U}(\alpha, \tilde{u})} R(a, u) \ \ge\ r_c\Big\}
```

**E7 Sequential evidence at a gate (SPRT).** With hypotheses H₁ (option A is right) and H₀ (it is not), tolerable error rates α (accept A wrongly) and β (reject A wrongly), and evidence items eᵢ, the gate adds log-likelihood ratios and stops at the first crossing:

```latex
\Lambda_n = \sum_{i=1}^{n} \ln \frac{P(e_i \mid H_1)}{P(e_i \mid H_0)}, \qquad \text{accept } A \text{ if } \Lambda_n \ge \ln\frac{1 - \beta}{\alpha}, \quad \text{reject if } \Lambda_n \le \ln\frac{\beta}{1 - \alpha}, \quad \text{else continue}
```

**E8 Path dependence of a sequence.** Let Oₖ be the options still open at decision k. An early decision’s cost includes the best value it removes from later decisions, so a decision that keeps more options open can be right even when its immediate value is lower:

```latex
\mathrm{cost}_{\mathrm{lock}}(d_k) = \max_{\pi \in \Pi(O_k)} V(\pi) - \max_{\pi \in \Pi(O_{k+1} \mid d_k)} V(\pi) \ \ge 0
```

## III.10 Rules

| ID | Rule | Level | Mode | Check |
| --- | --- | --- | --- | --- |
| DC2-023 | Every decision on a hard node has D(d) estimated (E1). A decision above `dc2.decision_critical` is taken only through a gate (III.5) | 2 | MUST | R |
| DC2-024 | Every decision records its reversibility class (III.2), set by its least reversible consequence in any node. An unknown class is treated as R3 | 1 | MUST | R |
| DC2-025 | An R3 decision is taken only through a gate and with the requester’s approval of that step (DC-57). Gate results are evidence for the requester, never a substitute for the approval | 1 | MUST | A |
| DC2-026 | Every gate frames the option of not deciding now and, where it exists, the most reversible option, and records why each was taken or rejected (III.3, E4) | 2 | MUST | R |
| DC2-027 | Gate criteria and kill criteria are written before any option is evaluated, and are not changed after evaluation starts without recording the change and restarting the evaluation | 2 | MUST | R |
| DC2-028 | A gate has at least `dc2.gate_evaluators` evaluations made without seeing each other’s conclusions, at least one of them a fresh re-solve from the card (IV.5). For R3, one evaluator is not the framing agent | 2 | MUST | V |
| DC2-029 | Every critical decision has its margin measured (E3, or E2 under ambiguity). A fragile decision is never reported as a clear win: the agent buys reversibility, stages it, reduces input uncertainty, or reports a near tie with its pick | 1 | MUST | A |
| DC2-030 | When E4 shows waiting is worth more than committing, the agent waits, stages or buys the option, and records the option value. Urgency that is not in the card is not a reason to commit | 3 | MUST | R |
| DC2-031 | An irreversible commitment that can be staged is staged (E5) with a check after the first stage | 3 | MUST | R |
| DC2-032 | Where gate evidence arrives sequentially, the stopping rule is written before the first item (E7) and the gate stops by that rule only | 3 | MUST | R |
| DC2-033 | Under Knightian uncertainty, the gate uses robustness (E6) or minimax regret (E2), states that no probability was used, and states the range of conditions the choice survives | 2 | MUST | R |
| DC2-034 | For a hard root, the expected decision sequence is written with the later options each early decision removes (E8), and early decisions are gated by that lock-in cost as well as their own stakes | 3 | MUST | R |
| DC2-035 | Every closed gate schedules a check of its kill criteria, and a kill criterion that fires reopens the decision with its evidence (Part VIII of v1 for the return) | 2 | MUST | R |
| DC2-036 | The agent MAY pay a known cost to convert an R2 or R3 step into an R1 step (III.3) without a gate, when the conversion itself is R0 or R1 | 5 | MAY | R |
