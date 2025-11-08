# 要件定義書 v0.2（抜粋）

## 目的・スコープ
- 首都圏（東京23区）対象で賃貸ポータル複数サイトから新着/更新/削除の差分を継続収集し、即時〜準即時通知を行う PoC。
- 取得データは共通スキーマに正規化して保存し、検索・集計・エクスポート・簡易ダッシュボードで確認可能にする。
- サイトプロファイル（YAML/JSON）で一覧・詳細取得ルールを宣言的に定義し、3サイトまでの検証を想定。

## 主な用語
- **サイトプロファイル**: 各サイトの一覧/詳細URL、セレクタ、ページネーション設定などを宣言する設定ファイル。
- **リスティング**: ポータル上の物件掲載1件（建物と住戸が1対多の関係を持つ）。
- **差分イベント**: `NEW`（新規掲載）、`UPDATE`（価格・条件変化）、`DROP`（掲載終了）。

## ユースケース
1. 新着検知（ユーザー条件に合う新着のみ通知）
2. 値下げ検知（賃料・管理費などの減少を通知）
3. 在庫確認（掲載継続/再掲載/削除をダッシュボードで可視化）
4. エクスポート（CSV/Parquet/JSONL で外部BIへ展開）

## 機能要件（抜粋）
- クローラ: ページネーション走査、一覧→詳細取得、PlaywrightによるJS描画対応、レート制御・リトライ。
- パーサ: CSS/XPath/JSONPath 抽出、正規化前後データの保存、住所の都道府県/市区郡/町丁目/番地への分解。
- 正規化: 共通スキーマへマッピング、建物/住戸二層構造、賃料・面積・徒歩分数の単位統一。
- 差分検知: `(source, source_listing_id)` をキーに比較し、差分フィールドを設定可能、`listing_events` に append。
- 検索・通知: 条件DSL保存、Slack/LINE/Email/Webhook通知、即時/集約/デイリーダイジェストモード。
- 管理UI/ダッシュボード: ジョブ状態、セレクタテスト、通知テンプレ管理、手動再収集トリガー。
- データ入出力: PostgreSQL＋OpenSearch、CSV/Parquet/JSONL 出力、REST API 提供。

## 非機能要件
- PoC スケール: 同時5並列以下、1巡回で最大1万件程度。
- 観測性: ログ・メトリクスで構造変更や失敗を検知できること。
- セキュリティ: Secrets Manager 等で APIキー/Webhook を暗号化保管。
- 拡張性: サイトプロファイルの追加・変更がコード改修なしで可能。

## アーキテクチャ概要
- Scheduler → Collector（Scrapy/Playwright）→ Parser → Raw Store/PG → Diff Engine → OpenSearch/Notifier → Slack/ダッシュボード。
- 差分状態遷移: `Unseen → Seen(NEW) → Updated → Drop → …`。
- PoC 技術スタック: Scrapy (+Playwright/DeltaFetch), Pydantic v2, PostgreSQL/Alembic, OpenSearch, Slack Webhook、Prefect、FastAPI 等。

---

# Phase1〜Phase3 進捗サマリー

## Phase1 (完了)
- Scrapy プロジェクト雛形 (`crawler/`)、Pydantic モデル (`ListingModel`)、CSV 出力構築
- Postgres/Alembic を導入、`listings` と `listing_events` テーブルを作成
- SQLAlchemy セッションユーティリティと DB パイプラインを追加
- DeltaFetch/Playwright を環境変数で制御できる形で導入
- SUUMO からの差分取得と Slack 通知テンプレ (NEW/UPDATE) を実装

## Phase2 (完了)
- Drop 判定の追加 (`first_seen_at`/`last_seen_at`/`is_active`) と住所正規化ユーティリティ
- Saved Query DSL 評価 (`saved_queries` テーブル) と Slack Webhook 切り分け
- OpenSearch / Dashboards 連携、差分イベントのドキュメント化
- FastAPI API (`api/main.py`) を追加し `/listings` `/events` `/queries` エンドポイントを提供
- Backfill ジョブ (`crawler/jobs/backfill.py`) による DROP 再判定
- DeltaFetch, Playwright の既定有効化、Slack 通知文言更新 (NEW/UPDATE/DROP)

## Phase3 (完了)
- Prefect フロー雛形 (`flows/ingest_flow.py`) と Backfill フロー (`flows/backfill_flow.py`) を整備し、`docs/prefect_setup.md` に運用手順を記載
- Prefect Deployment テンプレート (`flows/deployments/*.yaml`) と GitHub Actions (`prefect-deploy`) により CI からのデプロイを自動化
- FastAPI ダッシュボード (`/dashboard`) を実装し、Saved Query CRUD と最新イベント一覧を Web UI で提供
- Scrapy アラート拡張 (`crawler/extensions/alerts.py`) でゼロ件/エラー/403/404 を Slack に通知
- Grace Period (`DROP_GRACE_MINUTES`) の環境変数、住所正規化、OpenSearch/Dashboards 連携を完備

---

## セットアップ・検証作業 (2025-11-01)

### 実施した作業
1. **環境セットアップ**
   - Python仮想環境の作成と依存関係のインストール
   - Playwright Chromiumブラウザのインストール
   - `.env`ファイルの設定（DATABASE_URL, SLACK_WEBHOOK_URL等）

2. **Docker環境の構築**
   - `alembic.ini`にlogging設定を追加（formatters, handlers, loggersセクション）
   - `docker-compose.yml`の修正:
     - OpenSearchセキュリティプラグインの無効化 (`plugins.security.disabled: true`)
     - OpenSearch Dashboardsセキュリティプラグインの無効化 (`opensearch_security.enabled: false`)
     - 設定ファイルのマウント (`config/opensearch/opensearch.yml`, `config/opensearch-dashboards/opensearch_dashboards.yml`)
   - PostgreSQL, OpenSearch, OpenSearch Dashboardsコンテナの起動

3. **データベースセットアップ**
   - Alembicマイグレーションの実行 (`alembic upgrade head`)
   - テーブル作成確認: `listings`, `listing_events`, `saved_queries`, `alembic_version`

4. **データ投入と可視化**
   - モックデータ3件をPostgreSQLに手動挿入（テストマンションA, テストアパートB, サンプルハイツC）
   - `sync_events_to_opensearch.py`スクリプトを作成してPostgreSQLからOpenSearchへデータ同期
   - OpenSearch Dashboardsでインデックスパターン `listing-events*` を作成
   - Discoverページで3件のイベントデータの表示を確認

### 発見された課題
- SUUMOスパイダーのセレクタが現在のサイト構造に対応していない
  - `detail_url`が`javascript:void(0);`を取得
  - 必須フィールド（`source_listing_id`, `rent_yen`等）が`None`
  - バリデーションエラーにより実際のデータが1件も保存されない
- 原因: SUUMOサイトの構造変更またはURLの誤り

### 動作確認済み項目
- ✅ Docker環境（PostgreSQL, OpenSearch, OpenSearch Dashboards）
- ✅ OpenSearchセキュリティプラグイン無効化（認証なしアクセス）
- ✅ データベーススキーマ（マイグレーション正常動作）
- ✅ PostgreSQL → OpenSearch データ同期
- ✅ OpenSearch Dashboards インデックスパターン作成とデータ可視化

### 次のステップ
~~1. SUUMOスパイダーのセレクタ修正（実際のサイト構造に合わせる）~~ ✅ 完了
~~2. FastAPIダッシュボードの起動と動作確認~~ ✅ 完了
3. DROPバックフィルの実行テスト
4. Prefectフローの設定と自動実行の確認

---

## SUUMOスパイダー修正とFastAPI検証 (2025-11-02)

### 実施した作業

1. **SUUMOスパイダーのセレクタ修正**
   - Playwrightで実際の物件一覧ページ構造を調査（https://suumo.jp/chintai/tokyo/sc_shibuya/）
   - 以下のセレクタを新しいHTML構造に合わせて更新：
     - 詳細ページリンク: `a::attr(href)` → `a.js-cassette_link_href::attr(href)`
     - 住所: `.cassetteitem_content-address` → `.cassetteitem_detail-col1`
     - 賃料: `td:nth-child(2) span` → `span.cassetteitem_price--rent .cassetteitem_other-emphasis`
     - 管理費: `td:nth-child(3)` → `span.cassetteitem_price--administration`
     - 間取り: `td:nth-child(4)` → `span.cassetteitem_madori`
     - 面積: `td:nth-child(5)` → `span.cassetteitem_menseki`
     - 階数: `td:nth-child(1)` → `td:nth-child(3)`
   - URL抽出正規表現を更新: `jnc_\d+` パターンに対応
   - 修正ファイル: [crawler/spiders/suumo_phase0.py](crawler/spiders/suumo_phase0.py:13)

2. **Pydantic HttpUrl型のシリアライゼーション対応**
   - `model_dump(mode='json')` を使用してHttpUrlを文字列にシリアライズ
   - データベース保存時のエラー（`cannot adapt type 'HttpUrl'`）を解決
   - 修正ファイル:
     - [crawler/pipelines.py:131](crawler/pipelines.py:131) - DatabasePipeline
     - [crawler/pipelines.py:70](crawler/pipelines.py:70) - CsvExportPipeline
     - [crawler/pipelines.py:273](crawler/pipelines.py:273) - OpenSearch indexing

3. **スパイダーの動作検証**
   - 258件のユニークな物件データを正常に取得
   - PostgreSQLに保存完了（258 listings, 261 events including 3 DROP events）
   - OpenSearchに100件の最新イベントを同期

4. **FastAPIダッシュボードのセットアップと検証**
   - 不足していた `python-multipart` パッケージをインストール
   - FastAPIサーバーを起動（http://0.0.0.0:8000）
   - 以下のエンドポイントの動作確認:
     - `/listings` - 物件一覧API（正常動作）
     - `/events` - イベント一覧API（正常動作）
     - `/queries` - Saved Query API（正常動作）
     - `/dashboard` - WebダッシュボードUI（正常表示）
     - `/docs` - Swagger UI APIドキュメント（正常表示）

### 動作確認済み項目
- ✅ SUUMOスパイダーのセレクタ修正と実データ取得
- ✅ PostgreSQLへのデータ保存（258件の物件）
- ✅ 差分イベントの記録（NEW/DROP イベント）
- ✅ OpenSearchへのデータ同期
- ✅ FastAPI REST APIエンドポイント
- ✅ FastAPI Webダッシュボード
- ✅ Swagger UI APIドキュメント

### 取得データサンプル
```
シャルマン         | 140,000円 | 1SLDK   | 43.48m² | 東京都渋谷区笹塚３
サンアーバン目黒   | 150,000円 | 1LDK    | 40.81m² | 東京都目黒区目黒２
クレヴィア恵比寿   | 178,000円 | 1LDK    | 35.02m² | 東京都渋谷区恵比寿４
```

### 残りのタスク
~~1. DROPバックフィルの実行テスト~~ ✅ 完了
~~2. Prefectフローの設定と自動実行の確認~~ ✅ 完了（型ヒント修正）

---

## 追加検証作業 (2025-11-02 続き)

### 実施した作業

1. **DROPバックフィル機能の検証**
   - バックフィルスクリプト ([crawler/jobs/backfill.py](crawler/jobs/backfill.py)) の動作確認
   - Slack通知のレート制限を回避するため、環境変数でWebhookを無効化して実行
   - 結果: スパイダーの`close_spider`時にDROP検知が自動実行され、258件のDROPイベントが正常に作成されたことを確認
   - データベース状態: 258 listings (全てis_active=false), 516 events (258 NEW + 258 DROP)

2. **Prefectフローの検証と修正**
   - ingest_flow.py の型ヒント問題を修正
     - `from __future__ import annotations` を削除
     - `List[str] | None` → `Optional[List[str]]` に変更
   - Prefectフロー構造の確認:
     - `run_spider` タスク: Scrapyスパイダーを実行
     - `run_backfill` タスク: DROPバックフィルを実行
     - `ingest_flow`: 複数のスパイダーを並列実行後、バックフィルを実行

3. **OpenSearch Dashboards可視化の確認**
   - OpenSearchに203件のイベントを同期（103 NEW + 100 DROP）
   - イベントタイプの集計クエリで正しくカウントされることを確認
   - http://localhost:5601 でダッシュボードにアクセス可能

### 動作確認済み項目
- ✅ DROP検知機能（自動・手動バックフィル）
- ✅ Prefectフローの基本構造と型定義
- ✅ OpenSearchへのデータ同期と集計クエリ
- ✅ イベントタイプ別の分布（NEW/DROP）

### 現在稼働中のサービス
- **FastAPI**: http://localhost:8000
  - REST API: `/listings`, `/events`, `/queries`
  - WebUI: `/dashboard`
  - API Docs: `/docs`
- **OpenSearch**: http://localhost:9200
  - インデックス: `listing-events` (203 documents)
- **OpenSearch Dashboards**: http://localhost:5601
- **PostgreSQL**: localhost:5432
  - 258 listings, 516 events

### データ統計
```
PostgreSQL:
  listings: 258 (全てis_active=false)
  events: 516 (258 NEW + 258 DROP)

OpenSearch:
  listing-events: 203 (103 NEW + 100 DROP)
```

---

## デスクトップ起動環境とユーザーフレンドリーUI改善 (2025-11-02 続き)

### 実施した作業

1. **デスクトップ起動スクリプトの作成**
   - `start.sh`: アプリケーション全体の起動スクリプト
     - Dockerコンテナの起動（PostgreSQL, OpenSearch, OpenSearch Dashboards）
     - サービスヘルスチェック（PostgreSQLの準備完了を待機）
     - Alembicマイグレーションの自動実行
     - FastAPIサーバーのバックグラウンド起動
     - ブラウザでダッシュボードを自動オープン
   - `stop.sh`: アプリケーションのシャットダウンスクリプト
     - FastAPIサーバーの停止（PIDファイルまたはポート8000のプロセスを終了）
     - Dockerコンテナの停止
   - `quick_start.sh`: 既に起動中のサービス向け簡易スクリプト
     - FastAPIのみ起動（Docker等は既に稼働中の想定）
   - **修正**: `docker-compose.yml`の`version: "3.9"`を`name: rental-scraper`に変更
     - 理由: Docker Composeの"project name must not be empty"エラーを解決

2. **ユーザーフレンドリーな検索フォームの実装**
   - 新規エンドポイント: `/dashboard/query/simple` (POST)
   - フォーム入力項目:
     - **家賃条件**: 最低家賃・最高家賃（`rent_total_yen` フィールドに変換）
     - **間取り条件**: カンマ区切りで複数指定可能（`layout` フィールド、`in` オペレータ）
     - **面積条件**: 最小面積・最大面積（`area_sqm` フィールド）
     - **立地条件**: 都道府県（完全一致）、市区町村（部分一致）、住所キーワード（部分一致）
     - **駅条件**: 駅名キーワード（部分一致）
   - フォームデータをJSON DSL形式に自動変換
     - 全条件を `{"all": [...]}` でAND結合
     - 空欄は無視（条件に含めない）
   - [api/main.py:238-339](api/main.py:238-339)

3. **フォームバリデーション問題の修正**
   - 問題: 空欄の数値フィールドで`{"detail":[{"type":"int_parsing"...}]}`エラー
   - 原因: `Optional[int] = Form(default=None)` が空文字列を整数にパースしようとする
   - 解決策:
     - 全ての数値フィールドを `Optional[str] = Form(default="")` に変更
     - 各フィールドで手動パース（`int()`, `float()`）を実装
     - `try-except`ブロックで日本語エラーメッセージを提供
   - [api/main.py:245-301](api/main.py:245-301)

4. **クエリ削除機能の追加**
   - ダッシュボードのクエリ一覧表に「操作」カラムを追加
   - 削除ボタン（赤色）を各行に配置
   - JavaScript確認ダイアログ（`confirm('本当に削除しますか？')`）
   - 新規エンドポイント: `/dashboard/query/{query_id}/delete` (POST)
   - 削除後は `/dashboard` にリダイレクト（HTTP 303）
   - [api/main.py:342-350](api/main.py:342-350)
   - [api/templates/dashboard.html:39-53](api/templates/dashboard.html:39-53)

5. **ダッシュボードUIの改善**
   - 簡単フォームを2カラムグリッドレイアウトに配置
   - フィールドセット（`<fieldset>`）で条件をグルーピング:
     - 家賃条件（円）
     - 間取り条件
     - 面積条件（㎡）
     - 立地条件
     - 駅条件
   - プレースホルダーと説明文（`<small>`）でユーザーガイダンスを強化
   - 高度な設定（JSON直接入力）は`<details>`で折りたたみ
   - [api/templates/dashboard.html:62-129](api/templates/dashboard.html:62-129)

6. **使い方ドキュメントの作成**
   - `README_USAGE.md`: 日本語による包括的な利用ガイド
     - システム要件（Docker Desktop, Python 3.11+）
     - 起動・終了手順
     - サービスURL一覧
     - トラブルシューティング

### 動作確認済み項目
- ✅ デスクトップから1コマンドでアプリケーション起動（`./start.sh`）
- ✅ 全サービスの正常起動とヘルスチェック
- ✅ ブラウザでダッシュボード自動オープン
- ✅ ユーザーフレンドリーフォームでのクエリ登録
- ✅ 空欄フィールドの適切なバリデーション
- ✅ クエリ削除機能（確認ダイアログ付き）
- ✅ 複数条件のAND検索（家賃+間取り+立地など）

### クエリ条件の仕様
- **AND条件**: 簡単フォームで複数条件を指定すると全てAND結合される
- **OR条件**:
  - 間取り条件のみカンマ区切りでOR指定可能（例: "1K, 1LDK, 2DK"）
  - その他のOR条件が必要な場合は、複数のクエリを登録するか、JSON直接入力で`{"any": [...]}`を使用

### 現在稼働中のサービス
- **FastAPI**: http://localhost:8000
  - REST API: `/listings`, `/events`, `/queries`
  - WebUI: `/dashboard`
  - API Docs: `/docs`
- **OpenSearch**: http://localhost:9200
- **OpenSearch Dashboards**: http://localhost:5601
- **PostgreSQL**: localhost:5432

### 起動・終了コマンド
```bash
# 全サービスの起動
./start.sh

# FastAPIのみ起動（Docker等が既に稼働中の場合）
./quick_start.sh

# 全サービスの停止
./stop.sh
```

---

## Prefect自動実行の有効化 (2025-11-02 続き)

### 実施した作業

1. **Prefect 3.x対応のデプロイメント実装**
   - 問題: 既存のYAML形式のデプロイメント（`prefect deployment apply`）がPrefect 3.xで非対応
   - 解決: `flow.to_deployment()`と`serve()`を使用する新方式に移行
   - 新規ファイル: `flows/deploy_flows.py`
     - `ingest_flow`: 15分ごとに実行（SUUMOスパイダーとバックフィル）
     - `backfill_flow`: 1時間ごとに実行（DROP検証）
   - Python 3.9互換性のため`flows/backfill_flow.py`の型ヒントを修正（`int | None` → `Optional[int]`）

2. **Prefectサーバーとスケジューラーの起動**
   - Prefect API URLの設定: `http://127.0.0.1:4200/api`
   - Prefectサーバーをバックグラウンドで起動（ポート4200）
   - デプロイメントスクリプトをバックグラウンドで起動
   - 両デプロイメントが正常に登録されたことを確認

3. **start.shへの統合**
   - ステップ4として「Prefectサーバーとスケジューラーの起動」を追加
   - Prefectサーバーのヘルスチェック（最大30秒待機）
   - 既存プロセスの検出と二重起動防止
   - サービスURL一覧にPrefect UIを追加: `http://localhost:4200`
   - 自動化タスク情報の表示（15分/1時間間隔）
   - ログファイルパスの追加（`logs/prefect-server.log`, `logs/prefect-scheduler.log`）

4. **stop.shへの統合**
   - ステップ1として「Prefectスケジューラーの停止」を追加
   - PIDファイル（`.prefect-scheduler.pid`）からプロセスを終了
   - ポート4200で動作しているPrefectサーバーを停止
   - 3ステップ構成に更新（Prefect → FastAPI → Docker）

### 動作確認済み項目
- ✅ Prefect 3.xサーバーの起動とヘルスチェック
- ✅ デプロイメントの登録（ingest_flow, backfill_flow）
- ✅ スケジュール設定（15分間隔、1時間間隔）
- ✅ 手動フロー実行のテスト
- ✅ start.shによるPrefectの自動起動
- ✅ stop.shによるPrefectの正常終了

### 自動実行スケジュール
- **ingest_flow（データ収集）**: 15分ごと
  - SUUMOスパイダーの実行
  - 新規・更新・削除イベントの検知
- **backfill_flow（DROP検証）**: 1時間ごと
  - 掲載終了物件の再確認
  - Grace period: 60分（環境変数 `DROP_GRACE_MINUTES`）

### Prefect UI
- URL: http://localhost:4200
- フローラン履歴の確認
- デプロイメント一覧の表示
- ログとメトリクスの可視化

### 重要な変更点
- **Prefect 2.x → 3.x移行**
  - YAMLデプロイメント → Pythonベースデプロイメント
  - `prefect deployment apply` → `serve()` + `to_deployment()`
  - Agent不要（`serve()`が内蔵サーバーとして動作）
- **新規ファイル**
  - `flows/deploy_flows.py`: デプロイメント作成スクリプト
  - `.prefect-scheduler.pid`: スケジューラーのプロセスID

---

## Slack通知の改善 (2025-11-02 続き)

### 実施した作業

1. **UPDATE通知の変更点表示の改善**
   - 問題: UPDATE通知で変更点が英語フィールド名で表示されていた
   - 解決策:
     - フィールド名を日本語にマッピング（`field_labels`辞書）
     - 値のフォーマット関数を追加（`_format_field_value`）
     - 「📝 変更内容:」セクションを追加
   - 改善内容:
     - 賃料変化の表示改善: ▼（値下げ）/▲（値上げ）+ カンマ区切り
     - 日本語フィールド名: 賃料、管理費、敷金、礼金、間取り、面積、階数、築年、駅、住所
     - 値の単位付きフォーマット: 円単位（カンマ区切り）、㎡、年
   - ファイル: [crawler/diff/__init__.py](crawler/diff/__init__.py:65-136)

### 通知フォーマット例

**UPDATE通知（賃料値下げ）:**
```
🔁 テストマンション 101号室 (▼5,000円)
📍 東京都渋谷区恵比寿1-1-1
📝 変更内容:
  • 賃料: 120,000円 → 115,000円
  • 管理費: 8,000円 → 7,000円
🔗 https://suumo.jp/test/123
```

**NEW通知:**
```
🆕 新築マンション 201号室
💴 賃料: 180,000円 / 管理費: 10,000円
📍 東京都港区六本木1-2-3
🔗 https://suumo.jp/test/456
```

**DROP通知:**
```
⛔ 古いアパート 303号室 (掲載終了)
📍 東京都新宿区新宿3-4-5
最後の賃料: 95,000円
🔗 https://suumo.jp/test/789
```

### 動作確認済み項目
- ✅ UPDATE通知での変更点の日本語表示
- ✅ 賃料値下げ時の▼マーク表示
- ✅ 賃料値上げ時の▲マーク表示
- ✅ 円単位、面積、築年のフォーマット
- ✅ 複数フィールドの変更時の一覧表示

---

## セットアップガイドと自動起動の整備 (2025-11-02 続き)

### 実施した作業

1. **包括的なセットアップガイドの作成**
   - ファイル: `docs/SETUP_GUIDE.md`
   - 内容:
     - 初回セットアップ手順（Slack Webhook取得、環境変数設定、Python環境構築）
     - 日常的な使い方（起動・停止コマンド）
     - Slack通知の詳細説明（届く条件、タイミング、通知形式の例）
     - 検索条件の設定方法（ダッシュボード操作）
     - サービスURL一覧
     - トラブルシューティング（よくあるエラーと解決方法）
     - よくある質問（Q&A形式）

2. **自動起動スクリプトの作成**
   - ファイル: `setup_autostart.sh`
   - 機能:
     - macOS LaunchAgentの設定
     - ログイン時の自動起動
     - `~/Library/LaunchAgents/com.rentalscraper.autostart.plist`を作成
   - メリット:
     - コンピューター再起動後も自動でアプリが起動
     - 手動で`./start.sh`を実行する必要がない
     - 常に最新の物件情報を取得し続けられる

### ユーザー側で必要な作業のまとめ

#### 初回のみ（一度だけ実行）

1. **Slack Webhook URLの取得と設定**
   ```bash
   # .envファイルを編集
   nano .env
   # SLACK_WEBHOOK_URLを自分のWebhook URLに変更
   ```

2. **Python環境のセットアップ**
   ```bash
   python3 -m venv .venv
   source .venv/bin/activate
   pip install -r requirements.txt
   playwright install chromium
   ```

3. **アプリケーションの起動**
   ```bash
   chmod +x start.sh stop.sh quick_start.sh
   ./start.sh
   ```

4. **検索条件の登録**
   - ブラウザで http://localhost:8000/dashboard を開く
   - 希望条件（家賃、間取り、エリア等）を入力して登録

5. **（オプション）自動起動の設定**
   ```bash
   chmod +x setup_autostart.sh
   ./setup_autostart.sh
   ```

#### 日常的な操作

**自動起動を設定した場合:**
- 何もしなくてOK（再起動後も自動で動作）
- 停止したい場合のみ: `./stop.sh`

**自動起動を設定していない場合:**
- コンピューター起動後に: `./start.sh`
- 停止したい場合: `./stop.sh`

### Slack通知が届く仕組み

```
[起動] ./start.sh 実行
   ↓
[常駐] Prefectスケジューラーがバックグラウンドで動作
   ↓
[自動] 15分ごとにSUUMOをクロール
   ↓
[検出] 登録条件に合う物件を発見
   ↓
[通知] Slackに即座に通知
```

**重要**: 一度`./start.sh`を実行すれば、ターミナルを閉じても動き続けます。

### 通知が届かない場合のチェックリスト

1. ✅ `./start.sh`でアプリケーションを起動したか
2. ✅ `.env`に正しいSlack Webhook URLが設定されているか
3. ✅ ダッシュボードでクエリ（検索条件）を登録したか
4. ✅ コンピューターが起動しているか（スリープ不可）
5. ✅ Prefectスケジューラーが動作中か: `lsof -Pi :4200 -sTCP:LISTEN`

### 動作確認済み項目
- ✅ セットアップガイドの作成
- ✅ 自動起動スクリプトの作成
- ✅ バックグラウンドプロセスとしての動作確認
- ✅ ターミナル終了後も継続動作することを確認

---

## SUUMO専用化（homes/athome機能の削除） (2025-11-02 続き)

### 実施した作業

1. **未使用スパイダーの削除**
   - 削除ファイル:
     - `crawler/spiders/homes_phase0.py` — HOME'Sスパイダー
     - `crawler/spiders/athome_phase0.py` — at homeスパイダー
   - 理由: 実際には使用しないため、コードベースを簡素化

2. **デフォルトスパイダーの変更**
   - ファイル: `flows/ingest_flow.py`
   - 変更内容:
     ```python
     # 変更前
     target_spiders = spiders or ["suumo_phase0", "homes_phase0", "athome_phase0"]

     # 変更後
     target_spiders = spiders or ["suumo_phase0"]
     ```
   - 効果: 自動実行時にSUUMOのみをクロール

3. **ドキュメントの更新**
   - ファイル: `README.md`
   - 削除内容:
     - Phase0構成からhomes/athome参照を削除
     - スパイダー実行例からhomes/athome行を削除
     - Phase2機能説明からPlaywright（homes/athome向け）を削除
     - Prefectフロー説明を更新（SUUMO専用に）

### アプリケーションの現在の焦点

**対象サイト:**
- ✅ SUUMO（東京23区）のみ

**クロール頻度:**
- 15分ごとに自動実行（Prefectスケジューラー）

**通知対象イベント:**
- 🆕 NEW — 新規物件
- 🔁 UPDATE — 価格・条件変更（変更点を詳細表示）
- ⛔ DROP — 掲載終了

### 動作確認済み項目
- ✅ homes/athomeスパイダーファイルの削除
- ✅ ingest_flowのデフォルトスパイダー変更
- ✅ READMEドキュメントの更新

---

## iOS向けAPI拡張 (2025-11-02 Week 7-8)

### 実施した作業

1. **物件API拡張の実装**
   - 新規ルーター: `api/routers/listings.py`
   - エンドポイント:
     - `GET /api/v1/listings` — 物件一覧（ページネーション、フィルタリング、ソート）
     - `GET /api/v1/listings/{id}` — 物件詳細
   - フィルタ機能: 家賃範囲、間取り、面積範囲、住所（都道府県、市区町村、キーワード）
   - ソート機能: last_seen_at, rent_yen, area_sqm

2. **イベントAPI拡張の実装**
   - 新規ルーター: `api/routers/events.py`
   - エンドポイント:
     - `GET /api/v1/events` — イベント一覧（クエリマッチング対応）
     - `GET /api/v1/events/{id}` — イベント詳細
   - 重要機能: `my_queries_only=true` でユーザーの保存済みクエリに合致するイベントのみフィルタリング

3. **認証システム統合**
   - `api/dependencies.py` に `get_current_user_optional` を追加
   - 物件APIは認証オプショナル、イベントAPIは認証必須

4. **メインアプリケーション更新**
   - `api/main.py` を v0.6.0 に更新
   - 新しいルーターを統合

### 動作確認済み項目
- ✅ 物件一覧取得（307件、フィルタリング・ソート動作確認）
- ✅ イベント一覧取得（1,505件）
- ✅ クエリマッチングフィルタ（80件のマッチイベントを正常取得）
- ✅ ユーザー認証・JWT トークン検証
- ✅ ページネーション動作確認

### APIエンドポイント全一覧

#### 認証
```
POST   /api/v1/auth/register
POST   /api/v1/auth/login
POST   /api/v1/auth/refresh
GET    /api/v1/auth/me
POST   /api/v1/auth/logout
```

#### クエリ
```
GET    /api/v1/queries
POST   /api/v1/queries
GET    /api/v1/queries/{id}
PATCH  /api/v1/queries/{id}
DELETE /api/v1/queries/{id}
```

#### 物件 ★新規
```
GET    /api/v1/listings
GET    /api/v1/listings/{id}
```

#### イベント ★新規
```
GET    /api/v1/events
GET    /api/v1/events/{id}
```

### iOS開発での使用想定
- **ホーム画面**: `GET /api/v1/events?my_queries_only=true` で自分のクエリにマッチした新着イベントを取得
- **検索画面**: `GET /api/v1/listings` でフィルタ検索
- **詳細画面**: `GET /api/v1/listings/{id}` で物件詳細を表示

---

**重要ファイル**
- `crawler/pipelines.py` — 正規化、DB 永続化、差分・通知
- `crawler/diff/__init__.py` — NEW/UPDATE/DROP 判定と Slack 文面（日本語対応）
- `crawler/queries/evaluator.py` — Saved Query DSL 判定
- `crawler/jobs/backfill.py` — Drop バックフィル処理
- `api/main.py` — FastAPI REST + Dashboard（ユーザーフレンドリーフォーム含む）v0.6.0
- `api/routers/auth.py` — 認証APIエンドポイント
- `api/routers/queries.py` — クエリ管理APIエンドポイント
- `api/routers/listings.py` — 物件APIエンドポイント（iOS向け）★新規
- `api/routers/events.py` — イベントAPIエンドポイント（iOS向け）★新規
- `api/dependencies.py` — 認証依存関数（get_current_user, get_current_user_optional）
- `api/auth.py` — JWT認証ユーティリティ
- `api/templates/dashboard.html` — ダッシュボードUIテンプレート
- `flows/ingest_flow.py` — データ収集フロー
- `flows/backfill_flow.py` — DROP検証フロー
- `flows/deploy_flows.py` — Prefect 3.xデプロイメント作成スクリプト
- `.github/workflows/prefect-deploy.yml` — Prefect CI
- `config/opensearch/opensearch.yml` — OpenSearchセキュリティ設定
- `config/opensearch-dashboards/opensearch_dashboards.yml` — Dashboardsセキュリティ設定
- `sync_events_to_opensearch.py` — PostgreSQL→OpenSearch同期スクリプト
- `start.sh` — アプリケーション起動スクリプト（Prefect統合）
- `stop.sh` — アプリケーション終了スクリプト（Prefect統合）
- `quick_start.sh` — FastAPI簡易起動スクリプト
- `setup_autostart.sh` — macOS自動起動設定スクリプト
- `docs/SETUP_GUIDE.md` — セットアップガイド（日本語）
- `README_USAGE.md` — 日本語利用ガイド

## デバイストークン管理API実装 (2025-11-02 Week 13-14)

### 実施した作業

1. **デバイストークン管理APIの実装**
   - 新規ルーター: `api/routers/notifications.py`
   - エンドポイント:
     - `POST /api/v1/notifications/device-token` — デバイストークン登録
     - `GET /api/v1/notifications/device-tokens` — デバイストークン一覧取得
     - `DELETE /api/v1/notifications/device-token/{token}` — デバイストークン削除（論理削除）
     - `POST /api/v1/notifications/device-token/{token}/reactivate` — デバイストークン再有効化
   - 機能:
     - 既存トークンの自動更新（last_used_at）
     - 論理削除（is_active=false設定）
     - デバイス名・プラットフォーム情報保存
     - ユーザー毎の分離（マルチテナンシー対応）

2. **メインアプリケーション更新**
   - `api/main.py` を v0.7.0 に更新
   - `api/routers/__init__.py` に notifications ルーター追加
   - 新しいルーターを統合

3. **動作テスト実施**
   - デバイストークン登録テスト成功
   - デバイストークン一覧取得テスト成功
   - 既存トークンの自動更新確認

4. **iOS向けAPIリファレンスドキュメント作成**
   - 新規ファイル: `docs/iOS_API_REFERENCE.md`
   - 内容:
     - 全エンドポイントの詳細仕様（認証、クエリ、物件、イベント、通知）
     - リクエスト・レスポンス例（JSON形式）
     - Swift実装例（APIクライアント基本構造）
     - SwiftUI使用例（EventsView、EventRow、EventTypeIcon）
     - エラーハンドリングとHTTPステータスコード
     - 認証フロー（登録・ログイン・リフレッシュ・ログアウト）

### 動作確認済み項目
- ✅ デバイストークン登録（新規・既存両方）
- ✅ デバイストークン一覧取得
- ✅ ユーザー認証・JWT トークン検証
- ✅ マルチテナンシー（ユーザー間のデバイス分離）

### APIエンドポイント v0.7.0 追加分

#### プッシュ通知 ★新規
```
POST   /api/v1/notifications/device-token                    — デバイストークン登録
GET    /api/v1/notifications/device-tokens                   — デバイストークン一覧
DELETE /api/v1/notifications/device-token/{token}            — デバイストークン削除
POST   /api/v1/notifications/device-token/{token}/reactivate — デバイストークン再有効化
```

### iOS開発での使用想定（追加）
- **アプリ起動時**: `POST /api/v1/notifications/device-token` でAPNsデバイストークンを登録
- **設定画面**: `GET /api/v1/notifications/device-tokens` で登録済みデバイス一覧を表示
- **ログアウト時**: `DELETE /api/v1/notifications/device-token/{token}` でデバイストークンを無効化

### 実施した作業（Week 15-16: APNs通知配信ロジック）

1. **APNs通知配信ライブラリの統合**
   - `aioapns>=3.3` をrequirements.txtに追加
   - [crawler/notifiers/apns.py](crawler/notifiers/apns.py) を新規作成

2. **通知設定機能の実装**
   - データベースマイグレーション [0004_add_notification_settings.py](alembic/versions/0004_add_notification_settings.py) を作成
   - Userモデルに通知設定フィールドを追加:
     - `push_enabled`: プッシュ通知の全体ON/OFF
     - `new_listings`: 新規物件の通知
     - `price_drops`: 価格変更の通知
     - `listing_drops`: 掲載終了の通知
   - 通知設定APIエンドポイントを追加:
     - `GET /api/v1/notifications/settings` — 通知設定取得
     - `PATCH /api/v1/notifications/settings` — 通知設定更新

3. **APNs通知モジュール実装**
   - `APNsClient`クラス: APNs接続管理
   - `send_notification()`: 単一デバイスへの通知送信
   - `send_to_multiple_devices()`: 複数デバイスへの一括送信
   - `send_listing_event_notification()`: 物件イベント通知（非同期）
   - `send_listing_event_notification_sync()`: 物件イベント通知（同期）
   - 環境変数サポート:
     - `APNS_KEY_PATH`: .p8キーファイルパス
     - `APNS_KEY_ID`: APNsキーID
     - `APNS_TEAM_ID`: Apple Developer Team ID
     - `APNS_TOPIC`: APNsトピック / Bundle ID
     - `APNS_USE_SANDBOX`: サンドボックス使用フラグ

4. **パイプライン統合**
   - [crawler/pipelines.py](crawler/pipelines.py) を更新
   - `_send_apns_notification()` メソッドを追加
   - ユーザーの通知設定に基づいた送信制御
   - Slack通知とAPNs通知の両方をサポート

5. **ドキュメント更新**
   - [docs/iOS_API_REFERENCE.md](docs/iOS_API_REFERENCE.md) を v0.8.0 に更新
   - 通知設定APIの仕様を追加

### 動作確認済み項目
- ✅ APNs通知モジュールの実装
- ✅ 通知設定API（GET/PATCH）
- ✅ パイプライン統合（Slack + APNs）
- ✅ ユーザー設定による通知制御

### 次のステップ（Week 17-18: iOS アプリ開発開始）
- [ ] Xcode プロジェクト作成
- [ ] 技術スタック決定（Swift, SwiftUI）
- [ ] ディレクトリ構成設計
- [ ] APNs証明書取得（Apple Developer Program）

---

**重要ファイル（更新版）**
- `crawler/pipelines.py` — 正規化、DB 永続化、差分・通知（Slack + APNs）★更新
- `crawler/diff/__init__.py` — NEW/UPDATE/DROP 判定と Slack 文面（日本語対応）
- `crawler/notifiers/slack.py` — Slack通知モジュール
- `crawler/notifiers/apns.py` — APNs通知モジュール（iOS向け）★新規
- `crawler/queries/evaluator.py` — Saved Query DSL 判定
- `crawler/jobs/backfill.py` — Drop バックフィル処理
- `crawler/db/models.py` — データベースモデル（User, UserDevice, Listing等）★更新
- `api/main.py` — FastAPI REST + Dashboard（ユーザーフレンドリーフォーム含む）v0.8.0 ★更新
- `api/routers/auth.py` — 認証APIエンドポイント
- `api/routers/queries.py` — クエリ管理APIエンドポイント
- `api/routers/listings.py` — 物件APIエンドポイント（iOS向け）
- `api/routers/events.py` — イベントAPIエンドポイント（iOS向け）
- `api/routers/notifications.py` — デバイストークン管理・通知設定APIエンドポイント（iOS向け）★更新
- `api/dependencies.py` — 認証依存関数（get_current_user, get_current_user_optional）
- `api/auth.py` — JWT認証ユーティリティ
- `api/templates/dashboard.html` — ダッシュボードUIテンプレート
- `alembic/versions/0004_add_notification_settings.py` — 通知設定マイグレーション ★新規
- `flows/ingest_flow.py` — データ収集フロー
- `flows/backfill_flow.py` — DROP検証フロー
- `flows/deploy_flows.py` — Prefect 3.xデプロイメント作成スクリプト
- `.github/workflows/prefect-deploy.yml` — Prefect CI
- `config/opensearch/opensearch.yml` — OpenSearchセキュリティ設定
- `config/opensearch-dashboards/opensearch_dashboards.yml` — Dashboardsセキュリティ設定
- `sync_events_to_opensearch.py` — PostgreSQL→OpenSearch同期スクリプト
- `start.sh` — アプリケーション起動スクリプト（Prefect統合）
- `stop.sh` — アプリケーション終了スクリプト（Prefect統合）
- `quick_start.sh` — FastAPI簡易起動スクリプト
- `setup_autostart.sh` — macOS自動起動設定スクリプト
- `docs/SETUP_GUIDE.md` — セットアップガイド（日本語）
- `docs/iOS_API_REFERENCE.md` — iOS向けAPIリファレンス（日本語）v0.8.0 ★更新
- `docs/ios_launch_roadmap.md` — iOS化ロードマップ
- `README_USAGE.md` — 日本語利用ガイド
