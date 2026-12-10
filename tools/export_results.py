#!/usr/bin/env python3
"""Export the audit as CSV/JSON for readers who do not run Lean."""
import collections, csv, json, pathlib

ROOT = pathlib.Path(__file__).resolve().parent.parent
RESULTS = ROOT / "results"

READING = [
    # law key, law title, source article, target article, quoted phrase, target's actual phrase
    ("immigration", "出入国管理及び難民認定法", "13条7項", "41条1項", "但し", "ただし"),
    ("railway_rule", "鉄道事業法施行規則", "46条", "45条の2（前条）", "前条第二項第一号", "45条の2は1項のみ"),
    ("care_rule", "介護保険法施行規則", "181条", "158条", "六月三十日", "六月二十日"),
    ("care_order", "介護保険法施行令", "57条", "42条", "同条第二項に規定する特別徴収対象被保険者", "同条第五項に規定する特別徴収対象被保険者"),
    ("drug_qms_rule", "医薬品、医薬部外品、化粧品及び再生医療等製品の品質管理の基準に関する省令", "21条", "10条", "第十八条第二項", "第十八条第三項"),
    ("device_qms_rule", "医療機器及び体外診断用医薬品の製造管理及び品質管理の基準に関する省令", "83条", "55条", "法第六十八条の二第一項", "法第六十八条の二の六第一項"),
    ("eia_rule", "環境影響評価法施行規則", "19条の3", "1条の2", "範囲と想定される", "範囲であると想定される"),
    ("gas_accounting_rule", "ガス事業託送供給収支計算規則", "10条", "6条", "第十五条第四項の表第十一号", "第二十一条第四項の表第十一号"),
    # tax laws (research/tax-civil-findings.md, LawJP/TaxCivil.lean)
    ("local_tax", "地方税法", "603条の2の2第2項", "601条2項", "（本項の規定により…以下本項において同じ。）", "（この項の規定により…以下この項において同じ。）"),
    ("tax_special_measures", "租税特別措置法", "87条の5第2項", "85条2項", "当該譲渡に係る同条第一項に規定する対価の額", "当該譲渡に係る対価の額（同条第一項に規定する対価の額をいう。…）"),
    ("tax_special_measures", "租税特別措置法", "88条の3第2項", "85条2項", "当該譲渡に係る同条第一項に規定する対価の額", "当該譲渡に係る対価の額（同条第一項に規定する対価の額をいう。…）"),
    # laws added in research/outside-corpus.md (LawJP/OutsideCorpus.lean)
    ("local_tax_order", "地方税法施行令", "54条の48の2第1項（表）", "54条の42第1項・第3項", "以下本項（、第三項及び第八項）において同じ", "以下この項（、第三項及び第八項）において同じ"),
]

def main():
    RESULTS.mkdir(exist_ok=True)
    d = json.loads((ROOT / "data" / "corpus.json").read_text())
    refs = d["refs"]
    main = [r for r in refs if not r["from_suppl"]]
    summary = {
        "source": "https://laws.e-gov.go.jp/api/2/law_data/{lawId}?law_full_text_format=xml",
        "revisions": "data/laws.json (revision_id per law)",
        "snapshot": "2026-12-09 (8 laws added 2026-12-10)",
        "laws": len(d["articles"]),
        "main_articles": sum(len(v) for v in d["articles"].values()),
        "supplementary_articles": sum(len(v) for v in d["supplementary"].values()),
        "references": len(refs),
        "references_by_status": dict(collections.Counter(r["status"] for r in refs)),
        "main_references": len(main),
        "main_references_by_status": dict(collections.Counter(r["status"] for r in main)),
        "raw_faults": sum(1 for r in refs if r["status"] in ("missing", "deleted")),
        "references_to_parent": sum(1 for r in refs if r.get("via") == "parent"),
        "main_references_to_parent_by_status": dict(collections.Counter(
            r["status"] for r in main if r.get("via") == "parent")),
        "reading_faults_verified_in_lean": len(READING),
        "reference_faults_verified": 2,
        "laws_by_articles": {k: len(v) for k, v in d["articles"].items()},
    }
    (RESULTS / "summary.json").write_text(json.dumps(summary, ensure_ascii=False, indent=2) + "\n")

    with (RESULTS / "references.csv").open("w", newline="") as f:
        w = csv.writer(f)
        w.writerow(["law", "from", "from_supplementary", "target_law", "target", "status", "via"])
        for r in refs:
            w.writerow([r["law"], r["from"], r["from_suppl"], r["target_law"], r["text"], r["status"], r.get("via", "")])

    with (RESULTS / "faults.csv").open("w", newline="") as f:
        w = csv.writer(f)
        w.writerow(["law", "from", "from_supplementary", "target_law", "target", "status", "context"])
        for r in refs:
            if r["status"] in ("missing", "deleted"):
                w.writerow([r["law"], r["from"], r["from_suppl"], r["target_law"], r["text"], r["status"], r["context"]])

    with (RESULTS / "reading-faults.csv").open("w", newline="") as f:
        w = csv.writer(f)
        w.writerow(["law", "title", "source", "target", "quoted", "target_actual"])
        w.writerows(READING)
    print("wrote", RESULTS / "summary.json", "and CSVs")

if __name__ == "__main__":
    main()
