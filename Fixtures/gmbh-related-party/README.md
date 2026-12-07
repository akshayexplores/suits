# Fictional GmbH dispute

Linden Circuit Systems GmbH, the German subsidiary of an Indian technology company, is considering a claim over EUR 1.4 million paid to a consultancy run by the former managing director’s relative. The director relies on a 2023 exchange with the Indian group CFO and claims a EUR 180,000 bonus. All names, records, and budget inputs are synthetic. The Landgericht is a provisional fixture setting. The issue list preserves the open arbitration question.

The July reply confirms invoice visibility and processing within budget. It does not establish notice of the relationship or shareholder authority. The later email requests ownership and conflict documentation. The ledger records gross payment rather than proven loss. The bonus hinges on records of target achievement and written confirmation.

DOC-02 is retained locally and omitted from model input. Facts linked to a local-only source are omitted because their summaries may repeat private content. The CFO email what-if instead models procedural exclusion after pleadings. Two other what-ifs test express disclosure and documented shareholder approval. Their facts are assumptions confined to their own runs. Keep private text out of free-form descriptions, unlinked summaries and authority files.

```sh
swift run suits validate Fixtures/gmbh-related-party
swift run suits run Fixtures/gmbh-related-party --mock
```

## Native evidence and model review

The `native/` directory contains a synthetic multipart email and the matching two-row CSV ledger. Import them into a disposable copy of the fixture to preserve the numbered exhibits in this example.

```sh
swift run suits import /path/to/copied-matter /path/to/cfo-july-reply.eml /path/to/payments.csv
swift run suits preview /path/to/copied-matter
swift run suits approve /path/to/copied-matter TOKEN
```

Native imports start local-only. Original bytes are retained under `originals/` and do not enter the model record. The EML importer handles plain-text messages and plain-text MIME bodies, including base64 and quoted-printable text. Attached parts remain in the original. Save a selected attachment separately and import it as its own exhibit if it needs review. HTML-only messages need a plain-text export. Export spreadsheets as UTF-8 comma-delimited CSV first.

In the Mac app, open the imported exhibit under Evidence, clear **Keep document local** if it should be considered for transmission, and mark specific paragraphs for redaction. Review the resulting evidence and other matter fields in **Review → Preview and approve**. A changed model input requires a new approval. Facts citing a local-only document or a redacted paragraph are withheld so their summaries cannot reintroduce the original wording. Facts citing only unredacted paragraphs stay and appear in the preview. Add a separately reviewed fact if the model should see an independently safe summary. The preview covers the matter inputs; later requests may also contain generated arguments and results.

## Decision memo and forum comparison

The issue section shows source anchors, missing evidence, simulated arguments and how each what-if performed. Use it to review whether a run distinguished invoice visibility, disclosure and shareholder approval. Check that the payment ledger has not been treated as the loss calculation and that the bonus remains independently reasoned.

For a same-claim comparison, the fixture includes a hypothetical DIS branch with a separate budget and worksheet. The clause and fee inputs are illustrative.

```sh
swift run suits compare Fixtures/gmbh-related-party --mock --out /path/to/new-comparison
```

Use a separate matter for different parties and remedies, such as an Indian shareholder proceeding. The comparison displays alternatives side by side and does not add their recoveries together.
