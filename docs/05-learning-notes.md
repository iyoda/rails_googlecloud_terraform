# 学習ノート

今回のプロジェクトで学んだポイントをまとめます。

## 1. Terraform の基本

### HCL（HashiCorp Configuration Language）

```hcl
# リソース定義の基本形
resource "リソースタイプ" "リソース名" {
  属性 = 値
}

# 変数の参照
var.変数名

# 他のリソースの参照
リソースタイプ.リソース名.属性
```

### 重要な概念

| 概念 | 説明 |
|------|------|
| **State** | リソースの現在状態を追跡するファイル |
| **Plan** | 変更内容のプレビュー |
| **Apply** | 変更の適用 |
| **Provider** | クラウドプロバイダーとの接続設定 |

### よく使うパターン

```hcl
# 複数リソースを一括作成
resource "google_project_service" "apis" {
  for_each = toset(["run.googleapis.com", "sqladmin.googleapis.com"])
  service  = each.value
}

# 依存関係の明示
depends_on = [google_project_service.apis]

# 機密情報のマスク
password = (sensitive value)
```

## 2. Google Cloud サービス

### Cloud Run

- **特徴**: コンテナベースのサーバーレス
- **スケーリング**: リクエストに応じて0〜N
- **コールドスタート**: インスタンス0からの起動に数秒かかる
- **費用**: リクエスト数とCPU/メモリ使用量で課金

### Cloud SQL

- **特徴**: マネージドデータベース
- **接続方法**:
  - パブリックIP + 許可ネットワーク
  - プライベートIP（VPC内）
  - Cloud SQL Auth Proxy
- **費用**: インスタンスが起動中は常に課金

### Secret Manager

- **用途**: API キー、パスワード、証明書などの管理
- **バージョン管理**: シークレットの各バージョンを保持
- **アクセス制御**: IAMで細かく設定可能

### Artifact Registry

- **用途**: Dockerイメージの保存
- **認証**: gcloudで設定 → docker push/pull
- **Container Registry (gcr.io) との違い**: 新しい推奨サービス

## 3. Docker と Cloud Run

### 重要: アーキテクチャの違い

```
開発マシン (Apple Silicon): arm64
Cloud Run: amd64 (x86_64)
```

マルチプラットフォームビルドが必要：

```bash
docker buildx build --platform linux/amd64 ...
```

### Rails 8 の Dockerfile

Rails 8 は `rails new` で本番用Dockerfileを自動生成：

- マルチステージビルド
- 非rootユーザー実行
- jemalloc によるメモリ最適化
- Thruster による HTTP サーバー

## 4. 認証とIAM

### gcloud認証の種類

| 認証タイプ | 用途 | コマンド |
|-----------|------|---------|
| ユーザー認証 | gcloudコマンド | `gcloud auth login` |
| ADC | Terraform、SDKなど | `gcloud auth application-default login` |
| サービスアカウント | アプリケーション | JSONキーファイル |

### IAMの基本

```
プリンシパル（誰が） + ロール（何ができる） → リソース（何に対して）
```

例：
```hcl
# Cloud RunのサービスアカウントにSecret Managerへのアクセス権を付与
resource "google_secret_manager_secret_iam_member" "access" {
  secret_id = google_secret_manager_secret.database_url.id
  role      = "roles/secretmanager.secretAccessor"
  member    = "serviceAccount:${google_service_account.cloud_run.email}"
}
```

## 5. デプロイのベストプラクティス

### インフラとアプリの分離

1. **Terraform**: インフラを先に作成
2. **Docker**: アプリをビルド＆プッシュ
3. **Terraform (再適用)**: Cloud Runを更新

### マイグレーションの実行

Cloud Run Jobs を使用してワンショットタスクとして実行：
- 本番環境でマイグレーションを安全に実行
- ログが残る
- 失敗時のリトライ設定可能

## 6. 費用管理

### 費用を抑えるコツ

1. **Cloud SQL**: 使わないときは一時停止
2. **Cloud Run**: `min_instance_count = 0` で自動スケール
3. **不要なリソース**: こまめに削除

### 予算アラートの設定

GCPコンソールで予算アラートを設定しておくと安心：
- Billing → Budgets & alerts

## 7. 次のステップ

### 発展課題

1. **CI/CD**: Cloud Buildで自動デプロイ
2. **ドメイン設定**: カスタムドメインの割り当て
3. **HTTPS**: マネージド証明書の利用
4. **監視**: Cloud Monitoringでアラート設定
5. **ログ**: Cloud Loggingでログ分析
6. **VPC**: プライベートネットワークでセキュリティ強化

### 参考リソース

- [Terraform Google Provider ドキュメント](https://registry.terraform.io/providers/hashicorp/google/latest/docs)
- [Cloud Run ドキュメント](https://cloud.google.com/run/docs)
- [Rails on Cloud Run ガイド](https://cloud.google.com/ruby/rails/run)
