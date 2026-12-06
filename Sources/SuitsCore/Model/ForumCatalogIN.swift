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
            $0.costsNote = "The loser pays reasonable costs, including legal fees, unless the court gives reasons (s.35 CPC as substituted for commercial suits). In practice awards have often been nominal; some Delhi High Court judges now award actual costs, but no figure for the typical share recovered is published. Suits assumes 20% of actual spend is recovered, a planning assumption you can change under Money and offers."
            $0.plainSummary = "An Indian state court for business disputes worth at least Rs 3 lakh. In Delhi, Mumbai, Chennai, Kolkata and a few other cities, big claims go to the Commercial Division of the High Court; elsewhere to a district Commercial Court. One judge decides. Before suing you must try mediation at the legal services authority for up to 3 months, unless you need urgent court protection, such as freezing assets. The rules set strict deadlines (the defence is lost after 120 days), but cases still take about three years in Delhi. The judge decides on which side is more probably right. The loser is meant to pay the winner's reasonable costs, but in practice the amount recovered is often small. Disputes about oppression or mismanagement inside a company go to the NCLT instead, which Suits models as a separate forum."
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
            $0.costsNote = "The loser pays by default and the tribunal must give reasons to depart; whether a reasonable settlement offer was made and refused is a factor (s.31A). No published figure for the share of costs recovered; Suits assumes 50%, a planning assumption you can change under Money and offers."
            $0.plainSummary = "Private arbitration with its seat in India, used when the contract has an arbitration clause. Usually one arbitrator decides, or three if the contract says so; under the Mumbai Centre (MCIA) rules most cases have one. A domestic award is due within 12 months after the written cases are complete. The award is final: a court can set it aside only on narrow grounds, and challenging it does not stop enforcement automatically. The loser usually pays the winner's costs."
        }

    // NCLT. Sources: Companies Act 2013 ss.241-245, 408-433, 442; NCLT Rules 2016; NCLT President's General Order of
    // 27 Apr 2026; NCLT Annual Report 2024-25; Lok Sabha Unstarred Q.3574 (10 Aug 2026). Researched 6 Dec 2026.
    static let ncltStandard = "the preponderance of probabilities: questions of fact in a s.241 petition are decided on the civil standard (Chalasani Udaya Shankar v Lexus Technologies, 2024 INSC 671, para 34). The Tribunal is not bound by the CPC or the evidence statute and follows natural justice (Companies Act s.424(1))"

    public static let inNCLT = ForumProfile(
        id: "in-nclt", name: "National Company Law Tribunal (India): oppression and mismanagement petition",
        rulesVersion: "Companies Act, 2013 ss.241-245 and 419-424; NCLT Rules, 2016",
        phases: [
            PhaseSpec(phase: .setup, enabled: true,
                      label: "Standing check, then petition in Form NCLT-1 with a Rs 10,000 fee, served on the company, the other respondents, the Regional Director and the Registrar of Companies (r.81); scrutiny, with defects to cure within 7 days",
                      applications: ["waiver of the s.244 shareholding threshold (Form NCLT-9, r.83A)", "urgent listing (r.13)", "caveat (r.25)"],
                      test: "Standing: 100 members, a tenth of the members, or a tenth of the issued share capital (preference shares included), with all calls paid (s.244(1)). Waiver needs a reasoned order after notice: the applicants must be members, the petition must genuinely concern oppression or mismanagement and not be frivolous, and there must be an exceptional circumstance; the merits are not decided at this stage (Cyrus Investments v Tata Sons, NCLAT 2017). Conduct may be past or present but \"cannot be of a distant past\" (TCS v Cyrus Investments, 2021 INSC 217)"),
            PhaseSpec(phase: .pleadings, enabled: true,
                      label: "Show-cause notice in Form NCLT-5; reply on affidavit before the hearing date, admitting, denying or rebutting each fact; rejoinder only if the Bench allows it. The Rules fix no number of days: the Bench sets them",
                      applications: ["leave to file a rejoinder (r.42)", "condonation of delay in filing the reply", "leave for additional pleadings (r.55)", "amendment (r.155)"],
                      test: "A rejoinder may be allowed where the reply raises new facts (r.42); no further pleading without leave (r.55). The Tribunal may extend any time limit, even after it has expired, for recorded reasons (r.153). If the respondent does not appear, the Tribunal may go on ex parte (r.37(2))"),
            PhaseSpec(phase: .caseManagement, enabled: true,
                      label: "No case-management conference: directions are given at hearings, often by a single judicial member for procedural matters. Possible referral to the Mediation and Conciliation Panel (s.442). Statutory target of 3 months plus 90 days (s.422), rarely met",
                      applications: ["referral to mediation (s.442)", "directions for completion of pleadings", "information from the Registrar of Companies (r.45(5))"],
                      test: "A contested petition affecting substantive rights must be decided by a two-member Division Bench, and any party can ask for one (President's General Order, 27 Apr 2026)"),
            PhaseSpec(phase: .earlyDisposal, enabled: true, label: "Interim orders and preliminary objections to maintainability",
                      applications: ["interim order regulating the company's affairs, e.g. status quo on shareholding or a stay of an allotment or meeting (s.242(4))",
                                     "objection that the petition is a contract dispute \"dressed up\" as oppression", "reference to arbitration (A&C Act s.8 or s.45)",
                                     "objection that the petitioner lacks standing", "objection that removal from office alone is not oppression"],
                      test: "Interim relief: a prima facie case raising fair questions that need investigation, which if proved would justify final relief; balance of convenience; irreparable injury. No findings of fact at this stage (Jaideep Halwasiya v A.A. Infraproperties, NCLAT 2020). A genuine oppression petition cannot be sent to arbitration; only a dressed-up contract dispute can be, and the NCLT decides which it is (Vidya Drolia, SC 2020; Anupam Mittal v People Interactive, Bombay HC 2023). Removal from a directorship is not oppression on its own unless part of a larger design to oppress (TCS v Cyrus, paras 16.23-16.31)"),
            PhaseSpec(phase: .evidence, enabled: true,
                      label: "Evidence by affidavit (Form NCLT-7). Cross-examination only where the Tribunal orders it, on the points of conflict, in the interest of natural justice (r.39). Disputed statutory records can go to the forensic laboratory at the cost of the party alleging forgery (r.43(3))",
                      applications: ["cross-examination of a deponent (r.39(2))", "forensic examination of company records (r.43(3))", "witness or document summons (r.52; s.424(2))"],
                      test: "The Tribunal regulates its own procedure under natural justice; it has civil-court powers over witnesses, discovery and records (s.424). Cross-examination is not automatic"),
            PhaseSpec(phase: .lateGates, enabled: true, label: "No summary judgment. Maintainability and limitation can still be argued at the final hearing",
                      applications: ["withdrawal with leave (r.82), possibly with costs", "settlement by consent order (no appeal lies from it, s.421(2))"],
                      test: "Questions held back at the waiver stage (prima facie case, limitation, arbitration, acquiescence) are decided at the final hearing (Cyrus v Tata Sons, NCLAT 2017, para 145)"),
            PhaseSpec(phase: .hearing, enabled: true,
                      label: "Oral final hearing before the two-member bench on the pleadings and affidavits; written notes as the Bench directs. Suits runs witness questioning here as if cross-examination had been ordered on the points of conflict",
                      applications: [], test: ""),
            PhaseSpec(phase: .decision, enabled: true,
                      label: "Order by the two-member bench, within 30 days of the final hearing (r.150). If the two members split, a third member hears the points of difference and the majority of all three decides (s.419(5))",
                      applications: [],
                      test: "Both limbs of s.242(1): (a) the company's affairs are conducted oppressively or prejudicially, shown by conduct lacking in probity and fair dealing that prejudices the member in exercising their rights as a shareholder; a series of acts, not a single unwise decision (Shailja Krishna v Satori Global, 2025 INSC 1065); and (b) the facts would justify winding up on just and equitable grounds, but winding up would unfairly prejudice the members. Mere lack of confidence or being outvoted is not enough (TCS v Cyrus, 2021 INSC 217). The order must aim to end the matters complained of: buy-out, removal of directors, setting aside transactions, recovery of undue gains from directors, costs (s.242(2)). " + ncltStandard),
            PhaseSpec(phase: .postDecision, enabled: true,
                      label: "Costs at the Tribunal's discretion; appeal to the NCLAT within 45 days plus 45 for sufficient cause (s.421), then the Supreme Court on law within 60 plus 60 days (s.423); enforcement as a decree (s.424(3))",
                      applications: ["appeal to the NCLAT (s.421)", "rectification of a mistake on the record within 2 years (s.420(2))", "execution (Form NCLT-8)"],
                      test: "No loser-pays default: costs are discretionary and often not ordered; when imposed they are usually a fixed sum (r.149; s.242(2)(l))"),
        ],
        decisionRule: .majorityPresidentCasting, costsRule: .tribunalDiscretion, offerTypes: [.withoutPrejudice, .open], scrutiny: false,
        appealNote: "Appeal to the NCLAT within 45 days plus 45 more for sufficient cause (s.421), then to the Supreme Court on a question of law (s.423)",
        baseRates: [
            BaseRate(key: "companies_act_disposal_rate",
                     label: "Share of the year's caseload disposed of: all NCLT Companies Act matters (not oppression petitions alone; mergers excluded)",
                     value: 0.2617, unit: "share",
                     source: "NCLT Annual Report 2024-25: 2,441 disposed of 9,326 (6,885 still pending at 31 Mar 2025). No official source breaks out s.241 petitions",
                     asOf: "2025"),
            BaseRate(key: "companies_act_backlog_years",
                     label: "Pending Companies Act matters divided by disposals per year (Suits' arithmetic, not an official disposal time)",
                     value: 2.8, unit: "years",
                     source: "Derived from NCLT Annual Report 2024-25: 6,885 pending at year end against 2,441 disposed in the year",
                     asOf: "2025"),
        ]).with {
            $0.country = "india"
            $0.judgeTradition = "common_law"
            $0.standardOfProof = ncltStandard
            $0.statutoryTribunal = true
            $0.costRecovery = 0.1
            $0.courtPanel = [PanelMember("judicial member", "former_judge"),
                             PanelMember("technical member", "retired tax officer, banker or chartered accountant"),
                             PanelMember("third member, hearing only if the first two differ (s.419(5))", "former_judge")]
            $0.costsNote = "Costs are at the Tribunal's discretion, with no loser-pays default (NCLT Rules r.149; s.242(2)(l)). \"No order as to costs\" is common, and when costs are imposed they are usually a fixed sum, not a share of actual legal spend. Settlement offers carry no costs consequence. Suits assumes 10% of actual spend is recovered, a planning assumption you can change under Money and offers."
            $0.plainSummary = "A specialist tribunal under the Companies Act 2013, and the only forum for a shareholder's complaint that a company is being run oppressively or unfairly against some members: being frozen out of the board, having a stake diluted by a rigged share issue, or meetings held without notice. Civil courts cannot hear these disputes, and a genuine oppression claim cannot be sent to arbitration even if the shareholders' agreement has an arbitration clause. You usually need at least 10% of the shares, or the Tribunal's waiver. Two members decide: a judge-type member and a technical member, often a retired tax officer, banker or accountant; if they disagree, a third member breaks the tie. The Tribunal works mainly on written pleadings and affidavits, can freeze a share issue or a meeting at the start, and at the end can order a buy-out, remove directors or make them repay gains. It rarely orders the loser to pay the winner's legal costs. Cases often take years, not the 3-month statutory target. Appeal goes to the NCLAT within 45 days, then to the Supreme Court on points of law. A money claim between companies (unpaid invoices, damages for breach of contract) belongs in a commercial court or arbitration instead."
        }
}
