import LawJP.Kernel
import LawJP.Corpus.Civil
import LawJP.Corpus.NationalTax
import LawJP.Corpus.LocalTax
import LawJP.Corpus.TaxCollection

/-!
# 相続分の差: 国税通則法5条 vs 民法902条の2

See `research/inheritance-share-gap.md` for the sources (the 国税庁 circulars, the
1959 drafting record as reported in 税務大学校論叢90号, and the court decisions), the
scenarios, and the points that remain uncertain.

When there are two or more heirs, 国税通則法5条2項 splits the deceased's tax by the share
under 民法900条–902条, which includes a share fixed by will.  民法902条の2 lets an
ordinary creditor of the deceased claim by the statutory share whatever the will says.
5条3項 then adds a liability that private law does not have: an heir who acquired more
by inheritance than their own share of the tax answers for the other heirs' tax up to the
excess.  国税徴収法39条 reaches gratuitous transfers, which 国税庁 reads to include a
特定遺贈.

§1 checks the wording of each provision against the generated corpus.  §2–§3 are a
hand model with two heirs: it restates what the provisions say for one set of facts and
lets Lean decide the comparison.  It is not a general theory of either statute.  In
particular it does not model property limits (what can actually be seized), priority
between creditors (国税徴収法8条), 相続放棄 or 限定承認; the research note covers those
in prose.
-/

set_option maxRecDepth 1000000
set_option maxHeartbeats 0

namespace LawJP
namespace InheritanceShare

open LawJP.Corpus

/-! ## 1. Wording -/

/-- 5条1項: 「相続」 includes a 包括遺贈 and 「相続人」 includes a 包括受遺者. -/
theorem national_tax_5_1_counts_universal_bequest :
    (getArticle NationalTax.articles "5").text.contains "相続（包括遺贈を含む。以下同じ。）" = true ∧
    (getArticle NationalTax.articles "5").text.contains "相続人（包括受遺者を含む。以下同じ。）" = true := by
  native_decide

/-- 5条3項: liability for the other heirs' tax, capped by the excess acquisition. -/
theorem national_tax_5_3_excess_liability :
    (getArticle NationalTax.articles "5").text.contains
      "相続によつて得た財産の価額が同項の規定により計算した国税の額を超える者があるときは、その相続人は、その超える価額を限度として、他の相続人が前二項の規定により承継する国税を納付する責めに任ずる" = true := by
  native_decide

/-- 地方税法9条3項: the same rule for local taxes. -/
theorem local_tax_9_3_excess_liability :
    (getArticle LocalTax.articles "9").text.contains
      "そのこえる価額を限度として、他の相続人が同項の規定により納付し、又は納入すべき地方団体の徴収金を納付し、又は納入する責に任ずる" = true := by
  native_decide

/-- 民法902条の2ただし書: once the creditor accepts the will's shares from one heir,
the statutory-share claim is gone. -/
theorem civil_902_2_approval_clause :
    (getArticle Civil.articles "902_2").text.contains
      "ただし、その債権者が共同相続人の一人に対してその指定された相続分に応じた債務の承継を承認したときは、この限りでない" = true := by
  native_decide

/-- 民法902条の2 names only a share fixed under 902条.  It does not mention a 包括遺贈,
although 990条 gives a 包括受遺者 the rights and duties of an heir.  Whether 902条の2
reaches a 包括遺贈 is a question of interpretation that this text does not settle. -/
theorem civil_902_2_names_only_designation :
    (getArticle Civil.articles "902_2").text.contains "前条の規定による相続分の指定" = true ∧
    (getArticle Civil.articles "902_2").text.contains "包括遺贈" = false ∧
    (getArticle Civil.articles "990").text.contains "包括受遺者は、相続人と同一の権利義務を有する" = true := by
  native_decide

/-- 国税徴収法39条: gratuitous transfers and other dispositions that benefit a third
party; a relative is liable up to the whole benefit, anyone else up to what remains. -/
theorem tax_collection_39_reaches_gratuitous_transfers :
    (getArticle TaxCollection.articles "39").text.contains "無償又は著しく低い額の対価による譲渡" = true ∧
    (getArticle TaxCollection.articles "39").text.contains "その他第三者に利益を与える処分" = true ∧
    (getArticle TaxCollection.articles "39").text.contains "これらの処分により受けた利益が現に存する限度" = true ∧
    (getArticle TaxCollection.articles "39").text.contains "これらの処分により受けた利益の限度" = true := by
  native_decide

/-- 国税徴収法51条1項: seize the inherited property first. -/
theorem tax_collection_51_estate_first :
    (getArticle TaxCollection.articles "51").text.contains
      "まず相続財産を差し押えるように努めなければならない" = true := by
  native_decide

/-! ## 2. Model -/

/-- Two heirs. -/
inductive Heir
  | a
  | b
  deriving DecidableEq, Repr

def Heir.other : Heir → Heir
  | .a => .b
  | .b => .a

/-- One estate.  Shares are in percent; money is in units of 万円.

* `stat` is the statutory share (民法900条・901条).
* `des` is the share that 5条2項 uses: the will's share if there is one (902条),
  otherwise the statutory share.
* `acq` is 「相続によつて得た財産の価額」 in 5条3項, after any partition.
* `tax` is the deceased's tax; `debt` is one ordinary debt of the deceased. -/
structure Estate where
  stat : Heir → Nat
  des : Heir → Nat
  acq : Heir → Nat
  tax : Nat
  debt : Nat

/-- 5条2項: an heir's share of the deceased's tax. -/
def taxShare (e : Estate) (h : Heir) : Nat := e.tax * e.des h / 100

/-- 5条3項: by how much the heir's acquisition exceeds their own share of the tax
(0 when it does not; `Nat` subtraction truncates). -/
def excess (e : Estate) (h : Heir) : Nat := e.acq h - taxShare e h

/-- What the tax office can demand of heir `h`: their own share (5条2項) plus the
other heir's share, capped by the excess (5条3項). -/
def taxReach (e : Estate) (h : Heir) : Nat :=
  taxShare e h + min (excess e h) (taxShare e h.other)

/-- 民法902条の2本文: an ordinary creditor's claim on `h` by the statutory share. -/
def creditorByStatute (e : Estate) (h : Heir) : Nat := e.debt * e.stat h / 100

/-- 民法902条の2ただし書: the claim on `h` once the creditor has accepted the will. -/
def creditorByWill (e : Estate) (h : Heir) : Nat := e.debt * e.des h / 100

/-- 国税徴収法39条, read with 国税庁's circular (39条関係3: a 特定遺贈 is a 「譲渡」).
The recipient answers only for the part of the tax that cannot be collected from the
taxpayer (`shortfall`): a relative up to the whole `benefit`, anyone else up to the
part of it that `remains`. -/
def secondTier (benefit remains shortfall : Nat) (relative : Bool) : Nat :=
  min shortfall (if relative then benefit else min remains benefit)

/-! ### General facts about the model -/

/-- A will cannot shrink an ordinary creditor's statutory-share claim. -/
theorem creditor_claim_ignores_will (e : Estate) (d : Heir → Nat) (h : Heir) :
    creditorByStatute { e with des := d } h = creditorByStatute e h := rfl

/-- An heir who acquired nothing by inheritance carries no 5条3項 liability. -/
theorem no_acquisition_no_excess_liability (e : Estate) (h : Heir) (h0 : e.acq h = 0) :
    taxReach e h = taxShare e h := by
  simp [taxReach, excess, h0]

/-- An heir whom the will gives nothing, and who acquired nothing, owes the tax office
nothing under 5条. -/
theorem zero_share_zero_tax (e : Estate) (h : Heir) (hd : e.des h = 0) (h0 : e.acq h = 0) :
    taxReach e h = 0 := by
  simp [taxReach, excess, taxShare, hd, h0]

/-- 5条3項 never makes an heir answer for more than both shares together. -/
theorem tax_reach_le_both_shares (e : Estate) (h : Heir) :
    taxReach e h ≤ taxShare e h + taxShare e h.other :=
  Nat.add_le_add_left (Nat.min_le_right _ _) _

/-- Nor for more than their own share plus what they acquired beyond it. -/
theorem tax_reach_le_share_plus_excess (e : Estate) (h : Heir) :
    taxReach e h ≤ taxShare e h + excess e h :=
  Nat.add_le_add_left (Nat.min_le_left _ _) _

/-! ## 3. Scenarios

Two children inherit; each statutory share is 50%.  The deceased owed tax 600 and an
ordinary debt 600 (万円). -/

/-- The will gives A nothing and B everything; B takes the whole estate (1,000). -/
def willOnly : Estate where
  stat := fun _ => 50
  des := fun | .a => 0 | .b => 100
  acq := fun | .a => 0 | .b => 1000
  tax := 600
  debt := 600

/-- The will shields A from the tax but not from the ordinary creditor. -/
theorem will_only_shields_a_from_tax_not_from_creditor :
    taxReach willOnly .a = 0 ∧ creditorByStatute willOnly .a = 300 ∧
    taxReach willOnly .b = 600 ∧ creditorByWill willOnly .b = 600 := by
  decide

/-- No will, but the partition gives A the whole estate. -/
def partitionSkew : Estate where
  stat := fun _ => 50
  des := fun _ => 50
  acq := fun | .a => 1000 | .b => 0
  tax := 600
  debt := 600

/-- 5条3項 lets the tax office collect the whole tax from A; the ordinary creditor can
claim only half from A (it would need 詐害行為取消 to reach further). -/
theorem partition_skew_tax_reaches_a_fully :
    taxReach partitionSkew .a = 600 ∧ creditorByStatute partitionSkew .a = 300 := by
  decide

/-- The will gives A 25% and B 75%, but the partition gives A 750 of 1,000. -/
def willThenPartition : Estate where
  stat := fun _ => 50
  des := fun | .a => 25 | .b => 75
  acq := fun | .a => 750 | .b => 250
  tax := 600
  debt := 600

theorem will_then_partition :
    taxShare willThenPartition .a = 150 ∧ taxReach willThenPartition .a = 600 ∧
    creditorByStatute willThenPartition .a = 300 ∧ creditorByWill willThenPartition .a = 150 := by
  decide

/-- The will gives B everything but leaves A a 特定遺贈 of 400; B takes the remaining
600.  The tax is 800, and B has nothing else, so 200 cannot be collected from B.

The model counts the bequest as not 「相続によつて得た財産」 (`acq .a = 0`); the research
note marks that reading as uncertain. -/
def bequestCase : Estate where
  stat := fun _ => 50
  des := fun | .a => 0 | .b => 100
  acq := fun | .a => 0 | .b => 600
  tax := 800
  debt := 0

/-- 5条 does not reach A; 39条 reaches A for the shortfall.  A child is a relative under
国税徴収法施行令14条2項1号, so A answers up to the whole benefit even after spending it;
a non-relative who spent it would answer for nothing. -/
theorem bequest_reached_by_39_not_5 :
    taxReach bequestCase .a = 0 ∧
    secondTier 400 0 (800 - 600) true = 200 ∧
    secondTier 400 0 (800 - 600) false = 0 := by
  decide

/-- After 2019 a forced-share claim (民法1046条) is a money claim against the heir the
will favoured.  Whether the 300 that A recovers counts as 「相続によつて得た財産」 in
5条3項 decides whether the tax office can reach A at all.  Neither reading is settled
by a source this project checked. -/
def forcedShare (counted : Bool) : Estate where
  stat := fun _ => 50
  des := fun | .a => 0 | .b => 100
  acq := fun | .a => if counted then 300 else 0 | .b => 1700
  tax := 600
  debt := 600

theorem forced_share_reading_decides :
    taxReach (forcedShare true) .a = 300 ∧ taxReach (forcedShare false) .a = 0 := by
  decide

end InheritanceShare
end LawJP
