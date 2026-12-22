## Appendix F. Critical pseudocode

Each algorithm is written in LaTeX so that it renders the same everywhere and reads like a paper. It states behaviour in plain steps that any language can implement; it is not source code. Notation: the arrow assigns a value, the triangle starts a comment, `fail k` returns error kind k to the caller, `unit of work` is one atomic transaction, and the script B is the shared retry budget of G.6. Every number is a registry parameter (H-06).

### F.1 Choosing the channel (H-11)

```latex
\begin{array}{l}
\mathbf{Algorithm\ F.1}\ \mathrm{DecideChannel}(w) \\
\quad \mathbf{if}\ w.\mathit{changesInfrastructure}\ \mathbf{then\ return}\ \mathrm{RECONCILE} \\
\quad \mathbf{if}\ w.\mathit{meetsProcessCriteria}\ \mathbf{then\ return}\ \mathrm{STEP} \quad \triangleright\ \text{Orchestration O-01} \\
\quad \mathbf{if}\ \neg\, w.\mathit{needsAnswerFirst}\ \mathbf{then\ return}\ \mathrm{TELL} \\
\quad \mathbf{if}\ \mathit{age}(w.\mathit{projection}) \le w.\mathit{maxStaleness}\ \mathbf{then\ return}\ \mathrm{SHARE} \\
\quad \mathbf{if}\ |\mathit{consumers}(w)| \ge 3\ \mathbf{then\ return}\ \mathrm{ASK}_{\mathrm{kernel}} \\
\quad \mathbf{return}\ \mathrm{ASK}_{\mathrm{port+bridge}}
\end{array}
```

[HAR-007.04] A write that was sent and has no confirmed outcome (timeout, connection reset, or 5xx from a vendor that does not honour idempotency keys) is `unknown` and MUST NOT be retried by the adapter: move it to `pending_confirmation` and resolve it by lookup with the same key. Only reads may be retried on `unknown`. `unavailable` with retry is allowed for a write only when the failure happened before send or the vendor deduplicates by key.

### F.2 Mapping a vendor error to PortError (H-30, H-31)

```latex
\begin{array}{l}
\mathbf{Algorithm\ F.2}\ \mathrm{MapVendorError}(r) \\
\quad \mathbf{if}\ r\ \text{is a sent write with no confirmed outcome, vendor does not deduplicate by key (HE-35)}\ \mathbf{then}\ k \gets \mathrm{unknown} \\
\quad \mathbf{else\ if}\ r\ \text{is a network failure or 5xx}\ \mathbf{then}\ k \gets \mathrm{unavailable} \\
\quad \mathbf{else\ if}\ r\ \text{is rate limiting}\ \mathbf{then}\ k \gets \mathrm{throttled},\ \mathit{retryAfter} \gets r.\mathit{retryAfter} \\
\quad \mathbf{else\ if}\ r\ \text{is bad credentials}\ \mathbf{then}\ k \gets \mathrm{credential} \\
\quad \mathbf{else\ if}\ r\ \text{is a version clash}\ \mathbf{then}\ k \gets \mathrm{conflict} \\
\quad \mathbf{else\ if}\ r\ \text{says the resource is missing}\ \mathbf{then}\ k \gets \mathrm{not\_found} \\
\quad \mathbf{else\ if}\ r\ \text{is a 4xx about the request shape}\ \mathbf{then}\ k \gets \mathrm{invalid} \\
\quad \mathbf{else\ if}\ r\ \text{is a business decline}\ \mathbf{then}\ k \gets \mathrm{rejected},\ \mathit{reason} \gets \text{stable code} \\
\quad \mathbf{else\ if}\ r\ \text{is unrecognised}\ \mathbf{then}\ k \gets \mathrm{unknown} \\
\quad \mathbf{else}\ k \gets \mathrm{internal} \\
\quad \mathbf{return}\ \mathrm{PortError}(k,\ \mathit{cause}=r) \quad \triangleright\ \text{the cause never crosses a boundary} \\[6pt]
\mathrm{retryable}(e,\ o) \iff e.k \in \{\mathrm{unavailable},\ \mathrm{throttled}\} \vee (e.k = \mathrm{unknown} \wedge o\ \text{is a read}) \quad \triangleright\ \text{derived, never set by hand}
\end{array}
```

### F.3 Adapter call with immediate retries (H-40, H-41, H-42)

```latex
\begin{array}{l}
\mathbf{Algorithm\ F.3}\ \mathrm{AdapterCall}(o,\ d_{task},\ \mathcal{B}) \\
\quad n \gets 0 \\
\quad \mathbf{loop} \\
\quad\quad \mathit{left} \gets d_{task} - \mathrm{now}() \\
\quad\quad \mathbf{if}\ \mathit{left} \le p_{50}(o.\mathit{dependency})\ \mathbf{then\ fail}\ \mathrm{unavailable}\ [\mathit{attemptsExhausted}] \\
\quad\quad \mathbf{if}\ \mathrm{breakerOpen}(o.\mathit{dependency})\ \mathbf{then\ fail}\ \mathrm{unavailable} \\
\quad\quad n \gets n + 1 \\
\quad\quad r \gets \mathrm{send}\big(o,\ \min(t_{request},\ \mathit{left})\big) \\
\quad\quad \mathbf{if}\ r\ \text{succeeded}\ \mathbf{then\ return}\ r \\
\quad\quad e \gets \mathrm{MapVendorError}(r) \\
\quad\quad \mathbf{if\ not}\ \mathrm{retryable}(e,\ o)\ \mathbf{then\ fail}\ e \\
\quad\quad \mathbf{if}\ n \ge n_{max}\ \mathbf{or\ not}\ \mathcal{B}.\mathrm{tryTake}(o.\mathit{provider})\ \mathbf{then\ fail}\ e\ [\mathit{attemptsExhausted}] \\
\quad\quad \mathrm{wait}\ \mathrm{Uniform}\big(0,\ \min(w_{cap},\ w_0\, 2^{\,n-1})\big)
\end{array}
```

### F.4 Engine dispatch and re-dispatch (H-40, H-41)

```latex
\begin{array}{l}
\mathbf{Algorithm\ F.4}\ \mathrm{DispatchStep}(I,\ s) \\
\quad \kappa \gets \mathrm{BuildKey}(I,\ s) \\
\quad o \gets \mathrm{SendTask}\big(s,\ \kappa,\ \mathrm{deadlineFor}(s)\big) \\
\quad \mathbf{if}\ o\ \text{succeeded}\ \mathbf{then\ return}\ \mathrm{RecordAndAdvance}(o) \\
\quad \mathbf{if}\ o.k \in \{\mathrm{rejected},\ \mathrm{invalid},\ \mathrm{credential},\ \mathrm{not\_found}\}\ \mathbf{then\ return}\ \mathrm{ApplyFailurePolicy}(s,\ o) \\
\quad \mathbf{if}\ o\ \text{is lost}\ \mathbf{then}\ \mathrm{Redispatch}(s,\ \kappa) \quad \triangleright\ \text{same key} \\
\quad \mathbf{else\ if}\ o.k = \mathrm{conflict}\ \mathbf{then}\ \mathrm{LookupThenDecide}(s,\ \kappa) \\
\quad \mathbf{else\ if}\ o.k = \mathrm{unknown}\ \mathbf{then}\ \mathrm{Lookup}(s,\ \kappa);\ \mathbf{if\ not\ applied\ then}\ \mathrm{Redispatch}(s,\ \kappa) \\
\quad \mathbf{else\ if}\ o.\mathit{attemptsExhausted}\ \wedge\ \mathcal{B}.\mathrm{tryTake}(s.\mathit{provider})\ \mathbf{then}\ \mathrm{Redispatch}(s,\ \kappa) \\
\quad \mathbf{else}\ \mathrm{ApplyFailurePolicy}(s,\ o)
\end{array}
```

[HAR-007.05] F.5 runs every VI.3 step (H-62) in VI.3 order. A fencing token lower than the highest seen returns `lost`, never `conflict`.

### F.5 Step ingress chain M-04 (H-63)

```latex
\begin{array}{l}
\mathbf{Algorithm\ F.5}\ \mathrm{HandleStepTask}(T) \quad \triangleright\ \text{chain M-04} \\
\quad 1.\ \text{recover: any uncaught failure becomes}\ \mathrm{invalid} \\
\quad 2.\ \text{continue the trace from}\ T.\mathit{traceparent} \\
\quad 3.\ \text{bind}\ T.\mathit{deadline};\ \mathbf{if}\ \text{already passed}\ \mathbf{then\ fail}\ \mathrm{deadline} \\
\quad 4.\ \mathbf{if}\ \text{the caller is not the engine workload identity}\ \mathbf{then}\ \text{refuse the task and alert} \\
\quad 5.\ \mathbf{if}\ \text{the contract major version is not served}\ \mathbf{then\ fail}\ \mathrm{invalid}\ \text{and alert both owners} \\
\quad 6.\ \mathbf{if}\ T.\mathit{token} < \mathit{highestSeen}(T.\mathit{lockKey})\ \mathbf{then\ fail}\ \mathrm{lost} \\
\quad 7.\ \mathbf{if\ not}\ \mathrm{validClaim}(T.\mathit{claim},\ T.\mathit{step})\ \mathbf{then\ fail}\ \mathrm{invalid}\ \text{and raise a security alert} \\
\quad 8.\ x \gets \mathit{stepResults}.\mathrm{find}(T.\kappa) \\
\quad 9.\ \text{write the access audit};\ \mathbf{if}\ x \ne \emptyset\ \mathbf{then\ return}\ x.\mathit{outcome} \\
\quad 10.\ \mathbf{return}\ \mathrm{StepHandler}(T) \quad \triangleright\ \text{F.6, which also stores the result}
\end{array}
```

### F.6 Step handler with idempotent effect (H-81, H-53)

```latex
\begin{array}{l}
\mathbf{Algorithm\ F.6}\ \mathrm{StepHandler}(T) \\
\quad \mathbf{unit\ of\ work} \\
\quad\quad x \gets \mathit{stepResults}.\mathrm{find}(T.\kappa) \\
\quad\quad \mathbf{if}\ x \ne \emptyset\ \mathbf{then\ return}\ x.\mathit{outcome} \\
\quad\quad y \gets \mathit{ownerService}.\mathrm{perform}(T.\mathit{input},\ \mathit{onBehalfOf}=T.\mathit{claim}) \\
\quad\quad \mathit{stepResults}.\mathrm{insert}(T.\kappa,\ y) \quad \triangleright\ \text{unique on}\ \kappa \\
\quad \mathbf{return}\ y \quad \triangleright\ \text{a retry returns the same result}
\end{array}
```

### F.7 Completing an instance (H-50)

```latex
\begin{array}{l}
\mathbf{Algorithm\ F.7}\ \mathrm{CompleteInstance}(I,\ \omega) \quad \triangleright\ \omega\ \text{is the outcome} \\
\quad I.\mathit{state} \gets \mathrm{completing}(\omega) \quad \triangleright\ \text{recorded in history, not terminal} \\
\quad r \gets \mathrm{DispatchStep}\big(I,\ \mathit{owner}.\mathit{recordOutcome}\big) \quad \text{with key}\ \kappa_I \,\|\, \text{outcome} \,\|\, \omega \\
\quad \mathbf{if}\ r\ \text{succeeded}\ \mathbf{then} \\
\quad\quad I.\mathit{state} \gets \omega \quad \triangleright\ \text{terminal} \\
\quad\quad \mathrm{ReleaseAllHolds}(I);\ \mathrm{NotifyParent}(I);\ \mathrm{ScheduleRetention}(I) \\
\quad \mathbf{else} \\
\quad\quad \text{retry by policy for}\ \mathrm{transient}\ \text{and}\ \mathrm{lost} \\
\quad\quad \mathbf{if\ still\ failing\ then}\ \mathrm{OpenManualItem}(I);\ \text{the state stays}\ \mathrm{completing} \\[6pt]
\mathbf{Algorithm\ F.7b}\ \mathrm{RecordOutcomeStep}(T) \quad \triangleright\ \text{runs in the owner feature} \\
\quad \mathbf{unit\ of\ work} \\
\quad\quad \mathrm{save}(\mathit{processOutcome}) \\
\quad\quad \mathit{outbox}.\mathrm{append}(\mathit{event},\ \mathit{visibility}\ \text{from the contract})
\end{array}
```

### F.8 Consuming an event with an inbox (H-53, M-02)

```latex
\begin{array}{l}
\mathbf{Algorithm\ F.8}\ \mathrm{ConsumeEvent}(m,\ h) \quad \triangleright\ \text{chain M-02, handler}\ h \\
\quad \mathbf{if}\ m\ \text{does not match its event schema}\ \mathbf{then}\ \text{dead-letter with a reason; return} \\
\quad \mathbf{unit\ of\ work} \\
\quad\quad \mathbf{if}\ (m.\mathit{id},\ h) \in \mathit{processedEvents}\ \mathbf{then}\ \text{acknowledge; return} \\
\quad\quad h.\mathrm{apply}(m) \\
\quad\quad \mathit{processedEvents} \gets \mathit{processedEvents} \cup \{(m.\mathit{id},\ h)\} \\
\quad \text{acknowledge}
\end{array}
```

### F.9 Receiving a webhook (H-62, M-03)

```latex
\begin{array}{l}
\mathbf{Algorithm\ F.9}\ \mathrm{ReceiveWebhook}(q) \quad \triangleright\ \text{chain M-03} \\
\quad b \gets q.\mathit{rawBytes} \quad \triangleright\ \text{before any parsing} \\
\quad \mathbf{if\ not}\ \mathrm{VerifySignature}\big(b,\ q.\mathit{signature},\ \mathrm{secretFor}(q.\mathit{source})\big)\ \mathbf{then}\ \text{respond 401} \\
\quad \mathbf{if}\ |\mathrm{now}() - q.\mathit{timestamp}| > \Delta_{replay}\ \mathbf{then}\ \text{respond 401} \\
\quad t \gets \mathrm{tenantFor}(\text{verified vendor account});\ \mathbf{if}\ t = \emptyset\ \mathbf{then}\ \text{respond 403} \\
\quad \mathbf{unit\ of\ work} \\
\quad\quad \mathbf{if}\ (t,\ q.\mathit{source},\ q.\mathit{eventId}) \in \mathit{webhookInbox}\ \mathbf{then\ return}\ \mathrm{accepted} \quad \triangleright\ \text{duplicate} \\
\quad\quad \mathit{webhookInbox} \gets \mathit{webhookInbox} \cup \{(t,\ q.\mathit{source},\ q.\mathit{eventId},\ b)\} \\
\quad \mathbf{return}\ \mathrm{accepted} \quad \triangleright\ \text{processing happens later from the inbox} \\[6pt]
\mathbf{Algorithm\ F.9b}\ \mathrm{ProcessWebhookItem}(u) \\
\quad f \gets \mathrm{FetchAuthoritativeState}(u) \quad \triangleright\ \text{never trust the payload alone} \\
\quad \mathrm{ProcessControl.signal}\big(\mathrm{stepKeyOf}(u),\ f.\mathit{status}\big)
\end{array}
```

### F.10 Starting and signalling a process (H-100)

```latex
\begin{array}{l}
\mathbf{Algorithm\ F.10}\ \mathrm{ProcessControl.start}(P,\ \beta,\ x,\ c) \quad \triangleright\ \beta\ \text{is the business key} \\
\quad C \gets \mathrm{FindPublishedContract}(P);\ \mathbf{if}\ C = \emptyset\ \mathbf{then\ fail}\ \mathrm{not\_found} \\
\quad \mathbf{if}\ x \notin \mathrm{Valid}(C.\mathit{input})\ \mathbf{then\ fail}\ \mathrm{invalid} \\
\quad \mathbf{unit\ of\ work} \\
\quad\quad I \gets \mathit{instances}.\mathrm{find}(P,\ \beta,\ c.\mathit{tenant}) \\
\quad\quad \mathbf{if}\ I \ne \emptyset\ \mathbf{then\ return}\ I.\mathit{ref} \quad \triangleright\ \text{one instance per business key} \\
\quad\quad I \gets \mathrm{CreateInstance}(P,\ \beta,\ x,\ c.\mathit{tenant});\ \mathrm{QueueFirstSteps}(I) \\
\quad \mathbf{return}\ I.\mathit{ref} \\[6pt]
\mathbf{Algorithm\ F.10b}\ \mathrm{ProcessControl.signal}(a,\ \sigma,\ y,\ c) \\
\quad I \gets \mathrm{Resolve}(a);\ \mathbf{if}\ I = \emptyset\ \mathbf{then\ fail}\ \mathrm{not\_found} \\
\quad \mathbf{if}\ \sigma \notin I.\mathit{contract}.\mathit{signals}\ \mathbf{then\ fail}\ \mathrm{invalid} \\
\quad \mathbf{if}\ (\sigma,\ y.\mathit{key}) \in I.\mathit{appliedSignals}\ \mathbf{then\ return}\ \mathrm{accepted} \\
\quad \mathrm{Record}(\sigma);\ \mathrm{WakeGate}(I,\ \sigma);\ \mathbf{return}\ \mathrm{accepted}
\end{array}
```

### F.11 Compensation (H-20, Orchestration OC-46)

```latex
\begin{array}{l}
\mathbf{Algorithm\ F.11}\ \mathrm{Compensate}(I,\ j) \quad \triangleright\ \text{step}\ j\ \text{failed after steps}\ 1..j{-}1\ \text{completed} \\
\quad \mathbf{for\ each}\ i = j{-}1,\ j{-}2,\ \dots,\ 1\ \mathbf{do} \\
\quad\quad \mathbf{if}\ \text{step}\ i\ \text{has no compensation}\ \mathbf{then\ continue} \\
\quad\quad r \gets \mathrm{RetryByPolicy}\big(\mathit{compensation.retry},\ \mathrm{Run}(C_i,\ \text{key}\ \kappa_i \,\|\, \text{comp})\big) \\
\quad\quad \mathbf{if}\ r\ \text{failed}\ \mathbf{then} \\
\quad\quad\quad \mathrm{OpenManualItem}(I,\ i,\ \mathit{fullContext},\ \mathit{owner}_i) \\
\quad\quad\quad \mathrm{RaiseIncident}(\mathrm{S1}\ \text{if step}\ i\ \text{touches money, access or provisioning}) \\
\quad\quad\quad \mathbf{stop} \quad \triangleright\ \text{never skip past a failed compensation} \\
\quad I.\mathit{state} \gets \mathrm{compensated}
\end{array}
```

### F.12 Evaluating a join (Orchestration 4.2)

```latex
\begin{array}{l}
\mathbf{Algorithm\ F.12}\ \mathrm{EvaluateJoin}(J) \\
\quad s \gets |\{b \in J.\mathit{branches} : b\ \text{succeeded}\}| \\
\quad p \gets |\{b \in J.\mathit{branches} : b\ \text{pending or running}\}| \\
\quad n \gets \begin{cases} N & J.\mathit{rule} = \mathrm{all} \\ 1 & J.\mathit{rule} = \mathrm{any} \\ J.q & J.\mathit{rule} = \mathrm{quorum}(q) \end{cases} \\
\quad \mathbf{if}\ s \ge n\ \mathbf{then\ return}\ \mathrm{satisfied} \\
\quad \mathbf{if}\ s + p < n\ \mathbf{then\ return}\ \mathrm{impossible} \quad \triangleright\ \text{fail now, do not wait} \\
\quad \mathbf{return}\ \mathrm{waiting}
\end{array}
```

### F.13 Reconciling after restore or failover (H-114)

```latex
\begin{array}{l}
\mathbf{Algorithm\ F.13}\ \mathrm{RestoreReconcile}() \quad \triangleright\ \text{H-114} \\
\quad \mathrm{Pause}(\mathit{processDispatch});\ \mathrm{Pause}(\mathit{outboundEffects}) \\
\quad \mathbf{for\ each}\ \text{integration with}\ \mathit{hasExternalState} \\
\quad\quad \mathrm{Diff}(\mathit{operationLedger},\ \mathit{vendor});\ \mathrm{Record}(\text{differences}) \\
\quad \mathbf{for\ each}\ \text{history entry}\ h \\
\quad\quad z \gets \mathit{stepResults}.\mathrm{find}(h.\kappa) \\
\quad\quad \mathbf{if}\ h\ \text{is dispatched}\ \wedge\ z \ne \emptyset\ \mathbf{then}\ \mathrm{RecordCompleted}(h,\ z) \\
\quad\quad \mathbf{else\ if}\ h = \emptyset\ \wedge\ z \ne \emptyset\ \mathbf{then}\ \mathrm{OpenManualItem}(z) \\
\quad \mathbf{if}\ \mathrm{Verify}(\mathit{credentials},\ \mathit{egress},\ \mathit{webhookURLs},\ \mathit{engineEndpoints})\ \mathbf{then} \\
\quad\quad \mathrm{Resume}()\ \text{with the same keys and new fencing tokens} \\
\quad \mathbf{else}\ \text{stay paused and alert}
\end{array}
```

### F.14 Building the idempotency key (H-81)

```latex
\begin{array}{l}
\mathbf{Algorithm\ F.14}\ \mathrm{BuildKey}(I,\ s,\ g) \quad \triangleright\ g\ \text{is an optional stage} \\
\quad \kappa \gets I.\mathit{tenant} \,\|\, I.\mathit{process} \,\|\, I.\mathit{id} \,\|\, s.\mathit{id} \\
\quad \mathbf{if}\ g \ne \emptyset\ \mathbf{then}\ \kappa \gets I.\mathit{tenant} \,\|\, I.\mathit{process} \,\|\, I.\mathit{id} \,\|\, \text{stage} \,\|\, g \quad \triangleright\ \text{a stage key has no step} \\
\quad \mathbf{return}\ \kappa \quad \triangleright\ \text{identical on every retry, parts joined by a colon}
\end{array}
```

### F.15 Isolation check in CI (XC checks, Part XIII)

```latex
\begin{array}{l}
\mathbf{Algorithm\ F.15}\ \mathrm{CheckIsolation}(R) \quad \triangleright\ \text{CI, Part XIII} \\
\quad V \gets \emptyset \\
\quad \mathbf{for\ each}\ \text{feature}\ A \in \mathrm{Features}(R),\ \text{each import}\ m\ \text{in the sources of}\ A \\
\quad\quad \mathbf{if}\ m.\mathit{target}\ \text{is inside another feature}\ B \neq A\ \mathbf{then}\ V \gets V \cup \{(A,\ B,\ m)\} \\
\quad\quad \mathbf{if}\ m.\mathit{target}\ \text{is in the kernel but is not a published contract}\ \mathbf{then}\ V \gets V \cup \{(A,\ \mathrm{kernel},\ m)\} \\
\quad \mathbf{for\ each}\ \text{step contract and process contract}\ K \\
\quad\quad \mathbf{if}\ |\mathrm{Owners}(K)| \ne 1\ \vee\ \mathrm{ConformanceTests}(K) = \emptyset\ \mathbf{then}\ V \gets V \cup \{K\} \\
\quad \mathbf{if}\ V \ne \emptyset\ \mathbf{then\ fail\ the\ build}
\end{array}
```

## Appendix G. Mathematics of the rules

These formulas are the exact meaning of the numeric rules in the contract set. Symbols match registry parameter keys. No number is fixed here: every value comes from the registry with a source (H-06). Where a formula is a reference form and not a contract rule, it says so.

| Symbol | Meaning |
| --- | --- |
| `a_i` | Availability of dependency i |
| `D` | Route deadline |
| `b_x` | Deadline budget of hop x |
| `t_request` | `timeout.request` of one attempt |
| `n_max` | `retry.max_attempts` |
| `w_k` | Wait before attempt k+1 |
| `rho` | `retry.budget_ratio` |
| `Q_w`, `R_w`, `F_w` | First attempts, retries and failures in window w |
| `kappa` | Idempotency key (H-81) |

### G.1 Availability of a synchronous chain (Integration I.1, I-17)

```latex
A_{chain} = \prod_{i=1}^{n} a_i \qquad\text{for example}\qquad 0.999^{5} \approx 0.995
```

Each ASK multiplies the ceiling by a factor below one. Each TELL removes a factor from the request path. This is why TELL is the default channel (H-10).

### G.2 Deadline budget of a synchronous path (Integration I-94)

```latex
b_{ingress} + b_{service} + b_{ask} + b_{vendor} + b_{slack} \le D
\qquad
b_{vendor} = n_{max}\, t_{request} + \sum_{k=1}^{n_{max}-1} w_k
```

[HAR-007.01] Retries live inside `b_vendor`. They are never added after it.

### G.3 Deadlines across the two layers (H-42)

```latex
d_{task} = \min\big(d_{step},\; D_{process} - t_{elapsed}\big)
\qquad
d_{step} \ge n_{max}\, t_{request} + \sum_{k=1}^{n_{max}-1} w_k
```

```latex
\text{attempt } k \text{ starts only if } \; d_{task} - t_{used} \ge p_{50}(\text{dependency})
\qquad
t_{request}^{(k)} \le d_{task} - t_{used}
```

No timeout is longer than the deadline that is left, and no attempt starts that cannot finish in the typical time.

### G.4 Backoff with jitter (Integration I-14, reference form)

```latex
w_k = \mathrm{Uniform}\Big(0,\; \min\big(w_{cap},\; w_0 \cdot 2^{\,k-1}\big)\Big)
```

The contract requires backoff, jitter and a budget. `w_0` and `w_cap` come from `retry.backoff`. Full jitter is the reference form that spreads retries over time.

### G.5 Why retries live in one layer (Integration I-14, H-40)

```latex
N_{attempts} = \prod_{l=1}^{L} n_l \qquad\text{for example}\qquad 3 \times 3 \times 3 = 27 \;\text{ against }\; 3
```

With retries in L layers, one failing call becomes the product of every layer's attempts. With retries in one layer it stays at that layer's count.

### G.6 Shared retry budget per provider (H-41)

```latex
\frac{R_w^{adapter} + R_w^{engine}}{Q_w} \;\le\; \rho_{provider} \;\le\; \rho_{cap}
```

The adapter and the engine draw from one budget per provider. Neither may spend the other's share.

### G.7 Attempts per logical operation (H-40)

```latex
N_{total} \le a \cdot m \qquad\text{and also bounded by G.3 and G.6}
```

`a` is the adapter's attempts per dispatch (`retry.max_attempts`). `m` is the number of engine dispatches. The engine re-dispatches only after `attemptsExhausted`, only for the four cases in H-40.

### G.8 Circuit breaker (Integration I-44, reference form)

```latex
\text{open} \iff Q_w \ge q_{min} \;\wedge\; \frac{F_w}{Q_w} \ge \theta
```

While open, calls fail at once with `unavailable`. After the cool-down, a limited number of probes decide whether it closes.

### G.9 Join rules (Orchestration 4.2, O-31)

```latex
\text{all}: s = N \qquad \text{any}: s \ge 1 \qquad \text{quorum}(n): s \ge n
\qquad
\text{impossible} \iff s + p < n
```

`s` is the number of branches that succeeded, `p` the number still pending, `N` the number of branches. When the join becomes impossible it fails at once (`onImpossible`) instead of waiting for slow branches. Validation requires `n <= N`. Whether skipped branches count in `N` is open question OQ-14 in the Orchestration Contract and is not decided here.

### G.10 Compensation (Integration I-152, Orchestration OC-46)

```latex
\text{if step } k{+}1 \text{ fails after steps } 1..k:\qquad
\text{state}_{final} = C_1 \circ C_2 \circ \dots \circ C_k \,(\text{state}_k)
\qquad
C_i \circ C_i = C_i
```

Compensations run in reverse order and each one is idempotent, so a retried compensation does no harm. A compensation that still fails after its retries becomes a manual item with an owner.

### G.11 Idempotency (H-81)

```latex
\kappa = \text{tenant} \,\|\, \text{process} \,\|\, \text{instance} \,\|\, \big(\text{step} \;\big|\; \text{stage} \,\|\, \text{name}\big)
\qquad
\forall \kappa:\; \big|\{\text{effects applied with key } \kappa\}\big| \le 1
```

Delivery is at least once, so the same key can arrive d >= 1 times. The effect is applied once, so the result is the same for any d.

### G.12 Fencing token (H-63, M-04)

```latex
\text{accept command with token } f \iff f \ge f_{max}
\qquad
\text{new lease: } f = f_{max} + 1
```

[HAR-007.02] A worker that lost its lease carries a smaller token and is refused, so two workers never run the same step.

### G.13 Outbox lag and projection staleness (TELL and SHARE)

```latex
\text{lag} = t_{published} - t_{committed} \qquad p_{99}(\text{lag}) \le \texttt{outbox\_lag\_p99\_seconds}
\qquad
\text{age} = t_{now} - t_{applied} \le \texttt{max\_staleness}
```

The first bound protects TELL. The second is the condition for using SHARE instead of ASK in the channel decision (I.2, step 4).

### G.14 Error budget burn rate (Integration, observability)

```latex
B_w = \frac{F_w / Q_w}{1 - S}
\qquad
\text{alert} \iff B_{fast} \ge \beta_{fast} \;\wedge\; B_{slow} \ge \beta_{slow}
```

`S` is the service level objective. The contract requires alerts on burn rate over a fast and a slow window, not on single errors. Requiring both windows is the reference form.

### G.15 Hedged reads (Integration, idempotent reads only)

```latex
H_w \le h \cdot Q_w^{read}
```

Hedges are limited to a declared fraction of idempotent reads.

### G.16 Success probability and expected attempts

Let each attempt fail independently with probability p, and let n be the attempt limit.

```latex
\begin{aligned}
P_{success}(n) &= 1 - p^{\,n} \\
E[N] &= \sum_{k=0}^{n-1} p^{\,k} = \frac{1 - p^{\,n}}{1 - p} \\
p = 0.1,\ n = 3:\quad P_{success} &= 0.999, \qquad E[N] \approx 1.11
\end{aligned}
```

Retries lift the success rate a lot and cost almost nothing while failures are rare. The independence assumption fails in a real outage, where failures are correlated. That is why the budget in G.6 and G.17 exists.

### G.17 Load amplification with and without a budget

The load multiplier M is the number of requests the dependency sees for each logical request.

```latex
\begin{aligned}
M_{unbounded}(p) &= \frac{1 - p^{\,n}}{1 - p} \;\xrightarrow{\;p \to 1\;}\; n \\
M_{budgeted}(p) &= \min\!\Big(\frac{1 - p^{\,n}}{1 - p},\ 1 + \rho\Big) \;\le\; 1 + \rho \\
M_{layers} &= \prod_{l=1}^{L} n_l
\end{aligned}
```

In a full outage an unbounded retry policy multiplies the load by n, and by the product of the limits when several layers retry. A budget caps the multiplier at 1 + rho for any failure rate, which is the reason the contract demands one.

### G.18 The longest backoff schedule that fits a deadline

Use the worst case: the longest wait the jitter allows. With no cap on the wait, the waits form a geometric series.

```latex
\begin{aligned}
n\, t_{request} + \sum_{k=1}^{n-1} w_0\, 2^{\,k-1} &= n\, t_{request} + w_0\,(2^{\,n-1} - 1) \;\le\; d \\
n_{max} &= \max\big\{\, n \in \mathbb{N} : n\, t_{request} + w_0\,(2^{\,n-1} - 1) \le d \,\big\} \\
t = 2\,\mathrm{s},\ w_0 = 0.2\,\mathrm{s},\ d = 10\,\mathrm{s}:\quad n = 4 &\Rightarrow 8 + 1.4 = 9.4 \le 10, \qquad n = 5 \Rightarrow 10 + 3.0 > 10
\end{aligned}
```

So `retry.max_attempts` is bounded by the deadline, not chosen freely. With a wait cap the sum is smaller and the bound looser.

### G.19 The engine layer on top of the adapter layer (H-40, H-42)

[HAR-007.03] If the engine dispatches at most m times, each dispatch makes at most a attempts, and the engine waits e between dispatches, the step deadline must cover everything.

```latex
d_{step} \;\ge\; m\Big(a\, t_{request} + \sum_{k=1}^{a-1} w_k^{max}\Big) + (m - 1)\, e
\qquad
N_{total} \le a\, m
```

The left side is the worst-case duration of the whole step. If it does not fit inside the process remainder, the process definition fails validation.

