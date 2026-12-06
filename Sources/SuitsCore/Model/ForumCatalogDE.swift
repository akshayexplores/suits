import Foundation

// German forums. Sources: ZPO, GVG, GKG and RVG as consolidated on gesetze-im-internet.de; DIS Arbitration Rules 2018;
// Destatis, Statistischer Bericht Zivilgerichte 2025 (EVAS 24231, published 5 Aug 2026); DIS Statistics 2024.
// Researched 6 Dec 2026.
extension ForumCatalog {
    static let germanStandard = "the full conviction of the court (§ 286 ZPO): a degree of certainty useful for practical life that silences doubt without excluding it entirely. Being merely more likely than not is not enough. Whether loss occurred, and how much, the court may estimate (§ 287 ZPO)"

    public static let deRegionalCourt = ForumProfile(
        id: "de-lg", name: "German regional court (Landgericht): civil or commercial chamber", rulesVersion: "ZPO and GVG",
        phases: [
            PhaseSpec(phase: .setup, enabled: true,
                      label: "Preparation: demand letter, evidence preservation and, for a claim against a managing director, the shareholders' resolution (§ 46 Nr. 8 GmbHG)",
                      applications: [], test: ""),
            PhaseSpec(phase: .pleadings, enabled: true, label: "Statement of claim (Klageschrift), defence (Klageerwiderung) and reply",
                      applications: ["counterclaim", "plea of limitation", "request for the commercial chamber (§ 96 GVG)"],
                      test: "Each party must plead fully and truthfully; facts not specifically disputed are deemed admitted (§ 138 ZPO)"),
            PhaseSpec(phase: .caseManagement, enabled: true,
                      label: "Choice of procedure: early first hearing or written preliminary procedure (§§ 272, 275, 276 ZPO)",
                      applications: ["transfer to the commercial chamber (§ 98 GVG)", "referral to the full chamber (§ 348(3) ZPO)", "extension of time"],
                      test: "The court must discuss the facts and law with the parties and warn them before deciding on a point they overlooked (§ 139 ZPO)"),
            PhaseSpec(phase: .earlyDisposal, enabled: true, label: "Default, admissibility objections and urgent interim relief",
                      applications: ["default judgment (§ 331 ZPO)", "admissibility or jurisdiction objection, including the arbitration defence (§ 1032 ZPO)",
                                     "attachment of assets (Arrest, §§ 916-917 ZPO)", "interim injunction (§§ 935, 940 ZPO)",
                                     "documents-only proceedings (Urkundenprozess, § 592 ZPO)"],
                      test: "Attachment needs the claim and the risk to enforcement shown to be credible (§ 920(2) ZPO). There is no general summary judgment"),
            PhaseSpec(phase: .evidence, enabled: true,
                      label: "Court-led taking of evidence: an evidence order on disputed facts, witnesses questioned first by the judge, court-appointed experts. No common-law disclosure",
                      applications: ["offer of witness evidence (§ 373 ZPO)", "order to produce a document a party referred to (§ 142 ZPO)",
                                     "court-appointed expert (§§ 402 ff. ZPO)", "examination of the opposing party (§ 445 ZPO)"],
                      test: "Evidence is taken only on disputed, relevant facts (§§ 358-359 ZPO). A § 142 order needs a coherent pleaded case: no fishing. A party's own expert report is a submission, not evidence"),
            PhaseSpec(phase: .lateGates, enabled: true, label: "Late submissions and judgment on liability first",
                      applications: ["exclusion of late submissions (§ 296 ZPO)", "judgment on liability only (Grundurteil, § 304 ZPO)"],
                      test: "A late submission is admitted only if it does not delay the case or the delay is excused (§ 296(1) ZPO)"),
            PhaseSpec(phase: .hearing, enabled: true,
                      label: "Conciliation hearing (Güteverhandlung, § 278 ZPO), then the main hearing (Haupttermin, § 279 ZPO). The judge questions witnesses first; counsel may then put questions (§ 397 ZPO)",
                      applications: ["court settlement proposal (§ 278(6) ZPO)", "referral to a conciliation judge (Güterichter, § 278(5) ZPO)"], test: ""),
            PhaseSpec(phase: .decision, enabled: true, label: "Judgment (Urteil)", applications: [], test: germanStandard),
            PhaseSpec(phase: .postDecision, enabled: true, label: "Costs, appeal (Berufung) to the Higher Regional Court and enforcement",
                      applications: ["cost assessment (§§ 103-104 ZPO)", "appeal (Berufung, §§ 511 ff. ZPO)"],
                      test: "The loser pays the costs at statutory rates (§§ 91-92 ZPO). The appeal court is bound by the first-instance findings unless there are concrete doubts (§ 529 ZPO)"),
        ],
        decisionRule: .majorityPresidentCasting, costsRule: .loserPays, offerTypes: [.withoutPrejudice, .open], scrutiny: false,
        appealNote: "Berufung (fact and law, limited) to the Higher Regional Court (OLG), then Revision (law only, with leave) to the Federal Court of Justice (BGH)",
        baseRates: [
            BaseRate(key: "ended_without_contested_award", label: "Regional court first-instance cases ending without a contested judgment",
                     value: 1 - 0.272, unit: "share",
                     source: "Destatis, Statistischer Bericht Zivilgerichte 2025, table 24231-11 (85,800 contested judgments of 315,614 disposals)", asOf: "2025"),
            BaseRate(key: "ended_by_court_settlement", label: "Regional court first-instance cases ending in a court settlement",
                     value: 0.255, unit: "share", source: "Destatis, Statistischer Bericht Zivilgerichte 2025, table 24231-11 (80,381 of 315,614)", asOf: "2025"),
            BaseRate(key: "months_to_final_award", label: "Average months to a contested judgment (regional court, first instance)",
                     value: 17.7, unit: "months", source: "Destatis, Statistischer Bericht Zivilgerichte 2025, table 24231-12", asOf: "2025"),
            BaseRate(key: "months_all_cases", label: "Average months to the end of a case, however it ends (regional court, first instance)",
                     value: 12.1, unit: "months", source: "Destatis, Statistischer Bericht Zivilgerichte 2025, table 24231-12", asOf: "2025"),
        ]).with {
            $0.country = "germany"
            $0.judgeTradition = "civil_law"
            $0.standardOfProof = germanStandard
            $0.costRecovery = 0.3
            $0.costsNote = "The loser pays, but only at statutory rates: court fees plus the winner's lawyer fees on the official scale (§ 91 ZPO, § 3a RVG). Hourly fees above the scale are never recovered; on a EUR 1M claim the scale fee for the winner's first-instance lawyer is about EUR 13,800. If the case ends in a court settlement, the court fee falls to a third. Suits assumes 30% of actual spend is recovered, a planning assumption you can change under Money and offers."
            $0.courtPanel = [PanelMember("presiding judge", "career_judge"), PanelMember("lay commercial judge", "industry_expert"),
                             PanelMember("lay commercial judge", "industry_expert")]
            $0.plainSummary = "A German state court. Claims over EUR 10,000 start at a regional court (Landgericht). A single professional judge usually decides; company and commercial disputes can go to a commercial chamber (Kammer für Handelssachen) of one judge and two business people with equal votes, if the claimant asks for it. The judge runs the case: they question the witnesses, appoint the experts and push for settlement (about a quarter of cases end in a court settlement). The judge must be personally convinced, which is a higher bar than \"more likely than not\". The loser pays costs, but only at official rates, so hourly legal fees are mostly not recovered. A company suing its own managing director first needs a shareholders' resolution."
        }

    public static let dis2018 = ForumProfile(
        id: "dis-2018", name: "German Arbitration Institute (DIS)", rulesVersion: "DIS Arbitration Rules 2018; ZPO §§ 1025-1066",
        phases: [
            PhaseSpec(phase: .setup, enabled: true, label: "Pre-arbitration steps: optional DIS dispute manager; any shareholders' resolution needed to sue a managing director",
                      applications: [], test: ""),
            PhaseSpec(phase: .pleadings, enabled: true, label: "Request for Arbitration filed with the DIS, and Answer within 45 days (DIS Rules Arts. 5-7)",
                      applications: ["counterclaim", "extension of time"], test: ""),
            PhaseSpec(phase: .caseManagement, enabled: true,
                      label: "Tribunal constitution (three arbitrators by default, all appointed by the DIS) and case management conference within about 21 days (Art. 27)",
                      applications: ["request for a sole arbitrator (Art. 10)", "challenge to an arbitrator (Art. 15)", "procedural timetable", "expedited proceedings (Annex 4)"],
                      test: "Efficiency measures in Annex 3 must be discussed; equal treatment and the right to be heard (Art. 21)"),
            PhaseSpec(phase: .earlyDisposal, enabled: true, label: "Jurisdiction objections and interim measures",
                      applications: ["jurisdiction objection (§ 1040 ZPO)", "interim or conservatory measures (Art. 25)", "court interim relief (§ 1033 ZPO)"],
                      test: "No summary-disposal or emergency-arbitrator procedure in the DIS Rules. Interim measures may require security; ex parte only exceptionally"),
            PhaseSpec(phase: .evidence, enabled: true, label: "Establishing the facts: written submissions, witness statements, document production and experts (Art. 28)",
                      applications: ["document production request", "tribunal-appointed expert (Art. 28.3)", "exclusion of evidence"],
                      test: "The tribunal must establish the relevant and material facts and may order a party to produce documents (Art. 28)"),
            PhaseSpec(phase: .lateGates, enabled: false, label: "No separate late dispositive gate", applications: [], test: ""),
            PhaseSpec(phase: .hearing, enabled: true, label: "Oral hearing (Art. 29), with the tribunal encouraging settlement unless a party objects (Art. 26)",
                      applications: ["preliminary non-binding assessment (Annex 3, with consent)"], test: ""),
            PhaseSpec(phase: .decision, enabled: true, label: "Award by majority; with no majority the president decides (DIS Rules)",
                      applications: [], test: "The DIS Rules set no standard of proof; a German-seated tribunal evaluates evidence freely (§ 1042(4) ZPO)"),
            PhaseSpec(phase: .postDecision, enabled: true, label: "Costs decision in the award (Art. 33); set-aside at the Higher Regional Court within 3 months (§ 1059 ZPO)",
                      applications: ["costs submissions", "set-aside application"], test: "Exhaustive set-aside grounds only; no appeal on the merits"),
        ],
        decisionRule: .majorityPresidentCasting, costsRule: .tribunalDiscretion, offerTypes: [.withoutPrejudice, .open], scrutiny: false,
        appealNote: "No appeal on the merits; set-aside at the Higher Regional Court on narrow grounds (§ 1059 ZPO), then a legal complaint to the BGH",
        baseRates: []).with {
            $0.country = "germany"
            $0.costsNote = "The tribunal allocates costs at its discretion, considering the outcome and how efficiently each side conducted the case (DIS Rules Art. 33). Reasonable legal fees are recoverable, without the statutory cap that applies in German courts."
            $0.plainSummary = "Private arbitration run by the German Arbitration Institute, used when a contract has a DIS arbitration clause. Usually three arbitrators decide in private, in German or English; the tribunal is expected to encourage settlement unless a side objects. The award is final, with no appeal on the merits, and can be enforced abroad under the New York Convention. Reasonable legal fees can be recovered from the loser."
        }
}
