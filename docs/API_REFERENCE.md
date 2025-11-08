# API リファレンス

**最終更新日**: 2025-11-02
**APIバージョン**: v0.6.0

---

## 概要

賃貸物件スクレイパーのREST API仕様書です。iOS/Androidアプリ向けに設計されています。

**ベースURL**: `http://localhost:8000` (開発環境)
**認証方式**: JWT Bearer Token

---

## 認証 (Authentication)

### ユーザー登録

**エンドポイント**: `POST /api/v1/auth/register`

**リクエストボディ**:
```json
{
  "email": "user@example.com",
  "password": "password123"
}
```

**レスポンス** (201 Created):
```json
{
  "access_token": "eyJhbGc...",
  "refresh_token": "eyJhbGc...",
  "token_type": "bearer"
}
```

### ログイン

**エンドポイント**: `POST /api/v1/auth/login`

**リクエストボディ**:
```json
{
  "email": "user@example.com",
  "password": "password123"
}
```

**レスポンス** (200 OK):
```json
{
  "access_token": "eyJhbGc...",
  "refresh_token": "eyJhbGc...",
  "token_type": "bearer"
}
```

### トークン更新

**エンドポイント**: `POST /api/v1/auth/refresh`

**リクエストボディ**:
```json
{
  "refresh_token": "eyJhbGc..."
}
```

**レスポンス** (200 OK):
```json
{
  "access_token": "eyJhbGc...",
  "refresh_token": "eyJhbGc...",
  "token_type": "bearer"
}
```

### 現在のユーザー情報取得

**エンドポイント**: `GET /api/v1/auth/me`

**ヘッダー**: `Authorization: Bearer {access_token}`

**レスポンス** (200 OK):
```json
{
  "id": "81361462-9498-4a48-9a4c-d187be023a72",
  "email": "user@example.com",
  "is_active": true,
  "is_verified": false,
  "subscription_tier": "free",
  "created_at": "2025-11-02T06:42:26.229307+00:00"
}
```

### ログアウト

**エンドポイント**: `POST /api/v1/auth/logout`

**ヘッダー**: `Authorization: Bearer {access_token}`

**レスポンス** (204 No Content)

---

## クエリ管理 (Queries)

### クエリ一覧取得

**エンドポイント**: `GET /api/v1/queries`

**ヘッダー**: `Authorization: Bearer {access_token}`

**クエリパラメータ**:
- `page` (int, default: 1): ページ番号
- `page_size` (int, default: 20, max: 100): 1ページあたりの件数
- `is_active` (bool, optional): アクティブ状態でフィルタ

**レスポンス** (200 OK):
```json
{
  "queries": [
    {
      "id": "98c765be-d380-4c97-8766-388a3a8bacb8",
      "user_id": "81361462-9498-4a48-9a4c-d187be023a72",
      "name": "渋谷区 1K 10万円以下",
      "source": "suumo",
      "conditions": {
        "all": [
          {"field": "rent_total_yen", "op": "<=", "value": 100000},
          {"field": "layout", "op": "in", "value": ["1K"]}
        ]
      },
      "slack_webhook": null,
      "active": true,
      "created_at": "2025-11-02T06:44:25.403336+00:00",
      "updated_at": "2025-11-02T06:44:25.403336+00:00"
    }
  ],
  "total": 1,
  "page": 1,
  "page_size": 20
}
```

### クエリ作成

**エンドポイント**: `POST /api/v1/queries`

**ヘッダー**: `Authorization: Bearer {access_token}`

**リクエストボディ**:
```json
{
  "name": "渋谷区 1K 10万円以下",
  "conditions": {
    "all": [
      {"field": "rent_total_yen", "op": "<=", "value": 100000},
      {"field": "layout", "op": "in", "value": ["1K"]},
      {"field": "address_city", "op": "contains", "value": "渋谷区"}
    ]
  },
  "slack_webhook": null
}
```

**レスポンス** (201 Created):
```json
{
  "id": "98c765be-d380-4c97-8766-388a3a8bacb8",
  "user_id": "81361462-9498-4a48-9a4c-d187be023a72",
  "name": "渋谷区 1K 10万円以下",
  "source": "suumo",
  "conditions": {...},
  "slack_webhook": null,
  "active": true,
  "created_at": "2025-11-02T06:44:25.403336+00:00",
  "updated_at": "2025-11-02T06:44:25.403336+00:00"
}
```

### クエリ詳細取得

**エンドポイント**: `GET /api/v1/queries/{query_id}`

**ヘッダー**: `Authorization: Bearer {access_token}`

**レスポンス** (200 OK): 単一のクエリオブジェクト

### クエリ更新

**エンドポイント**: `PATCH /api/v1/queries/{query_id}`

**ヘッダー**: `Authorization: Bearer {access_token}`

**リクエストボディ** (部分更新):
```json
{
  "name": "新しい名前",
  "active": false
}
```

**レスポンス** (200 OK): 更新後のクエリオブジェクト

### クエリ削除

**エンドポイント**: `DELETE /api/v1/queries/{query_id}`

**ヘッダー**: `Authorization: Bearer {access_token}`

**レスポンス** (204 No Content)

---

## 物件 (Listings)

### 物件一覧取得

**エンドポイント**: `GET /api/v1/listings`

**認証**: オプショナル（認証なしでも公開物件を取得可能）

**クエリパラメータ**:
- `page` (int, default: 1): ページ番号
- `page_size` (int, default: 20, max: 100): 1ページあたりの件数
- `source` (str, optional): ソースでフィルタ (例: "suumo")
- `is_active` (bool, default: true): アクティブ物件のみ
- **価格フィルタ**:
  - `rent_min` (int): 最低賃料（円）
  - `rent_max` (int): 最高賃料（円）
- **物件フィルタ**:
  - `layout` (str): 間取り（例: "1K", "1LDK"）
  - `area_min` (float): 最小面積（㎡）
  - `area_max` (float): 最大面積（㎡）
- **立地フィルタ**:
  - `address_pref` (str): 都道府県（完全一致）
  - `address_city` (str): 市区町村（部分一致）
  - `address_contains` (str): 住所キーワード（部分一致）
- **ソート**:
  - `sort_by` (str, default: "last_seen_at"): ソートフィールド (last_seen_at, rent_yen, area_sqm)
  - `sort_order` (str, default: "desc"): ソート順 (asc, desc)

**レスポンス** (200 OK):
```json
{
  "listings": [
    {
      "id": "996797d5-4570-496a-a3e4-190540de7f0f",
      "source": "suumo",
      "source_listing_id": "jnc_000101944640",
      "title": "オルキス笹塚",
      "detail_url": "https://suumo.jp/chintai/jnc_000101944640/...",
      "address": "東京都渋谷区笹塚１",
      "address_pref": "東京都",
      "address_city": "渋谷区",
      "address_town": "笹塚１",
      "rent_yen": 97000,
      "management_fee_yen": 3000,
      "deposit_yen": null,
      "key_money_yen": null,
      "layout": "1K",
      "area_sqm": 31.87,
      "floor": "2階",
      "built_year": 2018,
      "station_text": "京王線/笹塚駅 歩4分 | ...",
      "is_active": true,
      "first_seen_at": "2025-11-02T03:13:08.654106+00:00",
      "last_seen_at": "2025-11-02T06:42:32.672528+00:00"
    }
  ],
  "total": 307,
  "page": 1,
  "page_size": 20
}
```

### 物件詳細取得

**エンドポイント**: `GET /api/v1/listings/{listing_id}`

**認証**: オプショナル

**レスポンス** (200 OK): 単一の物件オブジェクト

---

## イベント (Events)

### イベント一覧取得

**エンドポイント**: `GET /api/v1/events`

**ヘッダー**: `Authorization: Bearer {access_token}` (必須)

**クエリパラメータ**:
- `page` (int, default: 1): ページ番号
- `page_size` (int, default: 20, max: 100): 1ページあたりの件数
- `event_type` (str, optional): イベントタイプでフィルタ (NEW, UPDATE, DROP)
- `source` (str, optional): ソースでフィルタ (例: "suumo")
- **重要**: `my_queries_only` (bool, default: false): trueにすると、自分の保存済みクエリに合致するイベントのみ取得
- `sort_order` (str, default: "desc"): ソート順 (asc, desc)

**レスポンス** (200 OK):
```json
{
  "events": [
    {
      "id": "0fbd1810-31ba-4014-9757-2b637c450dc8",
      "event_type": "UPDATE",
      "source": "suumo",
      "listing_id": "198d27f4-669a-4293-a227-e052690d9df5",
      "listing": {
        "id": "198d27f4-669a-4293-a227-e052690d9df5",
        "source": "suumo",
        "title": "シンシアフォーディ幡ヶ谷",
        "detail_url": "https://suumo.jp/chintai/jnc_000097246971/...",
        "address": "東京都渋谷区幡ヶ谷１",
        "rent_yen": 90000,
        "management_fee_yen": 10000,
        "layout": "1K",
        "area_sqm": 20.82
      },
      "diff": {
        "station_text": {
          "old": "京王新線/幡ヶ谷駅 歩4分...",
          "new": "京王新線/幡ヶ谷駅 歩3分..."
        }
      },
      "event_at": "2025-11-02T06:12:31.815268+00:00"
    }
  ],
  "total": 80,
  "page": 1,
  "page_size": 20
}
```

### イベント詳細取得

**エンドポイント**: `GET /api/v1/events/{event_id}`

**ヘッダー**: `Authorization: Bearer {access_token}` (必須)

**レスポンス** (200 OK): 単一のイベントオブジェクト

---

## クエリ条件DSL

クエリ作成時に使用する`conditions`フィールドの仕様です。

### 基本構造

```json
{
  "all": [条件1, 条件2, ...]  // AND条件
}
```

または

```json
{
  "any": [条件1, 条件2, ...]  // OR条件
}
```

### 条件オブジェクト

```json
{
  "field": "フィールド名",
  "op": "演算子",
  "value": 値
}
```

### 対応フィールド

| フィールド名 | 型 | 説明 |
|-------------|---|------|
| `rent_yen` | int | 賃料（円） |
| `management_fee_yen` | int | 管理費（円） |
| `rent_total_yen` | int | 賃料+管理費合計（円） |
| `deposit_yen` | int | 敷金（円） |
| `key_money_yen` | int | 礼金（円） |
| `layout` | str | 間取り |
| `area_sqm` | float | 面積（㎡） |
| `floor` | str | 階数 |
| `built_year` | int | 築年 |
| `address` | str | 住所 |
| `address_pref` | str | 都道府県 |
| `address_city` | str | 市区町村 |
| `address_town` | str | 町丁目 |
| `station_text` | str | 駅情報 |

### 対応演算子

| 演算子 | 説明 | 例 |
|-------|------|---|
| `==` | 完全一致 | `{"field": "layout", "op": "==", "value": "1K"}` |
| `!=` | 不一致 | `{"field": "layout", "op": "!=", "value": "ワンルーム"}` |
| `>` | より大きい | `{"field": "area_sqm", "op": ">", "value": 30}` |
| `>=` | 以上 | `{"field": "rent_yen", "op": ">=", "value": 80000}` |
| `<` | より小さい | `{"field": "built_year", "op": "<", "value": 2020}` |
| `<=` | 以下 | `{"field": "rent_total_yen", "op": "<=", "value": 100000}` |
| `in` | いずれかに一致 | `{"field": "layout", "op": "in", "value": ["1K", "1LDK"]}` |
| `contains` | 部分一致 | `{"field": "address", "op": "contains", "value": "渋谷"}` |

### クエリ例

**例1: 渋谷区、1Kまたは1LDK、10万円以下**
```json
{
  "all": [
    {"field": "address_city", "op": "contains", "value": "渋谷区"},
    {"field": "layout", "op": "in", "value": ["1K", "1LDK"]},
    {"field": "rent_total_yen", "op": "<=", "value": 100000}
  ]
}
```

**例2: 新築（2020年以降）、30㎡以上、駅近**
```json
{
  "all": [
    {"field": "built_year", "op": ">=", "value": 2020},
    {"field": "area_sqm", "op": ">=", "value": 30},
    {"field": "station_text", "op": "contains", "value": "歩5分"}
  ]
}
```

---

## エラーレスポンス

### 認証エラー (401 Unauthorized)

```json
{
  "detail": "Could not validate credentials"
}
```

### 権限エラー (403 Forbidden)

```json
{
  "detail": "Inactive user"
}
```

### リソース未検出 (404 Not Found)

```json
{
  "detail": "Query not found"
}
```

### バリデーションエラー (400 Bad Request)

```json
{
  "detail": "Email already registered"
}
```

---

## iOS開発での使用例

### 1. ユーザー登録・ログインフロー

```swift
// 1. 登録
POST /api/v1/auth/register
{"email": "user@example.com", "password": "password123"}

// レスポンス: access_token と refresh_token を保存

// 2. 以降のリクエストでは Authorization ヘッダーにトークンを付与
GET /api/v1/auth/me
Authorization: Bearer {access_token}
```

### 2. ホーム画面（新着イベント一覧）

```swift
// 自分のクエリにマッチした新着イベントのみ取得
GET /api/v1/events?my_queries_only=true&event_type=NEW&page=1&page_size=20
Authorization: Bearer {access_token}
```

### 3. 物件検索画面

```swift
// 条件: 渋谷区、家賃10万円以下、1K・1LDK
GET /api/v1/listings?address_city=渋谷区&rent_max=100000&layout=1K&page=1&page_size=20
```

### 4. 検索条件保存

```swift
// クエリを作成
POST /api/v1/queries
Authorization: Bearer {access_token}
{
  "name": "渋谷区 1K 10万円以下",
  "conditions": {
    "all": [
      {"field": "address_city", "op": "contains", "value": "渋谷区"},
      {"field": "layout", "op": "==", "value": "1K"},
      {"field": "rent_total_yen", "op": "<=", "value": 100000}
    ]
  }
}
```

---

## Swagger UI

APIドキュメントはSwagger UIでも確認できます。

**URL**: http://localhost:8000/docs

ブラウザでアクセスすると、対話的にAPIをテストできます。
