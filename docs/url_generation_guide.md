# URL自動生成機能ガイド

## 概要

URL自動生成機能は、ユーザーが保存したクエリ（saved_queries）を基に、スクレイピング対象URLを自動的に生成する機能です。これにより、ユーザーの興味に合わせた動的なスクレイピング範囲設定が可能になります。

## アーキテクチャ

```
┌─────────────────┐
│  Saved Queries  │  ← ユーザーが保存した検索条件
└────────┬────────┘
         │
         ▼
┌─────────────────┐
│  URL Generator  │  ← 条件を集約してURLを生成
└────────┬────────┘
         │
         ▼
┌─────────────────┐
│ dynamic_urls.json│  ← 生成されたURLをファイルに保存
└────────┬────────┘
         │
         ▼
┌─────────────────┐
│  Scrapy Spider  │  ← 動的URLを読み込んでスクレイピング
└─────────────────┘
```

## 主要コンポーネント

### 1. URLGenerator (`crawler/url_generator.py`)

クエリ条件を集約し、URLを生成するメインクラス。

**主な機能:**
- `get_active_queries()`: アクティブなクエリをDBから取得
- `aggregate_conditions()`: 複数のクエリから条件を集約
- `generate_suumo_urls()`: SUUMO検索URLを生成
- `generate_homes_urls()`: HOME'S検索URLを生成
- `generate_urls()`: すべてのソースのURLを生成

### 2. Update URLsジョブ (`crawler/jobs/update_urls.py`)

URLを生成してファイルに保存するジョブ。

**実行方法:**
```bash
export DATABASE_URL="postgresql+psycopg://rentadmin:changeme@localhost:5432/rentals"
python3 -m crawler.jobs.update_urls
```

**出力:**
- ファイル: `data/dynamic_urls.json`（デフォルト）
- 環境変数 `DYNAMIC_URLS_PATH` で変更可能

### 3. BasePhase0Spider (`crawler/spiders/base.py`)

動的URLを読み込むように拡張されたスパイダーベースクラス。

**動作フロー:**
1. `data/dynamic_urls.json` から動的URLを読み込み
2. ファイルがない、または空の場合は `settings.py` のデフォルトURLを使用
3. それもない場合は `start_urls` を使用

## 使用方法

### 基本的なワークフロー

1. **ユーザーがクエリを保存**
   ```python
   # APIまたはDBに直接クエリを保存
   query = SavedQuery(
       user_id=user.id,
       name="渋谷・目黒検索",
       source="suumo",
       active=True,
       conditions={
           "area": ["shibuya", "meguro"],
           "rent": {"gte": 100000, "lte": 200000}
       }
   )
   ```

2. **URLを生成**
   ```bash
   python3 -m crawler.jobs.update_urls
   ```

   出力例:
   ```json
   {
     "suumo": [
       "https://suumo.jp/chintai/tokyo/sc_shibuya/?cb=10.0&ct=20.0&pc=30",
       "https://suumo.jp/chintai/tokyo/sc_meguro/?cb=10.0&ct=20.0&pc=30"
     ],
     "homes": [
       "https://www.homes.co.jp/chintai/tokyo/shibuya-city/list/",
       "https://www.homes.co.jp/chintai/tokyo/meguro-city/list/"
     ]
   }
   ```

3. **スクレイピング実行**
   ```bash
   export DYNAMIC_URLS_PATH="data/dynamic_urls.json"
   scrapy crawl suumo_phase0
   ```

### クエリ条件の集約ロジック

複数のユーザーのクエリがどのように集約されるか:

**例:**
```
ユーザー1: 渋谷区、目黒区、10万円-20万円
ユーザー2: 世田谷区、目黒区、5万円-19万円

↓ 集約

生成URL: 渋谷区・目黒区・世田谷区、5万円-20万円
```

**集約ルール:**
- **エリア**: 和集合（すべてのエリアをカバー）
- **価格帯**: 最小値と最大値を統合
- **間取り**: 和集合（すべての間取りをカバー）

## 環境変数

| 変数名 | デフォルト値 | 説明 |
|--------|-------------|------|
| `DATABASE_URL` | - | PostgreSQL接続URL（必須） |
| `DYNAMIC_URLS_PATH` | `data/dynamic_urls.json` | 動的URLファイルのパス |

## テスト

### 単体テスト

```bash
python3 test_url_generator.py
```

URL生成ロジックの単体テストを実行。

### 統合テスト

1. **テストクエリの作成:**
   ```bash
   python3 create_test_query.py
   ```

2. **URLの生成:**
   ```bash
   python3 -m crawler.jobs.update_urls
   ```

3. **スパイダーでの動作確認:**
   ```bash
   scrapy crawl suumo_phase0 -s CLOSESPIDER_PAGECOUNT=1
   ```

   ログに「Loaded N dynamic URLs for suumo」と表示されれば成功。

## フォールバック機構

動的URL生成が失敗した場合の挙動:

1. **アクティブなクエリがない場合**
   - 空のURLリストを返す
   - スパイダーは自動的に `settings.py` のデフォルトURLを使用

2. **データベース接続エラー**
   - エラーをログに記録
   - 空のURLリストを返す
   - スパイダーはデフォルトURLを使用

3. **動的URLファイルがない場合**
   - スパイダーが自動検出してデフォルトURLを使用
   - ログに「Using fallback URLs from settings」と表示

## Prefectとの統合（将来の拡張）

URL生成を定期的に実行するには、Prefectフローを作成:

```python
from prefect import flow, task
from crawler.jobs.update_urls import update_urls_file

@task
def generate_urls_task():
    return update_urls_file()

@flow
def url_generation_flow():
    urls = generate_urls_task()
    return urls

# デプロイ
if __name__ == "__main__":
    url_generation_flow.serve(
        name="url-generation",
        cron="0 */6 * * *"  # 6時間ごと
    )
```

## トラブルシューティング

### スパイダーが動的URLを使用しない

1. ファイルパスを確認:
   ```bash
   echo $DYNAMIC_URLS_PATH
   ls -la data/dynamic_urls.json
   ```

2. ファイル内容を確認:
   ```bash
   cat data/dynamic_urls.json
   ```

3. スパイダーログを確認:
   ```
   [suumo_phase0] INFO: Loaded 4 dynamic URLs for suumo
   ```

### URLが生成されない

1. アクティブなクエリを確認:
   ```sql
   SELECT * FROM saved_queries WHERE active = true;
   ```

2. クエリの条件形式を確認:
   ```json
   {
     "area": ["shibuya", "meguro"],
     "rent": {"gte": 100000, "lte": 200000}
   }
   ```

### データベース接続エラー

環境変数を確認:
```bash
echo $DATABASE_URL
```

## パフォーマンス考慮事項

- **URL生成の頻度**: ユーザーがクエリを変更した後、またはスクレイピング前に実行
- **ファイルサイズ**: 通常は数KB程度で問題なし
- **データベースクエリ**: インデックスが適切に設定されていれば高速

## 今後の改善案

1. **URL重複排除**: 同じURLが複数回生成されないように最適化
2. **プレビュー機能**: 生成されるURLを事前に確認できるAPI
3. **履歴管理**: 過去に生成されたURLの履歴を保存
4. **通知機能**: URL生成完了時にSlack通知
5. **A/Bテスト**: 動的URLと固定URLの効果比較

## 関連ファイル

- [crawler/url_generator.py](../crawler/url_generator.py) - URL生成ロジック
- [crawler/jobs/update_urls.py](../crawler/jobs/update_urls.py) - URL更新ジョブ
- [crawler/spiders/base.py](../crawler/spiders/base.py) - スパイダーベースクラス
- [crawler/settings.py](../crawler/settings.py) - デフォルトURL設定
- [test_url_generator.py](../test_url_generator.py) - 単体テスト
- [create_test_query.py](../create_test_query.py) - テストデータ作成

---

*最終更新: 2025-11-03*
*作成者: Claude Code*
