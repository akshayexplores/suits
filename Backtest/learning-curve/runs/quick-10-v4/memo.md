# Harbourside Education Group Ltd v Pritchard and Doran (back-test)

**Simulation output, not a prediction.** Stress test for Harbourside Education Group Ltd (claimant) · Commercial Court of England and Wales, CPR with PD 57AD and PD 57AC; Commercial Court Guide · 10 analysed runs (quick mode)

> Built from a published judgment for back-testing. No client data.

**Question:** How is the court likely to decide each of the agreed issues, and what damages is the Claimant likely to recover?
**Success means:** A probability for each agreed issue and a distribution of the damages award and net recovery, with the main vulnerabilities on each side.

## Bottom line
- Value of continuing to the end for Harbourside Education Group Ltd, after remaining costs: **GBP 5.62M** (risk-neutral average across runs).
- Walk-away point for Harbourside Education Group Ltd: **GBP 5.62M**. The least Harbourside Education Group Ltd should accept to settle now.
- A settlement range exists between **GBP 5.62M** and **GBP 8.13M** (net payment to the claimant).
- Net merits result for Harbourside Education Group Ltd: worst case GBP 3.00M, likely GBP 5.40M, best case GBP 6.04M (10th, 50th and 90th percentiles of runs).
- Weakest issues: **I2 Notification: were the warranty claims notified with sufficient particularity?** (won in 90% (65%–98%) of runs); **I4 Vendors' knowledge: were the Vendors aware of the matters making the knowledge-qualified warranties untrue?** (won in 90% (65%–98%) of runs).
- Most frequent vulnerability: **Serving on the last day leaves the meaning of 'served' and the CPR 6.14 point exposed** (in 100% of runs; fixable).

## Reading of the results
*Written by the model from the figures in this memo. Check it against the tables below.*

Across 10 simulated runs, Harbourside won every agreed issue it needed to. Those results are a guide to weigh with judgment, not probabilities of winning. Harbourside won time bar (I1), the Funding Indemnity point (I3), disclosure (I5), breach (I6), purchaser's knowledge (I7), loss (I8), the notification cap (I10), the limitation cap (I11) and mitigation (I12) in all 10 runs. It won notification (I2) and Vendors' knowledge (I4) in 9 of 10. The counterclaim (I13) did not arise in any run. Two cautions apply. First, all runs use the same record and similar models, so agreement between them shows the simulation is stable, not that a court will agree. Second, I2 changed result once when the party labels were swapped, so treat it as close.

The money tells a different story from the issue results. The pleaded claim was £10,180,040. The net award had a median of £5,397,680, ranged from £3,000,000 to £6,763,364, and averaged £5,155,735.7. After costs, the median was £4,660,930, the 10th percentile £2,263,250 and the 90th percentile £5,298,464. Most of the shortfall comes from quantum, not liability:

- **Pleaded loss method:** Mr Hartley does not support deducting the full over-claimed sum from maintainable earnings every year.
- **Hindsight:** his recurring figures rely on information from after the SPA.
- **Multiplier:** the case for cutting it to 3x is weak and open to a double-counting attack.
- **Causation:** HEG's own documents blame the post-SPA decline on lost referrals.

The issue that moves the outcome most is I4 (Vendors' knowledge). In the one run Harbourside lost it, the award fell to £3,000,000, a swing of about £2.4m. That rests on a single run, so it is thin evidence. The other weak point raised in every run was service on 14 February 2023, the last permitted day. The judge decided only the "by" point and left the meaning of "served" and the CPR 6.14 deemed-date argument open. That leaves I1, and with it the counterclaim, exposed on appeal. HEG's letter accepting the £783,325 only "on account" makes the counterclaim harder to answer (raised in 6 of 10 runs). Recovery also depends heavily on Mr Pritchard, because Ms Doran's liability is capped at £840,650.40.

On a risk-neutral basis, the settlement analysis puts Harbourside's minimum acceptable figure at £5,618,985.7. That is the expected net award plus expected costs recovered, less our remaining costs of £905,000. The Vendors' maximum is £8,128,985.7, which reflects their higher remaining costs of £1,605,000. The gap between the two suggests room to settle above our floor. These values ignore enforcement risk, delay and interest, and given Ms Doran's cap, enforcement risk matters here.

Three actions would most improve the position:

1. **Amend the Particulars to follow the expert's recurring-impact method.** Plead a range, treat the AY20/21 over-claim as a one-off net cash item, and call independent funding evidence limited to what was known in October 2021.
2. **Shore up I4.** Seek specific disclosure of the SLT minutes and funding papers. Argue that "aware" means awareness of the facts that made the warranties untrue, not awareness that the Funding Rules were breached.
3. **Close the procedural gaps.** Ask the court for express findings that service was complete and properly given under clause 13.3. Stop describing the £783,325 as returnable, and treat it as received under clause 7.1.2 in partial satisfaction of the claim.


## Issue by issue
Share of runs in which Harbourside Education Group Ltd won each issue, with a 90% interval. Low interval width needs more runs, not more confidence.

| Issue | Kind | Won by us | Runs | Unanimous | Swap flips |
|---|---|---|---|---|---|
| I1 Time bar: are the claims deemed withdrawn because proceedings were not served by 14 February 2023? | procedural | 100% (79%–100%) | 10 | 100% | 0 |
| I2 Notification: were the warranty claims notified with sufficient particularity? | defence | 90% (65%–98%) | 10 | 100% | 1 |
| I3 Does the Funding Indemnity preclude a warranty claim for the Clawback? | defence | 100% (79%–100%) | 10 | 100% | 0 |
| I4 Vendors' knowledge: were the Vendors aware of the matters making the knowledge-qualified warranties untrue? | claim | 90% (65%–98%) | 10 | 100% | 0 |
| I5 Disclosure: were the matters giving rise to the claims Disclosed? | defence | 100% (79%–100%) | 10 | 100% | 0 |
| I6 Breach: were the warranties relied on untrue at the SPA date? | claim | 100% (79%–100%) | 10 | 100% | 0 |
| I7 Purchaser's knowledge: did the Claimant have actual knowledge of the matters giving rise to the claims? | defence | 100% (79%–100%) | 10 | 100% | 0 |
| I8 Loss and quantum: the diminution in the value of the shares (including whether the warranty claim is worth more than the indemnity claim) | quantum | 100% (79%–100%) | 10 | 100% | 0 |
| I10 Is the claim capped at the £6,862,240 estimate given in the notification? | defence | 100% (79%–100%) | 10 | 100% | 0 |
| I11 Limitation cap: which Schedule 5 cap applies, and what is each Vendor's maximum liability? | defence | 100% (79%–100%) | 10 | 100% | 0 |
| I12 Mitigation: did the Claimant fail to mitigate its loss? | defence | 100% (79%–100%) | 10 | 100% | 0 |
| I13 Counterclaim: are the Defendants entitled to repayment of the £783,325 paid under the Funding Indemnity? | counterclaim | did not arise | 0 | 0% | 0 |

- I1: Consistent across runs under the variations drawn; agreement across runs is not confidence.
- I2: The party-swap check changed the winner in 1 run(s): treat this as model sensitivity, not signal.
- I3: Consistent across runs under the variations drawn; agreement across runs is not confidence.
- I4: Consistent across runs under the variations drawn; agreement across runs is not confidence.
- I5: Consistent across runs under the variations drawn; agreement across runs is not confidence.
- I6: Consistent across runs under the variations drawn; agreement across runs is not confidence.
- I7: Consistent across runs under the variations drawn; agreement across runs is not confidence.
- I8: Consistent across runs under the variations drawn; agreement across runs is not confidence.
- I10: Consistent across runs under the variations drawn; agreement across runs is not confidence.
- I11: Consistent across runs under the variations drawn; agreement across runs is not confidence.
- I12: Consistent across runs under the variations drawn; agreement across runs is not confidence.
- I13: Did not arise in 10 run(s), which are left out of the win rate. Not decided in any run.

## Stage by stage
| Stage | Reached | Survived | Share | Cumulative | Related real-world rate |
|---|---|---|---|---|---|
| Matter set-up, case theory and pre-action letters | 10 | 10 | 100% (79%–100%) | 100% |  |
| Claim form, particulars of claim, defence and reply | 10 | 10 | 100% (79%–100%) | 100% |  |
| Strike-out, summary judgment and jurisdiction | 10 | 10 | 100% (79%–100%) | 100% |  |
| Judgment | 10 | 10 | 100% (79%–100%) | 100% |  |

- Our case did not end adversely in this phase.
- Our case was not ended by an application the other side moved.
- We prevailed on the merits: a net award in our favour.

## Money
Net result for Harbourside Education Group Ltd across runs (positive = paid to Harbourside Education Group Ltd).

| | Worst (P10) | Likely (P50) | Best (P90) | Mean | Positive in |
|---|---|---|---|---|---|
| Merits only | GBP 3.00M | GBP 5.40M | GBP 6.04M | GBP 5.16M | 100% |
| Including costs | GBP 2.26M | GBP 4.66M | GBP 5.30M | GBP 4.42M | 100% |

Net monetary result for Harbourside Education Group Ltd across runs (positive = paid to us). Percentiles are nearest-rank: best = 90th, likely = median, worst = 10th. Runs that ended early count with their actual result. "Including costs" adds costs shifted to us and subtracts our own costs in the run.

## Decision tree
Branch shares are frequencies across runs (90% interval); values are average merits results for Harbourside Education Group Ltd on that path.
```
Early disposal and interim relief: application on I1 Time bar: are the claims deemed withdrawn because proceedings were not served by 14 February 2023? moved by Harbourside Education Group Ltd (EV GBP 5.16M) · 10 runs
  20% [7%–46%] Early disposal and interim relief: application on I3 Does the Funding Indemnity preclude a warranty claim for the Clawback? moved by Harbourside Education Group Ltd (EV GBP 4.90M) · 2 runs
    50% [12%–88%] Granted in part; case continues → GBP 5.98M · 1 runs
    50% [12%–88%] Refused or not raised; case continues → GBP 3.83M · 1 runs
  80% [54%–93%] Early disposal and interim relief: application on I3 Does the Funding Indemnity preclude a warranty claim for the Clawback? moved by Harbourside Education Group Ltd (EV GBP 5.22M) · 8 runs
    88% [59%–97%] Early disposal and interim relief: application on I6 Breach: were the warranties relied on untrue at the SPA date? moved by Harbourside Education Group Ltd (EV GBP 5.35M) · 7 runs
      14% [3%–45%] Granted in part; case continues → GBP 5.21M · 1 runs
      86% [55%–97%] Refused or not raised; case continues → GBP 5.37M · 6 runs
    13% [3%–41%] Refused or not raised; case continues → GBP 4.33M · 1 runs
```
Hurdle tree built from the runs: branch probabilities are observed frequencies on each path (90% Wilson ranges), leaf payoffs are the mean merits result of the runs on that path, from Harbourside Education Group Ltd's side. Costs are excluded. A variable with only one observed outcome on a path is collapsed.

## Settlement
| Party | Expected merits result | Costs shifted | Remaining own costs | Value of continuing | Walk-away point |
|---|---|---|---|---|---|
| Harbourside Education Group Ltd (us) | GBP 5.16M | GBP 1.37M | GBP 905k | GBP 5.62M | GBP 5.62M |
| Owen Pritchard and Carys Doran (the Vendors) | −GBP 5.16M | −GBP 1.37M | GBP 1.60M | −GBP 8.13M | GBP 8.13M |

**How the value moves after each application** (claimant's value / respondent's value, change from now):
- Application on I1 Time bar: are the claims deemed withdrawn because proceedings were not served by 14 February 2023? by Harbourside Education Group Ltd, granted in 2 of 10 runs: GBP 5.37M (−GBP 252k) / −GBP 7.88M (GBP 252k); only 2 runs, so treat as anecdotal
- Application on I1 Time bar: are the claims deemed withdrawn because proceedings were not served by 14 February 2023? by Harbourside Education Group Ltd, dismissed in 3 of 10 runs: GBP 5.96M (GBP 343k) / −GBP 8.47M (−GBP 343k)
- Application on I3 Does the Funding Indemnity preclude a warranty claim for the Clawback? by Harbourside Education Group Ltd, granted in 8 of 10 runs: GBP 5.89M (GBP 269k) / −GBP 8.40M (−GBP 269k)
- Application on I3 Does the Funding Indemnity preclude a warranty claim for the Clawback? by Harbourside Education Group Ltd, dismissed in 1 of 10 runs: GBP 4.29M (−GBP 1.33M) / −GBP 6.80M (GBP 1.33M); only 1 run, so treat as anecdotal
- Application on I6 Breach: were the warranties relied on untrue at the SPA date? by Harbourside Education Group Ltd, granted in 1 of 10 runs: GBP 5.67M (GBP 56k) / −GBP 8.18M (−GBP 56k); only 1 run, so treat as anecdotal

Risk-neutral values. EV of continuing = expected net award + expected costs shifted − own cost to completion (budget, plus half the tribunal and institution fees). Sunk costs are ignored. Remaining cost is charged in full even for runs that end early, so values are conservative. No allowance for risk appetite, interest, delay or enforcement risk. After-gate values condition on the runs with that gate result.

## Vulnerabilities
| # | Weakness | Issue | In runs | Changed the ruling | Severity | Fix |
|---|---|---|---|---|---|---|
| 1 | **Serving on the last day leaves the meaning of 'served' and the CPR 6.14 point exposed**: Every delivery was made on 14 February 2023, the last permitted day (DOC-12 ¶20-¶24). The Vendors say they were away until 15 February and rely on the words 'unless proved otherwise' in clause 13.3 (DOC-12 ¶25; DOC-11 ¶19). They also say the CPR 6.14 deemed date of 16 February governs (DOC-14 ¶13-¶16). The ruling on I1 decided only the 'by' point (E1) and expressly left E2 and E3 open. Even so, the I13 ruling treats I1 as resolved in HEG's favour. That exposes the outcome on I1 and on the counterclaim to appeal or further argument. | I1 | 100% | 0% | High | Ask for express findings on E2 and E3: that service was complete when the CPR 7.5 step was taken, and that hand delivery was 'given' under clause 13.3.1. In future, serve well before a contractual long-stop date, or agree an extension or acceptance of service with the other side's solicitors. |
| 2 | **HEG's letter offering to return the £783,325 weakens its contractual answer to the counterclaim**: HEG accepted the indemnity payment only 'on account' and said it would otherwise return it (DOC-17 ¶5, ¶7). The Vendors used this to argue there was no settlement or satisfaction under para 1.4.1 and that HEG itself recognised the sum could be returned (A17, A18). That sits uneasily with HEG's argument that the SPA itself justifies keeping the money (DOC-16 ¶26). | I13 | 60% | 0% | High | In future correspondence, accept indemnity payments as made under clause 7.1.2 in partial satisfaction of HEG's contractual entitlement, while reserving the warranty claim. Do not offer to return them. |
| 3 | **Fallback that the claim form was itself a fresh notice is circular**: HEG argued that the claim form also served as a fresh para 1.2 notice (DOC-14 ¶22, DOC-15 ¶14). The Defendants answered that proceedings must follow a notice, not come before it, and that no proceedings were brought within eight months of this supposed 'notice' (DOC-14 ¶23, DOC-19 ¶5; A14). The judge did not need the fallback, so it provided no real protection if the primary service argument failed. | I1 | 20% | 50% | High | Serve a separate supplemental written notice under para 1.2 naming every warranty well within the 18-month window in para 1.1.3. That would give a timely notice that does not depend on the claim form. |
| 4 | **Estoppel fallback rests on an expressly conditional letter and is met by clause 11.4**: The 16 June 2022 letter said the Vendors were 'entitled to understand the specific warranties' if the notices were meant to comply with the pre-action protocol. Otherwise 'the issue falls away' (DOC-13 ¶17; F28). The tribunal found no clear representation that the Vendors would not rely on para 1.2. The record says the Claimant accepted the point was weak. Clause 11.4 requires any waiver to be in writing (DOC-11 ¶7; DOC-15 ¶17). | I2 | 10% | 100% | High | Do not rely on ambiguous letters from the other side. On receiving the 16 June 2022 letter, write back at once naming the further warranties and asking the Vendors to confirm in writing that no para 1.2 point would be taken. A clear written waiver would satisfy clause 11.4. |
| 5 | **Calling Mr Kerr 'completely misguided' undermined the clause 6.8 deemed-enquiry argument**: HEG presented Mr Kerr as an honest witness who was 'completely misguided' about compliance (DOC-25 ¶40). The judge used that characterisation to hold that the enquiry of the SLT deemed by clause 6.8 would have revealed no awareness of any breach. HEG's own witness choice therefore gave the Vendors their answer on the deemed-enquiry argument. It also supported Mr Pritchard's account that he asked Mr Kerr before signing and was reassured (DOC-27 ¶5). | I4 | 10% | 100% | High | Make the clause 6.8 argument depend on what a careful enquiry would have uncovered as a matter of fact: hours cut to 538 while full-time delivery continued, and no GCSEs offered. Do not make it depend on Mr Kerr's view of whether that was compliant. Do not call Mr Kerr's understanding 'completely misguided' in a way that makes his honest belief the end point of the enquiry. |
| 6 | **Vendors' knowledge: knowing about the practice was treated as different from knowing it was a breach**: This is the only issue HEG lost outright. Mr Pritchard admitted he knew full-time grade 3 learners were put on the part-time band, saying 'that is why we treated them as part-time students' (DOC-27 ¶20, DOC-27 ¶14). The judge still held that knowing about a practice is not knowing that it breached the Funding Rules. The judge relied on four things: Mr Pritchard did not know of paragraph 119, did not know of the 50% penalty, believed the Company was underfunding itself, and the Company over-delivered in AY20/21 (DOC-27 ¶7, DOC-27 ¶22, DOC-27 ¶17, F50). As a result the knowledge-qualified warranties fell away: B1.4, B2.5.2, B3.6, B5.2.2(b), B7.4.3 and B8.2. HEG framed knowledge as knowing that the rules were being broken. It did not frame it as knowing the facts that made the warranty untrue. It also had no documents from the SLT meetings to back Mr Kerr's evidence that decisions were 'made together' with Mr Pritchard having the final say (DOC-28 ¶3, DOC-28 ¶13). | I4 | 10% | 100% | High | Argue that 'so far as the Vendors are aware' is about the facts and circumstances that make the warranty untrue, not about a legal conclusion that the Funding Rules were breached. Present that as an unverified principle and test it on the clause 6.8 wording. Seek specific disclosure of SLT minutes and funding papers. HEG's own due diligence summary already flagged a need for 'unredacted minutes' (DOC-21 ¶5). Use those papers to show Mr Pritchard was told that the hours were being cut while full-time delivery continued. Cross-examine on the contradiction between that and his claimed belief that the Company was underfunding itself. |
| 7 | **Five warranties were first identified in the particulars of claim**: B1.4, B2.1.2, B2.1.3, B2.2.2 and B2.5.2 were not named in either notice (DOC-13 ¶16; DOC-15 ¶4). The Vendors argued that the accounts and provisioning warranties differ in kind from the compliance warranties named (A19). The judge rejected this on a 'same facts' basis. The fallbacks of fresh notice and estoppel were weak: the 16 June letter was conditional, clause 11.4 cuts against estoppel, and the fresh-notice argument faces the 'back to front' objection (DOC-13 ¶17; DOC-15 ¶16-¶17). | I2 | 100% | 10% | Medium | Name every warranty relied on, by number, in a supplementary notice served within the para 1.1.3 period, particularly after the 16 June 2022 request. |
| 8 | **The recurring MEBITDA figures rest on post-SPA proxies**: Mr Hartley uses the AY21/22 Retention Factor of 0.81451, which was not known until March 2022, and applies the difference to the whole £5,124,268 contract (DOC-36 ¶6, ¶10). He also uses annualised 2024 GCSE costs of £409,816 (DOC-36 ¶11). That sits badly with his own stance against hindsight (DOC-36 ¶5). Mr Lowe says the 2024 costs carry about 15% inflation and points to FY18 costs of £629 per learner (DOC-37 ¶11). The judge rejected the recurring figures as hindsight and found that the agreed £297,608 of extra funding reduced any recurring effect (DOC-38 ¶5). | I8 | 100% | 0% | Medium | Call evidence from an independent expert on Funding Agency funding (DOC-31 ¶13) on what an informed buyer in October 2021 would have forecast for retention and GCSE reinstatement cost, using only information available then. |
| 9 | **Notice 2 and the claim form committed to £6,862,240 on a 5.5x basis**: Notice 2 said the claim 'will therefore be' £1,247,680 x 5.5 (DOC-13 ¶13), and the claim form claimed the same figure (DOC-12 ¶20). Neither notice suggested any change to the multiplier (DOC-31 ¶16). The Vendors relied on authority that a pleaded claim far larger than the notified sum breaches the notice clause (DOC-15 ¶23). HEG won only because the sum awarded was below the notified figure, so the point was never fully tested. | I10 | 100% | 0% | Medium | Word notice estimates as expressly provisional, with a stated method and range, and reserve the right to revise the multiplier. Serve an updated notice within the 18-month window if the loss theory changes. |
| 10 | **The case for cutting the multiplier to 3x is weak and open to a double-counting attack**: HEG first offered 5.0x (DOC-32 ¶1). Mrs Ferris accepted the clean 2018 audit was not material to the 5.5x (DOC-34 ¶6). Mr Hartley accepted that Birchwood and Meadowbank were priced low because they lacked infrastructure and had few possible buyers (DOC-36 ¶20). The experts agree there is no direct comparable, and that synergies could support more than 3-4x (DOC-38 ¶9, ¶10). The Vendors argue that cutting both MEBITDA and the multiplier double-counts (DOC-31 ¶16-¶17; DOC-37 ¶5-¶6). The judge settled on 4.5x, not 3x. | I8 | 90% | 0% | Medium | Ground any multiplier reduction in risks separate from earnings: further audit years, the risk of termination, and the quality of the business. Support it with market or M&A evidence, not HEG's own small acquisitions, and expressly explain why it does not double-count the earnings adjustment. |
| 11 | **Vendor knowledge was not proved for planned hours and nesting**: Mr Pritchard did not know of paragraph 119 and did not look at the ILRs (DOC-27 ¶7). Mr Kerr, whom HEG calls an honest witness, believed the practices were compliant (DOC-28 ¶8; DOC-25 ¶40). The clean 2018 audit supported a shared mistaken belief (DOC-22 ¶12-¶16). HEG's allegation that Mr Pritchard's evidence was 'deliberately false', while it disclaimed fraud, was awkward (DOC-25 ¶39, ¶41). HEG succeeded only in part on I4, on the Condition of Funding practice. | I4 | 90% | 0% | Medium | Rely mainly on the absolute B5.2.2(a), and drop the credibility attack that sits uneasily with the disclaimer of fraud. Concentrate the knowledge case on Condition of Funding, using SLT minutes. |
| 12 | **HEG's own documents blame the post-SPA decline on lost referrals, not the breaches**: The Earn-Out letter put the FY22 EBITDA of £1,238,373 down to learner volumes, partly because the ERG arrangement ended, and to fixed costs. It does not mention the funding breaches (DOC-06 ¶3). The 'dead duck' email predates the audit feedback (DOC-23 ¶2-¶5). The Post Acquisition Review says the acquisition rationale 'remains intact' (DOC-06 ¶13). Mr Kerr accepted that redundancies could have caused learners to leave, which taints the retention proxy (DOC-29 ¶21). The judge found the fall in starts was substantially due to the ERG issue (F14). | I8 | 90% | 0% | Medium | Separate the ERG and redundancy effects from the funding effects in evidence, so that any recurring loss claimed is limited to what is causally tied to compliance. |

## The other side's playbook
Arguments by Owen Pritchard and Carys Doran (the Vendors) that the analyst or the tribunal rated strongest, by issue.

**I1 Time bar: are the claims deemed withdrawn because proceedings were not served by 14 February 2023?** (in 10 of 10 runs)
- A2 does not rescue HEG. (1) 'Served' in paragraph 1.4.1 is a contractual term and takes its meaning from the SPA. The SPA has its own regime for communications, and that regime is in clause 13. Hand delivery is deemed…
- Time bar is the threshold point and the burden is ours. Paragraph 1.4.1 deems the claims withdrawn unless proceedings were commenced by 14 February 2023 and 'both issued and served'. We accept that 'by' on its face can…
- If 'served' follows the clause 13 notice regime, the hand delivery at 14:57 is only a deemed delivery under clause 13.3, which operates 'unless proved otherwise'. The Vendors prove otherwise. They were away on holiday…

**I8 Loss and quantum: the diminution in the value of the shares (including whether the warranty claim is worth more than the indemnity claim)** (in 10 of 10 runs)
- HEG has not proved loss. (1) The true value is agreed at £16,813,008. The false value is what hypothetical informed parties would have agreed at 29 October 2021, without hindsight. Mr Lowe puts the false value MEBITDA…
- The burden of proving loss is the Claimant's. Mr Lowe's Warranty False Value MEBITDA of £2,664,608 is higher than the £2,571,000 used in the price, so on his primary view there is no loss (F66). The Over-Claimed Sum…
- The Claimant accepts the pleaded £10,180,040 is its ceiling, and it was not amended (F63). Pleaded MEBITDA of £1,323,320 assumes the Over-Claimed Sum recurs forever, yet it was a one-off, reduced to £783,325, in AY20/21…

**I10 Is the claim capped at the £6,862,240 estimate given in the notification?** (in 9 of 10 runs)
- A7 does not answer the point that HEG notified a loss of £6,862,240 and now claims £10,180,040. Notice 2 stated that the claim 'will therefore be' £1,247,680 x 5.5. The claim form also claimed £6,862,240. A multiplier…
- The Defendants do not say the £6,862,240 estimate was not bona fide (F29). Their point is that a notified quantum is meaningless if the claimant can later multiply it by half again. The claim form itself used £6,862,240…
- We do not challenge the bona fides of the £6,862,240 estimate (F29); our point goes to the function of the notice. Loss was assessed at Completion, and HEG, a sophisticated purchaser with accountants, could have…

**I4 Vendors' knowledge: were the Vendors aware of the matters making the knowledge-qualified warranties untrue?** (in 7 of 10 runs)
- HEG bears the burden on I4 and has not proved that Mr Pritchard knew of the matters that made the knowledge-qualified warranties untrue. HEG alleges no dishonesty. He knew some learners had been put on part-time funding…
- The burden on knowledge is the Claimant's. Mr Pritchard did know that some learners had been put on the part-time band, and he said so (DOC-27 ¶14, ¶20). We do not hide those answers. They show that he knew of the…
- Mr Pritchard knew some learners were put on a part-time band, but his evidence was that he believed it complied with the Condition of Funding rules, that he did not know the 538 figure, paragraph 119 or the 50% penalty…

**I3 Does the Funding Indemnity preclude a warranty claim for the Clawback?** (in 6 of 10 runs)
- A30 asks the court to hold that the Vendors have no real prospect on I3. They do have one. (1) Clause 7.1 'without prejudice' preserves rights HEG would otherwise have. It does not say a warranty claim lies for the same…
- Para 4 of Schedule 5 and clause 7.1 are reconcilable with the Vendors' case. Para 4 bars double recovery for the same matter, and a Clawback warranty claim is by definition the same matter as the indemnity claim. The…
- The application should be refused as to the construction defence. (1) The Vendors do not say clause 7.1 is irrelevant. We accept the words 'Without prejudice to any other rights or remedies' and clause 6.7.2. But those…

**I6 Breach: were the warranties relied on untrue at the SPA date?** (in 4 of 10 runs)
- B5.2.2 is a single warranty in two limbs joined by 'and', and the agreed list of issues treats it as knowledge-based (DOC-24 ¶19-21). The Claimant cannot treat 'and' as significant in paragraph 12 and insignificant…
- B5.2.2 must be read as a whole: limbs (a) and (b) are joined by the conjunctive 'and (b) so far as the Vendors are aware', and the parties' own list of issues and the Claimant's pleading treat it as knowledge-qualified…
- I6.E1: B5.2.2 is one warranty. Its two limbs are joined by 'and', and limb (b) is expressly qualified by 'so far as the Vendors are aware'. Breach of the whole requires both limbs, which means proving knowledge. The…

**I2 Notification: were the warranty claims notified with sufficient particularity?** (in 3 of 10 runs)
- A6 cannot cover the five un-notified warranties: B1.4, B2.1.2, B2.1.3, B2.2.2 and B2.5.2. Neither notice named them, and they were first identified in the particulars of claim. Paragraph 1.2 required details of the…
- This is a fallback, raised briefly. We accept that Notices 1 and 2 named B5.2.2, so the Key Warranty is not open to a notification objection. As to the five unnotified warranties (B1.4, B2.1.2, B2.1.3, B2.2.2, B2.5.2…
- I2.E1 and I2.E2: Warranties B1.4, B2.1.2, B2.1.3, B2.2.2 and B2.5.2 were never named in Notice 1 or Notice 2 and were first identified in the particulars of claim (F27). Notice 1 itself listed the warranties relied on…

## What moves the result
Average result for Harbourside Education Group Ltd when each issue is won versus lost.
| Issue | If won | If lost | Swing | Runs (won/lost) |
|---|---|---|---|---|

Too few runs on one side to compare: I4 (9 won / 1 lost), I2 (9 won / 1 lost). With one or two runs on a side, the difference reflects whatever else happened in those runs, not the issue itself.

## Reliability checks
- **Referee:** 2 of 446 moves (0%) were struck before any decision-maker saw them: 1 quote not found verbatim, 1 other.
- **Principles argued without a supplied authority:** 382. Add authorities to the matter folder to test them properly.
- **Party-swap check:** 10 runs checked. Swapping the labels changed 1 of 109 issue rulings (1%), spread over 1 issue(s), at most 1 time(s) on any one issue. An issue that flips is close on the record: read its share as soft.
- Agreement across runs is not confidence. Every run uses the same record, the same case theory and similar models, so runs can agree because they share the same blind spot. A unanimous result tells you the simulation is stable under the variations it drew, not that a real tribunal will decide that way.

## Method
Each run is an independent simulated proceeding under Commercial Court of England and Wales with its own draw of tribunal personas, document admissibility, witness performance and opposing-counsel style. Decision-makers see the parties only as "Party A" and "Party B", vote independently and never learn which party commissioned the analysis; their votes are combined in code under the forum's decision rule. Costs are allocated in code (loser pays) assuming 65% recovery of the winner's costs, a planning assumption rather than a sourced rate. Settlement figures come from the decision analysis, not from agents negotiating.

Decision-maker models: opus, sonnet. Model calls: 128. Model cost: $44.59. Every call is listed in ai_use_log.jsonl.
