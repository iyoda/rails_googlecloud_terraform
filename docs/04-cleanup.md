# クリーンアップ手順

## 概要

GCPリソースは使用していなくても費用が発生するものがあります（特にCloud SQL）。
学習が終わったら適切にクリーンアップしましょう。

## 費用が発生するリソース

| リソース | 費用 | 停止可能 |
|---------|------|---------|
| Cloud SQL | 月額数千円〜 | 一時停止可能 |
| Cloud Run | リクエストベース | 自動スケール0可 |
| Artifact Registry | ストレージ量に応じて | 削除のみ |
| Secret Manager | ほぼ無料 | - |

## 一時停止（費用を抑える）

### Cloud SQLの一時停止

データを保持したまま課金を停止できます：

```bash
# 停止
gcloud sql instances patch rails-task-app-db --activation-policy=NEVER

# 確認
gcloud sql instances describe rails-task-app-db --format="value(settings.activationPolicy)"
# NEVER と表示される

# 再開
gcloud sql instances patch rails-task-app-db --activation-policy=ALWAYS
```

## 完全削除

### 方法1: Terraformで削除（推奨）

Terraformで作成したリソースはTerraformで削除するのがベストプラクティスです：

```bash
cd terraform

# 削除されるリソースを確認
terraform plan -destroy

# 削除実行
terraform destroy
```

確認プロンプトが表示されるので `yes` を入力。

**削除されるリソース:**
- Cloud Run サービス
- Cloud SQL インスタンスとデータベース
- Artifact Registry とイメージ
- Secret Manager シークレット
- Service Account
- IAMバインディング

### 方法2: 個別に削除

Terraformが使えない場合や、特定のリソースのみ削除する場合：

```bash
# Cloud Run サービス
gcloud run services delete rails-task-app --region asia-northeast1

# Cloud Run Jobs
gcloud run jobs delete rails-migrate --region asia-northeast1

# Cloud SQL（データが完全に消えるので注意）
gcloud sql instances delete rails-task-app-db

# Artifact Registry
gcloud artifacts repositories delete rails-task-app \
  --location asia-northeast1

# Secret Manager
gcloud secrets delete rails-task-app-database-url
gcloud secrets delete rails-task-app-rails-master-key

# Service Account
gcloud iam service-accounts delete \
  rails-task-app-run@PROJECT_ID.iam.gserviceaccount.com
```

## GCPプロジェクトの削除

プロジェクト全体を削除すると、すべてのリソースが削除されます：

```bash
gcloud projects delete PROJECT_ID
```

### 復元

30日以内であれば復元可能です：

```bash
gcloud projects undelete PROJECT_ID
```

## ローカルファイルのクリーンアップ

### Terraform状態ファイル

```bash
cd terraform
rm -rf .terraform
rm -f .terraform.lock.hcl
rm -f terraform.tfstate
rm -f terraform.tfstate.backup
```

### Dockerイメージ

```bash
# ローカルのDockerイメージを削除
docker rmi asia-northeast1-docker.pkg.dev/PROJECT_ID/rails-task-app/rails-task-app:latest

# 未使用のイメージを一括削除
docker image prune -a
```

### gcloud設定

```bash
# プロジェクト設定をクリア
gcloud config unset project

# アカウントのログアウト（任意）
gcloud auth revoke
```

## 削除前チェックリスト

- [ ] 重要なデータのバックアップは取った？
- [ ] Terraform stateファイルは保存した？（再作成時に参考になる）
- [ ] 他のサービスから依存されていない？
- [ ] チームメンバーに通知した？

## 再作成する場合

同じ構成を再作成するには：

```bash
# 1. 新しいGCPプロジェクトを作成
gcloud projects create NEW_PROJECT_ID

# 2. terraform.tfvarsを更新
# project_id = "NEW_PROJECT_ID"

# 3. Terraformを再実行
cd terraform
terraform init
terraform apply

# 4. Dockerイメージをプッシュ
# （03-deploy.md を参照）
```
