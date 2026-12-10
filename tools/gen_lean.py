#!/usr/bin/env python3
"""Generate the Lean data layer from data/corpus.json."""
import json, pathlib

ROOT = pathlib.Path(__file__).resolve().parent.parent
OUT = ROOT / "LawJP"
KEYS = ["constitution","civil","penal","companies","civil_procedure","criminal_procedure",
        "labor_standards","road_traffic","national_tax","administrative_procedure",
        "local_tax","land_lease","consumer_contract","family_registry","nationality","labor_contract",
        "immigration","railway_rule","care_rule","care_order","drug_qms_rule","device_qms_rule",
        "eia_rule","gas_accounting_rule","diet","election",
        "income_tax","corporation_tax","consumption_tax","tax_special_measures","tax_collection",
        "railway","care_insurance","pmd_act","eia","gas_business",
        "inheritance_tax","national_tax_order","local_tax_order","tax_collection_order",
        "local_autonomy","gi_act","digital_admin","industrial_tech",
        "petroleum_coal_tax","local_corporation_tax","admin_appeal","gasoline_tax",
        "local_gasoline_tax","liquor_tax","land_value_tax","provisional_registration"]

def q(s):
    return '"' + s.replace("\\", "\\\\").replace('"', '\\"').replace("\n", "\\n") + '"'

def article(a):
    return ("  { law := %s, num := %s, title := %s, caption := %s, text := %s, deleted := %s, supplementary := %s, paragraphs := %d }"
            % (q(a["law"]), q(a["num"]), q(a["title"]), q(a["caption"]), q(a["text"]),
               "true" if a["deleted"] else "false", "true" if a["supplementary"] else "false",
               a.get("paragraphs", 0)))

def ref(r):
    return ("  { law := %s, fromNum := %s, targetLaw := %s, targetNum := %s, status := .%s, supplementary := %s }"
            % (q(r["law"]), q(r["from"]), q(r["target_law"]), q(r["text"]), r["status"],
               "true" if r["from_suppl"] else "false"))

def main():
    d = json.loads((ROOT / "data" / "corpus.json").read_text())
    (OUT / "Corpus").mkdir(parents=True, exist_ok=True)
    for key in KEYS:
        arts = d["articles"][key] + d["supplementary"][key]
        body = "[\n" + ",\n".join(article(a) for a in arts) + "\n]"
        (OUT / "Corpus" / (key.title().replace("_", "") + ".lean")).write_text(
            "import LawJP.Kernel\n\nset_option maxRecDepth 1000000\nset_option maxHeartbeats 0\n\nnamespace LawJP.Corpus.%s\n\nopen LawJP\n\n"
            "def articles : List Article :=\n%s\n\nend LawJP.Corpus.%s\n" % (key.title().replace("_", ""), body, key.title().replace("_", "")))
    refs = "[\n" + ",\n".join(ref(r) for r in d["refs"]) + "\n]"
    (OUT / "Refs.lean").write_text(
        "import LawJP.Kernel\n\nset_option maxRecDepth 1000000\nset_option maxHeartbeats 0\n\nnamespace LawJP\n\n/-- Every 第N条 reference read from the corpus, with its resolution status. -/\n"
        "def refs : List Ref :=\n%s\n\nend LawJP\n" % refs)
    faults = [r for r in d["refs"] if r["status"] in ("missing", "deleted")]
    fbody = "[\n" + ",\n".join(ref(r) for r in faults) + "\n]"
    (OUT / "Faults.lean").write_text(
        "import LawJP.Refs\n\nset_option maxRecDepth 1000000\nset_option maxHeartbeats 0\n\nnamespace LawJP\n\n/-- Main-provision and supplementary references that fail to resolve. -/\n"
        "def faults : List Ref :=\n%s\n\nend LawJP\n" % fbody)
    print("articles files:", len(KEYS), "refs:", len(d["refs"]), "faults:", len(faults))

if __name__ == "__main__":
    main()
