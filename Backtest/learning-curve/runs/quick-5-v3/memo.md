# Harbourside Education Group Ltd v Pritchard and Doran (back-test)

**Simulation output, not a prediction.** Stress test for Harbourside Education Group Ltd (claimant) · Commercial Court of England and Wales, CPR with PD 57AD and PD 57AC; Commercial Court Guide · 5 analysed runs (quick mode)

> Built from a published judgment for back-testing. No client data.

**Question:** How is the court likely to decide each of the agreed issues, and what damages is the Claimant likely to recover?
**Success means:** A probability for each agreed issue and a distribution of the damages award and net recovery, with the main vulnerabilities on each side.

## Bottom line
- Value of continuing to the end for Harbourside Education Group Ltd, after remaining costs: **GBP 5.65M** (risk-neutral average across runs).
- Walk-away point for Harbourside Education Group Ltd: **GBP 5.65M**. The least Harbourside Education Group Ltd should accept to settle now.
- A settlement range exists between **GBP 5.65M** and **GBP 8.16M** (net payment to the claimant).
- Net merits result for Harbourside Education Group Ltd: worst case GBP 2.07M, likely GBP 6.38M, best case GBP 7.63M (10th, 50th and 90th percentiles of runs).
- Weakest issues: **I1 Time bar: are the claims deemed withdrawn because proceedings were not served by 14 February 2023?** (won in 100% (65%–100%) of runs); **I2 Notification: were the warranty claims notified with sufficient particularity?** (won in 100% (65%–100%) of runs).
- Most frequent vulnerability: **Claim form issued and served on the last possible day, 14 February 2023** (in 100% of runs; fixable).

## Reading of the results
*Written by the model from the figures in this memo. Check it against the tables below.*

In all five simulated runs, Harbourside won every agreed issue. That includes the time bar (I1), notification (I2), whether the Funding Indemnity precludes a warranty claim (I3), Vendors' knowledge (I4), breach (I6), the £6,862,240 cap (I10) and the £783,325 counterclaim (I13). Treat this as a sign that the simulation gave stable results on this record. It is not a probability of winning. Five runs is a very small sample, all runs used the same record and case theory, and the intervals are wide. Vendors' knowledge (I4) also changed hands once when the party labels were swapped, so treat that result as soft. The real variation is in the amount. The net award ranged from £2,068,825 to £7,626,774, with a median of £6,379,310. After costs, the median was £5,642,560, and the worst run (10th percentile) was £1,332,075. The amount turns mainly on the multiplier. The pleaded figure of 3x did not survive: in one run the judge assessed 4.5x, giving a gross award of £7,626,774. That is about £2.55m below the pleaded £10,180,040, before the £783,325 credit.

The biggest exposures are linked. The claim form was issued and served on 14 February 2023, the last possible day. Harbourside's own reading of "served" brings in the CPR 6.14 deemed date of 16 February, and the Vendors have unanswered holiday evidence. If I1 is lost, the whole claim goes. The counterclaim for the £783,325 would then probably succeed, because it was dismissed only because I1 went our way. Our stance of treating that payment as on account, and reserving an election between remedies, adds to that risk. On quantum, four further points are open to attack:

- The Particulars were never amended to follow Mr Hartley's method.
- The net-cash reduction of £1,247,464 was lost because it was not pleaded.
- His MEBITDA figure relies on information only available after the SPA, and the judge accepted it only "with caution".
- The whole claim depends on B5.2.2(a) being read as an absolute warranty, and the other warranties were left undecided. That leaves no fallback on appeal.

On a risk-neutral basis, the least Harbourside should accept now is £5,651,182.8 and the most the Vendors should pay is £8,161,182.8, giving a bargaining range between those figures. This assumes expected costs recovered from the Vendors of £1,368,250 and £905,000 of our own costs still to spend. The figures make no allowance for interest, delay, enforcement risk or risk appetite. Given how much the downside depends on I1 and the multiplier, an offer in the lower part of that range would be worth taking seriously.

The three steps that would do most to improve the position are:

1. **Amend the Particulars of Claim** to plead the recurring-impact method, the net-cash adjustment and a range of multipliers backed by valuation evidence of the specific audit and termination risks.
2. **Correct the Agreed List and ask for alternative findings.** The Agreed List should record B5.2.2(a) as absolute. We should also ask the court for express alternative findings on B7.2.7, B5.2.1 and the accounts warranties so the judgment can withstand an appeal.
3. **Shore up the two weakest points on the merits:**
   - Accept the £783,325 as discharging the indemnity claim, without prejudice to the warranty claim and subject to the credit for it.
   - Instruct an independent Funding Rules expert to give figures based only on what was known in October 2021, which answers the hindsight challenge.
   - Test the Vendors' holiday evidence by disclosure of travel documents and cross-examination.


## Issue by issue
Share of runs in which Harbourside Education Group Ltd won each issue, with a 90% interval. Low interval width needs more runs, not more confidence.

| Issue | Kind | Won by us | Runs | Unanimous | Swap flips |
|---|---|---|---|---|---|
| I1 Time bar: are the claims deemed withdrawn because proceedings were not served by 14 February 2023? | procedural | 100% (65%–100%) | 5 | 100% | 0 |
| I2 Notification: were the warranty claims notified with sufficient particularity? | defence | 100% (65%–100%) | 5 | 100% | 0 |
| I3 Does the Funding Indemnity preclude a warranty claim for the Clawback? | defence | 100% (65%–100%) | 5 | 100% | 0 |
| I4 Vendors' knowledge: were the Vendors aware of the matters making the knowledge-qualified warranties untrue? | claim | 100% (65%–100%) | 5 | 100% | 1 |
| I5 Disclosure: were the matters giving rise to the claims Disclosed? | defence | 100% (65%–100%) | 5 | 100% | 0 |
| I6 Breach: were the warranties relied on untrue at the SPA date? | claim | 100% (65%–100%) | 5 | 100% | 0 |
| I7 Purchaser's knowledge: did the Claimant have actual knowledge of the matters giving rise to the claims? | defence | 100% (65%–100%) | 5 | 100% | 0 |
| I8 Loss and quantum: the diminution in the value of the shares (including whether the warranty claim is worth more than the indemnity claim) | quantum | 100% (65%–100%) | 5 | 100% | 0 |
| I10 Is the claim capped at the £6,862,240 estimate given in the notification? | defence | 100% (65%–100%) | 5 | 100% | 0 |
| I11 Limitation cap: which Schedule 5 cap applies, and what is each Vendor's maximum liability? | defence | 100% (65%–100%) | 5 | 100% | 0 |
| I12 Mitigation: did the Claimant fail to mitigate its loss? | defence | 100% (65%–100%) | 5 | 100% | 0 |
| I13 Counterclaim: are the Defendants entitled to repayment of the £783,325 paid under the Funding Indemnity? | counterclaim | 100% (65%–100%) | 5 | 100% | 0 |

- I1: Consistent across runs under the variations drawn; agreement across runs is not confidence.
- I2: Consistent across runs under the variations drawn; agreement across runs is not confidence.
- I3: Consistent across runs under the variations drawn; agreement across runs is not confidence.
- I4: The party-swap check changed the winner in 1 run(s): treat this as model sensitivity, not signal.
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
| Matter set-up, case theory and pre-action letters | 5 | 5 | 100% (65%–100%) | 100% |  |
| Claim form, particulars of claim, defence and reply | 5 | 5 | 100% (65%–100%) | 100% |  |
| Strike-out, summary judgment and jurisdiction | 5 | 5 | 100% (65%–100%) | 100% |  |
| Judgment | 5 | 5 | 100% (65%–100%) | 100% |  |

- Our case did not end adversely in this phase.
- Our case was not ended by an application the other side moved.
- We prevailed on the merits: a net award in our favour.

## Money
Net result for Harbourside Education Group Ltd across runs (positive = paid to Harbourside Education Group Ltd).

| | Worst (P10) | Likely (P50) | Best (P90) | Mean | Positive in |
|---|---|---|---|---|---|
| Merits only | GBP 2.07M | GBP 6.38M | GBP 7.63M | GBP 5.19M | 100% |
| Including costs | GBP 1.33M | GBP 5.64M | GBP 6.89M | GBP 4.45M | 100% |

Net monetary result for Harbourside Education Group Ltd across runs (positive = paid to us). Percentiles are nearest-rank: best = 90th, likely = median, worst = 10th. Runs that ended early count with their actual result. "Including costs" adds costs shifted to us and subtracts our own costs in the run.

## Decision tree
Branch shares are frequencies across runs (90% interval); values are average merits results for Harbourside Education Group Ltd on that path.
```
Early disposal and interim relief: application on I1 Time bar: are the claims deemed withdrawn because proceedings were not served by 14 February 2023? moved by Harbourside Education Group Ltd (EV GBP 5.19M) · 5 runs
  60% [27%–86%] Early disposal and interim relief: application on I3 Does the Funding Indemnity preclude a warranty claim for the Clawback? moved by Harbourside Education Group Ltd (EV GBP 3.98M) · 3 runs
    33% [8%–75%] Granted in part; case continues → GBP 2.07M · 1 runs
    67% [25%–92%] Refused or not raised; case continues → GBP 4.93M · 2 runs
  40% [14%–73%] Early disposal and interim relief: application on I10 Is the claim capped at the £6,862,240 estimate given in the notification? moved by Harbourside Education Group Ltd (EV GBP 7.00M) · 2 runs
    50% [12%–88%] Granted in part; case continues → GBP 7.63M · 1 runs
    50% [12%–88%] Refused or not raised; case continues → GBP 6.38M · 1 runs
```
Hurdle tree built from the runs: branch probabilities are observed frequencies on each path (90% Wilson ranges), leaf payoffs are the mean merits result of the runs on that path, from Harbourside Education Group Ltd's side. Costs are excluded. 1 less frequent gate(s) were left out and averaged into the leaves. A variable with only one observed outcome on a path is collapsed.

## Settlement
| Party | Expected merits result | Costs shifted | Remaining own costs | Value of continuing | Walk-away point |
|---|---|---|---|---|---|
| Harbourside Education Group Ltd (us) | GBP 5.19M | GBP 1.37M | GBP 905k | GBP 5.65M | GBP 5.65M |
| Owen Pritchard and Carys Doran (the Vendors) | −GBP 5.19M | −GBP 1.37M | GBP 1.60M | −GBP 8.16M | GBP 8.16M |

**How the value moves after each application** (claimant's value / respondent's value, change from now):
- Application on I1 Time bar: are the claims deemed withdrawn because proceedings were not served by 14 February 2023? by Harbourside Education Group Ltd, granted in 3 of 5 runs: GBP 4.44M (−GBP 1.21M) / −GBP 6.95M (GBP 1.21M)
- Application on I10 Is the claim capped at the £6,862,240 estimate given in the notification? by Harbourside Education Group Ltd, granted in 1 of 5 runs: GBP 8.09M (GBP 2.44M) / −GBP 10.60M (−GBP 2.44M); only 1 run, so treat as anecdotal
- Application on I13 Counterclaim: are the Defendants entitled to repayment of the £783,325 paid under the Funding Indemnity? by Harbourside Education Group Ltd, dismissed in 1 of 5 runs: GBP 6.84M (GBP 1.19M) / −GBP 9.35M (−GBP 1.19M); only 1 run, so treat as anecdotal
- Application on I3 Does the Funding Indemnity preclude a warranty claim for the Clawback? by Harbourside Education Group Ltd, granted in 2 of 5 runs: GBP 5.31M (−GBP 340k) / −GBP 7.82M (GBP 340k); only 2 runs, so treat as anecdotal
- Application on I3 Does the Funding Indemnity preclude a warranty claim for the Clawback? by Harbourside Education Group Ltd, dismissed in 1 of 5 runs: GBP 3.82M (−GBP 1.83M) / −GBP 6.33M (GBP 1.83M); only 1 run, so treat as anecdotal

Risk-neutral values. EV of continuing = expected net award + expected costs shifted − own cost to completion (budget, plus half the tribunal and institution fees). Sunk costs are ignored. Remaining cost is charged in full even for runs that end early, so values are conservative. No allowance for risk appetite, interest, delay or enforcement risk. After-gate values condition on the runs with that gate result.

## Vulnerabilities
| # | Weakness | Issue | In runs | Changed the ruling | Severity | Fix |
|---|---|---|---|---|---|---|
| 1 | **Claim form issued and served on the last possible day, 14 February 2023**: Issue and service both took place on 14 February 2023 (DOC-12 ¶20-24). HEG's own reading of 'served' as CPR service exposed it to the CPR 6.14 deemed date of 16 February (DOC-14 ¶3, ¶13-14). The Vendors' holiday evidence also supported an 'actual attention' argument (DOC-12 ¶25). Whether the whole claim survived, and with it the £783,325 counterclaim, turned on a disputed CPR point and conflicting first-instance decisions. | I1 | 100% | 0% | High | Issue and serve well before the long-stop date, or agree in the variation that service on the Defendants' solicitors is effective and that 'served' means completing the CPR 7.5 step. |
| 2 | **'Payment on account' stance and the election reservation leave the £783,325 exposed**: HEG refused to treat the £783,325 as settling the indemnity claim and offered to return it (DOC-17 ¶5, ¶7). It also reserved an election between remedies (DOC-12 ¶27). The Vendors used both points to argue that the basis of the payment could fail (DOC-16 ¶23). The counterclaim was dismissed only because I1 was decided for HEG. | I13 | 100% | 0% | High | Accept the indemnity payment as discharging the indemnity claim, expressly without prejudice to the warranty claim and subject to a para 4 credit, so the SPA clearly governs the receipt. |
| 3 | **Pleaded 3x multiplier was rejected; the judge assessed 4.5x**: The £10,180,040 claim depends on a Warranty False multiplier of 3 (DOC-30 ¶12-13). HEG's own expert called the multiplier 'a highly subjective element' (DOC-36 ¶22). He also accepted that Birchwood and Meadowbank had lower multiples because they lacked infrastructure and had few possible buyers (DOC-36 ¶20). Both experts agree there is no directly comparable company and that synergies might justify more than 3-4x (DOC-38 ¶9-10). Mrs Ferris accepted that the clean 2018 audit was not material to agreeing 5.5x (DOC-34 ¶6). HEG had offered 5.0x before any funding issue was known (DOC-32 ¶1). The judge called 3 'too low' and assessed 4.5x. The gross award was £7,626,774, about £2.55m below the pleaded claim, before the £783,325 credit. I8 was still decided in HEG's favour. | I8 | 100% | 0% | Medium | Build the multiplier case on evidence, not on HEG's other acquisitions. Instruct a valuer to quantify the specific risks in the record: up to six years of possible audits, termination after two qualified audits, and an indemnity limited to three years and capped (DOC-30 ¶16-17). Plead a range rather than a single figure of 3, and amend the pleading to follow the expert evidence. |
| 4 | **Particulars not amended to follow the expert method; HEG held to the pleaded figure**: The pleaded case deducts the whole Over-Claimed Sum and applies a multiplier of 3. It was never amended (DOC-30 ¶13). Mr Hartley does not support the pleaded deduction (DOC-36 ¶8). Counsel accepted in closing that the claim is limited by the pleaded figure. The Vendors argued that Mr Hartley's route was unpleaded and invoked the 'opened his mouth too wide' principle (DOC-31 ¶19, ¶21). The judge got round this by treating Mr Hartley's MEBITDA as falling within the pleaded reduction. An appellate court could take a narrower view. | I8 | 100% | 0% | Medium | Amend the Particulars of Claim after the expert reports to plead the recurring-impact method, the one-off adjustment to net cash and a range of multipliers. |
| 5 | **HEG's own post-SPA documents blame ERG for the decline**: The Earn-Out letter put lower EBITDA down to learner volumes and the end of the ERG arrangement (DOC-06 ¶3). The 'dead duck' email came before the audit feedback (DOC-23 ¶3, ¶5). The Post Acquisition Review said the acquisition rationale 'remains intact' (DOC-06 ¶13), and management accounts showed higher funding per learner (DOC-06 ¶4). The Vendors relied on these to support a no-loss or minimal-loss case. | I8 | 100% | 0% | Medium | Lead evidence separating the effects of ERG from the effects of the funding corrections, for example the sales-team investment (DOC-04 ¶12). |
| 6 | **Mr Hartley's MEBITDA relies on post-SPA proxies (AY21/22 Retention Factor, 2024 GCSE costs)**: Mr Hartley's planned-hours impact uses the actual Retention Factor of 0.81451, which was not known until March 2022 (DOC-36 ¶6). His GCSE cost figure is annualised from 2024 costs (DOC-36 ¶7, ¶11). He accepted that his figures would change if early leavers, for example after the June/July 2022 redundancies, caused the fall in retention (DOC-36 ¶15-16; DOC-29 ¶21). The judge accepted his joint-statement MEBITDA of £1,726,820 only 'with caution'. The award remains open to a hindsight challenge on appeal. | I8 | 80% | 0% | Medium | Call an independent Funding Rules expert to estimate, at October 2021, the likely Retention Factor and GCSE reinstatement costs using only information available then (as DOC-31 ¶13 suggested). Ask Mr Hartley to give alternative figures built without hindsight. |
| 7 | **The whole claim rests on B5.2.2(a) being absolute, and the other warranties were left undecided**: The Agreed List treated B5.2.2 as knowledge-based (DOC-24 ¶19), and the Defendants pointed out that HEG reads 'and' one way here and another way in para 12 (DOC-24 ¶20-¶21). The judge decided no other warranty (B7.2.7, the accounts warranties, B5.2.1), so there is no fallback if this point is reversed on appeal. B5.2.1 may be limited to statute (DOC-24 ¶22). | I6 | 80% | 0% | Medium | Ask the judge for alternative findings on B7.2.7 and the accounts warranties to protect the judgment on appeal. Do not concede the knowledge-based characterisation in the list of issues. |
| 8 | **Notice 2 and the claim form committed to £6,862,240 at 5.5x**: Notice 2 said the warranty claim 'will therefore be' £1,247,680 x 5.5 (DOC-13 ¶13), and the claim form repeated £6,862,240 (DOC-12 ¶20). Neither notice suggested any reduction in the multiplier (DOC-31 ¶16). HEG won the construction point on summary judgment. The Vendors still used the firm figure as their strongest argument against quantum, and it reduced the credibility of a claim nearly 48% higher. | I10 | 80% | 0% | Medium | Word notice estimates as provisional, give a range, and reserve the possibility of a multiplier adjustment. Serve an updated notice before the 18-month long-stop in para 1.1.3. |
| 9 | **Vendors' knowledge proved only for Condition of Funding, not planned hours/nesting**: The judge found Mr Pritchard aware on the Condition of Funding practice (DOC-27 ¶19-20, ¶22). He was not satisfied that Mr Pritchard knew the planned-hours practice breached paragraph 119 (DOC-27 ¶7; DOC-28 ¶8). The knowledge-qualified warranties therefore rest on one limb only. The submission that Mr Pritchard's evidence was 'deliberately false' (DOC-25 ¶39) sat uneasily with HEG's express disavowal of fraud (DOC-25 ¶41). | I4 | 80% | 0% | Medium | Obtain SLT minutes and funding papers showing that Mr Pritchard took part in nesting and planned-hours decisions. Frame the attack on his credibility around knowledge, not dishonesty. |
| 10 | **Five pleaded warranties (B1.4, B2.1.2, B2.1.3, B2.2.2, B2.5.2) were not named in the notices**: Notices 1 and 2 named seven warranties and did not name the accounts and filing warranties, which first appeared in the particulars of claim (DOC-13 ¶16; F27). The Vendors argued that these were a different kind of claim and were barred (A16). The judge found for HEG on 'nature of the claim' but did not decide estoppel or the fresh-notice fallback. Clause 11.4 is an obstacle to the estoppel argument (DOC-15 ¶17), and the fresh-notice argument fits awkwardly with para 1.4 (DOC-14 ¶23). | I2 | 80% | 0% | Medium | After the 16 June 2022 letter, serve a supplementary notice naming every warranty relied on, within the 18 months allowed by para 1.1.3 (DOC-19 ¶5). |
| 11 | **Mr Ashby's retracted 'mini-audit' statement and HEG's decision not to audit English funding**: Mr Ashby withdrew his 'mini-audit' evidence (DOC-26 ¶3). HEG chose not to audit English funding and relied on indemnities instead (DOC-21 ¶2, ¶5). The judge treated this as a lack of enquiry, not actual knowledge. It still damaged Mr Ashby's credibility and supported the Defendants' argument that HEG priced the risk into the indemnity. | I7 | 60% | 0% | Medium | Check witness statements carefully for accuracy before service, and correct errors before trial. |
| 12 | **B5.2.1 and the other knowledge-based warranties were left undecided**: The judge upheld the Key Warranty and the accounts warranties and left B5.2.1 undecided. The Vendors argue that 'applicable laws and regulations' covers only statute, not contractual Funding Rules (DOC-24 ¶22), and that B5.2.2 as a whole is knowledge-qualified, as treated in the Agreed List (DOC-24 ¶19). If the reading of the Key Warranty as absolute is reversed on appeal, HEG's fallback rests on the partial knowledge finding and on accounts warranties that were not notified. | I6 | 40% | 0% | Medium | Correct the Agreed List so that it records B5.2.2(a) as absolute. Ask for express findings on B5.2.1 and B7.2.7 so the judgment can withstand an appeal. |

## The other side's playbook
Arguments by Owen Pritchard and Carys Doran (the Vendors) that the analyst or the tribunal rated strongest, by issue.

**I8 Loss and quantum: the diminution in the value of the shares (including whether the warranty claim is worth more than the indemnity claim)** (in 5 of 5 runs)
- HEG has not proved loss. The Warranty True Value is agreed at £16,813,008 (F59), but the Warranty False Value is not. (1) Mr Lowe's evidence is that the Warranty False Value MEBITDA is £2,664,608, higher than the…
- Loss is for the Claimant to prove. The pleaded case (£1,323,320 MEBITDA at a multiplier of 3) is a hypothetical negotiation permeated with supposition (F63, DOC-30 ¶14). (1) MEBITDA: Mr Lowe's evidence is that the…
- We accept the Warranty True Value of £16,813,008 and that the experts agree it may be appropriate to decrease the multiplier for some uncertainty over future funding (F59, F67; DOC-38 ¶8). But the Claimant has pleaded…

**I10 Is the claim capped at the £6,862,240 estimate given in the notification?** (in 5 of 5 runs)
- Recovery is capped at the notified £6,862,240. Notice 2 stated that the claim 'will therefore be' that sum, computed as £1,247,680 x 5.5 (F26). The Vendors do not challenge bona fides (F29), but paragraph 1.2 makes the…
- Para 1.2 requires the Purchaser's bona fide estimate of loss, and the Defendants do not contest that the £6,862,240 estimate was bona fide (F29, DOC-15 ¶22). We accept that para 1.2 does not say in terms that recovery…
- We accept that the £6,862,240 estimate was a bona fide estimate (F29) and that paragraph 1.2 does not say in terms that it caps recovery. Our case is that the paragraph requires a bona fide estimate of 'any alleged…

**I1 Time bar: are the claims deemed withdrawn because proceedings were not served by 14 February 2023?** (in 5 of 5 runs)
- In the alternative, if 'served' means served under the CPR, HEG's own chronology shows service was out of time. The claim form was left at the relevant place on Tuesday 14 February 2023 (F32). The CPR provision quoted…
- A3 fails on the date and on 'served'. (1) 'By'. Paragraph 1.4.1 asks whether proceedings were 'both issued and served' by 14 February 2023. We accept candidly that clause 1.2.7 speaks of periods that date 'from' a day…
- Answering A1 on service. (1) 'Served' in para 1.4.1 sits in a clause that requires proceedings to be 'both issued and served'. Clause 13.1 covers any 'notice or other communication to be given under this Agreement…

**I4 Vendors' knowledge: were the Vendors aware of the matters making the knowledge-qualified warranties untrue?** (in 3 of 5 runs)
- The burden on I4 is the Claimant's. Mr Pritchard's genuine belief is supported by the evidence. He asked Mr Kerr to reflect on funding compliance before signing and Mr Kerr confirmed nothing had changed since the 2018…
- HEG bears the burden. Mr Pritchard knew that some learners were put on the part-time band and that he understood this to be in accordance with the Condition of Funding rules. He did not know of the 50% penalty or of…
- Mr Pritchard's belief was genuine, and no fraud or dishonesty is alleged (DOC-25 ¶41). He relied on Mr Kerr, with twenty-three years' experience, and on the clean 2018 audit (F47, F50). The week before signing he asked…

**I13 Counterclaim: are the Defendants entitled to repayment of the £783,325 paid under the Funding Indemnity?** (in 3 of 5 runs)
- The counterclaim depends on I1 (F38). If I1 succeeds, we say the Claimant's three answers fail. (1) The 'previously satisfied, settled or withdrawn' wording in paragraph 1.4.1 does not help the Claimant. The Claimant…
- There is in any event a compelling reason for trial. HEG expressly does not ask the court to decide I1, the meaning of 'served' and 'by'. The counterclaim's premise is the I1 outcome, so I1 goes to trial whatever…
- The Claimant says the Indemnity Claim was 'satisfied' by the 14 October 2022 payment, so that paragraph 1.4.1 does not reach it. That is not how HEG treated it at the time. By letters of 27 October, 22 November and 25…

**I2 Notification: were the warranty claims notified with sufficient particularity?** (in 2 of 5 runs)
- The five warranties B1.4, B2.1.2, B2.1.3, B2.2.2 and B2.5.2 were not notified within the time limit and are barred (F27). Paragraph 1.2 requires 'the nature of the claim'. A claim for breach of a given warranty is a…
- The Claimant bears no relief on I2 but we bear the burden of this defence. B1.4, B2.1.2, B2.1.3, B2.2.2 and B2.5.2 were never named in Notice 1 or Notice 2 and appeared first in the particulars of claim (F27, DOC-13…

**I6 Breach: were the warranties relied on untrue at the SPA date?** (in 2 of 5 runs)
- B5.2.2 should be read as a whole as a knowledge-qualified warranty. Paragraphs (a) and (b) are joined by 'and', so the warranty is a single statement and the 'so far as the Vendors are aware' qualifier in (b) governs it…
- We do not dispute the admitted fact that the Company misinterpreted and misapplied the Funding Rules (F53), or that Mr Pritchard signed the 13 June 2022 letter of representation (F08). The live questions are what…

**I7 Purchaser's knowledge: did the Claimant have actual knowledge of the matters giving rise to the claims?** (in 1 of 5 runs)
- Paragraph 12.1 should be read with 'or' between 12.1.1 and 12.1.2, as a matter of interpretation (rectification is not pressed: DOC-24 ¶2). Clause 6.3 makes the Warranties subject both to 'matters Disclosed' and to the…

## Reliability checks
- **Referee:** 1 of 221 moves (0%) were struck before any decision-maker saw them: 1 unverified case or statute.
- **Principles argued without a supplied authority:** 209. Add authorities to the matter folder to test them properly.
- **Party-swap check:** 5 runs checked. Swapping the labels changed 1 of 54 issue rulings (2%), spread over 1 issue(s), at most 1 time(s) on any one issue. An issue that flips is close on the record: read its share as soft.
- Agreement across runs is not confidence. Every run uses the same record, the same case theory and similar models, so runs can agree because they share the same blind spot. A unanimous result tells you the simulation is stable under the variations it drew, not that a real tribunal will decide that way.
- ⚠︎ Only 5 analyzed run(s): intervals are wide.

## Method
Each run is an independent simulated proceeding under Commercial Court of England and Wales with its own draw of tribunal personas, document admissibility, witness performance and opposing-counsel style. Decision-makers see the parties only as "Party A" and "Party B", vote independently and never learn which party commissioned the analysis; their votes are combined in code under the forum's decision rule. Costs are allocated in code (loser pays) assuming 65% recovery of the winner's costs, a planning assumption rather than a sourced rate. Settlement figures come from the decision analysis, not from agents negotiating.

Decision-maker models: opus, sonnet. Model calls: 66. Model cost: $21.95. Every call is listed in ai_use_log.jsonl.
