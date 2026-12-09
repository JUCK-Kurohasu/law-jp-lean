import LawJP.Kernel
import LawJP.Corpus.Election

/-!
# Historical snapshot: the 公職選挙法 e-mail penalty gap

The corpus stores the text in force on the snapshot date.  A fault that was
repaired by a later amendment disappears from that text, so it cannot be seen
from the current article alone.  This file records the relevant strings of the
revisions in force from 2018-10-25 to 2021-06-01 and checks them against the
current text.

平成三十年法律第七十五号 (in force 2018-10-25) inserted a new para. 4 into
art. 142-4, moving the send ban from para. 5 to para. 6 and the display duty
from para. 6 to para. 7.  The same act updated art. 243 but not art. 244.
The state of play from 2018-10-25 to 2021-06-01:

* art. 142-4 para. 6 is an opt-out **send ban**; it imposes no display duty.
* art. 142-4 para. 7 is the **display duty** (what an election e-mail must show).
* art. 243 para. 1 item 3-2 punishes sending in breach of para. 2 **or para. 6**
  (up to two years' imprisonment or a fine of up to 500,000 yen).
* art. 244 para. 1 item 2-2 punishes "violating art. 142-4 **para. 6** by not
  displaying the matters prescribed in that paragraph".

So the send ban stayed punishable under art. 243, but no penalty named the
display duty: art. 244 pointed at the paragraph that has nothing to display.
令和三年法律第五十一号 (in force 2021-06-02) repointed the art. 244 item at
para. 7.  Its proposer told the House of Councillors that the 2018 error
「罰則の適用可能性に疑義を生じさせており」 (proposal speech, 2021-05-12).

The strings are quoted from the e-Gov Laws API v2 snapshot
(`/api/2/law_data/325AC1000000100?asof=2019-07-01`, which returns
`325AC1000000100_20190601_501AC0000000001`).  They are identical in all nine
revisions in force in the window, from `325AC1000000100_20181025_430AC0100000075`
to `325AC1000000100_20201212_502AC1000000045`, and in none of them does any other
main-provision article cite art. 142-4 para. 7 (checked with
`tools/egov_article.py`; see `research/verification-2026-12-09.md`).  They are
recorded by hand because the generated corpus holds only the current revision.
The `election_2019_` prefix names the snapshot that was quoted, not the window.
-/

set_option maxRecDepth 1000000
set_option maxHeartbeats 0

namespace LawJP
namespace Historical

open LawJP.Corpus

/-- art. 142-4 para. 6 in force 2018-10-25 .. 2021-06-01: an opt-out send ban. -/
def election_2019_142_4_para6 : String :=
  "６選挙運動用電子メール送信者は、第二項各号に掲げる者から、選挙運動用電子メールの送信をしないように求める電子メールアドレスを明らかにして電子メールの送信その他の方法により当該電子メールアドレスに選挙運動用電子メールの送信をしないように求める旨の通知を受けたときは、当該電子メールアドレスに選挙運動用電子メールの送信をしてはならない。"

/-- art. 142-4 para. 7 in force 2018-10-25 .. 2021-06-01: the display duty. -/
def election_2019_142_4_para7 : String :=
  "７選挙運動用電子メール送信者は、選挙運動用電子メールの送信に当たつては、当該選挙運動用電子メールを利用する方法により頒布される文書図画に次に掲げる事項を正しく表示しなければならない。"

/-- art. 244 para. 1 item 2-2 as it stood in the same window. -/
def election_2019_244_item : String :=
  "二の二第百四十二条の四第六項の規定に違反して同項に規定する事項を表示しなかつた者"

/-- art. 243 para. 1, opening words, in the same window. -/
def election_2019_243_head : String :=
  "次の各号のいずれかに該当する者は、二年以下の禁錮又は五十万円以下の罰金に処する。"

/-- art. 243 para. 1 item 3-2 in the same window: the send-ban penalty, which the
2018 act did update to para. 6. -/
def election_2019_243_item : String :=
  "三の二第百四十二条の四第二項（同条第三項又は第四項において読み替えて適用される場合を含む。）又は第六項の規定に違反して選挙運動用電子メールの送信をした者"

theorem election_2019_para6_has_no_display_duty :
    election_2019_142_4_para6.contains "表示" = false := by
  native_decide

theorem election_2019_para6_is_a_send_ban :
    election_2019_142_4_para6.contains "送信をしてはならない" = true := by
  native_decide

theorem election_2019_display_duty_sits_in_para7 :
    election_2019_142_4_para7.contains "表示しなければならない" = true := by
  native_decide

theorem election_2019_penalty_points_at_para6 :
    election_2019_244_item.contains "第百四十二条の四第六項" = true := by
  native_decide

theorem election_2019_penalty_never_mentions_para7 :
    election_2019_244_item.contains "第百四十二条の四第七項" = false := by
  native_decide

/-- The amended item, in the current corpus, points at para. 7. -/
theorem election_current_penalty_points_at_para7 :
    (getArticle Election.articles "244").text.contains
      "第百四十二条の四第七項" = true := by
  native_decide

/-- In the 2018–2021 text the display duty is in a paragraph the penalty does not
name, and the paragraph the penalty names carries no display duty. -/
theorem election_2019_display_duty_is_unpenalised :
    election_2019_142_4_para7.contains "表示しなければならない" = true
      ∧ election_2019_142_4_para6.contains "表示" = false
      ∧ election_2019_244_item.contains "第七項" = false := by
  refine ⟨?_, ?_, ?_⟩ <;> native_decide

/-- The send ban (para. 6) was not part of the gap: art. 243 punished it. -/
theorem election_2019_send_ban_is_penalised :
    election_2019_243_item.contains
        "又は第六項の規定に違反して選挙運動用電子メールの送信をした者" = true
      ∧ election_2019_243_head.contains "二年以下の禁錮又は五十万円以下の罰金" = true := by
  refine ⟨?_, ?_⟩ <;> native_decide

/-- Of the two penalty items, art. 243 names para. 6 and neither names para. 7,
so the display duty is the only part of art. 142-4 left without a penalty. -/
theorem election_2019_only_display_duty_is_unpenalised :
    election_2019_243_item.contains "第六項" = true
      ∧ election_2019_243_item.contains "第七項" = false
      ∧ election_2019_244_item.contains "第七項" = false := by
  refine ⟨?_, ?_, ?_⟩ <;> native_decide

/-- The current corpus still punishes the send ban under art. 243. -/
theorem election_current_243_penalises_send_ban :
    (getArticle Election.articles "243").text.contains
      "又は第六項の規定に違反して選挙運動用電子メールの送信をした者" = true := by
  native_decide

end Historical
end LawJP
