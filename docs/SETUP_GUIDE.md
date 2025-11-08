# 賃貸物件スクレイパー - セットアップガイド

このガイドでは、アプリケーションを自動で動かし、Slack通知を受け取るための手順を説明します。

## 📋 前提条件

- macOS（このガイドはmacOS向けです）
- Docker Desktopがインストール済み
- Python 3.9以上がインストール済み

## 🚀 初回セットアップ（一度だけ）

### 1. Slack Webhook URLの取得

1. Slackワークスペースにログイン
2. https://api.slack.com/apps にアクセス
3. 「Create New App」→「From scratch」を選択
4. App名とワークスペースを選択
5. 「Incoming Webhooks」を有効化
6. 「Add New Webhook to Workspace」をクリック
7. 通知を送信したいチャンネルを選択
8. 表示されたWebhook URL（`https://hooks.slack.com/services/...`）をコピー

### 2. 環境変数ファイルの設定

プロジェクトディレクトリで`.env`ファイルを編集：

```bash
# .envファイルを開く
nano .env
```

`SLACK_WEBHOOK_URL`の行を以下のように変更：

```
SLACK_WEBHOOK_URL=https://hooks.slack.com/services/あなたのWebhook URL
```

**Ctrl+O**で保存、**Ctrl+X**で終了

### 3. Python仮想環境のセットアップ

```bash
# 仮想環境の作成
python3 -m venv .venv

# 仮想環境の有効化
source .venv/bin/activate

# 依存パッケージのインストール
pip install -r requirements.txt

# Playwrightブラウザのインストール
playwright install chromium
```

### 4. データベースの初期化

```bash
# 起動スクリプトを実行可能にする
chmod +x start.sh stop.sh quick_start.sh

# アプリケーションを起動（自動でDBマイグレーションも実行されます）
./start.sh
```

初回起動時、以下が自動で行われます：
- Dockerコンテナの起動（PostgreSQL, OpenSearch等）
- データベースマイグレーション
- Prefectサーバーの起動
- FastAPIサーバーの起動
- ブラウザでダッシュボードを開く

## 🔄 日常的な使い方

### アプリケーションの起動

```bash
./start.sh
```

**このコマンド1回だけで**、以下が自動的に開始されます：
- ✅ 15分ごとの物件データ収集
- ✅ 1時間ごとのDROP検証
- ✅ 条件に合った物件のSlack通知

### アプリケーションの停止

```bash
./stop.sh
```

すべてのサービス（Prefect、FastAPI、Docker）が停止します。

## 📬 Slack通知について

### 通知が届く条件

1. ✅ `./start.sh`でアプリケーションを起動している
2. ✅ `.env`に正しいSlack Webhook URLが設定されている
3. ✅ ダッシュボードでクエリ（検索条件）を登録している
4. ✅ コンピューターが起動している

### 通知が届くタイミング

- **15分ごと**: 自動でSUUMOをクロール
- **新規物件発見時**: すぐにSlack通知
- **物件更新時**: 変更内容とともにSlack通知
- **掲載終了時**: DROP通知

### 通知の種類

**🆕 NEW（新規物件）**
```
🆕 テストマンション 101号室
💴 賃料: 120,000円 / 管理費: 8,000円
📍 東京都渋谷区恵比寿1-1-1
🔗 https://suumo.jp/...
```

**🔁 UPDATE（更新）**
```
🔁 テストマンション 101号室 (▼5,000円)
📍 東京都渋谷区恵比寿1-1-1
📝 変更内容:
  • 賃料: 120,000円 → 115,000円
  • 管理費: 8,000円 → 7,000円
🔗 https://suumo.jp/...
```

**⛔ DROP（掲載終了）**
```
⛔ テストマンション 101号室 (掲載終了)
📍 東京都渋谷区恵比寿1-1-1
最後の賃料: 120,000円
🔗 https://suumo.jp/...
```

## 🔍 検索条件の設定

### ダッシュボードでの設定

1. ブラウザで http://localhost:8000/dashboard を開く
2. 「クエリを新規登録 (簡単フォーム)」セクションで条件を入力
3. 「登録」ボタンをクリック

### 設定できる条件

- **家賃**: 最低・最高（円）
- **間取り**: 1K, 1LDK, 2DK等（カンマ区切りで複数可）
- **面積**: 最小・最大（㎡）
- **立地**: 都道府県、市区町村、住所キーワード
- **駅**: 駅名キーワード

### 例：渋谷区で家賃15万円以下の1K/1LDK

```
名称: 渋谷エリア1K-1LDK
最高家賃: 150000
間取り: 1K, 1LDK
市区町村: 渋谷区
```

## 🖥️ サービスURL

アプリケーション起動中、以下のURLにアクセスできます：

- **ダッシュボード**: http://localhost:8000/dashboard
- **REST API**: http://localhost:8000/docs
- **Prefect UI**: http://localhost:4200
- **OpenSearch Dashboards**: http://localhost:5601

## ⚠️ 重要な注意点

### 1. ターミナルを閉じても大丈夫

`./start.sh`を実行後、ターミナルを閉じても**アプリは動き続けます**。
すべてバックグラウンドプロセスとして動作します。

### 2. コンピューターは起動したまま

**スリープや電源オフにするとアプリは停止します**。
自動収集を続けるには、コンピューターを起動したままにしてください。

### 3. 通知が来ない場合のチェックリスト

```bash
# 1. Prefectスケジューラーが動いているか確認
lsof -Pi :4200 -sTCP:LISTEN

# 2. ログを確認
tail -f logs/prefect-scheduler.log

# 3. デプロイメントを確認
source .venv/bin/activate
prefect deployment ls

# 4. 手動でテスト実行
prefect deployment run "ingest_flow/ingest-schedule"
```

### 4. 再起動時の手順

コンピューターを再起動した後は、再度起動が必要です：

```bash
cd /Users/user/Desktop/プログラミング
./start.sh
```

## 🔧 トラブルシューティング

### エラー: Docker is not running

```bash
# Docker Desktopを起動してから再実行
./start.sh
```

### エラー: Port already in use

```bash
# 既存のプロセスを停止
./stop.sh

# 再度起動
./start.sh
```

### Slack通知が届かない

1. `.env`の`SLACK_WEBHOOK_URL`が正しいか確認
2. ダッシュボードでクエリが登録されているか確認
3. 手動でスパイダーを実行してテスト：

```bash
source .venv/bin/activate
scrapy crawl suumo_phase0
```

### ログの確認

```bash
# FastAPIログ
tail -f logs/fastapi.log

# Prefectサーバーログ
tail -f logs/prefect-server.log

# Prefectスケジューラーログ
tail -f logs/prefect-scheduler.log
```

## 📚 高度な設定

### 収集頻度の変更

`flows/deploy_flows.py`を編集：

```python
# 15分 → 30分に変更
ingest_deployment = ingest_flow.to_deployment(
    name="ingest-schedule",
    interval=timedelta(minutes=30),  # ここを変更
)
```

変更後、再起動が必要：

```bash
./stop.sh
./start.sh
```

### クエリごとに異なるSlack Webhookを使う

ダッシュボードのクエリ登録フォームで、「Slack Webhook」欄に個別のWebhook URLを入力できます。
空欄の場合は`.env`のデフォルトWebhookが使用されます。

## 🎯 よくある質問

**Q: 毎日起動する必要がありますか？**
A: いいえ。一度`./start.sh`を実行すれば、再起動しない限り動き続けます。

**Q: 外出先でも通知は届きますか？**
A: はい。コンピューターが起動していれば、Slackアプリで通知を受け取れます。

**Q: 複数の条件を設定できますか？**
A: はい。ダッシュボードで複数のクエリを登録できます。それぞれに通知が送られます。

**Q: 電気代は？**
A: MacBookを常時稼働させる場合、月間約200-300円程度です（環境により異なります）。

## 📞 サポート

問題が解決しない場合は、以下の情報を添えてお問い合わせください：

1. エラーメッセージ
2. `logs/`ディレクトリ内のログファイル
3. 実行したコマンド
