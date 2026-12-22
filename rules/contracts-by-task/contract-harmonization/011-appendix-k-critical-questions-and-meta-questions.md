## Appendix K. Critical questions and meta-questions

A contract set is only as good as the questions it makes people ask. A critical question is one whose wrong answer causes money loss, data loss, a security breach or an outage that cannot be undone. A meta-question is a question about the critical questions: whether they are complete, whether the answers can be trusted, and whether they are still true. Both kinds are asked at design review, at PR review for any change that touches a process or a boundary, and again after every incident.

A question counts as answered only when the answer comes with evidence that someone else can check: a test, a metric, a registry entry or a signed review line. An answer from memory is a guess.

### K.1 Critical questions

#### Isolation and channels

| ID | Question | Evidence that answers it | Answered in |
| --- | --- | --- | --- |
| CQ-01 | Can any feature reach another feature's code or data without a published contract? | The isolation check reports nothing, and no database role can read another feature's tables | INV-01, F.15, H.5 |
| CQ-02 | For each cross-feature interaction, which of the five channels is used, and why is TELL not enough? | One channel and one written reason per interaction in the registry | INV-02, I.2 |
| CQ-03 | What does each feature do when each dependency is down for a minute, an hour and a day? | A declared degradation mode per dependency, and a test that switches the dependency off | H-104, Integration IX |

#### Correctness: duplicates, loss and order

| ID | Question | Evidence that answers it | Answered in |
| --- | --- | --- | --- |
| CQ-04 | If this step runs twice, what is applied? | A test that delivers each step task twice and in parallel, and counts effects per key | INV-07, G.25, F.6 |
| CQ-05 | If this step's response is lost, how does the engine learn the result? | The lookup by key in the provider, and a test that drops the response | F.4, HE-17, HE-31 |
| CQ-06 | If the worker dies after the effect but before the result is recorded, what happens? | The effect and the result are written in one unit of work; a crash-injection test | F.6, INV-06 |
| CQ-07 | If an event arrives twice, late or out of order, what does each consumer do? | The inbox table, the ordering key and a version check, with a test for each case | INV-10, HE-25, HE-26 |
| CQ-08 | Can an outcome exist without its event, or an event without its outcome? | One unit of work for both, and a crash test between the two writes | INV-06, F.7 |

#### Time and capacity

| ID | Question | Evidence that answers it | Answered in |
| --- | --- | --- | --- |
| CQ-09 | Which layer owns the retry for this call, and what are the worst-case attempts, duration and load multiplier? | The numbers from G.7, G.18, G.19 and G.17 computed from the registry values | INV-12, INV-13, INV-14 |
| CQ-10 | What is the worst-case time from commit to published event, who is paged, and does the relay have the capacity? | The lag metric against `outbox_lag_p99_seconds`, and the sizing in G.27 | G.13, G.27 |
| CQ-11 | What happens when a vendor throttles and every running instance wants to retry? | The shared budget, `retryAfter` handling and a load test against the vendor sandbox's real rate limit | HE-27, G.17 |
| CQ-27 | How large do instance histories grow, and what happens when the engine's own store is full or slow? | A growth estimate per process, a retention job, and an alert on store capacity | INV-19, H-113 (added by MQ-01) |

#### Failure and recovery

| ID | Question | Evidence that answers it | Answered in |
| --- | --- | --- | --- |
| CQ-12 | When step k fails, what is compensated, in what order, and what if a compensation fails? | A saga test with a failure at every step, and the manual-item rate from G.24 | INV-16, F.11, G.24 |
| CQ-13 | What happens to running instances when a provider contract is retired, a feature is switched off or a package is extracted? | The pinned set is empty before retirement; the step binding changes without a process change | H.7, HE-21, HE-22 |
| CQ-14 | After a restore or failover, can any step run twice or be lost? | The reconcile procedure ran, and every step key has one result | F.13, HE-29 |

#### Identity, tenancy and attack

| ID | Question | Evidence that answers it | Answered in |
| --- | --- | --- | --- |
| CQ-15 | Whose identity does each step act as, and for how long does that authority last? | The on-behalf-of claim is signed, short-lived and narrowed to the step | INV-18, H-110 |
| CQ-16 | Which tenant owns every row, event, task and key, and where could a missing tenant filter leak data? | The tenant column is not null; the key template starts with the tenant; a cross-tenant test | INV-17, H-112 |
| CQ-17 | Which copies of personal data does the engine hold, and how are they erased? | A data inventory per process contract, with retention and an erasure path | INV-19, H-113, HE-23 |
| CQ-18 | What does an attacker gain by replaying, forging or reordering any message that enters through the four ingress chains? | A test per chain: replayed webhook, forged claim, stale token, forged signature | F.5, F.9, HE-19, HE-33 |

#### Governance

| ID | Question | Evidence that answers it | Answered in |
| --- | --- | --- | --- |
| CQ-19 | Which rules does this change touch, and does it keep coverage at 1 and conflicts at 0? | The admission checks of H.8 pass | H.6, H.8 |
| CQ-20 | Which waivers are open, who owns each, and when does each expire? | The waiver list in `context.yml`, all with expiry within the bound | INV-23, H.4 |
| CQ-21 | Which numbers in the registry have no source or are past their review date? | The registry lint report | INV-24, H-06 |
| CQ-22 | What could make two contracts disagree again, and which check would notice first? | A cross-contract check per class of conflict, run on every change | Part XIII, H.9 |

#### Open: the contracts do not decide these yet

| ID | Question | Why it matters | Who decides |
| --- | --- | --- | --- |
| CQ-23 | What happens when a signal arrives for an instance that is already terminal: accepted and ignored, or refused? | Callbacks arrive late in practice; the answer changes whether F.10b needs a state check | You (new decision) |
| CQ-24 | What happens when a process starts with a business key that is already used but with a different input: return the old instance, or fail with `conflict`? | Returning the old instance can hide a caller bug; failing can break safe retries | You (new decision) |
| CQ-25 | Do skipped (not applicable) branches count at a join? | It changes which processes complete. This is OQ-14 of the Orchestration Contract and is a guess there | You (OQ-14) |
| CQ-26 | Is the retryable set exactly unavailable, throttled and unknown? | F.2 assumes it. A wrong set means retries that should not happen, or none that should | You (check against H-31) |

### K.2 Meta-questions

These are asked about the whole list above, at least once per quarter and after every incident.

| ID | Meta-question | What it checks about the critical questions | How to answer it |
| --- | --- | --- | --- |
| MQ-01 | Is the list complete? Which kind of failure has no question? | Completeness | Fill the matrix in K.3. Any empty cell is a gap. This method found CQ-27 |
| MQ-02 | Can each answer be checked by a machine or a named reviewer, or only by opinion? | Verifiability | Every row needs an evidence column that names a test, a metric or a signed line |
| MQ-03 | Does the person who answers have the power to change the system if the answer is bad? | Ownership | Each question has one named owner with write access to the affected code or registry |
| MQ-04 | How old may an answer be, and which event makes it invalid? | Freshness | Set a validity time per question. A deploy, a contract change or an incident resets it (K.4) |
| MQ-05 | Do two answers contradict each other? | Consistency | Re-derive shared numbers: for example CQ-09 (attempts and duration) must fit inside the deadline in CQ-10's path |
| MQ-06 | Which assumptions do many answers share? | Hidden coupling | List them (independent failures, bounded clock skew, one provider per contract). If one is false, count how many answers fall |
| MQ-07 | If an answer were wrong, what would we see, and when? | Detectability | Name the alert, test or audit that would show it. No signal means the answer is unverified |
| MQ-08 | Would these questions have caught our last incidents? | Realism | Replay the last incidents: for each, find the question that would have exposed it, or add one |
| MQ-09 | Are we asking about the rules or about the system? | Level | Both are needed: do the rules agree with each other (Appendix H) and does the running system obey them (Appendix J) |
| MQ-10 | Do the questions use words whose meaning has drifted? | Vocabulary | Compare each term with the glossary. The word `rejected` meaning two things is the model case (III.1) |
| MQ-11 | What can we not yet ask, because we do not know it exists? | Unknown unknowns | Schedule fault injection and game days. Each surprise becomes a new question |
| MQ-12 | When is each question asked: design, PR, deploy or runtime? | Timing | Put each question at the earliest point where its evidence exists, and again where it can go stale |
| MQ-13 | Who questions the questioners? How is this list reviewed? | Self-application | The question list is part of the contract set, so it follows H.8: changes are admitted, never silently weakened |
| MQ-14 | If the answer flipped, what decision would change? | Value | If no decision changes, remove the question. Otherwise rank by the value in K.4 |
| MQ-15 | When do we stop asking? | Stopping | Stop when coverage is 1, the gap count is 0 and the last N incident replays found no new question |

### K.3 Failure classes against questions (MQ-01)

| Failure class | Questions that ask about it | Status |
| --- | --- | --- |
| Duplication | CQ-04, CQ-06, CQ-07 | Covered |
| Loss | CQ-05, CQ-08, CQ-14 | Covered |
| Ordering | CQ-07 | Thin: one question |
| Time and deadlines | CQ-09, CQ-10 | Covered |
| Overload and throttling | CQ-09, CQ-11 | Covered |
| Storage growth and capacity | CQ-27 | Gap found by this method, question added |
| Outage and partition | CQ-03, CQ-13, CQ-14 | Covered |
| Identity and permission | CQ-15 | Covered |
| Tenancy and data leaks | CQ-16 | Covered |
| Data lifecycle and erasure | CQ-17 | Covered |
| Attack on ingress | CQ-18 | Covered |
| Change over time | CQ-13, CQ-19, CQ-22 | Covered |
| Human error and exceptions | CQ-20, CQ-21 | Covered |

### K.4 The mathematics of the questions

The questions follow the same discipline as the rules: coverage, freshness, gaps and value can all be computed.

```latex
\begin{aligned}
\mathrm{valid}(q, t) &\iff \exists\, \text{evidence } e_q \ \wedge\ t - t_{answer}(q) \le T_{valid}(q) \ \wedge\ \text{no invalidating event since } t_{answer}(q) \\
Q_{cov}(t) &= \frac{\big|\{\, q \in \mathrm{CQ} : \mathrm{valid}(q, t) \,\}\big|}{|\mathrm{CQ}|} \\
\Gamma &= \big|\{\, (\phi, a) \in \Phi \times A : \mathrm{applies}(\phi, a) \wedge N(\phi, a) = 0 \,\}\big|
\end{aligned}
```

`Phi` is the set of failure classes (K.3), `A` the areas of the system, and `N(phi, a)` the number of questions that cover a class in an area. The aim is `Q_cov = 1` and `Gamma = 0`.

A question is worth asking at a given stage when learning its answer is expected to change a decision by more than the cost of finding out. This is the value of information.

```latex
\begin{aligned}
\mathrm{VOI}(q) &= \mathbb{E}_{a}\Big[\max_{d} U(d, a)\Big] - \max_{d}\ \mathbb{E}_{a}\big[U(d, a)\big] \ \ge\ 0 \\
\text{ask } q \text{ at stage } s &\iff \mathrm{VOI}(q) > \mathrm{cost}(q, s) \\
\text{trust an answer} &\iff P(\text{detected} \mid \text{answer is wrong}) \ \ge\ \theta
\end{aligned}
```

`d` is a decision, `a` the possible answer and `U` the usefulness of the decision for that answer. The last line is MQ-07: an answer that nothing would ever contradict has no weight, however confident it sounds.

### K.5 Record for each answer

| Field | Content |
| --- | --- |
| Question ID | For example CQ-04 |
| Answer | One or two sentences |
| Evidence | Link to a test, metric, registry entry or signed review line |
| Owner | One named person or role |
| Date and validity | When answered, and the longest time the answer may stand |
| Invalidated by | The events that reset the answer: a deploy, a contract change, an incident |
| Assumptions | The shared assumptions it relies on (MQ-06) |
| What would show it wrong | The alert, test or audit (MQ-07) |
