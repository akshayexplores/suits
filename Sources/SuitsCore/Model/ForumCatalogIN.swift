import Foundation

// Indian forums. Sources: Commercial Courts Act 2015 and the CPC as amended by its Schedule; Arbitration and Conciliation
// Act 1996 (as amended 2015, 2019, 2021); MCIA Rules 2025 (3rd edition); India Code consolidated texts read 6 Dec 2026.
// Base rates: Delhi High Court monthly commercial-division statistics (CCA s.17); EAC-PM Working Paper 25/2023;
// MCIA Annual Report 2025. Researched 6 Dec 2026.
extension ForumCatalog {
    static let indianStandard = "the preponderance of probabilities: a fact is proved when the court believes it exists, or thinks it so probable that a prudent person would act on that belief (Bharatiya Sakshya Adhiniyam, 2023, s.2(1)(j) and s.104; Govt of Goa v Maria Julieta D'Souza, 2024 INSC 88)"

    public static let inCommercialCourt = ForumProfile(
        id: "in-commercial", name: "Indian commercial court (Commercial Division of a High Court, or district Commercial Court)",
        rulesVersion: "Commercial Courts Act, 2015 and the CPC as amended for commercial disputes",
        phases: [
            PhaseSpec(phase: .setup, enabled: true,
                      label: "Legal notice, then mandatory pre-institution mediation at the legal services authority: 3 months, plus 2 by consent, unless urgent interim relief is sought (CCA s.12A)",
                      applications: ["skip mediation because urgent interim relief is needed"],
                      test: "The plaint, documents and facts must show a genuine need for urgent interim relief, judged as a whole from the plaintiff's side; it must not be a disguise to avoid mediation (Yamini Manohar v T.K.D. Keerthi, SC 2023). A suit filed without mediation and without that need is rejected (Patil Automation, SC 2022)"),
            PhaseSpec(phase: .pleadings, enabled: true,
                      label: "Plaint with Statement of Truth and full document disclosure; written statement within 30 days, never later than 120 days from service of summons",
                      applications: ["counterclaim", "leave to file the written statement late (with costs)", "leave to rely on a document not disclosed earlier",
                                     "summary suit for a debt on a written contract (Order XXXVII)"],
                      test: "Denials must be specific, with reasons, or the allegation is deemed admitted (Order VIII rr.3A, 5). After 120 days the right to file a defence is lost (Order VIII r.1). A document not disclosed with the pleading needs reasonable cause (Order XI r.1)"),
            PhaseSpec(phase: .caseManagement, enabled: true,
                      label: "Inspection, admission or denial of documents, then the first case management hearing within 4 weeks; arguments must close within 6 months of it (Order XV-A)",
                      applications: ["inspection and production directions", "costs budget", "preliminary issue of jurisdiction or a statutory bar (Order XIV r.2)"],
                      test: "The court sets a binding timetable; for non-compliance it may order costs, close a step, or decide the suit against the defaulting party (Order XV-A r.8)"),
            PhaseSpec(phase: .earlyDisposal, enabled: true, label: "Summary judgment, rejection of plaint, injunctions and attachment",
                      applications: ["summary judgment (Order XIII-A)", "rejection of plaint (Order VII r.11)", "temporary injunction (Order XXXIX rr.1-3)",
                                     "attachment before judgment (Order XXXVIII r.5)", "reference to arbitration (A&C Act s.8)", "judgment on admissions (Order XII r.6)"],
                      test: "Summary judgment: no real prospect of succeeding or defending, and no other compelling reason for oral evidence; only before issues are framed. Injunction: prima facie case, irreparable harm and balance of convenience. Attachment: the defendant, intending to obstruct or delay execution, is about to dispose of or remove property. Rejection of plaint is judged on the plaint alone (Saleem Bhai, SC 2002)"),
            PhaseSpec(phase: .evidence, enabled: true,
                      label: "Evidence: disclosure under Order XI, examination-in-chief by affidavit, cross-examination before the court or a commissioner it appoints",
                      applications: ["interrogatories (with leave)", "notice to produce", "additional witness affidavit (with leave)", "local commissioner to record evidence"],
                      test: "A party that refuses to produce a document faces an adverse inference (Order XI r.5(4)). All of a party's witness affidavits are filed together; more need sufficient cause (Order XVIII r.4)"),
            PhaseSpec(phase: .lateGates, enabled: true, label: "Preliminary issues and judgment on admissions at a later stage",
                      applications: ["trial of a preliminary issue of law", "judgment on admissions", "rejection of plaint at any stage before the trial ends"],
                      test: "Summary judgment is no longer available once issues are framed (Order XIII-A r.2)"),
            PhaseSpec(phase: .hearing, enabled: true,
                      label: "Final arguments: written arguments at least 4 weeks before the oral hearing, citing the judgments relied on; the court may limit time (Order XVIII r.2(3A)-(3F))",
                      applications: ["revised written arguments (with leave)"], test: ""),
            PhaseSpec(phase: .decision, enabled: true, label: "Judgment by a single judge within 90 days of the end of arguments (Order XX r.1)",
                      applications: [], test: indianStandard),
            PhaseSpec(phase: .postDecision, enabled: true,
                      label: "Costs, interest, appeal within 60 days to the Commercial Appellate Division or Court, and execution of the decree",
                      applications: ["costs application (s.35 CPC as substituted)", "appeal (CCA s.13)", "execution (Order XXI)"],
                      test: "The loser pays reasonable costs unless the court records reasons; refusing a reasonable settlement offer counts against a party (s.35 CPC as substituted)"),
        ],
        decisionRule: .single, costsRule: .loserPays, offerTypes: [.calderbank, .withoutPrejudice, .open], scrutiny: false,
        appealNote: "Appeal within 60 days to the Commercial Appellate Division (High Court) or Commercial Appellate Court (CCA s.13), then the Supreme Court by special leave",
        baseRates: [
            BaseRate(key: "months_all_cases", label: "Average months from filing to disposal, Delhi High Court commercial suits, however they end",
                     value: 36.5, unit: "months",
                     source: "Delhi High Court monthly commercial-division statistics, CS(COMM): mean of 7 monthly averages Dec 2025 to Oct 2026 (798 to 1,501 days; 16 to 27 hearings)",
                     asOf: "2026"),
            BaseRate(key: "pre_suit_mediation_settled", label: "Pre-institution mediations that ended in settlement (two Mumbai commercial courts)",
                     value: 278.0 / 14_980.0, unit: "share",
                     source: "EAC-PM Working Paper 25/2023, Table 1: 278 settled of 14,980 disposed, 2020 to Sep 2023; most were non-starters",
                     asOf: "2023"),
        ]).with {
            $0.country = "india"
            $0.judgeTradition = "common_law"
            $0.standardOfProof = indianStandard
            $0.costRecovery = 0.2
            $0.costsNote = "The loser pays reasonable costs, including legal fees, unless the court gives reasons (s.35 CPC as substituted for commercial suits). In practice awards have often been nominal; some Delhi High Court judges now award actual costs, but no figure for the typical share recovered is published. Suits assumes 20% of actual spend is recovered, a planning assumption."
            $0.plainSummary = "An Indian state court for business disputes worth at least Rs 3 lakh. In Delhi, Mumbai, Chennai, Kolkata and a few other cities, big claims go to the Commercial Division of the High Court; elsewhere to a district Commercial Court. One judge decides. Before suing you must try mediation at the legal services authority for up to 3 months, unless you need urgent court protection, such as freezing assets. The rules set strict deadlines (the defence is lost after 120 days), but cases still take about three years in Delhi. The judge decides on which side is more probably right. The loser is meant to pay the winner's reasonable costs, but in practice the amount recovered is often small. Disputes about oppression or mismanagement inside a company go to the NCLT instead, which this forum does not model."
        }

    public static let inArbitration = ForumProfile(
        id: "in-arb", name: "Arbitration seated in India (A&C Act 1996; MCIA or ad hoc)",
        rulesVersion: "Arbitration and Conciliation Act, 1996 (as amended 2015, 2019, 2021); MCIA Rules 2025",
        phases: [
            PhaseSpec(phase: .setup, enabled: true,
                      label: "Notice invoking arbitration; any urgent court interim relief before the tribunal exists (s.9), after which arbitration must start within 90 days",
                      applications: ["court interim relief (s.9)", "MCIA emergency arbitrator (r.19)"],
                      test: "Arbitration starts when the respondent receives the request (s.21); the Limitation Act applies (s.43)"),
            PhaseSpec(phase: .pleadings, enabled: true,
                      label: "Statement of claim and defence, to be completed within 6 months of the arbitrators' appointment (s.23(4))",
                      applications: ["counterclaim or set-off (s.23(2A))", "extension of time"],
                      test: "If the respondent does not file a defence, the tribunal goes on without treating the claim as admitted (s.25)"),
            PhaseSpec(phase: .caseManagement, enabled: true,
                      label: "Tribunal appointment (sole arbitrator by default; by the court if the parties fail, s.11), disclosure of conflicts, first procedural meeting",
                      applications: ["court appointment of an arbitrator (s.11)", "challenge to an arbitrator (ss.12-13)", "expedited or fast-track procedure (s.29B; MCIA r.17)"],
                      test: "An arbitrator with a Seventh Schedule relationship to a party is ineligible unless waived in writing after the dispute arose (s.12(5))"),
            PhaseSpec(phase: .earlyDisposal, enabled: true, label: "Jurisdiction objections, interim measures and early dismissal",
                      applications: ["jurisdiction objection (s.16)", "tribunal interim measures (s.17)", "MCIA early dismissal (r.16)", "security for costs (MCIA r.21)"],
                      test: "Tribunal interim orders are enforceable like court orders (s.17(2)). MCIA early dismissal: a claim or defence manifestly without legal merit or manifestly outside jurisdiction"),
            PhaseSpec(phase: .evidence, enabled: true, label: "Documents, witness statements and experts at the tribunal's discretion; court help for summons (s.27)",
                      applications: ["document production request", "tribunal-appointed expert (s.26)", "court assistance in taking evidence (s.27)"],
                      test: "The tribunal is not bound by the CPC or the evidence statute and decides admissibility, relevance and weight (s.19)"),
            PhaseSpec(phase: .lateGates, enabled: true, label: "Preliminary issues and partial awards",
                      applications: ["bifurcation or preliminary issue (MCIA r.28)", "interim award (s.31(6))"], test: ""),
            PhaseSpec(phase: .hearing, enabled: true, label: "Oral hearing, day to day where possible; no adjournment without sufficient cause (s.24)",
                      applications: [], test: ""),
            PhaseSpec(phase: .decision, enabled: true,
                      label: "Reasoned award by majority, within 12 months of completed pleadings for domestic cases (s.29A); with no majority the presiding arbitrator decides under MCIA r.40.6",
                      applications: [], test: "The Act sets no standard of proof and the evidence statute does not bind the tribunal (s.19). Suits assumes the civil balance of probabilities"),
            PhaseSpec(phase: .postDecision, enabled: true,
                      label: "Costs in the award (s.31A); set-aside within 3 months plus 30 days at most (s.34); enforcement as a decree (s.36)",
                      applications: ["correction or additional award (s.33)", "set-aside application (s.34)", "stay of enforcement (s.36(3))"],
                      test: "Set-aside only on limited grounds: incapacity, invalid agreement, no fair hearing, excess of jurisdiction, public policy and, for domestic awards only, patent illegality on the face of the award. Courts may modify an award only in limited ways (Gayatri Balasamy v ISG Novasoft, 2025 INSC 605)"),
        ],
        decisionRule: .majorityPresidentCasting, costsRule: .tribunalDiscretion, offerTypes: [.calderbank, .withoutPrejudice, .open], scrutiny: false,
        appealNote: "No appeal on the merits; set-aside under s.34 at the commercial court, then an appeal under s.37, then the Supreme Court",
        baseRates: [
            BaseRate(key: "months_to_final_award", label: "Average time to an MCIA award (start point not stated by MCIA)",
                     value: 16.8, unit: "months", source: "MCIA Annual Report 2025: average award delivery time 16 months 25 days, excluding emergency arbitrations",
                     asOf: "2025"),
        ]).with {
            $0.country = "india"
            $0.judgeTradition = "common_law"
            $0.standardOfProof = "the balance of probabilities (the Act sets no standard; this is a Suits assumption)"
            $0.costRecovery = 0.5
            $0.costsNote = "The loser pays by default and the tribunal must give reasons to depart; whether a reasonable settlement offer was made and refused is a factor (s.31A). No published figure for the share of costs recovered; Suits assumes 50%, a planning assumption."
            $0.plainSummary = "Private arbitration with its seat in India, used when the contract has an arbitration clause. Usually one arbitrator decides, or three if the contract says so; under the Mumbai Centre (MCIA) rules most cases have one. A domestic award is due within 12 months after the written cases are complete. The award is final: a court can set it aside only on narrow grounds, and challenging it does not stop enforcement automatically. The loser usually pays the winner's costs."
        }
}
