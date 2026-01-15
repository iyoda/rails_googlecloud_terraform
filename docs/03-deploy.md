# デプロイ手順

## 概要

デプロイは以下の流れで行います：

1. Terraformでインフラを作成
2. Dockerイメージをビルド＆プッシュ
3. Rails Master KeyをSecret Managerに登録
4. Cloud Run Jobsでデータベースマイグレーション
5. 動作確認

## 前提条件

- GCPプロジェクトが作成済み
- gcloud認証済み
- Docker起動済み

## 1. Terraformでインフラ作成

```bash
cd terraform

# 初期化
terraform init

# 変数ファイルを編集
cp terraform.tfvars.example terraform.tfvars
# project_id を自分のプロジェクトIDに変更

# プレビュー
terraform plan

# 適用（Cloud SQLの作成に約15分かかる）
terraform apply
```

**作成されるリソース:**
- Cloud Run サービス（イメージがないため初回は失敗）
- Cloud SQL PostgreSQLインスタンス
- Artifact Registry
- Secret Manager シークレット
- Service Account

## 2. Docker認証設定

```bash
# Artifact Registryへの認証設定
gcloud auth configure-docker asia-northeast1-docker.pkg.dev
```

## 3. Dockerイメージのビルドとプッシュ

### 重要: アーキテクチャについて

Cloud Runは `linux/amd64` アーキテクチャが必要です。
Apple Silicon Mac (M1/M2/M3) では `--platform` オプションが必要：

```bash
# プロジェクトルートで実行
cd /path/to/rails_googlecloud_terraform

# AMD64アーキテクチャでビルド＆プッシュ
docker buildx build \
  --platform linux/amd64 \
  -t asia-northeast1-docker.pkg.dev/PROJECT_ID/rails-task-app/rails-task-app:latest \
  --push .
```

**変数を使う場合:**

```bash
PROJECT_ID=my-rails-gcp-app
REGION=asia-northeast1
APP_NAME=rails-task-app

docker buildx build \
  --platform linux/amd64 \
  -t ${REGION}-docker.pkg.dev/${PROJECT_ID}/${APP_NAME}/${APP_NAME}:latest \
  --push .
```

## 4. Rails Master Keyの登録

Rails Master Key（`config/master.key`）をSecret Managerに登録：

```bash
# master.keyの内容を確認
cat config/master.key

# Secret Managerに登録
echo -n "$(cat config/master.key)" | \
  gcloud secrets versions add rails-task-app-rails-master-key --data-file=-
```

## 5. Cloud Runサービスの作成/更新

イメージがプッシュされたら、Terraformを再適用：

```bash
cd terraform
terraform apply
```

## 6. データベースマイグレーション

Cloud Run Jobsを使用してマイグレーションを実行：

### ジョブの作成（初回のみ）

```bash
gcloud run jobs create rails-migrate \
  --image asia-northeast1-docker.pkg.dev/PROJECT_ID/rails-task-app/rails-task-app:latest \
  --region asia-northeast1 \
  --set-secrets "DATABASE_URL=rails-task-app-database-url:latest,RAILS_MASTER_KEY=rails-task-app-rails-master-key:latest" \
  --set-env-vars "RAILS_ENV=production" \
  --command "/rails/bin/rails" \
  --args "db:migrate" \
  --service-account rails-task-app-run@PROJECT_ID.iam.gserviceaccount.com
```

### ジョブの実行

```bash
gcloud run jobs execute rails-migrate --region asia-northeast1 --wait
```

## 7. 動作確認

```bash
# Cloud Run URLを取得
terraform output cloud_run_url

# HTTPステータス確認
curl -s -o /dev/null -w "%{http_code}" https://YOUR_CLOUD_RUN_URL

# HTMLを確認
curl https://YOUR_CLOUD_RUN_URL
```

ブラウザで直接アクセスしてタスクの作成・編集・削除をテスト。

## 更新デプロイ

コードを変更した後の再デプロイ：

```bash
# 1. イメージをビルド＆プッシュ
docker buildx build \
  --platform linux/amd64 \
  -t asia-northeast1-docker.pkg.dev/PROJECT_ID/rails-task-app/rails-task-app:latest \
  --push .

# 2. Cloud Runを更新
gcloud run services update rails-task-app \
  --region asia-northeast1 \
  --image asia-northeast1-docker.pkg.dev/PROJECT_ID/rails-task-app/rails-task-app:latest

# 3. マイグレーションが必要な場合
gcloud run jobs execute rails-migrate --region asia-northeast1 --wait
```

## トラブルシューティング

### Cloud Runが起動しない

```bash
# ログを確認
gcloud run services logs read rails-task-app --region asia-northeast1
```

### イメージが見つからない

```bash
# Artifact Registryのイメージ一覧
gcloud artifacts docker images list \
  asia-northeast1-docker.pkg.dev/PROJECT_ID/rails-task-app
```

### マイグレーションエラー

```bash
# ジョブのログを確認
gcloud run jobs executions describe rails-migrate-XXXXX --region asia-northeast1
```

### アーキテクチャエラー

エラーメッセージ: `Container manifest type must support amd64/linux`

→ `--platform linux/amd64` でビルドし直す

## 費用を抑える

### Cloud SQLの一時停止

```bash
# 停止
gcloud sql instances patch rails-task-app-db --activation-policy=NEVER

# 再開
gcloud sql instances patch rails-task-app-db --activation-policy=ALWAYS
```

### Cloud Runのスケールダウン

Terraformの設定で `min_instance_count = 0` にすることで、
リクエストがないときはインスタンスが0になります（コールドスタートあり）。
