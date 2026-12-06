# Carlisle and others v Meridian Systems Ltd (back-test)

**Simulation output, not a prediction.** Stress test for Ian Carlisle, Dermot Quigley and Sir Peter Ashworth (the Sellers' Representatives) (claimant) · Commercial Court of England and Wales, CPR with PD 57AD and PD 57AC; Commercial Court Guide · 10 analysed runs (quick mode)

> Built from a published judgment for back-testing. No client data.

**Question:** Will the court order the Defendant to engage in the earn-out Dispute Resolution Procedure, and for which year or years?
**Success means:** A probability for each issue, separately for Year 1 and Year 2, with the main risks on election, estoppel and delay.

## Bottom line
- Value of continuing to the end for Ian Carlisle, Dermot Quigley and Sir Peter Ashworth (the Sellers' Representatives), after remaining costs: **−USD 683k** (risk-neutral average across runs).
- Walk-away point for Ian Carlisle, Dermot Quigley and Sir Peter Ashworth (the Sellers' Representatives): **−USD 683k**. The least Ian Carlisle, Dermot Quigley and Sir Peter Ashworth (the Sellers' Representatives) should accept to settle now.
- A settlement range exists between **−USD 683k** and **USD 177k** (net payment to the claimant).
- Net merits result for Ian Carlisle, Dermot Quigley and Sir Peter Ashworth (the Sellers' Representatives): worst case USD 0, likely USD 0, best case USD 0 (10th, 50th and 90th percentiles of runs).
- Weakest issues: **I6 Relief for Year 1: specific performance of the Schedule 10 Dispute Resolution Procedure and declarations** (won in 0% (0%–21%) of runs); **I5 If a Determination was (or must be treated as) validly served: was a valid, timely Dispute Notice served, and is the Defendant precluded from relying on its absence?** (won in 70% (44%–87%) of runs).
- Most frequent vulnerability: **No specific omitted Earnout Revenue identified** (in 100% of runs; fixable).

## Reading of the results
*Written by the model from the figures in this memo. Check it against the tables below.*

The client asked for a probability on each issue. I have not given one. These are 10 simulated runs, and the figures below are the shares of those runs that went each way. Read them as a guide to judgment, not as odds.

**What drives the result.** The case splits by year. On Year 2, the Sellers prevailed in all 10 runs on the threshold point: that Clause 20 applies, so neither Determination was validly served. They also prevailed in all 10 runs on both estoppel defences. They beat the election defence in 8 of 10 runs and obtained Year 2 relief in 8 of 10, despite the delay. On Year 1, they obtained relief in none of the 10 runs. The sticking points were these:
- The former solicitors conceded on 8 February 2017 that the Year 1 target had not been met.
- No objection notice was ever sent for Year 1.
- Our relief submissions drew no distinction between the two years.

Even the Year 2 win was partial in the reasoning. The court granted declarations and indicated a structured order, not unqualified specific performance. The money figures do not capture any of this. Because no claim carries a monetary amount, the net award is zero in every run. That is why the model shows the Sellers "not prevailing" at judgment and a loss of $1,283,250 including costs in every run. Do not read those figures as a loss on the merits.

**Where we are most exposed.** Three Year 2 issues are soft. Swapping the party labels changed the winner on election in 2 runs, on Year 2 relief in 2 runs and on the Dispute Notice fallback in 3 runs. On the fallback, the 7 of 10 share sits within a range that spans 50%, so the runs do not separate the sides.

- **Election.** This rests on the 21 December 2017 Dispute Notice treating the email as a Determination. The invalid-service point was raised only three days after Meridian attacked that Notice. We also accepted the presumption that a legally advised party knows its rights, and offered nothing to rebut it.
- **Delay.** Mr Carlisle's funding explanation is thin. It gives no dates, funders or refusals, and his own reference to concern about financial irregularities undercuts it. The unanswered letters of 2018 and 2020 and the 19-month gap after March 2022 add weight against us.
- **Utility.** We have never identified any specific omitted Earnout Revenue, against a shortfall of $69m against a $115m target.
- **Fallback.** If election were lost, the Year 2 Dispute Notice is exposed because it was not copied to the Purchaser's US solicitors, and we have no evidence of reliance on Meridian's informal practice.

**Settlement.** Measured in costs alone, continuing is worth −$683,250 to the Sellers. That is made up of $355,000 of remaining own costs and an expected −$328,250 of costs shifted to us. Meridian's equivalent figure is −$176,750, so on these numbers it should be willing to pay up to $176,750 to settle now. The model's bargaining range runs from −$683,250 to $176,750. The model puts no value on what the Year 2 procedure might recover, so those figures understate what the Sellers would give up by settling. In practice, a deal in which Meridian agrees to run a structured Year 2 procedure, with each side bearing its own costs, beats every simulated outcome in money terms. It would also avoid the costs exposure that a mixed result on Year 1 seems to carry.

**Recommended actions.**
1. **File a compliant supplementary witness statement from Mr Carlisle.** It should give a dated funding chronology (approaches, refusals, means), explain the gap from March 2022 to October 2023, and reconcile the financial-irregularities point.
2. **Split the relief submissions by year.** For Year 1, either confront the 2017 concession directly or narrow the relief to re-service of a compliant Determination with a fresh objection window. That would protect credibility on Year 2, where the case is strongest.
3. **Shore up election and utility with evidence.** Get evidence from the former solicitors on what they understood about Clause 20.1 at the time and on their reliance on Meridian's practice of serving by email. Also identify at least one specific contract, client or group entity said to have generated omitted Year 2 Earnout Revenue.


## Issue by issue
Share of runs in which Ian Carlisle, Dermot Quigley and Sir Peter Ashworth (the Sellers' Representatives) won each issue, with a 90% interval. Low interval width needs more runs, not more confidence.

| Issue | Kind | Won by us | Runs | Unanimous | Swap flips |
|---|---|---|---|---|---|
| I1 Do the Clause 20 notice provisions apply to the earn-out Determinations, so that neither the Year 1 nor the Year 2 Determination was validly served? | claim | 100% (79%–100%) | 10 | 100% | 0 |
| I2 Election: did the Claimants elect to treat the Determinations as valid? | defence | 80% (54%–93%) | 10 | 100% | 2 |
| I3 Estoppel (Year 1): are the Claimants estopped from relying on the invalidity of the Year 1 Determination? | defence | 100% (79%–100%) | 10 | 100% | 0 |
| I4 Estoppel (Year 2): are the Claimants estopped from relying on the invalidity of the Year 2 Determination? | defence | 100% (79%–100%) | 10 | 100% | 0 |
| I5 If a Determination was (or must be treated as) validly served: was a valid, timely Dispute Notice served, and is the Defendant precluded from relying on its absence? | defence | 70% (44%–87%) | 10 | 100% | 3 |
| I6 Relief for Year 1: specific performance of the Schedule 10 Dispute Resolution Procedure and declarations | claim | 0% (0%–21%) | 10 | 100% | 0 |
| I7 Relief for Year 2: specific performance of the Schedule 10 Dispute Resolution Procedure and declarations, despite delay | claim | 80% (54%–93%) | 10 | 100% | 2 |

- I1: Consistent across runs under the variations drawn; agreement across runs is not confidence.
- I2: The party-swap check changed the winner in 2 run(s): treat this as model sensitivity, not signal.
- I3: Consistent across runs under the variations drawn; agreement across runs is not confidence.
- I4: Consistent across runs under the variations drawn; agreement across runs is not confidence.
- I5: The party-swap check changed the winner in 3 run(s): treat this as model sensitivity, not signal. The 90% interval spans 50%: the runs do not separate the sides on this issue.
- I6: Consistent across runs under the variations drawn; agreement across runs is not confidence.
- I7: The party-swap check changed the winner in 2 run(s): treat this as model sensitivity, not signal.

## Stage by stage
| Stage | Reached | Survived | Share | Cumulative | Related real-world rate |
|---|---|---|---|---|---|
| Matter set-up, case theory and pre-action letters | 10 | 10 | 100% (79%–100%) | 100% |  |
| Claim form, particulars of claim, defence and reply | 10 | 10 | 100% (79%–100%) | 100% |  |
| Strike-out, summary judgment and jurisdiction | 10 | 10 | 100% (79%–100%) | 100% |  |
| Judgment | 10 | 0 | 0% (0%–21%) | 0% |  |

- Our case did not end adversely in this phase.
- Our case was not ended by an application the other side moved.
- We prevailed on the merits: a net award in our favour.

## Money
Net result for Ian Carlisle, Dermot Quigley and Sir Peter Ashworth (the Sellers' Representatives) across runs (positive = paid to Ian Carlisle, Dermot Quigley and Sir Peter Ashworth (the Sellers' Representatives)).

| | Worst (P10) | Likely (P50) | Best (P90) | Mean | Positive in |
|---|---|---|---|---|---|
| Merits only | USD 0 | USD 0 | USD 0 | USD 0 | 0% |
| Including costs | −USD 1.28M | −USD 1.28M | −USD 1.28M | −USD 1.28M | 0% |

Net monetary result for Ian Carlisle, Dermot Quigley and Sir Peter Ashworth (the Sellers' Representatives) across runs (positive = paid to us). Percentiles are nearest-rank: best = 90th, likely = median, worst = 10th. Runs that ended early count with their actual result. "Including costs" adds costs shifted to us and subtracts our own costs in the run.

## Decision tree
Branch shares are frequencies across runs (90% interval); values are average merits results for Ian Carlisle, Dermot Quigley and Sir Peter Ashworth (the Sellers' Representatives) on that path.
```
Start → USD 0 · 10 runs
```
Hurdle tree built from the runs: branch probabilities are observed frequencies on each path (90% Wilson ranges), leaf payoffs are the mean merits result of the runs on that path, from Ian Carlisle, Dermot Quigley and Sir Peter Ashworth (the Sellers' Representatives)'s side. Costs are excluded. No claim or counterclaim has a monetary amount, so the tree has no liability levels. A variable with only one observed outcome on a path is collapsed.

## Settlement
| Party | Expected merits result | Costs shifted | Remaining own costs | Value of continuing | Walk-away point |
|---|---|---|---|---|---|
| Ian Carlisle, Dermot Quigley and Sir Peter Ashworth (the Sellers' Representatives) (us) | USD 0 | −USD 328k | USD 355k | −USD 683k | −USD 683k |
| Meridian Systems Ltd | USD 0 | USD 328k | USD 505k | −USD 177k | USD 177k |

Risk-neutral values. EV of continuing = expected net award + expected costs shifted − own cost to completion (budget, plus half the tribunal and institution fees). Sunk costs are ignored. Remaining cost is charged in full even for runs that end early, so values are conservative. No allowance for risk appetite, interest, delay or enforcement risk. After-gate values condition on the runs with that gate result.

## Vulnerabilities
| # | Weakness | Issue | In runs | Changed the ruling | Severity | Fix |
|---|---|---|---|---|---|---|
| 1 | **No specific omitted Earnout Revenue identified**: The Claimants have never identified a client, contract or entity that generated omitted Earnout Revenue (F28; DOC-07 ¶24, ¶38, ¶41). Each lead was answered and then dropped: Quayside (DOC-02 ¶14), the merger partner (DOC-03 ¶4-5, ¶18-19), and the 2020 email (DOC-04 ¶2-4). The gap to target is large: $69m against $115m (DOC-03 ¶8). The judge treated this as going to utility and called Year 2 a close call. | I7 | 100% | 30% | High | Put in evidence identifying at least one specific contract, client or group entity from the other Sellers' reports referred to in DOC-04 ¶2, supported by market or public-filing material, to show the procedure would serve a real purpose. |
| 2 | **Express concession that the Year 1 target was not met**: The former solicitors wrote on 8 February 2017 that "[i]t is not disputed that the Year 1 Revenue Target has not been met" (DOC-02 ¶7; F08). They ran a fraud case instead, which has since been dropped (DOC-02 ¶8-10). The judge relied on this concession when refusing Year 1 specific performance. The Claimants' submissions on the Year 1 representation (DOC-05 ¶15-16) did not deal with it directly. The red team flagged it as making Year 1 relief pointless. | I6 | 100% | 90% | High | Lead evidence and submissions explaining the concession: it was made before the Claimants knew of the Quayside FinServ issue (DOC-02 ¶12), and it was a statement about the target, not a waiver of the calculation. Show that the 23 May 2017 letter in substance withdrew it. Alternatively, abandon Year 1 specific performance and keep the declaration, to protect credibility on Year 2. |
| 3 | **The funding explanation for nearly six years' delay is thin and undermined by our own witness**: Mr Carlisle gives no dates, funders, refusals or details of the Claimants' means (DOC-08 ¶3-4). He also says proceedings had been considered (DOC-08 ¶2) and gives a separate reason, concern about financial irregularities (DOC-08 ¶5). Letters that cost nothing went unanswered (DOC-03 ¶19, DOC-04 ¶4), and document preservation was requested only in March 2022 (DOC-04 ¶6). The judge called the evidence thin and ruled for us on I7 only because Meridian did not rebut it. | I7 | 80% | 38% | High | File supplementary evidence giving a chronology of funding efforts (approaches, refusals, dates), the Claimants' means, and why no holding letters or preservation requests were sent earlier. Reconcile DOC-08 ¶2 and ¶5 with the funding explanation. |
| 4 | **No objection notice was ever sent for Year 1**: No notice of objection under Sch 10 para 2.1 was sent in response to the 29 November 2016 email (F07; DOC-02 ¶6). The judge held that the Dispute Resolution Procedure is triggered by such a notice (DOC-01 ¶12, ¶13), and that the 23 May 2017 queries were not an objection (F09; DOC-02 ¶11). This was central to refusing specific performance for Year 1. The Claimants conceded in A6 that Year 1 is the harder year. | I6 | 70% | 100% | High | This cannot be cured on the facts. A rehearing or appeal could argue that the Claimants' right is to valid service and a fresh objection window, which needs no prior objection notice. Narrow the Year 1 relief to an order that Meridian re-serve a compliant Determination, followed by a fresh 20 Business Day window, instead of an order to run the full procedure. |
| 5 | **Relief submissions did not separate Year 1 from Year 2**: The Claimants' relief submissions expressly drew no distinction between Year 1 and Year 2 (DOC-05 ¶44). Meridian (A14) and the judge relied on this when refusing Year 1 relief. The Year 1 position, with no objection, a concession and a longer delay, was left without a tailored answer. | I6 | 60% | 100% | High | Make separate, year-specific discretion submissions. For Year 1, either seek narrower relief (re-service, or a declaration only) or explain the delay and lack of prejudice specifically for Year 1, including the February 2017 litigation hold. |
| 6 | **Clause 17.2 does not answer an election or estoppel case based on positive acts**: Clause 17.2 covers 'failure to exercise or delay in exercising' a right (DOC-01 ¶20). The Claimants accepted that it bars Meridian's case only to the extent that case rests on omissions (DOC-05 ¶14, ¶23). Meridian relied on positive acts: the letters and the Dispute Notice (DOC-06 ¶32-33; A14). The tribunal left the point open, so Clause 17.2 gives no secure protection. | I2 | 40% | 50% | High | Treat Clause 17.2 only as a supporting point. Rest the defence on the absence of an unequivocal representation and of reliance. |
| 7 | **The fallback waiver/estoppel case against Meridian has no evidence of reliance**: The judge found that Mr Haddad's bare acknowledgment (DOC-03 ¶14; F16) was not an unequivocal representation and that the Claimants proved no reliance on it (DOC-05 ¶26 only asks the court to infer reliance). If the Claimants lose I2-I4 on appeal, the Year 2 Notice would fail for not being copied to the Purchaser's US solicitors (F15). | I5 | 40% | 50% | High | Serve evidence from the former solicitors about relying on Meridian's informal practice of sending Determinations by email. Develop the argument that compliance with Clause 20.1 was not a condition precedent. |
| 8 | **Claimants accepted the presumption of legal knowledge but offered no evidence to rebut it**: DOC-05 ¶8 accepts the rebuttable presumption that a legally advised party with the facts knows its rights. Yet DOC-05 ¶11 argues only that there is 'no evidence' of knowledge, and Mr Carlisle's statement (DOC-08) is silent on the point. Mr Carlisle negotiated the SPA (DOC-06 ¶23). The tribunal treated knowledge as established (A10), so the Claimants' case on election depended entirely on the absence of an unequivocal communication. | I2 | 40% | 50% | High | Serve evidence (without waiving privilege) that the sellers and their former solicitors did not appreciate the Clause 20.1 point until January 2018. Alternatively, stop running the knowledge argument and concentrate on the lack of an unequivocal communication. |
| 9 | **Invalid-service point first raised three days after Meridian attacked the Dispute Notice**: The Dispute Notice expressly invoked para 2.1 against 'the determination' (DOC-03 ¶10). Validity was raised only on 26 Jan 2018, after Meridian's 23 Jan letter (DOC-03 ¶15-¶16; F17, F18), so it can be portrayed as a tactical answer made after an election had already occurred (DOC-06 ¶26). The Claimants accept the presumption of knowledge from legal advice (DOC-05 ¶8) and offer no evidence to rebut it. The tribunal accepted the 'objection in the alternative' analysis, but that analysis was not fully developed in the Claimants' own submissions. | I2 | 40% | 50% | High | Develop the argument that a protective objection is not a course mutually exclusive with insisting on compliant service. Adduce evidence from the former solicitors or the Claimants on what they understood about the application of Clause 20.1 at the time. |
| 10 | **No Year 1-specific explanation for delay; relief submissions did not separate the two years**: The relief submissions did not distinguish Year 1 from Year 2 (DOC-05 ¶44). A6 tried to fill the gap only at the hearing. Proceedings were issued more than seven years after the Year 1 email (F05, F24). The judge found that no delay explanation specific to Year 1 had been given. | I6 | 40% | 100% | High | Serve written submissions and evidence that deal with Year 1 delay, prejudice and utility separately. Explain the Year 1 silence between July 2017 and March 2022, not just the general lack of funding. |
| 11 | **Funding explanation for delay not in evidence: Carlisle statement excluded and too general**: The judge treated Mr Carlisle's witness statement as excluded (DOC-08). The funding explanation (F25) therefore rested only on submissions (DOC-05 ¶34). The delay was treated as largely unexplained, on Year 1 (contributing to the refusal) and on Year 2 (weighed against the Claimants). Even if admitted, the statement is general. It gives no dates, does not explain the 19 months from March 2022 to October 2023 (DOC-04 ¶5-7), and offers an alternative reason, concern about financial irregularities (DOC-08 ¶5). Meridian disputes the point (DOC-07 ¶39). | I7 | 20% | 50% | High | Serve a properly compliant witness statement (the record does not say why DOC-08 was excluded), with a dated chronology: when funding was sought, from whom, refusals, the cost of the former solicitors' correspondence, and when the fee-funding offer was obtained. Explain the March 2022 to October 2023 gap and reconcile the financial-irregularities point. Exhibit the documents. |
| 12 | **The 'nothing to respond to' answer on mutually exclusive courses was held to assume its own conclusion**: A2 argued that a non-compliant Determination was a nullity, so no choice had to be made (DOC-05 ¶10). The judge accepted A10: the recipient of a notice that starts a short, finally binding 20 Business Day period (DOC-01 ¶12, ¶18) must decide whether to treat it as effective. The red team flagged this before the hearing and the argument was not strengthened. | I2 | 10% | 100% | High | Engage with the deadline-and-finality structure directly. Argue that a Determination which was never served starts no clock, so the Sellers lose nothing by engaging informally, and engaging is not a forsaking of anything. Also argue that Meridian's own position that Clause 20 did not apply (DOC-07 ¶9) shows neither side saw an either/or choice at the time. |

## The other side's playbook
Arguments by Meridian Systems Ltd that the analyst or the tribunal rated strongest, by issue.

**I2 Election: did the Claimants elect to treat the Determinations as valid?** (in 10 of 10 runs)
- A2 says no choice arose because no valid Determination existed. That argument assumes its own conclusion. On the premise that Clause 20 applies, the Claimants received a Determination in a defective form and had two…
- A2 says the Claimants had no choice to make because an invalid Determination gave them 'nothing to accept or reject'. That argument assumes the answer to the question the election issue poses. On the Claimants' own…
- On the Claimants' own case, the Determinations were defective and invalid for non-compliance with Clause 20.1. The Claimants then faced two mutually exclusive courses. They could reject the email-only Determinations and…

**I6 Relief for Year 1: specific performance of the Schedule 10 Dispute Resolution Procedure and declarations** (in 10 of 10 runs)
- A6 accepts that Year 1 is the harder year for the Claimants (F07, F08), and Meridian agrees. The Claimants never sent an objection notice for Year 1. Without one there is no Dispute Resolution Procedure to be enforced…
- A6 concedes Year 1 is the harder year, and that is right. The Claimants send no objection notice for Year 1 (F07). The Claimants' reply that the 20 Business Day period never began, because there was no valid…
- A6 admits that Year 1 is the weaker limb and that the Year 1 position is exposed to the 8 February 2017 letter (F08) and the April to July 2017 correspondence (F09). The Claimants never sent an objection notice for Year…

**I7 Relief for Year 2: specific performance of the Schedule 10 Dispute Resolution Procedure and declarations, despite delay** (in 10 of 10 runs)
- A7 accepts long silences after 15 March 2018 and 4 March 2020 (F19, F22) and relies on lack of funds (F25). That explanation does not carry the weight A7 puts on it. Mr Carlisle gives it in general terms (DOC-08 ¶3-¶4…
- A7 treats funding as a complete answer to delay, and it is not. (1) Delay (I7.E1): the Letter of Claim was sent almost six years after the Year 2 Determination and issue followed on 22 December 2023 (F24). After the…
- A7 treats Year 2 as the stronger limb for the Claimants. Even so, relief should be refused. The Letter of Claim came almost six years after the Year 2 Determination and five years after the parties last exchanged…

**I4 Estoppel (Year 2): are the Claimants estopped from relying on the invalidity of the Year 2 Determination?** (in 8 of 10 runs)
- On Year 2 Meridian runs a shorter case. The Dispute Notice stated that it was given under para 2.1 of Sch 10 and disputed 'the relevant amount' (DOC-03 ¶10; F14). It asked for a full calculation within ten business…
- A4 calls Year 2 the Claimants' strongest limb, but the Claimants' own case undermines it. The Dispute Notice was served on 21 December 2017 under para 2.1 of Schedule 10 and stated that the Claimants dispute 'the…
- Year 2 is the weaker route on estoppel, and Meridian's main Year 2 case is I5. As a fallback, the Dispute Notice was a positive act. It was served 'under paragraph 2.1 of Schedule 10' and disputed Meridian's…

**I5 If a Determination was (or must be treated as) validly served: was a valid, timely Dispute Notice served, and is the Defendant precluded from relying on its absence?** (in 8 of 10 runs)
- A5 should be rejected, for four reasons. (1) A5 is pleaded only in the alternative. By their own submissions it arises only if Meridian establishes reliance on waiver or estoppel, and that reliance is then said to be…
- Year 1: the Claimants sent no objection (F07). On the contract's own terms the Year 1 amount became final and binding where the Sellers' Representatives failed 'to deliver notice of objection within the time period…
- I5, in the event that a Determination is treated as validly served. For Year 1 we agree with A6: no objection was sent (F07), and the answer lies in I6. Where the Determination stands, para 2.1 makes it 'final…

**I3 Estoppel (Year 1): are the Claimants estopped from relying on the invalidity of the Year 1 Determination?** (in 5 of 10 runs)
- This is the fallback if Clause 20 applies. It is strongest for Year 1. The Claimants had solicitors and knew of the Determination and its content. Within about ten weeks their solicitors wrote that '[i]t is not disputed…
- A3 calls the 8 February 2017 statement 'a statement about the outcome', but the outcome was the Determination. The Year 1 Determination put Year 1 Revenue at $64m against an $80m target (DOC-02 ¶4). The Claimants…
- Year 1 is where the Claimants are weakest, and A3 concedes that. A3 accepts that Year 1 is 'the harder one' for the Claimants. The sequence is not in dispute. The 29 November 2016 email was sent to the Claimants (F05…

**I1 Do the Clause 20 notice provisions apply to the earn-out Determinations, so that neither the Year 1 nor the Year 2 Determination was validly served?** (in 2 of 10 runs)
- Clause 20.1 does not apply to Determinations. (1) Paragraph 2.1 of Schedule 10 requires Meridian only to 'prepare and submit' its determination. It imposes no form. The Claimants' objection, by contrast, must be…
- Meridian's first and cleanest point is construction. Para 2.1 of Schedule 10 requires Meridian only to 'prepare and submit' its determination. It says nothing about form or method. The same paragraph requires the…

## What moves the result
Average result for Ian Carlisle, Dermot Quigley and Sir Peter Ashworth (the Sellers' Representatives) when each issue is won versus lost.
| Issue | If won | If lost | Swing | Runs (won/lost) |
|---|---|---|---|---|
| I2 Election: did the Claimants elect to treat the Determinations as valid? | USD 0 | USD 0 | USD 0 | 8/2 |
| I5 If a Determination was (or must be treated as) validly served: was a valid, timely Dispute Notice served, and is the Defendant precluded from relying on its absence? | USD 0 | USD 0 | USD 0 | 7/3 |
| I7 Relief for Year 2: specific performance of the Schedule 10 Dispute Resolution Procedure and declarations, despite delay | USD 0 | USD 0 | USD 0 | 8/2 |

## Reliability checks
- **Referee:** 1 of 232 moves (0%) were struck before any decision-maker saw them: 1 reliance on an excluded document.
- **Principles argued without a supplied authority:** 335. Add authorities to the matter folder to test them properly.
- **Party-swap check:** 10 runs checked. Swapping the labels changed 7 of 70 issue rulings (10%), spread over 3 issue(s), at most 3 time(s) on any one issue. An issue that flips is close on the record: read its share as soft.
- Agreement across runs is not confidence. Every run uses the same record, the same case theory and similar models, so runs can agree because they share the same blind spot. A unanimous result tells you the simulation is stable under the variations it drew, not that a real tribunal will decide that way.
- ⚠︎ No issue has a monetary amount.

## Method
Each run is an independent simulated proceeding under Commercial Court of England and Wales with its own draw of tribunal personas, document admissibility, witness performance and opposing-counsel style. Decision-makers see the parties only as "Party A" and "Party B", vote independently and never learn which party commissioned the analysis; their votes are combined in code under the forum's decision rule. Costs are allocated in code (loser pays) assuming 65% recovery of the winner's costs, a planning assumption rather than a sourced rate. Settlement figures come from the decision analysis, not from agents negotiating.

Decision-maker models: opus, sonnet. Model calls: 100. Model cost: $18.44. Every call is listed in ai_use_log.jsonl.
