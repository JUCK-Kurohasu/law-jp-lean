/-!
# Kernel: the shapes the generated layers speak in

The corpus is generated from the e-Gov Laws API XML. The kernel is hand-written and
lets the proof checker state facts about that data: that a cited article exists, that a
cited article is 削除, and which references fail.
-/

namespace LawJP

structure Article where
  law : String
  num : String
  title : String
  caption : String
  text : String
  deleted : Bool
  supplementary : Bool
  paragraphs : Nat
  deriving Repr, DecidableEq, Inhabited

inductive RefStatus where
  | ok
  | missing
  | deleted
  | external
  deriving Repr, DecidableEq, Inhabited

structure Ref where
  law : String
  fromNum : String
  targetLaw : String
  targetNum : String
  status : RefStatus
  supplementary : Bool
  deriving Repr, DecidableEq, Inhabited

def Ref.failed (r : Ref) : Bool := r.status == .missing || r.status == .deleted

end LawJP

namespace LawJP

/-- Look up an article by its number in a generated corpus. -/
def getArticle (arts : List Article) (num : String) : Article :=
  match arts.find? (fun a => a.num == num) with
  | some a => a
  | none => ⟨"", num, "", "", "", true, false, 0⟩

/-- Whether the corpus contains an article with this number. -/
def hasArticle (arts : List Article) (num : String) : Bool :=
  (arts.find? (fun a => a.num == num)).isSome

/-- The number of the article immediately before `num` in the list, if any. -/
def previousNum (arts : List Article) (num : String) : Option String :=
  let rec go : List Article → Option String
    | [] => none
    | [_] => none
    | a :: b :: rest =>
      if b.num == num then some a.num else go (b :: rest)
  go arts

/-- A read-across quotes `quote`, but the quoted provision does not contain it,
so the substitution cannot fire. -/
abbrev QuoteMismatch (src tgt : Article) (quote : String) : Prop :=
  src.text.contains quote = true ∧ tgt.text.contains quote = false

end LawJP
