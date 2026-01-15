# Terraform によるインフラ管理

## Terraformとは

Terraform は HashiCorp が開発した Infrastructure as Code (IaC) ツールです。
インフラをコードとして定義し、バージョン管理・自動化・再現性を実現できます。

## 基本コマンド

| コマンド | 説明 |
|---------|------|
| `terraform init` | 初期化（プロバイダーのダウンロード） |
| `terraform plan` | 変更内容のプレビュー |
| `terraform apply` | 変更の適用（リソース作成/更新） |
| `terraform destroy` | リソースの削除 |
| `terraform output` | 出力値の表示 |

## プロジェクトのTerraformファイル構成

```
terraform/
├── main.tf                # プロバイダー設定、API有効化
├── variables.tf           # 変数定義
├── terraform.tfvars       # 変数の値（gitignore推奨）
├── terraform.tfvars.example
├── artifact_registry.tf   # Artifact Registry
├── cloud_sql.tf           # Cloud SQL PostgreSQL
├── secret_manager.tf      # Secret Manager
├── cloud_run.tf           # Cloud Run
└── outputs.tf             # 出力値
```

## 各ファイルの解説

### main.tf - プロバイダーとAPI設定

```hcl
terraform {
  required_version = ">= 1.0"

  required_providers {
    google = {
      source  = "hashicorp/google"
      version = "~> 5.0"
    }
  }
}

provider "google" {
  project = var.project_id
  region  = var.region
}

# 必要なAPIを有効化
resource "google_project_service" "apis" {
  for_each = toset([
    "run.googleapis.com",
    "sqladmin.googleapis.com",
    # ...
  ])
  service = each.value
}
```

**学習ポイント:**
- `terraform {}` ブロック: Terraformのバージョンと必要なプロバイダーを指定
- `provider {}` ブロック: GCPの認証情報とデフォルト設定
- `for_each`: 複数のリソースを効率的に作成

### variables.tf - 変数定義

```hcl
variable "project_id" {
  description = "GCP Project ID"
  type        = string
}

variable "region" {
  description = "GCP Region"
  type        = string
  default     = "asia-northeast1"
}
```

**学習ポイント:**
- `description`: 変数の説明
- `type`: 型（string, number, bool, list, map）
- `default`: デフォルト値（指定しないと必須入力）

### cloud_sql.tf - Cloud SQLインスタンス

```hcl
resource "random_password" "db_password" {
  length  = 32
  special = false
}

resource "google_sql_database_instance" "main" {
  name             = "${var.app_name}-db"
  database_version = "POSTGRES_15"
  region           = var.region

  settings {
    tier = var.db_tier  # db-f1-micro

    ip_configuration {
      ipv4_enabled = true
    }
  }

  deletion_protection = false
}
```

**学習ポイント:**
- `random_password`: ランダムなパスワードを生成
- `depends_on`: リソース間の依存関係を明示
- `deletion_protection`: 誤削除防止（本番ではtrue推奨）

### secret_manager.tf - 機密情報管理

```hcl
resource "google_secret_manager_secret" "database_url" {
  secret_id = "${var.app_name}-database-url"

  replication {
    auto {}
  }
}

resource "google_secret_manager_secret_version" "database_url" {
  secret      = google_secret_manager_secret.database_url.id
  secret_data = "postgres://..."
}
```

**学習ポイント:**
- Secret と SecretVersion は別リソース
- `replication.auto`: 自動レプリケーション

### cloud_run.tf - Cloud Runサービス

```hcl
resource "google_cloud_run_v2_service" "app" {
  name     = var.app_name
  location = var.region

  template {
    containers {
      image = "..."

      env {
        name = "DATABASE_URL"
        value_source {
          secret_key_ref {
            secret  = google_secret_manager_secret.database_url.secret_id
            version = "latest"
          }
        }
      }
    }
  }
}
```

**学習ポイント:**
- `template`: コンテナの設定
- `secret_key_ref`: Secret Managerから値を参照

## 使い方

### 1. 初期化

```bash
cd terraform
terraform init
```

プロバイダープラグインがダウンロードされます。

### 2. 変数ファイルの作成

```bash
cp terraform.tfvars.example terraform.tfvars
# terraform.tfvars を編集
```

### 3. 変更のプレビュー

```bash
terraform plan
```

作成・変更・削除されるリソースが表示されます。

### 4. 適用

```bash
terraform apply
```

`yes`を入力して実行（`-auto-approve`で確認スキップ）。

### 5. 出力値の確認

```bash
terraform output
```

## State管理

Terraformは `terraform.tfstate` ファイルでリソースの状態を管理します。

**重要:**
- このファイルには機密情報が含まれる可能性がある
- チームで作業する場合はリモートバックエンド（GCS等）を使用

```hcl
# GCSバックエンドの例
terraform {
  backend "gcs" {
    bucket = "my-terraform-state"
    prefix = "rails-app"
  }
}
```

## よく使うコマンド

```bash
# 特定のリソースのみ適用
terraform apply -target=google_cloud_run_v2_service.app

# 変更を強制的に再作成
terraform taint google_cloud_run_v2_service.app
terraform apply

# 現在の状態を表示
terraform show

# リソースの一覧
terraform state list
```

## 参考リンク

- [Terraform公式ドキュメント](https://developer.hashicorp.com/terraform/docs)
- [Google Cloud Provider](https://registry.terraform.io/providers/hashicorp/google/latest/docs)
