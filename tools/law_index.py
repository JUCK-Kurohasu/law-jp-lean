#!/usr/bin/env python3
"""Build a name -> law id index from the e-Gov law list (all 9k laws)."""
import json, pathlib, urllib.request
import xml.etree.ElementTree as ET

ROOT = pathlib.Path(__file__).resolve().parent.parent
CACHE = ROOT / "data" / "raw" / "lawlists.xml"

def main():
    if not CACHE.exists():
        with urllib.request.urlopen("https://laws.e-gov.go.jp/api/1/lawlists/1", timeout=120) as r:
            CACHE.write_bytes(r.read())
    root = ET.parse(CACHE).getroot()
    names = {}
    for e in root.iter("LawNameListInfo"):
        name, law_id = e.findtext("LawName"), e.findtext("LawId")
        names.setdefault(name, law_id)
    names["憲法"] = "321CONSTITUTION"
    (ROOT / "data" / "law_names.json").write_text(json.dumps(names, ensure_ascii=False, indent=0))
    print("names:", len(names))

if __name__ == "__main__":
    main()
