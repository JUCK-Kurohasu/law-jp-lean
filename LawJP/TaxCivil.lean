import LawJP.Kernel
import LawJP.Corpus.Civil
import LawJP.Corpus.NationalTax
import LawJP.Corpus.LocalTax
import LawJP.Corpus.TaxSpecialMeasures

/-!
# 税法と民法: 読替え不全・前方参照・規範の非対称

See `research/tax-civil-findings.md` for the method, the revision history behind each
case, and the candidates that were examined and dismissed.

Every quoted string below is checked against the generated corpus (e-Gov Laws API v2,
revisions listed in `data/laws.json`).  The models in §4–§7 are hand models: they
restate what the two provisions say for one set of facts, and Lean decides the
comparison.  They are not a general theory of either statute.

Two kinds of result are kept apart:

* §1–§2 are **textual faults**: a read-across quotes a phrase that its target
  provision does not contain, so the substitution has nothing to replace.
* §3 is a **forward reference that the amending act repairs**: the current main text
  cites articles that do not exist yet, and a supplementary provision reads the
  citations out until they do.  It is recorded so a reference checker does not report it
  as a fault.
* §4–§7 are **asymmetries between 民法 and the tax statutes**.  In each case the tax
  statute carries an explicit special rule, so none of them is a contradiction; they
  are places where the same facts get different answers depending on which regime
  applies.
-/

set_option maxRecDepth 1000000
set_option maxHeartbeats 0

namespace LawJP
namespace TaxCivil

open LawJP.Corpus

/-! ## 1. 地方税法603条の2の2第2項 quotes 601条2項 with 「本項」, the target says 「この項」

603条の2の2第2項 準用s 601条2項 and replaces the phrase below.  601条2項 writes
「この項の規定により…以下この項において同じ。」, so the quoted 「本項」 version is not
in the target and this one replacement cannot fire.  The other replacements in the same
sentence do match.  The mismatch is already present in the oldest e-Gov revision that
carries the text (2017-04-01).
-/

theorem local_tax_603_2_2_quotes_honkou :
    (getArticle LocalTax.articles "603_2_2").text.contains
      "納税義務の免除に係る期間（本項の規定により納税義務の免除に係る期間を延長した場合における当該延長された期間を含む。以下本項において同じ。）" = true := by
  native_decide

theorem local_tax_601_writes_konokou :
    (getArticle LocalTax.articles "601").text.contains
      "納税義務の免除に係る期間（この項の規定により納税義務の免除に係る期間を延長した場合における当該延長された期間を含む。以下この項において同じ。）" = true := by
  native_decide

theorem local_tax_603_2_2_read_across_fails :
    QuoteMismatch (getArticle LocalTax.articles "603_2_2") (getArticle LocalTax.articles "601")
      "納税義務の免除に係る期間（本項の規定により納税義務の免除に係る期間を延長した場合における当該延長された期間を含む。以下本項において同じ。）" := by
  native_decide

/-! ## 2. 租税特別措置法87条の5第2項・88条の3第2項 quote the pre-2023 wording of 85条2項

Both provisions 準用 85条2項 and replace its rule for the place of taxation and the tax
base.  85条2項 was reworded by 令和5年法律第3号 (in force 2023-04-01): the price is now
「当該譲渡に係る対価の額（同条第一項に規定する対価の額をいう。…）」.  The quoted
phrase ends in 「当該譲渡に係る同条第一項に規定する対価の額」, which the target no longer
contains.  The quoted wording was in 85条2項 up to 2023-03-31 (see the research note
for the revision IDs).
-/

theorem tsm_85_rewords_the_price :
    (getArticle TaxSpecialMeasures.articles "85").text.contains
      "当該譲渡に係る対価の額（同条第一項に規定する対価の額をいう。第八十六条の六第一項において同じ。）とする" = true := by
  native_decide

theorem tsm_87_5_read_across_fails :
    QuoteMismatch (getArticle TaxSpecialMeasures.articles "87_5") (getArticle TaxSpecialMeasures.articles "85")
      "当該指定物品が当該各号に掲げる場合に該当することとなつた場所の所在地とし、当該指定物品の課税標準は、同法第二十八条第四項の規定にかかわらず、当該指定物品が前項の規定の適用を受けて事業者から譲渡された時における当該譲渡に係る同条第一項に規定する対価の額" := by
  native_decide

theorem tsm_88_3_read_across_fails :
    QuoteMismatch (getArticle TaxSpecialMeasures.articles "88_3") (getArticle TaxSpecialMeasures.articles "85")
      "当該指定物品が当該各号に掲げる場合に該当することとなつた場所の所在地とし、当該指定物品の課税標準は、同法第二十八条第四項の規定にかかわらず、当該指定物品が前項の規定の適用を受けて事業者から譲渡された時における当該譲渡に係る同条第一項に規定する対価の額" := by
  native_decide

/-! ## 3. 租税特別措置法: citations of 10条の2の2 and 42条の5 before those articles exist

令和8年法律第12号 rewrote the R&D credits in stages.  The stage in force since
2026-04-01 makes 10条の6, 19条, 42条の4, 42条の4の2, 42条の13, 42条の14, 53条, 62条,
62条の3, 63条, 66条の7 and 66条の9の3 cite 10条の2の2 and 42条の5 (重点産業技術試験研究).
Those two articles are inserted only on the date in 附則1条13号 (the commencement of the
産業技術力強化法 amendment, fixed by a cabinet order not yet made when the explanatory
materials were published).  Until then 42条の5 is 「削除」 and 10条の2の2 does not exist.

The amending act's own supplementary provisions read every one of these citations out
for that interval (e.g. 附則51条4項 for 42条の4).  All 27 quoted phrases of those
transitional read-across clauses occur in the current main text (checked in the
research note).  So this is not a fault; it is the same pattern as
`LawJP.Logic.criminal_procedure_lacks_98_17`.
-/

theorem tsm_42_4_cites_42_5 :
    (getArticle TaxSpecialMeasures.articles "42_4").text.contains
      "次条第二項又は第四十二条の五第三項第二号" = true := by native_decide

theorem tsm_42_5_is_deleted_now :
    (getArticle TaxSpecialMeasures.articles "42_5").deleted = true := by native_decide

theorem tsm_10_6_cites_10_2_2 :
    (getArticle TaxSpecialMeasures.articles "10_6").text.contains "第十条の二の二第二項" = true := by
  native_decide

theorem tsm_lacks_10_2_2 :
    hasArticle TaxSpecialMeasures.articles "10_2_2" = false := by native_decide

/-- The supplementary provision of 令和8年法律第12号 that reads the 42条の4 citations out. -/
theorem tsm_transitional_read_across_drops_42_5 :
    TaxSpecialMeasures.articles.any (fun a => a.supplementary &&
      a.text.contains "施行日から附則第一条第十三号に定める日の前日までの間における新租税特別措置法第四十二条の四第八項" &&
      a.text.contains "「次条第二項又は第四十二条の五第三項第二号」とあるのは「次条第二項」と") = true := by
  native_decide

/-! ## 4. 時効の援用: 民法145条 vs 国税通則法72条2項・地方税法18条2項

民法145条: a limitation period has effect in court only if a party invokes it.
国税通則法72条2項 / 地方税法18条2項: the limitation of the tax authority's right to
collect needs no invocation and cannot be waived.  72条3項 / 18条3項 apply 民法 only
「この節（款）に別段の定めがあるものを除き」, so the special rule wins by the statute's
own text.  Not a contradiction: an explicit override.
-/

theorem civil_145_requires_invocation :
    (getArticle Civil.articles "145").text.contains
      "援用しなければ、裁判所がこれによって裁判をすることができない" = true := by native_decide

theorem national_tax_72_needs_no_invocation :
    (getArticle NationalTax.articles "72").text.contains
      "その援用を要せず、また、その利益を放棄することができないものとする" = true := by native_decide

theorem national_tax_72_applies_civil_code_subject_to_its_own_rules :
    (getArticle NationalTax.articles "72").text.contains
      "この節に別段の定めがあるものを除き、民法の規定を準用する" = true := by native_decide

theorem local_tax_18_needs_no_invocation :
    (getArticle LocalTax.articles "18").text.contains
      "時効の援用を要せず、また、その利益を放棄することができないものとする" = true := by native_decide

/-- Whether a completed limitation period must be invoked before it takes effect. -/
def invocationNeeded (taxCollectionRight : Bool) : Bool :=
  if taxCollectionRight then false   -- 72条2項, which 72条3項 puts ahead of 民法
  else true                          -- 民法145条

theorem limitation_invocation_differs :
    invocationNeeded false = true ∧ invocationNeeded true = false := by decide

/-! ## 5. 期間の末日: 民法142条 vs 国税通則法10条2項・地方税法20条の5第2項

民法142条 moves the end of a period past a holiday only 「その日に取引をしない慣習が
ある場合に限り」.  国税通則法10条2項 moves a tax deadline past a Sunday, a national
holiday, any other general holiday 「又は政令で定める日」 with no custom requirement;
地方税法20条の5第2項 does the same and borrows only 民法142条's list of holidays.  The
cabinet orders (国税通則法施行令2条2項, 地方税法施行令6条の18第2項) name Saturdays and
29–31 December.  Those orders are not in the corpus, so `taxDeadlineMoves` takes their
content as stated in the research note rather than as a checked string.

民法138条 yields to 「法令…に特別の定めがある場合」, so again an explicit override.
-/

theorem civil_142_requires_custom :
    (getArticle Civil.articles "142").text.contains
      "その日に取引をしない慣習がある場合に限り、期間は、その翌日に満了する" = true := by native_decide

theorem civil_138_yields_to_special_rules :
    (getArticle Civil.articles "138").text.contains
      "法令若しくは裁判上の命令に特別の定めがある場合" = true := by native_decide

theorem national_tax_10_moves_deadline_without_custom :
    (getArticle NationalTax.articles "10").text.contains
      "政令で定める日に当たるときは、これらの日の翌日をもつてその期限とみなす" = true := by native_decide

theorem local_tax_20_5_skips_civil_142 :
    (getArticle LocalTax.articles "20_5").text.contains
      "民法第百三十九条から第百四十一条まで及び第百四十三条に定めるところによる" = true ∧
    (getArticle LocalTax.articles "20_5").text.contains
      "民法第百四十二条に規定する休日その他政令で定める日に該当するときは" = true := by native_decide

inductive Day where
  | businessDay
  | saturday
  | sunday
  | nationalHoliday
  | yearEnd          -- 12月29日〜31日 on a weekday
  deriving DecidableEq, Repr

/-- 民法142条, for a day that counts as a holiday under that article. -/
def civilPeriodMoves (holiday custom : Bool) : Bool := holiday && custom

/-- 国税通則法10条2項 with 施行令2条2項. -/
def taxDeadlineMoves : Day → Bool
  | .businessDay => false
  | _ => true

/-- A Saturday with no custom of not trading: the tax deadline moves, the civil period
does not (even if a Saturday were treated as a holiday under 142条). -/
theorem saturday_without_custom :
    civilPeriodMoves true false = false ∧ taxDeadlineMoves .saturday = true := by decide

/-! ## 6. 到達か発信か: 民法97条1項 vs 国税通則法22条

民法97条1項: a declaration takes effect when it reaches the other party.
国税通則法22条: a tax return sent by post or 信書便 counts as filed on the date of the
postmark.  (地方税法20条の5の3 is the local-tax counterpart.)
-/

theorem civil_97_arrival_rule :
    (getArticle Civil.articles "97").text.contains
      "意思表示は、その通知が相手方に到達した時からその効力を生ずる" = true := by native_decide

theorem national_tax_22_postmark_rule :
    (getArticle NationalTax.articles "22").text.contains "通信日付印により表示された日" = true ∧
    (getArticle NationalTax.articles "22").text.contains "その提出がされたものとみなす" = true := by
  native_decide

/-- The day a mailed document takes effect, given the day it was posted and the day it arrived. -/
def effectiveDay (postmarkRule : Bool) (posted arrived : Nat) : Nat :=
  if postmarkRule then posted else arrived

/-- Posted on the last day (day 0), delivered the next day: on time for tax, late under 97条. -/
theorem posted_on_deadline :
    effectiveDay true 0 1 ≤ 0 ∧ ¬ (effectiveDay false 0 1 ≤ 0) := by decide

/-! ## 7. 相続分: 国税通則法5条2項 vs 民法902条の2

国税通則法5条2項 (and 地方税法9条2項) apportion the deceased's tax among the heirs by
「民法第九百条から第九百二条まで…の規定によるその相続分」, which includes a share fixed by
will (902条).  民法902条の2 (in force 2019-07-01) lets an ordinary creditor of the
deceased claim by the statutory shares (900条・901条) even when the will fixes other
shares.  The range 「第九百条から第九百二条まで」 does not reach 902条の2, and 5条2項 kept
its wording across 2019-07-01.  So for the same estate the tax authority's claim on an
heir follows the will, and an ordinary creditor's claim may follow the statute.

5条3項 softens this: an heir who actually received more than their share of the tax is
liable for the others' tax up to the excess.  The model below leaves 5条3項 out; it is
kept as the first statement of the asymmetry.  `LawJP/InheritanceShare.lean` adds 5条3項
and 国税徴収法39条 and compares several scenarios (`research/inheritance-share-gap.md`).
-/

theorem national_tax_5_apportions_by_share_incl_will :
    (getArticle NationalTax.articles "5").text.contains
      "民法第九百条から第九百二条まで（法定相続分・代襲相続人の相続分・遺言による相続分の指定）の規定によるその相続分により" = true := by
  native_decide

theorem national_tax_5_does_not_cite_902_2 :
    (getArticle NationalTax.articles "5").text.contains "第九百二条の二" = false := by native_decide

theorem local_tax_9_apportions_by_share_incl_will :
    (getArticle LocalTax.articles "9").text.contains
      "民法第九百条から第九百二条までの規定によるその相続分により" = true := by native_decide

theorem civil_902_2_creditor_may_use_statutory_share :
    (getArticle Civil.articles "902_2").text.contains
      "前条の規定による相続分の指定がされた場合であっても、各共同相続人に対し、第九百条及び第九百一条の規定により算定した相続分に応じてその権利を行使することができる" = true := by
  native_decide

/-- Two children inherit; the will gives child 0 nothing and child 1 everything.
Shares are in percent. -/
def statutoryShare (_child : Nat) : Nat := 50

def willShare (child : Nat) : Nat := if child = 0 then 0 else 100

/-- 国税通則法5条2項: the tax is split by the share under 900条–902条 (here, the will). -/
def taxClaim (tax child : Nat) : Nat := tax * willShare child / 100

/-- 民法902条の2: a creditor may claim by the statutory share. -/
def creditorClaim (debt child : Nat) : Nat := debt * statutoryShare child / 100

theorem share_asymmetry :
    taxClaim 1000000 0 = 0 ∧ creditorClaim 1000000 0 = 500000 := by decide

end TaxCivil
end LawJP
