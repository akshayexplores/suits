import SwiftUI
import AppKit
import SuitsCore

/// Developer aid: with SUITS_SNAPSHOT_DIR set, the app opens the sample matter, visits every step
/// (or the matter in SUITS_SNAPSHOT_MATTER) and writes a PNG of the window for each, then quits. Lets the UI be reviewed without screen-recording access.
enum Snapshots {
    static var dir: URL? {
        ProcessInfo.processInfo.environment["SUITS_SNAPSHOT_DIR"].map { URL(fileURLWithPath: $0) }
    }

    @MainActor
    static func capture(_ name: String, sheet: Bool = false) {
        guard let dir, let window = NSApp.windows.first(where: { $0.isVisible && $0.contentView != nil && $0.isSheet == sheet }) else { return }
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        let url = dir.appendingPathComponent("\(name).png")
        guard let view = window.contentView?.superview ?? window.contentView,
              let rep = view.bitmapImageRepForCachingDisplay(in: view.bounds) else { return }
        view.cacheDisplay(in: view.bounds, to: rep)
        try? rep.representation(using: .png, properties: [:])?.write(to: url)
    }

    /// Set by the Results screen so the tour can visit each of its tabs.
    @MainActor static var resultsTab: ((ResultsTab) -> Void)?
    /// Set by the Matter screen: open the description sheet (empty, or with the sample draft), or close it (nil).
    @MainActor static var describe: ((Bool?) -> Void)?
    @MainActor static var setForum: ((String) -> Void)?
    @MainActor static var currentForum: (() -> String)?
    /// Set by the assessment workspace so the tour can visit each stage.
    @MainActor static var assessmentStage: ((AssessmentStage) -> Void)?
    /// Set by the assessment workspace: scroll the stage to a section, so the tour can show what is below the fold.
    @MainActor static var assessmentScroll: ((String) -> Void)?
    @MainActor static var showSampleDraft = false

    /// A made-up draft for reviewing the sheet's layout. Fictional names; not model output.
    static var sampleDraft: IntakeAssistant.Draft? {
        let json = """
        {"title":"Northwind Systems GmbH v H. Brandt (LG Frankfurt): misdirected payments","ourPartyIndex":0,"currency":"EUR",
         "amountInDispute":400000,"suggestedForumId":"de-lg","forumReason":"Sample text: the managing director's service contract names the courts at the company's seat, so a German regional court would decide.",
         "seat":"Frankfurt am Main","governingLaw":"German law","question":"Should the company sue its former managing director for EUR 400,000 or accept EUR 150,000 repaid over two years?",
         "successDefinition":"Recover most of the money without a long public fight.",
         "parties":[{"name":"Northwind Systems GmbH","role":"claimant","type":"company","goals":["Recover the money"],"constraints":["Keep the dispute quiet"],"solvencyNote":""},
                    {"name":"H. Brandt","role":"respondent","type":"individual","goals":[],"constraints":[],"solvencyNote":"Owns a flat; savings unknown"}],
         "issues":[{"title":"Breach of the managing director's duty of care","kind":"claim","burdenOnPartyIndex":0,"elements":["Duty owed","Payments outside authority","Loss to the company"],"reliefSought":"Damages","amount":400000,"dispositive":false,"dependsOnIssueIndexes":[],"plainExplanation":"Did the manager break the duties every company director owes, by sending money to accounts that were not real suppliers?"},
                   {"title":"Approval by the shareholder","kind":"defence","burdenOnPartyIndex":1,"elements":["Approval given","By someone with authority"],"reliefSought":"Dismissal","amount":null,"dispositive":true,"dependsOnIssueIndexes":[],"plainExplanation":"The manager will say head office knew and agreed. If that is proved, the claim fails."},
                   {"title":"Limitation","kind":"procedural","burdenOnPartyIndex":1,"elements":["Time limit started","Time limit expired"],"reliefSought":"Dismissal","amount":null,"dispositive":true,"dependsOnIssueIndexes":[],"plainExplanation":"Whether the company waited too long to sue."}],
         "facts":[{"text":"Sample fact","date":null,"status":"agreed","partyIndexes":[0]}],
         "witnesses":[{"name":"Finance manager","partyIndex":0,"kind":"fact","role":"Processed the payments","credibilityRisks":[]}],
         "documentsToGather":["Bank statements for the German account","The managing director's service contract","Payment approval emails"],
         "openQuestions":["Who at the parent company knew about these payments, and when?","Does the service contract have an arbitration clause?"],
         "urgentSteps":["Secure email and bank records before access changes","Ask a German lawyer about time limits now"],
         "plainExplanation":"Sample text: this is a claim by the company against the person who ran it. The main fight will be over whether head office approved the payments."}
        """
        return try? JSONDecoder().decode(IntakeAssistant.Draft.self, from: Data(json.utf8))
    }

    @MainActor
    static func tour(select: @escaping (IntakeStep) -> Void) async {
        guard dir != nil else { return }
        for (i, step) in IntakeStep.allCases.enumerated() {
            select(step)
            try? await Task.sleep(nanoseconds: 1_200_000_000)
            if step == .assessment {
                if let go = assessmentStage {
                    for stage in AssessmentStage.allCases {
                        go(stage)
                        try? await Task.sleep(nanoseconds: 1_500_000_000)
                        capture(String(format: "%02d-assessment-%d-%@", i + 1, stage.rawValue + 1, "\(stage)"))
                        if stage == .understood, let scroll = assessmentScroll {
                            scroll("followups")
                            try? await Task.sleep(nanoseconds: 1_000_000_000)
                            capture(String(format: "%02d-assessment-%d-%@-followups", i + 1, stage.rawValue + 1, "\(stage)"))
                        }
                    }
                } else {
                    capture(String(format: "%02d-%@", i + 1, step.rawValue))
                }
            } else if step == .results, let pick = resultsTab {
                for tab in ResultsTab.allCases {
                    pick(tab)
                    try? await Task.sleep(nanoseconds: 1_500_000_000)
                    capture(String(format: "%02d-%@-%@", i + 1, step.rawValue, tab.rawValue))
                }
            } else {
                capture(String(format: "%02d-%@", i + 1, step.rawValue))
            }
            if step == .forum, let setForum {
                let original = currentForum?() ?? "icc-2021"
                for id in ["de-lg", "in-commercial", "in-arb", "in-nclt"] {
                    setForum(id)
                    try? await Task.sleep(nanoseconds: 1_200_000_000)
                    capture(String(format: "%02d-%@-%@", i + 1, step.rawValue, id))
                }
                setForum(original)
                try? await Task.sleep(nanoseconds: 500_000_000)
            }
            if step == .overview, let describe {
                for withDraft in [false, true] {
                    showSampleDraft = withDraft
                    describe(true)
                    try? await Task.sleep(nanoseconds: 1_500_000_000)
                    capture(String(format: "%02d-%@-%@", i + 1, step.rawValue, withDraft ? "draft" : "describe"), sheet: true)
                    describe(nil)
                    try? await Task.sleep(nanoseconds: 800_000_000)
                }
            }
        }
        NSApp.terminate(nil)
    }
}
