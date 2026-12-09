# law-jp-lean

日本の現行法令を Lean 4 のデータ層にし、条文どうしの不整合を証明チェッカーで確認する。

[lexifina/lean-us-law](https://github.com/lexifina/lean-us-law) と同じ発想（データは生成、カーネルは手書き）で、
アメリカ法ではなく **e-Gov 法令API の現行日本法** を対象にした小さな実装である。

- データ源: [e-Gov 法令検索](https://laws.e-gov.go.jp/) の法令API v1 `GET /api/1/lawdata/{lawId}`（スナップショット 2026-12-09）
- 証明器: Lean 4.36.0 + Lake 5.0.0（mathlib 非依存）
- 収録: 26法令 / 本体 8,178条 / 附則 4,864条 / 相互参照 54,678件
- `lake build` は約4分で通る

## 結果

| 種別 | 件数 | 検証方法 |
|---|---:|---|
| 読み替え（引用句）の不一致 | **8** | 引用句が引用先に存在しないことを `native_decide` で証明 |
| 規範矛盾の手モデル | **4** | 根拠条文の文字列を証明し、競合する帰結を `decide` で証明 |
| 参照先の不存在（厳密確認） | **2** | 刑訴法 96条7項・98条の4第2項 → 98条の17・98条の18 |
| 参照監査の生データ | 6,843 | パーサによる missing/deleted（誤検出を含む） |

「矛盾」は 3 層に分けて扱う。

1. **読み替え不整合** — 「第X条中『A』とあるのは『B』と読み替える」の `A` が引用先に無い。置換が発火しない。
2. **規範矛盾** — 同じ事実関係に二つの規定が適用され、帰結が食い違う。解釈を含むため、根拠条文を機械確認した上で手でモデル化する。
3. **参照切れ** — 本条が、本条の現行テキストに存在しない条を引用する。

### 1. 読み替え不整合（Lean で機械検証済み）

| 法令 | 引用元 | 引用先 | 引用句 | 引用先の実際 |
|---|---|---|---|---|
| 出入国管理及び難民認定法 | 13条7項 | 41条1項 | 「**但し**」 | 「ただし」（平仮名） |
| 鉄道事業法施行規則 | 46条 | 45条の2（前条） | 「前条第二項第一号」 | 45条の2は**1項しかない** |
| 介護保険法施行規則 | 181条 | 158条 | 「六月**三十**日」 | 「六月**二十**日」 |
| 介護保険法施行令 | 57条 | 42条 | 「同条**第二項**に規定する…」 | 「同条**第五項**に規定する…」 |
| 品質管理基準省令 | 21条 | 10条 | 「第十八条**第二項**」 | 「第十八条**第三項**」 |
| 医療機器QMS省令 | 83条 | 55条 | 「法第六十八条の**二**第一項」 | 「法第六十八条の**二の六**第一項」 |
| 環境影響評価法施行規則 | 19条の3 | 1条の2 | 「範囲**と**想定される」 | 「範囲**であると**想定される」 |
| ガス事業託送供給収支計算規則 | 10条 | 6条 | 「**第十五条**第四項の表第十一号」 | 「**第二十一条**第四項の表第十一号」 |

各段は `LawJP/ReadingFaults.lean` の定理に対応する。たとえば入管法は

```lean
theorem immigration_13_read_across_fails :
    QuoteMismatch (getArticle Immigration.articles "13")
                  (getArticle Immigration.articles "41") "但し" := by
  native_decide
```

`QuoteMismatch src tgt q` は「`src` は `q` を含むが `tgt` は含まない」の略記である。
文字列はすべて生成済みの条文データに対する評価で、手写しではない。

鉄道事業法施行規則は文字列ではなく**項数**の破綻である。

```lean
theorem railway_46_reference_cannot_resolve :
    previousNum RailwayRule.articles "46" = some "45_2" ∧
    (getArticle RailwayRule.articles "46").text.contains "前条第二項第一号" = true ∧
    (getArticle RailwayRule.articles "45_2").paragraphs = 1 := by
  native_decide
```

2019-09-14 に 45条の2（全1項）が挿入され、46条の「前条」が 45条の2 を指すようになった。
しかし 45条の2 に第2項も索道施設の図面も無い。

### 2. 規範矛盾の手モデル（根拠条文は機械確認）

| # | 条項 | 衝突 | 確度 |
|---|---|---|---|
| 1 | 借地借家法3条・4条 / 民法604条 | 60年の土地賃貸借で、3条は60年、604条1項は50年 | 中〜高 |
| 2 | 労基法60条1項 / 60条3項2号 | 18歳未満に「適用しない」32条の2・32条の4を、同じ条が「例により」適用 | 中〜低 |
| 3 | 会社法299条1項 / 303条2項 | 8週間前の株主提案期限が、2週間前の招集通知より先に過ぎる | 中〜低 |
| 4 | 刑訴法96条7項・98条の4第2項 / 98条の17・98条の18 | 本条が本条に無い条を引用（2028-05-16 施行で解消予定） | 中 |

**1. 借地借家法3条 vs 民法604条。** 借地権は「土地の賃借権」を含む（2条1号）。
3条は「契約でこれより長い期間を定めたときは、その期間とする」と上限を置かない。
民法604条1項は「五十年を超えることができない」とし、長い定めも50年とする。
29条2項が604条を外すのは「建物の賃貸借について」だけなので、土地の賃借権には両方が及ぶ。

```lean
theorem land_lease_3_and_civil_604_disagree :
    landLeaseAct 60 = 60 ∧ civil604 60 = 50 ∧ landLeaseAct 60 ≠ civil604 60 := by
  decide
```

**2. 労基法60条。** 60条1項は32条の2〜32条の5を18歳未満に「適用しない」。
同じ条の3項2号は、15〜17歳について「32条の2又は32条の4…の規定の例により」労働させられるとする。
「適用しない」と「例による」は概念上両立するが、同じ条の中で同じ規定を排除して使っている。

**3. 会社法。** 299条1項は2週間前までの招集通知で足りる。
303条2項・305条1項の株主提案は8週間前までである。
会社が最短で通知すると、株主が通知を見た時点で提案期限は6週間前に過ぎている。

**4. 刑訴法。** 96条7項は「第九十八条の十七第一項第二号及び第四号」を、98条の4第2項は「第九十八条の十八第三項」を引用する。
現行本体は98条の11までしか無く、98条の17・98条の18は存在しない（附則の読替えで運用上は補われる）。

### 3. 参照監査

`tools/parse.py` は全 54,678 件の「第N条」を抽出し、同一法令・名指し法令の条番号と照合する。
本体規定だけでも 21,294 件あり、生の判定は ok 15,580 / missing 1,783 / deleted 33 / external 3,898。

ただし施行令・施行規則の「法第N条」は親法を指すため、そのままでは誤検出になる。
厳密に「同一法令・コーパス内法令を名指しし、かつ同法・旧法の曖昧さが無い」ものだけを確認した結果、
現行テキストに対する参照切れは次の2件だった（`research/reference-faults.md`）。

| 法令 | 引用元 | 引用先 | 状態 |
|---|---|---|---|
| 刑事訴訟法 | 96条7項 | 98条の17第1項第2号・第4号 | 現行本文に無い（2028-05-16 施行版に存在） |
| 刑事訴訟法 | 98条の4第2項 | 98条の18第3項 | 現行本文に無い（同上） |

## 手法

```
e-Gov API ──fetch_laws.py──> data/raw/*.xml
                                  │
                             parse.py
                                  │
                          data/corpus.json
                                  │
                           gen_lean.py
                                  │
        LawJP/Corpus/*.lean, LawJP/Refs.lean, LawJP/Faults.lean
                                  │
        LawJP/Kernel.lean + ReadingFaults.lean + Logic.lean（手書き）
                                  │
                              lake build
```

- `tools/fetch_laws.py` — 26法令の XML を取得（`data/laws.json` に ID を記録）
- `tools/parse.py` — 条・項・附則を抽出し、参照を監査（`data/corpus.json`）
- `tools/gen_lean.py` — 条データと参照を Lean の `List` に変換
- `LawJP/Kernel.lean` — `Article` / `Ref` / `getArticle` / `hasArticle` / `QuoteMismatch`
- `LawJP/ReadingFaults.lean` — 読み替え不整合の定理
- `LawJP/Logic.lean` — 規範矛盾の手モデル
- `LawJP/Check.lean` — 主要定理の公理依存を表示
- `tools/export_results.py` — `results/*.csv` と `summary.json` を出力

`native_decide` は Lean のコンパイラで式を評価して閉じる。標準の `propext` / `Classical.choice` / `Quot.sound` と、
その定理専用の `native_decide` 公理だけに依存し、`sorry` は使っていない（`LawJP/Check.lean`）。

## ビルド

```bash
elan toolchain install leanprover/lean4:v4.36.0   # lean-toolchain が指定
lake build
```

データから作り直す場合:

```bash
python3 tools/fetch_laws.py
python3 tools/parse.py
python3 tools/gen_lean.py
python3 tools/export_results.py
lake build
```

## 限界

- **転記** — 条文は e-Gov の XML をそのまま使う。官報の原文や改正法令との照合は別途必要。
- **パーサ** — 同法・旧法・親法（施行令の「法」）・別表の参照を完全には解釈しない。`faults.csv` の 6,843 件は候補であり、確定リストではない。
- **規範矛盾** — 借地借家法1条の「特別の定め」による特別法優先や、労基法の「例による」の区別で説明できる余地がある。確度を表に明記した。
- **範囲** — 全 9,013 法令ではなく、主要 26 法令のスナップショット。条番号の欠番（削除）は範囲として保持する。

## 構成

```
LawJP/
  Kernel.lean          手書きの型と検索
  Corpus/*.lean        生成された条文データ（26法令）
  Refs.lean            生成された参照 54,678 件
  Faults.lean          生成された missing/deleted 参照
  ReadingFaults.lean   読み替え不整合の定理
  Logic.lean           規範矛盾のモデル
  Check.lean           公理依存の表示
tools/                 取得・解析・生成・出力
data/laws.json         対象法令と ID
data/law_names.json    法令名 → ID（9,013件）
results/               参照監査と読み替え不整合の CSV/JSON
research/              調査メモ（文書化された事例、参照切れの確認）
```

## 出典・ライセンス

- 法令データ: [e-Gov 法令API](https://laws.e-gov.go.jp/api/1/lawdata/)（デジタル庁）。スナップショット 2026-12-09。
  政府標準利用規約に従う。
- コード: MIT（`LICENSE`）。
- 参考: [lexifina/lean-us-law](https://github.com/lexifina/lean-us-law)、[ritsulint](https://github.com/eggpipe/ritsulint) 的な引用チェックの視点。
