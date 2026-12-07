import Foundation
import SwiftUI
import Combine
import SuitsCore

/// The intake steps, in order. Each carries the guidance shown at the top of its screen.
enum IntakeStep: String, CaseIterable, Identifiable {
    case assessment, overview, forum, parties, issues, documents, facts, witnesses, money, objective, review, results
    var id: String { rawValue }

    var title: String {
        switch self {
        case .assessment: "Assessment"
        case .overview: "Matter"
        case .forum: "Forum"
        case .parties: "Parties"
        case .issues: "Issues"
        case .documents: "Documents"
        case .facts: "Facts"
        case .witnesses: "Witnesses"
        case .money: "Money and offers"
        case .objective: "Question and runs"
        case .review: "Review and run"
        case .results: "Results"
        }
    }

    var icon: String {
        switch self {
        case .assessment: "list.clipboard"
        case .overview: "briefcase"
        case .forum: "building.columns"
        case .parties: "person.2"
        case .issues: "list.bullet.rectangle"
        case .documents: "doc.on.doc"
        case .facts: "text.quote"
        case .witnesses: "person.wave.2"
        case .money: "dollarsign.circle"
        case .objective: "questionmark.circle"
        case .review: "checkmark.seal"
        case .results: "chart.bar.xaxis"
        }
    }

    var guidance: String {
        switch self {
        case .assessment:
            "A guided path from what happened and your files to a decision brief, for a founder working with counsel."
        case .overview:
            "Name the matter and record who supervises it. Suits is a stress-testing tool for counsel: real client matters need a named supervising lawyer and counsel's attestation that the work is done at their direction in anticipation of litigation."
        case .forum:
            "Where the dispute will be decided. The forum sets the procedural stages each simulated run walks through, how the decision-makers' votes are combined, and how costs are allocated."
        case .parties:
            "The claimant and the respondent, and which one you act for. Decision-makers in the simulation never learn which side commissioned the analysis."
        case .issues:
            "The questions the tribunal must decide. Break each into the elements that must be proved, say who bears the burden, and link issues that depend on each other (quantum depends on liability; an ARR claim may depend on a time bar). Results are reported issue by issue."
        case .documents:
            "The record. Import the documents the case turns on; Suits numbers their paragraphs so every argument must cite them (\"DOC-03 ¶12\"). Arguments that cite a paragraph that does not exist, or misquote one, are struck before any decision-maker sees them."
        case .facts:
            "The facts that matter, each tied to the elements it proves and to the paragraphs that support or undermine it. Mark facts the other side accepts as agreed."
        case .witnesses:
            "Fact and expert witnesses. Their performance under cross-examination is varied between runs; known credibility risks make a poor performance more likely."
        case .money:
            "What is at stake, what the case will cost each side to finish, and the offers made so far. Settlement values are computed from these figures and the simulated outcomes, never negotiated by agents."
        case .objective:
            "The decision the client needs to make, and how many simulated proceedings to run. Quick mode runs a written-submissions version of the case; full mode runs every stage including a hearing with cross-examination."
        case .review:
            "Suits checks that every reference resolves before anything is sent to a model. Fix the errors, then run."
        case .results:
            "What the simulated proceedings showed. Every figure is computed from the runs; the only model-written text is the reading on the summary, which is labelled. Simulation output, not a prediction."
        }
    }
}

/// One open matter folder.
@MainActor
final class MatterModel: ObservableObject {
    let folder: URL
    @Published var matter: Matter
    @Published var report = MatterValidator.Report()
    @Published var loadError: String?
    @Published var documents: [String: RecordDocument] = [:]
    @Published var savedAt: Date?
    /// The step on screen; shared so the run screen can open the results.
    @Published var step: IntakeStep? = .overview
    /// The result folder the Results screen shows (nil = newest).
    @Published var resultsFolder: URL?
    @Published var resultFolders: [URL] = []
    /// Files in the authorities folder.
    @Published var authorities: [String] = []
    private var bag: Set<AnyCancellable> = []

    init(folder: URL, matter: Matter) {
        self.folder = folder
        self.matter = matter
        refresh()
        $matter.dropFirst().debounce(for: .milliseconds(600), scheduler: RunLoop.main)
            .sink { [weak self] _ in self?.save() }.store(in: &bag)
    }

    static func open(_ folder: URL) throws -> MatterModel {
        let model = MatterModel(folder: folder, matter: try MatterStore.loadForEditing(folder))
        if model.matter.assessment != nil { model.step = .assessment }
        return model
    }

    /// A new matter starts in the guided assessment; counsel can open the detailed editors from the sidebar.
    static func create(_ folder: URL, title: String) throws -> MatterModel {
        let id = folder.lastPathComponent.lowercased().replacingOccurrences(of: " ", with: "-")
        var m = Matter.blank(id: id, title: title)
        m.assessment = Assessment()
        try MatterStore.save(m, to: folder)
        let model = MatterModel(folder: folder, matter: m)
        model.step = .assessment
        return model
    }

    func save() {
        do {
            try MatterStore.save(matter, to: folder)
            savedAt = Date()
            refresh()
        } catch {
            loadError = "Could not save: \(error.localizedDescription)"
        }
    }

    /// Reloads the record and re-runs validation.
    func refresh() {
        do {
            let f = try MatterFolder.load(folder)
            documents = f.documents
            report = MatterValidator.validate(f)
            loadError = nil
            resultFolders = ResultSet.list(matterFolder: folder)
            authorities = LawPacks.installedFiles(in: folder)
        } catch {
            report = MatterValidator.Report(errors: ["\(error)"], warnings: [])
        }
    }

    var partyChoices: [(String, String)] {
        matter.parties.map { ($0.id, $0.name.isEmpty ? $0.id : "\($0.name) (\($0.id))") }
    }

    func partyName(_ id: String) -> String {
        matter.party(id).map { $0.name.isEmpty ? id : $0.name } ?? id
    }

    // MARK: Documents

    func importDocuments(_ urls: [URL]) -> [String] {
        var problems: [String] = []
        for url in urls {
            let id = Ids.next("DOC-", matter.documents.map(\.id), width: 2)
            do {
                let (ref, count) = try RecordImporter.importFile(url, into: folder, id: id, producedBy: matter.ourSide)
                matter.documents.append(ref)
                if count == 0 { problems.append("\(url.lastPathComponent): no paragraphs found") }
            } catch {
                problems.append("\(error)")
            }
        }
        save()
        return problems
    }

    func removeDocument(_ id: String) {
        matter.documents.removeAll { $0.id == id }
        try? FileManager.default.removeItem(at: folder.appendingPathComponent("record/\(id).md"))
        save()
    }

    func paragraphText(_ anchor: String) -> String? {
        guard let a = Anchors.parse(anchor).first else { return nil }
        return documents[a.docId]?.paragraphs[a.paragraph]
    }

    // MARK: Counts for the sidebar

    func count(_ step: IntakeStep) -> Int? {
        switch step {
        case .parties: matter.parties.count
        case .issues: matter.issues.count
        case .documents: matter.documents.count
        case .facts: matter.facts.count
        case .witnesses: matter.witnesses.count
        case .money: matter.offers.count
        case .results: resultFolders.isEmpty ? nil : resultFolders.count
        default: nil
        }
    }

    /// Errors whose text points at this step, so the sidebar can flag it.
    func errors(for step: IntakeStep) -> Int {
        let prefixes: [String]
        switch step {
        case .issues: prefixes = ["I"]
        case .facts: prefixes = ["F"]
        case .documents: prefixes = ["DOC-"]
        case .witnesses: prefixes = ["W"]
        case .money: prefixes = ["O"]
        case .parties: prefixes = ["ourSide", "Need exactly", "Multi-party", "Duplicate party"]
        case .forum: prefixes = ["Unknown forum"]
        default: return 0
        }
        return report.errors.filter { e in prefixes.contains { e.hasPrefix($0) } && !(step == .issues && e.hasPrefix("ourSide")) }.count
    }
}
