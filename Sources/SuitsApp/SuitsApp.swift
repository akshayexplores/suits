import SwiftUI
import AppKit
import SuitsCore

@main
struct SuitsApp: App {
    @StateObject private var state = AppState()

    init() {
        NSApplication.shared.setActivationPolicy(.regular)
        DispatchQueue.main.async { NSApp.activate(ignoringOtherApps: true) }
    }

    var body: some Scene {
        WindowGroup("Suits") {
            Group {
                if let m = state.matter {
                    MatterView(model: m).id(m.folder)
                } else {
                    WelcomeView(state: state)
                }
            }
            .frame(minWidth: 1120, minHeight: 720)
            .alert("Suits", isPresented: Binding(get: { state.error != nil }, set: { if !$0 { state.error = nil } })) {
                Button("OK") { state.error = nil }
            } message: { Text(state.error ?? "") }
        }
        .windowResizability(.contentMinSize)
        .defaultSize(width: 1240, height: 800)
        .commands {
            CommandGroup(replacing: .newItem) {
                Button("New Matter…") { state.newMatter() }.keyboardShortcut("n")
                Button("Open Matter…") { state.openMatter() }.keyboardShortcut("o")
                Button("Close Matter") { state.matter = nil }.keyboardShortcut("w", modifiers: [.command, .shift])
                    .disabled(state.matter == nil)
            }
        }
    }
}

@MainActor
final class AppState: ObservableObject {
    @Published var matter: MatterModel?
    @Published var error: String?

    func newMatter() {
        let panel = NSSavePanel()
        panel.title = "New matter"
        panel.message = "Choose where to keep the matter folder. Documents and results stay in it, on this Mac."
        panel.nameFieldLabel = "Matter name:"
        panel.nameFieldStringValue = "New matter"
        panel.canCreateDirectories = true
        guard panel.runModal() == .OK, let url = panel.url else { return }
        do {
            try FileManager.default.createDirectory(at: url, withIntermediateDirectories: true)
            matter = try MatterModel.create(url, title: url.lastPathComponent)
        } catch { self.error = "Could not create the matter: \(error.localizedDescription)" }
    }

    func openMatter() {
        let panel = NSOpenPanel()
        panel.message = "Choose a matter folder (it contains matter.json)."
        panel.canChooseDirectories = true
        panel.canChooseFiles = false
        guard panel.runModal() == .OK, let url = panel.url else { return }
        open(url)
    }

    func open(_ url: URL) {
        do { matter = try MatterModel.open(url) } catch { self.error = "Not a Suits matter folder: \(error.localizedDescription)" }
    }

    /// The guided assessment on the fictional GmbH dispute, in a temporary folder: the account and four files are
    /// already added and kept on this Mac, so a first-time user can try every step without sending anything.
    func openGuidedSample() {
        let fm = FileManager.default
        let candidates = [
            Bundle.main.resourceURL?.appendingPathComponent("Fixtures/gmbh-related-party"),
            URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
                .appendingPathComponent("Fixtures/gmbh-related-party"),
        ].compactMap { $0 }
        guard let src = candidates.first(where: { fm.fileExists(atPath: $0.appendingPathComponent("intake/sample-draft.json").path) }) else {
            error = "The guided sample is not available in this build."; return
        }
        let dst = fm.temporaryDirectory.appendingPathComponent("Suits guided sample")
        try? fm.removeItem(at: dst)
        do {
            _ = try GuidedIntake.createSample(at: dst, fixture: src)
            open(dst)
        } catch { self.error = "Could not set up the guided sample: \(error)" }
    }

    /// Copies the fictional sample matter to a temporary folder, so editing it never changes the original.
    func openSample() {
        let fm = FileManager.default
        let candidates = [
            Bundle.main.resourceURL?.appendingPathComponent("Fixtures/icc-earnout"),
            URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
                .appendingPathComponent("Fixtures/icc-earnout"),
        ].compactMap { $0 }
        guard let src = candidates.first(where: { fm.fileExists(atPath: $0.appendingPathComponent("matter.json").path) }) else {
            error = "The sample matter is not available in this build."; return
        }
        let dst = fm.temporaryDirectory.appendingPathComponent("Suits sample matter")
        try? fm.removeItem(at: dst)
        do {
            try fm.createDirectory(at: dst, withIntermediateDirectories: true)
            for item in ["matter.json", "record", "authorities", "README.md", "runs"] where fm.fileExists(atPath: src.appendingPathComponent(item).path) {
                try fm.copyItem(at: src.appendingPathComponent(item), to: dst.appendingPathComponent(item))
            }
            open(dst)
        } catch { self.error = "Could not copy the sample: \(error.localizedDescription)" }
    }
}

struct WelcomeView: View {
    @ObservedObject var state: AppState
    var body: some View {
        HStack(alignment: .top, spacing: 56) {
            VStack(alignment: .leading, spacing: 20) {
                VStack(alignment: .leading, spacing: 6) {
                    Image(systemName: "building.columns").font(.system(size: 34, weight: .light)).foregroundStyle(.secondary)
                        .padding(.bottom, 6)
                    Text("Suits").font(.system(size: 34, weight: .semibold))
                    Text("Stress-test a corporate dispute before the other side does.").font(.title3).foregroundStyle(.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
                VStack(alignment: .leading, spacing: 10) {
                    Button { state.newMatter() } label: { Label("New assessment…", systemImage: "plus").frame(minWidth: 260, alignment: .leading) }
                        .buttonStyle(.borderedProminent).keyboardShortcut(.defaultAction)
                    Button { state.openMatter() } label: { Label("Open matter…", systemImage: "folder").frame(minWidth: 260, alignment: .leading) }
                    Button { state.openGuidedSample() } label: { Label("Try a guided assessment (fictional)", systemImage: "list.clipboard").frame(minWidth: 260, alignment: .leading) }
                    Button { state.openSample() } label: { Label("Explore the sample matter", systemImage: "doc.text.magnifyingglass").frame(minWidth: 260, alignment: .leading) }
                }
                .controlSize(.large)
                .padding(.top, 8)
            }
            .frame(width: 340, alignment: .leading)

            VStack(alignment: .leading, spacing: 18) {
                Text("What you get").font(.headline)
                feature("list.clipboard", "A guided start",
                        "Say what you need to decide, add your story and files, choose what Claude may see, and get a decision brief to take to counsel.")
                feature("chart.bar.xaxis", "Issue strength",
                        "How often each issue goes your way across many simulated proceedings under your forum's rules, with a range.")
                feature("exclamationmark.triangle", "Weaknesses",
                        "What opposing counsel, a red team and the tribunal exploited, and how often it changed the result.")
                feature("person.2", "Their arguments",
                        "The other side's strongest moves, with the record they rely on, so you can prepare for them.")
                feature("arrow.triangle.branch", "Settlement",
                        "A decision tree, the value of carrying on, and the range in which settling beats fighting.")
                Divider()
                Text("Simulation output, not a prediction. For use by or under the supervision of counsel.")
                    .font(.caption).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
            }
            .frame(maxWidth: 440, alignment: .leading)
        }
        .padding(48)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .task {
            guard Snapshots.dir != nil else { return }
            try? await Task.sleep(nanoseconds: 800_000_000)
            Snapshots.capture("00-welcome")
            if let path = ProcessInfo.processInfo.environment["SUITS_SNAPSHOT_MATTER"] { state.open(URL(fileURLWithPath: path)) }
            else { state.openSample() }
        }
    }

    func feature(_ symbol: String, _ title: String, _ text: String) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: 12) {
            Image(systemName: symbol).foregroundStyle(.secondary).frame(width: 20)
            VStack(alignment: .leading, spacing: 2) {
                Text(title).font(.body.weight(.medium))
                Text(text).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
            }
        }
    }
}

struct MatterView: View {
    @ObservedObject var model: MatterModel

    var body: some View {
        // A fixed sidebar: NavigationSplitView hides its sidebar when the editor needs width, which loses the steps.
        HStack(spacing: 0) {
            List(selection: $model.step) {
                Section("Founder") {
                    sidebarRow(.assessment)
                }
                Section("The case") {
                    ForEach([IntakeStep.overview, .forum, .parties, .issues]) { sidebarRow($0) }
                }
                Section("The record") {
                    ForEach([IntakeStep.documents, .facts, .witnesses]) { sidebarRow($0) }
                }
                Section("The decision") {
                    ForEach([IntakeStep.money, .objective]) { sidebarRow($0) }
                }
                Section("Simulation") {
                    ForEach([IntakeStep.review, .results]) { sidebarRow($0) }
                }
            }
            .listStyle(.sidebar)
            .safeAreaInset(edge: .bottom) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(model.matter.title).font(.caption.weight(.medium)).lineLimit(2)
                    Label {
                        Text(model.report.ok ? "Ready to run" : "\(model.report.errors.count) problem(s) to fix")
                    } icon: {
                        Circle().fill(model.report.ok ? Color.green : Color.red).frame(width: 6, height: 6)
                    }
                    .font(.caption).foregroundStyle(.secondary)
                    if let t = model.savedAt { Text("Saved \(t.formatted(date: .omitted, time: .shortened))").font(.caption2).foregroundStyle(.tertiary) }
                }
                .padding(10).frame(maxWidth: .infinity, alignment: .leading)
            }
            .frame(width: 230)
            Divider()
            Group {
            switch model.step ?? .overview {
            case .assessment: AssessmentWorkspace(model: model)
            case .overview: OverviewStep(model: model)
            case .forum: ForumStep(model: model)
            case .parties: PartiesStep(model: model)
            case .issues: IssuesStep(model: model)
            case .documents: DocumentsStep(model: model)
            case .facts: FactsStep(model: model)
            case .witnesses: WitnessesStep(model: model)
            case .money: MoneyStep(model: model)
            case .objective: ObjectiveStep(model: model)
            case .review: ReviewStep(model: model)
            case .results: ResultsStep(model: model)
            }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
        .navigationTitle(model.matter.title.isEmpty ? "Untitled matter" : model.matter.title)
        .task { await Snapshots.tour { model.step = $0 } }
        .toolbar {
            ToolbarItem {
                Button { NSWorkspace.shared.activateFileViewerSelecting([model.folder]) } label: { Label("Show folder", systemImage: "folder") }
            }
        }
    }

    func sidebarRow(_ s: IntakeStep) -> some View {
        HStack {
            Label(s.title, systemImage: s.icon)
            Spacer()
            if model.errors(for: s) > 0 {
                Image(systemName: "exclamationmark.circle.fill").foregroundStyle(.red)
                    .help("\(model.errors(for: s)) problem(s) to fix")
            } else if let c = model.count(s) {
                Text("\(c)").foregroundStyle(.tertiary).monospacedDigit()
            }
        }
        .tag(s)
    }
}
