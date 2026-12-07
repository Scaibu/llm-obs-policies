# Dynamic Programming — State-machine DP

> **Conventions.** §0.x and Theorem 0.x refer to [Foundations and theorems](01-foundations-and-theorems.md). Every `DP-` and `OPT-` ID is listed in [Master tables](16-master-tables.md). Core entries (IDs below 200) use the proof style of §0.13; extended entries (IDs 200 and up) use the numbered (P)/(B)/(R) equation format of §0.14.

## Core recurrences (DP-100 … DP-105)

Each time step, the process is in one of a few **modes**. The state is (time, mode), and the transitions follow a finite automaton.

### DP-100 Stock trading with at most $k$ transactions

- **States:** $\mathrm{hold}(t, j)$ / $\mathrm{cash}(t, j)$ = best profit after day $t$, holding / not holding a share, having **started** $j$ transactions.
- **Recurrence:**
$$\mathrm{hold}(t, j) = \max\big(\mathrm{hold}(t-1, j),\ \mathrm{cash}(t-1, j-1) - p_t\big)$$
$$\mathrm{cash}(t, j) = \max\big(\mathrm{cash}(t-1, j),\ \mathrm{hold}(t-1, j) + p_t\big)$$
- **Meaning:** each mode either stays the same (do nothing) or switches (buy: cash → hold, which starts transaction $j$; sell: hold → cash).
- **Base:** $\mathrm{cash}(0, j) = 0$; $\mathrm{hold}(0, j) = -\infty$.
- **Answer:** $\mathrm{cash}(n, k)$.
- **Shortcut:** if $k \ge n/2$, the limit never binds, and the answer is $\sum_t \max(0, p_{t+1} - p_t)$.

**Proof.** A strategy is a word over {buy, sell, wait}, constrained by the automaton cash ⇄ hold, with at most $k$ buys.

The pair (mode at the end of day $t$, number of buys so far) is a sufficient state: future profits depend only on it, and profit is additive per day. Partition the words by the action on day $t$:

- staying in the same mode gives the "do nothing" terms;
- switching gives the buy or sell terms, with the buy incrementing $j$.

Theorem 0.2 with $(\max, +)$ applies, and $-\infty$ excludes holding a share before any buy.

**Shortcut for $k \ge n/2$.** At most $\lfloor n/2 \rfloor$ trades fit in $n$ days, so the limit never binds. A single trade buying on day $a$ and selling on day $b$ earns

$$p_b - p_a = \sum_{t=a}^{b-1} (p_{t+1} - p_t) \le \sum_{t=a}^{b-1} \max(0, p_{t+1} - p_t).$$

Trades occupy disjoint day ranges, so the total profit is $\le \sum_t \max(0, p_{t+1} - p_t)$. Trading on every rising day achieves this. $\blacksquare$

### DP-101 Stock trading with cooldown (no buy the day after a sell)

- **Three modes:**
$$\mathrm{hold}(t) = \max\big(\mathrm{hold}(t-1),\ \mathrm{rest}(t-1) - p_t\big)$$
$$\mathrm{sold}(t) = \mathrm{hold}(t-1) + p_t$$
$$\mathrm{rest}(t) = \max\big(\mathrm{rest}(t-1),\ \mathrm{sold}(t-1)\big)$$
- **Why a separate "sold" mode:** it records that you sold yesterday, which forbids buying today. Buying is only allowed from "rest".
- **Answer:** $\max(\mathrm{sold}(n), \mathrm{rest}(n))$.

**Proof.** The legal action sequences are exactly the walks in the automaton

$$\mathrm{rest} \xrightarrow{\text{buy}} \mathrm{hold} \xrightarrow{\text{sell}} \mathrm{sold} \to \mathrm{rest},$$

with self-loops on rest and hold. "sold" is visited for exactly one day, which encodes the cooldown. Each recurrence takes, over the incoming edges of a mode, the maximum of the previous mode's value plus that day's cash flow (Theorem 0.2 over the automaton's edges).

The final mode can be sold or rest; ending in hold is never optimal, because it holds an unsold share bought at a cost. $\blacksquare$

### DP-102 Stock trading with a fee

- **Recurrence:**
$$\mathrm{cash} \leftarrow \max(\mathrm{cash},\ \mathrm{hold} + p_t - \mathrm{fee}), \qquad \mathrm{hold} \leftarrow \max(\mathrm{hold},\ \mathrm{cash}_{\text{old}} - p_t)$$
- **Update order:** compute both from the old values (or argue that using the new cash is harmless here, since selling and rebuying on the same day only loses the fee).

**Proof.** This is the DP-100 automaton without a transaction limit, with the fee charged on each sell.

**Using the new cash in the hold update is harmless.** If the new cash came from selling today, $\mathrm{cash}_{\text{new}} = \mathrm{hold} + p_t - \mathrm{fee}$, then

$$\mathrm{cash}_{\text{new}} - p_t = \mathrm{hold} - \mathrm{fee} \le \mathrm{hold},$$

so the $\max$ in the hold update is unchanged. $\blacksquare$

### DP-103 Painting houses with $k$ colours (no two adjacent houses the same)

- **Recurrence:**
$$C(i, c) = \mathrm{cost}(i, c) + \min_{c' \ne c} C(i-1, c')$$
- **$O(nk)$ trick:** keep the best and second-best of row $i-1$. For colour $c$, use the best unless it has colour $c$, in which case use the second-best.

**Proof.** Colourings of houses $1..i$ with house $i$ coloured $c$ decompose by the colour $c' \ne c$ of house $i-1$, and the cost is additive. So the recurrence follows from Theorem 0.2.

**Best/second-best trick.** Let $m_1$ be the row minimum, attained at colour $c_1$, and let $m_2$ be the minimum over the other colours. Then

$$\min_{c' \ne c} C(i-1, c') = \begin{cases} m_1 & c \ne c_1 \\ m_2 & c = c_1 \end{cases}$$

Ties are fine: if two colours attain $m_1$, then $m_2 = m_1$. $\blacksquare$

### DP-104 Counting strings that avoid a pattern (automaton DP)

- **Setup:** build the KMP automaton of the pattern $P$, with states $q \in \{0..\lvert P\rvert - 1\}$ (reaching $\lvert P\rvert$ means "found", which is forbidden).
- **Recurrence:**
$$N(i, q) = \sum_{(q', \sigma) : \delta(q', \sigma) = q} N(i-1, q'), \qquad N(0, 0) = 1$$
- **Answer:** $\sum_{q < \lvert P\rvert} N(n, q)$.
- **Fast version:** for large $n$, raise the transition matrix to the $n$-th power (OPT-07).

**Proof.** **KMP automaton property (standard):** after reading a string $u$, the automaton is in state $q(u)$ = the length of the longest suffix of $u$ that is a prefix of $P$. So $P$ occurs in $u$ iff some prefix of $u$ reaches state $\lvert P\rvert$.

Strings of length $i$ that avoid $P$ correspond bijectively to automaton runs of length $i$ that never enter $\lvert P\rvert$. Partition them by the last character $\sigma$ (equivalently, by the previous state $q'$ with $\delta(q', \sigma) = q$). The counts add. $\blacksquare$

### DP-105 Viterbi (most likely hidden-state sequence)

- **State:** $V(t, q)$ = probability of the most likely state sequence ending in hidden state $q$ at time $t$.
- **Recurrence:**
$$V(t, q) = e_q(o_t) \cdot \max_{q'} \big(V(t-1, q')\, a_{q'q}\big)$$
where $e_q(o_t)$ is the probability of emitting observation $o_t$ in state $q$, and $a_{q'q}$ is the transition probability.
- **Implementation:** work with logarithms, which turns the $(\max, \times)$ semiring into $(\max, +)$ and avoids underflow.

**Proof.** For a hidden path $q_1..q_t$, the joint probability factorises:

$$\pi_{q_1} e_{q_1}(o_1) \prod_{u=2}^{t} a_{q_{u-1} q_u}\, e_{q_u}(o_u).$$

Partition the paths ending in $q$ at time $t$ by $q_{t-1} = q'$. The probability is the prefix probability times $a_{q'q}\, e_q(o_t)$, a non-negative factor. Multiplication by a non-negative constant distributes over $\max$, so Theorem 0.2 with $(\max, \times)$ gives the recurrence.

Taking logarithms maps $(\max, \times)$ to $(\max, +)$ monotonically, so the argmax is unchanged. $\blacksquare$

## Extended recurrences with equational proofs (DP-298)

### DP-298 Attendance records (at most 1 absence, never 3 consecutive lates)

**States.** $(a, \ell)$ with $a \in \{0, 1\}$ = absences so far and $\ell \in \{0, 1, 2\}$ = current run of consecutive lates.

**Transitions.**
$$\text{P}: (a, \ell) \to (a, 0); \qquad \text{A}: (0, \ell) \to (1, 0); \qquad \text{L}: (a, \ell) \to (a, \ell + 1) \text{ if } \ell < 2$$
$$N_i(a, \ell) = \sum_{\text{transitions into } (a, \ell)} N_{i-1}(\cdot), \qquad \text{ans} = \sum_{a, \ell} N_n(a, \ell)$$

**Proof.** The validity condition is checked by a 6-state automaton whose state is exactly $(a, \ell)$. The automaton is deterministic, so each record has exactly one run, and valid records correspond bijectively to runs of length $n$ that stay inside the valid states. Counting runs by their last transition is a disjoint partition (DP-104). **Cost:** $O(6n)$, or $O(6^3 \lg n)$ with matrix powers. $\blacksquare$
