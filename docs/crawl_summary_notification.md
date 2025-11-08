# クローリング結果サマリー通知機能

## 概要

クローリング実行後に、収集結果の詳細なサマリーを別のSlackチャンネルに通知する機能です。

## 通知内容

サマリー通知には以下の情報が含まれます：

- **実行時間**: クローリングにかかった時間
- **ページ数**: クロールしたページ数
- **スクレイプ件数**: 取得した物件の総数

### ステータス別内訳
- **NEW**: 新規に発見された物件
- **UPDATE**: 既存物件の更新（価格変更など）
- **DROP**: 掲載終了した物件
- **重複スキップ**: 既に存在していた物件（変更なし）

### HTTP ステータス
- **200 OK**: 正常にアクセスできたページ
- **403 Forbidden**: アクセス拒否されたページ
- **404 Not Found**: 見つからなかったページ

## 設定方法

### 環境変数

#### SLACK_SUMMARY_WEBHOOK (推奨)
サマリー通知専用のSlack Webhook URL。
エラー通知とは別のチャンネルに送信したい場合に設定します。

```bash
export SLACK_SUMMARY_WEBHOOK="https://hooks.slack.com/services/YOUR/SUMMARY/WEBHOOK"
```

#### SLACK_WEBHOOK_URL (フォールバック)
`SLACK_SUMMARY_WEBHOOK`が設定されていない場合、このWebhookが使用されます。

```bash
export SLACK_WEBHOOK_URL="https://hooks.slack.com/services/YOUR/MAIN/WEBHOOK"
```

#### ENABLE_CRAWL_SUMMARY (オプション)
サマリー通知の有効/無効を制御します。デフォルトは`True`（有効）。

```bash
export ENABLE_CRAWL_SUMMARY=true  # 有効
export ENABLE_CRAWL_SUMMARY=false # 無効
```

## 使用例

### 1. エラー通知とサマリー通知を別チャンネルに送信

```bash
# エラー通知用（#alerts チャンネル）
export SLACK_ALERT_WEBHOOK="https://hooks.slack.com/services/XXX/ALERTS/YYY"

# サマリー通知用（#crawl-reports チャンネル）
export SLACK_SUMMARY_WEBHOOK="https://hooks.slack.com/services/XXX/REPORTS/ZZZ"

# クローラー実行
scrapy crawl suumo_phase0
```

### 2. 同じチャンネルに両方送信

```bash
# 両方に同じWebhookを使用
export SLACK_WEBHOOK_URL="https://hooks.slack.com/services/XXX/MAIN/YYY"

# クローラー実行
scrapy crawl suumo_phase0
```

### 3. サマリー通知のみ無効化

```bash
export SLACK_WEBHOOK_URL="https://hooks.slack.com/services/XXX/MAIN/YYY"
export ENABLE_CRAWL_SUMMARY=false

# エラー通知のみ送信される
scrapy crawl suumo_phase0
```

## 通知例

```
📊 **クローリング完了レポート** - suumo_phase0

🕐 **実行時間**: 18分34秒
📄 **ページ数**: 253ページ
📦 **スクレイプ**: 241件

**📈 ステータス別内訳:**
• 🆕 NEW: 45件（新規物件）
• 🔄 UPDATE: 12件（更新）
• 📉 DROP: 3件（掲載終了）
• ⏭️ 重複スキップ: 181件

**🌐 HTTP ステータス:**
• ✅ 200 OK: 253件
• 🚫 403 Forbidden: 0件
• ❌ 404 Not Found: 0件

**終了理由**: finished
**実行時刻**: 2025-11-03 12:30:00 UTC
```

## 実装詳細

### 関連ファイル

- **Extension**: `crawler/extensions/crawl_summary.py`
  - Scrapyのシグナルを使用してクローラー終了時に実行
  - Spider統計から情報を収集してフォーマット

- **Pipeline**: `crawler/pipelines.py`
  - DatabasePipelineでイベントタイプ（NEW/UPDATE/DROP）をカウント
  - Spider統計に`event/NEW`, `event/UPDATE`, `event/DROP`を記録

- **Settings**: `crawler/settings.py`
  - ExtensionをScrapyに登録

### イベントカウントの仕組み

DatabasePipelineでDiffEngineを使用して物件の変更を検出します：

1. **NEW**: データベースに存在しない新規物件
2. **UPDATE**: 既存物件の情報が変更された場合（家賃、管理費など）
3. **DROP**: 掲載終了検出機能で検出（`DROP_GRACE_MINUTES`設定に依存）
4. **重複**: スクレイプされたが変更がなかった物件（total - new - update）

## トラブルシューティング

### 通知が届かない

1. Webhook URLが正しく設定されているか確認：
```bash
echo $SLACK_SUMMARY_WEBHOOK
```

2. 通知が有効になっているか確認：
```bash
echo $ENABLE_CRAWL_SUMMARY
```

3. クローラーログでエラーを確認：
```bash
tail -100 logs/prefect-scheduler.log | grep -i "crawl_summary"
```

### イベント数が0になる

- **NEW/UPDATE/DROPが全て0**: DatabasePipelineが無効化されている可能性
  - `DATABASE_URL`環境変数が設定されているか確認

- **重複スキップが多い**: 正常です
  - 既存データとの重複チェックが正しく機能しています

## 関連ドキュメント

- [アラート通知](alerts.md) - エラー通知の設定
- [Slackインテグレーション](../crawler/notifiers/slack.py) - Slack通知の実装
- [データベースパイプライン](../crawler/pipelines.py) - イベント検出ロジック
