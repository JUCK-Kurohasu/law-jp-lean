#!/usr/bin/env python3
"""Fetch current law XML from the e-Gov Laws API v2 (laws.e-gov.go.jp).

API v2 is used because API v1 (/api/1/lawdata) returned a stale text for
租税特別措置法 on 2026-12-09: it lacked every amendment by 令和八年法律第十二号
(in force from 2026-04-01), while v2 served revision 332AC0000000026_20261201_508AC0000000012.
For the other 30 laws v1 and v2 had identical main provisions.  v2 also names the
revision, which is recorded in data/laws.json.
"""
import base64, json, sys, time, urllib.request, pathlib

LAWS = {
    "constitution": "321CONSTITUTION",
    "civil": "129AC0000000089",
    "penal": "140AC0000000045",
    "companies": "417AC0000000086",
    "civil_procedure": "408AC0000000109",
    "criminal_procedure": "323AC0000000131",
    "labor_standards": "322AC0000000049",
    "road_traffic": "335AC0000000105",
    "national_tax": "337AC0000000066",
    "administrative_procedure": "405AC0000000088",
    "local_tax": "325AC0000000226",
    "land_lease": "403AC0000000090",
    "consumer_contract": "412AC0000000061",
    "family_registry": "322AC0000000224",
    "nationality": "325AC0000000147",
    "labor_contract": "419AC0000000128",
    # laws used by the reading-fault evidence
    "immigration": "326CO0000000319",
    "railway_rule": "362M50000800006",
    "care_rule": "411M50000100036",
    "care_order": "410CO0000000412",
    "drug_qms_rule": "416M60000100136",
    "device_qms_rule": "416M60000100169",
    "eia_rule": "410M50000002037",
    "gas_accounting_rule": "429M60000400023",
    "diet": "322AC1000000079",
    "election": "325AC1000000100",
    # tax laws added for the tax / Civil Code study (research/tax-civil-findings.md)
    "income_tax": "340AC0000000033",
    "corporation_tax": "340AC0000000034",
    "consumption_tax": "363AC0000000108",
    "tax_special_measures": "332AC0000000026",
    "tax_collection": "334AC0000000147",
    # laws the research cites but the corpus lacked (research/outside-corpus.md):
    # the parent acts of the rules above, the cabinet orders behind tax provisions, and
    # acts cited by documented cases
    "railway": "361AC0000000092",
    "care_insurance": "409AC0000000123",
    "pmd_act": "335AC0000000145",
    "eia": "409AC0000000081",
    "gas_business": "329AC0000000051",
    "inheritance_tax": "325AC0000000073",
    "national_tax_order": "337CO0000000135",
    "local_tax_order": "325CO0000000245",
    "tax_collection_order": "334CO0000000329",
    "local_autonomy": "322AC0000000067",
    "gi_act": "426AC0000000084",
    "digital_admin": "414AC0000000151",
    "industrial_tech": "412AC0000000044",
    # laws that the tax acts read across into but the corpus lacked (the 85 target-unresolved
    # rows of the tax / Civil Code study that pointed outside the corpus; research/read-across-targets.md)
    "petroleum_coal_tax": "353AC0000000025",
    "local_corporation_tax": "426AC0000000011",
    "admin_appeal": "426AC0000000068",
    "gasoline_tax": "332AC0000000055",
    "local_gasoline_tax": "330AC0000000104",
    "liquor_tax": "328AC0000000006",
    "land_value_tax": "403AC0000000069",
    "provisional_registration": "353AC0000000078",
}

ROOT = pathlib.Path(__file__).resolve().parent.parent
RAW = ROOT / "data" / "raw"

def fetch(law_id: str) -> tuple[bytes, str]:
    url = f"https://laws.e-gov.go.jp/api/2/law_data/{law_id}?law_full_text_format=xml"
    for attempt in range(4):
        try:
            with urllib.request.urlopen(url, timeout=180) as r:
                d = json.loads(r.read())
            return base64.b64decode(d["law_full_text"]), d["revision_info"]["law_revision_id"]
        except Exception as e:
            if attempt == 3:
                raise
            time.sleep(2 * (attempt + 1))

def main() -> None:
    """Fetch every law, or only the keys given on the command line (merged into laws.json)."""
    RAW.mkdir(parents=True, exist_ok=True)
    keys = sys.argv[1:] or list(LAWS)
    path_index = ROOT / "data" / "laws.json"
    index = json.loads(path_index.read_text()) if sys.argv[1:] and path_index.exists() else {}
    for key in keys:
        law_id = LAWS[key]
        data, revision = fetch(law_id)
        path = RAW / f"{key}.xml"
        path.write_bytes(data)
        index[key] = {"law_id": law_id, "revision_id": revision,
                      "file": str(path.relative_to(ROOT)), "bytes": len(data)}
        print(f"{key:26s} {revision:45s} {len(data):>9d} bytes")
        time.sleep(0.4)
    index = {k: index[k] for k in LAWS if k in index}
    path_index.write_text(json.dumps(index, ensure_ascii=False, indent=2) + "\n")

if __name__ == "__main__":
    main()
