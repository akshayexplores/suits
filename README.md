# Suits

A Mac app for stress-testing a corporate dispute before you commit to it. You describe the case. Suits then runs it many times as a simulated proceeding: counsel for each side, witnesses, and a judge or tribunal, all played by Claude through the Claude Code CLI. The report shows how often you win, which issues decide the case, the other side's likely playbook, and a settlement range.

**Suits is not legal advice.** Its results are a structured way to think about a case, not a prediction. Use it with a qualified lawyer.

## Features

- **Forums:**
  - ICC, LCIA and SIAC arbitration;
  - the English Commercial Court and US federal court;
  - a German regional court (Landgericht) and DIS arbitration;
  - an Indian commercial court, arbitration seated in India, and the National Company Law Tribunal (NCLT) for shareholder oppression petitions.

  Each forum has its own stages, decision rule, costs rule and standard of proof, plus sourced statistics. In German courts the judge questions the witnesses first, as German procedure requires; counsel then ask supplementary questions. The share of legal costs the winner recovers is a planning assumption for each forum, and you can change it for a matter under Money and offers.
- **Quick and full runs.** Quick runs skip the hearing and use only the presiding decision-maker. Full runs add witness examination and the whole bench or tribunal, and cost about five times as much.
- **Guided intake for non-lawyers.** "Describe your dispute" drafts the parties, issues, facts and witnesses from a plain description, with plain-language help on every screen.
- **Law packs.** German and Indian packs summarise the key statutory provisions and link to the official texts. A referee strikes any statute or case the simulated lawyers cite that is not in the matter's authorities folder.
- **Results.** Win rates by issue, money outcomes net of costs, weaknesses, and runs you can replay, plus a plain-words summary.
- **Compliance gate.** Real client matters require a supervising lawyer and an API key or a Team/Enterprise plan. Fictional or public-record matters can run on a personal sign-in.

## Requirements

macOS 14 or later, Swift 6 (Xcode or the Command Line Tools), and the [Claude Code CLI](https://claude.com/claude-code), signed in.

## Build and run

```bash
swift build
swift run suits-selftest        # prints "all self-tests passed"
scripts/make-app.sh             # builds build/Suits.app
open build/Suits.app
```

## Command line

```bash
swift run suits validate Fixtures/icc-earnout
swift run suits run Fixtures/icc-earnout --mock --limit 2            # offline wiring check
swift run suits import my-matter contract.pdf invoices.docx          # add documents to the record first
swift run suits draft my-matter --text description.txt --fictional  # then draft the case from a description
```

## Repository layout

- `Sources/SuitsCore`: the engine (forums, orchestrator, referee, report writer, intake, law packs).
- `Sources/SuitsApp`: the SwiftUI app.
- `Sources/suits`: the command-line tool.
- `Sources/suits-selftest`: the self-tests.
- `Fixtures/icc-earnout`: a fully fictional sample matter, with a 10-run result.
- `Backtest/`: a blind back-test against a published English judgment (Learning Curve (NE) Group Ltd v Lewis & Probert [2025] EWHC 1889 (Comm)). Includes the anonymised record and, kept separately, the answer key and scoring script.

## Licence

MIT. See [LICENSE](LICENSE).
