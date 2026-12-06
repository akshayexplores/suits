# Harbourside Education Group Ltd v Pritchard and Doran (back-test)

**Simulation output, not a prediction.** Stress test for Harbourside Education Group Ltd (claimant) · Commercial Court of England and Wales, CPR with PD 57AD and PD 57AC; Commercial Court Guide · 10 analysed runs (quick mode)

> Built from a published judgment for back-testing. No client data.

**Question:** How is the court likely to decide each of the agreed issues, and what damages is the Claimant likely to recover?
**Success means:** A probability for each agreed issue and a distribution of the damages award and net recovery, with the main vulnerabilities on each side.

## Bottom line
- Value of continuing to the end for Harbourside Education Group Ltd, after remaining costs: **GBP 5.86M** (risk-neutral average across runs).
- Walk-away point for Harbourside Education Group Ltd: **GBP 5.86M**. The least Harbourside Education Group Ltd should accept to settle now.
- A settlement range exists between **GBP 5.86M** and **GBP 8.37M** (net payment to the claimant).
- Net merits result for Harbourside Education Group Ltd: worst case GBP 3.35M, likely GBP 5.12M, best case GBP 6.85M (10th, 50th and 90th percentiles of runs).
- Weakest issues: **I4 Vendors' knowledge: were the Vendors aware of the matters making the knowledge-qualified warranties untrue?** (won in 40% (19%–65%) of runs); **I2 Notification: were the warranty claims notified with sufficient particularity?** (won in 90% (65%–98%) of runs).
- Most frequent vulnerability: **Service on the last possible day leaves the whole claim exposed on appeal** (in 100% of runs; fixable).

## Reading of the results
*Written by the model from the figures in this memo. Check it against the tables below.*

Across 10 simulated runs, Harbourside won on liability and recovered money every time. After allowing for the £783,325 already paid under the Funding Indemnity, the median net award was £5,116,630. The range ran from £3,354,325 at the low end (10th percentile) to £6,847,464 at the high end (90th percentile), with a mean of £5,397,330.45. Including costs, the median was £4,379,880 and the range was £2,617,575 to £6,110,714. Harbourside won in all 10 runs on time bar, the effect of the Funding Indemnity, disclosure, breach, purchaser's knowledge, the notification-estimate cap, the liability cap, mitigation and the counterclaim. It won notification in 9 of 10. These are simulation results, not probabilities. Ten runs on the same record can agree because they share the same blind spot, so a consistent result does not make the outcome certain.

The case is weakest on whether the Vendors knew the warranties were untrue (I4). Harbourside won that issue in only 4 of 10 runs. When we swapped the parties' labels as a test for bias, the winner changed in 5 of those 10 runs, so the runs do not really separate the two sides on it. When it was lost, liability rested entirely on reading warranty B5.2.2(a) as absolute, which the Agreed List of Issues does not help. I4 is also the issue that moves the money most: average recovery was £6,199,037 in the runs where we won it and £4,862,859 where we lost it. Our own case caused much of the damage there. We called Mr Pritchard's evidence "deliberately false" without alleging fraud, and our own witness Mr Kerr believed the practices complied.

On quantum, the pleaded multiplier of 3x did not survive. The judge adopted 5.0x, which took damages from the pleaded £10,180,040 to £4,578,325 before credit for the £783,325. Three things drove that: comparables Mr Hartley conceded were weak, his departure from the pleaded earnings deduction, and post-completion proxies the judge treated as hindsight. Two further risks matter for any appeal. First, the claim form was served on the last possible day, and although we won on time bar in every run, losing it would end the whole claim and hand the Vendors their counterclaim. Second, our "on account" letters about the payment sit uneasily with the finding that the Indemnity Claim had already been satisfied.

On a risk-neutral basis, Harbourside's minimum acceptable settlement is about £5,860,580, and the Vendors' maximum is about £8,370,580. That leaves a settlement range between the two figures. These numbers make no allowance for risk appetite, interest, delay or enforcement risk. Enforcement matters here because Ms Doran's liability is capped at £840,650.40, so almost all of any recovery would have to come from Mr Pritchard.

The three steps that would most improve the position are:

1. **Rebuild the knowledge case.** Argue that the Vendors knew the facts (full-time learners recorded as part-time and without a GCSE), not that they knew the practices broke the rules. Rely on the clause 6.8 deemed enquiry and Mrs Ferris's evidence, and drop the dishonesty framing.
2. **Protect liability against appeal.** Ask the judge for alternative findings on the other warranties relied on, so that liability does not rest on B5.2.2(a) alone.
3. **Put quantum on a sound footing.** Amend the Particulars so they match the expert's method. Call a Funding Rules expert to estimate the retention and GCSE effects as at October 2021, without relying on later outcomes. Support any multiplier below 5.0x with market evidence on how buyers price audit and compliance risk, rather than the Birchwood and Meadowbank comparables.


## Issue by issue
Share of runs in which Harbourside Education Group Ltd won each issue, with a 90% interval. Low interval width needs more runs, not more confidence.

| Issue | Kind | Won by us | Runs | Unanimous | Swap flips |
|---|---|---|---|---|---|
| I1 Time bar: are the claims deemed withdrawn because proceedings were not served by 14 February 2023? | procedural | 100% (79%–100%) | 10 | 100% | 0 |
| I2 Notification: were the warranty claims notified with sufficient particularity? | defence | 90% (65%–98%) | 10 | 100% | 1 |
| I3 Does the Funding Indemnity preclude a warranty claim for the Clawback? | defence | 100% (79%–100%) | 10 | 100% | 0 |
| I4 Vendors' knowledge: were the Vendors aware of the matters making the knowledge-qualified warranties untrue? | claim | 40% (19%–65%) | 10 | 100% | 5 |
| I5 Disclosure: were the matters giving rise to the claims Disclosed? | defence | 100% (79%–100%) | 10 | 100% | 0 |
| I6 Breach: were the warranties relied on untrue at the SPA date? | claim | 100% (79%–100%) | 10 | 100% | 0 |
| I7 Purchaser's knowledge: did the Claimant have actual knowledge of the matters giving rise to the claims? | defence | 100% (79%–100%) | 10 | 100% | 0 |
| I8 Loss and quantum: the diminution in the value of the shares (including whether the warranty claim is worth more than the indemnity claim) | quantum | 100% (79%–100%) | 10 | 100% | 0 |
| I10 Is the claim capped at the £6,862,240 estimate given in the notification? | defence | 100% (79%–100%) | 10 | 100% | 0 |
| I11 Limitation cap: which Schedule 5 cap applies, and what is each Vendor's maximum liability? | defence | 100% (79%–100%) | 10 | 100% | 0 |
| I12 Mitigation: did the Claimant fail to mitigate its loss? | defence | 100% (79%–100%) | 10 | 100% | 0 |
| I13 Counterclaim: are the Defendants entitled to repayment of the £783,325 paid under the Funding Indemnity? | counterclaim | 100% (79%–100%) | 10 | 100% | 0 |

- I1: Consistent across runs under the variations drawn; agreement across runs is not confidence.
- I2: The party-swap check changed the winner in 1 run(s): treat this as model sensitivity, not signal.
- I3: Consistent across runs under the variations drawn; agreement across runs is not confidence.
- I4: The party-swap check changed the winner in 5 run(s): treat this as model sensitivity, not signal. The 90% interval spans 50%: the runs do not separate the sides on this issue.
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
| Judgment | 10 | 10 | 100% (79%–100%) | 100% |  |

- Our case did not end adversely in this phase.
- Our case was not ended by an application the other side moved.
- We prevailed on the merits: a net award in our favour.

## Money
Net result for Harbourside Education Group Ltd across runs (positive = paid to Harbourside Education Group Ltd).

| | Worst (P10) | Likely (P50) | Best (P90) | Mean | Positive in |
|---|---|---|---|---|---|
| Merits only | GBP 3.35M | GBP 5.12M | GBP 6.85M | GBP 5.40M | 100% |
| Including costs | GBP 2.62M | GBP 4.38M | GBP 6.11M | GBP 4.66M | 100% |

Net monetary result for Harbourside Education Group Ltd across runs (positive = paid to us). Percentiles are nearest-rank: best = 90th, likely = median, worst = 10th. Runs that ended early count with their actual result. "Including costs" adds costs shifted to us and subtracts our own costs in the run.

## Decision tree
Branch shares are frequencies across runs (90% interval); values are average merits results for Harbourside Education Group Ltd on that path.
```
Start → GBP 5.40M · 10 runs
```
Hurdle tree built from the runs: branch probabilities are observed frequencies on each path (90% Wilson ranges), leaf payoffs are the mean merits result of the runs on that path, from Harbourside Education Group Ltd's side. Costs are excluded. A variable with only one observed outcome on a path is collapsed.

## Settlement
| Party | Expected merits result | Costs shifted | Remaining own costs | Value of continuing | Walk-away point |
|---|---|---|---|---|---|
| Harbourside Education Group Ltd (us) | GBP 5.40M | GBP 1.37M | GBP 905k | GBP 5.86M | GBP 5.86M |
| Owen Pritchard and Carys Doran (the Vendors) | −GBP 5.40M | −GBP 1.37M | GBP 1.60M | −GBP 8.37M | GBP 8.37M |

Risk-neutral values. EV of continuing = expected net award + expected costs shifted − own cost to completion (budget, plus half the tribunal and institution fees). Sunk costs are ignored. Remaining cost is charged in full even for runs that end early, so values are conservative. No allowance for risk appetite, interest, delay or enforcement risk. After-gate values condition on the runs with that gate result.

## Vulnerabilities
| # | Weakness | Issue | In runs | Changed the ruling | Severity | Fix |
|---|---|---|---|---|---|---|
| 1 | **Service on the last possible day leaves the whole claim exposed on appeal**: The claim form was issued and served on 14 February 2023, the last day (DOC-12 ¶20-24). HEG won, but the Defendants' CPR 6.14 point (deemed service on 16 February, DOC-14 ¶13-16) and their 'actual attention' point (DOC-14 ¶11) were answered mainly by construction. The argument that the parties drafted with knowledge of the 2019 decision is weak, because para 1.4.1 was only inserted in December 2022 (DOC-19 ¶3). Losing on any one route would defeat the whole claim and give the Defendants the counterclaim. | I1 | 100% | 0% | High | Hold the ruling on appeal by relying on clause 13.3.1 delivery to the notice address and on the reading of 'served' as completing the CPR 7.5 step. In future, serve well before any contractual deadline or agree a written extension. |
| 2 | **Vendors' awareness of breach not proved, so the knowledge-qualified warranties fail**: The judge found for the Vendors on I4, the only issue HEG lost. HEG's own witness Mr Kerr, whom HEG called 'plainly honest' (DOC-25 ¶40), genuinely believed the practices complied (DOC-28 ¶8, ¶12). Mr Pritchard made the enquiry that clause 6.8 deems: he asked Mr Kerr before signing and was told nothing had changed since the clean 2018 audit (DOC-27 ¶5; DOC-22 ¶16). The judge accepted that Mr Pritchard did not know of para 119 or the 50% penalty (DOC-27 ¶22). Mr Pritchard's admission 'that is why we treated them as part-time students' (DOC-27 ¶20), the shifting start dates (F51) and the joint SLT decision-making (F52) were treated as proof of involvement, not of knowledge that the practices broke the rules. HEG's submission that his evidence was 'deliberately false' (DOC-25 ¶39) sat badly with alleging no fraud (DOC-10 ¶20). As a result B1.4, B2.5.2, B3.6 and B5.2.2(b) all fall away, and liability rests only on the absolute reading of B5.2.2(a). | I4 | 90% | 67% | High | Argue awareness of facts, not awareness of illegality. The warranties ask whether the Vendors were aware of matters making the statement untrue, and Mr Pritchard knew that full-time learners with a grade 3 were being recorded as part-time without a GCSE (DOC-27 ¶14, ¶20, ¶22). Drop the 'deliberately false' framing. Use Mrs Ferris's evidence (DOC-28 ¶17-18) and Mr Kerr's joint-decision evidence (DOC-28 ¶3, ¶13) to show actual knowledge of the non-compliant facts. |
| 3 | **The 'previously satisfied' finding conflicts with HEG's on-account letters**: The judge held that the Indemnity Claim had been satisfied by payment on 14 October 2022 (F35), taking it outside para 1.4.1. HEG's own letters, however, refused to treat it as settled and accepted the money only 'on account' or offered to return it (DOC-17 ¶5-7). The Defendants rely on that correspondence (DOC-16 ¶23), and HEG did not plead estoppel (DOC-16 ¶27). This alternative reasoning is open to attack on appeal. | I13 | 80% | 0% | High | Rely primarily on the I1 ruling and on the contract regulating the payment (DOC-11 ¶5). Argue that 'satisfied' refers to the indemnity liability being paid, whatever the recipient's reservations about the wider claim. |
| 4 | **Calling Pritchard deliberately false while alleging no fraud; our witness Kerr believed in compliance**: We submitted that Mr Pritchard's evidence was deliberately false (DOC-25 ¶39) while alleging no fraud (DOC-25 ¶41). Mr Kerr, our witness, did not regard the practices as breaches (DOC-28 ¶8, ¶12). The judge accepted Mr Pritchard's honest belief (DOC-27 ¶30) and found awareness only of the facts and through clause 6.8. | I4 | 20% | 50% | High | Put the knowledge case on awareness of the facts and deemed enquiry under clause 6.8, not on dishonesty. |
| 5 | **Notice 2 called 5.5 'the applicable' multiplier and said the claim 'will therefore be' £6.86m**: Notice 2 fixed the claim at £1,247,680 x 5.5 (DOC-13 ¶13), and the claim form claimed the same sum (DOC-12 ¶20). The Particulars then rose by about 48% (DOC-15 ¶18). This undermined the 3x case on the merits and gave the Defendants a cap argument (DOC-15 ¶23). The point became moot only because the award came in below the estimate. | I10 | 100% | 0% | Medium | Word notices expressly as provisional and reserve the right to revise both the multiplier and the MEBITDA. Serve an updated notice within the para 1.1.3 window once expert advice is available. |
| 6 | **Liability depends entirely on reading B5.2.2(a) as an absolute warranty**: Because I4 was lost, liability rests only on limb (a) of B5.2.2 being free-standing. The Agreed List of Issues treated B5.2.2 as knowledge-based (DOC-24 ¶19), and the Defendants point to HEG's inconsistent treatment of 'and' here and in paragraph 12 (DOC-24 ¶20-21). The judge did not rule on B5.2.1 or the accounts warranties, so on appeal there is no decided fallback warranty. | I6 | 90% | 0% | Medium | Ask the judge to make alternative findings on B2.1.2, B2.1.3, B2.2.2, B7.2.7 and B5.2.1 to protect against an appeal. In future, make sure agreed case-management documents do not describe disputed warranties in a way that helps the other side. |
| 7 | **Mr Ashby's 'mini-audit' statement contradicted by his oral evidence**: Mr Ashby's witness statement described a 'mini-audit' of file samples, but in oral evidence he said he did no sampling (DOC-26 ¶3). The judge accepted this went to his reliability (F45). Mr Kerr only said he 'can't recall' a due-diligence conversation (DOC-26 ¶31). HEG also chose not to audit its English funding (DOC-21 ¶2). | I7 | 90% | 0% | Medium | Correct the witness statement before trial, and rely on the 'and' construction and the absence of the key documents from the Data Room (F40, F42). |
| 8 | **Five warranties not named in Notices 1 and 2**: B1.4, B2.1.2, B2.1.3, B2.2.2 and B2.5.2 were first identified in the Particulars (DOC-13 ¶16). HEG won on the 'same facts' reasoning. The Defendants' authorities requiring warranties to be identified (DOC-15 ¶7-8) remain an appeal risk, and the estoppel fallback was left undecided. | I2 | 90% | 11% | Medium | Rely on para 1.2's actual wording and the judge's reasoning. In future notices, list every warranty potentially engaged. |
| 9 | **Expert rejects the pleaded MEBITDA method and relies on post-SPA proxies**: Mr Hartley did not support the pleaded deduction of the Over-Claimed Sum (DOC-36 ¶8). He used the AY21/22 Retention Factor, which he admitted was not known until March 2022 (DOC-36 ¶6), and 2024 GCSE costs (DOC-36 ¶7, ¶11). The Particulars were never amended (DOC-30 ¶13). The judge found the proxies to be hindsight (F65) and picked a MEBITDA reduction of about £500,000 between the two experts. Mr Hartley also accepted that early leavers and the redundancies could have driven the fall in the Retention Factor (DOC-36 ¶15; DOC-29 ¶21). HEG called no Funding Rules expert (DOC-31 ¶13). | I8 | 90% | 0% | Medium | Amend the Particulars so the pleaded case matches the expert's method. Call a Funding Rules expert to give an ex ante estimate, as at October 2021, of the retention and GCSE impacts without relying on later outcomes. Build the GCSE cost estimate from 2021 market data rather than 2024 actuals. |
| 10 | **Pleaded 3x multiplier rejected; 5.0x adopted**: The judge rejected the pleaded multiplier of 3 and adopted Mr Lowe's 5.0x floor (F66). The comparables were the weak point. Mr Hartley accepted that Birchwood and Meadowbank traded at lower multiples because they lacked infrastructure and had a limited buyer pool, and called them only 'indicators' (DOC-36 ¶20). The joint statement agrees there is no directly comparable company and that the Company's synergies could support more than 3-4x (DOC-38 ¶9-12). Mrs Ferris accepted that the clean 2018 audit was not material to agreeing 5.5x (DOC-34 ¶6). HEG's own opening offer was 5.0x (DOC-32 ¶1). This cut damages from the pleaded £10,180,040 to £4,578,325 before credit for the £783,325. | I8 | 90% | 0% | Medium | Support any multiplier reduction with independent market evidence of how buyers price compliance and audit risk in Funding Agency-funded providers. Explain why the effect goes beyond the MEBITDA adjustment, so it is not double-counting: the six-year audit exposure, termination risk and the indemnity cap (DOC-30 ¶16-17). Abandon the Birchwood and Meadowbank comparables. |
| 11 | **Pleaded deduction of the whole Over-Claimed Sum from earnings not supported by HEG's own expert**: The Particulars deduct the full £1,247,680 from maintainable EBITDA as a recurring item (DOC-30 ¶11). Mr Hartley did not support this (DOC-36 ¶8) and used a different method instead. The Particulars were never amended (DOC-30 ¶13). That opened the 'departure from pleaded case' and 'opening his mouth too wide' attacks (DOC-31 ¶19, ¶21), and the judge found the pleaded deduction overstated the position. | I8 | 90% | 0% | Medium | Amend the Particulars of Claim once the expert evidence settled, so the pleaded earnings figure and method match Mr Hartley's recurring-impact approach, with the one-off over-claim treated as a reduction in net cash. |
| 12 | **HEG's own documents blame the post-SPA decline on the ERG loss and show no impairment**: The Earn-Out letter gave lost learner volumes, 'partially due to' the ERG cessation, as the first reason for the FY22 shortfall (DOC-06 ¶3). The 'dead duck' email was sent before the audit feedback (DOC-23 ¶3, ¶5). The Post Acquisition Review says the acquisition rationale 'remains intact' (DOC-06 ¶13). The October 2022 management accounts show higher funding per learner after learners moved to the Diploma (DOC-06 ¶4). The parent company's accounts show goodwill with no impairment and record this claim as a contingent asset (DOC-37 ¶15-18). The judge treated ERG as a significant cause of the fall in starts (F14), which held down the damages figure. | I8 | 90% | 0% | Medium | Lead evidence that separates the ERG volume effect from the per-learner funding effect of the breaches, for example the AY23/24 Condition of Funding adjustment of £392,962 (DOC-04 ¶7). Explain the context of the Earn-Out letter and the impairment test in witness evidence. |

## The other side's playbook
Arguments by Owen Pritchard and Carys Doran (the Vendors) that the analyst or the tribunal rated strongest, by issue.

**I1 Time bar: are the claims deemed withdrawn because proceedings were not served by 14 February 2023?** (in 10 of 10 runs)
- Alternatively, if 'served' in para 1.4.1 means service under the CPR, the Claimant did not serve by 14 February 2023. The Claimant says that the CPR 7.5 step (delivery to or leaving at the relevant place) was completed…
- A1 does not dispose of I1. (1) 'By'. Para 1.4.1 deems claims withdrawn unless proceedings are 'both issued and served' by 14 February 2023. This is a bright-line deadline in a variation agreed on 8 December 2022 for a…
- The Vendors bear the burden on I1 and accept it. Para 1.4.1 requires proceedings to be 'both issued and served' by 14 February 2023. Our lead point is that 'served' in para 1.4.1 means service that is complete, not a…

**I10 Is the claim capped at the £6,862,240 estimate given in the notification?** (in 10 of 10 runs)
- Para 1.2 requires a 'bona fide estimate of any alleged loss'. The Vendors do not dispute that the £6,862,240 estimate was bona fide (F29). Notice 2 stated that the claim 'will therefore be' £1,247,680 x 5.5 =…
- The Vendors bear the burden on I10 and accept that the £6,862,240 was a bona fide estimate (F29). They do not suggest bad faith. (1) Para 1.2 requires 'the Purchaser's bona fide estimate of any alleged loss' so that the…
- The quantum point is not answered by good faith. Para 1.2 requires a 'bona fide estimate of any alleged loss' so that the Vendors know the size of the claim they face. The Claimant notified £6,862,240 on a 5.5x…

**I8 Loss and quantum: the diminution in the value of the shares (including whether the warranty claim is worth more than the indemnity claim)** (in 10 of 10 runs)
- A10 overstates the claim. (1) Warranty True Value is agreed at £16,813,008 (F59), and the Vendors accept the experts' joint approach (DOC-38 ¶3) and that some adjustment of the multiplier may be appropriate for…
- The Claimant bears the burden on I8. The Vendors' primary case is no loss. (1) Mr Lowe's evidence is that the Warranty False Value MEBITDA is £2,664,608, higher than the £2,571,000 used in the price. His primary view is…
- The Claimant has not proved loss. (1) The pleaded case is MEBITDA of £1,323,320 and a multiplier of 3, applying the Over-Claimed Sum as a recurring deduction. It was never amended to follow the expert evidence, and Mr…

**I4 Vendors' knowledge: were the Vendors aware of the matters making the knowledge-qualified warranties untrue?** (in 7 of 10 runs)
- A7 does not establish awareness. (1) The Claimant makes no allegation of fraud, dishonesty or wilful concealment (DOC-10 ¶20). (2) Mr Pritchard's evidence is that he knew some students had been put on the part-time…
- The Claimant bears the burden on I4, and it makes no allegation of fraud, dishonesty or wilful concealment (DOC-10 ¶20). (1) Mr Pritchard genuinely believed the Company complied. He relied on Mr Kerr, who had about 23…
- This is an alternative route for four warranties, and it does not touch the sum claimed. Mr Pritchard's evidence is that he believed the Company complied. He relied on Mr Kerr, who had about twenty-three years of…

**I6 Breach: were the warranties relied on untrue at the SPA date?** (in 6 of 10 runs)
- B5.2.2 is, as a whole, a knowledge-based warranty. The two limbs are joined by 'and': 'complied … in all material respects … and … so far as the Vendors are aware, is entitled to receive all funding'. The Claimant…
- B5.2.2 is, on its true construction, a knowledge-qualified warranty as a whole. (1) Limbs (a) and (b) are joined by the conjunctive word 'and', in one sub-clause, and limb (b) contains 'so far as the Vendors are aware…
- B5.2.2 is one warranty in two limbs joined by 'and', and the Agreed List of Issues treats it as knowledge-based. The Claimant's pleading did not treat limb (a) as free-standing in the Agreed List, and splitting the…

**I3 Does the Funding Indemnity preclude a warranty claim for the Clawback?** (in 4 of 10 runs)
- The Funding Indemnity was the parties' specific bargain for a clawback of Funding Agency money, and the Claimant cannot go round it. (1) Clause 7.1's 'without prejudice' preserves other remedies, but the parties…
- Clause 7.1's opening words and clause 6.7.2 preserve HEG's other remedies in principle. Neither answers the point that for the Clawback itself HEG has been paid in full by the Funding Indemnity. HEG has now claimed…
- The Defendants accept that clause 7.1 begins 'Without prejudice to any other rights or remedies', and that paragraph 4 of Schedule 5 contemplates a claim under both regimes. Their point is narrower. Paragraph 4 means…

**I2 Notification: were the warranty claims notified with sufficient particularity?** (in 2 of 10 runs)
- The Vendors press this point only for the five warranties that no notice named: B1.4, B2.1.2, B2.1.3, B2.2.2 and B2.5.2 (F27). We accept that B5.2.2 was notified, and the Claimant says it needs only one breach to…
- B1.4, B2.1.2, B2.1.3, B2.2.2 and B2.5.2 were not named in either notice and were first identified in the particulars of claim (F27). Para 1.2 requires 'details … of the nature of the claim'. A blanket reservation to add…

**I13 Counterclaim: are the Defendants entitled to repayment of the £783,325 paid under the Funding Indemnity?** (in 1 of 10 runs)
- A2 concedes that the counterclaim depends on I1 (F38). If the claims are deemed withdrawn, the position is as follows. First, the SPA does not provide for HEG to keep the £783,325. The SPA's own mechanism is that, once…

**I7 Purchaser's knowledge: did the Claimant have actual knowledge of the matters giving rise to the claims?** (in 1 of 10 runs)
- Para 12.1 is a limitation under Schedule 5 that is separate from clause 6.3's reference to 'matters Disclosed'. If both disclosure and actual knowledge are needed, para 12.1.1 adds nothing, because disclosure alone…

## What moves the result
Average result for Harbourside Education Group Ltd when each issue is won versus lost.
| Issue | If won | If lost | Swing | Runs (won/lost) |
|---|---|---|---|---|
| I4 Vendors' knowledge: were the Vendors aware of the matters making the knowledge-qualified warranties untrue? | GBP 6.20M | GBP 4.86M | GBP 1.34M | 4/6 |

Too few runs on one side to compare: I2 (9 won / 1 lost). With one or two runs on a side, the difference reflects whatever else happened in those runs, not the issue itself.

## Reliability checks
- **Referee:** 0 of 379 moves (0%) were struck before any decision-maker saw them.
- **Principles argued without a supplied authority:** 338. Add authorities to the matter folder to test them properly.
- **Party-swap check:** 10 runs checked. Swapping the labels changed 6 of 120 issue rulings (5%), spread over 2 issue(s), at most 5 time(s) on any one issue. An issue that flips is close on the record: read its share as soft.
- Agreement across runs is not confidence. Every run uses the same record, the same case theory and similar models, so runs can agree because they share the same blind spot. A unanimous result tells you the simulation is stable under the variations it drew, not that a real tribunal will decide that way.

## Method
Each run is an independent simulated proceeding under Commercial Court of England and Wales with its own draw of tribunal personas, document admissibility, witness performance and opposing-counsel style. Decision-makers see the parties only as "Party A" and "Party B", vote independently and never learn which party commissioned the analysis; their votes are combined in code under the forum's decision rule. Costs are allocated in code (loser pays) assuming 65% recovery of the winner's costs, a planning assumption rather than a sourced rate. Settlement figures come from the decision analysis, not from agents negotiating.

Decision-maker models: opus, sonnet. Model calls: 100. Model cost: $38.12. Every call is listed in ai_use_log.jsonl.
