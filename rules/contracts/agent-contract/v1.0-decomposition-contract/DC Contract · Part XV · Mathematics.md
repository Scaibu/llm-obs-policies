# DC Contract · Part XV · Mathematics

Dec 17, 2026 · @Chief

This part gives the quantities an agent computes when it decides whether to split, how wide and how deep, how to spend its budget, how many checks to run, and how far to trust a result. Each section states a model, its key equation, and what the agent does with the number. The models are deliberately simple: they are for choosing, not for publishing. Labels are MA.n. Rule IDs are DC-135 to DC-139. Every constant in these equations that is a limit is a parameter of Y.9.

## MA.0 Where the numbers go

```mermaid
flowchart LR
  MA2[MA.2 gain of a split] --> Split{Split or stop}
  MA3[MA.3 coverage] --> Split
  MA5[MA.5 speedup] --> Width[How wide, how parallel]
  MA6[MA.6 budget] --> Width
  MA4[MA.4 agreement and weakest link] --> Ver[How many checks]
  MA9[MA.9 calibration] --> Ver
  MA8[MA.8 value of information] --> Look[Test an assumption first or act]
  MA7[MA.7 estimate error] --> Replan[Replan trigger]
  MA10[MA.10 parameter table] --> All[Every limit used above]
```

## MA.1 The search model

A problem with s independent binary design choices has 2^s candidate solutions. A solver that must examine candidates to find one that passes spends effort proportional to the size of the space it searches. This is the model behind every gain estimate here. It is pessimistic for problems with structure an agent can exploit, and that is fine: the gain from a split is the ratio of two such estimates, and the pessimism cancels.

```latex
|\mathcal{S}(P)| = 2^{s}, \qquad \mathrm{effort}(P) \propto |\mathcal{S}(P)|
```

## MA.2 The gain of a split

Cutting P into n parts that each hold s/n of the choices, with k choices left coupled across the seam, gives:

```latex
\mathrm{effort}_{\text{split}} \approx n\, 2^{s/n + k} + c_{\text{int}}(n) + c_{\text{merge}}(n)
```

The gain is the effort saved minus what the split costs to set up and merge:

```latex
\mathrm{Gain}(P, \sigma) = 2^{s} - n\,2^{s/n + k} - c_{\text{int}}(n) - c_{\text{merge}}(n)
```

A seam σ is used only when the gain is positive (III.3). The coupling k is the term that kills bad seams: each choice left coupled doubles every child’s search. When k approaches s/n the split saves nothing.

```latex
\mathrm{Gain} > 0 \;\Rightarrow\; k < s\Big(1 - \frac{1}{n}\Big) - \log_2 n - \log_2\!\Big(1 + \frac{c_{\text{int}} + c_{\text{merge}}}{n\,2^{s/n+k}}\Big)
```

## MA.3 Coverage as set algebra

With U the set of goal and constraint items of P and Uᵢ those owned by child i:

```latex
\text{complete: } \bigcup_{i} U_i = U, \qquad \text{exclusive: } U_i \cap U_j = \varnothing \ (i \neq j), \qquad \text{no creep: } U_i \subseteq U
```

The coverage defect is the number of items owned by nobody plus those owned twice; it must be zero before scheduling:

```latex
\delta_{\text{cov}} = \Big|U \setminus \bigcup_i U_i\Big| + \sum_{u \in U} \max\big(0, |\{i : u \in U_i\}| - 1\big) = 0
```

## MA.4 Agreement, weakest links and correlated checks

A conclusion is no stronger than its weakest premise (X.8 E2). A product of independent success probabilities falls quickly with depth: a chain of 10 steps each right with probability 0.95 is right with probability 0.60.

```latex
P(\text{chain correct}) = \prod_{i=1}^{m} p_i, \qquad 0.95^{10} \approx 0.599
```

Independent checks multiply their miss rates; correlated ones do not. If m checks each miss an error with probability q, and their misses share a common cause with probability λ, the chance all miss is:

```latex
P(\text{all miss}) = \lambda\, q + (1 - \lambda)\, q^{m}
```

As m grows this approaches λq, not zero. Two checks with the same blind spot count as one, which is why correlated children are counted once in agreement (DC-INV-09).

## MA.5 Speedup from parallel children

With total work T₁, critical-path length T∞ and p workers, a greedy schedule finishes within Brent’s bound (V.9 E4). Amdahl’s law gives the ceiling when a fraction f of the work is serial, including the merge:

```latex
T_p \le \frac{T_1 - T_\infty}{p} + T_\infty, \qquad S(p) = \frac{1}{f + (1-f)/p} \le \frac{1}{f}
```

Coordination cost per worker κ makes adding workers stop paying past an optimum:

```latex
T(p) \approx \frac{T_1}{p} + \kappa\, p \quad\Rightarrow\quad p^{*} = \sqrt{T_1/\kappa}, \qquad p_{\text{used}} = \min(p^{*}, \texttt{dc.max\_parallel})
```

## MA.6 Budget conservation

A parent’s budget covers its own reduction, decomposition, merge reserve and its children. Nothing is created by splitting:

```latex
B_P = b_{\text{reduce}} + b_{\text{decompose}} + \rho\, B_P + \sum_{i=1}^{n} B_i + b_{\text{slack}}, \qquad b_{\text{slack}} \ge 0
```

Children on the critical path get budget first. A child’s budget is its estimate inflated by the planning error of MA.7, so that the expected number of overruns stays small:

```latex
B_i = \hat c_{i,50}\; e^{z_{\alpha}\, \sigma}, \qquad z_{0.9} = 1.2816
```

## MA.7 Estimate error and the replan trigger

Estimates are biased and noisy. If the log ratio of actual to estimated cost over past nodes has mean β and spread σ, an estimate is corrected before use, and the agent replans when actual spend passes the corrected estimate by the replan factor:

```latex
\ln\frac{c_{\text{actual}}}{\hat c} \sim \mathcal{N}(\beta, \sigma^2), \qquad \hat c_{\text{corrected}} = \hat c\, e^{\beta}, \qquad \text{replan if } c_{\text{spent}} > \texttt{dc.replan\_factor} \cdot \hat c_{\text{corrected}}
```

The correction factor is learned from the agent’s own history (VIII.8 E7, DT-14).

## MA.8 Value of information

Before acting on an assumption, the agent asks whether testing it first is worth the test’s cost. With actions x, states θ and utility U:

```latex
\mathrm{VOI} = \mathbb{E}_{y}\Big[\max_{x} \mathbb{E}[U(x,\theta) \mid y]\Big] - \max_{x} \mathbb{E}[U(x,\theta)], \qquad \text{test first} \iff \mathrm{VOI} > c_{\text{test}}
```

VOI is zero for an assumption that would not change the action (X.8 E8), so only load-bearing assumptions are worth testing.

## MA.9 Calibration

An agent’s stated confidence is a number it must earn. Over its record, the Brier score and its decomposition into reliability, resolution and uncertainty say whether its confidences mean anything:

```latex
\mathrm{BS} = \frac{1}{N}\sum_{i}(p_i - o_i)^2 = \underbrace{\frac{1}{N}\sum_b n_b(\bar p_b - \bar o_b)^2}_{\text{reliability}} - \underbrace{\frac{1}{N}\sum_b n_b(\bar o_b - \bar o)^2}_{\text{resolution}} + \underbrace{\bar o(1-\bar o)}_{\text{uncertainty}}
```

An agent whose reliability term in any band exceeds dc.calibration\_tolerance squared states ranges, not point confidences, until it is back in tolerance.

## MA.10 Admissible parameters

Each parameter’s range in Y.9 is chosen so that the guarantees of this contract still hold.

| Parameter | Why the range is bounded |
| --- | --- |
| dc.min\_children = 2 | A split into one child is a rename, not a decomposition. |
| dc.max\_children ≤ 12 | Merge and interface cost grow with n; MA.2 shows the gain falls past the optimum width (III.8 E4). |
| dc.max\_depth ≤ 8 | Tree size grows as b^k; at b = 7 and k = 5 there are already 16,807 leaves (III.8 E7). |
| dc.max\_backtracks, dc.max\_retries finite | Needed for termination (MM.2). |
| dc.merge\_reserve\_fraction ≥ 0.05 | A merge with no budget fails as F9. |
| dc.reduction\_budget\_fraction ≤ 0.30 | Past that, reduction displaces solving. |
| dc.max\_delegation\_depth ≤ 4 | Fidelity of a brief falls as f^h (IX.9 E2). |
| dc.replan\_factor ≥ 1.2 | Smaller values replan on noise alone. |
| dc.calibration\_tolerance ≤ 0.20 | Wider bands make stated confidence meaningless. |

## MA.11 Diagrams and critical equations

**How gain moves with width and coupling.**

```mermaid
flowchart TD
  S[s choices in P] --> N{Choose width n}
  N --> K{Coupling k across the seam}
  K -- k small --> G1[Gain large: split]
  K -- k near s over n --> G0[Gain near zero: look for another seam]
  K -- k larger --> GN[Gain negative: do not split, treat as indivisible, DE-05]
```

**E1 Optimal width.** Ignoring coupling, with interface cost growing linearly as a n and the child effort n 2^(s/n):

```latex
\frac{d}{dn}\Big(n\,2^{s/n} + a\,n\Big) = 2^{s/n}\Big(1 - \frac{s \ln 2}{n}\Big) + a = 0
```

The root n\* is the width used before dc.max\_children caps it.

**E2 Expected rework.** With a probability e that a child’s result is wrong and rework cost w:

```latex
\mathbb{E}[\mathrm{rework}] = \sum_i e_i\, w_i\, (1 + |\mathrm{taint}(i)|)
```

The taint term is why early verification of producers on the critical path pays most.

**E3 The rule of three.** After n trials with no failure, the 95% upper bound on the failure rate is about 3/n. A test suite that never failed on 30 inputs bounds the failure rate only at 10%.

```latex
(1 - q)^{n} = 0.05 \;\Rightarrow\; q_{95} = 1 - 0.05^{1/n} \approx \frac{3}{n}
```

## MA.12 Rules

| ID | Rule | Level | Mode | Check |
| --- | --- | --- | --- | --- |
| DC-135 | A split’s record states its estimated gain with the inputs used (s, n, k and the interface and merge costs), and the split is made only when the gain is positive. | 3 | MUST | R |
| DC-136 | Coverage defect is zero before any child is scheduled (MA.3). | 2 | MUST | V |
| DC-137 | Checks that share a likely cause of error are counted as one when the agent states how many independent checks support a claim (MA.4). | 2 | MUST | A |
| DC-138 | Budgets obey conservation (MA.6) and estimates are corrected by the agent’s measured bias before they are used (MA.7). | 3 | MUST | R, A |
| DC-139 | A stated confidence is backed by the agent’s calibration record; when that record is out of tolerance, the agent states a range instead (MA.9). | 3 | MUST | A |
