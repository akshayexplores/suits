#!/usr/bin/env python3
"""Scores a folder of Suits runs against answer_key.json. Usage: score.py <runs-dir> [answer_key.json]"""
import json, sys, glob, os

runs_dir = sys.argv[1]
key = json.load(open(sys.argv[2] if len(sys.argv) > 2 else os.path.join(os.path.dirname(__file__), "answer_key.json")))
runs = [json.load(open(f)) for f in sorted(glob.glob(os.path.join(runs_dir, "run-*", "outcome.json")))]
runs = [r for r in runs if r.get("config", {}).get("whatIfId") is None]
n = len(runs)
i8 = [i for i in key["issues"] if i["id"] == "I8"]
actual_award = i8[0].get("award") if i8 else None
actual_net = key["outcome"].get("netToClaimantForScoring")

def pct_rank(xs, v):
    if not xs: return None
    below = sum(1 for x in xs if x < v); equal = sum(1 for x in xs if x == v)
    return 100.0 * (below + 0.5 * equal) / len(xs)

rows, briers, hits, briers_partial = [], [], [], []
for iss in key["issues"]:
    if iss.get("winner") is None:
        rows.append({"id": iss["id"], "decided": None, "note": "not scored"}); continue
    wins = [r2["winner"] for r in runs for r2 in r.get("rulings", []) if r2["issueId"] == iss["id"]]
    decided = len(wins)
    p = sum(1 for w in wins if w == "P1") / decided if decided else None
    y = 1.0 if iss["winner"] == "P1" else 0.0
    row = {"id": iss["id"], "decided": decided, "pP1": p, "actual": iss["winner"]}
    if p is not None:
        row["brier"] = (p - y) ** 2; briers.append(row["brier"])
        row["hit"] = (p >= 0.5) == (y == 1.0); hits.append(row["hit"])
        yp = 0.5 if iss.get("partial") and iss["id"] == "I4" else y
        briers_partial.append((p - yp) ** 2)
    rows.append(row)

awards = [r2["awardedAmount"]["amount"] for r in runs for r2 in r.get("rulings", [])
          if r2["issueId"] == "I8" and r2["winner"] == "P1" and r2.get("awardedAmount")]
nets = [r["netAwardToClaimant"]["amount"] for r in runs if r.get("netAwardToClaimant")]
gates = [(r["runIndex"], r.get("endReason"), r.get("endedAt")) for r in runs if r.get("endReason") != "decision"]
out = {
    "runs": n,
    "issues": rows,
    "meanBrier": sum(briers) / len(briers) if briers else None,
    "meanBrierI4Half": sum(briers_partial) / len(briers_partial) if briers_partial else None,
    "hitRate": sum(hits) / len(hits) if hits else None,
    "I8awards": sorted(awards),
    "actualAward": actual_award,
    "awardPercentile": pct_rank(awards, actual_award) if actual_award else None,
    "nets": sorted(nets),
    "actualNet": actual_net,
    "netPercentile": pct_rank(nets, actual_net) if actual_net is not None else None,
    "medianNet": sorted(nets)[len(nets) // 2] if nets else None,
    "endedEarly": gates,
    "costUSD": sum(r.get("costUSD", 0) for r in runs),
}
print(json.dumps(out, indent=2))
