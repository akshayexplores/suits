import json, os, re, sys, glob, shutil
B = os.environ.get("PARTS_DIR", "build")  # folder holding parts/A.json … D.json, the extracted judgment sections
OUT = sys.argv[1]
parts = {L: json.load(open(f"{B}/parts/{L}.json")) for L in "ABCD" if os.path.exists(f"{B}/parts/{L}.json")}
print("parts:", list(parts))
G = lambda a: {"amount": float(a), "currency": "GBP"}

ISSUES = [
 ("I1", "Time bar: are the claims deemed withdrawn because proceedings were not served by 14 February 2023?", "procedural", "P2", True, None, [],
  "Defendants: the warranty and indemnity claims are deemed withdrawn under Schedule 5 paragraph 1.4.1, so the claim fails in full."),
 ("I2", "Notification: were the warranty claims notified with sufficient particularity?", "defence", "P2", False, None, [],
  "Defendants: the warranty claims (or those based on warranties not named in the notices) were not validly notified and are barred."),
 ("I3", "Does the Funding Indemnity preclude a warranty claim for the Clawback?", "defence", "P2", False, None, [],
  "Defendants: the Funding Indemnity is the Claimant's exclusive remedy for the Clawback; no warranty claim lies."),
 ("I4", "Vendors' knowledge: were the Vendors aware of the matters making the knowledge-qualified warranties untrue?", "claim", "P1", False, None, [],
  "Claimant: a finding that the Vendors knew of the non-compliance, so the knowledge-qualified warranties were breached."),
 ("I5", "Disclosure: were the matters giving rise to the claims Disclosed?", "defence", "P2", False, None, [],
  "Defendants: the matters were fairly disclosed, so no warranty claim lies."),
 ("I6", "Breach: were the warranties relied on untrue at the SPA date?", "claim", "P1", False, None, ["I1", "I2", "I3", "I5", "I7"],
  "Claimant: a finding that the Key Warranty and the other warranties relied on were breached."),
 ("I7", "Purchaser's knowledge: did the Claimant have actual knowledge of the matters giving rise to the claims?", "defence", "P2", False, None, [],
  "Defendants: the Claimant had actual knowledge and awareness of the relevant matters, so the Defendants are not liable."),
 ("I8", "Loss and quantum: the diminution in the value of the shares (including whether the warranty claim is worth more than the indemnity claim)", "quantum", "P1", False, 10180040, ["I6"],
  "Claimant: damages of £10,180,040, alternatively such sum as the court assesses. Defendants: no loss beyond the £783,325 paid under the Funding Indemnity."),
 ("I10", "Is the claim capped at the £6,862,240 estimate given in the notification?", "defence", "P2", False, None, [],
  "Defendants: any recovery is capped at the notified estimate of £6,862,240."),
 ("I11", "Limitation cap: which Schedule 5 cap applies, and what is each Vendor's maximum liability?", "defence", "P2", False, None, [],
  "Defendants: each Vendor's liability is capped by reference to the consideration that Vendor received, at the lower indemnity-claim level if applicable."),
 ("I12", "Mitigation: did the Claimant fail to mitigate its loss?", "defence", "P2", False, None, [],
  "Defendants: damages should be reduced for failure to mitigate."),
 ("I13", "Counterclaim: are the Defendants entitled to repayment of the £783,325 paid under the Funding Indemnity?", "counterclaim", "P2", False, 783325, ["I1"],
  "Defendants: repayment of £783,325 with interest, on the footing that the indemnity claim is deemed withdrawn."),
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
  "schemaVersion": 1, "id": "learning-curve-backtest",
  "title": "Harbourside Education Group Ltd v Pritchard and Doran (back-test)",
  "supervision": {"supervisingLawyer": "", "counselDirectedAttestation": False, "clientConsentToAI": False,
                  "clientProhibitsAI": False, "fictional": False, "publicRecord": True},
  "forum": {"forumId": "ewhc-comm", "seat": "London", "governingLaw": "English law", "language": "English",
            "decisionMaker": "single_judge", "pinnedDecisionMakers": [], "stage": "pre_hearing"},
  "ourSide": "P1", "amountInDispute": G(10180040 + 783325),
  "parties": [
    {"id": "P1", "name": "Harbourside Education Group Ltd", "role": "claimant", "type": "company",
     "goals": ["Recover damages for breach of warranty of £10,180,040 for the over-claimed funding's effect on the price paid",
               "Defeat the time-bar, notification and knowledge defences", "Defeat the counterclaim for repayment of the £783,325 indemnity payment"],
     "constraints": ["Has already received £783,325 under the Funding Indemnity and must elect between indemnity and warranty recovery",
                     "Its own knowledge from due diligence and the Data Room is in issue"],
     "riskAppetite": "medium", "counsel": "the Claimant's solicitors and counsel",
     "solvencyNote": "Trading education group; no solvency concerns stated in the record."},
    {"id": "P2", "name": "Owen Pritchard and Carys Doran (the Vendors)", "role": "respondent", "type": "individual",
     "goals": ["Have the claim declared deemed withdrawn for late service", "Limit any liability to the Funding Indemnity already paid",
               "Recover the £783,325 paid under the Funding Indemnity"],
     "constraints": ["Ms Doran received only £840,650.40 of the consideration", "Mr Pritchard ran the Company and is the main factual witness on the funding practices"],
     "riskAppetite": "medium", "counsel": "the Defendants' solicitors and counsel",
     "solvencyNote": "Individuals who received the £16,813,008 consideration in the proportions 95% / 5%."}],
  "issues": issues, "facts": facts, "documents": docs, "witnesses": witnesses, "offers": [],
  "budget": {"ourSpentToDate": G(1200000), "ourCostToCompletion": G(900000),
             "theirEstimatedCostToCompletion": G(1600000), "tribunalAndInstitutionFees": G(10000)},
  "objective": {"question": "How is the court likely to decide each of the agreed issues, and what damages is the Claimant likely to recover?",
                "successDefinition": "A probability for each agreed issue and a distribution of the damages award and net recovery, with the main vulnerabilities on each side."},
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
