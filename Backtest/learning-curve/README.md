# Back-test matter: Harbourside Education Group Ltd v Pritchard and Doran

A blind back-test of the Suits engine against a decided English case: **Learning Curve (NE) Group Ltd v Lewis & Probert [2025] EWHC 1889 (Comm)**, judgment of 4 August 2025. The case is published by The National Archives.

The engine reads only `matter.json` and the files in `record/`. The answer key, the anonymisation map and the scoring script are kept in `../learning-curve-key/`, which nothing in Suits reads.

## How the record was built

- **Source:** the published judgment, which runs to 737 paragraphs.
- **What was used:** only pre-decision material:
  - the agreed background
  - the SPA clauses, quoted word for word
  - the chronology and correspondence
  - each side's submissions on each issue
  - the witness and expert evidence the judgment quotes
  - the contemporaneous documents it quotes (offer letters, heads of terms, the audit letter and report, emails)
- **What was left out:**
  - paragraphs 1–7, which state the result
  - every passage of the judge's analysis or decision
  - the judge's assessment of the witnesses
  - every figure the judge adopted
  - the claimant's Part 36 offer, which equals the award
  - paragraphs 732–737
- **Anonymisation:** parties, witnesses, firms, places and the regulator are renamed. Amounts and dates are kept exactly. Case citations are replaced by neutral descriptions of the principle, and no authorities are supplied.
- **Issues:** the agreed list has 13 issues. They appear here as I1–I8 and I10–I13; there is no I9, because old Issue 9 (warranty value against indemnity value) is folded into I8.
- **Our side:** the buyer (P1, claimant). P2 is both sellers, treated as one respondent.

## Known limits

1. **The record comes from the judge's account.** The original documents are not available. Every fact, quote and submission reaches the record through the judgment, and the judgment chose what to quote with its conclusions in mind. Even with the analysis removed, the selection may lean towards the side that won.
2. **The evidence is summarised.** Witness and expert evidence appears only where the judgment quotes or summarises it. The trial bundle, full statements and expert reports are not available.
3. **Possible anchor on the multiple.** The defendants' expert's floor multiple of 5.0× (DOC-37, DOC-38) is genuine pre-trial evidence, but it is also the multiple the judge adopted.
4. **One inferred argument.** On I11 the judgment records no separate submissions. The Defendants' position was inferred from the wording of the issue.
5. **Costs are planning assumptions, not data.** The judgment does not state the parties' costs. The budget is a rough assumption for a £10m Commercial Court warranty claim taken to a contested trial:
   - our spend to date: £1.2m
   - our cost to completion: £0.9m
   - the other side's cost to completion: £1.6m
   - court fees: £10,000

   These figures affect only the net-of-costs analysis, not the issue rulings or the damages award.
6. **The models may know the case.** It was decided in August 2025 and has been reported. See the leakage probe in `../learning-curve-key/scorecard.md`.

## Compliance

`supervision.publicRecord` is `true`. The matter holds no client data: it is built only from a published judgment. So the compliance gate treats it like a fictional matter: no supervising lawyer or attestation is needed, and it may run on a consumer Claude login. A client prohibition on AI would still block it.

## Running it

```bash
.build/debug/suits validate Backtest/learning-curve
.build/debug/suits run Backtest/learning-curve --quick --no-whatifs --runs 10 --parallel 3 --out Backtest/learning-curve/runs/quick-10
python3 Backtest/learning-curve-key/score.py Backtest/learning-curve/runs/quick-10
```
