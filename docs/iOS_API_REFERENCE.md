# iOS アプリ向け API リファレンス

**最終更新日**: 2025-11-02
**APIバージョン**: v0.8.0
**ベースURL**: `http://localhost:8000` (開発環境)

---

## 目次

1. [認証 (Authentication)](#認証-authentication)
2. [クエリ管理 (Queries)](#クエリ管理-queries)
3. [物件検索 (Listings)](#物件検索-listings)
4. [イベント取得 (Events)](#イベント取得-events)
5. [プッシュ通知 (Notifications)](#プッシュ通知-notifications)
6. [エラーハンドリング](#エラーハンドリング)
7. [認証フロー](#認証フロー)
8. [実装例 (Swift)](#実装例-swift)

---

## 認証 (Authentication)

すべてのAPIエンドポイントは、特に記載がない限り、JWTトークンによる認証が必要です。

### エンドポイント

#### `POST /api/v1/auth/register`
新規ユーザー登録

**リクエスト:**
```json
{
  "email": "user@example.com",
  "password": "password123"
}
```

**レスポンス:** (201 Created)
```json
{
  "access_token": "eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9...",
  "refresh_token": "eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9...",
  "token_type": "bearer"
}
```

**バリデーション:**
- `email`: 有効なメールアドレス形式
- `password`: 最低8文字

---

#### `POST /api/v1/auth/login`
ログイン

**リクエスト:**
```json
{
  "email": "user@example.com",
  "password": "password123"
}
```

**レスポンス:** (200 OK)
```json
{
  "access_token": "eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9...",
  "refresh_token": "eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9...",
  "token_type": "bearer"
}
```

**エラー:**
- `401 Unauthorized`: メールアドレスまたはパスワードが間違っている
- `403 Forbidden`: アカウントが無効化されている

---

#### `POST /api/v1/auth/refresh`
トークンのリフレッシュ

**リクエスト:**
```json
{
  "refresh_token": "eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9..."
}
```

**レスポンス:** (200 OK)
```json
{
  "access_token": "eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9...",
  "refresh_token": "eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9...",
  "token_type": "bearer"
}
```

---

#### `GET /api/v1/auth/me`
現在のユーザー情報取得

**ヘッダー:**
```
Authorization: Bearer {access_token}
```

**レスポンス:** (200 OK)
```json
{
  "id": "81361462-9498-4a48-9a4c-d187be023a72",
  "email": "user@example.com",
  "is_active": true,
  "is_verified": false,
  "subscription_tier": "free",
  "created_at": "2025-11-02T06:00:00+00:00"
}
```

---

#### `POST /api/v1/auth/logout`
ログアウト

**ヘッダー:**
```
Authorization: Bearer {access_token}
```

**レスポンス:** (204 No Content)

**注意:** JWTはステートレスのため、実際のトークン無効化はクライアント側で行います。

---

## クエリ管理 (Queries)

保存済み検索条件の管理

### エンドポイント

#### `GET /api/v1/queries`
クエリ一覧取得

**ヘッダー:**
```
Authorization: Bearer {access_token}
```

**クエリパラメータ:**
- `page` (int, default: 1): ページ番号
- `page_size` (int, default: 20, max: 100): 1ページあたりの件数
- `is_active` (bool, optional): アクティブなクエリのみフィルタ

**レスポンス:** (200 OK)
```json
{
  "queries": [
    {
      "id": "550e8400-e29b-41d4-a716-446655440000",
      "user_id": "81361462-9498-4a48-9a4c-d187be023a72",
      "name": "渋谷区 1LDK 15万円以下",
      "source": "suumo",
      "conditions": {
        "all": [
          {"field": "rent_total_yen", "op": "<=", "value": 150000},
          {"field": "layout", "op": "in", "value": ["1LDK"]}
        ]
      },
      "slack_webhook": null,
      "active": true,
      "created_at": "2025-11-02T06:00:00+00:00",
      "updated_at": "2025-11-02T06:00:00+00:00"
    }
  ],
  "total": 5,
  "page": 1,
  "page_size": 20
}
```

---

#### `POST /api/v1/queries`
クエリ作成

**ヘッダー:**
```
Authorization: Bearer {access_token}
```

**リクエスト:**
```json
{
  "name": "渋谷区 1LDK 15万円以下",
  "conditions": {
    "all": [
      {"field": "rent_total_yen", "op": "<=", "value": 150000},
      {"field": "layout", "op": "in", "value": ["1LDK", "1K"]},
      {"field": "address_city", "op": "contains", "value": "渋谷区"}
    ]
  },
  "slack_webhook": null
}
```

**レスポンス:** (201 Created)
```json
{
  "id": "550e8400-e29b-41d4-a716-446655440000",
  "user_id": "81361462-9498-4a48-9a4c-d187be023a72",
  "name": "渋谷区 1LDK 15万円以下",
  "source": "suumo",
  "conditions": {...},
  "slack_webhook": null,
  "active": true,
  "created_at": "2025-11-02T06:00:00+00:00",
  "updated_at": "2025-11-02T06:00:00+00:00"
}
```

**条件DSL:**
- `all`: AND条件（すべて満たす）
- `any`: OR条件（いずれか満たす）
- 演算子: `==`, `!=`, `<`, `<=`, `>`, `>=`, `in`, `contains`
- フィールド: `rent_yen`, `rent_total_yen`, `layout`, `area_sqm`, `address_pref`, `address_city`, `station_text`など

---

#### `GET /api/v1/queries/{query_id}`
クエリ詳細取得

**レスポンス:** (200 OK)
```json
{
  "id": "550e8400-e29b-41d4-a716-446655440000",
  "user_id": "81361462-9498-4a48-9a4c-d187be023a72",
  "name": "渋谷区 1LDK 15万円以下",
  ...
}
```

---

#### `PATCH /api/v1/queries/{query_id}`
クエリ更新

**リクエスト:**
```json
{
  "name": "新しい名前",
  "active": false
}
```

**レスポンス:** (200 OK)

---

#### `DELETE /api/v1/queries/{query_id}`
クエリ削除

**レスポンス:** (204 No Content)

---

## 物件検索 (Listings)

物件の検索と詳細取得（認証はオプショナル）

### エンドポイント

#### `GET /api/v1/listings`
物件一覧取得

**ヘッダー (オプショナル):**
```
Authorization: Bearer {access_token}
```

**クエリパラメータ:**
- **ページネーション:**
  - `page` (int, default: 1)
  - `page_size` (int, default: 20, max: 100)

- **フィルタ:**
  - `source` (string): データソース（例: "suumo"）
  - `is_active` (bool, default: true): アクティブな物件のみ
  - `rent_min` (int): 最低賃料（円）
  - `rent_max` (int): 最高賃料（円）
  - `layout` (string): 間取り（例: "1K", "1LDK"）
  - `area_min` (float): 最小面積（㎡）
  - `area_max` (float): 最大面積（㎡）
  - `address_pref` (string): 都道府県（完全一致）
  - `address_city` (string): 市区町村（部分一致）
  - `address_contains` (string): 住所キーワード（部分一致）

- **ソート:**
  - `sort_by` (string, default: "last_seen_at"): ソートフィールド（`last_seen_at`, `rent_yen`, `area_sqm`）
  - `sort_order` (string, default: "desc"): ソート順（`asc`, `desc`）

**レスポンス:** (200 OK)
```json
{
  "listings": [
    {
      "id": "123e4567-e89b-12d3-a456-426614174000",
      "source": "suumo",
      "source_listing_id": "jnc_12345678",
      "title": "シャルマン 101号室",
      "detail_url": "https://suumo.jp/chintai/...",
      "address": "東京都渋谷区笹塚３丁目",
      "address_pref": "東京都",
      "address_city": "渋谷区",
      "address_town": "笹塚",
      "rent_yen": 140000,
      "management_fee_yen": 8000,
      "deposit_yen": 140000,
      "key_money_yen": 140000,
      "layout": "1SLDK",
      "area_sqm": 43.48,
      "floor": "1階",
      "built_year": 1990,
      "station_text": "京王線/笹塚駅 徒歩5分",
      "is_active": true,
      "first_seen_at": "2025-11-02T06:00:00+00:00",
      "last_seen_at": "2025-11-02T08:00:00+00:00"
    }
  ],
  "total": 307,
  "page": 1,
  "page_size": 20
}
```

---

#### `GET /api/v1/listings/{listing_id}`
物件詳細取得

**レスポンス:** (200 OK)
```json
{
  "id": "123e4567-e89b-12d3-a456-426614174000",
  "source": "suumo",
  "source_listing_id": "jnc_12345678",
  "title": "シャルマン 101号室",
  ...
}
```

**エラー:**
- `404 Not Found`: 物件が見つからない

---

## イベント取得 (Events)

新着・更新・削除イベントの取得（要認証）

### エンドポイント

#### `GET /api/v1/events`
イベント一覧取得

**ヘッダー:**
```
Authorization: Bearer {access_token}
```

**クエリパラメータ:**
- **ページネーション:**
  - `page` (int, default: 1)
  - `page_size` (int, default: 20, max: 100)

- **フィルタ:**
  - `event_type` (string): イベントタイプ（`NEW`, `UPDATE`, `DROP`）
  - `source` (string): データソース（例: "suumo"）
  - `my_queries_only` (bool, default: false): **自分のクエリに合致したイベントのみ取得**

- **ソート:**
  - `sort_order` (string, default: "desc"): ソート順（`asc`, `desc`）

**レスポンス:** (200 OK)
```json
{
  "events": [
    {
      "id": "789e4567-e89b-12d3-a456-426614174000",
      "event_type": "NEW",
      "source": "suumo",
      "listing_id": "123e4567-e89b-12d3-a456-426614174000",
      "listing": {
        "id": "123e4567-e89b-12d3-a456-426614174000",
        "source": "suumo",
        "title": "新築マンション 201号室",
        "detail_url": "https://suumo.jp/...",
        "address": "東京都港区六本木1-2-3",
        "rent_yen": 180000,
        "management_fee_yen": 10000,
        "layout": "1LDK",
        "area_sqm": 35.5
      },
      "diff": null,
      "event_at": "2025-11-02T08:15:00+00:00"
    },
    {
      "id": "890e4567-e89b-12d3-a456-426614174001",
      "event_type": "UPDATE",
      "source": "suumo",
      "listing_id": "234e4567-e89b-12d3-a456-426614174001",
      "listing": {...},
      "diff": {
        "rent_yen": [150000, 145000],
        "management_fee_yen": [10000, 8000]
      },
      "event_at": "2025-11-02T07:30:00+00:00"
    }
  ],
  "total": 1505,
  "page": 1,
  "page_size": 20
}
```

**重要:** `my_queries_only=true` を指定すると、保存済みクエリの条件に合致したイベントのみが返されます。これにより、ユーザーが興味のある物件のイベントだけを効率的に取得できます。

---

#### `GET /api/v1/events/{event_id}`
イベント詳細取得

**レスポンス:** (200 OK)
```json
{
  "id": "789e4567-e89b-12d3-a456-426614174000",
  "event_type": "NEW",
  ...
}
```

---

## プッシュ通知 (Notifications)

APNsデバイストークンの管理（要認証）

### エンドポイント

#### `POST /api/v1/notifications/device-token`
デバイストークン登録

**ヘッダー:**
```
Authorization: Bearer {access_token}
```

**リクエスト:**
```json
{
  "device_token": "abc123def456...",
  "device_name": "iPhone 14 Pro",
  "platform": "ios"
}
```

**レスポンス:** (201 Created)
```json
{
  "id": "2cfe0c74-90ef-4cfe-96d1-3a6f41012fc1",
  "user_id": "81361462-9498-4a48-9a4c-d187be023a72",
  "device_token": "abc123def456...",
  "device_name": "iPhone 14 Pro",
  "platform": "ios",
  "is_active": true,
  "created_at": "2025-11-02T06:55:05+00:00",
  "last_used_at": "2025-11-02T06:55:05+00:00"
}
```

**注意:** 同じトークンが既に登録されている場合は、`last_used_at`を更新して既存レコードを返します。

---

#### `GET /api/v1/notifications/device-tokens`
デバイストークン一覧取得

**ヘッダー:**
```
Authorization: Bearer {access_token}
```

**クエリパラメータ:**
- `is_active` (bool, optional): アクティブなデバイスのみフィルタ

**レスポンス:** (200 OK)
```json
{
  "devices": [
    {
      "id": "2cfe0c74-90ef-4cfe-96d1-3a6f41012fc1",
      "user_id": "81361462-9498-4a48-9a4c-d187be023a72",
      "device_token": "abc123def456...",
      "device_name": "iPhone 14 Pro",
      "platform": "ios",
      "is_active": true,
      "created_at": "2025-11-02T06:55:05+00:00",
      "last_used_at": "2025-11-02T08:00:00+00:00"
    }
  ],
  "total": 2
}
```

---

#### `DELETE /api/v1/notifications/device-token/{device_token}`
デバイストークン削除（論理削除）

**ヘッダー:**
```
Authorization: Bearer {access_token}
```

**レスポンス:** (204 No Content)

**注意:** 実際には`is_active`をfalseに設定します（論理削除）。

---

#### `POST /api/v1/notifications/device-token/{device_token}/reactivate`
デバイストークン再有効化

**ヘッダー:**
```
Authorization: Bearer {access_token}
```

**レスポンス:** (200 OK)
```json
{
  "id": "2cfe0c74-90ef-4cfe-96d1-3a6f41012fc1",
  "is_active": true,
  ...
}
```

---

#### `GET /api/v1/notifications/settings`
通知設定取得

**ヘッダー:**
```
Authorization: Bearer {access_token}
```

**レスポンス:** (200 OK)
```json
{
  "push_enabled": true,
  "new_listings": true,
  "price_drops": true,
  "listing_drops": true
}
```

---

#### `PATCH /api/v1/notifications/settings`
通知設定更新

**ヘッダー:**
```
Authorization: Bearer {access_token}
```

**リクエスト:**
```json
{
  "push_enabled": true,
  "new_listings": true,
  "price_drops": false,
  "listing_drops": true
}
```

**レスポンス:** (200 OK)
```json
{
  "push_enabled": true,
  "new_listings": true,
  "price_drops": false,
  "listing_drops": true
}
```

**設定項目:**
- `push_enabled`: プッシュ通知の全体ON/OFF
- `new_listings`: 新規物件の通知
- `price_drops`: 価格変更の通知
- `listing_drops`: 掲載終了の通知

---

## エラーハンドリング

### 標準エラーレスポンス

```json
{
  "detail": "Error message"
}
```

### HTTPステータスコード

- `200 OK`: 成功
- `201 Created`: リソース作成成功
- `204 No Content`: 成功（レスポンスボディなし）
- `400 Bad Request`: リクエストが不正
- `401 Unauthorized`: 認証が必要 or 認証失敗
- `403 Forbidden`: 権限がない
- `404 Not Found`: リソースが見つからない
- `422 Unprocessable Entity`: バリデーションエラー

### バリデーションエラーの例

```json
{
  "detail": [
    {
      "type": "string_too_short",
      "loc": ["body", "password"],
      "msg": "String should have at least 8 characters",
      "input": "pass",
      "ctx": {"min_length": 8}
    }
  ]
}
```

---

## 認証フロー

### 初回登録・ログイン

```
1. POST /api/v1/auth/register
   → access_token + refresh_token を取得

2. トークンをKeychainに保存

3. 以降のリクエストで Authorization ヘッダーに access_token を付与
```

### トークンリフレッシュ

```
1. APIリクエストで 401 Unauthorized を受け取る

2. POST /api/v1/auth/refresh
   → 新しい access_token + refresh_token を取得

3. 新しいトークンをKeychainに保存

4. 失敗したリクエストを再試行
```

### ログアウト

```
1. POST /api/v1/auth/logout

2. Keychainからトークンを削除

3. ログイン画面に遷移
```

---

## 実装例 (Swift)

### APIクライアント基本構造

```swift
import Foundation

class RentalAPIClient {
    static let shared = RentalAPIClient()

    private let baseURL = "http://localhost:8000"
    private var accessToken: String?

    // MARK: - Authentication

    func register(email: String, password: String) async throws -> TokenResponse {
        let endpoint = "/api/v1/auth/register"
        let body = ["email": email, "password": password]

        let response: TokenResponse = try await post(endpoint, body: body)
        self.accessToken = response.access_token
        return response
    }

    func login(email: String, password: String) async throws -> TokenResponse {
        let endpoint = "/api/v1/auth/login"
        let body = ["email": email, "password": password]

        let response: TokenResponse = try await post(endpoint, body: body)
        self.accessToken = response.access_token
        return response
    }

    // MARK: - Events

    func getMyEvents(page: Int = 1, pageSize: Int = 20) async throws -> EventListResponse {
        let endpoint = "/api/v1/events"
        let params = [
            "page": String(page),
            "page_size": String(pageSize),
            "my_queries_only": "true"
        ]

        return try await get(endpoint, params: params)
    }

    // MARK: - Queries

    func createQuery(name: String, conditions: [String: Any]) async throws -> QueryResponse {
        let endpoint = "/api/v1/queries"
        let body: [String: Any] = [
            "name": name,
            "conditions": conditions
        ]

        return try await post(endpoint, body: body)
    }

    // MARK: - Device Tokens

    func registerDeviceToken(_ token: String, deviceName: String) async throws -> DeviceTokenResponse {
        let endpoint = "/api/v1/notifications/device-token"
        let body = [
            "device_token": token,
            "device_name": deviceName,
            "platform": "ios"
        ]

        return try await post(endpoint, body: body)
    }

    // MARK: - Generic HTTP Methods

    private func get<T: Decodable>(_ endpoint: String, params: [String: String] = [:]) async throws -> T {
        var components = URLComponents(string: baseURL + endpoint)!
        components.queryItems = params.map { URLQueryItem(name: $0.key, value: $0.value) }

        var request = URLRequest(url: components.url!)
        request.httpMethod = "GET"

        if let token = accessToken {
            request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        }

        let (data, response) = try await URLSession.shared.data(for: request)

        guard let httpResponse = response as? HTTPURLResponse else {
            throw APIError.invalidResponse
        }

        guard httpResponse.statusCode == 200 else {
            throw APIError.httpError(statusCode: httpResponse.statusCode)
        }

        return try JSONDecoder().decode(T.self, from: data)
    }

    private func post<T: Decodable>(_ endpoint: String, body: [String: Any]) async throws -> T {
        var request = URLRequest(url: URL(string: baseURL + endpoint)!)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")

        if let token = accessToken {
            request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        }

        request.httpBody = try JSONSerialization.data(withJSONObject: body)

        let (data, response) = try await URLSession.shared.data(for: request)

        guard let httpResponse = response as? HTTPURLResponse else {
            throw APIError.invalidResponse
        }

        guard (200...299).contains(httpResponse.statusCode) else {
            throw APIError.httpError(statusCode: httpResponse.statusCode)
        }

        return try JSONDecoder().decode(T.self, from: data)
    }
}

// MARK: - Response Models

struct TokenResponse: Codable {
    let access_token: String
    let refresh_token: String
    let token_type: String
}

struct EventListResponse: Codable {
    let events: [Event]
    let total: Int
    let page: Int
    let page_size: Int
}

struct Event: Codable, Identifiable {
    let id: UUID
    let event_type: String
    let source: String
    let listing_id: UUID
    let listing: Listing
    let diff: [String: [Any]]?
    let event_at: String
}

struct Listing: Codable, Identifiable {
    let id: UUID
    let source: String
    let title: String
    let detail_url: String
    let address: String?
    let rent_yen: Int?
    let management_fee_yen: Int?
    let layout: String?
    let area_sqm: Double?
}

enum APIError: Error {
    case invalidResponse
    case httpError(statusCode: Int)
}
```

### SwiftUI使用例

```swift
import SwiftUI

struct EventsView: View {
    @State private var events: [Event] = []
    @State private var isLoading = false

    var body: some View {
        NavigationView {
            List(events) { event in
                EventRow(event: event)
            }
            .navigationTitle("新着物件")
            .refreshable {
                await loadEvents()
            }
        }
        .task {
            await loadEvents()
        }
    }

    func loadEvents() async {
        isLoading = true
        defer { isLoading = false }

        do {
            let response = try await RentalAPIClient.shared.getMyEvents()
            events = response.events
        } catch {
            print("Error loading events: \(error)")
        }
    }
}

struct EventRow: View {
    let event: Event

    var body: some View {
        VStack(alignment: .leading) {
            HStack {
                EventTypeIcon(type: event.event_type)
                Text(event.listing.title)
                    .font(.headline)
            }

            if let rent = event.listing.rent_yen {
                Text("¥\(rent.formatted())")
                    .font(.subheadline)
            }

            if let address = event.listing.address {
                Text(address)
                    .font(.caption)
                    .foregroundColor(.secondary)
            }
        }
        .padding(.vertical, 4)
    }
}

struct EventTypeIcon: View {
    let type: String

    var body: some View {
        switch type {
        case "NEW":
            Image(systemName: "star.fill")
                .foregroundColor(.green)
        case "UPDATE":
            Image(systemName: "arrow.triangle.2.circlepath")
                .foregroundColor(.orange)
        case "DROP":
            Image(systemName: "xmark.circle.fill")
                .foregroundColor(.red)
        default:
            Image(systemName: "circle.fill")
                .foregroundColor(.gray)
        }
    }
}
```

---

## Swagger UI

インタラクティブなAPIドキュメントは以下から利用できます:

**URL**: http://localhost:8000/docs

ここでは、すべてのエンドポイントをブラウザから直接テストできます。

---

## サポート

質問やバグ報告は、プロジェクトのGitHubリポジトリのIssuesセクションまでお願いします。
