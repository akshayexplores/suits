// German law pack. Summaries written from the consolidated statutes on gesetze-im-internet.de, read 6 Dec 2026.
// Points from case law are marked as such, with the decision named.
extension LawPacks {
    static let germanPacks: [LawPack] = [LawPack(
        id: "de-corporate-contract", title: "German law: managing directors, contract and civil procedure", country: "germany",
        summary: "Core provisions for a dispute with a GmbH managing director or a commercial contract under German law.",
        asOf: "6 December 2026", body: #"""
## § 43 GmbHG — Liability of managing directors
Managing directors must apply the care of a prudent businessperson. A director who breaches that duty is jointly and severally liable to the company for the loss (§ 43(1)-(2)). Payments in breach of capital maintenance (§ 30) create specific liability, and acting on a shareholder resolution is no defence where creditors need the money (§ 43(3)). Claims become time-barred after five years (§ 43(4)).
Case law: the company proves the loss and conduct that may be a breach; the director must then prove proper care, absence of fault, or that the loss would have happened anyway, by analogy to § 93(2) AktG (BGH, 4 Nov 2002, II ZR 224/00). The five years run from when the claim arises, regardless of the company's knowledge (BGH, 29 Sep 2008, II ZR 234/07).
Source: https://www.gesetze-im-internet.de/gmbhg/__43.html

## § 46 GmbHG — Matters for the shareholders (§ 46 Nr. 8 GmbHG)
The shareholders decide whether the company pursues damages claims against its managing directors and who represents the company in that lawsuit.
Case law: without the resolution the claim is unfounded, but the resolution can still be passed during the proceedings, even on appeal (OLG Naumburg, 29 Apr 2021, 2 U 91/20, as reported).
Source: https://www.gesetze-im-internet.de/gmbhg/__46.html

## § 35 GmbHG — Representation of the company
Managing directors represent the GmbH in and out of court; several directors act jointly unless the articles say otherwise.
Source: https://www.gesetze-im-internet.de/gmbhg/__35.html

## § 37 GmbHG — Limits on the authority to represent
Internally, managing directors must respect limits set by the articles or by shareholder resolutions, and exceeding them is a breach of duty. Externally the limits do not bind third parties, so the transaction usually binds the company.
Source: https://www.gesetze-im-internet.de/gmbhg/__37.html

## § 30 GmbHG and § 31 GmbHG — Capital maintenance and repayment of prohibited payments
Assets needed to cover the registered share capital must not be paid out to shareholders (§ 30 GmbHG). Payments made in breach must be repaid, with a ten-year limitation period, and directors at fault are liable to the shareholders who had to make good the shortfall (§ 31 GmbHG).
Source: https://www.gesetze-im-internet.de/gmbhg/__30.html ; https://www.gesetze-im-internet.de/gmbhg/__31.html

## § 93 AktG — Duty of care of management board members (applied to GmbH directors by analogy)
A director commits no breach where, in making a business decision, they could reasonably assume they were acting on adequate information for the company's benefit (the business judgment rule, § 93(1) sentence 2). The director bears the burden of proving proper care (§ 93(2) sentence 2).
Case law and commentary: the rule derives from BGHZ 135, 244 (ARAG/Garmenbeck) and is applied to GmbH managing directors although the GmbHG has no equivalent provision.
Source: https://www.gesetze-im-internet.de/aktg/__93.html

## § 280 BGB — Damages for breach of duty
A party that breaches a duty arising from an obligation, such as a contract, owes damages unless it is not responsible for the breach; fault is presumed. Damages for delay need default (§ 286 BGB); damages instead of performance need §§ 281-283 BGB.
Source: https://www.gesetze-im-internet.de/bgb/__280.html

## § 286 BGB and § 288 BGB — Default and default interest
A debtor is in default after a reminder once payment is due, or without one where the date is fixed by the calendar, and for invoices unpaid 30 days after receipt (§ 286 BGB). Default interest is 5 percentage points over the base rate, or 9 points between businesses on payment claims, plus a EUR 40 lump sum (§ 288 BGB).
Source: https://www.gesetze-im-internet.de/bgb/__286.html ; https://www.gesetze-im-internet.de/bgb/__288.html

## § 823 BGB with § 266 StGB — Tort liability for breach of a protective statute; criminal breach of trust
Breaching a statute that protects others creates liability in damages (§ 823(2) BGB). Criminal breach of trust (§ 266 StGB) covers misusing authority over another's assets, or breaching a duty to look after another's financial interests, and so causing loss. Tort liability reaches the director personally and runs on the regular limitation period.
Case law (partly verified): the BGH treats § 266 StGB as a protective statute for § 823(2) BGB and holds that a GmbH director owes a duty of care for the company's assets.
Source: https://www.gesetze-im-internet.de/bgb/__823.html ; https://www.gesetze-im-internet.de/stgb/__266.html

## § 826 BGB — Intentional damage contrary to public policy
Anyone who intentionally causes loss to another in a manner contrary to public policy must compensate it. Used against deliberate schemes, including against third parties who took part.
Source: https://www.gesetze-im-internet.de/bgb/__826.html

## § 812 BGB and § 818 BGB — Unjust enrichment
Whoever obtains something without legal basis at another's expense must give it back, with any benefits drawn from it, or its value if return is impossible (§ 812, § 818 BGB). A recipient no longer enriched is released, except once the claim is pending in court (§ 818(3)-(4) BGB). Used to recover misdirected funds from those who received them.
Source: https://www.gesetze-im-internet.de/bgb/__812.html ; https://www.gesetze-im-internet.de/bgb/__818.html

## § 195 BGB and § 199 BGB — Regular limitation period
The regular period is three years from the end of the year in which the claim arose and the creditor knew, or without gross negligence should have known, the facts and the debtor. Damages claims are barred in any event ten years after they arise or thirty years after the act. The five-year period in § 43(4) GmbHG does not use this knowledge-based start.
Source: https://www.gesetze-im-internet.de/bgb/__195.html ; https://www.gesetze-im-internet.de/bgb/__199.html

## § 204 BGB — Suspension of limitation by legal action
Limitation is suspended by filing suit, by applying for an attachment or injunction that is served in time, and by starting arbitration. Suspension ends six months after the proceedings end.
Source: https://www.gesetze-im-internet.de/bgb/__204.html

## § 249 BGB and § 252 BGB — Scope of damages and lost profit
Damages restore the position that would exist without the harmful event (§ 249 BGB) and include profit that could probably have been expected in the ordinary course of things (§ 252 BGB).
Source: https://www.gesetze-im-internet.de/bgb/__249.html ; https://www.gesetze-im-internet.de/bgb/__252.html

## § 254 BGB — Contributory fault
Liability is reduced to the extent the injured party's own fault contributed to the loss, including a failure to mitigate.
Source: https://www.gesetze-im-internet.de/bgb/__254.html

## § 286 ZPO — Free evaluation of evidence
The court decides by its free conviction, on the whole of the hearing and the evidence, whether an allegation is true, and gives reasons.
Case law: the required certainty is one useful for practical life that silences doubt without excluding it entirely (BGHZ 53, 245, the "Anastasia" decision). Mere probability is not enough.
Source: https://www.gesetze-im-internet.de/zpo/__286.html

## § 287 ZPO — Assessment of damage
Whether loss occurred and its amount may be estimated by the court, which decides at its discretion whether to take evidence. In claims under § 43 GmbHG the company may rely on this.
Source: https://www.gesetze-im-internet.de/zpo/__287.html

## § 138 ZPO — Duty to plead fully and truthfully
Parties must plead fully and truthfully and respond to the other side's facts. Facts not specifically disputed are deemed admitted; a party may not plead lack of knowledge about its own acts or perceptions.
Source: https://www.gesetze-im-internet.de/zpo/__138.html

## § 142 ZPO — Order to produce documents
The court may order a party or a third party to produce documents that a party has referred to.
Case law: no fishing; the requesting party must first have pleaded a coherent case (BGH, 26 Jun 2007, XI ZR 277/05).
Source: https://www.gesetze-im-internet.de/zpo/__142.html

## § 91 ZPO, § 92 ZPO and § 93 ZPO — Costs
The loser pays the necessary costs, including the winner's lawyer fees at statutory rates (§ 91 ZPO); fees agreed above the statutory scale are not recoverable (§ 3a RVG). Partial success splits the costs (§ 92 ZPO). A claimant pays all costs if the defendant gave no cause to sue and acknowledges the claim at once (§ 93 ZPO). There is no rule that penalises refusing a settlement offer.
Source: https://www.gesetze-im-internet.de/zpo/__91.html

## § 278 ZPO — Settlement and the conciliation hearing
The court must aim for an amicable settlement throughout. A conciliation hearing precedes the main hearing, the court may refer the parties to a conciliation judge, and a written settlement can be confirmed by court order. A court settlement cuts the court fee to a third.
Source: https://www.gesetze-im-internet.de/zpo/__278.html

## § 916 ZPO and § 917 ZPO — Attachment of assets (Arrest)
An attachment order secures a money claim where enforcement would otherwise be frustrated or seriously hindered. The claim and the ground need only be shown to be credible (§ 920 ZPO).
Source: https://www.gesetze-im-internet.de/zpo/__916.html ; https://www.gesetze-im-internet.de/zpo/__917.html

## § 935 ZPO and § 940 ZPO — Interim injunctions
An interim injunction protects a right against a change in the status quo (§ 935 ZPO) or regulates an interim state of affairs to avert substantial harm (§ 940 ZPO). The applicant must pay damages if the order was unjustified (§ 945 ZPO).
Source: https://www.gesetze-im-internet.de/zpo/__935.html ; https://www.gesetze-im-internet.de/zpo/__940.html

## § 1059 ZPO — Setting aside an arbitral award
The only recourse against an award, on exhaustive grounds, within three months of receipt, before the Higher Regional Court.
Source: https://www.gesetze-im-internet.de/zpo/__1059.html
"""#)]
}
