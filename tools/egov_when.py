#!/usr/bin/env python3
"""Find the revision in which an article gained (or lost) a phrase, via e-Gov API v2.

usage:
  egov_when.py LAW_ID ARTICLE_NUM PHRASE [--absent]

Without --absent: first enforced revision whose article contains PHRASE.
With --absent:    first enforced revision whose article no longer contains PHRASE.
The enforced revisions are binary-searched oldest -> newest, so the answer is exact
only if the property is monotone over time (true for the renumberings checked here).
e-Gov history usually starts around 2017; "present already in oldest" means the
change predates the data, not that it happened on that date.
"""
import base64
import json
import subprocess
import sys
import xml.etree.ElementTree as ET

API = "https://laws.e-gov.go.jp/api/2"


def get(url):
    out = subprocess.run(["curl", "-sS", "-m", "120", url], capture_output=True, check=True).stdout
    return json.loads(out)


def main():
    if len(sys.argv) < 4:
        sys.exit(__doc__)
    law_id, num, phrase = sys.argv[1], sys.argv[2], sys.argv[3]
    absent = "--absent" in sys.argv
    revs = [r for r in get(f"{API}/law_revisions/{law_id}")["revisions"]
            if r.get("current_revision_status") != "UnEnforced"]
    revs.reverse()
    cache = {}

    def hit(i):
        if i not in cache:
            d = get(f"{API}/law_data/{revs[i]['law_revision_id']}?law_full_text_format=xml")
            root = ET.fromstring(base64.b64decode(d["law_full_text"]))
            txt = "".join("".join(a.itertext()) for a in root.find(".//MainProvision").iter("Article")
                          if a.get("Num") == num)
            cache[i] = (phrase not in txt) if absent else (phrase in txt)
        return cache[i]

    def label(i):
        r = revs[i]
        return f"{r['law_revision_id']} {r.get('amendment_enforcement_date')} {r.get('amendment_law_num')}"

    if hit(0):
        print("already true in the oldest e-Gov revision:", label(0))
        return
    if not hit(len(revs) - 1):
        print("not true in the newest enforced revision")
        return
    lo, hi = 0, len(revs) - 1
    while hi - lo > 1:
        mid = (lo + hi) // 2
        if hit(mid):
            hi = mid
        else:
            lo = mid
    print("last false:", label(lo))
    print("first true:", label(hi))


if __name__ == "__main__":
    main()
