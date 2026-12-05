# Harbourside Education Group Ltd v Pritchard and Doran (back-test)

**Simulation output, not a prediction.** Stress test for Harbourside Education Group Ltd (claimant) · Commercial Court of England and Wales, CPR with PD 57AD and PD 57AC; Commercial Court Guide · 10 analysed runs (quick mode)

> Built from a published judgment for back-testing. No client data.

**Question:** How is the court likely to decide each of the agreed issues, and what damages is the Claimant likely to recover?
**Success means:** A probability for each agreed issue and a distribution of the damages award and net recovery, with the main vulnerabilities on each side.

## Bottom line
- Value of continuing to the end for Harbourside Education Group Ltd, after remaining costs: **GBP 968k** (risk-neutral average across runs).
- Walk-away point for Harbourside Education Group Ltd: **GBP 968k**. The least Harbourside Education Group Ltd should accept to settle now.
- A settlement range exists between **GBP 968k** and **GBP 3.48M** (net payment to the claimant).
- Net merits result for Harbourside Education Group Ltd: worst case GBP 0, likely GBP 0, best case GBP 5.04M (10th, 50th and 90th percentiles of runs).
- Weakest issues: **I2 Notification: were the warranty claims notified with sufficient particularity?** (won in 40% (19%–65%) of runs); **I1 Time bar: are the claims deemed withdrawn because proceedings were not served by 14 February 2023?** (won in 100% (79%–100%) of runs).
- Most frequent vulnerability: **Five warranties first named in the particulars are barred for want of notice** (in 100% of runs; fixable).

## Reading of the results
*Written by the model from the figures in this memo. Check it against the tables below.*

This is a small simulation: 10 runs in quick mode. Treat the figures below as a guide to judgment, not as forecasts. On almost every agreed issue the runs went the same way. Harbourside won in all 10 runs on the time bar (I1), the Funding Indemnity point (I3), Vendors' knowledge (I4), disclosure (I5), breach (I6), purchaser's knowledge (I7), loss (I8), the notification cap (I10), the Schedule 5 cap (I11), mitigation (I12) and the £783,325 counterclaim (I13). That only shows the runs were stable. They all used the same record, so they may share the same blind spot. The one issue that splits them is notification (I2), which Harbourside won in 4 of 10 runs. When the labels were swapped, the winner changed in 2 runs, and the range around that share spans 50%. The runs do not separate the parties on this issue, so it should be treated as a genuine toss-up.

That one issue drives the money. Every run Harbourside won on I2 produced an award of about £4,878,661, and every run it lost produced nothing. This is why the net award is £0 in the middle run and positive in only 4 of 10 runs, with a mean of £1,951,464.4 and a 90th-percentile figure of £5,042,464. Once costs are included, the middle run is −£3,148,250 and the mean is −£232,185.6. We should test the all-or-nothing pattern before relying on it. The run narratives say barring the five unnotified warranties (B1.4, B2.1.2, B2.1.3, B2.2.2, B2.5.2) should mainly remove a fallback, so a complete loss on I2 needs explaining. Even where Harbourside wins, quantum is cut sharply. The judge applied the Vendors' 5.0x floor and reduced the recurring MEBITDA reduction to £500,000. He measured the one-off at £783,325 rather than £1,247,464, and he refused the unpleaded net-cash deduction. The result was a gross award of £4,578,325 against £10,180,040 claimed. The main causes were on our side:
- The pleaded permanent deduction at 3x was not supported by our own expert and was never amended.
- Mr Hartley's figures rested on hindsight proxies.
- Our post-completion documents blamed the ERG cessation.
- Mr Ashby withdrew his "mini-audit" evidence.

The Vendors' weak points are also clear. Their time-bar, cap, exclusivity and counterclaim arguments failed in every run. However, the time-bar point (service at 14:57 on the last day) was the only argument that could have defeated the whole claim, and we left ourselves no margin on it.

On a risk-neutral basis, continuing is worth about £967,814 to Harbourside. That is the least it should accept now. It is worth about −£3,477,814 to the Vendors, which is the most they should pay now. The difference comes mostly from costs to completion: £905,000 for us and £1,605,000 for them. That leaves a bargaining range of roughly £967,814 to £3,477,814. These figures make no allowance for risk appetite, interest, delay or enforcement. Given that 6 of 10 runs ended with nothing, there is a strong case for settling within that range rather than running to judgment on a coin-flip issue.

Three actions would most improve the position:
1. **Close the notification gap.** Serve a standalone supplementary notice naming every arguably engaged warranty before the 29 April 2023 long-stop, then issue or amend proceedings within eight months of it. Do not rely on the conditional 16 June 2022 letter or on the claim form counting as a fresh notice; both arguments failed.
2. **Re-plead quantum to follow the expert.** Amend paragraph 52 to plead the recurring retention and GCSE effects and the one-off net-cash head as alternatives, across a range of multiples. Support this with contemporaneous evidence, ideally from an independent funding-rules expert, rather than post-SPA proxies.
3. **Remove avoidable procedural and witness risk.** Serve well inside contractual deadlines, with evidence that the clause 13.1 formalities were met. Check every witness statement against the documents before service so that cross-examination produces no further retractions.


## Issue by issue
Share of runs in which Harbourside Education Group Ltd won each issue, with a 90% interval. Low interval width needs more runs, not more confidence.

| Issue | Kind | Won by us | Runs | Unanimous | Swap flips |
|---|---|---|---|---|---|
| I1 Time bar: are the claims deemed withdrawn because proceedings were not served by 14 February 2023? | procedural | 100% (79%–100%) | 10 | 100% | 0 |
| I2 Notification: were the warranty claims notified with sufficient particularity? | defence | 40% (19%–65%) | 10 | 100% | 2 |
| I3 Does the Funding Indemnity preclude a warranty claim for the Clawback? | defence | 100% (79%–100%) | 10 | 100% | 0 |
| I4 Vendors' knowledge: were the Vendors aware of the matters making the knowledge-qualified warranties untrue? | claim | 100% (79%–100%) | 10 | 100% | 0 |
| I5 Disclosure: were the matters giving rise to the claims Disclosed? | defence | 100% (79%–100%) | 10 | 100% | 0 |
| I6 Breach: were the warranties relied on untrue at the SPA date? | claim | 100% (79%–100%) | 10 | 100% | 0 |
| I7 Purchaser's knowledge: did the Claimant have actual knowledge of the matters giving rise to the claims? | defence | 100% (79%–100%) | 10 | 100% | 0 |
| I8 Loss and quantum: the diminution in the value of the shares (including whether the warranty claim is worth more than the indemnity claim) | quantum | 100% (79%–100%) | 10 | 100% | 0 |
| I10 Is the claim capped at the £6,862,240 estimate given in the notification? | defence | 100% (79%–100%) | 10 | 100% | 0 |
| I11 Limitation cap: which Schedule 5 cap applies, and what is each Vendor's maximum liability? | defence | 100% (79%–100%) | 10 | 100% | 0 |
| I12 Mitigation: did the Claimant fail to mitigate its loss? | defence | 100% (79%–100%) | 10 | 100% | 0 |
| I13 Counterclaim: are the Defendants entitled to repayment of the £783,325 paid under the Funding Indemnity? | counterclaim | 100% (79%–100%) | 10 | 100% | 0 |

- I1: Consistent across runs under the variations drawn; agreement across runs is not confidence.
- I2: The party-swap check changed the winner in 2 run(s): treat this as model sensitivity, not signal. The 90% interval spans 50%: the runs do not separate the sides on this issue.
- I3: Consistent across runs under the variations drawn; agreement across runs is not confidence.
- I4: Consistent across runs under the variations drawn; agreement across runs is not confidence.
- I5: Consistent across runs under the variations drawn; agreement across runs is not confidence.
- I6: Consistent across runs under the variations drawn; agreement across runs is not confidence.
- I7: Consistent across runs under the variations drawn; agreement across runs is not confidence.
- I8: Consistent across runs under the variations drawn; agreement across runs is not confidence.
- I10: Consistent across runs under the variations drawn; agreement across runs is not confidence.
- I11: Consistent across runs under the variations drawn; agreement across runs is not confidence.
- I12: Consistent across runs under the variations drawn; agreement across runs is not confidence.
- I13: Consistent across runs under the variations drawn; agreement across runs is not confidence.

## Stage by stage
| Stage | Reached | Survived | Share | Cumulative | Related real-world rate |
|---|---|---|---|---|---|
| Matter set-up, case theory and pre-action letters | 10 | 10 | 100% (79%–100%) | 100% |  |
| Claim form, particulars of claim, defence and reply | 10 | 10 | 100% (79%–100%) | 100% |  |
| Strike-out, summary judgment and jurisdiction | 10 | 10 | 100% (79%–100%) | 100% |  |
| Judgment | 10 | 4 | 40% (19%–65%) | 40% |  |

- Our case did not end adversely in this phase.
- Our case was not ended by an application the other side moved.
- We prevailed on the merits: a net award in our favour.

## Money
Net result for Harbourside Education Group Ltd across runs (positive = paid to Harbourside Education Group Ltd).

| | Worst (P10) | Likely (P50) | Best (P90) | Mean | Positive in |
|---|---|---|---|---|---|
| Merits only | GBP 0 | GBP 0 | GBP 5.04M | GBP 1.95M | 40% |
| Including costs | −GBP 3.15M | −GBP 3.15M | GBP 4.31M | −GBP 232k | 40% |

Net monetary result for Harbourside Education Group Ltd across runs (positive = paid to us). Percentiles are nearest-rank: best = 90th, likely = median, worst = 10th. Runs that ended early count with their actual result. "Including costs" adds costs shifted to us and subtracts our own costs in the run.

## Decision tree
Branch shares are frequencies across runs (90% interval); values are average merits results for Harbourside Education Group Ltd on that path.
```
Early disposal and interim relief: application on I3 Does the Funding Indemnity preclude a warranty claim for the Clawback? moved by Harbourside Education Group Ltd (EV GBP 1.95M) · 10 runs
  90% [65%–98%] Early disposal and interim relief: application on I6 Breach: were the warranties relied on untrue at the SPA date? moved by Harbourside Education Group Ltd (EV GBP 2.17M) · 9 runs
    44% [22%–70%] Granted in part; case continues → GBP 2.66M · 4 runs
    56% [30%–78%] Refused or not raised; case continues → GBP 1.77M · 5 runs
  10% [2%–35%] Refused or not raised; case continues → GBP 0 · 1 runs
```
Hurdle tree built from the runs: branch probabilities are observed frequencies on each path (90% Wilson ranges), leaf payoffs are the mean merits result of the runs on that path, from Harbourside Education Group Ltd's side. Costs are excluded. 1 less frequent gate(s) were left out and averaged into the leaves. A variable with only one observed outcome on a path is collapsed.

## Settlement
| Party | Expected merits result | Costs shifted | Remaining own costs | Value of continuing | Walk-away point |
|---|---|---|---|---|---|
| Harbourside Education Group Ltd (us) | GBP 1.95M | −GBP 79k | GBP 905k | GBP 968k | GBP 968k |
| Owen Pritchard and Carys Doran (the Vendors) | −GBP 1.95M | GBP 79k | GBP 1.60M | −GBP 3.48M | GBP 3.48M |

**How the value moves after each application** (claimant's value / respondent's value, change from now):
- Application on I1 Time bar: are the claims deemed withdrawn because proceedings were not served by 14 February 2023? by Harbourside Education Group Ltd, dismissed in 2 of 10 runs: −GBP 1.95M (−GBP 2.92M) / −GBP 562k (GBP 2.92M); only 2 runs, so treat as anecdotal
- Application on I10 Is the claim capped at the £6,862,240 estimate given in the notification? by Harbourside Education Group Ltd, granted in 2 of 10 runs: GBP 1.54M (GBP 571k) / −GBP 4.05M (−GBP 571k); only 2 runs, so treat as anecdotal
- Application on I3 Does the Funding Indemnity preclude a warranty claim for the Clawback? by Harbourside Education Group Ltd, granted in 9 of 10 runs: GBP 1.29M (GBP 324k) / −GBP 3.80M (−GBP 324k)
- Application on I6 Breach: were the warranties relied on untrue at the SPA date? by Harbourside Education Group Ltd, granted in 5 of 10 runs: GBP 1.15M (GBP 180k) / −GBP 3.66M (−GBP 180k)

Risk-neutral values. EV of continuing = expected net award + expected costs shifted − own cost to completion (budget, plus half the tribunal and institution fees). Sunk costs are ignored. Remaining cost is charged in full even for runs that end early, so values are conservative. No allowance for risk appetite, interest, delay or enforcement risk. After-gate values condition on the runs with that gate result.

## Vulnerabilities
| # | Weakness | Issue | In runs | Changed the ruling | Severity | Fix |
|---|---|---|---|---|---|---|
| 1 | **Five warranties first named in the particulars are barred for want of notice**: Notices 1 and 2 named seven warranties 'amongst others' and reserved a right to add more later (DOC-13 ¶4, ¶5). B1.4, B2.1.2, B2.1.3, B2.2.2 and B2.5.2 were first identified in the particulars (DOC-13 ¶16; F27). The judge held that complaints about accounts, filings and material adverse change were of a different nature from the funding over-claim notified, and nothing showed they could not have been identified in April or June 2022 (DOC-11 ¶11). The fresh-notice fallback failed because proceedings must follow a notice (DOC-14 ¶23). The estoppel based on the conditional 16 June 2022 letter also failed (DOC-13 ¶17; DOC-15 ¶17). I2 is the only ruling that went against HEG. It removed the accounts warranties as an absolute fallback if B5.2.2(a) had been read as knowledge-qualified. | I2 | 100% | 60% | High | At the time: serve a supplementary para 1.2 notice naming every warranty before the 18-month deadline (29 April 2023) and issue and serve proceedings on it within eight months (DOC-19 ¶5). For future work: notices should list every arguably engaged warranty by number, with a short explanation of why each was breached. An appeal is not realistic because the ruling rests on construction of the notices' content. |
| 2 | **Issue and service left to the final day, with no margin against the clause 13.3 and CPR 6.14 arguments**: The claim form was issued and left at the notice address at 14:57 on 14 February 2023, while the Defendants were away (DOC-12 ¶20-¶25). The Defendants argued that 'by' excluded the day, that 'unless proved otherwise' allowed them to rebut deemed delivery (DOC-11 ¶19), and that CPR 6.14 deemed service on 16 February (DOC-14 ¶13-¶14). HEG won I1, but it was the only point that could have defeated the whole claim and carried the counterclaim. Delivery to solicitors who were not authorised to accept service added nothing (DOC-14 ¶12). | I1 | 100% | 0% | High | Issue and serve well before the contractual deadline. Obtain written confirmation that the solicitors will accept service, or agree a further variation. Personally serve both Vendors. Keep evidence of delivery. |
| 3 | **Fallback that the claim form was a fresh notice was rejected as back to front**: HEG argued that the claim form, which identified all the warranties, was a fresh para 1.2 notice (DOC-14 ¶22; DOC-15 ¶14). The tribunal accepted that para 1.4 requires proceedings to follow a notice, and no further notice followed by proceedings was given in that order (DOC-14 ¶23; DOC-15 ¶16). | I2 | 50% | 100% | High | Serve a standalone notice naming all the warranties before the 18-month date, then commence or amend proceedings within eight months of it, so the sequence is notice first and proceedings second. |
| 4 | **Estoppel based on the 16 June 2022 letter failed because the letter was conditional**: HEG relied on the Vendors' solicitors' letter saying 'then the issue falls away' (DOC-13 ¶17). The tribunal held that the letter was conditional on pre-action protocol compliance and made no clear statement that the Vendors would not rely on para 1.2. The Defendants also invoked clause 11.4, which requires variation or waiver in writing (DOC-15 ¶17; DOC-11 ¶7). HEG treated an ambiguous letter as a reason not to serve a cheap curative notice. | I2 | 50% | 100% | High | When the other side raises any point on identifying warranties, cure it at once by serving a further notice instead of relying on estoppel. Alternatively, obtain a written waiver that complies with clause 11.4. |
| 5 | **The 3x multiple depends on Birchwood and Meadowbank, which HEG's own witnesses undermined**: Both experts agree there is no direct comparable, and that synergies might support more than 3-4x (DOC-38 ¶9-¶10). Mr Hartley accepted that Birchwood and Meadowbank reflected weak infrastructure and HEG's bargaining position (DOC-36 ¶20). Mrs Ferris accepted that the clean 2018 audit was not material to agreeing 5.5x (DOC-34 ¶6). HEG moved quickly from 5.0x to 5.5x (DOC-32 ¶3). The judge applied 5.0x, Mr Lowe's floor (DOC-37 ¶19). | I8 | 100% | 0% | Medium | Develop evidence of how the market prices risk on funding-dependent providers (broker or M&A evidence, discounts in transactions with audit findings). Present a multiplier case that does not double-count the MEBITDA adjustment. |
| 6 | **Pleaded quantum (permanent deduction of £1,247,680 at 3x) not supported by HEG's own expert and never amended**: Paragraphs 52(d)-(e) of the particulars deduct the whole Over-Claimed Sum from MEBITDA as if it recurred forever and apply a 3x multiple (DOC-30 ¶11-¶13; F63). Mr Hartley expressly did not support that deduction (DOC-36 ¶8) and used a different route instead: a Retention Factor, GCSE costs and a net-cash deduction. HEG did not amend, despite reserving the right to do so (DOC-30 ¶13). That exposed it to the pleading objection and the 'opened his mouth too wide' argument (DOC-31 ¶19, ¶21). The judge rejected the pleaded case and assessed within the pleaded total at his own figures. The gross award was £4,578,325 against £10,180,040 claimed. | I8 | 100% | 0% | Medium | Amend paragraph 52 promptly after expert reports are exchanged so the pleading follows the expert's methodology. Plead alternative MEBITDA routes (recurring retention and GCSE effects, plus a one-off net-cash adjustment) and a range of multiples. |
| 7 | **HEG's post-completion documents attribute the downturn to ERG and describe the business as sound**: The earn-out letter blames the ERG cessation and does not mention funding compliance (DOC-06 ¶3). The 'dead duck' email was sent before the audit findings (DOC-23 ¶3, ¶5). The Post Acquisition Review says the rationale 'remains intact' (DOC-06 ¶13). There was no goodwill impairment, and the claim was recorded as a contingent asset (DOC-37 ¶15-¶18). Mr Deane called it a 'good business' (DOC-34 ¶20). This supported Mr Lowe's 5.0x floor and no-heightened-risk view. | I8 | 100% | 0% | Medium | Explain each document in witness evidence, separating trading effects from compliance effects. Rely on the January 2023 budget's link between the reduced contract value and the Clawback (DOC-06 ¶8). |
| 8 | **Mr Ashby withdrew his 'mini-audit' evidence, damaging the key due-diligence witness**: His witness statement described sampling files. Orally he said he did none (DOC-26 ¶3; F45). He accepted that the PDSAT showed nesting and that H31 raised a question (DOC-26 ¶6, ¶9). Mr Deane expected him to audit English funding (DOC-26 ¶29). HEG was protected by the 'and' construction and the exclusion of constructive knowledge. | I7 | 90% | 0% | Medium | Review witness statements rigorously against documents and recollection before service, in line with PD 57AC, so there are no concessions in cross-examination. |
| 9 | **Hartley's MEBITDA rests on post-SPA proxies (AY21/22 Retention Factor, 2024 GCSE costs)**: The 0.81451 Retention Factor comes from AY21/22 and was not known until March 2022. The GCSE costs are annualised 2024 figures (DOC-36 ¶6-¶7, ¶11). Mr Hartley accepted that his figures would move if early leaving drove the fall in retention (DOC-36 ¶15-¶16). HEG's own witness Mr Kerr accepted that the 2022 redundancies could have been a factor in students leaving (DOC-29 ¶21). Mr Lowe added an inflation point of about 15% (DOC-37 ¶11). The judge cut the recurring MEBITDA reduction to £500,000 for these reasons. | I8 | 90% | 0% | Medium | Obtain contemporaneous evidence of retention and GCSE costs that a buyer could have estimated in October 2021, ideally from an independent funding-rules expert (the gap identified at DOC-31 ¶13). Prepare Mr Kerr so he can separate the effect of the redundancies from the effect of the compliance changes. |
| 10 | **Notice 2 and the claim form said the claim 'will be' £6,862,240 at 5.5x**: Notice 2 stated an unhedged figure using the 5.5 multiplier (DOC-13 ¶13), and the claim form repeated it (DOC-12 ¶20). This invited the argument for a cap (DOC-15 ¶20, ¶23). It also undercut HEG's later argument for a lower multiplier, because HEG had applied 5.5x after the audit findings. | I10 | 90% | 0% | Medium | Frame notified estimates as provisional minimums with an express reservation on the multiplier, and serve an updated estimate once valuation advice is available. |
| 11 | **HEG's solicitors described the indemnity as cover for 'known risks'**: The 12 October 2021 email (DOC-18 ¶1), the decision not to audit English funding in reliance on SPA protection (DOC-21 ¶2, ¶5), and Mrs Ferris's '£30 million risk' (DOC-18 ¶10) supported the Defendants' exclusivity argument and their argument that a wider indemnity would leave price unaffected (DOC-37 ¶14). HEG won I3 on summary judgment, but the material still weighed on quantum. | I3 | 80% | 0% | Medium | Draft so that negotiation correspondence describes indemnities as additional to warranty protection. At trial, put forward consistent evidence on 'generic risk' from the lawyers involved rather than from Mr Deane, who had no recollection (DOC-18 ¶5). |
| 12 | **HEG agreed a List of Issues that treats B5.2.2 as knowledge-based**: The Agreed List grouped B5.2.2 as a whole with the knowledge-based warranties (DOC-24 ¶19). The Defendants also attacked HEG's inconsistency over 'and' (DOC-24 ¶20-¶21). HEG had to argue that the List was there only for convenience (DOC-25 ¶26). The judge read limb (a) as absolute (DOC-10 ¶14), but every route to recovery depended on that point. | I6 | 70% | 0% | Medium | Do not agree case-management documents that mischaracterise the Key Warranty. Record expressly that B5.2.2(a) is absolute and B5.2.2(b) is knowledge-based. |

## The other side's playbook
Arguments by Owen Pritchard and Carys Doran (the Vendors) that the analyst or the tribunal rated strongest, by issue.

**I1 Time bar: are the claims deemed withdrawn because proceedings were not served by 14 February 2023?** (in 10 of 10 runs)
- Primary and dispositive defence: the warranty and indemnity claims are deemed withdrawn. Notices 1 and 2 preceded 1 December 2022, so proceedings had to be 'both issued and served' by 14 February 2023. HEG left every…
- HEG's answers do not close the gap. (1) 'By'. The general rule that an act may be done up to the end of the last day yields to the parties' own approach to computing time. (2) The 2019 appellate decision. As relied on…
- HEG's answers do not save the claim. (a) The propositions about ignoring fractions of a day and acting up to the last moment of a period beg the question whether 14 February is inside the limit. (b) The April 2019…

**I8 Loss and quantum: the diminution in the value of the shares (including whether the warranty claim is worth more than the indemnity claim)** (in 10 of 10 runs)
- Pleading and method. HEG pleaded one case: take the whole £1,247,680 out of maintainable earnings for ever and cut the multiple to 3. Its own expert does not support that earnings deduction (nor our Clawback fallback…
- Figures. (1) No loss. Mr Lowe puts warranty-false earnings at £2,664,608, above the £2,571,000 priced: proper nesting and GCSE provision offered additional funding. (2) The multiple should not move. Cutting both…
- HEG must prove loss. The primary answer is none beyond the Clawback already paid. (a) The pleaded case deducts the whole £1,247,680 from maintainable earnings and cuts the multiplier to 3. HEG's own expert does not…

**I10 Is the claim capped at the £6,862,240 estimate given in the notification?** (in 9 of 10 runs)
- Any warranty recovery is limited to £6,862,240. Para 1.2 makes a bona fide estimate part of the notice, so that the Vendors know the size of what they face. Notice 1 said a precise figure would follow. Notice 2 then…
- Any warranty recovery is capped at £6,862,240. Paragraph 1.2 makes the estimate part of the condition of liability. Notice 2 did not offer a tentative range: it said the warranty quantum 'will therefore be' that sum, on…
- Any warranty recovery is limited to £6,862,240. Paragraph 1.2 required HEG's estimate of loss in the detail reasonably available. Notice 2 said the quantum of the warranty claim 'will therefore be' £1,247,680 x 5.5, and…

**I2 Notification: were the warranty claims notified with sufficient particularity?** (in 7 of 10 runs)
- Claims under B1.4, B2.1.2, B2.1.3, B2.2.2 and B2.5.2 are barred. Neither notice named them; they first appeared in the particulars. Paragraph 1.2 requires details of the nature of the claim and the facts giving rise to…
- We do not dispute that B5.2.2, B5.2.1 and B7.2.7 appear by number in Notice 1. That does nothing for the five that do not, and is without prejudice to Issue 1. Shared background facts are not notice of a different…
- We accept that Notices 1 and 2 named B3.6, B5.2.1, B5.2.2, B7.2.7, B7.4.3 and B8.2. Our complaint that a warranty was not identified is confined to the five unnamed warranties. It does not by itself dispose of the claim…

**I6 Breach: were the warranties relied on untrue at the SPA date?** (in 4 of 10 runs)
- 1) The Company's misinterpretation and misapplication of the Funding Rules is admitted. Breach of warranty is not. (2) B5.2.2 is one warranty. Its limbs are joined by 'and', and 'so far as the Vendors are aware' governs…
- The admission does not carry HEG to breach of the warranties pleaded. (1) B5.2.2 is one warranty with two limbs joined by 'and', qualified as a whole by the Vendors' awareness. The Agreed List treats it as…
- Breach is not made out merely by the admission. B5.2.2 is one warranty with two limbs joined by 'and', and is to be read as knowledge-qualified as a whole, as the Agreed List of Common Ground and Issues treats it…

**I3 Does the Funding Indemnity preclude a warranty claim for the Clawback?** (in 2 of 10 runs)
- Even if the court sees force in HEG's reading, this issue should not be taken summarily, and there is compelling reason to decide it with the rest of the case. (1) It is not just three extracts. We rely on clauses 7.7…
- The application should be dismissed. The preclusion defence has a real prospect of success. HEG must show it is fanciful, not merely that HEG has the better of the argument. (1) The cap. The parties made a specific…
- The defence has a real, not fanciful, prospect. (1) The parties did more than give an indemnity. They gave a specific one for clawback, reaching back to 1 March 2018, and capped each Vendor's liability under it at 50…

**I7 Purchaser's knowledge: did the Claimant have actual knowledge of the matters giving rise to the claims?** (in 2 of 10 runs)
- 1) Construction. 'And' in paragraph 12.1 must be read as 'or'. Clause 6.3 already makes disclosure a defence. If paragraph 12 requires disclosure plus actual knowledge, it can never protect the Vendors beyond what…
- a) 'And' should be read as 'or' by interpretation; rectification is not pressed. Clause 6.3 already protects the Vendors for matters Disclosed, so a defence under para 12 that also requires disclosure adds nothing. The…

**I4 Vendors' knowledge: were the Vendors aware of the matters making the knowledge-qualified warranties untrue?** (in 1 of 10 runs)
- Mr Pritchard, whose knowledge is the agreed focus, did not know at Completion of matters that made the knowledge-qualified warranties untrue. (1) What he knew. Some learners were moved to part-time funding, and a…

**I13 Counterclaim: are the Defendants entitled to repayment of the £783,325 paid under the Funding Indemnity?** (in 1 of 10 runs)
- If I1 succeeds, the £783,325 is repayable with interest. It was paid to discharge an Indemnity Claim which paragraph 1.4.1, later agreed, deems withdrawn unless previously satisfied, settled or withdrawn. HEG would not…

## What moves the result
Average result for Harbourside Education Group Ltd when each issue is won versus lost.
| Issue | If won | If lost | Swing | Runs (won/lost) |
|---|---|---|---|---|
| I2 Notification: were the warranty claims notified with sufficient particularity? | GBP 4.88M | GBP 0 | GBP 4.88M | 4/6 |

## Reliability checks
- **Referee:** 0 of 485 moves (0%) were struck before any decision-maker saw them.
- **Principles argued without a supplied authority:** 449. Add authorities to the matter folder to test them properly.
- **Party-swap check:** 10 runs checked. Swapping the labels changed 2 of 104 issue rulings (2%), spread over 1 issue(s), at most 2 time(s) on any one issue. An issue that flips is close on the record: read its share as soft.
- Agreement across runs is not confidence. Every run uses the same record, the same case theory and similar models, so runs can agree because they share the same blind spot. A unanimous result tells you the simulation is stable under the variations it drew, not that a real tribunal will decide that way.

## Method
Each run is an independent simulated proceeding under Commercial Court of England and Wales with its own draw of tribunal personas, document admissibility, witness performance and opposing-counsel style. Decision-makers see the parties only as "Party A" and "Party B", vote independently and never learn which party commissioned the analysis; their votes are combined in code under the forum's decision rule. Costs are allocated in code (loser pays) assuming 65% recovery of the winner's costs, a planning assumption rather than a sourced rate. Settlement figures come from the decision analysis, not from agents negotiating.

Decision-maker models: opus, sonnet. Model calls: 136. Model cost: $54.97. Every call is listed in ai_use_log.jsonl.
