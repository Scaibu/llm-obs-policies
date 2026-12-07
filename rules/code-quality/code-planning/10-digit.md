# Dynamic Programming — Digit DP

> **Conventions.** §0.x and Theorem 0.x refer to [Foundations and theorems](01-foundations-and-theorems.md). Every `DP-` and `OPT-` ID is listed in [Master tables](16-master-tables.md). Core entries (IDs below 200) use the proof style of §0.13; extended entries (IDs 200 and up) use the numbered (P)/(B)/(R) equation format of §0.14.

## Core recurrences (DP-90 … DP-91)

**Problem form:** count the integers $x \in [0, N]$ whose digits satisfy a property. Process the digits of $N$ from most to least significant.

### DP-90 The digit-DP equation

- **State:** $f(\mathrm{pos}, \mathrm{tight}, \mathrm{aux})$, where:
  - $\mathrm{pos}$ is the current digit position;
  - $\mathrm{tight}$ records whether the prefix chosen so far equals $N$'s prefix (so the next digit is capped by $N$'s digit);
  - $\mathrm{aux}$ is whatever the property needs (digit sum so far, last digit, remainder, "has started" flag for leading zeros, …).
- **Recurrence:**
$$f(\mathrm{pos}, \mathrm{tight}, \mathrm{aux}) = \sum_{d=0}^{\mathrm{tight}\ ?\ N_{\mathrm{pos}}\ :\ 9} f\big(\mathrm{pos} + 1,\ \mathrm{tight} \wedge (d = N_{\mathrm{pos}}),\ \mathrm{aux}'(\mathrm{aux}, d)\big)$$
- **Base:** $f(\text{end}, \cdot, \mathrm{aux}) = [\text{property}(\mathrm{aux})]$.
- **Ranges:**
$$\#\{x \in [L, R]\} = F(R) - F(L - 1)$$
- **Cost:** $O(\#\text{digits} \times 2 \times \lvert\mathrm{aux}\rvert \times 10)$.
- **Memoisation note:** only the $\mathrm{tight} = $ false states are shared across different prefixes. The tight path is a single chain.

**Proof.** Pad all numbers to $D$ digits with leading zeros. Then $x \le N$ iff the digit string of $x$ is lexicographically $\le$ that of $N$, i.e. either the strings are equal, or at the first position where they differ $x$ has the smaller digit.

The flag $\mathrm{tight}$ = "all digits so far equal $N$'s digits" is exactly what's needed to apply this rule at the next position:

- while tight, the next digit may be at most $N_{\mathrm{pos}}$;
- once a smaller digit has been placed, all later digits are free.

Partition the valid strings by their digit at $\mathrm{pos}$. The parts are disjoint and the suffixes are in bijection with the next states. So the counts add (Theorem 0.2). $\mathrm{aux}$ must be a function of the prefix that suffices to decide the property at the end (a sufficient statistic).

**Range formula:** $[L, R] = [0, R] \setminus [0, L-1]$, and these are nested sets, so the counts subtract. $\blacksquare$

### DP-91 Worked instance: numbers with digit sum exactly $S$

- **Aux:** the digit sum so far, $\sigma$; the update is $\sigma' = \sigma + d$. Prune when $\sigma' > S$.
- **Base:** $[\sigma = S]$.
- **States:** $\#\text{digits} \times 2 \times (S+1)$.

**Proof.** The digit sum is additive, so $\sigma$ is a sufficient statistic, and $\sigma > S$ can never return to $S$ because digits are non-negative. That justifies the pruning. Everything else is the DP-90 argument. $\blacksquare$

## Extended recurrences with equational proofs (DP-288 … DP-290)

### DP-288 Count numbers in $[0, N]$ with no two equal adjacent digits

**State.** $(\mathrm{pos}, \mathrm{tight}, \mathrm{started}, \mathrm{last})$. A digit $d$ is allowed iff $\neg\mathrm{started}$ or $d \ne \mathrm{last}$.

**Proof.** The property "no two equal adjacent digits" is decided by checking each new digit against the previous **significant** digit. So $\mathrm{last}$ (plus $\mathrm{started}$, to ignore leading zeros) is a sufficient statistic, and the DP-90 proof applies. $\blacksquare$

### DP-289 Count numbers in $[0, N]$ divisible by $m$

**State update.**
$$r' = (10\,r + d) \bmod m$$
**Accept:** $r = 0$.

**Proof.** If the prefix value is $X$ and the next digit is $d$, the new value is $10X + d$. Since
$$(10X + d) \bmod m = \big(10\,(X \bmod m) + d\big) \bmod m,$$
the residue of the prefix is a sufficient statistic (a ring homomorphism $\mathbb Z \to \mathbb Z_m$). Then DP-90 applies. $\blacksquare$

### DP-290 Sum of the digit sums of all numbers in $[0, N]$

**State value.** A pair $(\mathrm{cnt}, \mathrm{sum})$ = (number of completions, total digit sum over those completions).

**Transition.** Placing digit $d$ in front of a completion pair $(c, s)$ gives
$$(c, s) \mapsto (c,\ s + d \cdot c)$$
and the pairs for different $d$ are added componentwise.

**Proof.** Over the $c$ completions, each gains digit $d$ in front, so the total digit sum increases by $d \cdot c$. Summing over the disjoint choices of $d$ adds the pairs componentwise. This is a semiring of pairs, with $(c, s) \otimes d$ defined as above, and $\otimes$ distributes over $+$, so Theorem 0.2 applies. $\blacksquare$
