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

## Caveats

1. **One case.** None of this measures calibration. It is a single data point on a one-sided case.
2. **The record is built from the judgment itself.** The facts, quotes and submissions all reach the record through the judge's account. The judge chose what to quote knowing the outcome. Removing the analysis does not remove that selection effect, and it probably favours the winner, here the claimant and our side.
3. **The models may already know the case.** The probe found no recognition, but a decision from August 2025 is within both models' training period.
4. **Small sample.** With 10 runs, the 0.4 on I2 has a wide interval (about 0.17–0.69).
5. **Assumed costs.** Costs are planning assumptions (see the matter README), so the net-of-costs figures in the memo are illustrative only.
6. **An inferred position.** The Defendants' position on I11 was inferred from the issue wording. The judgment records no separate submissions on it.
