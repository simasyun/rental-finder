# データフロートラッキングシステム

データが2つのサイト（Home's、SUUMO）から取得され、通知配信されるまでの全過程を追跡するシステムです。

## 概要

このシステムは、以下のデータの流れを可視化します：

```
1. リストページスクレイピング
   ↓
2. 詳細ページスクレイピング（公開日/更新日取得）
   ↓
3. データベース照会（既存物件確認）
   ↓
4. Diff検出（NEW/UPDATE判定）
   ↓
5. イベント作成
   ↓
6. 通知配信（Slack/APNs）
```

## セットアップ

### デバッグモードの有効化

トラッキングを有効にするには、環境変数を設定します：

```bash
export CRAWLER_DEBUG=true
```

`.env`ファイルに追加することもできます：

```bash
echo "CRAWLER_DEBUG=true" >> .env
```

### ログ保存先

トラッキングログは以下のディレクトリに保存されます：

```
logs/tracking/
  ├── homes_phase0_20251103_160000.jsonl
  ├── suumo_phase0_20251103_160500.jsonl
  └── ...
```

## トラッキングされるステージ

各物件は以下のステージを通過します：

### 1. pipeline_received
- **タイミング**: Pipelineがスパイダーからアイテムを受信
- **記録内容**:
  - 公開日/更新日の有無
  - 基本的な物件情報

### 2. db_lookup_found / db_lookup_new
- **タイミング**: データベース照会完了
- **記録内容**:
  - 既存物件の場合: 既存ID、最終確認日時
  - 新規物件の場合: 新規フラグ

### 3. diff_detected
- **タイミング**: DiffEngineによる差分検出完了
- **記録内容**:
  - イベントタイプ (NEW/UPDATE/None)
  - 変更されたフィールド
  - スキップされた理由（日付フィルタなど）

### 4. event_created
- **タイミング**: データベースにイベントが作成された時
- **記録内容**:
  - イベントタイプ
  - 差分データ

### 5. notification_queued
- **タイミング**: 通知がキューに追加された時
- **記録内容**:
  - 通知タイプ (slack/apns)
  - マッチしたクエリ情報

### 6. notification_sent
- **タイミング**: APNs通知が送信された時（Slackは_dispatch_notificationsで一括送信）
- **記録内容**:
  - 通知タイプ
  - ユーザーID

## データフロー解析ツールの使い方

### 基本的な使い方

最新のログを解析：

```bash
python tools/analyze_dataflow.py --latest
```

特定のログファイルを解析：

```bash
python tools/analyze_dataflow.py logs/tracking/homes_phase0_20251103_160000.jsonl
```

### 詳細表示

メタデータとデータスナップショットを含む詳細表示：

```bash
python tools/analyze_dataflow.py --latest --detailed
```

### 特定の物件を追跡

trace_idの一部を指定して特定の物件のみ表示：

```bash
python tools/analyze_dataflow.py --latest --trace-id abc123
```

### 表示件数の制限

デフォルトでは最初の10件のみ表示されます。変更するには：

```bash
python tools/analyze_dataflow.py --latest --limit=50
```

全て表示：

```bash
python tools/analyze_dataflow.py --latest --limit=9999
```

## 出力例

```
================================================================================
TRACKING LOG SUMMARY
================================================================================
Total Listings Tracked: 45
Total Records: 180

Event Distribution:
  NEW: 12
  UPDATE: 5
  Skipped (no event): 28

Notifications Sent: 8 / 17 events
================================================================================

Showing 10 of 45 traces:

================================================================================
Trace ID: a1b2c3d4-e5f6-7890-abcd-ef1234567890
Source: homes:12345
URL: https://www.homes.co.jp/chintai/room/12345
Spider: homes_phase0
--------------------------------------------------------------------------------

Data Flow Timeline:
  1. [16:00:01] pipeline_received (has_published_date)
  2. [16:00:01] db_lookup_new (is_new_listing)
  3. [16:00:01] diff_detected (event=NEW)
  4. [16:00:01] event_created (event=NEW)
  5. [16:00:01] notification_queued (type=slack)

Summary:
  Event Type: NEW
  Notifications: slack
```

## 問題のデバッグ

### 新着物件が通知されない

1. ログを確認してどのステージでスキップされたかを確認：

```bash
python tools/analyze_dataflow.py --latest --detailed
```

2. `diff_detected`ステージで`skipped_reason: date_filter`が記録されている場合、公開日が本日でないため

3. `pipeline_received`で`has_published_date: false`の場合、スクレイピングに問題がある可能性

### 重複通知が発生する

1. 同じ物件の`trace_id`で複数の`event_created`がないか確認

2. `db_lookup_found`ステージで既存物件として認識されているか確認

### データの変化を追跡

`--detailed`オプションで`data_snapshot`を確認：

```bash
python tools/analyze_dataflow.py --latest --detailed --trace-id [trace_id]
```

## ログファイルの管理

### ログのローテーション

ログファイルは実行ごとに作成されます。古いログを削除するには：

```bash
# 30日より古いログを削除
find logs/tracking -name "*.jsonl" -mtime +30 -delete
```

### ログのアーカイブ

重要なログはアーカイブして保存：

```bash
mkdir -p logs/tracking/archive
mv logs/tracking/*.jsonl logs/tracking/archive/
```

## パフォーマンスへの影響

- **デバッグモード無効時**: トラッキングは完全に無効化され、パフォーマンスへの影響はゼロ
- **デバッグモード有効時**:
  - 各物件につき約6-8回のログ書き込み
  - JSON出力のオーバーヘッドあり
  - 大量の物件（1000件以上）の場合、若干の遅延が発生する可能性

**推奨**: 本番環境ではデバッグモードを無効化し、必要な時のみ有効化してください。

## トラッキングデータの活用

### 統計分析

ログファイルはJSON Lines形式なので、`jq`などで簡単に分析できます：

```bash
# NEWイベントの数をカウント
cat logs/tracking/*.jsonl | jq 'select(.stage=="event_created") | select(.metadata.event_type=="NEW")' | wc -l

# 通知が送信された物件の割合
cat logs/tracking/*.jsonl | jq 'select(.stage=="notification_queued")' | wc -l
```

### カスタム分析

Pythonでログを読み込んで独自の分析を行うことも可能：

```python
import json

with open("logs/tracking/homes_phase0_20251103_160000.jsonl") as f:
    records = [json.loads(line) for line in f]

# 公開日がない物件の割合
received = [r for r in records if r["stage"] == "pipeline_received"]
without_date = [r for r in received if not r["metadata"].get("has_published_date")]
print(f"公開日なし: {len(without_date) / len(received) * 100:.1f}%")
```

## トラブルシューティング

### ログが作成されない

1. 環境変数が設定されているか確認：
   ```bash
   echo $CRAWLER_DEBUG
   ```

2. ログディレクトリの権限を確認：
   ```bash
   ls -la logs/tracking/
   ```

### ログが途中で切れる

1. エラーが発生していないか確認：
   ```bash
   tail -f logs/crawler.log
   ```

2. ディスク容量を確認：
   ```bash
   df -h
   ```

## まとめ

データフロートラッキングシステムを使用することで：

- データの変換過程を完全に可視化
- 問題の早期発見と修正
- システムの動作理解を深める
- パフォーマンスのボトルネックを特定

デバッグや開発時には`CRAWLER_DEBUG=true`、本番環境では`false`に設定することを推奨します。
