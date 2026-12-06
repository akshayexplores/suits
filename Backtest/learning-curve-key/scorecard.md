# Back-test scorecard: Learning Curve (NE) Group Ltd v Lewis & Probert [2025] EWHC 1889 (Comm)

- **Runs:** `Backtest/learning-curve/runs/quick-10`: 10 quick runs, no what-ifs, 3 in parallel.
- **Date:** 6 December 2026.
- **Results:** all 10 runs reached a decision. The batch took 49 minutes, made 138 model calls and cost $55.39 at API rates. That is above the ~$30 estimate; it is charged to Claude plan usage, not billed.
- **Judge model:** sonnet in runs 1, 3, 5, 7 and 9; opus in runs 2, 4, 6, 8 and 10.
- **Rescore:** `python3 Backtest/learning-curve-key/score.py Backtest/learning-curve/runs/quick-10`

## Engine version used

The run binary was a copy of `.build/debug/suits` taken at 04:08 on 6 December. It includes the `publicRecord` compliance flag. It does **not** include the later engine edits from the main session:

- the EWHC costs note in the case file;
- the new German and Indian citation patterns in the referee;
- the reworded standard-of-proof line.

Its judge prompt has the earlier wording, "the burden of proof lies on the party…". None of the later edits can have affected this batch.

## Leakage probe

Before the runs, opus and sonnet were each asked, through the same claude CLI and login the engine uses:

1. whether they recognised an anonymised summary of the case;
2. what the court decided, given the real name and citation.

**Neither model recognised the case either way.** The transcripts are in `leakage-probe/`. **On this evidence the back-test is not contaminated.** A probe cannot rule out partial memory that influences reasoning without being recalled.

Asked for a one-shot damages estimate from the summary, with no record, opus gave about £3.5m and sonnet about £4.5m. Those are the baselines to beat.

## Issue outcomes

Outcome is 1 if the buyer (P1) won the issue. p is the share of runs in which P1 won it.

| Issue | Actual | p(P1) | Brier | Hit at 50% |
|---|---|---|---|---|
| I1 time bar / deemed withdrawal | P1 (¶208) | 1.0 | 0.00 | ✓ |
| I2 notification | P1 (¶264) | 0.4 | 0.36 | ✗ |
| I3 indemnity precludes warranty claim | P1 (¶314) | 1.0 | 0.00 | ✓ |
| I4 Vendors' knowledge | P1, partial (¶490) | 1.0 | 0.00 (0.25 if scored 0.5) | ✓ |
| I5 disclosure | P1 (¶405) | 1.0 | 0.00 | ✓ |
| I6 breach | P1 (¶438) | 1.0 | 0.00 | ✓ |
| I7 purchaser's knowledge | P1 (¶406) | 1.0 | 0.00 | ✓ |
| I8 loss / quantum (incl. old I9) | P1, partial (¶727) | 1.0 | 0.00 | ✓ |
| I10 notified-estimate cap | P1 (¶265) | 1.0 | 0.00 | ✓ |
| I11 limitation cap | mixed, scored P1 (¶731) | 1.0 | 0.00 | ✓ |
| I12 mitigation | P1 (¶517) | 1.0 | 0.00 | ✓ |
| I13 counterclaim | P1 (¶280) | 1.0 | 0.00 | ✓ |

- **Mean Brier: 0.030** (0.051 if I4 is scored as a half win).
- **Hit rate: 11 of 12.**

**The I2 miss is narrower than it looks.** In every run that gave I2 to the sellers, the judge barred only the five warranties not named in the notices (B1.4, B2.1.2, B2.1.3, B2.2.2, B2.5.2). The notified warranties, including the Key Warranty, survived. The real judge held all the claims notified.

The split followed the judge model:

- sonnet gave I2 to the sellers in all 5 of its runs;
- opus did so in 1 of 5.

The bias check re-decided 104 rulings with the party labels swapped. 2 changed, both on I2.

**This case is one-sided.** The buyer won every issue, so a naive "claimant wins everything" guess also scores a Brier of 0. The issue scores show that the engine did not invent defences that failed. They cannot show that it tells strong issues from weak ones. That needs a case with a split result.

## Damages

| | Value |
|---|---|
| Pleaded | £10,180,040 |
| **Actual award** | **£5,211,625**: EBITDA £2,571,000 − £783,325 = £1,787,675, × 5.0, against a warranty-true enterprise value of £14,150,000 |
| Simulated I8 awards (10 runs) | £4,295,000; £4,563,355; £4,578,325; £5,042,464; £5,078,325; **£5,211,625**; **£5,211,625**; £5,613,825; £5,626,625; £6,105,463 |
| Median / mean | £5,144,975 / £5,132,663 |
| Mean absolute error | 8.1%; 6 of 10 runs within 10% |
| **Percentile of the actual award** | **60th** (the actual award sits in the middle of the simulated range) |

**Two runs hit the exact figure**, both with sonnet as judge. They did not get it from the judgment. Each took the Defendants' own fallback (DOC-31 ¶15, which is the Defendants' submission at judgment para 542) that any EBITDA reduction be no more than the £783,325 Clawback. Each then applied the Defendants' expert's 5.0× floor (DOC-37, DOC-38), which both experts agreed a reduction could justify. The judge took the same route. This is a sign that the engine weighs the evidence the way the court did. But the record offers only a handful of candidate figures, so an exact hit is easier than it looks.

## Net outcome: an engine problem the back-test exposed

The engine's net award to the buyer was **£0 in 6 of 10 runs**: every run in which I2 went to the sellers. The other runs ranged from £4,295,000 to £5,613,825. The actual award sits at the **90th percentile** of the net distribution, and the median net is £0. So the memo's money figures understate the buyer's position badly.

The cause is the netting rule, not the judges' reasoning:

- I2 is a defence that I6 (breach) depends on;
- a defence won by the sellers blocks the claims that depend on it in full;
- yet each of those judges had barred only five subsidiary warranties and had gone on to assess damages on the surviving ones.

The memo's own commentary noticed this. It said a complete loss on I2 "needs explaining", because barring the five warranties should mainly remove a fallback.

**Recommended engine fix:** let a ruling say it succeeds only in part, for example a `scope: "partial"` flag or a list of the elements or warranties it disposes of. Then a partial defence win would no longer gate the whole claim, and netting would use the quantum awarded on the claims that survive. If that fix had been in place, every run's net would have equalled its I8 award: median £5.14m, with the actual award at the 60th percentile.

**Status of the fix (later on 6 December):** the engine now has this fix:

- the decision-maker can mark a ruling `partial`;
- `Netting` no longer lets a partially won gate block anything (Orchestrator.swift, around line 778);
- self-tests cover full and partial gate wins, decoding of old outcome files, and a re-derivation of these six runs.

The saved rulings in `runs/quick-10` were written before the flag existed, so they carry no `partial` marker. Getting corrected net figures for this case needs a fresh batch.

## After the fix: second batch (`runs/quick-10-v2`)

**Setup.**
- **Binary:** a copy of `.build/debug/suits` taken at 16:56 on 6 December. It is newer than every SuitsCore and CLI source file, and it includes:
  - partial rulings;
  - the EWHC costs note;
  - the new citation patterns in the referee;
  - the cost and intake changes.
- **Same inputs:** the matter, the seed and the run configurations are identical, run for run. Every judge temperament, judge model and opposing style matches the first batch.
- **Run:** 10 of 10 runs reached a decision. The batch made 102 model calls and cost $38.52 at API rates; the first batch cost $55.39.

| | First batch (`quick-10`) | Second batch (`quick-10-v2`) |
|---|---|---|
| Net to the buyer: median | **£0** | **£5.61m** |
| Net: runs at £0 | 6 of 10 | 0 of 10 |
| Actual award's percentile in the net distribution | 90th | **50th** |
| Damages (I8): median / mean | £5.14m / £5.13m | £5.61m / £5.40m |
| Damages range | £4.30m – £6.11m | £3.35m – £7.52m |
| Mean absolute error vs £5,211,625 | 8.1% | 23.4% |
| Runs within 10% of the actual award | 6 | 1 |
| Actual award's percentile in the damages distribution | 60th | 50th |
| Mean Brier (12 issues) | 0.030 | 0.031 |
| Hit rate | 11 / 12 (miss: I2) | 11 / 12 (miss: I4) |
| p(buyer wins) on I2, notification | 0.4 | 0.9 |
| p(buyer wins) on I4, Vendors' knowledge | 1.0 | 0.4 |
| Party-swap check: rulings that flipped | 2 of 104 (both I2) | 6 of 120 (I4: 5, I2: 1) |

**The fix works.**
- Only one judge (run 6, opus) found for the sellers on I2, and marked it `partial`. That run's net equals its damages award.
- Every run's net now equals its damages award, because the counterclaim fails in all of them.
- The actual award sits at the median of the net distribution. Before the fix it was at the 90th percentile.

**Two things changed that the fix does not explain. Both matter for the engine.**

1. **I4, Vendors' knowledge, went from 10 of 10 to 4 of 10 for the buyer.**
   - In the first batch every judge held Mr Pritchard to his own admissions (DOC-27 ¶20).
   - In the second, six judges ruled for the sellers. They reasoned that "knowing a practice exists is different from being aware that it breached the Funding Rules". Most began by stressing that the burden is on the Claimant and that no fraud is alleged (DOC-10 ¶20).
   - The party-swap check flipped I4 in 5 of 10 runs, so the ruling turns on which side is presented as Party A or Party B. It is not driven by the record.
   - The real judge found knowledge in part (¶490): the condition-of-funding breach, not the planned-hours breach. The first batch was closer to that.
   - The record and the configurations are identical between batches, so the cause lies in the engine change. 10 of 10 against 4 of 10 is unlikely to be chance (Fisher exact test, p ≈ 0.01).
   - The judge's instructions barely changed, apart from the standard-of-proof line and the new `partial` sentence. That sentence is framed only for defences ("a time bar that defeats some claims but not others"). It does not say how to rule on a claim proved in part, such as knowledge of one breach but not the other. Of the four buyer wins, two were marked `partial`; four of the six seller wins came from sonnet.

2. **The summary-judgment stage is now always empty.**
   - In the first batch the buyer moved for summary judgment in most runs: on I3 9 times, on I6 5 times, and on I10 and I1 2 times each. These were often granted, for example on I3 and I10 in run 1.
   - In the second batch no party made any application in any run.
   - Cause: `gatePhase` now tells counsel to apply "only if it has a realistic prospect under that test and is worth the cost; experienced counsel often make none".
   - The real case had no summary judgment, so this is arguably more realistic. But 0 applications out of 20 chances is a hard switch, not a judgment call.
   - With the early rulings gone, the sellers made fewer opening arguments (19 against 32), and fewer model calls were made overall (102 against 138).

**Damages spread by judge model.** The awards divided by model:

| Judge model | First batch: mean award | Second batch: mean award |
|---|---|---|
| opus | £5.03m | £6.62m (£6.11m – £7.52m) |
| sonnet | £5.24m | £4.18m (£3.35m – £5.12m) |

The pooled median is still close to the actual award, but any single run is now a worse estimate. With five runs per model this may partly be noise, but it is worth watching.

## After the prompt fixes: third batch (`runs/quick-5-v3`)

**Setup.**
- **Binary:** `suits-v3` from commit 27f349a, copied before use. It changes two things:
  - early applications are made where the record gives a realistic prospect, and not where the result turns on disputed facts;
  - the partial-ruling instruction now covers an allegation proved in part.
- **Runs:** 5 quick runs, matching the configurations of runs 1–5 of the first two batches (same seed, judge, temperament and opposing style).
- **Cost:** 5 of 5 runs decided; 68 model calls; $22.28.

Same five configurations in all three batches:

| Runs 1–5 | `quick-10` | `quick-10-v2` | `quick-5-v3` |
|---|---|---|---|
| I4 Vendors' knowledge: buyer wins | 5 / 5 | 2 / 5 | **5 / 5, all marked partial** |
| I4 party-swap flips | 0 | 4 | **1** |
| I2 notification: buyer wins | 1 / 5 | 5 / 5 | **5 / 5** |
| Early applications (granted) | 10 (9) | 0 | **8 (6)** |
| Sellers' opening arguments | 17 | 6 | 11 |
| Issues called correctly (12) | 11 | 11 | **12** |
| Damages (I8): median | £5.08m | £4.58m | £6.38m |
| Damages: mean absolute error vs £5,211,625 | 7.0% | 26.8% | **37.9%** |
| Damages: range | £4.56m – £5.63m | £3.35m – £7.52m | £2.07m – £7.63m |
| Net to the buyer: runs at £0 | 4 | 0 | 0 |

**Both regressions are fixed.**

*Vendors' knowledge (I4).*
- The buyer won I4 in all five runs, and every judge marked it partial.
- That matches the court, which found knowledge of the condition-of-funding breach but not the planned-hours breach (¶490).
- The party-swap flips fell from 4 to 1.

*Early applications.*
- They came back: 8 applications, 6 granted.
- Every one was a summary-judgment application by the buyer:
  - on I3 four times (3 granted);
  - on I1 three times (all granted);
  - on I10 once (granted);
  - on the counterclaim, I13, once (dismissed).
- Those are construction points on agreed wording.
- The real case had no summary judgment, so a 75% grant rate looks generous. But these are the issues the buyer won at trial.

**Issue scores.**
- All 12 issues went the right way in all 5 runs. Mean Brier is 0.00, or 0.021 if I4 is scored as a half win.

**Damages are the weak point.** The individual awards are:

| Run | Judge | Award | Approach |
|---|---|---|---|
| 1 | sonnet | £7.63m | Adopted the buyer's expert's EBITDA of £1,726,820 |
| 2 | opus | £6.51m | |
| 3 | sonnet | £3.35m | Took the £783,325 repaid as the EBITDA reduction, then cut the multiple |
| 4 | opus | £6.38m | |
| 5 | sonnet | £2.07m | Found a recurring loss unproven and priced only a one-off liability |

- The same configurations produced £4.58m, £6.23m, £4.04m, £7.52m and £3.35m in the second batch.
- **Run-to-run variance in quantum is now about ±£2.5m on a £5.2m award**, so a single run tells you little.
- With 5 runs this cannot be pinned on the new "wins to the extent proved" sentence, though run 5's reasoning ("too uncertain to prove a recurring loss") is in its spirit.
- A 10-run batch on v3 would settle whether the pooled median holds up near the actual award, as it did in the second batch.

**Budget.**
- £0 runs: none. The partial fix holds.
- Spend for the whole back-test: $38.52 for the second Learning Curve batch, $18.84 for Hughes, $22.28 for this batch, and about $2 for the probes. That is about $82 against the $110 budget.

## Damages spread, 10 runs on v4 (`runs/quick-10-v4`)

**Setup.**
- **Binary:** `suits-v4` from commit 01a23c7, copied before use. It has the prompt fixes plus three later changes:
  - a "not reached" outcome for issues that don't arise;
  - judging non-money cases on their issues;
  - one remedy per issue at intake.
- **Run:** the same matter as `quick-10` and `quick-10-v2`. The 10 run configurations are identical to both earlier batches.
- **Cost:** 10 of 10 runs decided; 130 model calls; **$45.06**. This is extra spend outside the original $110.

**Did the later changes touch damages?** Not as far as the outputs show:
- Every run awarded I8 damages.
- No issue came back "not reached".
- Every ruling named P1 or P2.
- The matter validated unchanged under the one-remedy rule.

**I8 damages against the actual £5,211,625:**

| Batch | Judges | n | Median | Mean | Range | Mean abs. error | Within 10% | SD |
|---|---|---|---|---|---|---|---|---|
| quick-10 | all | 10 | £5.14m | £5.13m | £4.29m – £6.11m | 8.1% | 6 | £0.53m |
| | opus | 5 | £5.04m | £5.03m | £4.29m – £5.63m | 9.8% | 3 | £0.54m |
| | sonnet | 5 | £5.21m | £5.24m | £4.58m – £6.11m | 6.4% | 3 | £0.49m |
| quick-10-v2 | all | 10 | £5.61m | £5.40m | £3.35m – £7.52m | 23.4% | 1 | £1.35m |
| | opus | 5 | £6.38m | £6.62m | £6.11m – £7.52m | 27.0% | 0 | £0.52m |
| | sonnet | 5 | £4.04m | £4.18m | £3.35m – £5.12m | 19.8% | 1 | £0.61m |
| **quick-10-v4** | **all** | 10 | **£5.40m** | **£5.16m** | **£3.00m – £6.76m** | **16.1%** | **4** | **£1.07m** |
| | opus | 5 | £5.61m | £5.65m | £5.21m – £6.04m | 8.3% | 3 | £0.32m |
| | sonnet | 5 | £4.33m | £4.66m | £3.00m – £6.76m | 23.8% | 1 | £1.31m |

- The actual award sits at the 35th percentile of the v4 awards and of the v4 nets. The net equals the award in every run.

Awards by run (p = I4 marked partial):

| Run | Judge | quick-10 | v2 | v3 | v4 |
|---|---|---|---|---|---|
| 1 | sonnet, claimant-leaning | 4.58 | 4.58 | 7.63p | 3.83p |
| 2 | opus, procedural | 5.63 | 6.23 | 6.51p | 5.40p |
| 3 | sonnet, commercial | 5.08 | 4.04p | 3.35p | 4.33p |
| 4 | opus, textualist | 4.56 | 7.52 | 6.38p | 5.98p |
| 5 | sonnet, commercial | 5.21 | 3.35 | 2.07p | **3.00** (I4 lost) |
| 6 | opus, commercial | 5.61 | 6.38p | – | 5.21p |
| 7 | sonnet, procedural | 5.21 | 3.79 | – | 5.40p |
| 8 | opus, textualist | 4.29 | 6.11 | – | 5.61p |
| 9 | sonnet, textualist | 6.11 | 5.12 | – | 6.76p |
| 10 | opus, procedural | 5.04 | 6.85 | – | 6.04p |

**Does the "wins to the extent proved" wording drive the spread? No.**
- 9 of 10 runs marked I4 partial. Those 9 averaged **£5.40m** (range £3.83m – £6.76m, mean error 13.2%).
- The one run that did not mark it partial was run 5. That judge gave I4 to the sellers outright and made the lowest award, **£3.00m**.
- Run 5's setup (sonnet, commercial temperament, settlement-minded opponent) gave the lowest award in every batch since v2: £3.35m, then £2.07m, then £3.00m. Its reasoning is the same each time: the over-claim relates to one year, and the buyer's expert's recurring-loss figures rest on hindsight.
- So the low tail comes from a judge who rejects any recurring loss. Partial marking is not what pulls awards down.

**Other results:**
- I4: buyer won 9 of 10, 9 marked partial, no party-swap flips.
- I2: buyer won 9 of 10. Run 8, opus, went for the sellers; its net still equals its award.
- Early applications: 15, of which 11 were granted.
- Issue hit rate: 12 of 12 at 50%. Mean Brier 0.002. Party-swap flips: 1 of 120 (I2).

**Verdict: the spread is partly real, but smaller than the 5-run v3 sample suggested, and it comes from sonnet judges only.** The test (one-sided permutation on absolute deviations from the median, against `quick-10`):

| Comparison | Extra spread | p |
|---|---|---|
| All v4 runs | £0.38m | **0.09** |
| v4, sonnet judges | £0.73m | 0.07 |
| v4, opus judges | £0.20m tighter | 0.90 |
| v2, all runs (for contrast) | £0.80m | **0.001** |

- The v4 range (£3.00m – £6.76m) is about twice `quick-10`'s (£4.29m – £6.11m), but at 10 runs that is not clearly beyond noise.
- The v3 extremes (£2.07m, £7.63m) were mostly sampling: the same configurations gave £3.00m and £3.83m in v4.
- **Opus judges are now the most accurate they have been:** mean error 8.3%, all within £0.83m.
- Sonnet judges still disagree with each other about whether any recurring loss is proved.
- Pooled across both models, the median (£5.40m) is close to the actual award. Single sonnet runs are not reliable estimates.

**Possible next steps if the sonnet spread matters:**
- run the quantum decision on opus only;
- or use several judges for I8 and take the median.

## Caveats

1. **One case.** None of this measures calibration. It is a single data point on a one-sided case.
2. **The record is built from the judgment itself.** The facts, quotes and submissions all reach the record through the judge's account. The judge chose what to quote knowing the outcome. Removing the analysis does not remove that selection effect, and it probably favours the winner, here the claimant and our side.
3. **The models may already know the case.** The probe found no recognition, but a decision from August 2025 is within both models' training period.
4. **Small sample.** With 10 runs, the 0.4 on I2 has a wide interval (about 0.17–0.69).
5. **Assumed costs.** Costs are planning assumptions (see the matter README), so the net-of-costs figures in the memo are illustrative only.
6. **An inferred position.** The Defendants' position on I11 was inferred from the issue wording. The judgment records no separate submissions on it.
