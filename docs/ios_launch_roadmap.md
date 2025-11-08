# iOS アプリローンチ ロードマップ

**最終更新日**: 2025-11-02
**対象**: 賃貸物件スクレイパー iOS版

---

## 目次

1. [エグゼクティブサマリー](#エグゼクティブサマリー)
2. [全体スケジュール](#全体スケジュール)
3. [Phase 1: MVP開発](#phase-1-mvp開発-3-6ヶ月)
4. [Phase 2: 改善・最適化](#phase-2-改善最適化-6-12ヶ月)
5. [Phase 3: スケール・拡張](#phase-3-スケール拡張-12ヶ月以降)
6. [技術スタック](#技術スタック)
7. [リスク管理](#リスク管理)
8. [成功指標（KPI）](#成功指標kpi)

---

## エグゼクティブサマリー

### 現状
- **アーキテクチャ**: ローカル実行型（macOS、Docker Compose）
- **ユーザー**: 単一ユーザー（開発者自身）
- **通知**: Slack Webhook
- **データソース**: SUUMO（東京23区）
- **実行頻度**: 15分ごと自動クロール

### 目標
- **iOS ネイティブアプリ**として App Store でリリース
- **マルチテナント型 SaaS** として複数ユーザーに提供
- **プッシュ通知**による即時物件情報配信
- **スケーラブルなクラウドアーキテクチャ**

### 主要課題
1. ✅ スクレイピングの法的課題（解決済み）
2. アーキテクチャのクラウド移行
3. マルチテナント化・ユーザー管理
4. iOS アプリ開発
5. プッシュ通知システム構築

---

## 全体スケジュール

```
2025 Q4 ────────── 2026 Q1 ────────── 2026 Q2 ────────── 2026 Q3 ────────── 2026 Q4
│                  │                  │                  │                  │
├─ Phase 1: MVP ──────────────────────┤                  │                  │
│  (3-6ヶ月)                           │                  │                  │
│                                      │                  │                  │
│                  ├─ Phase 2: 改善・最適化 ──────────────┤                  │
│                  │  (6-12ヶ月)                          │                  │
│                  │                                      │                  │
│                  │                  ├─ Phase 3: スケール ────────────────→
│                  │                  │  (12ヶ月以降)
│                  │                  │
▼                  ▼                  ▼
クラウド移行    β版リリース      正式リリース
バックエンド構築   iOS開発完了      収益化開始
```

---

## Phase 1: MVP開発 (3-6ヶ月)

**目標**: 最小限の機能で動作する iOS アプリをリリース

**現在の進捗**: Week 3-24 完了、Week 25 進行中（2025-11-02時点）
- ✅ ユーザー管理機能（Week 3-4）
- ✅ クエリ管理API（Week 5-6）
- ✅ 物件・イベントAPI（Week 7-8）
- ✅ デバイストークン管理API（Week 13-14）
- ✅ APNs通知配信ロジック（Week 15-16）
- ✅ iOSアプリ開発（Week 17-24）
- ⏳ 統合テスト・デプロイ（Week 25-26）— **進行中**
  - ビルド成功、バグ修正中

### 1.1 バックエンドAPI開発 (Week 1-8)

#### Week 1-2: 環境構築
- [ ] クラウドプロバイダー選定（AWS推奨）
  - RDS PostgreSQL インスタンス作成
  - ElastiCache Redis 構築
  - VPC・サブネット設計
- [ ] GitHub リポジトリ整理
  - モノレポ or マルチレポ検討
  - CI/CD パイプライン構築（GitHub Actions）
- [ ] 開発環境セットアップ
  - Docker Compose で本番環境を模擬
  - 環境変数管理（dev/staging/prod）

#### Week 3-4: ユーザー管理機能 ✅ **完了**
- [x] データベーススキーマ設計
  ```sql
  -- users テーブル
  CREATE TABLE users (
      id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
      email VARCHAR(255) UNIQUE NOT NULL,
      password_hash VARCHAR(255) NOT NULL,
      created_at TIMESTAMP DEFAULT NOW(),
      updated_at TIMESTAMP DEFAULT NOW(),
      subscription_tier VARCHAR(50) DEFAULT 'free',
      is_active BOOLEAN DEFAULT true,
      is_verified BOOLEAN DEFAULT false
  );

  -- user_devices テーブル（APNs用）
  CREATE TABLE user_devices (
      id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
      user_id UUID REFERENCES users(id) ON DELETE CASCADE,
      device_token VARCHAR(255) UNIQUE NOT NULL,
      platform VARCHAR(20) DEFAULT 'ios',
      created_at TIMESTAMP DEFAULT NOW(),
      last_used_at TIMESTAMP DEFAULT NOW()
  );
  ```
- [x] Alembic マイグレーションスクリプト作成 ([0003_add_users_multitenancy.py](../alembic/versions/0003_add_users_multitenancy.py))
- [x] ユーザー認証API実装 ([api/routers/auth.py](../api/routers/auth.py))
  - `POST /api/v1/auth/register` — 新規登録
  - `POST /api/v1/auth/login` — ログイン（JWT発行）
  - `POST /api/v1/auth/refresh` — トークン更新
  - `GET /api/v1/auth/me` — 現在のユーザー情報取得
  - `POST /api/v1/auth/logout` — ログアウト
- [x] JWT認証ミドルウェア実装 ([api/dependencies.py](../api/dependencies.py))
- [x] パスワードハッシュ化（bcrypt）([api/auth.py](../api/auth.py))
- [x] 依存関係追加
  - `python-jose[cryptography]>=3.3.0` — JWT処理
  - `passlib[bcrypt]>=1.7.4` — パスワードハッシュ
  - `bcrypt==4.2.1` — 互換性対応版
  - `pydantic[email]>=2.8.2` — メールバリデーション
- [x] 動作確認テスト実施
  - ユーザー登録・ログイン成功
  - JWT トークン検証動作確認
  - 保護エンドポイントでの認証確認

#### Week 5-6: クエリ管理API ✅ **完了**
- [x] `saved_queries` テーブルのマルチテナント化
  ```sql
  -- saved_queries に user_id 追加（マイグレーション 0003 で実施済み）
  ALTER TABLE saved_queries
  ADD COLUMN user_id UUID REFERENCES users(id) ON DELETE CASCADE;

  CREATE INDEX idx_saved_queries_user_id ON saved_queries(user_id);
  ```
- [x] クエリAPI実装 ([api/routers/queries.py](../api/routers/queries.py))
  - `GET /api/v1/queries` — 自分のクエリ一覧（ページネーション対応）
  - `POST /api/v1/queries` — クエリ作成（自動的にuser_id割り当て）
  - `GET /api/v1/queries/{id}` — クエリ詳細
  - `PATCH /api/v1/queries/{id}` — クエリ更新
  - `DELETE /api/v1/queries/{id}` — クエリ削除（204 No Content）
- [x] 権限チェック（自分のクエリのみ操作可能）
  - 全エンドポイントでuser_id による所有権検証実装
  - 他ユーザーのクエリアクセス時に404エラー返却
- [x] マルチテナンシーテスト実施 ([test_multitenancy.sh](../test_multitenancy.sh))
  - ユーザー1とユーザー2の分離確認
  - クロスアクセス防止確認
- [x] CRUD操作テスト実施 ([test_queries_api.sh](../test_queries_api.sh))
  - 作成・取得・更新・削除の動作確認

#### Week 7-8: 物件・イベントAPI ✅ **完了**
- [x] 物件API拡張
  - `GET /api/v1/listings` — ページネーション対応
  - `GET /api/v1/listings/{id}` — 詳細取得
  - フィルタリング強化（エリア、賃料範囲、間取り、住所）
  - ソート機能（last_seen_at, rent_yen, area_sqm）
  - 実装ファイル: [api/routers/listings.py](../api/routers/listings.py)
- [x] イベントAPI拡張
  - `GET /api/v1/events` — 自分のクエリにマッチしたイベントのみ（my_queries_only パラメータ）
  - ページネーション実装
  - イベントタイプフィルタ（NEW, UPDATE, DROP）
  - 実装ファイル: [api/routers/events.py](../api/routers/events.py)
- [x] メインアプリケーションに統合（[api/main.py](../api/main.py) v0.6.0）
- [x] 動作テスト実施
  - 物件一覧取得: 307件の物件を正常取得
  - イベント一覧取得: 1,505件のイベントを正常取得
  - クエリマッチング: 80件のマッチイベントを正常フィルタリング

### 1.2 クローラーのクラウド移行 (Week 9-12)

#### Week 9-10: サーバーレス化検討
- [ ] アーキテクチャ設計
  ```
  [オプション A: Lambda]
  EventBridge (cron) → Lambda (Scrapy実行) → RDS/SQS

  [オプション B: ECS Fargate]
  EventBridge → ECS Task (定期実行) → RDS

  [オプション C: EC2 + Prefect]
  EC2 (t3.medium) + Prefect Server → 既存フロー実行
  ```
- [ ] **推奨**: ECS Fargate（コンテナ化済みのため移行が容易）
- [ ] Dockerfile 最適化（マルチステージビルド）
- [ ] 環境変数管理（AWS Systems Manager Parameter Store）

#### Week 11-12: デプロイ・テスト
- [ ] ECS タスク定義作成
- [ ] EventBridge ルール設定（15分ごと実行）
- [ ] ログ収集（CloudWatch Logs）
- [ ] アラート設定（エラー時にSlack通知）
- [ ] 本番環境での動作確認

### 1.3 プッシュ通知システム (Week 13-16)

#### Week 13-14: APNs 統合 ✅ **完了**
- [ ] Apple Developer Program 登録（iOS開発時に実施）
- [ ] APNs 証明書取得（.p8キー）（iOS開発時に実施）
- [ ] 通知送信ライブラリ選定
  - `aioapns`（Python）— 推奨
  - または Firebase Cloud Messaging（iOS/Android両対応）
- [x] デバイストークン管理API実装 ([api/routers/notifications.py](../api/routers/notifications.py))
  - `POST /api/v1/notifications/device-token` — 登録（既存トークンは自動更新）
  - `GET /api/v1/notifications/device-tokens` — 一覧取得
  - `DELETE /api/v1/notifications/device-token/{token}` — 削除（論理削除）
  - `POST /api/v1/notifications/device-token/{token}/reactivate` — 再有効化
- [x] メインアプリケーションに統合（[api/main.py](../api/main.py) v0.7.0）
- [x] 動作テスト実施（デバイストークン登録・取得確認）

#### Week 15-16: 通知配信ロジック ✅ **完了**
- [x] APNs通知ライブラリ統合（aioapns>=3.3）
- [x] 通知モジュール実装（crawler/notifiers/apns.py）
  - `APNsClient`: APNs接続管理クラス
  - `send_notification()`: 単一デバイス通知
  - `send_to_multiple_devices()`: 複数デバイス一括通知
  - `send_listing_event_notification()`: 物件イベント通知（非同期/同期）
- [x] 通知設定機能実装
  - データベースマイグレーション（0004_add_notification_settings.py）
  - Userモデルに通知設定フィールド追加（push_enabled, new_listings, price_drops, listing_drops）
  - 通知設定APIエンドポイント追加:
    - `GET /api/v1/notifications/settings` — 設定取得
    - `PATCH /api/v1/notifications/settings` — 更新（ON/OFF等）
- [x] パイプライン統合（crawler/pipelines.py）
  - `_send_apns_notification()` メソッド追加
  - ユーザー設定に基づく通知制御
  - Slack + APNs 両方をサポート
- [x] ドキュメント更新（iOS_API_REFERENCE.md v0.8.0）

### 1.4 iOS アプリ開発 (Week 17-24) ✅ **完了**

#### Week 17-18: プロジェクトセットアップ ✅ **完了**
- [x] Xcode プロジェクト作成
  - プロジェクト名: RentalFinder
  - プロジェクトパス: `/Users/user/Desktop/プログラミング/RentalFinder`
- [x] 技術スタック決定
  - **言語**: Swift 5.9+
  - **UI**: SwiftUI
  - **ネットワーク**: async/await URLSession（標準ライブラリ）
  - **状態管理**: SwiftUI @MainActor + ObservableObject
  - **認証**: Keychain Services（標準ライブラリ）
- [x] ディレクトリ構成
  ```
  RentalFinder/
  ├── Models/          # データモデル（5ファイル）
  │   ├── User.swift
  │   ├── Listing.swift
  │   ├── Event.swift
  │   ├── Query.swift
  │   └── NotificationSettings.swift
  ├── Views/           # UI画面（5ファイル）
  │   ├── LoginView.swift
  │   ├── RegisterView.swift
  │   ├── EventsView.swift
  │   ├── ListingDetailView.swift
  │   └── QueriesView.swift
  ├── ViewModels/      # ビジネスロジック（3ファイル）
  │   ├── AuthViewModel.swift
  │   ├── EventsViewModel.swift
  │   └── QueriesViewModel.swift
  ├── Services/        # API通信、認証等（3ファイル）
  │   ├── APIClient.swift
  │   ├── APIError.swift
  │   └── KeychainManager.swift
  └── Utilities/       # ヘルパー関数（今後追加予定）
  ```

#### Week 19-20: 認証画面 ✅ **完了**
- [x] ログイン画面（[LoginView.swift](../RentalFinder/RentalFinder/Views/LoginView.swift)）
  - Email/Password 入力フォーム
  - "ログイン" ボタン
  - "新規登録" ボタン
  - バリデーション（メールアドレス形式チェック）
  - ローディング状態表示
  - エラーメッセージ表示
- [x] 新規登録画面（[RegisterView.swift](../RentalFinder/RentalFinder/Views/RegisterView.swift)）
  - Email/Password/確認用Password
  - パスワード要件の可視化（8文字以上、一致確認）
  - リアルタイムバリデーション
  - エラーハンドリング
- [x] JWT トークン管理（[KeychainManager.swift](../RentalFinder/RentalFinder/Services/KeychainManager.swift)）
  - Keychain にトークン保存（accessToken, refreshToken）
  - 自動ログイン機能（アプリ起動時にトークン確認）
  - 自動トークンリフレッシュ（401エラー時）
- [x] エラーハンドリング（[APIError.swift](../RentalFinder/RentalFinder/Services/APIError.swift)）
  - ネットワークエラー
  - HTTPエラー（401, 404, 500等）
  - バリデーションエラー
  - デコード/エンコードエラー

#### Week 21-22: メイン機能 ✅ **完了**
- [x] ホーム画面（物件イベント一覧）（[EventsView.swift](../RentalFinder/RentalFinder/Views/EventsView.swift)）
  - List で表示
  - NEW/UPDATE/DROP をアイコン・色分けで表示
  - Pull-to-Refresh 実装（refreshable修飾子）
  - 無限スクロール（ページネーション）
  - 空状態の表示（イベントがない場合）
  - 変更内容の表示（価格変更等）
  - 相対時刻表示（RelativeDateTimeFormatter）
- [x] 物件詳細画面（[ListingDetailView.swift](../RentalFinder/RentalFinder/Views/ListingDetailView.swift)）
  - タイトル、賃料、管理費、間取り、面積等
  - 敷金・礼金情報
  - 住所、駅情報（アイコン付き）
  - 合計賃料の計算表示
  - "SUUMOで見る" ボタン（Safari リンク）
- [x] クエリ管理画面（[QueriesView.swift](../RentalFinder/RentalFinder/Views/QueriesView.swift)）
  - 登録済みクエリ一覧
  - クエリ追加ボタン
  - スワイプで削除（swipeActions）
  - 条件のサマリー表示

#### Week 23-24: クエリ登録UI ✅ **完了**
- [x] 検索条件入力フォーム（[QueriesView.swift](../RentalFinder/RentalFinder/Views/QueriesView.swift) - CreateQueryView）
  - クエリ名入力
  - 賃料範囲（最大賃料のテキスト入力）
  - 間取り選択（1K, 1LDK等、複数選択可能）
  - エリア選択（市区町村入力）
  - Form UIでの実装
- [x] 条件のバリデーション
  - 必須項目チェック（クエリ名、最低1つの条件）
  - 保存ボタンの有効/無効制御
- [x] QueryConditions DSL対応
  - all/any 構造のサポート
  - 各種演算子（<=, >=, in, contains）のサポート

### 1.5 統合テスト・デプロイ (Week 25-26) ⏳ **進行中**

#### Week 25: 統合テスト ⏳ **進行中（2025-11-02）**
- [x] iOSアプリビルド環境構築
  - Xcodeプロジェクトのクリーンビルド成功（iPhone 16シミュレータ向け）
  - コンパイルエラー修正完了
- [x] バグ修正
  - **APIClient.swift**: URLRequest変数名の衝突修正（`request` → `urlRequest`）
  - **QueriesViewModel/EventsViewModel**: アラート表示の競合修正（computed property → @Published）
  - **Views**: アラート無限ループ修正（`.task`の重複呼び出し防止、`hasLoadedOnce`フラグ追加）
  - **APIClient.swift**: デコードエラー時のデバッグログ追加
  - **Listing.swift**: オプショナルフィールド対応（sourceListingId, isActive, firstSeenAt, lastSeenAt）
  - **APIClient.swift**: localhost → 127.0.0.1 変更（iOSシミュレータ互換性対応）
- [x] バックエンドサービス起動確認
  - PostgreSQL、OpenSearch、FastAPI サーバー正常稼働確認（http://127.0.0.1:8000）
- [x] テストユーザー・データ作成
  - テストユーザー作成: `ios_app_test@example.com` / `Test1234`
  - テストクエリ作成:
    1. "渋谷区 1LDK 15万円以下" （id: 597c747f-1c30-4446-8916-1e919d182cde）
    2. "新宿区 2K以上 20万円以下" （id: 28159d59-6c79-4ad1-9fd3-43ee9d873528）
- [x] UIバグ修正（クエリ管理）
  - **QueriesView.swift**: EditQueryView追加（タップで編集機能）
  - スワイプ削除機能の維持
  - クエリ編集時の既存条件の自動入力
- [ ] シミュレータでの手動E2Eテスト（次のステップ）
  - [ ] アプリ起動・認証フロー（新規登録 or ログイン）
  - [ ] イベント一覧表示確認
  - [ ] クエリ作成テスト
  - [ ] クエリ編集テスト（タップで編集）
  - [ ] クエリ削除テスト（スワイプで削除）
  - [ ] 物件詳細表示テスト
  - [ ] Pull-to-Refresh テスト
  - [ ] 無限スクロールテスト
- [ ] 負荷テスト
  - 100並行ユーザーでのAPI応答時間計測
- [ ] セキュリティテスト
  - SQL Injection 対策確認
  - JWT トークン検証

#### Week 26: デプロイ
- [ ] App Store Connect セットアップ
  - アプリID作成
  - プロビジョニングプロファイル作成
- [ ] TestFlight ビルド作成
- [ ] 内部テスター招待（友人・知人）
- [ ] フィードバック収集

---

## Phase 2: 改善・最適化 (6-12ヶ月)

**目標**: ユーザーフィードバックを元に UX 改善、パフォーマンス最適化

### 2.1 UX改善 (Month 7-8)

- [ ] オンボーディングフロー追加
  - チュートリアル画面（初回起動時）
  - サンプルクエリの自動登録
- [ ] ダークモード対応
- [ ] アクセシビリティ向上
  - VoiceOver 対応
  - Dynamic Type サポート
- [ ] 多言語対応（英語）
- [ ] アニメーション・ハプティクス追加

### 2.2 パフォーマンス最適化 (Month 9-10)

- [ ] キャッシング戦略
  - Redis に物件データをキャッシュ（TTL: 5分）
  - API レスポンス高速化
- [ ] データベース最適化
  - インデックス追加・調整
  - クエリプラン分析（EXPLAIN ANALYZE）
  - N+1 問題の解消
- [ ] 画像配信最適化
  - CloudFront（CDN）導入
  - 画像リサイズ（Lambda@Edge）
- [ ] バックグラウンドジョブ最適化
  - クローラー並列実行
  - 不要なログ削減

### 2.3 課金機能実装 (Month 11-12)

- [ ] 料金プラン設計
  ```
  Free Tier:
  - 1つのクエリ
  - 1日1回通知のみ
  - 履歴7日間保存

  Basic (¥500/月):
  - 5つのクエリ
  - リアルタイム通知
  - 履歴30日間保存

  Premium (¥1,500/月):
  - 無制限クエリ
  - 優先通知（新着を最速配信）
  - 履歴無制限
  - カスタム通知設定
  ```
- [ ] App Store In-App Purchase 統合
  - StoreKit 2 使用
  - Auto-Renewable Subscription
- [ ] サブスクリプション管理
  - `users.subscription_tier` 更新
  - 機能制限ロジック（API側で実装）
- [ ] 領収書検証（App Store Server API）

### 2.4 監視・運用体制 (Month 11-12)

- [ ] 監視ダッシュボード構築
  - Datadog or CloudWatch Dashboards
  - メトリクス可視化（API レスポンスタイム、エラー率等）
- [ ] アラート設定
  - エラー率 > 5% で Slack 通知
  - API レスポンス > 1秒で警告
- [ ] ログ分析
  - CloudWatch Logs Insights
  - ユーザー行動分析
- [ ] オンコール体制（任意）

---

## Phase 3: スケール・拡張 (12ヶ月以降)

**目標**: ユーザー数増加に対応、新機能追加

### 3.1 スケーリング対応

- [ ] Auto Scaling 設定
  - ECS サービスのタスク数を動的調整
  - RDS リードレプリカ追加
- [ ] DB シャーディング検討（10万ユーザー超の場合）
- [ ] マイクロサービス化検討
  ```
  現在: モノリス（FastAPI 1つ）
  ↓
  将来:
  - 認証サービス
  - 物件サービス
  - 通知サービス
  - クローラーサービス
  ```

### 3.2 新機能追加

- [ ] Android アプリ開発
  - Kotlin + Jetpack Compose
  - Firebase Cloud Messaging
- [ ] 追加サイト対応
  - homes.co.jp
  - athome.co.jp（必要に応じて）
- [ ] AI 機能
  - おすすめ物件（機械学習）
  - 価格予測（この物件は値下げする可能性が高い等）
- [ ] ソーシャル機能
  - 物件のブックマーク
  - 友人とシェア

### 3.3 ビジネス拡大

- [ ] マーケティング施策
  - App Store 最適化（ASO）
  - SNS 広告（Instagram, Twitter）
  - コンテンツマーケティング（ブログ記事）
- [ ] カスタマーサポート体制
  - FAQ ページ
  - チャットサポート（Intercom等）
- [ ] パートナーシップ検討
  - 不動産会社との提携
  - アフィリエイトプログラム

---

## 技術スタック

### バックエンド
| カテゴリ | 技術 | 備考 |
|---------|------|------|
| 言語 | Python 3.11+ | 現状維持 |
| フレームワーク | FastAPI | 高速、非同期対応 |
| データベース | PostgreSQL 15 | RDS（Multi-AZ） |
| キャッシュ | Redis 7 | ElastiCache |
| クローラー | Scrapy + Playwright | ECS Fargate で実行 |
| ジョブ管理 | Prefect or Celery | バックグラウンド処理 |
| 認証 | JWT (PyJWT) | アクセストークン・リフレッシュトークン |

### iOS
| カテゴリ | 技術 | 備考 |
|---------|------|------|
| 言語 | Swift 5.9+ | 最新安定版 |
| UI | SwiftUI | 宣言的UI |
| ネットワーク | async/await URLSession | 標準ライブラリ |
| 通知 | APNs | Apple純正 |
| 課金 | StoreKit 2 | App Store In-App Purchase |
| ローカルDB | SwiftData or Realm | オフライン対応（任意） |

### インフラ（AWS想定）
| サービス | 用途 |
|---------|------|
| ECS Fargate | FastAPI コンテナ実行 |
| RDS PostgreSQL | メインデータベース |
| ElastiCache Redis | キャッシュ・セッション管理 |
| Lambda | 軽量なバックグラウンド処理 |
| EventBridge | スケジュール実行（クローラー起動） |
| S3 | ログ保存、静的ファイル |
| CloudFront | CDN（画像配信） |
| Route 53 | DNS管理 |
| ACM | SSL/TLS 証明書 |
| CloudWatch | ログ・メトリクス |
| Secrets Manager | APIキー・認証情報管理 |

### 開発・運用
| カテゴリ | ツール |
|---------|-------|
| バージョン管理 | Git + GitHub |
| CI/CD | GitHub Actions |
| IaC | Terraform |
| コンテナ | Docker |
| 監視 | CloudWatch / Datadog |
| ログ分析 | CloudWatch Logs Insights |
| エラートラッキング | Sentry |

---

## リスク管理

### 高リスク項目

| リスク | 影響度 | 対策 |
|--------|--------|------|
| **スクレイピングサイト構造変更** | 高 | ✅ 解決済み（法的課題クリア）<br>構造変更検知アラート実装 |
| **Apple 審査リジェクト** | 高 | App Store Review Guidelines 遵守<br>事前レビュー依頼 |
| **クラウドコスト超過** | 中 | コスト監視アラート設定<br>Auto Scaling 上限設定 |
| **ユーザー急増によるサーバーダウン** | 中 | 段階的リリース（TestFlight→正式）<br>負荷テスト実施 |
| **セキュリティ侵害** | 高 | WAF導入、定期的な脆弱性診断 |

### 中リスク項目

| リスク | 影響度 | 対策 |
|--------|--------|------|
| 開発遅延 | 中 | バッファを含めたスケジュール設定 |
| キーメンバー離脱 | 中 | ドキュメント整備、ペアプログラミング |
| 競合サービス出現 | 中 | 差別化ポイント強化（UX、速度） |

---

## 成功指標（KPI）

### Phase 1（MVP）
- [ ] TestFlight ユーザー数: **50人**
- [ ] クラッシュ率: **< 1%**
- [ ] API平均レスポンスタイム: **< 500ms**
- [ ] 1日あたりアクティブユーザー（DAU）: **20人**

### Phase 2（改善・最適化）
- [ ] App Store 正式リリース
- [ ] 累計ダウンロード数: **1,000件**
- [ ] 有料ユーザー転換率: **5%**
- [ ] NPS（Net Promoter Score）: **40以上**

### Phase 3（スケール）
- [ ] 累計ダウンロード数: **10,000件**
- [ ] 月次収益（MRR）: **¥100,000**
- [ ] ユーザー継続率（30日後）: **60%以上**
- [ ] App Store 評価: **★4.5以上**

---

## チェックリスト

### 開発開始前
- [ ] クラウドアカウント作成（AWS/GCP）
- [ ] Apple Developer Program 登録（年間 $99）
- [ ] ドメイン取得（例: rental-finder.app）
- [ ] SSL証明書発行
- [ ] GitHub Organization 作成
- [ ] Slack ワークスペース作成（チーム用）

### MVP リリース前
- [ ] プライバシーポリシー作成
- [ ] 利用規約作成
- [ ] App Store スクリーンショット準備（6.7", 6.5"等）
- [ ] App Store 説明文・キーワード最適化
- [ ] プレスリリース準備（任意）

### 正式リリース前
- [ ] セキュリティ監査実施
- [ ] 負荷テスト（1,000並行ユーザー）
- [ ] バックアップ・リストア手順確認
- [ ] ロールバック計画策定
- [ ] サポート体制構築

---

## 参考資料

### 公式ドキュメント
- [FastAPI Documentation](https://fastapi.tiangolo.com/)
- [SwiftUI Tutorials](https://developer.apple.com/tutorials/swiftui)
- [APNs Overview](https://developer.apple.com/documentation/usernotifications)
- [AWS Well-Architected Framework](https://aws.amazon.com/architecture/well-architected/)

### 関連ファイル
- [セットアップガイド](SETUP_GUIDE.md)
- [API仕様書](../api/main.py) — OpenAPI docs (`http://localhost:8000/docs`)

---

## 実装済み機能詳細（2025-11-02時点）

### APIバージョン履歴

**v0.8.0** (2025-11-02) - APNs通知対応
- APNs通知配信システム実装
- 通知設定API追加（GET/PATCH /api/v1/notifications/settings）
- ユーザー別通知設定（push_enabled, new_listings, price_drops, listing_drops）
- パイプライン統合（Slack + APNs）

**v0.7.0** (2025-11-02) - デバイストークン管理
- デバイストークン管理API追加
- POST /api/v1/notifications/device-token
- GET /api/v1/notifications/device-tokens
- DELETE /api/v1/notifications/device-token/{token}
- POST /api/v1/notifications/device-token/{token}/reactivate

**v0.6.0** (2025-11-02) - 物件・イベントAPI
- 物件API拡張（GET /api/v1/listings, GET /api/v1/listings/{id}）
- イベントAPI拡張（GET /api/v1/events, GET /api/v1/events/{id}）
- クエリマッチングフィルタ（my_queries_only パラメータ）

**v0.5.0** (2025-11-02) - 認証・クエリ管理
- ユーザー認証API実装（JWT）
- クエリ管理API実装（CRUD操作）
- マルチテナンシー対応

---

### バックエンドAPI（FastAPI v0.8.0）

#### 1. 認証システム
**実装ファイル**:
- [api/auth.py](../api/auth.py) — JWT トークン生成・検証、パスワードハッシュ化
- [api/dependencies.py](../api/dependencies.py) — 認証依存性（get_current_user）
- [api/routers/auth.py](../api/routers/auth.py) — 認証エンドポイント

**エンドポイント**:
```
POST   /api/v1/auth/register   — ユーザー登録（email, password）
POST   /api/v1/auth/login      — ログイン（JWT発行）
POST   /api/v1/auth/refresh    — リフレッシュトークンで再発行
GET    /api/v1/auth/me         — 現在のユーザー情報取得
POST   /api/v1/auth/logout     — ログアウト
```

**セキュリティ**:
- JWT（HS256アルゴリズム）
- アクセストークン有効期限: 30分
- リフレッシュトークン有効期限: 7日
- bcrypt（コストファクター: デフォルト）によるパスワードハッシュ化
- HTTPBearer 認証スキーム

#### 2. クエリ管理API
**実装ファイル**:
- [api/routers/queries.py](../api/routers/queries.py) — クエリCRUD操作

**エンドポイント**:
```
GET    /api/v1/queries         — クエリ一覧（ページネーション、フィルター対応）
POST   /api/v1/queries         — クエリ作成
GET    /api/v1/queries/{id}    — クエリ詳細
PATCH  /api/v1/queries/{id}    — クエリ更新
DELETE /api/v1/queries/{id}    — クエリ削除
```

**機能**:
- マルチテナンシー（user_id による完全分離）
- ページネーション（page, page_size パラメータ）
- アクティブ状態フィルタリング（is_active）
- JSONB形式の検索条件保存（既存スキーマ互換）
- Slack Webhook URL 保存機能

#### 3. データベーススキーマ
**マイグレーション**:
- [alembic/versions/0003_add_users_multitenancy.py](../alembic/versions/0003_add_users_multitenancy.py)

**テーブル**:
```sql
users (ユーザー情報)
├── id (UUID, PK)
├── email (VARCHAR, UNIQUE)
├── password_hash (VARCHAR)
├── is_active (BOOLEAN)
├── is_verified (BOOLEAN)
├── subscription_tier (VARCHAR) — 'free', 'basic', 'premium'
├── created_at (TIMESTAMP)
└── updated_at (TIMESTAMP)

user_devices (APNs デバイストークン)
├── id (UUID, PK)
├── user_id (UUID, FK → users.id)
├── device_token (VARCHAR, UNIQUE)
├── platform (VARCHAR) — 'ios'
├── device_name (VARCHAR)
├── is_active (BOOLEAN)
├── created_at (TIMESTAMP)
└── last_used_at (TIMESTAMP)

saved_queries (検索条件)
├── id (UUID, PK)
├── user_id (UUID, FK → users.id) ← 追加
├── name (VARCHAR)
├── source (VARCHAR) — 'suumo'
├── conditions (JSONB) — 検索条件DSL
├── slack_webhook (TEXT)
├── active (BOOLEAN)
├── created_at (TIMESTAMP)
└── updated_at (TIMESTAMP)
```

#### 4. テスト
**テストスクリプト**:
- [test_queries_api.sh](../test_queries_api.sh) — CRUD操作の統合テスト
- [test_multitenancy.sh](../test_multitenancy.sh) — マルチテナンシー検証

**テスト結果**:
- ✅ ユーザー登録・ログイン
- ✅ JWT トークン検証
- ✅ クエリCRUD操作（作成、取得、更新、削除）
- ✅ マルチテナンシー（ユーザー間のデータ分離）
- ✅ 権限検証（他ユーザーのクエリアクセス拒否）

---

#### 5. デバイストークン管理API ★新規
**実装ファイル**:
- [api/routers/notifications.py](../api/routers/notifications.py) — デバイストークンCRUD操作

**エンドポイント**:
```
POST   /api/v1/notifications/device-token              — デバイストークン登録
GET    /api/v1/notifications/device-tokens             — デバイストークン一覧
DELETE /api/v1/notifications/device-token/{token}      — デバイストークン削除
POST   /api/v1/notifications/device-token/{token}/reactivate — 再有効化
```

**機能**:
- APNsデバイストークン管理
- 既存トークンの自動更新（last_used_at）
- 論理削除（is_active=falseに設定）
- デバイス名・プラットフォーム情報の保存

#### 6. APNs通知配信システム ★新規（Week 15-16完了）
**実装ファイル**:
- [crawler/notifiers/apns.py](../crawler/notifiers/apns.py) — APNs通知モジュール
- [alembic/versions/0004_add_notification_settings.py](../alembic/versions/0004_add_notification_settings.py) — 通知設定マイグレーション

**APNs通知モジュール**:
- `APNsClient`クラス: APNs接続管理
- `send_notification()`: 単一デバイスへの通知送信
- `send_to_multiple_devices()`: 複数デバイスへの一括送信
- `send_listing_event_notification()`: 物件イベント通知（非同期）
- `send_listing_event_notification_sync()`: 物件イベント通知（同期）

**環境変数**:
```bash
APNS_KEY_PATH       # .p8キーファイルパス
APNS_KEY_ID         # APNsキーID
APNS_TEAM_ID        # Apple Developer Team ID
APNS_TOPIC          # APNsトピック / Bundle ID
APNS_USE_SANDBOX    # サンドボックス使用フラグ（true/false）
```

**通知設定API**:
```
GET    /api/v1/notifications/settings  — 通知設定取得
PATCH  /api/v1/notifications/settings  — 通知設定更新
```

**通知設定項目**:
- `push_enabled`: プッシュ通知の全体ON/OFF
- `new_listings`: 新規物件の通知
- `price_drops`: 価格変更の通知
- `listing_drops`: 掲載終了の通知

**パイプライン統合**:
- [crawler/pipelines.py](../crawler/pipelines.py) に `_send_apns_notification()` メソッド追加
- ユーザーの通知設定に基づく送信制御
- Slack通知とAPNs通知の両方をサポート

**データベーススキーマ更新**:
```sql
users (通知設定フィールド追加)
├── push_enabled (BOOLEAN)      — プッシュ通知の全体ON/OFF
├── new_listings (BOOLEAN)      — 新規物件の通知
├── price_drops (BOOLEAN)       — 価格変更の通知
└── listing_drops (BOOLEAN)     — 掲載終了の通知
```

#### 7. iOS向けAPIドキュメント ★更新
**ドキュメント**:
- [docs/iOS_API_REFERENCE.md](iOS_API_REFERENCE.md) v0.8.0 — 包括的なiOS向けAPIリファレンス
  - 全エンドポイントの詳細仕様
  - リクエスト・レスポンス例
  - Swift実装例
  - SwiftUI使用例
  - エラーハンドリング
  - 認証フロー
  - 通知設定API仕様 ★追加

---

#### 8. iOSアプリケーション ★新規（Week 17-24完了）

**プロジェクト情報**:
- **プロジェクト名**: RentalFinder
- **プロジェクトパス**: `/Users/user/Desktop/プログラミング/RentalFinder`
- **言語**: Swift 5.9+
- **フレームワーク**: SwiftUI
- **最小対応OS**: iOS 16.0+

**実装ファイル一覧**（全18ファイル）:

**Models（5ファイル）**:
- [RentalFinder/Models/User.swift](../RentalFinder/RentalFinder/Models/User.swift)
  - User, TokenResponse, LoginRequest, RegisterRequest
- [RentalFinder/Models/Listing.swift](../RentalFinder/RentalFinder/Models/Listing.swift)
  - Listing, ListingListResponse
  - 計算プロパティ（totalRent, formattedRent）
- [RentalFinder/Models/Event.swift](../RentalFinder/RentalFinder/Models/Event.swift)
  - Event, EventType, EventListResponse, AnyCodable
  - イベントタイプ別の色・アイコン定義
  - 変更内容の説明生成（changeDescription）
- [RentalFinder/Models/Query.swift](../RentalFinder/RentalFinder/Models/Query.swift)
  - Query, QueryConditions, QueryCondition, ConditionValue
  - QueryListResponse, CreateQueryRequest
- [RentalFinder/Models/NotificationSettings.swift](../RentalFinder/RentalFinder/Models/NotificationSettings.swift)
  - NotificationSettings, DeviceToken, RegisterDeviceTokenRequest

**Services（3ファイル）**:
- [RentalFinder/Services/APIClient.swift](../RentalFinder/RentalFinder/Services/APIClient.swift)
  - メインAPIクライアント（@MainActor, ObservableObject）
  - 認証、イベント、物件、クエリ、通知の全APIエンドポイント対応
  - 自動トークンリフレッシュ機能
  - エラーハンドリング
- [RentalFinder/Services/APIError.swift](../RentalFinder/RentalFinder/Services/APIError.swift)
  - APIエラー定義（LocalizedError準拠）
  - エラーレスポンスモデル
- [RentalFinder/Services/KeychainManager.swift](../RentalFinder/RentalFinder/Services/KeychainManager.swift)
  - トークン管理（accessToken, refreshToken）
  - Keychain Services使用
  - セキュアな保存・取得・削除

**ViewModels（3ファイル）**:
- [RentalFinder/ViewModels/AuthViewModel.swift](../RentalFinder/RentalFinder/ViewModels/AuthViewModel.swift)
  - ログイン・登録・ログアウト処理
  - バリデーション（メール形式、パスワード要件）
  - ローディング状態管理
- [RentalFinder/ViewModels/EventsViewModel.swift](../RentalFinder/RentalFinder/ViewModels/EventsViewModel.swift)
  - イベント一覧取得
  - ページネーション（無限スクロール）
  - Pull-to-Refresh対応
- [RentalFinder/ViewModels/QueriesViewModel.swift](../RentalFinder/RentalFinder/ViewModels/QueriesViewModel.swift)
  - クエリ一覧取得・作成・削除
  - エラーハンドリング

**Views（5ファイル）**:
- [RentalFinder/Views/LoginView.swift](../RentalFinder/RentalFinder/Views/LoginView.swift)
  - ログイン画面
  - Email/Passwordフォーム
  - 新規登録へのリンク
  - エラー表示
- [RentalFinder/Views/RegisterView.swift](../RentalFinder/RentalFinder/Views/RegisterView.swift)
  - 新規登録画面
  - パスワード確認
  - リアルタイムバリデーション表示
- [RentalFinder/Views/EventsView.swift](../RentalFinder/RentalFinder/Views/EventsView.swift)
  - イベント一覧画面（ホーム）
  - イベントタイプ別アイコン・色分け
  - Pull-to-Refresh
  - 無限スクロール
  - 空状態表示
- [RentalFinder/Views/ListingDetailView.swift](../RentalFinder/RentalFinder/Views/ListingDetailView.swift)
  - 物件詳細画面
  - 賃料情報（賃料・管理費・敷金・礼金）
  - 物件情報（間取り・面積・築年等）
  - 所在地・駅情報
  - SUUMOリンク
- [RentalFinder/Views/QueriesView.swift](../RentalFinder/RentalFinder/Views/QueriesView.swift)
  - クエリ管理画面
  - クエリ作成フォーム（CreateQueryView）
  - スワイプ削除
  - 条件サマリー表示

**メインファイル（2ファイル）**:
- [RentalFinder/RentalFinderApp.swift](../RentalFinder/RentalFinder/RentalFinderApp.swift)
  - アプリエントリポイント
  - APIClient環境オブジェクト注入
- [RentalFinder/ContentView.swift](../RentalFinder/RentalFinder/ContentView.swift)
  - ルートビュー
  - 認証状態による画面切り替え
  - タブビュー（ホーム・検索条件・設定）
  - 設定画面（SettingsView）

**実装済み機能**:
- ✅ ユーザー登録・ログイン・ログアウト
- ✅ JWT認証（自動トークンリフレッシュ）
- ✅ イベント一覧表示（Pull-to-Refresh、無限スクロール）
- ✅ 物件詳細表示
- ✅ クエリ作成・削除
- ✅ タブナビゲーション
- ✅ エラーハンドリング
- ✅ ローディング状態表示

**次のステップ**:
- Xcodeでファイルをプロジェクトに追加
- ビルド確認
- シミュレータ/実機テスト
- バグ修正・UI調整

---

**次のアクション**:
1. ✅ ~~Phase 1 Week 3-4: ユーザー管理機能~~（完了）
2. ✅ ~~Phase 1 Week 5-6: クエリ管理API~~（完了）
3. ✅ ~~Phase 1 Week 7-8: 物件・イベントAPI拡張~~（完了）
4. ✅ ~~Phase 1 Week 13-14: デバイストークン管理API~~（完了）
5. ✅ ~~Phase 1 Week 15-16: APNs通知配信ロジック~~（完了）
6. ✅ ~~Phase 1 Week 17-24: iOSアプリ開発~~（完了）
7. ⏳ **Phase 1 Week 25-26: 統合テスト・デプロイ**（進行中）
   - ✅ Xcodeプロジェクトのクリーンビルド
   - ✅ コンパイルエラー修正（URLRequest変数衝突、アラート競合等）
   - ✅ バックエンドサービス起動確認
   - ✅ テストユーザー作成
   - ⏳ デコードエラー修正（現在の課題）
   - シミュレータでの動作確認
   - E2Eテスト実施
   - 実機でのテスト
   - Apple Developer Program登録
   - TestFlightビルド作成
8. 週次で進捗レビューを実施
9. このロードマップを定期的に更新（月次推奨）

**最終更新**: 2025-11-02
**ステータス**: Phase 1 Week 3-24 実装完了、Week 25 統合テスト進行中（デコードエラー修正中）
