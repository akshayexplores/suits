import Foundation
import SuitsCore

/// Law packs, German and Indian citation checks, and the intake assistant's mapping.
func guidedSelfTests(_ base: MatterFolder) async -> [String] {
    var f: [String] = []
    func expect(_ c: Bool, _ m: String) { if !c { f.append(m) } }

    var withLaw = base
    withLaw.authorities = ["pack": "## § 43 GmbHG — Liability of managing directors\n## Section 73 of the Indian Contract Act, 1872"]
    let ref = Referee(folder: withLaw, excluded: [])
    func reasons(_ text: String) -> [String] { ref.check(text: text, citations: [], phase: .pleadings).strikeReasons }
    expect(reasons("Liable under § 43 Abs. 2 GmbHG.").isEmpty, "a supplied German section verifies its subsections")
    expect(!reasons("Liable under § 826 BGB.").isEmpty, "an unsupplied German section is struck")
    expect(reasons("Damages under the Indian Contract Act, 1872.").isEmpty, "a supplied Indian Act verifies")
    expect(!reasons("Barred under the Limitation Act, 1963.").isEmpty, "an unsupplied Indian Act is struck")
    expect(!reasons("See (2019) 15 SCC 131.").isEmpty, "an SCC citation must be supplied")

    // Every catalogue forum has the fields the app shows, and law packs name their sources.
    for p in ForumCatalog.all {
        expect(!p.plainSummary.isEmpty, "\(p.id) has a plain summary")
        expect(p.costRecovery > 0 && p.costRecovery <= 1, "\(p.id) cost recovery in range")
        for r in p.baseRates { expect(!r.source.isEmpty, "\(p.id) base rate \(r.key) has a source") }
    }
    for pack in LawPacks.all {
        expect(pack.provisionCount >= 5, "\(pack.id) has provisions")
        expect(pack.body.contains("http"), "\(pack.id) links its official sources")
    }

    // The real packs verify what they cover, and only that.
    var packed = base
    packed.authorities = Dictionary(uniqueKeysWithValues: LawPacks.all.map { ($0.fileName, $0.body) })
    let pr = Referee(folder: packed, excluded: [])
    func packReasons(_ t: String) -> [String] { pr.check(text: t, citations: [], phase: .pleadings).strikeReasons }
    for cite in ["§ 43 Abs. 4 GmbHG", "§ 823 Abs. 2 BGB", "§ 266 StGB", "§ 287 ZPO", "§ 93 AktG", "§ 818 BGB",
                 "the Companies Act, 2013", "the Bharatiya Nyaya Sanhita, 2023", "the Limitation Act, 1963"] {
        expect(packReasons("Relying on \(cite).").isEmpty, "law packs verify \(cite)")
    }
    expect(!packReasons("Relying on § 999 BGB.").isEmpty, "law packs do not verify a section they lack")
    expect(ForumCatalog.all.filter { $0.country == "india" }.count == 3, "three Indian forums")
    if let nclt = ForumCatalog.profile("in-nclt") {
        expect(!nclt.isArbitration, "the NCLT is a statutory tribunal, not an arbitration")
        expect(nclt.fittingDecisionMaker(.singleJudge) == .threeMemberTribunal, "the NCLT always sits as a bench")
        expect(nclt.courtPanel.count == 3 && nclt.costRecovery == 0.1, "NCLT bench and cost assumption")
        var nm = Matter.blank(id: "n", title: "n"); nm.forum.forumId = "in-nclt"; nm.forum.decisionMaker = .threeMemberTribunal
        var rng = SeededRNG(seed: 1)
        let dms = Variation.decisionMakers(nm.forum, &rng)
        expect(dms.map(\.role).first == "judicial member" && dms[1].role == "technical member", "NCLT bench uses its own members")
    } else { f.append("in-nclt forum exists") }
    for p in ForumCatalog.all { for r in p.baseRates {
        expect(r.unit == "share" ? r.display.hasSuffix("%") : r.display.hasSuffix(r.unit), "\(p.id) \(r.key) displays in its unit (\(r.display))")
    } }
    expect(ForumCatalog.profile("in-arb")!.isArbitration && !ForumCatalog.profile("in-commercial")!.isArbitration, "arbitration flag")
    for cite in ["s.241 Companies Act, 2013", "s.430 Companies Act, 2013", "2021 INSC 217"] {
        expect(packReasons("Relying on \(cite).").isEmpty, "law packs verify \(cite)")
    }
    expect(ForumCatalog.all.allSatisfy { !LawPacks.forCountry($0.country).isEmpty || !["germany", "india"].contains($0.country) },
           "German and Indian forums have a law pack")

    // A matter's own cost-recovery figure overrides the forum's planning assumption, and changes the costs shifted.
    var cr = base.matter
    cr.forum.forumId = "in-commercial"
    expect(ForumCatalog.effective(for: cr)?.costRecovery == 0.2, "no override: the forum assumption is used")
    cr.forum.costRecovery = 0.6
    expect(ForumCatalog.effective(for: cr)?.costRecovery == 0.6, "override applied")
    cr.budget.ourCostToCompletion = Money(1_000_000, cr.currency); cr.budget.theirEstimatedCostToCompletion = Money(1_000_000, cr.currency)
    let hi = Netting.costs(matter: cr, forum: ForumCatalog.effective(for: cr)!, endedAt: .decision, net: 5_000_000, aborted: false)
    cr.forum.costRecovery = nil
    let lo = Netting.costs(matter: cr, forum: ForumCatalog.effective(for: cr)!, endedAt: .decision, net: 5_000_000, aborted: false)
    let hiS = hi.costsShifted.values.map { abs($0.amount) }.max() ?? 0, loS = lo.costsShifted.values.map { abs($0.amount) }.max() ?? 0
    expect(hiS > loS, "a higher recovery shifts more costs (\(hiS) vs \(loS))")

    // An outdated installed pack is refreshed when packs are installed again.
    let tmp = FileManager.default.temporaryDirectory.appendingPathComponent("suits-pack-\(UUID().uuidString)")
    if let inPack = LawPacks.forCountry("india").first {
        try? LawPacks.install(inPack, into: tmp)
        let file = tmp.appendingPathComponent("authorities").appendingPathComponent(inPack.fileName)
        try? "# old pack".write(to: file, atomically: true, encoding: .utf8)
        expect(LawPacks.isOutdated(inPack, in: tmp), "an old pack copy is detected")
        var im = Matter.blank(id: "p", title: "p"); im.forum.forumId = "in-nclt"
        IntakeAssistant.installPacks(for: im, in: tmp)
        expect(!LawPacks.isOutdated(inPack, in: tmp), "installing again refreshes an old pack copy")
    }
    try? FileManager.default.removeItem(at: tmp)

    // The intake assistant's draft maps onto a valid matter.
    let (draft, _) = try! await MockBackend().structured(
        LLMRequest(kind: .intake, purpose: "test", model: "x", systemPrompt: "", userPrompt: "", schema: nil),
        as: IntakeAssistant.Draft.self, log: nil)
    var m = Matter.blank(id: "t", title: "t")
    IntakeAssistant.apply(draft, to: &m)
    expect(m.parties.count == 2 && m.parties[0].role == .claimant, "draft gives a claimant and a respondent")
    expect(m.currency == "EUR" && m.amountInDispute.currency == "EUR", "draft currency applied")
    expect(m.issues.first?.elements.first?.id == "I1.E1", "draft issue elements get ids")
    expect(m.facts.first?.id == "F01", "draft facts get ids")
    expect(m.budget.ourCostToCompletion.amount == 30000 && m.budget.ourCostToCompletion.currency == "EUR", "draft cost estimates applied")
    expect(IntakeAssistant.shortName("Brightline GmbH (Munich), acting on a resolution of its sole shareholder Brightline Technologies Pvt Ltd") == "Brightline GmbH",
           "long party names are cut to the legal name")
    expect(IntakeAssistant.shortName("Former managing director") == "Former managing director", "short party names are kept")
    return f
}
