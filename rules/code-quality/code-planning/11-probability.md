# Dynamic Programming — Probability and expectation DP

> **Conventions.** §0.x and Theorem 0.x refer to [Foundations and theorems](01-foundations-and-theorems.md). Every `DP-` and `OPT-` ID is listed in [Master tables](16-master-tables.md). Core entries (IDs below 200) use the proof style of §0.13; extended entries (IDs 200 and up) use the numbered (P)/(B)/(R) equation format of §0.14.

## Core recurrences (DP-92 … DP-95)

The state is a situation. Probabilities are usually **pushed** forward from the start; expectations are usually **pulled** backward from the goal.

### DP-92 Expected steps to absorption

- **State:** $E(s)$ = expected number of steps from state $s$ to the goal.
- **Recurrence:**
$$E(s) = 1 + \sum_{s'} P(s \to s')\, E(s'), \qquad E(\text{goal}) = 0$$
- **Why it's valid:** linearity of expectation. You take one step, then continue from wherever you land.
- **Self-loop elimination:** if $P(s \to s) = q < 1$, solve for $E(s)$:
$$E(s) = \frac{1 + \sum_{s' \ne s} P(s \to s')\, E(s')}{1 - q}$$
- **Cycles among different states:** the equations form a linear system. Solve it by Gaussian elimination, $O(\lvert S\rvert^3)$, or by value iteration.

**Proof.** Let $\tau$ be the hitting time of the goal, and assume $E_s[\tau] < \infty$ for all $s$. Condition on the first step and use the Markov property: given $X_1 = s'$, the remaining time is distributed as $\tau$ started from $s'$. So

$$E_s[\tau] = \sum_{s'} P(s \to s')\, \big(1 + E_{s'}[\tau]\big) = 1 + \sum_{s'} P(s \to s')\, E_{s'}[\tau].$$

**Self-loop:** move the $q\, E(s)$ term to the left-hand side, $(1 - q) E(s) = 1 + \sum_{s' \ne s} P(s \to s') E(s')$, and divide by $1 - q > 0$. $\blacksquare$

### DP-93 Distribution of a dice sum

- **State:** $P(k, t)$ = probability that $k$ dice sum to $t$.
- **Recurrence:**
$$P(k, t) = \frac{1}{6} \sum_{f=1}^{6} P(k-1, t - f), \qquad P(0,0) = 1$$
- **Use:** any sum of independent discrete variables. Each step is a convolution with one variable's distribution.

**Proof.** By the law of total probability, conditioning on the last die $f$ (independent and uniform):

$$P(\text{sum of } k = t) = \sum_{f=1}^{6} \tfrac{1}{6}\, P(\text{sum of } k-1 = t - f).$$

This is the convolution of the $(k-1)$-dice distribution with one die's distribution. $\blacksquare$

### DP-94 Probability of staying on the board (random walk)

- **State:** $P_k(c)$ = probability of being at cell $c$ after $k$ moves, without having left the board.
- **Recurrence (push form):**
$$P_k(c') \mathrel{+}= \frac{1}{\lvert\text{moves}\rvert} P_{k-1}(c) \quad \text{for each move } c \to c' \text{ that stays on the board}$$
- **Answer:** $\sum_c P_K(c)$.

**Proof.** Model the walk as a Markov chain with an absorbing "off the board" state. By total probability over the position at step $k - 1$:

$$P_k(c') = \sum_c P_{k-1}(c) \cdot P(c \to c')$$

where $P(c \to c') = 1/\lvert\text{moves}\rvert$ for each on-board move. The push loop adds exactly these terms. The probability of still being on the board is the total mass that hasn't been absorbed, $\sum_c P_K(c)$. $\blacksquare$

### DP-95 Expected maximum / order statistics (via the CDF)

- **Equation:** for i.i.d. $X_1..X_n$ with CDF $F$,
$$P(\max \le t) = F(t)^n, \qquad E[\max] = \sum_{t \ge 0} \big(1 - F(t)^n\big) \quad (\text{non-negative integers})$$
- **Use:** avoids a DP over all outcomes when the variables are independent.

**Proof.** By independence, $\{\max \le t\} = \bigcap_i \{X_i \le t\}$, so $P(\max \le t) = \prod_i F(t) = F(t)^n$.

For a non-negative integer variable $Y$:

$$\sum_{t \ge 0} P(Y > t) = \sum_{t \ge 0} \sum_{y > t} P(Y = y) = \sum_y y\, P(Y = y) = E[Y].$$

(Swap the order of summation; each $y$ is counted for the $y$ values $t = 0, \dots, y-1$.) Apply this with $Y = \max$ and $P(\max > t) = 1 - F(t)^n$. $\blacksquare$

## Extended recurrences with equational proofs (DP-291 … DP-294)

### DP-291 Coupon collector (expected draws to collect all $n$ coupons)

**Recurrence.** Let $E(k)$ = expected remaining draws when $k$ distinct coupons are already held.
$$E(k) = 1 + \tfrac{k}{n}\,E(k) + \tfrac{n-k}{n}\,E(k+1) \;\Rightarrow\; E(k) = \frac{n}{n-k} + E(k+1), \qquad E(n) = 0$$
$$E(0) = \sum_{k=0}^{n-1} \frac{n}{n-k} = n H_n$$

**Proof.** Condition on the next draw (DP-92): with probability $k/n$ it's a duplicate, and the state stays $k$; otherwise the state becomes $k+1$. Solve the self-loop as in DP-92, then unroll the sum. $\blacksquare$

### DP-292 Gambler's ruin (probability of reaching $N$ before $0$)

**Recurrence.**
$$p_i = p\,p_{i+1} + q\,p_{i-1}, \qquad p_0 = 0,\ p_N = 1$$

**Solution.**
$$p_i = \begin{cases} \dfrac{i}{N} & p = q = \tfrac12 \\[2mm] \dfrac{1 - (q/p)^i}{1 - (q/p)^N} & p \ne q \end{cases}$$

**Proof.**
$$\begin{aligned}
&(1)\quad \text{First-step conditioning gives the recurrence.} \\
&(2)\quad \text{Let } \Delta_i = p_{i+1} - p_i. \text{ Then } p\,\Delta_i = q\,\Delta_{i-1}, \text{ so } \Delta_i = (q/p)^i\,\Delta_0. \\
&(3)\quad p_i = \sum_{t < i} \Delta_t = \Delta_0 \sum_{t < i} (q/p)^t, \text{ and } p_N = 1 \text{ fixes } \Delta_0. \\
&\qquad \text{For } q/p = 1, \text{ the sum is } i, \text{ giving } i/N. \text{ Otherwise use the geometric sum.}
\end{aligned}$$
$\blacksquare$

### DP-293 Expected number of die rolls until the total is at least $n$

**Recurrence.**
$$E(s) = 1 + \tfrac16 \sum_{f=1}^{6} E(s + f), \qquad E(s) = 0 \text{ for } s \ge n$$
computed for $s$ descending; the answer is $E(0)$.

**Proof.** Condition on the first roll (DP-92). The total strictly increases, so the states form a DAG, ordered by $s$ descending. $\blacksquare$

### DP-294 Probability of winning a best-of series

**Recurrence.** $P(a, b)$ = probability of winning when $a$ more wins are needed and the opponent needs $b$; each game is won with probability $p$.
$$P(a, b) = p\,P(a-1, b) + (1-p)\,P(a, b-1), \qquad P(0, b) = 1\ (b > 0), \quad P(a, 0) = 0\ (a > 0)$$

**Closed form:**
$$P(a, b) = \sum_{k=0}^{b-1} \binom{a - 1 + k}{k}\, p^a (1-p)^k$$
(the series is won in game $a + k$).

**Proof.** First-game conditioning gives the recurrence. For the closed form, partition the wins by $k$, the number of losses before the $a$-th win. The $a$-th win comes last, and the earlier $a - 1$ wins can be arranged in $\binom{a-1+k}{k}$ ways among the first $a - 1 + k$ games. $\blacksquare$
