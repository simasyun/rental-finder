# Phase1 Checklist

- [x] Docker Compose stack (Postgres, Scrapyd, ScrapydWeb)
- [x] Alembic scaffoldingと初期テーブル（listings / listing_events）
- [x] SQLAlchemyセッションユーティリティ
- [x] ScrapyパイプラインでDATABASE_URLが指定された場合にPostgreSQLへ永続化
- [x] scrapy-deltafetchの有効化とフィンガープリント管理 (環境変数 `DELTAFETCH_ENABLED` で制御)
- [x] 差分エンジン（NEW/UPDATE）※DROPは次フェーズで対応
- [x] Slack/Webhook通知テンプレート
- [x] 住所正規化ユーティリティ・Saved Query DSL

今後は上記 TODO を満たしながら Phase1 実装を進めてください。
