# Dynamic Programming — String (two-sequence) DP

> **Conventions.** §0.x and Theorem 0.x refer to [Foundations and theorems](01-foundations-and-theorems.md). Every `DP-` and `OPT-` ID is listed in [Master tables](16-master-tables.md). Core entries (IDs below 200) use the proof style of §0.13; extended entries (IDs 200 and up) use the numbered (P)/(B)/(R) equation format of §0.14.

## Core recurrences (DP-20 … DP-29)

The state is a pair of prefixes $(x_{1..i}, y_{1..j})$. The last decision is what happens to the last characters $x_i$ and $y_j$. The table is $(m+1) \times (n+1)$, row 0 and column 0 represent empty prefixes, and it's filled in row-major order.

**Update rule for the whole family:** cell $(i,j)$ reads its **up** $(i-1,j)$, **left** $(i,j-1)$ and **diagonal** $(i-1,j-1)$ neighbours. To roll into one row, keep a temporary holding the old diagonal value before overwriting.

### DP-20 Longest common subsequence (LCS)

- **State:** $c(i,j)$ = LCS length of $x_{1..i}$ and $y_{1..j}$.
- **Recurrence:**
$$c(i,j) = \begin{cases} c(i-1,j-1) + 1 & x_i = y_j \\ \max\big(c(i-1,j),\ c(i,j-1)\big) & x_i \ne y_j \end{cases}$$
- **Meaning:**
  - If the last characters match, some LCS uses them as its last character, so extend the LCS of both shorter prefixes.
  - If they don't match, at least one of $x_i$, $y_j$ isn't in the LCS, so drop it.
- **Why matching is always safe:** exchange argument. Any LCS that doesn't end with the pair $(x_i, y_j)$ can be modified to end with it without becoming shorter.
- **Base:** $c(i,0) = c(0,j) = 0$.
- **Cost:** $O(mn)$ time; $O(\min(m,n))$ space for the length only.
- **Reconstruction:** walk back from $(m,n)$ (worked example in [Algorithm Selection and Dynamic-Programming Tables](../04-algorithm-selection/01-algorithm-selection-and-dp-tables.md) §5.4).

**Proof.** Let $X_i = x_{1..i}$, $Y_j = y_{1..j}$, and let $Z = z_1..z_k$ be any common subsequence of $X_i$ and $Y_j$, embedded at positions $i_1 < \cdots < i_k$ in $X_i$ and $j_1 < \cdots < j_k$ in $Y_j$.

**Case $x_i = y_j$.**

- *$\ge$:* appending $x_i$ to an LCS of $(X_{i-1}, Y_{j-1})$ gives a common subsequence of length $c(i-1,j-1) + 1$.
- *$\le$:* delete $z_k$ from $Z$. The remainder is embedded at positions $< i_k \le i$ and $< j_k \le j$, so it's a common subsequence of $(X_{i-1}, Y_{j-1})$. Hence $k - 1 \le c(i-1,j-1)$.

**Case $x_i \ne y_j$.**

- *$\le$:* the pair $(i_k, j_k)$ can't be $(i, j)$, because $x_i \ne y_j$ would then be the same character $z_k$. So $i_k < i$, in which case $Z$ is a common subsequence of $(X_{i-1}, Y_j)$, or $j_k < j$, in which case it's one of $(X_i, Y_{j-1})$. Either way $k \le \max(c(i-1,j), c(i,j-1))$.
- *$\ge$:* a common subsequence of shorter prefixes is also a common subsequence of $X_i, Y_j$.

**Bases:** the empty prefix has only the empty common subsequence. $\blacksquare$

### DP-21 Edit distance (Levenshtein, general costs)

- **State:** $D(i,j)$ = minimum cost to transform $x_{1..i}$ into $y_{1..j}$.
- **Recurrence:**
$$D(i,j) = \min\begin{cases} D(i-1,j) + c_{\text{del}} & \text{delete } x_i \\ D(i,j-1) + c_{\text{ins}} & \text{insert } y_j \\ D(i-1,j-1) + c_{\text{sub}}\cdot[x_i \ne y_j] & \text{keep or substitute} \end{cases}$$
- **Meaning:** an optimal edit script handles the last characters with exactly one of these three operations.
- **Base:** $D(i,0) = i \cdot c_{\text{del}}$, $D(0,j) = j \cdot c_{\text{ins}}$.
- **Cost:** $O(mn)$. With the threshold "only distances $\le k$ matter", only a diagonal band of width $2k+1$ is needed, giving $O(k \min(m,n))$.

**Proof.** An **alignment** of $X_i$ and $Y_j$ is a sequence of columns, each of the form $(x, -)$ (delete), $(-, y)$ (insert) or $(x, y)$ (substitute or keep), that lists $X_i$ in order in the top row and $Y_j$ in order in the bottom row. Its cost is the sum of the column costs. Edit scripts in which each character is touched at most once correspond exactly to alignments, so $D(i,j)$ is the minimum alignment cost.

Partition the alignments by their **last column**:

- $(x_i, -)$: removing it is a bijection onto the alignments of $X_{i-1}, Y_j$;
- $(-, y_j)$: removing it gives the alignments of $X_i, Y_{j-1}$;
- $(x_i, y_j)$: removing it gives the alignments of $X_{i-1}, Y_{j-1}$.

The parts are disjoint, the maps are bijections, and the cost is additive over columns. Theorem 0.2 with $(\min, +)$ gives the recurrence. The bases are the all-delete and all-insert alignments.

**Band claim (unit costs).** If an alignment's path ever reaches a cell with $\lvert i - j\rvert > k$, it has used more than $k$ off-diagonal (insert/delete) columns, each costing at least 1. So any alignment of cost $\le k$ stays inside the band. $\blacksquare$

### DP-22 Longest common substring (contiguous)

- **State:** $C(i,j)$ = length of the longest common **suffix** of $x_{1..i}$ and $y_{1..j}$.
- **Recurrence:**
$$C(i,j) = \begin{cases} C(i-1,j-1) + 1 & x_i = y_j \\ 0 & \text{otherwise} \end{cases}, \qquad \text{ans} = \max_{i,j} C(i,j)$$
- **Difference from LCS:** contiguity means a mismatch **resets** to 0 instead of taking a max. The "ends exactly here" strengthening is the same idea as Kadane's.

**Proof.** $C(i,j)$ is the largest $\ell$ with $x_{i-\ell+1..i} = y_{j-\ell+1..j}$.

- If $x_i \ne y_j$, then no common suffix is non-empty, so $C = 0$.
- If $x_i = y_j$, a common suffix of length $\ell \ge 1$ is $x_i$ preceded by a common suffix of length $\ell - 1$ of $(X_{i-1}, Y_{j-1})$, so $C(i,j) = C(i-1,j-1) + 1$.

Every common substring is a common suffix of some prefix pair (the pair at which it ends), so the global maximum is $\max_{i,j} C(i,j)$. $\blacksquare$

### DP-23 Shortest common supersequence

- **Equation:**
$$\lvert\mathrm{SCS}(x, y)\rvert = m + n - \lvert\mathrm{LCS}(x, y)\rvert$$
- **Why:** the shared LCS characters are written once; every other character is written once each.

**Proof.**

**Lower bound.** Let $Z$ be a common supersequence, and fix embeddings of $X$ and $Y$ into $Z$. The positions of $Z$ used by both embeddings spell a common subsequence of $X$ and $Y$, so there are at most $\lvert\mathrm{LCS}\rvert$ of them. Every other position used by $X$ or $Y$ is used by exactly one of them. So $\lvert Z\rvert \ge m + n - \lvert\mathrm{LCS}\rvert$.

**Upper bound.** Merge $X$ and $Y$ along an LCS: write the characters of $X$ and $Y$ between consecutive LCS characters, then the shared LCS character once. The result has length exactly $m + n - \lvert\mathrm{LCS}\rvert$ and contains both strings. $\blacksquare$

### DP-24 Distinct subsequences (count occurrences of $t$ in $s$ as a subsequence)

- **State:** $N(i,j)$ = number of ways $t_{1..j}$ occurs as a subsequence of $s_{1..i}$.
- **Recurrence:**
$$N(i,j) = N(i-1,j) + [s_i = t_j]\cdot N(i-1,j-1)$$
- **Meaning:** either $s_i$ isn't used in the occurrence, or it matches $t_j$ (only possible if the characters are equal).
- **Base:** $N(i,0) = 1$ (the empty $t$ occurs once); $N(0,j) = 0$ for $j > 0$.
- **1D update:** iterate $j$ **descending** so that $N[j-1]$ is still the row $i-1$ value (§0.6).

**Proof.** An occurrence is an index tuple $i_1 < \cdots < i_j$ with $s_{i_t} = t_t$. Partition the occurrences in $s_{1..i}$ by whether $i_j = i$.

- **$i_j < i$:** these are exactly the occurrences in $s_{1..i-1}$.
- **$i_j = i$:** this requires $s_i = t_j$. Deleting the last index is a bijection onto the occurrences of $t_{1..j-1}$ in $s_{1..i-1}$.

The parts are disjoint and the maps are bijections, so the counts add. **Bases:** the empty tuple is the unique occurrence of the empty $t$, and a non-empty $t$ can't occur in an empty $s$. $\blacksquare$

### DP-25 Interleaving strings

- **State:** $I(i,j)$ = can $c_{1..i+j}$ be formed by interleaving $a_{1..i}$ and $b_{1..j}$?
- **Recurrence:**
$$I(i,j) = \big(I(i-1,j) \wedge a_i = c_{i+j}\big) \vee \big(I(i,j-1) \wedge b_j = c_{i+j}\big)$$
- **Meaning:** the last character of $c$ came from either $a$ or $b$.
- **Base:** $I(0,0) = $ true.
- **Precondition:** $\lvert c\rvert = \lvert a\rvert + \lvert b\rvert$.

**Proof.** An interleaving assigns each position of $c_{1..i+j}$ to $a$ or $b$, preserving each string's order. Position $i + j$ is assigned either to $a_i$ (requiring $a_i = c_{i+j}$, with the rest an interleaving of $a_{1..i-1}, b_{1..j}$) or to $b_j$ (symmetric). The interleaving exists iff one of these cases holds. That's the $\vee$ of the two terms; the overlap is harmless since $\vee$ is idempotent. $\blacksquare$

### DP-26 Wildcard matching (`?` and `*`)

- **State:** $M(i,j)$ = does $s_{1..i}$ match the pattern $p_{1..j}$?
- **Recurrence:**
$$M(i,j) = \begin{cases} M(i,j-1) \vee M(i-1,j) & p_j = \texttt{*} \\ M(i-1,j-1) & p_j = \texttt{?} \;\vee\; p_j = s_i \\ \text{false} & \text{otherwise} \end{cases}$$
- **Meaning of the `*` case:**
  - $M(i, j-1)$: the star matches the empty string.
  - $M(i-1, j)$: the star absorbs $s_i$ and may absorb more, so it stays at column $j$.
- **Base:** $M(0,0) = $ true; $M(i,0) = $ false for $i > 0$; $M(0,j) = M(0,j-1) \wedge p_j = \texttt{*}$.

**Proof.** A match assigns each pattern symbol $p_t$ a substring of $s$, consecutively: `?` and literals get length 1 (equal to the literal), and `*` gets any length $\ge 0$.

- **$p_j = \texttt{*}$:** the star's substring is either empty (so $p_{1..j-1}$ matches $s_{1..i}$, giving $M(i,j-1)$), or non-empty with last character $s_i$. Shortening it by that character leaves a valid assignment of $p_{1..j}$ to $s_{1..i-1}$, giving $M(i-1,j)$. Conversely, extending the star by one character turns any match counted by $M(i-1,j)$ into one for $(i,j)$.
- **$p_j$ is `?` or a literal:** its substring is exactly $s_i$, which needs $p_j \in \{\texttt{?}, s_i\}$, and the rest is $M(i-1,j-1)$.

**Bases:** an empty pattern matches only the empty string, and against the empty string only all-star patterns match. $\blacksquare$

### DP-27 Regular-expression matching (`.` and `x*`)

- **Recurrence:** let $\mathrm{eq}(a,b) \equiv b = \texttt{.} \vee a = b$. Then
$$M(i,j) = \begin{cases} M(i,j-2) \;\vee\; \big(i > 0 \wedge \mathrm{eq}(s_i, p_{j-1}) \wedge M(i-1,j)\big) & p_j = \texttt{*} \\ i > 0 \wedge \mathrm{eq}(s_i, p_j) \wedge M(i-1,j-1) & \text{otherwise} \end{cases}$$
- **Meaning:** `x*` is a unit of two pattern characters.
  - $M(i, j-2)$: zero copies of `x`.
  - Otherwise: one more copy of `x` consumes $s_i$, and the unit stays available.
- **Base:** $M(0,0) = $ true; $M(0,j) = (p_j = \texttt{*}) \wedge M(0, j-2)$.

**Proof.** Treat `x*` as one unit that matches $x^r$ for some $r \ge 0$ (where `.` matches any character).

- **$p_j = \texttt{*}$:** either $r = 0$ (the unit matches nothing, so $M(i,j-2)$), or $r \ge 1$. In the latter case the last copy matches $s_i$, which needs $\mathrm{eq}(s_i, p_{j-1})$, and removing that copy leaves the unit with $r - 1 \ge 0$ copies against $s_{1..i-1}$, giving $M(i-1, j)$. Conversely, either case yields a match.
- **Otherwise:** $p_j$ matches exactly $s_i$.

**Base:** against the empty string, only zero-copy units can match, so $M(0,j) = (p_j = \texttt{*}) \wedge M(0, j-2)$. $\blacksquare$

### DP-28 Global alignment (Needleman–Wunsch)

- **State:** $F(i,j)$ = best alignment score of $x_{1..i}$ and $y_{1..j}$, with substitution score $\sigma$ and gap penalty $g < 0$.
- **Recurrence:**
$$F(i,j) = \max\big(F(i-1,j-1) + \sigma(x_i, y_j),\ F(i-1,j) + g,\ F(i,j-1) + g\big)$$
- **Base:** $F(i,0) = ig$, $F(0,j) = jg$.
- **Relation:** this is edit distance (DP-21) with scores instead of costs (max instead of min).

**Proof.** This is the same alignment decomposition as DP-21, with score $\sigma$ for a $(x,y)$ column and $g$ for a gap column, maximised. Score is additive over columns and $\max$ distributes over $+$, so Theorem 0.2 with $(\max, +)$ applies. $\blacksquare$

### DP-29 Local alignment (Smith–Waterman)

- **Recurrence:**
$$H(i,j) = \max\big(0,\ H(i-1,j-1) + \sigma(x_i,y_j),\ H(i-1,j) + g,\ H(i,j-1) + g\big), \qquad \text{ans} = \max_{i,j} H(i,j)$$
- **Meaning:** the extra $0$ option means "start a fresh alignment here". It plays the same role as $a_i$ alone in Kadane.
- **Base:** $H(i,0) = H(0,j) = 0$.

**Proof.** $H(i,j)$ is the best score of an alignment of a suffix of $X_i$ with a suffix of $Y_j$; the empty alignment scores $0$. A non-empty such alignment has a last column of one of the three types, and removing it leaves an alignment of suffixes of the shorter prefixes (possibly empty). This gives the three non-zero terms, and the empty alignment gives the $0$.

Every local alignment (a pair of substrings) ends at some $(i,j)$, so the answer is $\max_{i,j} H(i,j)$. $\blacksquare$

## Extended recurrences with equational proofs (DP-220 … DP-234)

### DP-220 Longest repeating subsequence

**Definition.** The longest string that occurs as a subsequence of $s$ at two index sequences $(i_t)$ and $(j_t)$ with $i_t \ne j_t$ for every $t$.

**Recurrence.**
$$R(i,j) = \begin{cases} R(i-1,j-1) + 1 & s_i = s_j,\ i \ne j \\ \max\big(R(i-1,j),\ R(i,j-1)\big) & \text{otherwise} \end{cases}$$

**Proof.** This is DP-20's proof applied to $(X, Y) = (s, s)$, where the set of admissible matched pairs is $\{(i,j) : s_i = s_j,\ i \ne j\}$. The proof of DP-20 uses only "the last pair $(i,j)$ can be matched iff it's admissible", so it carries over unchanged. $\blacksquare$

### DP-221 Minimum ASCII delete sum to make two strings equal

**Definition.** $D(i,j)$ = minimum total code of the characters deleted from $x_{1..i}$ and $y_{1..j}$ so that the remainders are equal.

**Recurrence.**
$$D(i,j) = \min\Big(D(i-1,j) + x_i,\ \ D(i,j-1) + y_j,\ \ [x_i = y_j]\,?\,D(i-1,j-1) : \infty\Big)$$
$$D(i, 0) = \sum_{t \le i} x_t, \qquad D(0, j) = \sum_{t \le j} y_t$$

**Proof.**
$$\begin{aligned}
&\text{(P)}\quad \text{the solutions are alignments with columns } (x,-), (-,y), \text{ and } (x,y) \text{ only when } x = y \text{ (no substitutions)} \\
&\text{(B)}\quad \text{last column removal, with cost} = \text{cost}' + \{x_i,\ y_j,\ 0\} \\
&\text{(R)}\quad \text{Theorem 0.2 with } (\min, +).
\end{aligned}$$
**Equivalent form:** $D(m,n) = \sum x + \sum y - 2\,\mathrm{W}$, where $\mathrm{W}$ is the maximum code-weight of a common subsequence. Kept characters are exactly the matched columns. $\blacksquare$

### DP-222 Count palindromic substrings

**Equation.**
$$N = \sum_{1 \le i \le j \le n} \mathrm{pal}(i,j)$$
with $\mathrm{pal}$ from DP-52.

**Proof.** Substrings correspond bijectively to pairs $(i,j)$ with $i \le j$. Summing the indicator counts exactly the palindromic ones. $\blacksquare$

### DP-223 Count palindromic subsequences (as index sets)

**Definition.** $C(i,j)$ = number of non-empty index sets $I \subseteq [i,j]$ whose subsequence is a palindrome.

**Recurrence.**
$$C(i,j) = C(i+1,j) + C(i,j-1) - C(i+1,j-1) + [s_i = s_j]\big(C(i+1,j-1) + 1\big)$$
$$C(i,i) = 1, \qquad C(i,i-1) = 0$$

**Proof.** Let $\mathcal P$ be the palindromic index sets in $[i,j]$.
$$\begin{aligned}
&(1)\quad \mathcal P = \underbrace{\{I : i \notin I\} \cup \{I : j \notin I\}}_{A \,\cup\, B} \;\uplus\; \{I : i, j \in I\} \\
&(2)\quad \lvert A\rvert = C(i+1,j), \quad \lvert B\rvert = C(i,j-1), \quad \lvert A \cap B\rvert = C(i+1,j-1) \\
&(3)\quad \lvert A \cup B\rvert = C(i+1,j) + C(i,j-1) - C(i+1,j-1) \quad \text{(inclusion–exclusion)} \\
&(4)\quad \text{If } i, j \in I, \text{ they're the outermost indices, so } I \text{ is a palindrome iff } s_i = s_j \\
&\qquad \text{and } I \setminus \{i,j\} \text{ is a palindromic set in } [i+1, j-1] \text{ or empty: } C(i+1,j-1) + 1 \text{ choices.}
\end{aligned}$$
$\blacksquare$

### DP-224 Scramble string

**Definition.** $t$ is a scramble of $s$ if $s = t$, or if for some split $s = s_1 s_2$ with both parts non-empty, $t = t_1 t_2$ where $t_1, t_2$ are scrambles of $s_1, s_2$ (no swap) or of $s_2, s_1$ (swap). Let $S(i,j,\ell)$ = "is $t_{j..j+\ell-1}$ a scramble of $s_{i..i+\ell-1}$?"

**Recurrence.**
$$S(i,j,\ell) = \bigvee_{k=1}^{\ell-1} \Big[\big(S(i,j,k) \wedge S(i+k, j+k, \ell-k)\big) \vee \big(S(i, j+\ell-k, k) \wedge S(i+k, j, \ell-k)\big)\Big]$$
$$S(i,j,1) = [s_i = t_j]$$

**Cost:** $O(n^4)$.

**Proof.** The recurrence is the recursive definition with the outermost split at $k$:

- without a swap, $s$'s first $k$ characters map to $t$'s first $k$;
- with a swap, $s$'s first $k$ characters map to $t$'s last $k$.

Strong induction on $\ell$ shows that the table equals the definition. $\blacksquare$

### DP-225 LCS of three strings

**Recurrence.**
$$c(i,j,k) = \begin{cases} c(i-1,j-1,k-1) + 1 & x_i = y_j = z_k \\ \max\big(c(i-1,j,k),\ c(i,j-1,k),\ c(i,j,k-1)\big) & \text{otherwise} \end{cases}$$

**Proof.** This is the DP-20 argument with three embeddings.
$$\begin{aligned}
&\text{All equal: delete the last character of a common subsequence. Its embedding ends at positions} \le (i,j,k), \\
&\qquad \text{so the remainder fits in } (i-1, j-1, k-1), \text{ and appending the common character gives the reverse bound.} \\
&\text{Not all equal: the last embedded triple can't be } (i,j,k), \text{ so at least one coordinate is unused.}
\end{aligned}$$
**Cost:** $O(mnp)$. $\blacksquare$

### DP-226 Optimal string alignment (edit distance + adjacent transposition)

**Recurrence.**
$$D(i,j) = \min\big(\text{the three DP-21 terms},\ \ [x_i = y_{j-1} \wedge x_{i-1} = y_j]\,?\,D(i-2,j-2) + c_t : \infty\big)$$

**Proof.** OSA solutions are alignments with an extra column type, a 2×2 block "swap $x_{i-1} x_i$ into $y_{j-1} y_j$", where no character is edited again after being moved. Partition by the last column or block, as in DP-21. The extra block removes two characters from each string at cost $c_t$.

**Caveat.** OSA doesn't satisfy the triangle inequality, so it isn't a metric. The unrestricted Damerau distance needs an extra "last occurrence" table. $\blacksquare$

### DP-227 Longest string chain (add one letter at a time)

**Definition.** $L(w)$ = longest chain $w_1 \to \cdots \to w$ of words in the set, where each word is the previous one with one letter inserted.

**Recurrence.**
$$L(w) = 1 + \max\big(\{0\} \cup \{L(w^{(-p)}) : w^{(-p)} \in \text{set}\}\big)$$
where $w^{(-p)}$ is $w$ with position $p$ deleted. Process the words in increasing length.

**Proof.** Partition the chains by their second-to-last word, which must be some $w^{(-p)}$ in the set. Removing $w$ maps chains onto chains ending at that word, and the length drops by 1. Theorem 0.2 with $(\max, +)$ applies. Since length strictly increases along a chain, ordering by length is topological.

**Cost:** $O(\sum_w \lvert w\rvert^2)$ with hashing. $\blacksquare$

### DP-228 Number of distinct subsequences (including empty)

**Recurrence.**
$$D(i) = 2D(i-1) - D\big(\mathrm{prev}(i) - 1\big), \qquad D(0) = 1$$
where $\mathrm{prev}(i)$ is the last index $< i$ with $s_{\mathrm{prev}} = s_i$, and the subtracted term is $0$ if there's none.

**Proof.** Let $\mathcal T_i$ be the set of distinct subsequences (as strings) of $s_{1..i}$, and $c = s_i$.
$$\begin{aligned}
&(1)\quad \mathcal T_i = \mathcal T_{i-1} \cup \{t\,c : t \in \mathcal T_{i-1}\} \\
&(2)\quad t \mapsto t\,c \text{ is injective, so } \lvert\{t\,c\}\rvert = D(i-1) \\
&(3)\quad \mathcal T_{i-1} \cap \{t\,c\} = \{u\,c : u \in \mathcal T_{p-1}\}, \text{ where } p = \mathrm{prev}(i): \\
&\qquad \text{a subsequence of } s_{1..i-1} \text{ ending in } c \text{ can be re-embedded with its last character at } p \\
&\qquad \text{(the rightmost } c \text{ before } i), \text{ so its prefix lies in } s_{1..p-1}; \text{ conversely, } u\,c \text{ embeds with } c \text{ at } p. \\
&(4)\quad D(i) = D(i-1) + D(i-1) - D(p-1) \quad \text{(inclusion–exclusion)}
\end{aligned}$$
$\blacksquare$

### DP-229 Edit distance with only insertions and deletions

**Equation.**
$$D = m + n - 2\,\mathrm{LCS}(x, y)$$

**Proof.**
$$\begin{aligned}
&(1)\quad \text{A solution is an alignment with no substitution columns. Let } M \text{ be its number of matched } (x,y) \text{ columns.} \\
&(2)\quad \text{The matched columns spell a common subsequence, so } M \le \mathrm{LCS}. \\
&(3)\quad \text{Cost} = (m - M) + (n - M), \text{ which is decreasing in } M. \\
&(4)\quad \text{Aligning along an LCS achieves } M = \mathrm{LCS}, \text{ so } D = m + n - 2\,\mathrm{LCS}.
\end{aligned}$$
$\blacksquare$

### DP-230 Number of word-break segmentations

**Recurrence.**
$$W(i) = \sum_{j = \max(0, i-L)}^{i-1} W(j)\,\big[s_{j+1..i} \in \mathcal D\big], \qquad W(0) = 1$$

**Proof.** A segmentation is determined by its cut positions. Partitioning by the last cut $j$ is disjoint, and removing the last word is a bijection onto the segmentations of $s_{1..j}$. Theorem 0.2 with $(+, \times)$ applies.

**Note:** this counts segmentations, not distinct word sequences. If two dictionary words are equal they're the same entry, so the two notions coincide. $\blacksquare$

### DP-231 Split a string into exactly $t$ valid parts (e.g. IP addresses)

**Recurrence.**
$$N(i, t) = \sum_{\ell \in \Lambda} N(i - \ell,\ t - 1)\,\big[\mathrm{valid}(s_{i-\ell+1..i})\big], \qquad N(0,0) = 1$$
where $\Lambda$ is the set of allowed part lengths.

**Proof.** Partition by the length of the last part; the rest has exactly $t - 1$ parts. This is DP-230 with a part counter. $\blacksquare$

### DP-232 Number of interleavings

**Recurrence.**
$$N(i,j) = N(i-1,j)\,[a_i = c_{i+j}] + N(i,j-1)\,[b_j = c_{i+j}], \qquad N(0,0) = 1$$

**Proof.** An interleaving is a source assignment for each position of $c$. Partitioning by the source of position $i + j$ is disjoint, and removing it is a bijection, so the counts add (Theorem 0.2 with $(+,\times)$). DP-25 is the $(\vee, \wedge)$ image of this. $\blacksquare$

### DP-233 Wildcard matching with `+` (one or more of any character)

**Recurrence.** For $p_j = \texttt{+}$:
$$M(i,j) = i \ge 1 \wedge \big(M(i-1, j-1) \vee M(i-1, j)\big)$$
The other cases are as in DP-26.

**Proof.** `+` matches a substring of length $\ge 1$.
$$\begin{aligned}
&\text{(P)}\quad \text{length exactly } 1 \;\vee\; \text{length} \ge 2 \\
&\text{(B)}\quad \text{length 1: } p_{1..j-1} \text{ matches } s_{1..i-1}; \quad \text{length} \ge 2\text{: shorten by } s_i, \text{ and the length stays} \ge 1, \text{ so } p_{1..j} \text{ matches } s_{1..i-1} \\
&\text{(R)}\quad M(i,j) = M(i-1,j-1) \vee M(i-1,j), \text{ for } i \ge 1
\end{aligned}$$
Equivalently, `+` = `?*` as languages. $\blacksquare$

### DP-234 Minimum flips to make a binary string monotone ($0^*1^*$)

**Recurrence.** Let $o(i)$ = number of 1s in $s_{1..i}$. Then
$$F(i) = \min\big(F(i-1) + [s_i = 0],\ \ o(i)\big), \qquad F(0) = 0$$

**Proof.** A target is $0^p 1^{i-p}$ for some $p \in [0, i]$.
$$\begin{aligned}
&\text{(P)}\quad p = i \text{ (all zeros) } \;\uplus\; p < i \text{ (position } i \text{ is in the 1-block)} \\
&\text{(B)}\quad p = i: \text{cost} = o(i). \quad p < i: \text{cost} = [s_i = 0] + \text{cost of } 0^p 1^{i-1-p} \text{ on } s_{1..i-1} \\
&\text{(R)}\quad F(i) = \min\Big(o(i),\ [s_i = 0] + \min_{p \le i-1} \mathrm{cost}_{i-1}(p)\Big) = \min\big(o(i),\ F(i-1) + [s_i = 0]\big)
\end{aligned}$$
$\blacksquare$
