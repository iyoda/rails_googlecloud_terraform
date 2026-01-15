# Rails + Google Cloud + Terraform 学習プロジェクト

Ruby on RailsアプリケーションをGoogle Cloud（Cloud Run）で実行し、Terraformでインフラを管理する学習プロジェクト。

## アーキテクチャ

```
┌─────────────────────────────────────────────────────┐
│                   Google Cloud                       │
│  ┌─────────────┐    ┌─────────────┐                 │
│  │  Cloud Run  │────│  Cloud SQL  │                 │
│  │   (Rails)   │    │ (PostgreSQL)│                 │
│  └─────────────┘    └─────────────┘                 │
│         │                                            │
│  ┌─────────────┐    ┌─────────────┐                 │
│  │  Artifact   │    │   Secret    │                 │
│  │  Registry   │    │   Manager   │                 │
│  └─────────────┘    └─────────────┘                 │
└─────────────────────────────────────────────────────┘
         ▲
         │ Terraform で管理
```

## プロジェクト構成

```
rails_googlecloud_terraform/
├── app/                    # Rails MVC
├── config/                 # Rails設定
├── db/                     # マイグレーション
├── terraform/              # インフラ定義（Terraform）
│   ├── main.tf             # プロバイダー設定
│   ├── variables.tf        # 変数定義
│   ├── cloud_run.tf        # Cloud Run設定
│   ├── cloud_sql.tf        # Cloud SQL設定
│   ├── artifact_registry.tf
│   ├── secret_manager.tf
│   └── outputs.tf
├── docs/                   # ドキュメント
│   ├── 01-setup.md         # 環境セットアップ
│   ├── 02-terraform.md     # Terraform解説
│   ├── 03-deploy.md        # デプロイ手順
│   └── 04-cleanup.md       # クリーンアップ
├── Dockerfile              # Rails 8自動生成
└── .tool-versions          # asdf設定
```

## クイックスタート

詳細は `docs/` ディレクトリを参照してください。

```bash
# 1. 環境セットアップ（docs/01-setup.md）
asdf install

# 2. GCPプロジェクト作成とTerraformでインフラ構築（docs/02-terraform.md）
cd terraform
terraform init
terraform apply

# 3. デプロイ（docs/03-deploy.md）
docker buildx build --platform linux/amd64 -t <IMAGE_URL> --push .
gcloud run jobs execute rails-migrate --region asia-northeast1 --wait

# 4. クリーンアップ（docs/04-cleanup.md）
terraform destroy
gcloud projects delete <PROJECT_ID>
```

## 使用技術

| 技術 | バージョン | 用途 |
|------|-----------|------|
| Ruby | 3.4.8 | プログラミング言語 |
| Rails | 8.1.2 | Webフレームワーク |
| Terraform | 1.14.3 | IaC（Infrastructure as Code） |
| PostgreSQL | 15 | データベース |
| Docker | - | コンテナ化 |

## GCPサービス

| サービス | 用途 |
|---------|------|
| Cloud Run | Railsアプリケーション実行 |
| Cloud SQL | PostgreSQLデータベース |
| Artifact Registry | Dockerイメージ保存 |
| Secret Manager | 機密情報管理 |

## 費用について

- **Cloud Run**: リクエストベース課金（無料枠あり）
- **Cloud SQL**: 最小インスタンス(db-f1-micro)でも月額数千円
  - 学習時は使わないときは停止推奨

## ライセンス

MIT
