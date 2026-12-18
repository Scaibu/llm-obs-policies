# DC Contract · Part IV · Interfaces between sub-problems

Dec 17, 2026 · @Chief

**A seam is only as good as the written promise across it: every interface is fixed, named and testable before either side starts, and nothing crosses a seam except through it.** Most failed merges are interface failures that were visible on day one. Rules DC-35 to DC-44. Part of the Decomposition Contract v1.0.

## IV.1 What crosses a seam

Agents tend to think only data crosses a seam. Six kinds of thing cross it, and each one has to be written down:

| Kind | Example | Failure when unwritten |
| --- | --- | --- |
| Data | A list of records with named fields | Consumer reads a field the producer never fills |
| Artifacts | A file, a document, a patch, a table | Consumer expects a different format or location |
| Meaning | What “done”, “valid” or “rejected” means on each side | Same word, two meanings; merge looks right and is wrong |
| Assumptions | “Input is sorted”, “IDs are unique” | Producer stops guaranteeing something the consumer silently relied on |
| Timing | When the output is available, whether it can change later | Consumer starts on a draft that the producer then rewrites |
| Failure | What a failed or partial output looks like | Consumer treats a partial result as complete |

The Harmonization contract records a real case of the meaning row: one word meant a value outcome in one contract and a terminal error in another, and the combination resolved to the wrong behavior (Harmonization III.1). The same failure happens between sub-problems, and the rule against it is DC-36.

## IV.2 The interface contract

Every seam has one interface contract, owned by the parent node that made the cut. Its full YAML form is Y.4. The fields:

| Field | Content |
| --- | --- |
| `id` | Stable identifier, unique in the decomposition record |
| `producer` | The one node that writes the output (DC-24) |
| `consumers` | Every node that reads it |
| `items` | Each item: name, shape, meaning in one sentence, allowed values, invariants |
| `pre` | What must be true of the inputs for the producer to promise anything |
| `post` | What the producer guarantees about the output when it reports success |
| `failures` | Each failure kind the producer can return, and what each consumer does with it |
| `assumptions` | Ledger IDs of assumptions that cross the seam |
| `golden` | At least one concrete example of a valid output, used by both sides as a test |
| `version` | Version of this contract; see IV.5 |
| `stability` | `fixed` once a consumer has started; `draft` before |

The contract is a Hoare triple at the scale of a sub-problem: if the precondition holds before the producer runs, the postcondition holds after it reports success.

```latex
\{\,\mathrm{pre}_I\,\}\ \ P_{\mathrm{producer}}\ \ \{\,\mathrm{post}_I\,\}
\qquad\qquad
\mathrm{post}_I \Rightarrow \mathrm{pre}_{\mathrm{consumer}}
```

The right-hand obligation is the one that is usually forgotten: the producer’s guarantee must imply what the consumer needs. If it does not, the seam is open and the merge will fail. The record check of DC-35 compares the two lists item by item.

## IV.3 Interface first

The interface is written before either side is solved, for three reasons:

1. **Parallel work.** Once the interface and its golden example exist, the consumer can work against a stub while the producer works for real (DC-44).
2. **Early disagreement.** Writing the interface forces the two sides to agree on meaning when agreement is cheap, not at merge time when it is expensive.
3. **A test before the code.** The golden example is an acceptance test for the producer and a fixture for the consumer.

## IV.4 Narrow interfaces

A good interface exposes decisions that are unlikely to change and hide decisions that are likely to change. Every exposed item is a promise; every promise is a constraint on the future. The agent removes from an interface any item that no consumer needs, and it prefers one meaningful item (“the list of failing tests”) over several raw ones (“the full log, the exit code and the test names”) when the consumer only needs the meaning.

## IV.5 Changing an interface

Interfaces change. The question is whether the change is safe for the consumers already working against it.

| Change | Kind | Required action |
| --- | --- | --- |
| Add an optional item | Compatible | Bump minor version; notify consumers |
| Narrow a precondition the consumer already meets | Compatible | Bump minor version; notify consumers |
| Remove an item, rename it, change its meaning or shape | Breaking | Bump major version; every consumer’s verification reopens; their witnesses are void until re-run |
| Weaken a postcondition | Breaking | As above |
| Add a failure kind | Breaking | As above, because consumers must handle it |

A breaking change after consumers have started is a backtrack event at the parent (Part VIII): the parent decides whether to change the interface or change the producer so the old interface holds.

## IV.6 Validate at the seam

The receiving side validates every output against the interface contract before it uses the output. The producer’s own report of success is not enough, because the producer is checking its own work. Validation covers the shape of every item, the stated invariants, and the golden example as a regression test. A failed validation is returned to the producer as a defect with the failing item named.

## IV.7 Diagrams and critical equations

**An interface at work.** The producer promises, the receiver checks, and nothing unchecked crosses the seam.

```mermaid
sequenceDiagram
  participant Pr as Producer node
  participant I as Interface contract (versioned)
  participant Rc as Receiving node
  Pr->>I: output, interface version
  I->>I: validate schema, preconditions,<br/>golden example still passes
  alt valid
    I->>Rc: accepted value
    Rc->>Rc: use it; assumptions about it go to the ledger
  else invalid
    I-->>Pr: rejected, with the failed check
    Note over Pr,Rc: receiver never repairs bad input silently (IV.6)
  end
```

**Changing an interface (IV.5).**

```mermaid
flowchart TD
  CH[Proposed change] --> Q{Pre weaker or equal<br/>and Post stronger or equal?}
  Q -- yes --> NB[Compatible: minor version,<br/>consumers keep working]
  Q -- no --> BR[Breaking: major version]
  BR --> NT[Notify every consumer,<br/>add the change to the re-plan triggers]
  NT --> RP[Re-plan affected subtree (V.8)]
```

**E1 The interface as a contract.** Producer i guarantees postcondition Postᵢ on its output whenever its input meets Preᵢ. The receiver j may rely only on what is written:

```latex
\{\mathrm{Pre}_i\}\ \mathrm{op}_i\ \{\mathrm{Post}_i\}, \qquad \mathrm{Post}_i \Rightarrow \mathrm{Pre}_j \quad \text{for every edge } (i \to j) \in E
```

The second condition is the seam check: where it fails, the decomposition is unsound before any work starts.

**E2 Assume and guarantee.** Each child is solved against assumptions about its neighbours. The children compose when every assumption is discharged by another child’s guarantee or by the given state:

```latex
\frac{A_1 \vdash G_1 \qquad A_2 \vdash G_2 \qquad G_2 \wedge S_0 \Rightarrow A_1 \qquad G_1 \wedge S_0 \Rightarrow A_2}{S_0 \vdash G_1 \wedge G_2}
```

When the discharge is circular (each assumes the other), the rule holds only with an induction over rounds or time; otherwise the cycle is broken as V.2 says.

**E3 Compatible change (IV.5).** A new version may accept more and must promise at least as much:

```latex
\mathrm{compatible}(v_{\mathrm{new}}, v_{\mathrm{old}}) \iff \big(\mathrm{Pre}_{\mathrm{old}} \Rightarrow \mathrm{Pre}_{\mathrm{new}}\big) \wedge \big(\mathrm{Post}_{\mathrm{new}} \Rightarrow \mathrm{Post}_{\mathrm{old}}\big)
```

**E4 Narrow interfaces limit coupling (IV.4).** What one side can learn about the other is bounded by what the interface can carry. With Σ the set of values the interface admits:

```latex
I(X_i ; X_j) \;\le\; H(\text{interface}) \;\le\; \log_2 |\Sigma|
```

Every field added widens Σ and lets more of one side’s choices leak into the other. That is the information-theoretic reason for `dc.atom_max_interface_items`.

**E5 How many seams there are.** Among n siblings, a mesh of direct interfaces has up to n(n − 1)/2 seams to keep consistent; routing them through one shared, versioned interface cuts this to n:

```latex
|\mathrm{seams}_{\mathrm{mesh}}| = \binom{n}{2} = \frac{n(n-1)}{2}, \qquad |\mathrm{seams}_{\mathrm{hub}}| = n
```

With 7 children: 21 against 7.

**E6 Validation at the receiver (IV.6).** Acceptance is a conjunction; anything not described is rejected, not guessed at:

```latex
\mathrm{accept}_j(x) \iff \mathrm{schema}(x) \wedge \mathrm{Pre}_j(x) \wedge \mathrm{version}(x) \in \mathrm{supported}_j
```

**E7 The golden example as an anchor (DC-39).** The example pins down meaning where words are ambiguous; it is part of every check:

```latex
\mathrm{op}_i(x_{\mathrm{gold}}) = y_{\mathrm{gold}} \;\wedge\; \mathrm{Post}_i(x_{\mathrm{gold}}, y_{\mathrm{gold}})
```

## IV.8 Rules

| ID | Rule | Level | Mode | Check |
| --- | --- | --- | --- | --- |
| DC-35 | Every seam has a written interface contract with every field of IV.2 before either side starts, and the record shows that the producer’s postcondition implies each consumer’s precondition | 2 | MUST | R |
| DC-36 | Every item that crosses a seam has exactly one meaning, written in the contract. A word with two meanings across a seam is a defect fixed before work continues | 2 | MUST | A |
| DC-37 | The producer guarantees its postcondition. The consumer relies on nothing that is not in the contract, even when it can see more | 2 | MUST | A |
| DC-38 | The receiving side validates every output against the interface contract before using it (IV.6) | 2 | MUST | V |
| DC-39 | Every interface contract has at least one golden example, and both sides run it as a test | 3 | MUST | R |
| DC-40 | Failure is part of the interface: every failure kind the producer can return is listed with the consumer’s response to it. A partial result is a failure kind, never a success | 2 | MUST | R |
| DC-41 | An interface changed after a consumer has started follows IV.5. A breaking change voids every consumer witness that depended on it | 2 | MUST | R |
| DC-42 | Assumptions that cross a seam are listed in the interface by their ledger IDs, so that falsifying one finds every consumer | 2 | MUST | R |
| DC-43 | Children communicate only through declared interfaces. No shared scratch state, no reading another child’s working files, no reliance on the order children happen to finish in | 1 | MUST | V |
| DC-44 | A consumer MAY work against a stub that implements the interface and its golden example. A stub is marked as a stub in the record and is never merged (DC-INV-05) | 5 | MAY | R |
