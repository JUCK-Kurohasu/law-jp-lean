import LawJP.Kernel
import LawJP.Corpus.LandLease
import LawJP.Corpus.Civil
import LawJP.Corpus.LaborStandards
import LawJP.Corpus.Companies
import LawJP.Corpus.CriminalProcedure

/-!
# Normative conflicts, modelled by hand

The reading faults in `LawJP.ReadingFaults` are textual and need no interpretation.
The cases here are normative: two provisions apply to one set of facts and pull in
different directions.  Each case states the textual facts as theorems (so the quotes
are checked against the corpus) and then a tiny model of the competing rules.

These are hand models, not a general deontic logic.  The point is that the premises
are machine-checked against the current e-Gov text, and the arithmetic/ordering
claim is decided by Lean.
-/

set_option maxRecDepth 1000000
set_option maxHeartbeats 0

namespace LawJP
namespace Logic

open LawJP.Corpus

/-! ## 1. 借地借家法3条 vs 民法604条: a 60-year land lease

借地権 includes a 土地の賃借権 (2条1号).  3条 lets the contract set a term longer
than 30 years with no cap.  民法604条 caps every 賃貸借 at 50 years.  29条2項
excludes 604 only for 建物の賃貸借, so a land lease is left with both rules.
-/

theorem land_lease_2_includes_land_lease :
    (getArticle LandLease.articles "2").text.contains
      "建物の所有を目的とする地上権又は土地の賃借権" = true := by native_decide

theorem land_lease_3_contract_term_governs :
    (getArticle LandLease.articles "3").text.contains
      "契約でこれより長い期間を定めたときは、その期間とする" = true := by native_decide

theorem civil_604_caps_at_fifty :
    (getArticle Civil.articles "604").text.contains "五十年を超えることができない" = true ∧
    (getArticle Civil.articles "604").text.contains "その期間は、五十年とする" = true := by
  native_decide

theorem land_lease_29_excludes_only_building_leases :
    (getArticle LandLease.articles "29").text.contains
      "第六百四条の規定は、建物の賃貸借については、適用しない" = true := by native_decide

/-- 29条2項 does not carve out 土地の賃借権. -/
theorem land_lease_29_has_no_land_lease_carve_out :
    (getArticle LandLease.articles "29").text.contains
      "土地の賃借権については、適用しない" = false := by native_decide

/-- The competing rules, as functions from the contract term to the effective term. -/
def landLeaseAct (contractTerm : Nat) : Nat := contractTerm

def civil604 (contractTerm : Nat) : Nat := min contractTerm 50

theorem land_lease_3_and_civil_604_disagree :
    landLeaseAct 60 = 60 ∧ civil604 60 = 50 ∧ landLeaseAct 60 ≠ civil604 60 := by
  decide

/-! ## 2. 労働基準法60条1項 vs 60条3項2号: 18歳未満 and 変形労働時間制

60条1項 says 32条の2–32条の5 do not apply to persons under 18.  60条3項2号
lets an employer use 32条の2 / 32条の4 「の例により」 for persons aged 15–17.
-/

theorem labor_60_1_excludes_under_18 :
    (getArticle LaborStandards.articles "60").text.contains
      "満十八才に満たない者については、これを適用しない" = true := by native_decide

theorem labor_60_3_uses_the_same_rules_by_analogy :
    (getArticle LaborStandards.articles "60").text.contains
      "第三十二条の二又は第三十二条の四及び第三十二条の四の二の規定の例により" = true := by
  native_decide

def directlyApplies (age : Nat) : Bool := 18 ≤ age

def appliesByAnalogy (age : Nat) : Bool := 15 ≤ age && age < 18

/-- For a 17-year-old the direct rule is excluded while the analogy rule is available. -/
theorem labor_60_tension_at_17 :
    directlyApplies 17 = false ∧ appliesByAnalogy 17 = true := by decide

/-! ## 3. 会社法299条1項 vs 303条2項: the 8-week proposal deadline and 2-week notice

A company may give notice 2 weeks before the meeting, while a shareholder proposal
must be made 8 weeks before.  If the meeting is called on the statutory minimum
notice, the proposal deadline has already passed.
-/

theorem companies_299_notice_is_two_weeks :
    (getArticle Companies.articles "299").text.contains "二週間" = true := by native_decide

theorem companies_303_proposal_is_eight_weeks :
    (getArticle Companies.articles "303").text.contains "八週間" = true := by native_decide

/-- Days before the meeting: the proposal deadline (-56) precedes the earliest notice (-14). -/
theorem proposal_deadline_precedes_earliest_notice :
    (-56 : Int) < -14 := by decide

/-! ## 4. 刑事訴訟法: main provisions cite 98条の17 and 98条の18, absent from the main text

The current main provision runs to 98条の11.  96条7項 and 98条の4第2項 cite
98条の17 and 98条の18, which the 2028-05-16 revision inserts.  Until then the
citations have no target in the main text (the supplementary read-across repairs it).
-/

theorem criminal_procedure_96_cites_98_17 :
    (getArticle CriminalProcedure.articles "96").text.contains
      "第九十八条の十七第一項第二号及び第四号" = true := by native_decide

theorem criminal_procedure_98_4_cites_98_18 :
    (getArticle CriminalProcedure.articles "98_4").text.contains
      "第九十八条の十八第三項" = true := by native_decide

theorem criminal_procedure_has_98_11 :
    hasArticle CriminalProcedure.articles "98_11" = true := by native_decide

theorem criminal_procedure_lacks_98_17 :
    hasArticle CriminalProcedure.articles "98_17" = false := by native_decide

theorem criminal_procedure_lacks_98_18 :
    hasArticle CriminalProcedure.articles "98_18" = false := by native_decide

end Logic
end LawJP
