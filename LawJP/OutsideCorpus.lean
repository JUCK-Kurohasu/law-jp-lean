import LawJP.Kernel
import LawJP.Corpus.LocalTaxOrder
import LawJP.Corpus.GiAct
import LawJP.Corpus.InheritanceTax
import LawJP.Corpus.TaxCollectionOrder
import LawJP.Corpus.NationalTaxOrder
import LawJP.Corpus.LocalAutonomy
import LawJP.Corpus.DigitalAdmin

/-!
# 法令を足して確かめたこと（以前はコーパス外だった法令）

See `research/outside-corpus.md`.  Thirteen laws were added to the corpus: laws that the
research notes or the corpus's own read-across provisions cite, but whose text the
repository did not hold.  The claims that depend on them are re-checked here against
their text.

* §1 is a **new textual fault** found once 地方税法施行令 was in the corpus: a
  read-across table quotes 「以下本項」 where its target says 「以下この項」, the same
  pattern as 地方税法603条の2の2 (`LawJP.TaxCivil.local_tax_603_2_2_read_across_fails`).
* §2 **checks a claim in `research/documented-conflicts.md` §4.1 and does not reproduce
  it**.  The claim is that 地理的表示法30条 gives a result that depends on reading order.
  With the read-across scoped as 30条 scopes it, the three replacements for 3条2項2号
  give one result in every order.  The order-dependent result appears only if
  「登録の日」→「指定の日」 also applied to 2号, and 30条 limits that replacement to
  3号 and 4号.
* §3 pins the wording of provisions that the research notes cite but could not quote
  from the corpus before.

Every string is checked against the generated corpus (e-Gov Laws API v2, revisions
listed in `data/laws.json`).
-/

set_option maxRecDepth 1000000
set_option maxHeartbeats 0

namespace LawJP
namespace OutsideCorpus

open LawJP.Corpus

/-! ## 1. 地方税法施行令54条の48の2 quotes 54条の42 with 「本項」, the target says 「この項」

54条の48の2 applies 54条の42 by 準用 to the 免除土地 regime of 地方税法603条の2の2.  Its
read-across table quotes two phrases of 54条の42 (1項 and 3項) in the form
「以下本項…において同じ」.  54条の42 writes 「以下この項…において同じ」 in both places, so
neither row can fire.  The other rows of the same table do match.
-/

theorem local_tax_order_54_42_writes_konokou_1 :
    (getArticle LocalTaxOrder.articles "54_42").text.contains
      "非課税土地（法第六百一条第一項に規定する非課税土地をいう。以下この項、第三項及び第八項において同じ。）" = true := by
  native_decide

theorem local_tax_order_54_48_2_row1_fails :
    QuoteMismatch (getArticle LocalTaxOrder.articles "54_48_2") (getArticle LocalTaxOrder.articles "54_42")
      "非課税土地（法第六百一条第一項に規定する非課税土地をいう。以下本項、第三項及び第八項において同じ。）" := by
  native_decide

theorem local_tax_order_54_42_writes_konokou_3 :
    (getArticle LocalTaxOrder.articles "54_42").text.contains
      "当該延長された期間を含む。以下この項において同じ" = true := by
  native_decide

theorem local_tax_order_54_48_2_row2_fails :
    QuoteMismatch (getArticle LocalTaxOrder.articles "54_48_2") (getArticle LocalTaxOrder.articles "54_42")
      "当該延長された期間を含む。以下本項において同じ" := by
  native_decide

/-- Both rows of 54条の48の2's table that quote 54条の42 with 「本項」 cannot fire. -/
theorem local_tax_order_54_48_2_read_across_fails :
    QuoteMismatch (getArticle LocalTaxOrder.articles "54_48_2") (getArticle LocalTaxOrder.articles "54_42")
      "非課税土地（法第六百一条第一項に規定する非課税土地をいう。以下本項、第三項及び第八項において同じ。）" ∧
    QuoteMismatch (getArticle LocalTaxOrder.articles "54_48_2") (getArticle LocalTaxOrder.articles "54_42")
      "当該延長された期間を含む。以下本項において同じ" :=
  ⟨local_tax_order_54_48_2_row1_fails, local_tax_order_54_48_2_row2_fails⟩

/-! ## 2. 地理的表示法30条: the reading order does not matter for 3条2項2号

30条 reads 3条2項 for 指定 (designation under an international agreement) instead of
登録 (registration).  For 2号 it replaces three phrases.  For 3号 and 4号 it replaces
「登録の日」 with 「指定の日」.  The 2号 phrases do not overlap in the 2号 text, so the
result is the same in all six orders.

`documented-conflicts.md` §4.1 said that reading left to right gives 「指定の変更の日」
and reading right to left gives 「変更の指定の日」.  That split happens only if
「登録の日」→「指定の日」 also applied to 2号 (`gi_30_would_depend_on_order_if_unscoped`),
and 30条's wording does not apply it there (`gi_30_scopes_touroku_no_hi_to_items_3_4`).
-/

/-- Apply read-across pairs left to right, each to every occurrence. -/
def applyReads (reads : List (String × String)) (s : String) : String :=
  reads.foldl (fun acc (a, b) => acc.replace a b) s

/-- The six orders of a three-element list. -/
def orders3 {α : Type} : List α → List (List α)
  | [a, b, c] => [[a, b, c], [a, c, b], [b, a, c], [b, c, a], [c, a, b], [c, b, a]]
  | l => [l]

/-- The opening of 3条2項2号, as in the corpus. -/
def gi3Item2 : String :=
  "第六条の登録の日（当該登録に係る第七条第一項第三号に掲げる事項について第十六条第一項の変更の登録があった場合にあっては、当該変更の登録の日。次号及び第四号において同じ。）"

/-- The three replacements 30条 makes in 3条2項2号. -/
def gi30Item2Reads : List (String × String) :=
  [("第六条の登録の日（当該登録に係る第七条第一項第三号", "指定の日（指定に係る第二十三条第二項第二号"),
   ("第十六条第一項の", "第三十一条第一項の規定による"),
   ("変更の登録", "指定の変更")]

def gi3Item2Read : String :=
  "指定の日（指定に係る第二十三条第二項第二号に掲げる事項について第三十一条第一項の規定による指定の変更があった場合にあっては、当該指定の変更の日。次号及び第四号において同じ。）"

theorem gi_3_has_item2 :
    (getArticle GiAct.articles "3").text.contains gi3Item2 = true := by native_decide

theorem gi_30_scopes_touroku_no_hi_to_items_3_4 :
    (getArticle GiAct.articles "30").text.contains
      "同項第三号中「登録の日」とあるのは「指定の日」と、同項第四号中「登録の日」とあるのは「指定の日」と" = true ∧
    (getArticle GiAct.articles "30").text.contains
      "同条第二項第二号中「第六条の登録の日（当該登録に係る第七条第一項第三号」とあるのは「指定の日（指定に係る第二十三条第二項第二号」と、「第十六条第一項の」とあるのは「第三十一条第一項の規定による」と、「変更の登録」とあるのは「指定の変更」と" = true := by
  native_decide

/-- Every order of the three 2号 replacements gives the same text. -/
theorem gi_30_item2_order_irrelevant :
    (orders3 gi30Item2Reads).all (fun r => applyReads r gi3Item2 == gi3Item2Read) = true := by
  native_decide

/-- If 「登録の日」→「指定の日」 also applied to 2号, the two orders of the overlapping
pair would disagree: 「当該指定の変更の日」 against 「当該変更の指定の日」. -/
theorem gi_30_would_depend_on_order_if_unscoped :
    applyReads [("変更の登録", "指定の変更"), ("登録の日", "指定の日")] "当該変更の登録の日" = "当該指定の変更の日" ∧
    applyReads [("登録の日", "指定の日"), ("変更の登録", "指定の変更")] "当該変更の登録の日" = "当該変更の指定の日" := by
  native_decide

/-! ## 3. Wording of provisions cited in the research notes

These provisions were cited from e-Gov by hand before.  With the laws in the corpus,
the citations are checked by the same string search as everything else.
-/

/-- 相続税法34条2項: the 連帯納付 for the decedent's own 相続税・贈与税
(`research/inheritance-share-gap.md`, 通達18). -/
theorem inheritance_tax_34_2_joint_liability :
    (getArticle InheritanceTax.articles "34").text.contains
      "同一の被相続人から相続又は遺贈により財産を取得した全ての者は、当該被相続人に係る相続税又は贈与税について、その相続又は遺贈により受けた利益の価額に相当する金額を限度として、互いに連帯納付の責めに任ずる。" = true := by
  native_decide

/-- 国税徴収法施行令14条2項1号: spouse, lineal relatives and siblings are 特殊関係者
with no 生計 condition; 2号 adds one for other relatives. -/
theorem tax_collection_order_14_2_1_family :
    (getArticle TaxCollectionOrder.articles "14").text.contains
      "次に掲げる者とする。 滞納者の配偶者、直系血族及び兄弟姉妹 前号に掲げる者以外の滞納者の親族で、滞納者と生計を一にし" = true := by
  native_decide

/-- 国税通則法施行令2条2項 and 地方税法施行令6条の18第2項 name the same days
(`research/tax-civil-findings.md` §5.2). -/
theorem tax_orders_saturday_and_year_end :
    (getArticle NationalTaxOrder.articles "2").text.contains
      "法第十条第二項に規定する政令で定める日は、土曜日又は十二月二十九日、同月三十日若しくは同月三十一日とする。" = true ∧
    (getArticle LocalTaxOrder.articles "6_18").text.contains
      "法第二十条の五第二項に規定する政令で定める日は、土曜日又は十二月二十九日、同月三十日若しくは同月三十一日とする。" = true := by
  native_decide

/-- 地方自治法291条の5第1項 defines 広域連合の選挙人 for 「次項及び次条第八項」, and
291条の6 has eight paragraphs (`research/documented-conflicts.md` §1.3). -/
theorem local_autonomy_291_5_points_at_291_6_8 :
    (getArticle LocalAutonomy.articles "291_5").text.contains "次項及び次条第八項において同じ。" = true ∧
    (getArticle LocalAutonomy.articles "291_6").paragraphs = 8 ∧
    (getArticle LocalAutonomy.articles "291_6").text.contains "広域連合の選挙人による選挙と同時に" = true := by
  native_decide

/-- 情報通信技術活用法6条3項: an online filing reaches the agency when it is recorded
in the agency's file (`research/tax-civil-findings.md` §5.3). -/
theorem digital_admin_6_3_arrival_on_record :
    (getArticle DigitalAdmin.articles "6").text.contains
      "当該申請等を受ける行政機関等の使用に係る電子計算機に備えられたファイルへの記録がされた時に当該行政機関等に到達したものとみなす。" = true := by
  native_decide

end OutsideCorpus
end LawJP
