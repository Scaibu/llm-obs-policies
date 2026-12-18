# DC3 Contract · Part IV · The statistics of combination

Contract version 3.0.0 · 2026-12-17

**Billions of years of variation and selection produced life not because nature tried every combination, but because it never had to: selection was cumulative, the target was any working thing rather than one fixed thing, and good parts were kept and recombined; a machine that copies those three properties can achieve far more than raw trial counts suggest, and a machine that copies only the trial count achieves almost nothing.** This part gives the numbers behind that sentence and turns them into rules for deciding whether a combinatorial search can succeed before it starts. Rules DC3-043 to DC3-058.

## IV.1 How big spaces are

Combination grows faster than any budget. A design with d independent choices of n\_i options each, a selection of m parts from a library of M, and an ordering of m steps give:

```latex
|S_{\mathrm{design}}| = \prod_{i=1}^{d} n_i, \qquad |S_{\mathrm{choose}}| = \binom{M}{m}, \qquad |S_{\mathrm{order}}| = m!, \qquad \log_{10} m! \approx m\log_{10}\frac{m}{e}
```

| Space | Size |
| --- | --- |
| A 28-character sentence over 27 symbols | 27^28 ≈ 1.2 × 10^40 |
| A protein of 100 amino acids | 20^100 ≈ 1.3 × 10^130 |
| Orderings of 60 tasks | 60! ≈ 8.3 × 10^81 |
| 10 design choices with 10 options each | 10^10 |
| Choosing 5 of 200 library functions | about 2.5 × 10^9 |

## IV.2 What evolution and machines can actually count

Published estimates put the number of cells that have ever lived on Earth around 10^40, order of magnitude only. A large computing cluster that evaluates 10^9 cheap candidates per second does about 3 × 10^16 a year, and about 3 × 10^25 in a billion years. Neither number comes near 10^130. **So neither evolution nor any machine finds a specific protein by blind trial.** What they can do depends on three structural facts, each of which the agent must check in its own problem.

| Fact | In evolution | In an agent’s search | What it buys |
| --- | --- | --- | --- |
| Cumulative selection | Each generation starts from the survivors | Keep the best candidates; generate near them | Turns K^L trials into roughly L log L (IV.3) |
| A wide target | Anything that survives and reproduces counts | Any candidate that meets the acceptance tests counts | Raises q by the size of the acceptable set (IV.4) |
| Recombination of parts | Sex and gene transfer join parts found separately | Join verified partial solutions (Part VII) | Turns a product of block searches into a sum (IV.5) |

```mermaid
flowchart LR
  subgraph SS["Single-step selection"]
    A1["Draw a whole candidate at random"] --> A2{"Is it the target?"}
    A2 -- no --> A1
  end
  subgraph CS["Cumulative selection"]
    B1["Population"] --> B2["Vary: small changes"]
    B2 --> B3["Score with graded evaluator"]
    B3 --> B4["Keep the best: ratchet"]
    B4 --> B1
  end
  SS --> R1["Expected trials about 1 over q"]
  CS --> R2["Expected evaluations about n times G, see IV.3"]
```

## IV.3 Cumulative selection, derived

Take a target string of length L over K symbols. Single-step selection draws whole strings and needs about K^L trials. Cumulative selection keeps the best of n offspring each generation; each offspring changes each position with probability μ to a random symbol. When w positions are still wrong, the chance that at least one offspring fixes one of them is about 1 - exp(-nμw/K). Summing the waiting times over w from L down to 1, and ignoring back-mutations (elitism keeps the parent):

```latex
G \approx \sum_{w=1}^{L} \frac{1}{1 - e^{-n\mu w / K}}, \qquad \mathrm{evaluations} \approx nG
```

For L = 28, K = 27, μ = 0.05 and n = 100, G is about 40 generations and the evaluations about 4,000, against about 10^40 for single-step selection: a gain of 36 orders of magnitude bought entirely by keeping what worked.

**The information view.** Hitting a target of density q needs I = log2(1/q) bits of selection. Choosing the best of n supplies at most log2 n bits per generation, so:

```latex
I = \log_2 \frac{1}{q}, \qquad G \ \ge\ \frac{I}{\log_2 n}
```

For the sentence, I = 28 log2 27 ≈ 133 bits and log2 100 ≈ 6.6 bits per generation, so at least 20 generations; the 40 of the derivation sits above that bound, as it must. The bound tells an agent what no clever operator can beat: **bits of selection are the currency of search**.

**When cumulative selection fails.** It needs a graded evaluator, one that gives partial credit that rises as candidates approach the goal. With a pass or fail evaluator (a needle in a haystack) every non-target scores the same, nothing is kept, and cumulative selection is random search again. The agent therefore checks, before choosing an evolutionary regime, that its evaluator has gradient: that score correlates with distance to the goal on a sample of known candidates (DC3-046). A deceptive evaluator, whose gradient points away from the goal, is worse than none (DE3-06).

## IV.4 Widen the target honestly

The density that matters is the density of acceptable candidates, not of the one the agent imagined:

```latex
q_{\mathrm{eff}} = \frac{|A|}{|S|}, \qquad A = \{\, x \in S : \text{all acceptance tests pass} \,\}
```

Life was findable because A was “anything that persists and copies itself”, not “this genome”. An agent widens A legitimately by stating the goal as tests rather than as a picture of the answer (v1 Part II), and widens it illegitimately by loosening tests until something passes (DC3-050). A widened target must still meet the requester’s intent, which is why intent tests sit beside metric tests (BS3-02).

## IV.5 Parts that can be found separately

If the problem has b blocks of length L/b whose contributions add up, a block-level evaluator turns one search of size K^L into b searches of size K^(L/b), and recombination assembles them. This is v1’s gain of a split (v1 MA.2) seen from evolution’s side: the gain exists only when the blocks interact weakly (low K in v2’s NK model, MA2.3). Where blocks interact strongly, the assembled blocks fail together, the v2 hard-merge case (v2 Part VI).

```latex
\mathrm{cost}_{\mathrm{joint}} \propto K^{L}, \qquad \mathrm{cost}_{\mathrm{modular}} \propto b\,K^{L/b} \ \ (\text{weak interaction only})
```

## IV.6 Many-to-one maps and neutral paths

In biology many genotypes give the same phenotype. These neutral networks let a population drift across the space without losing fitness and reach regions a strict hill-climber cannot. The agent version: many candidate texts or programs behave identically. Allowing equal-score moves (not only strict improvements) during exploration lets the search cross plateaus; disallowing them freezes it on the first plateau (DC3-052).

## IV.7 Feasibility before search

Combining E1 of Part I with a throughput r (candidates per hour) and a time limit t:

```latex
\text{feasible} \iff r\,t \ \ge\ \frac{\ln(1/\delta)}{q_{\mathrm{eff}}} \quad\Longleftrightarrow\quad \log_{10} q_{\mathrm{eff}} \ \ge\ \log_{10}\ln\tfrac{1}{\delta} - \log_{10}(r\,t)
```

| Throughput r t | Smallest q searchable blindly at δ = 0.05 |
| --- | --- |
| 10^3 candidates (a model run for an afternoon) | 3 × 10^-3 |
| 10^6 (a day on a cheap evaluator) | 3 × 10^-6 |
| 10^12 (a cluster for weeks) | 3 × 10^-12 |
| 3 × 10^25 (a cluster for a billion years) | 10^-25 |

Below the smallest q, blind search is not a plan. The only routes are structure: cumulative selection with a graded evaluator, modular blocks, a wider honest target, or an insight that shrinks the space (II.4).

**Absence after search.** A search of T independent draws that found nothing bounds q from above, not to zero. At 95 percent confidence the rule of three gives q below about 3/T. “We searched 10,000 and found none” means “q is probably below 3 × 10^-4”, and the report says exactly that (v1 X.5 governs claims of absence).

```latex
\Pr(\text{0 hits in } T \mid q) = (1-q)^{T} \le 0.05 \ \Longrightarrow\ q \le \frac{-\ln 0.05}{T} \approx \frac{3}{T}
```

## IV.8 Rules

| ID | Rule | Level | Mode | Check |
| --- | --- | --- | --- | --- |
| DC3-043 | Before a search, the agent records log10 of the space size and the estimate or range of q\_eff | 2 | MUST | R |
| DC3-044 | A search whose budget fails the feasibility test of IV.7 does not start as blind search; it changes regime, adds structure or escalates | 1 | MUST | V |
| DC3-045 | An evolutionary or iterative-improvement regime is used only with an evaluator that gives graded credit | 2 | MUST | V |
| DC3-046 | Graded credit is checked before the run: on a sample of candidates of known quality, the score’s rank correlation with quality is at least `dc3.min_gradient_corr` | 2 | MUST | V |
| DC3-047 | The search keeps its best candidates between generations (elitism) unless the plan records why not | 3 | MUST | R |
| DC3-048 | The bits-of-selection bound of IV.3 is computed for the plan; a plan expecting fewer generations than the bound is corrected before running | 3 | MUST | R |
| DC3-049 | The acceptable set is stated as tests, so the search may find any member, not only the one the agent pictured | 3 | MUST | R |
| DC3-050 | Acceptance tests are never loosened during a search to make a candidate pass; a loosening is a change of goal and needs the requester (v1 DE-18) | 1 | MUST | A |
| DC3-051 | When blocks are searched separately, the block interaction is estimated first; strong interaction sends the merge to v2 Part VI | 3 | MUST | R |
| DC3-052 | Exploration allows equal-score moves unless the plan records why plateaus must not be crossed | 4 | MUST | R |
| DC3-053 | A search that found nothing reports the upper bound on q from IV.7, never “impossible” or “none exist” | 2 | MUST | A |
| DC3-054 | The search records throughput and remaining budget so the feasibility test can be recomputed at each review | 4 | MUST | R |
| DC3-055 | A wider target is reported as wider: the report lists every acceptance test the winner met and every one dropped with the requester’s approval | 2 | MUST | A |
| DC3-056 | An analogy to evolution or any natural process in a plan states which of the three facts of IV.2 the plan has and which it lacks | 4 | MUST | R |
| DC3-057 | Single-step random sampling MAY be used when q\_eff is at least `dc3.blind_search_min_q` and evaluation is cheap and reliable | 5 | MAY | R |
| DC3-058 | The agent MAY run a short pilot of `dc3.pilot_size` candidates to estimate q before committing the budget, and records the estimate with its interval | 5 | MAY | R |
