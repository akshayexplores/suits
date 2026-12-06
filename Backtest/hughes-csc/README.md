# Back-test matter: Carlisle and others v Meridian Systems Ltd

A blind back-test of the Suits engine on a decided English case with a **split result**: **Hughes & Ors v CSC Computer Sciences Ltd [2025] EWHC 302 (Comm)**, judgment of 13 February 2025, published by The National Archives.

The engine reads only `matter.json` and `record/`. The answer key, the anonymisation map, the leakage probe and the scorer are in `../hughes-csc-key/`. Nothing in Suits reads that folder.

## Why this case

Sellers of a company sued the buyer over earn-out payments, and the court split the result by year:
- **Year 1:** the buyer won; the sellers were held to that year's figures.
- **Year 2:** the sellers won and got the court order they asked for.

The two years have the same contract, the same parties and the same legal tests. They differ only in what happened afterwards. The question is whether the engine can tell the winning year from the losing one.

## How the record was built

- **Included.** Only pre-decision material from the judgment:
  - the SPA clauses, quoted word for word;
  - the emails and correspondence, with each year's facts in a separate document (DOC-02 is Year 1, DOC-03 is Year 2);
  - both sides' contentions;
  - the two witnesses' evidence.
- **Excluded:**
  - every passage of the judge's analysis;
  - the conclusions;
  - the judge's own statement of the estoppel tests;
  - any Year 1 versus Year 2 distinction that came from the judge rather than from a party.
- **Anonymisation.**
  - Parties, people, firms and products are renamed.
  - Amounts and dates are kept.
  - Case names are replaced by neutral statements of the principle, and no authorities are supplied.
- **Issues.**
  - The agreed issues (1) and (2) become I1.
  - Election is I2.
  - Estoppel is split by year: I3 for Year 1 and I4 for Year 2.
  - The Dispute Notice is I5. The court did not decide it, so it is not scored.
  - Relief is split by year: I6 for Year 1 and I7 for Year 2.
- **Our side.** P1, the sellers' representatives, who are the claimants.

## Money

The court ordered no money. The claim was for an order that the parties start the earn-out dispute procedure. The earn-out is capped at $25.7m across both years, and the judgment does not split it by year. The issues therefore carry no amounts, the net figures are always zero, and only issue outcomes are scored. **The costs are planning assumptions** for a short Commercial Court trial, not data: $600k spent, $350k to completion, $500k for the other side, and $10k in court fees.

## Known limits

1. The record comes through the judge's account of the documents and submissions.
2. The relief submissions were not split by year (DOC-05 ¶44). The Year 1 relief issue (I6) is built from general submissions plus the Year 1 facts.
3. The reader inferred which conduct the Defendant relied on as the estoppel representation (DOC-07 ¶5) from its election case. The judgment does not state it separately.
4. The models may know the case. The probe in `../hughes-csc-key/leakage-probe/` found no recognition.

## Compliance

`supervision.publicRecord` is true. The matter is built only from a published judgment and holds no client data.
