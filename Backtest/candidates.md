# Back-test candidates: resolved post-closing M&A disputes

Compiled 6 December 2026. Every case below was checked against the judgment text itself, either the National Archives "Find Case Law" page (and its `/data.xml` full text) or the court's own PDF. Summaries are paraphrased. Appeal status comes from web searches run on 6 December 2026: "none found" means no appeal turned up, not that none exists. Re-check before scoring.

## Top 3 for the first back-test

1. **Learning Curve (NE) Group Ltd v Lewis & Probert [2025] EWHC 1889 (Comm).** The parties agreed a list of 13 numbered issues, and the judgment answers each one in its own "Decision" paragraph. That gives the cleanest ground truth for issue-by-issue scoring. The issues include a contractual time-bar (was the claim served in time?), adequacy of the claim notice, whether the notified amount caps the claim, the liability cap, disclosure, buyer and seller knowledge, breach, quantum and a seller counterclaim. The SPA also had an earn-out that was never earned. Claimed £10.18m, awarded £5.21m, so quantum can be scored as well as win/lose. **Leakage risk: Low** if the engine is given only the background, SPA terms and issue list (paras 8-119).
2. **Hughes & Ors v CSC Computer Sciences Ltd [2025] EWHC 302 (Comm).** A pure earn-out case. Disputes go to an independent accountant, there is a 20-business-day objection time-bar, the earn-out determinations were sent without following the notice clause, and the buyer ran waiver and estoppel defences. The result is split: Year 1 went to the buyer on estoppel, Year 2 to the sellers. That tests whether the engine can tell apart two closely similar sub-issues. Each issue has separate "contentions" and "discussion" sections, which makes a leak-free reconstruction straightforward.
3. **Inspired Education Online Ltd v Crombie [2025] EWHC 1236 (Ch).** Broadest overlap with the Suits sample matter. A buyer's warranty and fraud claim (capped at 35% of consideration), a covenant breach claim (non-compete), a deemed-agreement time-bar on the deferred consideration, a completion-accounts dispute the seller wanted sent back to the contractual expert machinery, and a bad-faith allegation. The parties agreed a detailed list of 23 issues. The claimant lost almost everything, which is a useful check on any engine bias towards "our side". Note: Annex A quotes offensive private emails verbatim; strip or flag it before feeding the text to the engine.

Next best: **Asher v Jaywing [2022] EWHC 893 (Ch)**. A full-trial earn-out case with an oral-variation claim, estoppel, breach of the earn-out statement procedure, the objection-notice time-bar, and line-by-line accounting adjustments set out in an appendix.

---

## Shortlist (8 cases)

### 1. Learning Curve (NE) Group Ltd v Lewis & Anor [2025] EWHC 1889 (Comm)

- **Court / judge / date:** High Court, Business and Property Courts in Bristol, Circuit Commercial Court (KBD). HHJ Russen KC sitting as a High Court judge. Trial March-April 2025; judgment 4 August 2025.
- **URL opened:** https://caselaw.nationalarchives.gov.uk/ewhc/comm/2025/1889 (full text via `/data.xml`)
- **Parties:** Learning Curve (NE) Group Ltd (buyer, claimant) v Richard Huw Lewis and Melanie Probert (sellers, defendants).
- **Summary:** Under an SPA dated 29 October 2021, LCG bought APCymru Ltd (trading as MPCT, an ESFA-funded education provider) for £16.8m initial consideration. The price was 5.5 x EBITDA plus net cash, with an earn-out that was not earned. After completion, an ESFA audit found about £1.25m of over-claimed funding, which LCG repaid. LCG sued for breach of warranty, saying the over-claim had inflated maintainable EBITDA and therefore the price. The sellers had paid £783k under a specific funding indemnity. They said the claim was time-barred, inadequately notified, disclosed or known to the buyer, and capped, and they counterclaimed for repayment of the indemnity sum.
- **Issues decided (agreed List of Issues, para 93):**

| # | Issue | Winner | Notes |
|---|---|---|---|
| 1 | Deemed withdrawal: were proceedings "served" within the Schedule 5 time limit? | Buyer | Para 208. The meaning of "by 14 February 2023" and the interplay of the CPR service rules |
| 2 | Were the warranty claims adequately notified? | Buyer | Para 264 |
| 3 | Does the funding indemnity preclude a warranty claim? | Buyer | Para 314 |
| 4 | Sellers' knowledge (for knowledge-qualified warranties) | Buyer (in part) | Para 490. Mr Lewis was aware of the Condition of Funding breach but not the planned-hours breach |
| 5 | Was the matter disclosed? | Buyer | Para 405 |
| 6 | Were the warranties breached? | Buyer | Para 438. Key warranty plus four others. The "compliance with laws" warranty was not shown breached |
| 7 | Buyer's actual knowledge (including a rectification argument reading "and" as "or") | Buyer | Para 406 |
| 8 | Loss and quantum | Buyer (partial) | £10,180,040 pleaded; **£5,211,625 awarded** (multiple cut from 5.5 to 5.0 on reduced EBITDA). Defendants argued no loss |
| 9 | Is warranty value above the indemnity value? | Buyer | Para 728 |
| 10 | Is the claim capped at the notified estimate (£6,862,240)? | Buyer | Para 265 |
| 11 | Limitation cap | Mixed | Ms Probert capped at £840,650 (consideration received). The award is within Mr Lewis's cap |
| 12 | Mitigation | Buyer | Para 517 |
| 13 | Sellers' counterclaim to recover £783,325 indemnity payment | Buyer | Paras 266-280 |

  The buyer must elect between the indemnity (£783,325) and warranty damages; it elected for damages.
- **Pre-decision reconstruction: High.** The issue list is set out in neutral terms. The SPA provisions are quoted at length (paras 96-119), and each issue opens with the parties' submissions before the analysis. Risk: the background section (paras 8-91) states some facts as found, so give the engine only the SPA terms, the issue list and the submissions paragraphs.
- **Further material / appeal:** The defendants said they would seek permission to appeal and challenge the effect of a Part 36 offer (paras 734-737). No Court of Appeal decision found. New Square Chambers hosts a PDF copy.
- **Fit with Suits sample matter:** time-bar defence (strong; Issues 1, 2 and 10), warranty claim (strong), limitation-of-liability cap (Issue 11), earn-out context (weak; the earn-out was not in dispute). No expert determination issue and no earn-out covenant claim.

### 2. Hughes & Ors v CSC Computer Sciences Ltd [2025] EWHC 302 (Comm)

- **Court / judge / date:** High Court, KBD, Commercial Court. Christopher Hancock KC sitting as a judge of the High Court. Hearing 25-26 November 2024; judgment 13 February 2025.
- **URL opened:** https://caselaw.nationalarchives.gov.uk/ewhc/comm/2025/302 (the page title reads "Mark Hughes"; the judgment names the first claimant as Mr Hugh Hughes)
- **Parties:** Hugh Hughes, Maurice Roche and Sir Alan Yarrow (Sellers' Representatives for the sellers of Fixnetix) v CSC Computer Sciences Ltd (buyer).
- **Summary:** CSC bought Fixnetix under a 2015 SPA for about US$89.3m upfront, plus up to US$25.7m deferred consideration tied to revenue targets. CSC emailed its Year 1 and Year 2 earn-out determinations, showing revenue well below target, without following the SPA's formal notice clause. Under Schedule 10 the sellers had 20 business days to object, after which there was negotiation, then accountant mediation, then an Independent Accountant. The sellers later said the determinations were never validly served, so the objection clock never started. They sought declarations and specific performance of the dispute procedure.
- **Issues decided (para 128):**

| Issue | Winner |
|---|---|
| Does the notice clause (cl. 20) apply to earn-out determinations? | Sellers |
| Were the Year 1 and Year 2 determinations validly served? | Sellers (neither was valid) |
| Election / waiver | Sellers (no election) |
| Estoppel, Year 1 | **Buyer** (sellers estopped from relying on the invalidity) |
| Estoppel, Year 2 | Sellers |
| Validity of the sellers' Dispute Notice (out of time? reasonable detail?) | Not decided; it did not arise |
| Specific performance and discretion (delay, prejudice) | Sellers, Year 2 only: the parties must run the Schedule 10 procedure |

  **Money:** none awarded. The sellers put potential loss at over US$25m; the judge called that figure speculative.
- **Pre-decision reconstruction: High.** Each issue has a "contentions" section separate from "discussion and conclusions". Some typos in the dates.
- **Further material / appeal:** No earlier interlocutory judgments cited. No appeal found. Practitioner notes from RPC, Macfarlanes and Eversheds exist.
- **Fit:** expert/accountant determination procedure (strong; a "send it to the expert" outcome), notice and time-bar on objections (strong), earn-out (strong). No covenant breach claim and no warranty counterclaim.

### 3. Inspired Education Online Ltd v Crombie [2025] EWHC 1236 (Ch)

- **Court / judge / date:** High Court, Business and Property Courts, Business List (ChD). Mrs Justice Joanna Smith. Trial 11-21 March 2025; judgment 20 May 2025.
- **URL opened:** https://caselaw.nationalarchives.gov.uk/ewhc/ch/2025/1236 (full text via `/data.xml`)
- **Parties:** Inspired Education Online Ltd (buyer, claimant) v Tom Crombie (seller, former CEO and sole shareholder of My Online Schooling Ltd, defendant and counterclaimant).
- **Summary:** Inspired bought My Online Schooling under a November 2022 SPA. It had a deferred cash consideration mechanism, completion accounts, a retention, and a liability cap at 35% of cash consideration. Inspired relied on crude private emails between the seller and his COO. It alleged they amounted to concealed gross misconduct, so that warranties were breached and the seller had made fraudulent misrepresentations (the fraud was relied on to escape the contractual limitations). It also alleged a breach of the non-compete covenant, and claimed that a "TC Event of Default" meant the deferred consideration was deemed agreed at about £358k. The seller counterclaimed that neither the completion accounts nor the deferred consideration had been deemed agreed, and that both should go through the contractual machinery.
- **Issues decided (agreed List of Issues, 23 items):**

| Issue | Winner |
|---|---|
| Construction of warranties 8.2 (compliance with laws) and 16.15 (employment disputes) | Split: 8.2 covers directors' statutory duties (buyer); 16.15 read narrowly (seller) |
| Gross misconduct (Issue 2) | Seller |
| Wilful concealment, warranty breach, fraud (Issues 3-8) | Seller. Strictly unnecessary to decide; alternative findings made |
| Quantum on warranty (Issue 9) | Not reached. Seller's valuation expert preferred; findings made in the alternative |
| Breach of non-compete covenant | Seller (no breach) |
| Loss on non-compete (Issue 12) | Not reached |
| TC Event of Default and validity of the Exercise Notice (Issues 13-17, 20) | Seller (no subsisting default; declaration granted). Exercise Notice would otherwise have been valid (buyer, in the alternative) |
| Bad faith regarding the stay (Issue 18) | Buyer (seller's allegation rejected) |
| Deferred consideration deemed agreed? (Issue 19) | Seller ("any" written notification within 20 business days sufficed). Implied-term argument rejected |
| Completion accounts deemed agreed? (Issues 21-23) | Seller. Declaration that his objections go through the Schedule 7 process |

  Overall, the claims were dismissed and the counterclaim declarations granted (para 418). The quantum expert ranges are set out, for example the buyer's expert put the warranty-false value at about £4.6m-£6.0m against a £9m warranty-true enterprise value.
- **Pre-decision reconstruction: Medium-High.** The issues are framed neutrally (para 41) and the parties' submissions are reported per issue. However, the buyer dropped and changed several heads of claim before and at trial (para 40), so the "as pleaded" position must be pinned to a date. Annex A reproduces offensive emails; redact them.
- **Further material / appeal:** No appeal found.
- **Fit:** time-bar / deemed-agreement mechanics (strong), completion accounts and expert machinery versus court (strong), covenant breach (non-compete rather than an earn-out efforts covenant), warranty claim with fraud carve-out from the cap (strong), bad-faith allegation.

### 4. Asher & Ors v Jaywing plc [2022] EWHC 893 (Ch)

- **Court / judge / date:** High Court, Business and Property Courts, Business List (ChD). Robin Vos sitting as a Deputy High Court Judge. Trial 28 February-11 March 2022; judgment 12 April 2022.
- **URL opened:** https://4stonebuildings.com/wp-content/uploads/Final-Judgment-Asher-v-Jaywing.pdf (approved judgment PDF, read in full). The National Archives URL /ewhc/ch/2022/893 returned 404; vLex and BAILII also list the case.
- **Parties:** John Asher, Alexander Craven, Gordon Martin, Matthew Martin and Brian Wadsworth (sellers of about 82.5% of Bloom Media (UK) Ltd) v Jaywing plc (buyer).
- **Summary:** Jaywing bought Bloom in August 2016 for cash plus three earn-outs based on "Contribution" (revenue less costs) to March 2018. The first earn-out was paid. The sellers claimed £1,212,500 (second earn-out) and £40,760 (excess earn-out). Their primary case was a January 2018 oral agreement on new earn-out conditions; their alternatives were estoppel and breach of the SPA's earn-out procedure. Jaywing relied on a no-oral-modification clause, uncertainty, lack of consideration and lack of authority. It also said the earn-out thresholds were missed on a proper calculation.
- **Issues decided:**

| Issue | Winner |
|---|---|
| Was an oral agreement reached on 15 January 2018? | Buyer (no agreement) |
| Would any such agreement be binding (NOM clause, certainty, consideration, authority)? | Buyer (addressed briefly, obiter) |
| Estoppel against relying on the NOM clause or the strict SPA terms | Buyer |
| Breach of Schedule 9 para 4 (buyer prepared the Earn-out Statement itself instead of using the required accountants) | **Sellers** (breach established) |
| Consequence for the objection time-bar and deemed agreement | Sellers (an invalid statement cannot trigger deemed agreement) |
| Quantum: recalculation of Contribution, item by item | Buyer. Contribution £846,248 against a £899,657 threshold, so nil earn-out and **nil damages** |

- **Pre-decision reconstruction: High.** Paras 4-9 set out the issues neutrally, and each SPA adjustment is argued item by item with both experts' figures. Good for scoring individual accounting items.
- **Further material / appeal:** No appeal found. Kirkland, Macfarlanes and RWK Goodman notes exist.
- **Fit:** earn-out (strong), earn-out procedure and accountant role (strong), objection time-bar (medium), estoppel/variation (useful extra issue). No warranty counterclaim.

### 5. Kitcatt & Ors v MMS UK Holdings Ltd & Anor [2017] EWHC 675 (Comm)

- **Court / judge / date:** High Court, QBD, Commercial Court. Males J. Trial 13-24 February 2017; judgment 4 April 2017.
- **URL opened:** https://caselaw.nationalarchives.gov.uk/ewhc/comm/2017/675 (full text via `/data.xml`)
- **Parties:** Kitcatt and 11 other claimants (12 in all), former shareholders of Kitcatt Nohr Alexander Shaw Ltd v MMS (UK) Holdings Ltd (buyer) and Publicis Groupe SA.
- **Summary:** Under a 2011 SPA, the sellers received £5m upfront plus deferred consideration tied to 2012-2013 revenue growth and margins. On actual figures the earn-out was nil. The sellers blamed the loss of Procter & Gamble work. They said the buyer had given a warranty that it knew of no undisclosed circumstances likely to have a material adverse effect on the earn-out results, and that the warranty was breached. They also relied, in the alternative, on a December 2012 agreement adjusting the earn-out calculation. The defendants said the warranty was void for uncertainty, that the facts were disclosed, that there was no relevant knowledge, and that any December 2012 agreement compromised the warranty claim.
- **Issues decided:**

| Issue | Winner |
|---|---|
| Is the buyer warranty enforceable (not void for uncertainty)? How is it construed? | Sellers |
| Were the relevant facts disclosed? | Sellers |
| Buyer knowledge (named individuals) | Sellers |
| Reasonable expectation of material adverse impact | Sellers |
| Breach against MMS | Sellers |
| Claims against Publicis (not party to the SPA) | Publicis |
| Binding December 2012 agreement (Oct 2012 agreement rejected) | Sellers (December), defendants (October) |
| Did the December 2012 agreement compromise the warranty claim? | Defendants |
| Treatment of shared-service fees in the agreed figure | Sellers' alternative: £2.6m not £3.6m |
| Quantum | Pleaded at up to £4.85m on the warranty route; **£2.6m** recovered under the December 2012 agreement. The claimants' £4.85m expert assumption was rejected |

- **Pre-decision reconstruction: Medium.** The pleadings were amended late (the December 2012 agreement was added in January 2017), and one argument was first raised at trial. The judgment flags this, which helps pin the timeline but makes it harder to say what was "as pleaded".
- **Further material / appeal:** No appeal found. RPC and Fox Williams notes exist.
- **Fit:** earn-out (strong), buyer-side earn-out protection (closest English analogue to a buyer covenant claim), settlement/compromise. No time-bar and no expert determination.

### 6. Adie & Anor v Ingenuity Digital Ltd [2024] EWHC 2902 (Ch)

- **Court / judge / date:** High Court, Business and Property Courts in Manchester, Business List (ChD). HHJ Stephen Davies sitting as a High Court judge. Hearing 16-17 October 2024; judgment 18 November 2024.
- **URL opened:** https://caselaw.nationalarchives.gov.uk/ewhc/ch/2024/2902 (full text via `/data.xml`)
- **Parties:** Darryl Adie and Brett Cooper (sellers) v Ingenuity Digital Ltd (buyer).
- **Summary:** This is a Part 8 claim for declarations on an SPA dated 31 January 2022. Deferred consideration was 6 x adjusted EBITDA less a £6m initial payment. The buyer's draft statement deducted £203,822 of written-off invoices owed by a major customer, reducing the sellers' payment by about £1.22m. The buyer also asserted a £1.81m claim under a specific indemnity. The sellers said the buyer could not adjust EBITDA for this (its sole route being the indemnity), or at least could not do both. The SPA also restricted the buyer from acting to avoid or frustrate the deferred consideration (para 5 of Schedule 7).
- **Issues decided:**

| Issue | Winner |
|---|---|
| Sellers' declaration that the O4B write-off cannot be included in EBITDA | Buyer (refused) |
| Is the merits of the adjustment for the expert, not the court? | Buyer (expert determination) |
| Sellers' alternative declaration against double recovery (EBITDA adjustment plus indemnity) | Buyer (declined as premature; left to any later indemnity litigation) |
| Buyer's declarations | Buyer (granted) |

- **Pre-decision reconstruction: High.** Short judgment; both sides' declarations are set out verbatim (paras 141-147) before the analysis. It is a pure construction case with little factual dispute, so leakage is easy to control.
- **Further material / appeal:** No appeal found. Macfarlanes, Eversheds and 4 Stone Buildings notes exist.
- **Fit:** expert determination versus court jurisdiction (strong; the clearest English example found), deferred-consideration / earn-out mechanics, anti-avoidance restriction (mentioned, not decided), indemnity/price-adjustment interaction.

### 7. Drax Smart Generation Holdco Ltd v Scottish Power Retail Holdings Ltd [2023] EWHC 412 (Comm), reversed in part [2024] EWCA Civ 477

- **First instance:** London Circuit Commercial Court. Simon Birt KC sitting as a Deputy High Court Judge. Hearing 19 January 2023; judgment 27 February 2023. URL opened: https://caselaw.nationalarchives.gov.uk/ewhc/comm/2023/412
- **Appeal:** Court of Appeal. Sir Geoffrey Vos MR, Males LJ (lead) and Birss LJ. Heard 16 April 2024; judgment 8 May 2024. URL opened: https://caselaw.nationalarchives.gov.uk/ewca/civ/2024/477
- **Parties:** Drax Smart Generation Holdco Ltd (buyer) v Scottish Power Retail Holdings Ltd (seller).
- **Summary:** Drax bought a generation company for £702m under a 2018 SPA. An easement option needed for the Damhead Creek II site had not been validly assigned to the company, which exposed it to costs. Drax served a notice of claim on the last day of an extended time limit. Scottish Power sought summary judgment on the basis that the notice was defective and a fresh notice would be out of time. Separately, Drax claimed under a reorganisation indemnity.
- **Issues decided:**

| Issue | First instance | Court of Appeal |
|---|---|---|
| Did the warranty and other breach notice give reasonable detail of the nature of the claim and the loss calculation? | Seller (summary judgment; claims barred) | **Reversed: buyer.** Notice sufficient; claims proceed |
| £7.02m aggregate threshold | Buyer (obiter) | Thresholds apply to warranty claims only |
| Indemnity claim time-bar (7-year vs 30-month limit; notice requirements) | Buyer | Upheld: buyer |

  Amounts: pleaded losses of about £8.1m (negotiated easement) or about £6.7m (compulsory acquisition).
- **Pre-decision reconstruction: High** for the notice issue (an interlocutory, document-only dispute). Note: this is a summary judgment, not a trial, so the merits were never decided.
- **Fit:** time-bar on claim notices (strong). Especially useful for scoring because the first-instance result was **reversed**: the back-test should score against the final (CA) outcome and can also report agreement with the first-instance judge.

### 8. Atten Bidco Ltd v Assassa & Ors [2025] EWHC 2347 (Comm)

- **Court / judge / date:** High Court, Business and Property Courts in Birmingham, Circuit Commercial Court (KBD). HHJ Worster sitting as a High Court judge. Trial 15-29 July 2025; judgment 16 September 2025.
- **URL opened:** https://caselaw.nationalarchives.gov.uk/ewhc/comm/2025/2347 (full text via `/data.xml`)
- **Parties:** Atten Bidco Ltd (Node4 group, buyer) v Anna Assassa, Ben Austen, Kelly Atkinson and Richard Baxter (sellers of Tisski Ltd).
- **Summary:** Atten bought IT consultancy Tisski for £45m under an SPA dated 2 November 2022 and claimed breach of warranty on three heads. (1) A National Audit Office contract could not be performed on time or without undue expenditure. (2) The Aquila contract had been terminated shortly before signing without disclosure. (3) The locked-box accounts were overstated by about £90k of unrecoverable WIP. The sellers relied on fair disclosure (including oral disclosure at October 2022 meetings, despite the entire agreement clause), estoppel, and a narrow profitability-only reading of the warranty.
- **Issues decided:**

| Issue | Winner |
|---|---|
| Construction of warranty 13.2.4 (not limited to profitability) | Buyer |
| Fair disclosure via the "RAG report" and data room; meaning of "Disclosed" | Buyer |
| Oral disclosure at the October meetings / estoppel | Buyer |
| Aquila: construction and breach | Buyer |
| MOD WIP accounts warranty | Buyer (£90k; quantum not disputed) |
| Quantum: NAO and Aquila | Buyer (partial). Pleaded estimate about £5.70m (NAO) and £3.59m (Aquila) at a 10x multiple; **awarded £2.0m and £312k**. Warranty-false value set at about £43m against a £45m price |

  Total awarded: £2.402m.
- **Pre-decision reconstruction: Medium-High.** The judgment frames the agreed issues (for example para 26) and quotes the defence; but the buyer did not replead quantum after its expert changed method (paras 249-251), so the "as pleaded" quantum differs from the case run at trial.
- **Further material / appeal:** Time for an appellant's notice was extended pending a consequentials hearing (para 295). No appeal decision found.
- **Fit:** warranty claim (strong), disclosure and entire agreement (strong), quantum by multiple (strong). No time-bar, earn-out or expert determination issue.

---

## Reserves (verified, but weaker fit or interlocutory only)

- **OneCom Group Ltd v Palmer [2024] EWHC 867 (Comm).** Henshaw J, 17 April 2024. https://caselaw.nationalarchives.gov.uk/ewhc/comm/2024/867. The seller's strike-out / summary judgment application on a six-month warranty-claim time-bar was **dismissed**. Warranty claims that could not be quantified until the earn-out Independent Accountants reported were deferred and not time-barred. Estoppel was sent to trial, and an abuse-of-process argument was rejected. Amounts: about £3.3m-£4.6m claimed at various stages; the IA found about £4.8m earn-out due to the seller. Excellent topical fit (earn-out IA, warranty time-bar, double-recovery overlap), but interlocutory. No trial judgment found.
- **MDW Holdings Ltd v Norvill [2021] EWHC 1135 (Ch)**, HHJ Keyser QC, 4 May 2021 (https://caselaw.nationalarchives.gov.uk/ewhc/ch/2021/1135). **Appeal: [2022] EWCA Civ 883**, Newey LJ, Asplin LJ and Whipple LJ, 28 June 2022 (https://caselaw.nationalarchives.gov.uk/ewca/civ/2022/883). An environmental-compliance warranty and deceit claim on a £3.58m share sale. Multiple warranty breaches found; the clause 7.5 notice time-bar was met for leachate claims and partly avoided for others via a deliberate-misconduct carve-out; disclosure and buyer-knowledge defences failed; warranty damages £382,600. The CA upheld the warranty damages but allowed the buyer's cross-appeal on deceit damages and remitted it (up to £625,548 at stake). Fraud-heavy and fact-intensive.
- **Auden McKenzie (Pharma Division) Ltd & Ors v Patel [2019] EWHC 1257 (Comm)**, Robin Knowles J, 17 May 2019. https://caselaw.nationalarchives.gov.uk/ewhc/comm/2019/1257. An interlocutory decision in a £323.5m pharma SPA with earn-outs. Summary judgment of about £13.15m on false invoices; earn-out implied-term arguments left for trial; the seller won a declaration requiring a Year Two earn-out statement. Interlocutory only.
- **Optional Delaware supplement (earn-out efforts covenant; the gap in the English list):** *Fortis Advisors LLC v Johnson & Johnson*, C.A. No. 2020-0881-LWW (Del. Ch. 4 Sept 2024, Will VC), post-trial opinion opened at https://courts.delaware.gov/Opinions/Download.aspx?id=369060. Appeal: *Johnson & Johnson v Fortis Advisors LLC*, No. 490, 2024 (Del. 12 Jan 2026, en banc, LeGrow J), opened at https://www.courts.delaware.gov/Opinions/Download.aspx?id=389980. Up to $2.35bn of earn-outs on the Auris acquisition. The trial court found breach of a "commercially reasonable efforts" covenant, breach of the implied covenant for the first milestone, and fraud on a $100m milestone, and awarded more than $1bn plus interest. The Supreme Court **reversed on the implied covenant / first milestone** (no contractual gap) and **affirmed** the express efforts breaches, the damages method and the fraud finding; it remanded to recalculate. There is also an earlier motion-to-dismiss ruling (2021 WL 5893997, Del. Ch. 13 Dec 2021, not opened). This is the best available test for the sample matter's covenant-breach claims, and the partial reversal is useful for scoring.

## Not included

- Dodika Ltd v United Luck Group Holdings: the first instance [2020] EWHC 2101 (Comm) was reversed by [2021] EWCA Civ 638. Only search snippets and commentary were seen; the judgments were not opened. Verify before use.
- Sparks v Biden (earn-out implied term): the National Archives URL tried returned 404. Not verified.

## Scoring notes for the harness

- Score against the **final** appellate outcome where one exists (Drax, MDW, Fortis). Keep the first-instance result as a secondary label.
- Several issues were decided only in the alternative (Inspired Education Issues 3-9; Asher's NOM points). Tag these as "alternative/obiter" so they can be scored separately or left out.
- For leak-free inputs, prefer the parties' submissions and the issue lists over the narrative background, which is often written as findings.
