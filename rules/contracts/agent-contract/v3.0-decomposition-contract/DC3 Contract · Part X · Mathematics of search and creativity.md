# DC3 Contract · Part X · Mathematics of search and creativity

Contract version 3.0.0 · 2026-12-17

**Ten results carry most of the mathematics behind generate-and-select: they say what no search method can beat on average, how much validation a large search needs, how good the best of many will be, how to tell whether a generator still produces anything new, and why many different approaches together beat each one alone.** Equations already given in Parts I to IX are cited, not repeated. v1 MA.1 to MA.10 and v2 MA2.1 to MA2.8 hold. Rules DC3-135 to DC3-144.

```mermaid
flowchart TD
  NFL["MA3.1 No free lunch"] --> ST["Name the structure the method assumes"]
  OCC["MA3.2 Occam bound"] --> VAL["Validation size grows with search size"]
  EVT["MA3.3 Extreme values"] --> PRED["Predict best-of-n from a pilot"]
  BD["MA3.4 Birthday collisions"] --> DIV["Measure generator diversity"]
  GT["MA3.5 Good-Turing"] --> NEW["Is anything new still coming?"]
  CC["MA3.6 Coupon collector"] --> COV["Time to cover niches"]
  PER["MA3.7 Percolation"] --> REACH["Can local moves reach far?"]
  BR["MA3.8 Branching cost"] --> BUD["Budget growth"]
  AMB["MA3.9 Ambiguity decomposition"] --> ENS["Why diverse ensembles win"]
  SD["MA3.10 Seeds and replication"] --> REP["Reproducible claims"]
```

## MA3.1 No free lunch

Averaged over all possible objective functions on a finite space, every search algorithm that does not revisit points produces the same distribution of observed values after m evaluations:

```latex
\sum_{f} P\big(d_m^{y} \mid f, m, a_1\big) = \sum_{f} P\big(d_m^{y} \mid f, m, a_2\big)
```

So a method beats random search only on problems whose structure it exploits: smoothness, modularity, symmetry, low interaction. The record names that assumed structure, and the pilot checks it (DC3-135). A method chosen because it “worked last time” without the structure named has no reason to work this time.

## MA3.2 Bigger search needs bigger validation

If a search effectively considers H candidate solutions and keeps one that passes all n independent validation cases, the chance that some candidate with true failure rate above ε passes them all is at most H times (1 - ε)^n. Requiring that to be below δ:

```latex
n \ \ge\ \frac{\ln H + \ln(1/\delta)}{\varepsilon}
```

Validation must grow with the logarithm of how much was searched. A search over a million candidates (ln H ≈ 13.8) that wants failure rate below 1 percent at δ = 0.05 needs about 1,700 independent validation cases; ten cases certify almost nothing. This is the formal reason a large search needs a large held-out set (DC3-136).

## MA3.3 Extreme values: the best of n before running n

The maximum of n independent scores, suitably normalised, converges to one of three families: Gumbel (light tails, such as Gaussian), Fréchet (heavy tails) or Weibull (bounded scores). For the Gaussian case the expected maximum is close to:

```latex
\mathbb{E}\Big[\max_{i \le n} X_i\Big] \approx \mu + \sigma\Big(\sqrt{2\ln n} - \frac{\ln\ln n + \ln 4\pi}{2\sqrt{2\ln n}}\Big)
```

The agent fits the family to a pilot of scores (DC3-058) and predicts the best of the full run. If the prediction is below the satisficing level, the search will fail and the plan changes before the budget is spent (DC3-137). Under a bounded (Weibull) tail the maximum approaches a ceiling, and no amount of extra sampling passes it.

## MA3.4 Collisions reveal how diverse a generator really is

A generator that seems to produce endless variety may draw from a small effective set. If it draws T candidates uniformly from an effective set of size S\_eff, the expected number of colliding pairs (duplicates under a chosen equivalence) is:

```latex
\mathbb{E}[D] \approx \frac{T^{2}}{2 S_{\mathrm{eff}}} \qquad\Longrightarrow\qquad \hat S_{\mathrm{eff}} \approx \frac{T^{2}}{2D}
```

Ten collisions among 1,000 samples gives S\_eff about 50,000; ten among 100 gives about 500, a generator that has nearly run dry. Duplicates are counted under a semantic equivalence (same behaviour or same idea), not exact text, because surface variation hides repetition (DC3-138, BS3-11).

## MA3.5 Is anything new still coming

After T draws, let N\_1 be the number of distinct ideas seen exactly once. The Good–Turing estimate of the chance that the next draw is an idea not yet seen is:

```latex
\hat P_{\mathrm{new}} = \frac{N_1}{T}
```

When this falls below `dc3.min_new_rate`, further sampling from the same generator mostly repeats; the agent changes generator, prompt kind, representation or temperature, or stops divergence (DC3-139).

## MA3.6 Covering every niche

To see each of m equally likely niches at least once takes, on average:

```latex
\mathbb{E}[T_{\mathrm{cover}}] = m\,H_m = m\sum_{i=1}^{m}\frac{1}{i} \approx m(\ln m + 0.577)
```

With unequal niche probabilities, the rarest niche dominates: it takes about 1/p\_min draws. Covering a 100-cell behaviour grid by random generation takes at least about 520 draws, and far more when some cells are rare; targeted generation toward empty cells (V.6) is how quality-diversity search beats this.

## MA3.7 Can local moves reach far

Let each candidate have on average z viable neighbours reachable by one edit (moves per candidate times the chance a move stays viable). Viable candidates form a connected region spanning the space only when:

```latex
z = m_{\mathrm{moves}} \cdot p_{\mathrm{viable}} > 1
```

Below 1, local search is trapped in small islands, and only large jumps (recombination, transfer, restarts) reach elsewhere. Above 1, patient local search with equal-score moves (DC3-052) can travel. The agent estimates p\_viable from a pilot of random edits.

## MA3.8 Branching cost

A tree search with branching b to depth d expands about b^d nodes; iterative deepening re-expands shallow levels but costs only a factor b/(b - 1) more. Budget overruns in agent search come mostly from silent growth of b (more options per step as context grows) or d (longer plans). The budget governor watches both and projects total cost before each expansion (DC3-140).

```latex
N(b,d) = \sum_{i=0}^{d} b^{i} = \frac{b^{d+1}-1}{b-1}, \qquad \frac{N_{\mathrm{ID}}}{N} \approx \frac{b}{b-1}
```

## MA3.9 Why diverse approaches together beat each alone

For approaches f\_k averaged with weights w\_k into F, the squared error of the combination equals the weighted average error of the members minus their weighted spread around the combination (the ambiguity decomposition):

```latex
\big(F - y\big)^{2} = \sum_{k} w_k\big(f_k - y\big)^{2} - \sum_{k} w_k\big(f_k - F\big)^{2}
```

The second term is diversity, and it is always subtracted. Combining approaches helps exactly as much as they disagree while each stays accurate. Copies of one approach add accuracy terms and no diversity term. This is the mathematical form of the user’s intuition that many different ways of solving are themselves a method, and the reason v3 counts kinds, not instances (II.5).

## MA3.10 Seeds and replication

A stochastic search gives a different result per seed. To claim one configuration beats another by at least ε when the per-seed outcome standard deviation is σ, with confidence level z, the agent needs about:

```latex
k_{\mathrm{seeds}} \ \ge\ \Big(\frac{z\,\sigma\sqrt{2}}{\varepsilon}\Big)^{2}
```

seeds per configuration. A single-seed comparison of two search methods is an anecdote (DC3-142).

## MA3.11 Rules

| ID | Rule | Level | Mode | Check |
| --- | --- | --- | --- | --- |
| DC3-135 | The record of a search method names the problem structure it assumes, and a pilot checks that structure before the full budget is spent | 3 | MUST | R |
| DC3-136 | The held-out set’s size is at least the bound of MA3.2 for the search’s effective size and the reported failure rate, or the report states the weaker guarantee achieved | 2 | MUST | V |
| DC3-137 | When a pilot’s extreme-value fit predicts the best of the full run below the satisficing level, the plan changes before the run | 3 | MUST | R |
| DC3-138 | Generator diversity is estimated by semantic collisions (MA3.4) and reported as S\_eff | 3 | MUST | R |
| DC3-139 | Divergence monitors the Good–Turing new-idea rate; below `dc3.min_new_rate` the generator is changed or divergence ends | 3 | MUST | R |
| DC3-140 | The budget governor projects total cost from current branching and depth before each expansion, and refuses expansions whose projection exceeds the cap | 1 | MUST | V |
| DC3-141 | Ensembles of approaches report member accuracy and diversity separately (MA3.9) | 4 | MUST | R |
| DC3-142 | A claim that one search configuration beats another rests on at least the seed count of MA3.10, or is labelled anecdotal | 2 | MUST | A |
| DC3-143 | Every equation used for a go or stop decision is recorded with its inputs, so the decision can be recomputed | 3 | MUST | R |
| DC3-144 | The agent MAY substitute an exact or simulated computation for any approximation here, and records which it used | 5 | MAY | R |
