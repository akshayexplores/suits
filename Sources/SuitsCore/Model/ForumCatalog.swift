import Foundation

/// Built-in forum profiles. Base rates carry their source; add none without one.
public enum ForumCatalog {
    public static func profile(_ id: String) -> ForumProfile? { all.first { $0.id == id } }

    public static let all: [ForumProfile] = [icc2021, lcia2020, siac2025, ewhcComm, usFederal, deRegionalCourt, dis2018, inCommercialCourt, inArbitration, inNCLT]

    // Arbitration share of cases ending without a contested award, ICC 2024:
    // 391 withdrawals + 52 consent awards vs 413 final awards.
    static let iccRates: [BaseRate] = [
        BaseRate(key: "ended_without_contested_award", label: "ICC cases ending by withdrawal or consent award",
                 value: 443.0 / 856.0, unit: "share",
                 source: "ICC Dispute Resolution Statistics 2024 (391 withdrawals, 52 consent awards, 413 final awards)",
                 asOf: "2025"),
        BaseRate(key: "months_to_final_award", label: "Average months to final award (ICC)",
                 value: 26, unit: "months", source: "ICC Dispute Resolution Statistics 2024", asOf: "2025"),
    ]

    static func arbitrationPhases(rules: String, earlyDismissal: String, caseManagement: String) -> [PhaseSpec] {
        [
            PhaseSpec(phase: .setup, enabled: true, label: "Matter set-up and case theory", applications: [], test: ""),
            PhaseSpec(phase: .pleadings, enabled: true, label: "Request for Arbitration and Answer (\(rules))",
                      applications: ["counterclaim"], test: ""),
            PhaseSpec(phase: .caseManagement, enabled: true, label: caseManagement,
                      applications: ["bifurcation", "document production schedule"], test: "Efficiency and fairness to both parties"),
            PhaseSpec(phase: .earlyDisposal, enabled: true, label: "Jurisdiction challenges and early dismissal",
                      applications: ["jurisdiction objection", earlyDismissal, "security for costs", "emergency or interim measures"],
                      test: "Early dismissal only where a claim or defence is manifestly without merit or outside jurisdiction; used sparingly"),
            PhaseSpec(phase: .evidence, enabled: true, label: "Memorials, document production (IBA Rules), witness statements and expert reports",
                      applications: ["document production request (Redfern schedule)", "objection to production", "exclusion of evidence"],
                      test: "Relevance and materiality to the outcome; privilege; proportionality (IBA Rules Art. 3 and 9)"),
            PhaseSpec(phase: .lateGates, enabled: false, label: "No separate late dispositive gate in arbitration", applications: [], test: ""),
            PhaseSpec(phase: .hearing, enabled: true, label: "Evidentiary hearing and post-hearing briefs",
                      applications: [], test: ""),
            PhaseSpec(phase: .decision, enabled: true, label: "Award", applications: [],
                      test: "Balance of probabilities; burden on the party asserting the fact"),
            PhaseSpec(phase: .postDecision, enabled: true, label: "Costs decision, set-aside at the seat and enforcement under the New York Convention",
                      applications: ["costs submissions", "set-aside application"], test: "Narrow grounds only; no appeal on the merits"),
        ]
    }

    public static let icc2021 = ForumProfile(
        id: "icc-2021", name: "ICC International Court of Arbitration", rulesVersion: "ICC Arbitration Rules 2021",
        phases: arbitrationPhases(rules: "ICC Rules Art. 4-5",
                                  earlyDismissal: "application for expeditious determination of manifestly unmeritorious claims or defences",
                                  caseManagement: "Tribunal constitution, Terms of Reference and Procedural Order No. 1"),
        decisionRule: .majorityPresidentCasting, costsRule: .tribunalDiscretion,
        offerTypes: [.sealed, .withoutPrejudice, .open], scrutiny: true,
        appealNote: "No appeal on the merits; set-aside at the seat and resistance to enforcement on narrow grounds",
        baseRates: iccRates).with {
            $0.plainSummary = "Private arbitration run by the International Chamber of Commerce and used worldwide. One or three arbitrators chosen with the parties' input decide in private, and the ICC Court reviews the draft award. The award is final: there is no appeal on the merits, and it can be enforced in more than 170 countries under the New York Convention."
            $0.costsNote = "The tribunal decides who pays the costs, usually in proportion to each side's success. The winner rarely recovers all of its spend."
        }

    public static let lcia2020 = ForumProfile(
        id: "lcia-2020", name: "London Court of International Arbitration", rulesVersion: "LCIA Arbitration Rules 2020",
        phases: arbitrationPhases(rules: "LCIA Rules Art. 1-2",
                                  earlyDismissal: "early determination (LCIA Art. 22.1(viii))",
                                  caseManagement: "Tribunal formation and first procedural order"),
        decisionRule: .majorityPresidentCasting, costsRule: .tribunalDiscretion,
        offerTypes: [.sealed, .withoutPrejudice, .open], scrutiny: false,
        appealNote: "No appeal on the merits unless agreed; challenge at the seat on narrow grounds",
        baseRates: [
            BaseRate(key: "months_to_final_award", label: "Median months to final award (LCIA)", value: 20, unit: "months",
                     source: "LCIA costs and duration analysis, cases 2017-2024", asOf: "2025"),
        ]).with {
            $0.plainSummary = "Private arbitration run by the London Court of International Arbitration. One or three arbitrators decide in private. The award is final, with no appeal on the merits unless the parties agree, and it is enforceable abroad under the New York Convention."
            $0.costsNote = "The tribunal decides who pays the costs, usually reflecting each side's success. The winner rarely recovers all of its spend."
        }

    public static let siac2025 = ForumProfile(
        id: "siac-2025", name: "Singapore International Arbitration Centre", rulesVersion: "SIAC Rules 2025",
        phases: arbitrationPhases(rules: "SIAC Rules 2025",
                                  earlyDismissal: "early dismissal or preliminary determination of an issue (decided within 90 days)",
                                  caseManagement: "Tribunal constitution and first case management conference"),
        decisionRule: .majorityPresidentCasting, costsRule: .tribunalDiscretion,
        offerTypes: [.sealed, .withoutPrejudice, .open], scrutiny: true,
        appealNote: "No appeal on the merits; set-aside at the seat on narrow grounds",
        baseRates: []).with {
            $0.plainSummary = "Private arbitration run by the Singapore International Arbitration Centre, much used by Indian and other Asian businesses in cross-border contracts. One or three arbitrators decide in private. The award is final, with no appeal on the merits, and it is enforceable abroad under the New York Convention."
            $0.costsNote = "The tribunal decides who pays the costs, usually in proportion to each side's success. The winner rarely recovers all of its spend."
        }

    public static let ewhcComm = ForumProfile(
        id: "ewhc-comm", name: "Commercial Court of England and Wales", rulesVersion: "CPR with PD 57AD and PD 57AC; Commercial Court Guide",
        phases: [
            PhaseSpec(phase: .setup, enabled: true, label: "Matter set-up, case theory and pre-action letters", applications: [], test: ""),
            PhaseSpec(phase: .pleadings, enabled: true, label: "Claim form, particulars of claim, defence and reply", applications: ["counterclaim"], test: ""),
            PhaseSpec(phase: .caseManagement, enabled: true, label: "Case management conference, list of issues and disclosure model (PD 57AD)",
                      applications: ["disclosure model", "expert permission", "ADR order"], test: "Overriding objective"),
            PhaseSpec(phase: .earlyDisposal, enabled: true, label: "Strike-out, summary judgment and jurisdiction",
                      applications: ["summary judgment (CPR 24)", "strike-out (CPR 3.4)", "jurisdiction challenge (CPR 11)", "security for costs", "interim injunction"],
                      test: "Summary judgment: no real prospect of success and no other compelling reason for trial"),
            PhaseSpec(phase: .evidence, enabled: true, label: "Disclosure, witness statements (PD 57AC) and expert reports",
                      applications: ["specific disclosure", "objection to witness statement content"], test: "PD 57AD and PD 57AC"),
            PhaseSpec(phase: .lateGates, enabled: true, label: "Pre-trial review", applications: ["application to exclude evidence"], test: ""),
            PhaseSpec(phase: .hearing, enabled: true, label: "Trial", applications: [], test: ""),
            PhaseSpec(phase: .decision, enabled: true, label: "Judgment", applications: [], test: "Balance of probabilities"),
            PhaseSpec(phase: .postDecision, enabled: true, label: "Consequentials and costs hearing; permission to appeal",
                      applications: ["costs", "permission to appeal"], test: "Costs follow the event; Part 36 consequences (CPR 36.17)"),
        ],
        decisionRule: .single, costsRule: .loserPays, offerTypes: [.part36, .calderbank, .withoutPrejudice, .open],
        scrutiny: false, appealNote: "Appeal with permission to the Court of Appeal", baseRates: []).with {
            $0.country = "england"
            $0.plainSummary = "The specialist commercial court in London, part of the High Court. A single judge decides after a trial; there is no jury. The loser normally pays a large part of the winner's legal costs, and formal settlement offers (Part 36) carry cost penalties for the side that refuses a good one."
            $0.costsNote = "The loser normally pays a substantial part of the winner's reasonable costs, assessed by the court; never all of them."
        }

    public static let usFederal = ForumProfile(
        id: "us-federal", name: "US federal district court (bench and motion practice)", rulesVersion: "FRCP and FRE",
        phases: [
            PhaseSpec(phase: .setup, enabled: true, label: "Matter set-up and case theory", applications: [], test: ""),
            PhaseSpec(phase: .pleadings, enabled: true, label: "Complaint and answer", applications: ["counterclaim"], test: ""),
            PhaseSpec(phase: .caseManagement, enabled: true, label: "Rule 16 scheduling order", applications: [], test: ""),
            PhaseSpec(phase: .earlyDisposal, enabled: true, label: "Motion to dismiss and preliminary relief",
                      applications: ["Rule 12(b)(6) motion to dismiss", "Rule 12(b)(1)/(2) jurisdiction", "TRO or preliminary injunction"],
                      test: "Plausibility under Twombly and Iqbal, taking well-pleaded facts as true"),
            PhaseSpec(phase: .evidence, enabled: true, label: "Discovery and expert reports", applications: ["motion to compel", "protective order"], test: "FRCP 26 relevance and proportionality"),
            PhaseSpec(phase: .lateGates, enabled: true, label: "Expert challenges and summary judgment",
                      applications: ["FRE 702 motion", "Rule 56 summary judgment", "motions in limine"],
                      test: "Summary judgment: no genuine dispute of material fact; FRE 702 reliability"),
            PhaseSpec(phase: .hearing, enabled: true, label: "Bench trial", applications: [], test: ""),
            PhaseSpec(phase: .decision, enabled: true, label: "Findings of fact and conclusions of law", applications: [], test: "Preponderance of the evidence"),
            PhaseSpec(phase: .postDecision, enabled: true, label: "Post-trial motions and appeal",
                      applications: ["Rule 52(b)/59 motion", "appeal"], test: ""),
        ],
        decisionRule: .single, costsRule: .eachOwn, offerTypes: [.rule68, .open, .withoutPrejudice], scrutiny: false,
        appealNote: "Appeal as of right to the Court of Appeals",
        baseRates: [
            BaseRate(key: "reached_trial", label: "US federal civil cases reaching trial", value: 0.004, unit: "share",
                     source: "US Courts Table C-4, FY2025 (0.4% of 407,379 terminations)", asOf: "2025"),
            BaseRate(key: "sj_granted_when_filed", label: "Summary judgment motions granted in whole or part", value: 0.60, unit: "share",
                     source: "Federal Judicial Center, summary judgment practice 1975-2000 (dated)", asOf: "2007"),
        ]).with {
            $0.country = "us"
            $0.standardOfProof = "the preponderance of the evidence"
            $0.plainSummary = "A US federal trial court. In this profile a judge decides without a jury. Each side normally pays its own lawyers whatever the result, and most cases settle long before trial."
            $0.costsNote = "Each side pays its own lawyers (the American rule). Only limited court costs are shifted."
        }
}
