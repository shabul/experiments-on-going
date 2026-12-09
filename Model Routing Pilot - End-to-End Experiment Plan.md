# Model Routing Pilot: End-to-End Experiment Plan

**Proposed decision.** Start with one workload, one frozen classifier, a customer-approved baseline model called **Base**, and one qualified **Challenger**. First compare fixed routes. Test learning only when the evidence and feedback volume justify it. Experiments A, B and C below name successive studies. Base and Challenger name model arms.

**Status and open inputs.** This document is a proposed design. Actual workload, models, customer approval, traffic, feedback volume, quality margins, service-level objectives (SLOs) and budgets must be collected. All numerical examples are fictional planning illustrations. A proposed 90/10 assignment means 90% of eligible units follow the frozen control and 10% enter a bounded exposure envelope. The customer must approve the allocation before use.

## 1. Follow one request through the system

Choose a slice using information available before routing, where the frozen classifier already recommends Base. Within this slice, the enclosing control serves Base with its existing fallback. Effects apply to this eligible slice. Broader classifier replacement requires another design.

Define the randomization unit before enrollment. The recommended first trial uses the first qualifying task per pseudonymous customer or session unit, chosen to prevent interference. Retries belong to that task. If sessions share state or treatment effects, randomize the shared cluster, log its size and account for it in sizing.

```text
Eligible request, frozen classifier recommends Base
    |
    v
Stable unit + experiment/stage ID -> persisted assignment
    |                              |
    | outside exposure envelope    | inside exposure envelope
    v                              v
Frozen control -> Base          Assigned experimental policy
                                   |
                                   v
                           Mask ineligible model actions
                                   |
                                   v
                         Fixed draw or learner action draw
                                   |
                                   v
                         Serve -> retries / recorded fallback
                                   |
                                   v
                         Asynchronous scoring, possibly sampled
                                   |
                                   v
                         Mature pass / fail / unresolved grade
                             |                     |
                             v                     v
                   Next learner snapshot     Policy report
                   (learning group only)     (all assigned units)
```

Use a stable salted hash for envelope assignment and an independent persisted draw for policy assignment. Within a learner use another action draw. Log each probability. Keep the original assignment through serving errors, fallback and scoring retries. In each study, lock the outcome window, update cadence, enrollment horizon and final analysis date before starting. Use fresh units at each stage and each experiment. Freeze measurement allocation after a safety ramp. Pilot operation and any later rollout require separate approval.

## 2. Three experiments with distinct questions

Use offline paired benchmarks first to run the approved models on the same representative synthetic sample. Deterministic reference checks or the frozen scoring rubric grade both answers. Shadow routing can check disagreement, eligibility, overhead and telemetry. Qualification establishes readiness for an experiment. A paired benchmark measures performance on its benchmark. Live traffic reveals the chosen route's outcome for each task, leaving its alternative outcome unobserved.

| Study | Hypothesis and policy comparison | Proposed use of the 10% envelope | Primary analysis population |
|---|---|---|---|
| **Experiment A — fixed model comparison** | A fixed Challenger route meets the agreed quality criterion and operating objective versus fixed Base | Randomize half to Base and half to Challenger | All units assigned Challenger versus all assigned Base inside the envelope |
| **Experiment B — value of learning** | ε-greedy improves the chosen objective versus a strong frozen policy while preserving quality | Randomize half to the frozen policy and half to ε-greedy | All units assigned learning versus all assigned fixed inside the envelope |
| **Experiment C — one alternative learner** | One justified alternative improves the chosen objective versus the frozen specification of ε-greedy from B | Randomize half to ε-greedy and half to the chosen alternative | All units assigned alternative versus all assigned ε-greedy inside the envelope |

Every row uses the predefined unit or cluster for randomization and analysis. The enclosing 90% control stays on the frozen classifier's Base route in this slice. It monitors the operational reference and can support a separately powered secondary comparison. It cannot replace the randomized comparator named in the row.

**Experiment A.** Qualify Challenger for capability, safety, peak capacity and fallback before exposing units. If adequate randomized evidence already exists for this slice and exact versions, review whether A is needed. Otherwise hold its allocation fixed through the planned readout. Include assigned Challenger tasks that fall back to Base. Advance only if the fixed route clears the selected quality and operating gates and there is a concrete reason to learn, such as plausible time-varying performance. A fixed route that meets the customer need may finish the work.

**Experiment B.** Select the strong fixed comparator using prior evidence, then lock it before enrolling fresh units. It may be always-Challenger after A, always-Base, or an approved frozen mixture. Initialize and freeze the learner specification, scoring version, exploration rate and update schedule. Test the entire learning strategy, including warm-up and exploration. Even when both policies serve Challenger on a task, keep it in its assigned group. Shared actions dilute differences. The comparison estimates the effect of policy assignment over the planned horizon. A win against Base alone can arise from Challenger being better, without demonstrating that updates add value.

**Experiment C.** Proceed only if B or offline diagnostics identifies a specific weakness and projected mature counts support another study. Choose one alternative in advance. For example, Thompson sampling may suit reasonably stationary binary rewards when stochastic exploration is useful. A contextual method needs a plausible feature-dependent advantage and enough outcomes per supported segment. Freeze ε-greedy's rules as comparator, reset learners under a prescribed initialization, give each separate learning state and use fresh concurrent units. Evidence used to choose this alternative belongs to design, while C supplies its efficacy test.

For all studies, stop new experimental routing on a forbidden action, broken assignment or probability logging, unavailable rollback, exhausted budget or agreed hard safety limit. Pause for grade coverage, delay, bias or unresolved outcomes that can change the decision. Advance only after the planned mature readout clears the selected objective and guardrails. Inconclusive evidence retains the current frozen policy. A successful study supports a customer decision about the next stage.

## 3. What explore–exploit does inside the envelope

Start with one learner and two model arms. Add at most one alternative algorithm in C when justified. This is a practical starting recommendation. Additional models or policies require their own capacity, exploration and evidence budgets. Parallel variants divide scarce feedback, complicate comparisons and increase exposure.

For ε-greedy, exploitation chooses the eligible action with the highest mature estimated pass rate. With probability ε, exploration samples uniformly from all eligible actions, including the greedy action. Mask infeasible actions first and compute probabilities afterward. With two actions, ε = 0.10 and Base greedy, Base has probability 0.90 + 0.10/2 = 0.95 and Challenger 0.05 within a learning policy.

**Illustrative 1,000-unit allocation.** If the entire 10% envelope is learning, expect 900 control units and 100 learning units. Among the 100, expect 90 exploitation decisions and 10 exploration draws, yielding 95 Base and 5 Challenger selections. The overall Challenger share is 0.10 × 0.05 = **0.5%**. If Challenger becomes greedy, it receives 95 of the 100, or **9.5%** overall. Expected counts vary randomly. Budget for the 19-fold exposure change and enforce a hard count or spend stop independently.

The B/C head-to-head design divides that envelope. In B, learning receives 5% of eligible units. With Base greedy its contribution is 0.05 × 0.05 = **0.25%** overall. If the other 5% follows always-Challenger, total expected Challenger selection is **5.25%**, rising to **9.75%** if Challenger becomes greedy. In A, equal fixed allocation yields **5%** overall Challenger. Compute C's total from both policies' post-mask action probabilities. Exposure includes the fixed comparator's actions as well as exploration. Track actual serving separately.

Refresh ε-greedy means at a predeclared cadence using mature observations from its own group. Specify initialization and tie-breaking before enrollment. An illustrative requirement of 50 mature observations per model before switching is a warm-up rule. It provides no proof of a win. Keep updates paused when grade availability is unreliable.

| Method | How it selects an action | Evidence requirement |
|---|---|---|
| ε-greedy | Best estimated reward plus a uniform exploration draw | Known post-mask mixture probabilities |
| UCB | Estimated reward plus an uncertainty bonus | Initialization and assumptions appropriate to reward and drift. Deterministic conditional choices leave alternatives with zero probability |
| Thompson sampling | Draw reward parameters and select the highest sampled value | Pin priors and updates. A sampled score differs from selection probability |
| Contextual extension | Predict reward using predecision features, with exploration | Enough outcomes and overlap in each supported segment |

When exact action probabilities cannot be computed, record the algorithm, full eligible set, learner snapshot, chosen action, randomization details and an explicit “propensity unavailable” flag. Keep policy assignment probabilities known. Policy-level randomized comparison remains possible. Weighted action-level evaluation requires valid propensities and overlap. A documented randomized mixture can provide support only if its full selection probabilities are known.

## 4. Score answers automatically and wait for reliable rewards

Grade the selected answer against the task rubric with model identity hidden. Use pass = 1 and fail = 0 as the learning reward. Abstentions, scoring outages and immature grades remain unresolved and receive no update. Cost and latency are separate decision metrics.

For invoice extraction with a known synthetic reference, check JSON parsing, required fields, correct amount and currency, and null for a field absent from the source. A guessed purchase-order number fails. Every required check must pass. Different task types need different rubrics.

For an open-ended summary, a fixed LLM judge can check factual accuracy, required coverage and unsupported claims. Give it the prompt, approved source, answer and pinned rubric. Remove arm and model identifiers. Require criterion-level pass, fail or abstain with an evidence reference. An established violation fails the answer. All passes earn a pass. Otherwise abstain. Pin judge model, instructions, schema and decoding settings.

Before enabling reward, test machine-checkable gold examples, known negatives and controlled synthetic corruptions such as changed amounts or omitted facts. Measure false passes and failures where expected outcomes are known. Repeat fixed batches, compare a second frozen judge on a randomized audit sample, and check disagreements by arm, task type and time. Set acceptable error and drift limits before use. Human review can be an optional escalation. The design has no human-grader dependency.

Synthetic tests and judge agreement cannot establish open-ended ground truth. A judge-based win may fail to predict user-quality gains. If independent evidence is weak or arm-specific bias or missingness can swing the decision, pause learning or restrict the task to verifiable outcomes.

Queue scoring asynchronously off the request path. Score all tasks or use randomized sampling with fixed or known positive inclusion probabilities under a budget. Record sampling probability separately. Track judge coverage, lag, cost, errors and abstentions by assigned group. Freeze cohorts after a specified outcome window plus ingestion allowance. Deduplicate scoring retries and version corrections so each decision updates the learner exactly once per valid observation.

## 5. Telemetry and checks

| Record | Required fields |
|---|---|
| Identity and assignment | Experiment/stage, request and decision IDs, pseudonymous unit/cluster ID, assignment time, eligibility and exclusion reasons, classifier version/recommendation, envelope and policy assignment probabilities |
| Selection | Policy version, learner snapshot, predecision feature bins, eligible actions, post-mask probability vector, drawn action and probability, model versions, propensity availability |
| Serving | Actual served action/version, override/fallback reason, attempt IDs, errors/timeouts, request start/end, time to first token (TTFT), total latency including retries, usage and total charge |
| Scoring | Inclusion probability, judge/rubric version, criterion statuses, overall grade, source type, grade arrival, maturity deadline/status, abstention/missing reason, correction version |
| Learning | Observation ID, update time, consumed scoring version, snapshot before/after, update failure/reconciliation status |

Minimize collected content. Keep protected prompt/source/answer material in its approved processing boundary with access and retention controls. Prefer IDs, bins and permitted evidence references in analytics. Use synthetic material for this plan.

Build views for enrollment and group ratios, selected versus served actions, exposure/spend, errors and fallback, grade coverage/lag, quality, cost per success and tail latency. Reconcile decision, attempt and grade IDs. Check probabilities sum to one, masked actions have zero probability, assignments persist, callbacks deduplicate and ledger costs reconcile. Rehearse rollback and A/A assignment checks before target enrollment.

## 6. Evaluate policies on all assigned units

Use intention-to-treat (ITT) by initial policy assignment, including failed exploration, retries and fallback. For each group report enrolled units, mature passes/failures, unresolved grades, total cost, cost per success, mean cost per task, p95 end-to-end latency and SLO attainment. Pool task durations to compute p95. Keep judge cost visible under a predeclared accounting rule.

Cost per successful task equals total serving cost across assigned tasks divided by successes. With randomized partial grading, estimate successes using inverse inclusion probabilities and account for sampling in uncertainty. Deliberately unsampled tasks stay in the population. Bound unresolved sampled grades separately. A zero success denominator makes the ratio undefined.

Before enrollment choose the primary objective. For cost reduction, a useful proposed contract is quality noninferiority with margin δ and cost-per-success superiority or an agreed target. Require the lower confidence bound on treatment minus reference quality to exceed −δ, the upper cost ratio bound to meet the chosen target, and tail-latency/SLO bounds to clear agreed limits. Choose confidence levels and joint guardrail rules in advance. Judge confidence supplies no statistical confidence interval.

**Fictional missingness example.** Each policy has 100 assigned tasks, all selected for scoring. Fixed has 80 passes, 18 failures and 2 abstentions at total cost 100 units of money. Learning has 81 passes, 13 failures and 6 abstentions at cost 90. Cost per confirmed pass is 1.25 versus about 1.11. Treating unresolved grades as possible passes gives quality ranges of 80–82% and 81–87%. Learning minus fixed ranges from **−1 to +7 percentage points before sampling uncertainty**. These point estimates cannot establish a policy win. Investigate asymmetric abstention and apply the prespecified uncertainty and sensitivity analysis.

For full grading, S passes and M unresolved among N assigned imply quality between S/N and (S+M)/N. Difference bounds are treatment lower minus reference upper, through treatment upper minus reference lower. Apply the agreed decision criterion under adverse missingness and plausible judge-error scenarios. Use inference at the randomization unit, accounting for shared learner history, time, clustering and grading sampling.

## 7. Size, monitor and decide

Collect eligible units/day, grade coverage, outcome delay, repeat/cluster structure and approved exposure first. Size quality, cost and latency criteria separately and use the largest requirement. Simulate the learning curve, drift, missingness and guardrails. If permitted duration and exposure cannot resolve the decision, redesign before enrollment.

**Illustrative fixed comparison math.** With independent binary outcomes, 80% baseline pass rate, a four-point difference, two-sided 5% significance and 80% power, a first-order approximation gives N ≈ (1.96 + 0.84)² × 0.8 × 0.2 / [0.04² × 0.5 × 0.5] = **3,136 randomized units** inside A's envelope. At 10% enrollment, expect about 31,360 eligible units plus maturation time. These assumptions serve planning only. Noninferiority, cost ratios and tail bounds need their own sizing.

For the entire 10% envelope assigned to learning, the initial Challenger rate is 0.5% of eligible traffic. An illustrative 50 mature Challenger observations needs about 10,000 eligible units with complete grading. B's half-envelope learner needs about 20,000. Grade coverage c increases these expectations by roughly 1/c. Add the outcome window and update cadence. Sparse feedback can make adaptation impractical.

Inspect safety, spend, assignment validity and scoring health continuously. Schedule learner updates separately from efficacy analysis. Freeze confirmatory allocation and analyze once after the enrollment and label deadlines, or use a prespecified sequential design. Avoid unadjusted repeated efficacy looks. Use fresh cohorts after substantive model, rubric or policy changes. Monitor drift in eligible mix, action shares, labels and model versions. Replay with randomized support can prioritize policies, while shadowing validates routing mechanics. Neither establishes live outcomes for unserved alternatives or reconstructs an arbitrary learner's counterfactual history.

## 8. Real inputs and next action

- [ ] Customer-approved workload, frozen-classifier slice, unit/cluster and interference assumptions.
- [ ] Base/Challenger versions, qualification evidence, fallback and stop owner.
- [ ] Rubric, automated scorer, abstention rules, validation/error limits and protected-data boundary.
- [ ] Quality margin, cost objective/accounting, latency SLO, confidence and stopping rules.
- [ ] Eligible volume, grading coverage/lag, capacity, exposure/spend cap and feasible duration.
- [ ] Selected envelope split, fixed comparator and fresh-cohort boundaries for each authorized study.
- [ ] Reconciled telemetry, synthetic failure rehearsal and a powered measurement plan.

**Next action.** Fill these inputs with the customer and experiment owner, then run the offline scoring and telemetry rehearsal. Use that evidence to decide whether Experiment A is ready for authorization.
