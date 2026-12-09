import LawJP.Kernel
import LawJP.Corpus.Immigration
import LawJP.Corpus.RailwayRule
import LawJP.Corpus.CareRule
import LawJP.Corpus.CareOrder
import LawJP.Corpus.DrugQmsRule
import LawJP.Corpus.DeviceQmsRule
import LawJP.Corpus.EiaRule
import LawJP.Corpus.GasAccountingRule
import LawJP.Corpus.Election

/-!
# Reading faults, machine-checked

A 読替え (read-across) provision quotes a phrase from a target article and says what
the phrase is to be read as.  The substitution is textual: if the quoted phrase does
not occur in the target, the read-across silently does nothing.

Each theorem below is a fact about the article texts fetched from the e-Gov Laws API
and embedded in `LawJP/Corpus`.  `native_decide` evaluates the string search.
-/


set_option maxRecDepth 1000000
set_option maxHeartbeats 0

namespace LawJP
namespace ReadingFaults

open LawJP.Corpus

/-! ## 入管法 13条7項 quotes 41条1項 with 「但し」, the target has 「ただし」 -/

theorem immigration_13_quotes_tadashi_wa :
    (getArticle Immigration.articles "13").text.contains "但し" = true := by native_decide

theorem immigration_41_has_no_tadashi :
    (getArticle Immigration.articles "41").text.contains "但し" = false := by native_decide

theorem immigration_41_has_hiragana_tadashi :
    (getArticle Immigration.articles "41").text.contains "ただし" = true := by native_decide

theorem immigration_13_read_across_fails :
    QuoteMismatch (getArticle Immigration.articles "13") (getArticle Immigration.articles "41") "但し" := by
  native_decide

/-! ## 鉄道事業法施行規則 46条 cites 「前条第二項第一号」 but 45条の2 has one paragraph -/

theorem railway_46_cites_previous_paragraph_2 :
    (getArticle RailwayRule.articles "46").text.contains "前条第二項第一号" = true := by native_decide

theorem railway_45_2_is_previous :
    previousNum RailwayRule.articles "46" = some "45_2" := by native_decide

theorem railway_45_2_has_one_paragraph :
    (getArticle RailwayRule.articles "45_2").paragraphs = 1 := by native_decide

/-- 46条 demands 前条第二項第一号; 前条 is 45条の2 and it has no second paragraph. -/
theorem railway_46_reference_cannot_resolve :
    previousNum RailwayRule.articles "46" = some "45_2" ∧
    (getArticle RailwayRule.articles "46").text.contains "前条第二項第一号" = true ∧
    (getArticle RailwayRule.articles "45_2").paragraphs = 1 := by
  native_decide

/-! ## 介護保険法施行規則 181条 quotes 「六月三十日」, 158条 has 「六月二十日」 -/

theorem care_rule_181_quotes_june30 :
    (getArticle CareRule.articles "181").text.contains "六月三十日" = true := by native_decide

theorem care_rule_158_has_june20 :
    (getArticle CareRule.articles "158").text.contains "六月二十日" = true := by native_decide

theorem care_rule_158_has_no_june30 :
    (getArticle CareRule.articles "158").text.contains "六月三十日" = false := by native_decide

theorem care_rule_181_read_across_fails :
    QuoteMismatch (getArticle CareRule.articles "181") (getArticle CareRule.articles "158") "六月三十日" := by
  native_decide

/-! ## 介護保険法施行令 57条 quotes 42条's 第二項/第三項, 42条 has 第五項/第六項 -/

theorem care_order_57_quotes_para2 :
    (getArticle CareOrder.articles "57").text.contains "同条第二項に規定する特別徴収対象被保険者" = true := by
  native_decide

theorem care_order_42_has_para5 :
    (getArticle CareOrder.articles "42").text.contains "同条第五項に規定する特別徴収対象被保険者" = true := by
  native_decide

theorem care_order_57_read_across_fails :
    QuoteMismatch (getArticle CareOrder.articles "57") (getArticle CareOrder.articles "42")
      "同条第二項に規定する特別徴収対象被保険者" := by
  native_decide

/-! ## 品質管理基準省令 21条 quotes 「第十八条第二項」, 10条 has 「第十八条第三項」 -/

theorem drug_qms_21_quotes_art18para2 :
    (getArticle DrugQmsRule.articles "21").text.contains "第十八条第二項" = true := by native_decide

theorem drug_qms_10_has_art18para3 :
    (getArticle DrugQmsRule.articles "10").text.contains "第十八条第三項" = true := by native_decide

theorem drug_qms_10_has_no_art18para2 :
    (getArticle DrugQmsRule.articles "10").text.contains "第十八条第二項" = false := by native_decide

theorem drug_qms_21_read_across_fails :
    QuoteMismatch (getArticle DrugQmsRule.articles "21") (getArticle DrugQmsRule.articles "10") "第十八条第二項" := by
  native_decide

/-! ## 医療機器QMS省令 83条 quotes 「法第六十八条の二第一項」, 55条 has 「法第六十八条の二の六第一項」 -/

theorem device_qms_83_quotes_art68_2para1 :
    (getArticle DeviceQmsRule.articles "83").text.contains "法第六十八条の二第一項" = true := by
  native_decide

theorem device_qms_55_has_art68_2_6para1 :
    (getArticle DeviceQmsRule.articles "55").text.contains "法第六十八条の二の六第一項" = true := by
  native_decide

theorem device_qms_55_has_no_art68_2para1 :
    (getArticle DeviceQmsRule.articles "55").text.contains "法第六十八条の二第一項" = false := by
  native_decide

theorem device_qms_83_read_across_fails :
    QuoteMismatch (getArticle DeviceQmsRule.articles "83") (getArticle DeviceQmsRule.articles "55")
      "法第六十八条の二第一項" := by
  native_decide

/-! ## 環境影響評価法施行規則 19条の3 quotes 「範囲と想定される」, 1条の2 has 「範囲であると想定される」 -/

theorem eia_19_3_quotes_range :
    (getArticle EiaRule.articles "19_3").text.contains "範囲と想定される" = true := by native_decide

theorem eia_1_2_has_actual_range :
    (getArticle EiaRule.articles "1_2").text.contains "範囲であると想定される" = true := by native_decide

theorem eia_1_2_has_no_quoted_range :
    (getArticle EiaRule.articles "1_2").text.contains "範囲と想定される" = false := by native_decide

theorem eia_19_3_read_across_fails :
    QuoteMismatch (getArticle EiaRule.articles "19_3") (getArticle EiaRule.articles "1_2") "範囲と想定される" := by
  native_decide

/-! ## ガス事業託送供給収支計算規則 10条 quotes 「第十五条第四項の表第十一号」, 6条 has 「第二十一条第四項の表第十一号」 -/

theorem gas_10_quotes_art15para4 :
    (getArticle GasAccountingRule.articles "10").text.contains "第十五条第四項の表第十一号" = true := by
  native_decide

theorem gas_6_has_art21para4 :
    (getArticle GasAccountingRule.articles "6").text.contains "第二十一条第四項の表第十一号" = true := by
  native_decide

theorem gas_6_has_no_art15para4 :
    (getArticle GasAccountingRule.articles "6").text.contains "第十五条第四項の表第十一号" = false := by
  native_decide

theorem gas_10_read_across_fails :
    QuoteMismatch (getArticle GasAccountingRule.articles "10") (getArticle GasAccountingRule.articles "6")
      "第十五条第四項の表第十一号" := by
  native_decide

/-! ## 公職選挙法: current 244条 correctly cites 142条の4第七項 (the 2018–2021 gap is closed) -/

theorem election_142_4_has_seven_paragraphs :
    (getArticle Election.articles "142_4").paragraphs = 7 := by native_decide

theorem election_244_cites_para7 :
    (getArticle Election.articles "244").text.contains "第百四十二条の四第七項" = true := by native_decide

end ReadingFaults
end LawJP
