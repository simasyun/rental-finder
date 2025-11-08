# Prefect 運用手順

## 1. ローカルでエージェントを起動
```bash
prefect config set PREFECT_API_URL=http://127.0.0.1:4200/api
prefect server start --detach   # または Prefect Cloud を利用する場合は login
prefect config view | grep PREFECT_API_URL
prefect agent start -q default
```

## 2. Prefect Cloud を使う場合
```bash
prefect cloud login --key <API_KEY> --workspace <ACCOUNT/WORKSPACE>
prefect agent start -q default
```

GitHub Actions からデプロイを流す際は以下の Secrets を設定します。

- `PREFECT_API_KEY`
- `PREFECT_API_URL`（Cloud 利用時）
- `PREFECT_WORKSPACE`

## 3. デプロイメント適用
```bash
prefect deployment apply flows/deployments/ingest_flow_deployment.yaml
prefect deployment apply deployments/follow_up_deployment.yaml
```

## 4. スケジュールの確認
```bash
prefect deployment ls
prefect flow-run ls --deployment ingest_flow/ingest-schedule
```

## 5. ログ & リトライ
- Prefect UI から各フローのログをチェック可能
- `flows/deployments/*.yaml` の `schedule.interval` を調整して巡回頻度を変更
