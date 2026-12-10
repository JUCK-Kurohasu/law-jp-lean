import LawJP.Kernel
import LawJP.Corpus.TaxSpecialMeasures
import LawJP.Corpus.IncomeTax
import LawJP.Corpus.CorporationTax
import LawJP.Corpus.LocalTax
import LawJP.Corpus.TaxCollection
import LawJP.Corpus.InheritanceTax
import LawJP.Corpus.Penal
import LawJP.Corpus.PetroleumCoalTax
import LawJP.Corpus.LocalCorporationTax
import LawJP.Corpus.AdminAppeal
import LawJP.Corpus.GasolineTax
import LawJP.Corpus.LocalGasolineTax
import LawJP.Corpus.LiquorTax
import LawJP.Corpus.LandValueTax
import LawJP.Corpus.ProvisionalRegistration

/-!
# 読替えの参照先を確かめたこと（税法・民法 8 法令の未検査 124 件）

See `research/read-across-targets.md`.  Before this step, 124 read-across phrases in the
eight tax / Civil Code laws had a target the checker could not resolve.  85 named a law
outside the corpus; eight laws were added for them.  26 had been attributed to the wrong
law by the checker, and 13 named a whole chapter or section.  After the fixes every one of
the 124 resolves, and in every one the quoted phrase is in its target.

* §1: the 26 租税特別措置法 rows read 所得税法 / 法人税法 articles that follow 「同法第N条
  及び」.  The checker had put them in 租税特別措置法, which has no such article.
* §2: one row for each added law.  The source quotes the phrase, and the named article
  contains it.
* §3: the alias 「四十年法」 (地方税法, 附則 of 昭和39年法律第29号) matched inside 「（明治四十年法律第四十五号）」,
  so references after a law-number parenthesis went to 地方税法.  The right targets are below.
* §4: two places where the checker's text and the law's layout differ: a heading
  (見出し) and the cells of a 号 written in two columns.

Every string is checked against the generated corpus (e-Gov Laws API v2, revisions
listed in `data/laws.json`).
-/

set_option maxRecDepth 1000000
set_option maxHeartbeats 0

namespace LawJP
namespace ReadAcrossTargets

open LawJP.Corpus

/-- `src` contains the read-across clause (「X法第N条中「quote」」) and the article `tgt`
that the clause names contains `quote`, so the substitution can fire. -/
abbrev ReadsAcross (src tgt : Article) (clause quote : String) : Prop :=
  src.text.contains clause = true ∧ tgt.text.contains quote = true

/-! ## 1. 「同法第九十三条第一項及び第百六十五条の五の三第一項中」: the second article is 所得税法's

租税特別措置法9条の6〜9条の6の4 read 所得税法165条の5の3 and 法人税法144条の2の2, and
28条の4・31条・37条の10・41条の14 read 所得税法165条の6, each as the second article of a list
that begins with a law name or 同法.  租税特別措置法 itself has none of these articles.
-/

theorem tsm_has_no_165_5_3_144_2_2_165_6 :
    hasArticle TaxSpecialMeasures.articles "165_5_3" = false ∧
    hasArticle TaxSpecialMeasures.articles "144_2_2" = false ∧
    hasArticle TaxSpecialMeasures.articles "165_6" = false := by
  native_decide

theorem tsm_9_6_reads_income_tax_165_5_3 :
    ReadsAcross (getArticle TaxSpecialMeasures.articles "9_6") (getArticle IncomeTax.articles "165_5_3")
      "同法第九十三条第一項及び第百六十五条の五の三第一項中「の収益の分配」" "の収益の分配" := by
  native_decide

theorem tsm_9_6_reads_corporation_tax_144_2_2 :
    ReadsAcross (getArticle TaxSpecialMeasures.articles "9_6") (getArticle CorporationTax.articles "144_2_2")
      "法人税法第六十九条の二第一項及び第百四十四条の二の二第一項中「の収益の分配」" "の収益の分配" ∧
    (getArticle CorporationTax.articles "144_2_2").text.contains "同項又は同法" = true := by
  native_decide

theorem tsm_28_4_reads_income_tax_165_6 :
    ReadsAcross (getArticle TaxSpecialMeasures.articles "28_4") (getArticle IncomeTax.articles "165_6")
      "同法第九十五条及び第百六十五条の六中「その年分の所得税の額」" "その年分の所得税の額" := by
  native_decide

/-! ## 2. One row for each added law

The 85 rows that named a law outside the corpus all find their phrase once the law is in
the corpus.  One row per law: -/

theorem tsm_90_3_3_reads_petroleum_coal_tax_18_2 :
    ReadsAcross (getArticle TaxSpecialMeasures.articles "90_3_3") (getArticle PetroleumCoalTax.articles "18_2")
      "石油石炭税法第十八条の二中「第四条及び第十三条から第十七条まで」" "第四条及び第十三条から第十七条まで" := by
  native_decide

theorem tsm_66_4_reads_local_corporation_tax_26 :
    ReadsAcross (getArticle TaxSpecialMeasures.articles "66_4") (getArticle LocalCorporationTax.articles "26")
      "地方法人税法第二十六条第一項中「第七十条第三項」" "第七十条第三項" := by
  native_decide

theorem local_tax_433_reads_admin_appeal_53 :
    ReadsAcross (getArticle LocalTax.articles "433") (getArticle AdminAppeal.articles "53")
      "同法第五十三条中「第三十三条の規定による提出要求に応じて提出された書類その他の物件」"
      "第三十三条の規定による提出要求に応じて提出された書類その他の物件" := by
  native_decide

theorem tsm_89_2_reads_gasoline_tax_13_2 :
    ReadsAcross (getArticle TaxSpecialMeasures.articles "89_2") (getArticle GasolineTax.articles "13_2")
      "揮発油税法第十三条の二中「第三条及び第十条から第十二条の二まで」" "第三条及び第十条から第十二条の二まで" := by
  native_decide

theorem tsm_89_2_reads_local_gasoline_tax_14_2 :
    ReadsAcross (getArticle TaxSpecialMeasures.articles "89_2") (getArticle LocalGasolineTax.articles "14_2")
      "地方揮発油税法第十四条の二中「第五条及び第七条」" "第五条及び第七条" := by
  native_decide

theorem tsm_87_8_reads_liquor_tax_46 :
    ReadsAcross (getArticle TaxSpecialMeasures.articles "87_8") (getArticle LiquorTax.articles "46")
      "酒税法第四十六条中「酒類製造者、酒母若しくはもろみの製造者、酒類の販売業者又は特例申告者」"
      "酒類製造者、酒母若しくはもろみの製造者、酒類の販売業者又は特例申告者" := by
  native_decide

theorem tsm_71_7_reads_land_value_tax_29 :
    ReadsAcross (getArticle TaxSpecialMeasures.articles "71_7") (getArticle LandValueTax.articles "29")
      "及び同法第二十九条中「第十七条」" "第十七条" := by
  native_decide

theorem tax_collection_52_2_reads_provisional_registration_15 :
    ReadsAcross (getArticle TaxCollection.articles "52_2") (getArticle ProvisionalRegistration.articles "15")
      "同法第十五条中「その決定」" "その決定" := by
  native_decide

/-! ## 3. After a law-number parenthesis: the law is the one named, not 地方税法

地方税法 (附則 of 昭和39年法律第29号) defines 「以下「四十年法」という」.  As a name, 「四十年法」 also matched inside
「（明治四十年法律第四十五号）」 and 「（昭和四十年法律第三十三号）」, so the parser
attributed the following articles to 地方税法.  These are the targets the text names. -/

theorem liquor_tax_10_cites_penal_204 :
    (getArticle LiquorTax.articles "10").text.contains
      "刑法（明治四十年法律第四十五号）第二百四条（傷害）" = true ∧
    (getArticle Penal.articles "204").caption = "（傷害）" := by
  native_decide

theorem inheritance_tax_1_3_cites_income_tax_137_2_3 :
    (getArticle InheritanceTax.articles "1_3").text.contains
      "所得税法（昭和四十年法律第三十三号）第百三十七条の二（国外転出をする場合の譲渡所得等の特例の適用がある場合の納税猶予）" = true ∧
    (getArticle IncomeTax.articles "137_2").caption =
      "（国外転出をする場合の譲渡所得等の特例の適用がある場合の納税猶予）" ∧
    (getArticle IncomeTax.articles "137_3").caption =
      "（贈与等により非居住者に資産が移転した場合の譲渡所得等の特例の適用がある場合の納税猶予）" := by
  native_decide

/-! ## 4. Headings and two-column 号

* 行政不服審査法別表第三 reads 「第三十条の見出し」中「反論書等」.  The phrase is in the
  heading of 30条 and not in its text.
* 地方税法433条 quotes 行政不服審査法41条2項1号ホ as 「第三十三条前段　書類その他の物件」,
  with a full-width space between the two cells of the 号.  The corpus joins the cells with
  an ASCII space, and the checker had joined them with nothing.
-/

theorem admin_appeal_30_phrase_only_in_heading :
    (getArticle AdminAppeal.articles "30").caption = "（反論書等の提出）" ∧
    (getArticle AdminAppeal.articles "30").text.contains "反論書等" = false := by
  native_decide

theorem local_tax_433_quotes_two_column_item :
    (getArticle LocalTax.articles "433").text.contains "「第三十三条前段　書類その他の物件」" = true ∧
    (getArticle AdminAppeal.articles "41").text.contains "第三十三条前段 書類その他の物件" = true ∧
    (getArticle AdminAppeal.articles "41").text.contains "第三十三条前段　書類その他の物件" = false := by
  native_decide

end ReadAcrossTargets
end LawJP
