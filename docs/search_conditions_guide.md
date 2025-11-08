# 検索条件ガイド

## 概要

このドキュメントでは、賃貸クローラシステムで利用可能な検索条件とその使用方法を説明します。

## 検索条件の優先度

### ✅ 優先度：高（すぐに利用可能）

以下の検索条件は既に実装済みで、すぐに利用できます。

#### 1. 総家賃（rent_total_yen）

家賃と管理費の合計金額で検索できます。

**フィールド**: `rent_total_yen` (Integer)
**計算式**: `rent_yen + management_fee_yen`

**使用例**:

```python
# 総額12万円以下の物件
{
  "field": "rent_total_yen",
  "op": "<=",
  "value": 120000
}

# 総額10万円以上15万円以下
{
  "all": [
    {"field": "rent_total_yen", "op": ">=", "value": 100000},
    {"field": "rent_total_yen", "op": "<=", "value": 150000}
  ]
}
```

---

#### 2. 駅徒歩時間（min_walk_minutes）⭐ Task 11で実装

最寄り駅までの徒歩時間で検索できます。

**フィールド**: `min_walk_minutes` (Integer)
**単位**: 分

**使用例**:

```python
# 徒歩10分以内
{
  "field": "min_walk_minutes",
  "op": "<=",
  "value": 10
}

# 徒歩5分以内
{
  "field": "min_walk_minutes",
  "op": "<=",
  "value": 5
}

# 徒歩3分～7分
{
  "all": [
    {"field": "min_walk_minutes", "op": ">=", "value": 3},
    {"field": "min_walk_minutes", "op": "<=", "value": 7}
  ]
}
```

---

#### 3. 新着フィルタ（recently_posted）

新着物件のみを表示します（SUUMO限定機能）。

**フィールド**: `recently_posted` (Boolean)

**使用例**:

```python
# 新着物件のみ
{
  "field": "recently_posted",
  "op": "==",
  "value": True
}
```

---

#### 4. 専有面積（area_sqm）

物件の専有面積で検索できます。

**フィールド**: `area_sqm` (Float)
**単位**: 平方メートル（㎡）

**使用例**:

```python
# 25㎡以上
{
  "field": "area_sqm",
  "op": ">=",
  "value": 25.0
}

# 40㎡以下
{
  "field": "area_sqm",
  "op": "<=",
  "value": 40.0
}

# 25㎡以上40㎡以下
{
  "all": [
    {"field": "area_sqm", "op": ">=", "value": 25.0},
    {"field": "area_sqm", "op": "<=", "value": 40.0}
  ]
}
```

---

#### 5. 初期費用合計（initial_cost_yen）⭐ 新規追加

敷金と礼金の合計金額で検索できます。

**フィールド**: `initial_cost_yen` (Integer)
**計算式**: `deposit_yen + key_money_yen`

**使用例**:

```python
# 初期費用20万円以下
{
  "field": "initial_cost_yen",
  "op": "<=",
  "value": 200000
}

# 敷金・礼金なし物件
{
  "field": "initial_cost_yen",
  "op": "==",
  "value": 0
}

# 初期費用10万円以下
{
  "field": "initial_cost_yen",
  "op": "<=",
  "value": 100000
}
```

---

## その他の利用可能な検索条件

### 費用関連

| フィールド名 | 型 | 説明 | 使用例 |
|---|---|---|---|
| `rent_yen` | Integer | 家賃（円） | `{"field": "rent_yen", "op": "<=", "value": 100000}` |
| `management_fee_yen` | Integer | 管理費（円） | `{"field": "management_fee_yen", "op": "<=", "value": 10000}` |
| `deposit_yen` | Integer | 敷金（円） | `{"field": "deposit_yen", "op": "==", "value": 0}` |
| `key_money_yen` | Integer | 礼金（円） | `{"field": "key_money_yen", "op": "==", "value": 0}` |

### 場所・アクセス関連

| フィールド名 | 型 | 説明 | 使用例 |
|---|---|---|---|
| `address_pref` | String | 都道府県 | `{"field": "address_pref", "op": "==", "value": "東京都"}` |
| `address_city` | String | 市区町村 | `{"field": "address_city", "op": "contains", "value": "渋谷"}` |
| `address_town` | String | 町名 | `{"field": "address_town", "op": "contains", "value": "恵比寿"}` |
| `nearest_station` | String | 最寄り駅名 | `{"field": "nearest_station", "op": "contains", "value": "新宿"}` |
| `nearest_line` | String | 最寄り路線名 | `{"field": "nearest_line", "op": "contains", "value": "山手線"}` |

### 物件情報関連

| フィールド名 | 型 | 説明 | 使用例 |
|---|---|---|---|
| `layout` | String | 間取り | `{"field": "layout", "op": "contains", "value": "1K"}` |
| `floor` | String | 階数 | `{"field": "floor", "op": "contains", "value": "2"}` |
| `built_year` | Integer | 建築年 | `{"field": "built_year", "op": ">=", "value": 2020}` |
| `building_age` | Integer | 築年数 | `{"field": "building_age", "op": "<=", "value": 5}` |

### 掲載情報関連

| フィールド名 | 型 | 説明 | 使用例 |
|---|---|---|---|
| `published_date` | Date | 掲載日（HOME'S） | `{"field": "published_date", "op": ">=", "value": "2025-10-29"}` |
| `updated_date` | Date | 更新日（SUUMO） | `{"field": "updated_date", "op": ">=", "value": "2025-11-01"}` |

---

## 複合条件の例

### 例1: 理想的な物件を探す

```python
{
  "all": [
    {"field": "rent_total_yen", "op": "<=", "value": 120000},     # 総額12万円以下
    {"field": "initial_cost_yen", "op": "<=", "value": 150000},   # 初期費用15万円以下
    {"field": "min_walk_minutes", "op": "<=", "value": 10},       # 徒歩10分以内
    {"field": "area_sqm", "op": ">=", "value": 25.0},             # 25㎡以上
    {"field": "recently_posted", "op": "==", "value": True}       # 新着物件
  ]
}
```

### 例2: コスパ重視の物件を探す

```python
{
  "all": [
    {"field": "rent_total_yen", "op": "<=", "value": 80000},      # 総額8万円以下
    {"field": "initial_cost_yen", "op": "==", "value": 0},        # 敷金・礼金なし
    {"field": "min_walk_minutes", "op": "<=", "value": 15},       # 徒歩15分以内
    {"field": "building_age", "op": "<=", "value": 10}            # 築10年以内
  ]
}
```

### 例3: 特定駅・路線の物件を探す

```python
{
  "all": [
    {"field": "nearest_line", "op": "contains", "value": "山手線"},  # 山手線沿線
    {"field": "min_walk_minutes", "op": "<=", "value": 5},          # 徒歩5分以内
    {"field": "rent_total_yen", "op": "<=", "value": 150000}        # 総額15万円以下
  ]
}
```

### 例4: OR条件の使用

```python
{
  "any": [
    {"field": "nearest_station", "op": "contains", "value": "新宿"},  # 新宿駅または
    {"field": "nearest_station", "op": "contains", "value": "渋谷"}   # 渋谷駅
  ]
}
```

---

## 演算子一覧

| 演算子 | 説明 | 使用例 |
|---|---|---|
| `==` | 等しい | `{"field": "rent_yen", "op": "==", "value": 100000}` |
| `!=` | 等しくない | `{"field": "deposit_yen", "op": "!=", "value": 0}` |
| `<` | より小さい | `{"field": "rent_yen", "op": "<", "value": 100000}` |
| `<=` | 以下 | `{"field": "rent_total_yen", "op": "<=", "value": 120000}` |
| `>` | より大きい | `{"field": "area_sqm", "op": ">", "value": 30.0}` |
| `>=` | 以上 | `{"field": "built_year", "op": ">=", "value": 2020}` |
| `in` | リストに含まれる | `{"field": "address_pref", "op": "in", "value": ["東京都", "神奈川県"]}` |
| `not_in` | リストに含まれない | `{"field": "address_city", "op": "not_in", "value": ["港区", "千代田区"]}` |
| `contains` | 文字列に含まれる | `{"field": "nearest_station", "op": "contains", "value": "新宿"}` |

---

## 論理演算子

### AND条件（all）

全ての条件を満たす物件を検索

```python
{
  "all": [
    {"field": "rent_total_yen", "op": "<=", "value": 120000},
    {"field": "min_walk_minutes", "op": "<=", "value": 10}
  ]
}
```

### OR条件（any）

いずれかの条件を満たす物件を検索

```python
{
  "any": [
    {"field": "recently_posted", "op": "==", "value": True},
    {"field": "updated_date", "op": ">=", "value": "2025-11-01"}
  ]
}
```

### ネストした条件

```python
{
  "all": [
    {"field": "rent_total_yen", "op": "<=", "value": 120000},
    {
      "any": [
        {"field": "nearest_station", "op": "contains", "value": "新宿"},
        {"field": "nearest_station", "op": "contains", "value": "渋谷"}
      ]
    }
  ]
}
```

---

## 実装履歴

- **2025-11-03**: Task 1-7 完了（基本フィールドの収集とDB設計）
- **2025-11-04**: Task 8-10 完了（通知機能、増分クロール、フォローアップ）
- **2025-11-05**: Task 11 完了（駅情報の構造化）
- **2025-11-05**: `initial_cost_yen`（初期費用合計）追加 - 優先度：高の検索条件を完全実装

---

## テスト

全ての優先度：高の検索条件は `test_priority_high_filters.py` でテスト済みです。

```bash
python3 test_priority_high_filters.py
```

**テスト結果**: ✅ 全6テスト成功

---

## 関連ドキュメント

- [実装タスクリスト](./update.md) - システム改善の全体像
- [QueryEvaluator実装](../crawler/queries/evaluator.py) - クエリ評価ロジック
- [Task 11: 駅からの徒歩時間抽出](./update.md#タスク11-駅からの徒歩時間抽出検索条件対応-完了)

---

*最終更新: 2025-11-05*
*作成者: Claude Code による賃貸クローラシステム改善プロジェクト*
