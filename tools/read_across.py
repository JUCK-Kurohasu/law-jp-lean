#!/usr/bin/env python3
"""Check 読替え (read-across) clauses: does the quoted phrase occur in the provision it rewrites?

For every main-provision sentence of the form

    <target>中「A」とあるのは「B」と[、「C」とあるのは「D」と ...]

the target (law, article, paragraph) is resolved and A is searched for in the target's
current text.  A clause whose A is absent cannot fire: the substitution has nothing to
replace.  The output is a candidate list, not a verdict (see research/tax-civil-findings.md):

  * the target is resolved heuristically (同条 — the provision a 準用 applies, else the last
    article cited — / 同項 / 前条 / 前項 / 同法 / 同令 / named laws;
    a bare 「法」 or 「令」 in an order or rule is its parent act or order, as in parse.py);
  * A may legitimately be absent when it is introduced by another read-across that
    applies first (flagged `chained`), or when the target is itself an earlier version.

Ruby readings (<Rt>) are dropped, so 「罹」 is matched as written, not as 「罹り」.
Read-across tables (次の表の上欄…中欄…下欄に掲げる字句) are checked row by row: the
first column names the provision (a blank cell or rowspan repeats the one above; a bare
第N項 is a paragraph of the article the sentence names with 同条, else of the article
holding the table), the second column is A.  A table placed in an appended table
(「別表第一の上欄に掲げる規定…中欄…下欄」, 行政不服審査法9条3項) is read the same way.  Rows whose first column is a chapter,
section or subsection of the same law (第二章第一節, 第三款, 次節) are checked against the
text of every article in that unit (status absent-in-scope if A occurs in none of them).

usage:  read_across.py [LAW_KEY ...]      (default: every law in data/laws.json)
writes: results/read-across.csv
"""
import csv, json, pathlib, re, sys
import xml.etree.ElementTree as ET

from parse import ORDER, PARENT  # bare 「法」「令」 in a rule or order mean its parent act / order

ROOT = pathlib.Path(__file__).resolve().parent.parent
K = "一二三四五六七八九十百千"
KANJI = {c: i + 1 for i, c in enumerate("一二三四五六七八九")}


def kanji_number(s):
    total = section = 0
    for ch in s:
        if ch in KANJI: section = KANJI[ch]
        elif ch == "十": total += (section or 1) * 10; section = 0
        elif ch == "百": total += (section or 1) * 100; section = 0
        elif ch == "千": total += (section or 1) * 1000; section = 0
    return total + section


def text_of(e):
    """Text of an element without ruby readings."""
    out = [e.text or ""] if e.tag != "Rt" else []
    for c in e:
        if c.tag != "Rt":
            out.append(text_of(c))
        out.append(c.tail or "")
    return "".join(out)


def sentences_outside_tables(e):
    """sentences(e) without the cells of TableStruct (tables are checked by check_tables)."""
    parent = {c: q for q in e.iter() for c in q}
    def in_table(x):
        while x is not None:
            if x.tag == "TableStruct": return True
            x = parent.get(x)
        return False
    return "".join(text_of(s) for s in e.iter("Sentence") if not in_table(s))


def sentences(e):
    return "".join(text_of(s) for s in e.iter("Sentence"))


def has(A, x):
    """A occurs in x.  The loader joins the cells of a <Column> row with nothing, while an
    amending clause quotes them with a full-width space (「第三十三条前段　書類その他の物件」)."""
    return A in x or A.replace("\u3000", "") in x


UNITS = ("Part", "Chapter", "Section", "Subsection", "Division")   # 編・章・節・款・目


def load(key, path):
    body = ET.parse(path).getroot().find(".//LawBody")
    main = body.find("MainProvision")
    loc = {}
    def walk(e, ctx):
        for c in e:
            if c.tag in UNITS:
                walk(c, {**ctx, c.tag: c.get("Num")})
            elif c.tag == "Article":
                loc[c.get("Num")] = ctx
    if main is not None:
        walk(main, {})
    arts, order = {}, []
    for a in (main.iter("Article") if main is not None else []):
        paras = {}
        for p in a.findall("Paragraph"):
            paras[p.get("Num")] = p
        arts[a.get("Num")] = {"el": a, "paras": paras, "loc": loc.get(a.get("Num"), {}),
                              "text": sentences(a), "caption": a.findtext("ArticleCaption") or ""}
        order.append(a.get("Num"))
    appdx = {(t.findtext("AppdxTableTitle") or "").strip(): t for t in body.iter("AppdxTable")}
    return {"title": body.findtext("LawTitle"), "arts": arts, "order": order, "appdx": appdx}


NUM = rf"[{K}]+"
ART = rf"第{NUM}条(?:の{NUM})*"
REF_ART = re.compile(rf"第({NUM})条((?:の{NUM})*)")
REF_PARA = re.compile(rf"第({NUM})項")


def art_num(m):
    n = str(kanji_number(m.group(1)))
    for p in re.findall(rf"の({NUM})", m.group(2) or ""):
        n += "_" + str(kanji_number(p))
    return n


SCOPE = re.compile(rf"(?:第({NUM})章)?(?:第({NUM})節)?(?:第({NUM})款)?")


def scope_articles(law, anum, target_txt):
    """Articles of a chapter / section / subsection named as a read-across target in the same
    law (第二章第一節, 第三款, 次節, 前節), or None if target_txt names no such unit."""
    here = law["arts"][anum]["loc"]
    want = {"Part": here.get("Part")} if here.get("Part") else {}
    if target_txt in ("次節", "前節"):
        sec = here.get("Section")
        if not sec or not sec.isdigit():
            return None
        want.update(Chapter=here.get("Chapter"), Section=str(int(sec) + (1 if target_txt == "次節" else -1)))
    else:
        m = SCOPE.fullmatch(target_txt)
        if not m or not any(m.groups()):
            return None
        ch, se, su = (str(kanji_number(g)) if g else None for g in m.groups())
        want["Chapter"] = ch or here.get("Chapter")
        if se or su:
            want["Section"] = se or here.get("Section")
        if su:
            want["Subsection"] = su
    found = [n for n in law["order"] if all(law["arts"][n]["loc"].get(k) == v for k, v in want.items())]
    return found or None


def bare_parent(prefix, key):
    """「法第N条」 / 「令第N条」 with no kanji before 法/令: the parent act / order of a rule."""
    m = re.search(r"(?<![\u4e00-\u9fff])(法|令)$", prefix)
    if not m:
        return None
    return (PARENT if m.group(1) == "法" else ORDER).get(key)


def junyo_subject(t, cut, refs):
    """「Xの規定は、…Yについて準用する。この場合において、同条…」: 同条 is X, the provision
    being applied, even though Y was cited after X.  Only when no article is cited between
    「この場合において」 and 同条."""
    k = t.rfind("この場合において", 0, cut)
    inq = quoted_mask(t)
    if k < 0 or any(t[i] == "。" and not inq[i] for i in range(k, cut)):
        return None
    if any(k <= r[0] < cut for r in refs):   # 「この場合において、第N条中…、同条…」: 同条 is 第N条
        return None
    ends = [i for i in range(k - 1) if t[i] == "。" and not inq[i]]
    start = ends[-1] + 1 if ends else 0
    prev = t[start:k]
    j = prev.find("の規定は")
    if j < 0 or "準用する" not in prev:
        return None
    subj = [r for r in refs if start <= r[0] < start + j]
    return (subj[-1][1], subj[-1][2]) if subj else None


def strip_captions(s):
    # drop parenthetical captions such as 第六十九条第一項（外国税額の控除）
    prev = None
    while prev != s:
        prev = s
        s = re.sub(r"（[^（）]*）", "", s)
    return s


def quoted_mask(t):
    """mask[i] is True when t[i] lies inside 「…」."""
    mask, depth = [], 0
    for ch in t:
        if ch == "「": depth += 1
        mask.append(depth > 0)
        if ch == "」": depth = max(0, depth - 1)
    return mask


def quote_end(t, i):
    """t[i] == '「'; return index just after the matching '」'."""
    depth = 0
    for j in range(i, len(t)):
        if t[j] == "「": depth += 1
        elif t[j] == "」":
            depth -= 1
            if depth == 0:
                return j + 1
    return -1


class Resolver:
    def __init__(self, laws, names):
        self.laws, self.names = laws, names
        alts = sorted((re.escape(n) for n in names if len(n) >= 2), key=len, reverse=True)
        self.name_re = re.compile("|".join(alts))

    def last_law_name(self, text, pos, inq, suffix=""):
        """Law named last before pos, outside quotation marks (for 同法; 同令 with suffix="令")."""
        named = [m.group() for m in self.name_re.finditer(text[:pos])
                 if not inq[m.start()] and m.group().endswith(suffix)]
        return self.names[named[-1]] if named else None

    def law_refs(self, text, key, order, idx):
        """Every 第N条 / 前条 / 次条 outside quotation marks, as (pos, law, article).

        A bare 第N条 belongs to the current law unless it continues a list that
        started with another law's article.  law is "EXT:…" for laws outside the corpus."""
        inq = quoted_mask(text)
        hits = [m.group() for m in self.name_re.finditer(text)]
        toks = [(m.start(), "art", m) for m in REF_ART.finditer(text) if not inq[m.start()]]
        toks += [(m.start(), m.group(), None) for m in re.finditer("前条|次条", text) if not inq[m.start()]]
        out = []
        for pos, kind, m in sorted(toks, key=lambda x: x[0]):
            if kind == "前条":
                if idx > 0: out.append((pos, key, order[idx - 1]))
                continue
            if kind == "次条":
                if idx + 1 < len(order): out.append((pos, key, order[idx + 1]))
                continue
            pre = text[:pos]
            pre_s = strip_captions(pre)
            law = None
            for name in hits:
                if pre.endswith(name) or pre_s.endswith(name):
                    law = self.names[name]
            if law is None and pre_s.endswith("同法"):
                law = self.last_law_name(text, pos - 2, inq)
            if law is None and pre_s.endswith("同令"):
                law = self.last_law_name(text, pos - 2, inq, "令")
            if law is None:
                law = bare_parent(pre_s, key)
            if law is None and out and re.search(
                    rf"(?:、|及び|並びに|から|又は|若しくは){ART}?$|{ART}(?:第{NUM}項)*(?:第{NUM}号)*(?:、|及び|並びに|から|又は|若しくは)$", pre_s):
                law = out[-1][1]
            out.append((pos, law or key, art_num(m)))
        return out


def target_chunk(t, pos):
    """The reference words right before 中「 at pos."""
    head = t[max(0, pos - 160):pos]
    head = strip_captions(head)
    # list form: 第六十五条第一項、第三項第二号及び第五項第二号
    m = re.search(rf"((?:[^\s、。「」（）条]*?法)?(?:同法)?(?:{ART}|同条)(?:第{NUM}項)?(?:第{NUM}号)?(?:(?:、|及び|並びに)(?:第{NUM}項)?(?:第{NUM}号)?)+)$", head)
    if m:
        return m.group(1)
    m = re.search(rf"((?:[^\s、。「」（）条]*?(?:法|令))?(?:同法|同令)?(?:{ART}|同条|前条|次条)?(?:(?:第{NUM}項|同項|前項|次項)(?:(?:及び|並びに|、)第{NUM}項)*)?(?:第{NUM}号(?:[イロハニホヘトチリヌルヲ])?)?(?:本文|ただし書|前段|後段|各号列記以外の部分)?)$", head)
    return m.group(1) if m else ""


STATS = {"inline": 0, "table": 0, "scope": 0}  # clauses whose target resolved and was searched


def check(laws, names, keys):
    res = Resolver(laws, names)
    rows = []
    for key in keys:
        law = laws[key]
        for idx, anum in enumerate(law["order"]):
            art = law["arts"][anum]
            for pnum, p in art["paras"].items():
                check_tables(laws, res, key, law, idx, anum, pnum, p, rows)
                t = sentences_outside_tables(p)
                refs = res.law_refs(t, key, law["order"], idx)
                inq = quoted_mask(t)
                target = None
                for m in re.finditer(r"とあるのは「", t):
                    if inq[m.start()]:
                        continue  # a read-across quoted inside another one
                    # find the 「A」 that ends right before とあるのは
                    a_end = m.start()
                    if t[a_end - 1] != "」":
                        continue
                    depth, a_start = 0, -1
                    for j in range(a_end - 1, -1, -1):
                        if t[j] == "」": depth += 1
                        elif t[j] == "「":
                            depth -= 1
                            if depth == 0:
                                a_start = j; break
                    if a_start < 0:
                        continue
                    A = t[a_start + 1:a_end - 1]
                    b_end = quote_end(t, m.end() - 1)
                    B = t[m.end():b_end - 1] if b_end > 0 else ""
                    lead = t[max(0, a_start - 1):a_start]
                    if lead == "中":
                        chunk = target_chunk(t, a_start - 1)
                        target = resolve(chunk, t, a_start, refs, key, anum, pnum, idx, law, res)
                        target = (target, chunk)
                    elif lead == "、" and target is not None and t[a_start - 2:a_start] == "と、":
                        pass  # continues the previous clause
                    else:
                        continue
                    (tgt, chunk) = target
                    if tgt is None:
                        continue
                    tlaw, tart, tparas = tgt
                    tl = laws.get(tlaw)
                    if tl is None or tart not in tl["arts"]:
                        rows.append(row(key, anum, pnum, tlaw, tart, tparas, chunk, A, B, "target-unresolved", "", ""))
                        continue
                    ta = tl["arts"][tart]
                    in_art = has(A, ta["text"])
                    STATS["inline"] += 1
                    if tparas:
                        ptexts = [sentences(ta["paras"][q]) for q in tparas if q in ta["paras"]]
                        in_para = any(has(A, x) for x in ptexts) if ptexts else None
                    else:
                        in_para = in_art
                    if in_para:
                        continue
                    sentence = t[max(0, t.rfind("。", 0, a_start) + 1):a_start]
                    chained = bool(re.search(r"読み替えて(?:適用|準用)|読み替えられ|により読み替え", sentence))
                    rows.append(row(key, anum, pnum, tlaw, tart, tparas, chunk, A, B,
                                    "absent-in-article" if not in_art else "absent-in-paragraph",
                                    "chained" if chained else "", t[max(0, a_start - 80):b_end + 10]))
    return rows


HEADER = {"読み替える規定", "読み替えられる字句", "読み替える字句", "規定", "読み替えられる規定"}


def cell_text(c):
    return "".join(text_of(s) for s in c.iter("Sentence")).strip()


def check_tables(laws, res, key, law, idx, anum, pnum, p, rows):
    """三欄の読替え表: 上欄 = provision, 中欄 = quoted phrase, 下欄 = replacement."""
    ps = p.find("ParagraphSentence")
    s = "".join(text_of(x) for x in ps.iter("Sentence")) if ps is not None else ""
    if not ("上欄に掲げる" in s and "中欄に掲げる字句" in s):
        return
    inq = quoted_mask(s)
    m = re.search(r"上欄に掲げる(.{0,40}?)(?:の規定|規定)中", s)
    deflaw, defart = key, None
    if m and "同条" in m.group(1):           # 「上欄に掲げる同条の規定中」: 準用元、なければ直前の条
        refs = res.law_refs(s, key, law["order"], idx)
        before = [r for r in refs if r[0] < m.start()]
        subj = junyo_subject(s, m.start(), refs)
        if subj:
            deflaw, defart = subj
        elif before:
            deflaw, defart = before[-1][1], before[-1][2]
    elif m and m.group(1):
        names = [x.group() for x in res.name_re.finditer(m.group(1))]
        if names:
            deflaw = res.names[names[-1]]
        elif "同法" in m.group(1):
            deflaw = res.last_law_name(s, m.start(), inq) or "EXT:?"
        ma = REF_ART.search(m.group(1))
        if ma:                                # 「上欄に掲げる第二十四条の三の規定中」
            deflaw = bare_parent(m.group(1)[:ma.start()], key) or deflaw
            defart = art_num(ma)
    else:
        refs = res.law_refs(s, key, law["order"], idx)
        laws_in = {r[1] for r in refs}
        if len(laws_in) == 1 and key not in laws_in:
            deflaw = laws_in.pop()
    src = p                                   # the table sits in the paragraph, or in 別表第N
    if p.find(".//TableStruct") is None:
        mb = re.search(rf"(別表第{NUM}(?:の{NUM})*)の上欄", s)
        src = law["appdx"].get(mb.group(1)) if mb else None
        if src is None:
            return
    carry, carry_left, prev_art = None, 0, None
    for tr in src.iter("TableRow"):
        cols = tr.findall("TableColumn")
        texts = [cell_text(c) for c in cols]
        if any(t in HEADER for t in texts):
            continue
        if len(cols) == 3:
            target_txt, A, B = texts
            if not target_txt and carry:      # 空欄 = 上の行と同じ規定
                target_txt = carry
            span = int(cols[0].get("rowspan") or 1)
            carry, carry_left = target_txt, span - 1
        elif len(cols) == 2 and carry_left > 0:
            target_txt, (A, B) = carry, texts
            carry_left -= 1
        else:
            continue
        if not A:
            continue
        tlaw = deflaw
        flag = "table"
        mj = re.search(r"において(?:読み替えて)?(?:準用|適用)する", target_txt)
        if mj:                                # 「X条において読み替えて準用するY条」: the target is Y
            target_txt, flag = target_txt[mj.end():], "table,chained"
        names = [x.group() for x in res.name_re.finditer(target_txt)]
        ma = REF_ART.search(target_txt)
        if names:
            tlaw = res.names[names[-1]]
        elif ma and bare_parent(target_txt[:ma.start()], key):
            tlaw = bare_parent(target_txt[:ma.start()], key)
        if ma:
            tart = art_num(ma)
        elif target_txt.startswith("前条") and tlaw == key:
            tart = law["order"][idx - 1]
        elif target_txt.startswith("次条") and tlaw == key:
            tart = law["order"][idx + 1]
        elif target_txt.startswith(("同条", "同項")) and prev_art:
            tlaw, tart = prev_art
        elif re.match(rf"第{NUM}項", target_txt) and (defart or tlaw == key):
            tart = defart or anum             # 条を書かない項番号 = 同条 / 表を置く条の項
        else:
            tart = None
        if tart is None:
            scope = scope_articles(law, anum, target_txt) if tlaw == key else None
            if scope:                         # a whole chapter / section: the words must occur in it
                STATS["scope"] += 1
                if not has(A, "".join(law["arts"][n]["text"] for n in scope)):
                    rows.append(row(key, anum, pnum, tlaw, scope[0] + "-" + scope[-1], [], "表:" + target_txt,
                                    A, B, "absent-in-scope", flag, target_txt + " | " + A + " | " + B))
                continue
            rows.append(row(key, anum, pnum, tlaw, "", [], "表:" + target_txt, A, B, "target-unresolved", flag, ""))
            continue
        prev_art = (tlaw, tart)
        tparas = [str(kanji_number(x)) for x in REF_PARA.findall(re.sub(rf"第{NUM}条(?:の{NUM})*", "", target_txt))]
        if re.search(rf"第{NUM}項から第{NUM}項まで", target_txt):
            a, b = [kanji_number(x) for x in re.findall(rf"第({NUM})項", target_txt)[:2]]
            tparas = [str(i) for i in range(a, b + 1)]
        tl = laws.get(tlaw)
        if tl is None or tart not in tl["arts"]:
            rows.append(row(key, anum, pnum, tlaw, tart, tparas, "表:" + target_txt, A, B, "target-unresolved", flag, ""))
            continue
        ta = tl["arts"][tart]
        caption = ta["caption"] if "見出し" in target_txt else ""   # 「第三十条の見出し」
        in_art = has(A, ta["text"]) or has(A, caption)
        ptexts = [sentences(ta["paras"][q]) for q in tparas if q in ta["paras"]]
        in_para = (any(has(A, x) for x in ptexts) or has(A, caption)) if ptexts else in_art
        STATS["table"] += 1
        if in_para:
            continue
        rows.append(row(key, anum, pnum, tlaw, tart, tparas, "表:" + target_txt, A, B,
                        "absent-in-article" if not in_art else "absent-in-paragraph", flag,
                        target_txt + " | " + A + " | " + B))


def resolve(chunk, t, pos, refs, key, anum, pnum, idx, law, res):
    tlaw = None
    names = [m.group() for m in res.name_re.finditer(chunk)]
    if names:
        tlaw = res.names[names[-1]]
    elif "同法" in chunk:
        tlaw = res.last_law_name(t, pos - len(chunk) - 1, quoted_mask(t))
        if tlaw is None:
            return None
    elif "同令" in chunk:
        tlaw = res.last_law_name(t, pos - len(chunk) - 1, quoted_mask(t), "令")
        if tlaw is None:
            return None
    else:
        ma = REF_ART.search(chunk)
        if ma:
            tlaw = bare_parent(t[:pos - len(chunk) - 1] + chunk[:ma.start()], key)
    m = REF_ART.search(chunk)
    tart = None
    if m:
        tart = art_num(m)
        if tlaw is None:
            # a bare 第N条 that continues a list (「同法第九十三条第一項及び第百六十五条の五の三
            # 第一項中」) belongs to the list's law, as law_refs resolved it
            same = [r for r in refs if r[0] < pos and r[2] == tart]
            tlaw = same[-1][1] if same else key
    elif "同条" in chunk:
        cut = t.rfind("同条", 0, pos)          # refs in a parenthesis after 同条 do not count
        subj = junyo_subject(t, cut, refs)
        prev = [r for r in refs if r[0] < cut]
        if subj:
            tlaw, tart = subj
        elif prev:
            tlaw, tart = prev[-1][1], prev[-1][2]
        else:
            return None
    elif "前条" in chunk:
        tlaw, tart = key, law["order"][idx - 1] if idx > 0 else None
    elif "次条" in chunk:
        tlaw, tart = key, law["order"][idx + 1] if idx + 1 < len(law["order"]) else None
    else:
        tlaw, tart = tlaw or key, anum if tlaw in (None, key) else None
    if tart is None:
        return None
    paras = [str(kanji_number(x)) for x in REF_PARA.findall(chunk)]
    if not paras and "前項" in chunk and not m and "同条" not in chunk:
        paras = [str(int(pnum) - 1)] if pnum and pnum.isdigit() else []
    if not paras and "同項" in chunk:
        return None  # 同項 needs the previous paragraph reference; leave unresolved
    return (tlaw, tart, paras)


def row(key, anum, pnum, tlaw, tart, tparas, chunk, A, B, status, flag, ctx):
    return {"law": key, "article": anum, "paragraph": pnum, "target_law": tlaw, "target_article": tart,
            "target_paragraphs": "/".join(tparas or []), "target_words": chunk, "quoted": A,
            "replacement": B[:120], "status": status, "flag": flag, "context": ctx}


def main():
    files = json.loads((ROOT / "data" / "laws.json").read_text())
    laws = {k: load(k, ROOT / v["file"]) for k, v in files.items()}
    all_names = json.loads((ROOT / "data" / "law_names.json").read_text())
    ids = {v["law_id"]: k for k, v in files.items()}
    names = {n: ids.get(i, "EXT:" + i) for n, i in all_names.items()}
    keys = sys.argv[1:] or list(files)
    rows = check(laws, names, keys)
    out = ROOT / "results" / "read-across.csv"
    with out.open("w", newline="") as f:
        w = csv.DictWriter(f, fieldnames=list(rows[0]) if rows else ["law"])
        w.writeheader(); w.writerows(rows)
    by = {}
    for r in rows:
        by[(r["law"], r["status"])] = by.get((r["law"], r["status"]), 0) + 1
    for k in sorted(by): print(*k, by[k])
    print("checked (target resolved):", STATS)
    print("wrote", out, len(rows))


if __name__ == "__main__":
    main()
