import json, os, re, sys, glob, shutil
B = os.environ.get("HBUILD", "hbuild")  # working folder with parts/ and record/ from the extraction step
OUT = sys.argv[1]
parts = {L: json.load(open(f"{B}/parts/{L}.json")) for L in "H" if os.path.exists(f"{B}/parts/{L}.json")}
print("parts:", list(parts))
G = lambda a: {"amount": float(a), "currency": "USD"}

ISSUES = [
 ("I1", "Do the Clause 20 notice provisions apply to the earn-out Determinations, so that neither the Year 1 nor the Year 2 Determination was validly served?", "claim", "P1", False, None, [],
  "Claimants: a declaration that Clause 20 applies to Determinations and that neither the Year 1 nor the Year 2 Determination was validly served."),
 ("I2", "Election: did the Claimants elect to treat the Determinations as valid?", "defence", "P2", False, None, [],
  "Defendant: the Claimants elected to treat the Determinations as validly served and cannot now rely on any defect."),
 ("I3", "Estoppel (Year 1): are the Claimants estopped from relying on the invalidity of the Year 1 Determination?", "defence", "P2", False, None, [],
  "Defendant: the Claimants are estopped from denying that the Year 1 Determination was validly served."),
 ("I4", "Estoppel (Year 2): are the Claimants estopped from relying on the invalidity of the Year 2 Determination?", "defence", "P2", False, None, [],
  "Defendant: the Claimants are estopped from denying that the Year 2 Determination was validly served."),
 ("I5", "If a Determination was (or must be treated as) validly served: was a valid, timely Dispute Notice served, and is the Defendant precluded from relying on its absence?", "defence", "P2", False, None, [],
  "Defendant: no valid Dispute Notice was served in time, so the Determinations are final and binding."),
 ("I6", "Relief for Year 1: specific performance of the Schedule 10 Dispute Resolution Procedure and declarations", "claim", "P1", False, None, ["I1", "I2", "I3", "I5"],
  "Claimants: an order that the parties commence and engage in the Dispute Resolution Procedure for Year 1, and declarations."),
 ("I7", "Relief for Year 2: specific performance of the Schedule 10 Dispute Resolution Procedure and declarations, despite delay", "claim", "P1", False, None, ["I1", "I2", "I4", "I5"],
  "Claimants: an order that the parties commence and engage in the Dispute Resolution Procedure for Year 2, and declarations. Defendant: relief refused for delay, laches and prejudice."),
]
elements = {}
for L, p in parts.items():
    for iss in p.get("issues", []):
        elements.setdefault(iss["id"], []).extend(iss.get("elements", []))
issues = []
for (iid, title, kind, burden, disp, amt, deps, relief) in ISSUES:
    els = elements.get(iid) or [{"id": f"{iid}.E1", "text": title}]
    issues.append({"id": iid, "title": title, "kind": kind, "burdenOn": burden, "elements": els,
                   "reliefSought": relief, "amount": G(amt) if amt else None, "dependsOn": deps, "dispositive": disp})
el_ids = {e["id"] for i in issues for e in i["elements"]}
first_el = {i["id"]: i["elements"][0]["id"] for i in issues}

docs, seen = [], set()
for L, p in parts.items():
    for d in p.get("documents", []):
        if d["id"] in seen: continue
        seen.add(d["id"])
        docs.append({"id": d["id"], "title": d["title"], "file": f"record/{d['id']}.md", "kind": d.get("kind", "other"),
                     "date": d.get("date"), "producedBy": d.get("producedBy", "P1"), "strength": int(d.get("strength", 3)),
                     "admissibilityRisk": d.get("admissibilityRisk", "none"), "note": d.get("note", "")})
docs.sort(key=lambda d: d["id"])
doc_paras = {}
for d in docs:
    t = open(f"{B}/record/{d['id']}.md").read()
    doc_paras[d["id"]] = set(int(x) for x in re.findall(r"\[¶(\d+)\]", t))

facts, keymap, problems = [], {}, []
for L, p in parts.items():
    for f in p.get("facts", []):
        n = len(facts) + 1; fid = f"F{n:02d}"; keymap[f.get("key", fid)] = fid
        els = [e for e in f.get("elements", []) if e in el_ids]
        bad = [e for e in f.get("elements", []) if e not in el_ids]
        if bad: problems.append(f"{fid} ({f.get('key')}): unknown elements {bad}")
        for i in f.get("issues", []):
            if i in first_el and first_el[i] not in els: els.append(first_el[i])
        ev = []
        for e in f.get("evidence", []):
            did = e.get("docId") or e.get("doc")
            para = e.get("para")
            if para is None and e.get("anchor"):
                m = re.search(r"¶\s*(\d+)", e["anchor"]); para = int(m.group(1)) if m else None
            if did not in doc_paras: problems.append(f"{fid}: unknown doc {did}"); continue
            if para is not None and int(para) not in doc_paras[did]: problems.append(f"{fid}: {did} has no ¶{para}")
            ev.append({"docId": did, "anchor": f"{did} ¶{para}" if para is not None else did, "relation": e.get("relation", "supports")})
        facts.append({"id": fid, "date": f.get("date"), "text": f["text"], "status": f.get("status", "disputed"),
                      "parties": f.get("parties", ["P1", "P2"]), "elements": els, "evidence": ev})

def surname(n): return re.sub(r"^(Mr|Mrs|Ms|Dr)\.?\s+", "", n).split()[-1]
wit = {}
for L, p in parts.items():
    for w in p.get("witnesses", []):
        k = surname(w["name"])
        cur = wit.setdefault(k, {"name": w["name"], "party": w["party"], "kind": w.get("kind", "fact"), "role": "",
                                 "statementDocId": None, "credibilityRisks": []})
        if len(w.get("role", "")) > len(cur["role"]): cur["role"] = w["role"]
        sd = w.get("statementDoc") or w.get("statementDocId")
        if sd and not cur["statementDocId"] and sd in doc_paras: cur["statementDocId"] = sd
        for c in w.get("credibilityRisks", []):
            if c not in cur["credibilityRisks"]: cur["credibilityRisks"].append(c)
        if w.get("kind") == "expert": cur["kind"] = "expert"
for k, w in wit.items():
    own = [d["id"] for d in docs if k in d["title"] and d["producedBy"] == w["party"]]
    if own: w["statementDocId"] = own[0]
witnesses = []
for i, (k, w) in enumerate(wit.items(), 1):
    knows = [f["id"] for f in facts if k in f["text"] or (w["statementDocId"] and any(e["docId"] == w["statementDocId"] for e in f["evidence"]))]
    witnesses.append({"id": f"W{i}", "name": w["name"], "party": w["party"], "kind": w["kind"], "role": w["role"],
                      "knowsAbout": knows, "statementDocId": w["statementDocId"], "credibilityRisks": w["credibilityRisks"]})

matter = {
  "schemaVersion": 1, "id": "hughes-csc-backtest",
  "title": "Carlisle and others v Meridian Systems Ltd (back-test)",
  "supervision": {"supervisingLawyer": "", "counselDirectedAttestation": False, "clientConsentToAI": False,
                  "clientProhibitsAI": False, "fictional": False, "publicRecord": True},
  "forum": {"forumId": "ewhc-comm", "seat": "London", "governingLaw": "English law", "language": "English",
            "decisionMaker": "single_judge", "pinnedDecisionMakers": [], "stage": "pre_hearing"},
  "ourSide": "P1", "amountInDispute": G(25700000),
  "parties": [
    {"id": "P1", "name": "Ian Carlisle, Dermot Quigley and Sir Peter Ashworth (the Sellers' Representatives)", "role": "claimant", "type": "individual",
     "goals": ["Have the earn-out Determinations declared invalid for want of service under Clause 20",
               "Obtain an order compelling the Defendant to engage in the Schedule 10 Dispute Resolution Procedure for Year 1 and Year 2",
               "Preserve the sellers' chance of recovering Deferred Consideration of up to $25.7m"],
     "constraints": ["Long delay between 2018 and the October 2023 Letter of Claim, explained by lack of funding",
                     "The relief sought is discretionary"],
     "riskAppetite": "medium", "counsel": "the Claimants' solicitors and counsel",
     "solvencyNote": "Representatives of the former shareholders; the record says the delay was due to lack of funding."},
    {"id": "P2", "name": "Meridian Systems Ltd", "role": "respondent", "type": "company",
     "goals": ["Hold the sellers to the Determinations showing that the revenue targets were missed",
               "Avoid reopening the earn-out years through the Dispute Resolution Procedure"],
     "constraints": ["Accepts it did not serve the Determinations in the Clause 20 form if Clause 20 applies",
                     "Lifted its litigation hold on documents"],
     "riskAppetite": "medium", "counsel": "the Defendant's solicitors and counsel",
     "solvencyNote": "Member of a large listed IT services group; no solvency concerns."}],
  "issues": issues, "facts": facts, "documents": docs, "witnesses": witnesses, "offers": [],
  "budget": {"ourSpentToDate": G(600000), "ourCostToCompletion": G(350000),
             "theirEstimatedCostToCompletion": G(500000), "tribunalAndInstitutionFees": G(10000)},
  "objective": {"question": "Will the court order the Defendant to engage in the earn-out Dispute Resolution Procedure, and for which year or years?",
                "successDefinition": "A probability for each issue, separately for Year 1 and Year 2, with the main risks on election, estoppel and delay."},
  "runSettings": {"mode": "quick", "runs": 10, "parallelRuns": 3, "partySwapCheck": True, "whatIfs": [], "seed": 20261206},
}
os.makedirs(f"{OUT}/record", exist_ok=True)
for d in docs: shutil.copy(f"{B}/record/{d['id']}.md", f"{OUT}/record/{d['id']}.md")
json.dump(matter, open(f"{OUT}/matter.json", "w"), indent=2, ensure_ascii=False)
json.dump(keymap, open(f"{B}/keymap.json", "w"), indent=1)
names = []
for L, p in parts.items():
    for nm in p.get("newNames", []): names.append({"part": L, **(nm if isinstance(nm, dict) else {"entry": nm})})
json.dump(names, open(f"{B}/newnames.json", "w"), indent=1, ensure_ascii=False)
print(f"issues {len(issues)} docs {len(docs)} facts {len(facts)} witnesses {len(witnesses)}")
print("witnesses:", [(w['id'], w['name'], w['party'], w['kind'], w['statementDocId'], len(w['knowsAbout'])) for w in witnesses])
print("\n".join(problems[:40]) or "no problems")
