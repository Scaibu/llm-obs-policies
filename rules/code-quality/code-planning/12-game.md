# Dynamic Programming — Game DP

> **Conventions.** §0.x and Theorem 0.x refer to [Foundations and theorems](01-foundations-and-theorems.md). Every `DP-` and `OPT-` ID is listed in [Master tables](16-master-tables.md). Core entries (IDs below 200) use the proof style of §0.13; extended entries (IDs 200 and up) use the numbered (P)/(B)/(R) equation format of §0.14.

## Core recurrences (DP-96 … DP-99)

Two players alternate moves with perfect information. The state is the position (plus whose turn it is, when the position doesn't encode it).

### DP-96 Win/lose positions

- **Recurrence:**
$$\mathrm{Win}(s) = \exists\, s \to s' : \neg \mathrm{Win}(s')$$
- **Meaning:** a position is winning iff some move leads to a losing position for the opponent. Terminal positions where the player to move has no moves are losing (under normal play).

**Proof.** For a finite acyclic game graph, induct on the topological order from the terminal positions (this is Zermelo's theorem).

- A terminal position is a loss for the player to move (normal play).
- If some move leads to a position that's losing for the opponent, take it: the current position is winning.
- If every move leads to a position that's winning for the opponent, every choice loses: the current position is losing.

These cases are exhaustive and exclusive, so $\mathrm{Win}(s) = \exists s' : \neg\mathrm{Win}(s')$. $\blacksquare$

### DP-97 Score difference (take from either end)

- **State:** $D(i,j)$ = (current player's total) − (opponent's total) on the remaining array $a_{i..j}$, with both playing optimally.
- **Recurrence:**
$$D(i,j) = \max\big(a_i - D(i+1, j),\ a_j - D(i, j-1)\big), \qquad D(i,i) = a_i$$
- **Why subtract:** after your move the roles swap, and the opponent's optimal difference counts against you. This is the **negamax** form of minimax.
- **First player's result:** win iff $D(1,n) > 0$; tie iff $= 0$.

**Proof.** Induction on $j - i$. The game is zero-sum, and optimal play from $(i', j')$ guarantees the player to move a difference of exactly $D(i', j')$ against best defence.

- If you take $a_i$, the opponent moves next on $(i+1, j)$ and secures a difference of $D(i+1,j)$ from their perspective. Your difference is therefore $a_i - D(i+1,j)$.
- Taking $a_j$ is symmetric.

You pick the larger option. **Base:** with one element left, you take it, so $D(i,i) = a_i$. $\blacksquare$

### DP-98 Sprague–Grundy numbers

- **Recurrence:**
$$g(s) = \mathrm{mex}\{\, g(s') : s \to s' \,\}, \qquad \mathrm{mex}(X) = \min(\mathbb{N} \setminus X)$$
- **Sum of independent games:** $g(s_1 + \cdots + s_k) = g(s_1) \oplus \cdots \oplus g(s_k)$ (XOR). The player to move loses iff this is $0$.

**Proof.**

**(a) $g(s) = 0$ iff $s$ is losing.** Induction on the game DAG.

- If $g(s) = 0$, then $0 \notin \{g(s')\}$, so every move leads to a position with $g \ne 0$, which is winning by induction. So $s$ is losing.
- If $g(s) \ne 0$, then $0 \in \{g(s')\}$ by the definition of mex, so some move reaches a losing position. So $s$ is winning.

**(b) Sums of games.** Let $x = \bigoplus_i g(s_i)$. We show that the position is losing iff $x = 0$, by checking two facts.

- *From $x \ne 0$, some move reaches $x = 0$.* Let $b$ be the highest set bit of $x$, and pick a component $i$ with bit $b$ set in $g(s_i)$. Then $g(s_i) \oplus x < g(s_i)$. By the mex definition, every value below $g(s_i)$ is reachable from $s_i$, so move component $i$ to a position with value $g(s_i) \oplus x$. The new XOR is $x \oplus g(s_i) \oplus (g(s_i) \oplus x) = 0$.
- *From $x = 0$, every move leads to $x \ne 0$.* A move changes exactly one component, to a value $\ne g(s_i)$ (mex excludes the current value from the reachable set), so the XOR changes.

These two facts give the same winning/losing structure as (a). $\blacksquare$

### DP-99 Subtraction game (remove 1..$k$ stones; whoever takes the last stone wins)

- **Recurrence:**
$$\mathrm{Win}(n) = \bigvee_{i=1}^{\min(k, n)} \neg \mathrm{Win}(n - i), \qquad \mathrm{Win}(0) = \text{false}$$
- **Closed form:** losing iff $n \bmod (k+1) = 0$. Computing the DP for small $n$ is how you discover such patterns.

**Proof of the closed form.** Induction on $n$.

- If $(k+1) \mid n$, every move removes $i \in [1,k]$ stones and leaves $n - i \not\equiv 0 \pmod{k+1}$, which is winning by induction. So $n$ is losing.
- Otherwise, let $i = n \bmod (k+1) \in [1, k]$. Removing $i$ stones leaves a multiple of $k+1$, which is losing. So $n$ is winning.

**Base:** $n = 0$ is losing. $\blacksquare$

## Extended recurrences with equational proofs (DP-295 … DP-297)

### DP-295 Take 1–3 stones from the front, maximise your score (stone game III)

**Recurrence.** $D(i)$ = (current player's score) − (opponent's score) on stones $i..n$:
$$D(i) = \max_{k \in \{1,2,3\},\ i + k - 1 \le n} \Big(\big(P[i+k-1] - P[i-1]\big) - D(i + k)\Big), \qquad D(n+1) = 0$$

**Answer:** first player wins / ties / loses according to whether $D(1) > 0$, $= 0$, or $< 0$.

**Proof.** This is the negamax argument of DP-97: after taking $k$ stones, the opponent faces suffix $i + k$ and secures $D(i+k)$ from their perspective. Zero-sum, so subtract. Induction on $n - i$. $\blacksquare$

### DP-296 "Can I win": choose unused numbers $1..M$; whoever brings the total to at least $T$ wins

**Recurrence.** Let $S$ be the set of numbers used, and $\mathrm{rem}(S) = T - \sum S$ (a function of $S$):
$$W(S) = \bigvee_{x \notin S} \Big(x \ge \mathrm{rem}(S) \;\vee\; \neg W(S \cup \{x\})\Big)$$

**Proof.**
$$\begin{aligned}
&(1)\quad \text{The position is fully determined by } S \text{ (the remaining target is a function of } S\text{), so } S \text{ is a sufficient state.} \\
&(2)\quad \text{A move } x \text{ either wins immediately, or hands the opponent the position } S \cup \{x\}. \\
&(3)\quad \text{Zermelo (DP-96).}
\end{aligned}$$
**Precheck:** if $\sum_{x=1}^{M} x < T$, nobody can win. **Cost:** $O(2^M M)$. $\blacksquare$

### DP-297 Kayles (knock down one pin or two adjacent pins)

**Recurrence.** For a row of $n$ pins:
$$g(n) = \mathrm{mex}\Big(\big\{g(a) \oplus g(b) : a + b = n - 1\big\} \cup \big\{g(a) \oplus g(b) : a + b = n - 2\big\}\Big), \qquad g(0) = 0$$

**Proof.**
$$\begin{aligned}
&(1)\quad \text{Removing 1 or 2 adjacent pins splits the row into two independent rows of lengths } a, b \\
&\qquad \text{with } a + b = n - 1 \text{ or } n - 2. \\
&(2)\quad \text{A position made of independent games is their sum, and its Grundy value is the XOR (DP-98).} \\
&(3)\quad \text{By the mex definition (DP-98), } g(n) \text{ is the mex over all moves.}
\end{aligned}$$
The values become periodic with period 12 for $n \ge 71$ (a known result), which you can verify with the DP. $\blacksquare$
