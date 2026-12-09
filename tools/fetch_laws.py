#!/usr/bin/env python3
"""Fetch current law XML from the e-Gov Laws API (laws.e-gov.go.jp)."""
import json, sys, time, urllib.request, pathlib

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
}

ROOT = pathlib.Path(__file__).resolve().parent.parent
RAW = ROOT / "data" / "raw"

def fetch(law_id: str) -> bytes:
    url = f"https://laws.e-gov.go.jp/api/1/lawdata/{law_id}"
    for attempt in range(4):
        try:
            with urllib.request.urlopen(url, timeout=60) as r:
                return r.read()
        except Exception as e:
            if attempt == 3:
                raise
            time.sleep(2 * (attempt + 1))

def main() -> None:
    RAW.mkdir(parents=True, exist_ok=True)
    index = {}
    for key, law_id in LAWS.items():
        data = fetch(law_id)
        path = RAW / f"{key}.xml"
        path.write_bytes(data)
        index[key] = {"law_id": law_id, "file": str(path.relative_to(ROOT)), "bytes": len(data)}
        print(f"{key:26s} {law_id:22s} {len(data):>9d} bytes")
        time.sleep(0.4)
    (ROOT / "data" / "laws.json").write_text(json.dumps(index, ensure_ascii=False, indent=2) + "\n")

if __name__ == "__main__":
    main()
