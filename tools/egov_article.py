#!/usr/bin/env python3
"""Print one article of an e-Gov law, paragraph by paragraph and item by item.

The Lean layer (`LawJP/Corpus`) stores each article as one flattened string, so a
claim about 第N項 / 第N号 cannot be read off it.  This tool keeps the boundaries.

usage:
  egov_article.py FILE ARTICLE_NUM [--suppl]

FILE is either
  * an API v1 XML  (curl https://laws.e-gov.go.jp/api/1/lawdata/{lawId}), or
  * an API v2 JSON (curl 'https://laws.e-gov.go.jp/api/2/law_data/{id}?law_full_text_format=xml'),
    whose base64 `law_full_text` is decoded here; the revision id is printed.
ARTICLE_NUM uses e-Gov's Num attribute: "41", "45_2", "98_4".
--suppl searches the supplementary provisions (附則) instead of the main text.
"""
import base64
import json
import sys
import xml.etree.ElementTree as ET


def load(path):
    if path.endswith(".json"):
        d = json.load(open(path, encoding="utf-8"))
        ri = d.get("revision_info", {})
        print("# revision", ri.get("law_revision_id"), ri.get("amendment_enforcement_date"),
              ri.get("amendment_law_num"))
        return ET.fromstring(base64.b64decode(d["law_full_text"]))
    return ET.parse(path).getroot()


def text(el):
    return "".join(el.itertext()).strip()


def sentences(el, path):
    return "".join(text(s) for s in el.findall(path))


def show(article):
    print("==", article.get("Num"), article.findtext("ArticleTitle"), article.findtext("ArticleCaption") or "")
    for p in article.findall("./Paragraph"):
        print(f"  [項{p.get('Num')}] {sentences(p, './ParagraphSentence/Sentence')}")
        for it in p.findall("./Item"):
            print(f"      [号{it.get('Num')}] {sentences(it, './ItemSentence//Sentence')}")
            for sub in it.findall("./Subitem1"):
                print(f"          [{sub.get('Num')}] {sentences(sub, './Subitem1Sentence//Sentence')}")


def main():
    if len(sys.argv) < 3:
        sys.exit(__doc__)
    path, num = sys.argv[1], sys.argv[2]
    suppl = "--suppl" in sys.argv
    body = load(path).find(".//LawBody")
    scopes = body.findall("SupplProvision") if suppl else [body.find("MainProvision")]
    found = 0
    for sc in scopes:
        for a in sc.iter("Article"):
            if a.get("Num") == num:
                if suppl:
                    print("## SupplProvision", sc.get("AmendLawNum") or "(制定時)")
                show(a)
                found += 1
    if not found:
        print("NOT FOUND", num)


if __name__ == "__main__":
    main()
