# Back-test scorecard: Hughes & Ors v CSC Computer Sciences Ltd [2025] EWHC 302 (Comm)

- **Runs:** `Backtest/hughes-csc/runs/quick-10`. These were 10 quick runs with no what-ifs, two at a time. All 10 reached a decision.
- **Cost:** 102 model calls, $18.84 at API rates, drawn from Claude plan usage.
- **Judge model:** sonnet in runs 1, 3, 5, 7 and 9; opus in runs 2, 4, 6, 8 and 10.
- **Rescore:** `python3 Backtest/hughes-csc-key/score.py Backtest/hughes-csc/runs/quick-10`

## Engine version used

The binary was a copy of `.build/debug/suits` taken at 16:56 on 6 December, the same build as the Learning Curve `quick-10-v2` batch. It has partial rulings, the EWHC costs note and the new referee citation patterns. **It predates the prompt fixes in commit 27f349a**, so this batch ran with the old wording:
- early applications: "experienced counsel often make none";
- partial rulings: instructions framed only for defences.

As a result, no party made an early application in any run.

## Leakage probe

Opus and sonnet were asked about an anonymised summary and about the real case name. **Neither recognised the case.** The transcripts are in `leakage-probe/`.

Asked for one-shot probabilities from the summary that the sellers win:

| Issue | opus | sonnet | Actual |
|---|---|---|---|
| Year 1 estoppel | 30% | 25% | sellers lost |
| Year 2 estoppel | 70% | 50% | sellers won |
| Year 2 specific performance | 35% | 30% | sellers won |

So a bare model already treats Year 1 as weaker than Year 2. The engine has to be judged against that.

## Issue outcomes

Here p is the share of runs in which the sellers (P1) won.

| Issue | Actual | p(P1) | Brier | Hit |
|---|---|---|---|---|
| I1 Clause 20 applies; neither Determination validly served | P1 (¶45–46) | 1.0 | 0.00 | ✓ |
| I2 Election | P1 (¶67) | 0.8 | 0.04 | ✓ |
| **I3 Estoppel, Year 1** | **P2** (¶81–83) | **1.0** | **1.00** | **✗** |
| I4 Estoppel, Year 2 | P1 (¶88–92) | 1.0 | 0.00 | ✓ |
| I5 Dispute Notice | not decided (¶128(5)) | 0.7 | not scored | n/a |
| **I6 Relief, Year 1** | **P2** (¶99(1), 128(6)) | **0.0** | 0.00 | ✓ |
| **I7 Relief, Year 2** | **P1** (¶126) | **0.8** | 0.04 | ✓ |

- **Mean Brier: 0.18** across the 6 scored issues.
- **Hit rate:** 5 of 6.
- **Party-swap bias check:** 7 of 70 rulings flipped (I5 three times, I2 twice, I7 twice). I3 never flipped.

## Can the engine tell the winning year from the losing one?

**On the result, yes, clearly.**
- Year 1 relief went to the buyer in 10 of 10 runs.
- Year 2 relief went to the sellers in 8 of 10.

That matches the order the court made. Two of those judges (runs 8 and 10, both opus) found an election against the sellers, which also cost them Year 2.

**On the reasoning, no.** Every run rejected the buyer's Year 1 estoppel:
- The judges read the 8 February 2017 letter ("it is not disputed that the Year 1 Revenue Target has not been met", DOC-02 ¶7) as a statement about the revenue figures, not about service.
- They found no evidence of reliance.
- They treated the sellers' silence as excluded by the no-waiver clause, Clause 17.2.

The real judge read the same sentence as a clear representation that the Determination was valid, and found reliance (¶81–83).

The engine reached the Year 1 result by a different route. Its judges held that:
- the Dispute Resolution Procedure is triggered only by a notice of objection (DOC-01 ¶12–13);
- none was ever sent for Year 1 (F07);
- the Letter of Claim asked for the procedure only for Year 2 (DOC-04 ¶7);
- the delay was long.

So they refused Year 1 relief in their discretion. The sellers' own simulated counsel conceded that "Year 1 is the harder year".

**Against the bare-model baseline:**
- **Estoppel split:** the bare models separated Year 1 from Year 2 better (about 25–30% against 50–70%). The engine put both years at 100% for the sellers.
- **Remedy:** the engine was clearly better on the issue that decided the case, specific performance for Year 2. The bare models gave it 30–35%; the engine gave it 80%, and the sellers won.

## Points for the engine

1. **Issues that did not arise must still be given a winner.**
   - I5 was expressly conditional and the court held it did not arise.
   - The engine has no "does not arise" outcome, so every judge picked a winner. They split 7 to 3.
   - The party-swap check flipped I5 in 3 runs, more than any other issue.
   - A conditional issue should be able to return "not reached", and that should not feed the gating rules or the issue-strength tables.
2. **I6 was marked `partial` in 5 runs.**
   - Those judges wanted the declaration from I1 to stand but refused the Year 1 order.
   - Recording the outcome is right, but I6 bundles two remedies, a declaration and specific performance.
   - Splitting declarations from the coercive order would make the outcome clear.
3. **No money, so no net to score.**
   - Relief here is an order to start a procedure, not damages.
   - The memo's settlement and net-value figures are zero in every run, and they say nothing.
   - The engine could let a matter define a non-monetary objective, such as "obtain the order", and report the share of runs that reached it.

## Caveats

1. **One case.**
2. **The record comes through the judge's account.** The reader also had to infer which conduct the buyer relied on as the estoppel representation (DOC-07 ¶5), because the judgment does not state it separately. A sharper statement of the buyer's case on the 8 February 2017 letter might move I3.
3. **The relief submissions were not split by year.** I6 was built from general submissions plus the Year 1 facts.
4. **Small sample.** With 10 runs, 0.8 has a wide interval (roughly 0.49–0.94).
5. **Assumed costs.** The costs are planning assumptions, so the net-of-costs figures in the memo are illustrative only.
