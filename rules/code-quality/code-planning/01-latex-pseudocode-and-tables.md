# Typesetting: Pseudocode, Equations and Tables in LaTeX

> This is the writing style used throughout the handbook: academic pseudocode **without line numbers**, plus the equations and planning tables that accompany it. Pick **one** pseudocode package per document; `algpseudocode` and `algorithm2e` conflict if loaded together.

---

## 1. Choosing a pseudocode package

| | Style A: `algorithm` + `algpseudocode` | Style B: `algorithm2e` |
|---|---|---|
| Block end | Explicit `end if` / `end for` | Vertical scope lines, no `end` |
| Comments | Right-aligned ▷ | `//` |
| Common in | IEEE / ACM / NeurIPS papers, CLRS-like look | Theses, European venues |
| Best for | Proofs that cite the closing lines | Deeply nested algorithms |
| No line numbers | `\begin{algorithmic}` (omit `[1]`) | Omit the `linesnumbered` option |

---

## 2. Preambles

**Style A**

```latex
\usepackage{amsmath,amssymb}
\usepackage{algorithm}
\usepackage{algpseudocode}
\algrenewcommand\algorithmicrequire{\textbf{Input:}}
\algrenewcommand\algorithmicensure{\textbf{Output:}}
```

**Style B**

```latex
\usepackage{amsmath,amssymb}
\usepackage[ruled,vlined]{algorithm2e}
\SetKwInOut{Input}{Input}\SetKwInOut{Output}{Output}
\SetFuncSty{textsc}\SetCommentSty{textit}
\DontPrintSemicolon
```

---

## 3. Construct reference

| Construct | Style A | Style B |
|---|---|---|
| Wrapper | `\begin{algorithm}[H]` + `\begin{algorithmic}` | `\begin{algorithm}[H]` |
| Title | `\caption{\textsc{Name}$(A, n)$}` | same |
| Input | `\Require text` | `\Input{text}` |
| Output | `\Ensure text` | `\Output{text}` |
| Statement | `\State $x \gets 0$` | `$x \leftarrow 0$\;` |
| If | `\If{c}` … `\EndIf` | `\If{c}{…}` |
| If / else | `\If{c}` … `\Else` … `\EndIf` | `\eIf{c}{…}{…}` |
| Else-if | `\ElsIf{c}` | `\uIf{c}{…}` `\uElseIf{c}{…}` `\Else{…}` |
| For | `\For{$i \gets 1$ \textbf{to} $n$}` … `\EndFor` | `\For{$i \leftarrow 1$ \KwTo $n$}{…}` |
| For each | `\ForAll{$x \in S$}` … `\EndFor` | `\ForEach{$x \in S$}{…}` |
| While | `\While{c}` … `\EndWhile` | `\While{c}{…}` |
| Repeat-until | `\Repeat` … `\Until{c}` | `\Repeat{c}{…}` |
| Return | `\State \Return $x$` | `\Return{$x$}` |
| Call | `\Call{Append}{$L, x$}` | `\SetKwFunction{Append}{Append}` then `\Append{$L, x$}\;` |
| Comment | `\Comment{text}` | `\tcp*{text}` |
| Procedure | `\Procedure{Name}{$args$}` … `\EndProcedure` | `\SetKwProg{Fn}{Function}{}{end}` then `\Fn{\Name{$args$}}{…}` |
| Invariant note | `\Statex \textit{Invariant: } $I$` | `\tcc{Invariant: $I$}` |

**Rules:**

- In Style A, every line starts with a command (`\State`, `\If`, …).
- In Style B, every simple statement ends with `\;`.
- All math goes in `$…$`. Use `\gets`/`\leftarrow` for assignment and `\le`, `\ge`, `\ne` for comparisons.

---

## 4. Pseudocode conventions (what to write, not how to typeset it)

| Convention | Rule |
|---|---|
| Name | Small caps with parameters: `\textsc{Merge-Intervals}$(A, n)$` |
| Input/Output | Pre- and post-conditions in words + math, before the body |
| Arrays | 1-indexed; subarrays written `$A[i..j]$` |
| Attributes | `$x.key$`, `$x.next$`; null is `\textsc{nil}` |
| Abstraction level | One level per block; domain verbs ("sort $A$ by $s$") instead of implementation detail |
| Comments | Only for cost (`$\Theta(n\lg n)$`) and non-obvious reasoning |
| Invariants | Stated in the text or as a comment directly above the loop |

---

## 5. Equations

### 5.1 Environments

| Purpose | Environment | Example |
|---|---|---|
| Single display equation | `\[ … \]` or `equation*` | `\[ T(n) = \sum_i c_i t_i \]` |
| Aligned derivation | `align*` | Align on `&=` |
| Case-defined recurrence | `cases` inside math | see below |
| Numbered, referenceable | `equation` + `\label{eq:x}` | `\eqref{eq:x}` |

**Recurrence (cases):**

```latex
\[
c[i][j] =
\begin{cases}
0 & i = 0 \text{ or } j = 0\\
c[i-1][j-1] + 1 & x_i = y_j\\
\max\bigl(c[i-1][j],\, c[i][j-1]\bigr) & \text{otherwise}
\end{cases}
\]
```

**Aligned derivation:**

```latex
\begin{align*}
T(n) &= \Theta(n \lg n) + c_6 n + c_7(n-1) + c_8 k + c_9(n-1-k) + O(1)\\
     &= \Theta(n \lg n)
\end{align*}
```

### 5.2 Symbol reference

| Meaning | LaTeX | Renders |
|---|---|---|
| Assignment | `\gets`, `\leftarrow` | $\gets$ |
| Logical and / or / not | `\wedge`, `\vee`, `\neg` | $\wedge\ \vee\ \neg$ |
| Implies / iff | `\Rightarrow`, `\iff` | $\Rightarrow\ \iff$ |
| Quantifiers | `\forall`, `\exists` | $\forall\ \exists$ |
| Sets | `\cup`, `\cap`, `\setminus`, `\emptyset`, `\subseteq` | $\cup\ \cap\ \setminus\ \emptyset\ \subseteq$ |
| Cardinality | `\lvert X \rvert` | $\lvert X\rvert$ |
| Floor / ceiling | `\lfloor x \rfloor`, `\lceil x \rceil` | $\lfloor x\rfloor\ \lceil x\rceil$ |
| Binomial | `\binom{n}{k}` | $\binom{n}{k}$ |
| Asymptotics | `O`, `\Omega`, `\Theta` | $O\ \Omega\ \Theta$ |
| log base 2 | `\lg` | $\lg$ |
| Hoare triple | `\{P\}\; S \;\{Q\}` | $\{P\}\,S\,\{Q\}$ |
| Iverson bracket | `[x_i \ne y_j]` | $[x_i \ne y_j]$ |

---

## 6. Planning tables in LaTeX

Use `booktabs` (`\toprule`, `\midrule`, `\bottomrule`) and no vertical rules, except in a decision table, where one rule separates the stub from the entries.

```latex
\usepackage{booktabs}
\usepackage{amssymb}   % \checkmark
```

### 6.1 Truth table

```latex
\begin{tabular}{ccc|c}
\toprule
$V$ & $D$ & $T$ & $f = V \wedge \neg D \wedge T$\\
\midrule
0 & 0 & 0 & 0\\
1 & 0 & 1 & 1\\
% … remaining rows …
\bottomrule
\end{tabular}
```

### 6.2 Decision table (reduced)

```latex
\begin{tabular}{l|cccc}
\toprule
 & $R_1$ & $R_2$ & $R_3$ & $R_4$\\
\midrule
$V$ valid     & N & Y & Y & Y\\
$D$ duplicate & -- & Y & N & N\\
$T$ on time   & -- & -- & Y & N\\
\midrule
Dead-letter   & $\times$ & & & \\
Drop + count  & & $\times$ & & \\
Write main    & & & $\times$ & \\
Write late    & & & & $\times$\\
\midrule
$\mathrm{cov}(r)$ & 4 & 2 & 1 & 1\\
\bottomrule
\end{tabular}
```

### 6.3 Invariant table

```latex
\begin{tabular}{lp{7cm}}
\toprule
Part & Statement $I(i)$\\
\midrule
(a) & $L$ sorted, disjoint, $\forall x \in L : x.e < cur.s$\\
(b) & $\bigcup L \cup cur = \bigcup_{k<i} A[k]$\\
Variant & $V = n + 1 - i$\\
\bottomrule
\end{tabular}
```

### 6.4 DP fill table with arrows

```latex
\begin{tabular}{c|ccccc}
 & $\varepsilon$ & B & D & C & B\\
\midrule
$\varepsilon$ & 0 & 0 & 0 & 0 & 0\\
A & 0 & 0 & 0 & 0 & 0\\
B & 0 & $1^{\nwarrow}$ & $1^{\leftarrow}$ & $1^{\leftarrow}$ & $1^{\nwarrow}$\\
C & 0 & $1^{\uparrow}$ & $1^{\uparrow}$ & $2^{\nwarrow}$ & $2^{\leftarrow}$\\
B & 0 & $1^{\nwarrow}$ & $1^{\uparrow}$ & $2^{\uparrow}$ & $3^{\nwarrow}$\\
\end{tabular}
```

### 6.5 State-transition table

```latex
\begin{tabular}{l|ccc}
\toprule
State $\backslash$ Event & acquire & release & ttl\_elapsed\\
\midrule
Free    & Held / grant  & Free / err    & Free / --\\
Held    & Held / reject & Free / ok     & Expired / notify\\
Expired & Held / grant  & Expired / late & Expired / --\\
\bottomrule
\end{tabular}
```

---

## 7. Full example: the academic write-up order

| Section | Content |
|---|---|
| Problem | Input/Output in set notation ([The 10-Phase Planning Method](../01-foundations/01-planning-method.md) §2) |
| Lemma | Key structural fact + proof |
| Algorithm | Unnumbered pseudocode block |
| Correctness | Invariant table + Init / Maint / Term / Variant |
| Analysis | Line-cost table → $T(n)$; space |
| Tables | Decision table / truth table / DP table as needed |

### 7.1 Unnumbered Style A source

```latex
\begin{algorithm}[H]
\caption{\textsc{Merge-Intervals}$(A, n)$}
\begin{algorithmic}
\Require array $A[1..n]$ of intervals, each with $A[i].s \le A[i].e$
\Ensure disjoint intervals $L$, sorted by $s$, with $\bigcup L = \bigcup_i A[i]$
\If{$n = 0$} \State \Return $\emptyset$ \EndIf
\State sort $A[1..n]$ by $s$ \Comment{$\Theta(n \lg n)$}
\State $L \gets \emptyset$;\; $cur \gets A[1]$
\For{$i \gets 2$ \textbf{to} $n$}
    \If{$A[i].s \le cur.e$}
        \State $cur.e \gets \max(cur.e,\, A[i].e)$
    \Else
        \State \Call{Append}{$L, cur$};\; $cur \gets A[i]$
    \EndIf
\EndFor
\State \Call{Append}{$L, cur$}
\State \Return $L$
\end{algorithmic}
\end{algorithm}
```

### 7.2 Unnumbered Style B source

```latex
\begin{algorithm}[H]
\caption{\textsc{Merge-Intervals}$(A, n)$}
\SetKwFunction{Append}{Append}
\Input{array $A[1..n]$ of intervals, each with $A[i].s \le A[i].e$}
\Output{disjoint intervals $L$, sorted by $s$, with $\bigcup L = \bigcup_i A[i]$}
\BlankLine
\If{$n = 0$}{\Return{$\emptyset$}}
sort $A[1..n]$ by $s$ \tcp*{$\Theta(n \lg n)$}
$L \leftarrow \emptyset$;\; $cur \leftarrow A[1]$\;
\For{$i \leftarrow 2$ \KwTo $n$}{
    \eIf{$A[i].s \le cur.e$}{
        $cur.e \leftarrow \max(cur.e,\, A[i].e)$\;
    }{
        \Append{$L, cur$};\; $cur \leftarrow A[i]$\;
    }
}
\Append{$L, cur$}\;
\Return{$L$}
\end{algorithm}
```

---

## 8. Typesetting checklist

| Check | Rule |
|---|---|
| One package | Never load `algpseudocode` and `algorithm2e` together |
| No numbers | Style A: no `[1]`; Style B: no `linesnumbered` |
| Math mode | Every variable in `$…$` |
| Assignment | `\gets` / `\leftarrow`, never `=` |
| Procedures | Small caps via `\Call` or `\SetKwFunction` |
| Tables | `booktabs`; vertical rule only for the stub of decision and state tables |
| Labels | `\label{alg:…}`, `\label{eq:…}`, `\label{tab:…}` for cross-references |
