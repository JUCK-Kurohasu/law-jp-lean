import LawJP.Kernel
import LawJP.Corpus.Election

/-!
# Historical snapshot: the 公職選挙法 e-mail penalty gap

The corpus stores the text in force on the snapshot date.  A fault that was
repaired by a later amendment disappears from that text, so it cannot be seen
from the current article alone.  This file records the relevant strings of the
revision in force from 2019-06-01 to 2021-06-01 (revision id
`325AC1000000100_20190601_501AC0000000001`, 令和元年法律第一号) and checks them
against the current text.

The state of play in that window:

* art. 142-4 para. 6 is an opt-out **send ban**; it imposes no display duty.
* art. 142-4 para. 7 is the **display duty** (what an election e-mail must show).
* art. 244 para. 1 item 2-2 punishes "violating art. 142-4 **para. 6** by not
  displaying the matters prescribed in that paragraph".

So the penalty item pointed at the paragraph that has nothing to display, and
the paragraph that does impose the duty was never listed.  Neither the display
duty (para. 7) nor the send ban (para. 6) was punishable under art. 244 in that
window.  令和三年法律第五十一号 (in force 2021-06-02) repointed the item at
para. 7.

The strings are quoted from the e-Gov Laws API v2 snapshot
(`/api/2/law_data/325AC1000000100?asof=2019-07-01`).  They are recorded by hand
because the generated corpus holds only the current revision.
-/

set_option maxRecDepth 1000000
set_option maxHeartbeats 0

namespace LawJP
namespace Historical

open LawJP.Corpus

/-- art. 142-4 para. 6 in force 2019-06-01 .. 2021-06-01: an opt-out send ban. -/
def election_2019_142_4_para6 : String :=
  "６選挙運動用電子メール送信者は、第二項各号に掲げる者から、選挙運動用電子メールの送信をしないように求める電子メールアドレスを明らかにして電子メールの送信その他の方法により当該電子メールアドレスに選挙運動用電子メールの送信をしないように求める旨の通知を受けたときは、当該電子メールアドレスに選挙運動用電子メールの送信をしてはならない。"

/-- art. 142-4 para. 7 in force 2019-06-01 .. 2021-06-01: the display duty. -/
def election_2019_142_4_para7 : String :=
  "７選挙運動用電子メール送信者は、選挙運動用電子メールの送信に当たつては、当該選挙運動用電子メールを利用する方法により頒布される文書図画に次に掲げる事項を正しく表示しなければならない。"

/-- art. 244 para. 1 item 2-2 as it stood in the same window. -/
def election_2019_244_item : String :=
  "二の二第百四十二条の四第六項の規定に違反して同項に規定する事項を表示しなかつた者"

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

/-- In the 2019 text the display duty is in a paragraph the penalty does not
name, and the paragraph the penalty names carries no display duty. -/
theorem election_2019_display_duty_is_unpenalised :
    election_2019_142_4_para7.contains "表示しなければならない" = true
      ∧ election_2019_142_4_para6.contains "表示" = false
      ∧ election_2019_244_item.contains "第七項" = false := by
  refine ⟨?_, ?_, ?_⟩ <;> native_decide

end Historical
end LawJP
