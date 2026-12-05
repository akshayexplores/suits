import SwiftUI
import SuitsCore

/// Guidance banner at the top of each step.
struct StepHeader: View {
    let step: IntakeStep
    @StateObject private var open = Local(false)
    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(step.title).font(.title2.weight(.semibold))
            Text(step.guidance).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true).frame(maxWidth: 720, alignment: .leading)
            DisclosureGroup(isExpanded: $open.value) {
                Text(step.plainHelp).fixedSize(horizontal: false, vertical: true).frame(maxWidth: 720, alignment: .leading)
                    .padding(.top, 4)
            } label: {
                Label("New to this? In plain words", systemImage: "lightbulb").font(.callout)
            }
        }
    }
}

/// Every step's page: the header at the top left, then the step's content. Keeps form steps and
/// list steps aligned the same way.
struct StepPage<Content: View>: View {
    let step: IntakeStep
    /// Form pages: align the header with the grouped form's centred column.
    var form = false
    @ViewBuilder let content: Content
    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            if form {
                StepHeader(step: step)
                    .padding(.horizontal, 10)
                    .frame(maxWidth: 704, alignment: .leading)
                    .frame(maxWidth: .infinity)
                    .padding(.horizontal, 20).padding(.top, 18)
            } else {
                StepHeader(step: step)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.horizontal, 20).padding(.top, 18).padding(.bottom, 10)
            }
            content
        }
    }
}

/// A status line whose meaning is carried by the icon's colour; the text stays readable in the primary colour.
struct StatusLabel: View {
    let text: String
    let symbol: String
    let tint: Color
    init(_ text: String, _ symbol: String, _ tint: Color) { self.text = text; self.symbol = symbol; self.tint = tint }
    var body: some View {
        Label { Text(text).fixedSize(horizontal: false, vertical: true) } icon: { Image(systemName: symbol).foregroundStyle(tint) }
    }
}

/// A list of strings edited as one item per line.
struct LinesField: View {
    let title: String
    let prompt: String
    @Binding var items: [String]
    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title)
            TextField(prompt, text: Binding(
                get: { items.joined(separator: "\n") },
                set: { items = $0.components(separatedBy: "\n").map { $0.trimmingCharacters(in: .whitespaces) }.filter { !$0.isEmpty } }),
                      axis: .vertical)
                .lineLimit(2...8)
                .textFieldStyle(.roundedBorder)
            Text("One per line").font(.caption).foregroundStyle(.tertiary)
        }
    }
}

/// An amount in the matter's currency.
struct AmountField: View {
    let title: String
    @Binding var amount: Double
    let currency: String
    var body: some View {
        LabeledContent(title) {
            HStack {
                TextField(title, value: $amount,
                          // Fixed grouping whatever the Mac's region: lakh and crore for rupees, thousands otherwise.
                          format: .number.precision(.fractionLength(0)).locale(Locale(identifier: currency == "INR" ? "en_IN" : "en_US")))
                    .labelsHidden().multilineTextAlignment(.trailing).frame(maxWidth: 180)
                Text(currency).foregroundStyle(.secondary)
            }
        }
    }
}

/// Several choices from a fixed list, shown as checkboxes.
struct MultiChoice: View {
    let title: String
    let options: [(String, String)]
    @Binding var selection: [String]
    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title)
            if options.isEmpty {
                Text("Nothing to choose from yet").foregroundStyle(.tertiary)
            }
            ForEach(options, id: \.0) { id, label in
                Toggle(label, isOn: Binding(
                    get: { selection.contains(id) },
                    set: { on in
                        if on { if !selection.contains(id) { selection.append(id) } } else { selection.removeAll { $0 == id } }
                    }))
                .toggleStyle(.checkbox)
            }
        }
    }
}

extension Binding where Value == String? {
    /// Edits an optional string, with empty meaning nil.
    var orEmpty: Binding<String> {
        Binding<String>(get: { wrappedValue ?? "" }, set: { wrappedValue = $0.isEmpty ? nil : $0 })
    }
}

extension Binding where Value == Money? {
    /// Edits an optional amount, with zero meaning nil.
    func amount(currency: String) -> Binding<Double> {
        Binding<Double>(get: { wrappedValue?.amount ?? 0 },
                        set: { wrappedValue = $0 == 0 ? nil : Money($0, currency) })
    }
}

/// Master list on the left, editor on the right, with add and delete.
struct MasterDetail<Item: Identifiable, Row: View, Detail: View>: View where Item.ID == String {
    @Binding var items: [Item]
    @Binding var selection: String?
    let addTitle: String
    let add: () -> Item
    @ViewBuilder let row: (Item) -> Row
    @ViewBuilder let detail: (Binding<Item>) -> Detail

    var body: some View {
        HStack(spacing: 0) {
            VStack(spacing: 0) {
                List(selection: $selection) {
                    ForEach(items) { item in row(item).tag(item.id) }
                }
                Divider()
                HStack {
                    Button { let n = add(); items.append(n); selection = n.id } label: { Label(addTitle, systemImage: "plus") }
                    Spacer()
                    Button(role: .destructive) {
                        if let s = selection { items.removeAll { $0.id == s }; selection = items.first?.id }
                    } label: { Image(systemName: "trash") }
                    .disabled(selection == nil)
                    .help("Delete the selected entry")
                }
                .buttonStyle(.borderless).padding(8)
            }
            .frame(width: 280)
            Divider()
            Group {
                if let s = selection, let i = items.firstIndex(where: { $0.id == s }) {
                    detail($items[i])
                } else {
                    ContentUnavailableView("Nothing selected", systemImage: "sidebar.left",
                                           description: Text("Choose an entry on the left, or add one."))
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
        .onAppear { if selection == nil { selection = items.first?.id } }
    }
}

extension Issue: Identifiable {}
extension Fact: Identifiable {}
extension Witness: Identifiable {}
extension DocumentRef: Identifiable {}
extension Offer: Identifiable {}
extension WhatIf: Identifiable {}
extension Element: Identifiable {}

/// Local view state. Stands in for @State, whose macro plugin is missing from the Command Line Tools toolchain.
final class Local<T>: ObservableObject {
    @Published var value: T
    init(_ value: T) { self.value = value }
}

extension String {
    /// Cuts at a word boundary and adds an ellipsis, so labels never end mid-word.
    func shortened(_ max: Int) -> String {
        guard count > max else { return self }
        let cut = prefix(max)
        let head = cut.lastIndex(of: " ").map { cut[..<$0] } ?? cut
        return head.trimmingCharacters(in: .punctuationCharacters.union(.whitespaces)) + "…"
    }
}
