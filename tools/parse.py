#!/usr/bin/env python3
"""Parse e-Gov law XML into a corpus and audit cross-references.

Reference status:
  ok        target article exists in the named law and is not deleted
  deleted   target exists but its text is 削除
  missing   no such article number in the named law
  external  names a law outside data/laws.json (not audited yet)
A reference inherits the nearest preceding law name within the same sentence
(handles 第A条から第B条まで and 同法), and parenthetical law numbers are skipped.
"""
import collections, json, pathlib, re
import xml.etree.ElementTree as ET

ROOT = pathlib.Path(__file__).resolve().parent.parent
KANJI = {"一":1,"二":2,"三":3,"四":4,"五":5,"六":6,"七":7,"八":8,"九":9}

def kanji_number(s):
    total = section = 0
    for ch in s:
        if ch in KANJI: section = KANJI[ch]
        elif ch == "十": total += (section or 1) * 10; section = 0
        elif ch == "百": total += (section or 1) * 100; section = 0
        elif ch == "千": total += (section or 1) * 1000; section = 0
    return total + section

def expand(num):
    if ":" not in num: return [num]
    a, b = num.split(":")
    return [str(x) for x in range(int(a), int(b) + 1)]

REF = re.compile(r"第([一二三四五六七八九十百千]+)条(?:の([一二三四五六七八九十]+))?")

def article_record(a, law_key, suppl):
    text = " ".join("".join(s.itertext()).strip() for s in a.iter("Sentence"))
    title = a.findtext("ArticleTitle") or ""
    return {"law": law_key, "num": a.get("Num", ""), "title": title,
            "caption": a.findtext("ArticleCaption") or "", "text": text,
            "deleted": text.strip() == "削除" or title.strip() == "削除",
            "supplementary": suppl,
            "paragraphs": sum(1 for _ in a.iter("Paragraph"))}

def load_law(path, key):
    body = ET.parse(path).getroot().find(".//LawBody")
    main = body.find("MainProvision")
    return {"key": key, "title": body.findtext("LawTitle") or key,
            "articles": [article_record(a, key, False) for a in main.iter("Article")] if main is not None else [],
            "supplementary": [article_record(a, key, True) for sp in body.findall("SupplProvision")
                              for a in sp.iter("Article")]}

def resolve_name(s, names):
    cand = s.strip()
    for cut in range(len(cand) + 1):
        if cand[cut:] in names: return names[cand[cut:]]
    return None

def build_name_re(names):
    alts = sorted((re.escape(n) for n in names if len(n) >= 2), key=len, reverse=True)
    return re.compile("|".join(alts))

def audit(corpus, names, name_re):
    idx = {}
    for key, law in corpus.items():
        for rec in law["articles"] + law["supplementary"]:
            for n in expand(rec["num"]):
                idx.setdefault((key, n), []).append(rec)
    refs = []
    for key, law in corpus.items():
        for rec in law["articles"] + law["supplementary"]:
            text = rec["text"]
            hits = [(m.start(), m.end(), m.group()) for m in name_re.finditer(text)]
            last_law = None
            for m in REF.finditer(text):
                n = str(kanji_number(m.group(1)))
                if m.group(2): n += "_" + str(kanji_number(m.group(2)))
                prefix = text[:m.start()]
                clause_start = max(prefix.rfind("、"), prefix.rfind("。"), prefix.rfind("："))
                clause = prefix[clause_start + 1:]
                in_clause = [h for h in hits if h[1] <= m.start() and h[0] >= clause_start + 1]
                named = False
                if in_clause:
                    target_key = names[in_clause[-1][2]]; named = True
                elif "同法" in clause and last_law:
                    target_key = last_law
                elif last_law and re.fullmatch(r"[第条の一二三四五六七八九十百千項号からまで及び若しくは又は、・\s]*", clause):
                    target_key = last_law
                else:
                    target_key = key
                last_law = target_key
                in_corpus = target_key in corpus
                tgt = idx.get((target_key, n), [])
                status = ("external" if not in_corpus else
                          "missing" if not tgt else
                          "deleted" if all(h["deleted"] for h in tgt) else "ok")
                refs.append({"law": key, "from": rec["num"], "from_suppl": rec["supplementary"],
                             "target_law": target_key, "named": named, "text": n, "status": status,
                             "context": text[max(0, m.start()-60):m.end()+40]})
    return refs

def numbering(corpus):
    out = {}
    for key, law in corpus.items():
        nums = [r["num"] for r in law["articles"]]
        plain = [int(n) for n in nums if n.isdigit()]
        expanded = {int(x) for n in nums for x in expand(n) if x.isdigit()}
        out[key] = {"count": len(nums), "duplicates": sorted({n for n in nums if nums.count(n) > 1}),
                    "gaps": sorted(set(range(1, max(plain) + 1)) - expanded) if plain else [],
                    "ranges": [n for n in nums if ":" in n]}
    return out

def main():
    files = json.loads((ROOT / "data" / "laws.json").read_text())
    corpus = {k: load_law(ROOT / v["file"], k) for k, v in files.items() if k != "meta"}
    all_names = json.loads((ROOT / "data" / "law_names.json").read_text())
    ids = {v["law_id"]: k for k, v in files.items() if k != "meta"}
    names = {n: ids.get(i, i) for n, i in all_names.items()}
    for alias, k in {"憲法": "constitution"}.items():
        if k in corpus: names[alias] = k
    alias_re = re.compile(r"([^、。\s（]{2,40})（[^）]{0,90}以下「([^」]{2,30})」という")
    for law in corpus.values():
        for rec in law["articles"] + law["supplementary"]:
            for m in alias_re.finditer(rec["text"]):
                base = resolve_name(m.group(1), names)
                if base: names.setdefault(m.group(2), base)
    refs = audit(corpus, names, build_name_re(names))
    result = {"laws": {k: {"title": v["title"], "key": k} for k, v in corpus.items()},
              "articles": {k: v["articles"] for k, v in corpus.items()},
              "supplementary": {k: v["supplementary"] for k, v in corpus.items()},
              "refs": refs, "numbering": numbering(corpus)}
    (ROOT / "data" / "corpus.json").write_text(json.dumps(result, ensure_ascii=False, indent=1))
    print("articles:", sum(len(v["articles"]) for v in corpus.values()),
          "supplementary:", sum(len(v["supplementary"]) for v in corpus.values()))
    print("refs:", len(refs), collections.Counter(r["status"] for r in refs))
    main_refs = [r for r in refs if not r["from_suppl"]]
    print("main refs:", len(main_refs), collections.Counter(r["status"] for r in main_refs))

if __name__ == "__main__":
    main()
