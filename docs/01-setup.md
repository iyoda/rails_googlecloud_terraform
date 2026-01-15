# 環境セットアップ

## 必要なツール

| ツール | 用途 |
|--------|------|
| asdf | バージョン管理 |
| Docker | コンテナ化 |
| gcloud CLI | GCP操作 |
| Terraform | インフラ管理 |

## 1. asdfのインストール

```bash
# Homebrewでインストール
brew install asdf

# シェル設定に追加（zshの場合）
echo -e "\n. $(brew --prefix asdf)/libexec/asdf.sh" >> ~/.zshrc
source ~/.zshrc
```

## 2. Ruby と Terraform のインストール

```bash
# プラグイン追加
asdf plugin add ruby
asdf plugin add terraform

# プロジェクトディレクトリで
cd rails_googlecloud_terraform

# .tool-versions に基づいてインストール
asdf install

# 確認
ruby --version    # ruby 3.4.8
terraform --version  # Terraform v1.14.3
```

### .tool-versions ファイル

```
ruby 3.4.8
terraform 1.14.3
```

## 3. Docker のインストール

```bash
# Homebrewでインストール
brew install --cask docker

# Docker Desktopを起動して確認
docker --version
```

## 4. gcloud CLI のインストールと設定

```bash
# インストール
brew install --cask google-cloud-sdk

# 認証（ブラウザが開く）
gcloud auth login

# Terraform用のアプリケーションデフォルト認証
gcloud auth application-default login
```

## 5. GCPプロジェクトの作成

```bash
# プロジェクト作成（IDは全世界でユニーク）
gcloud projects create my-rails-gcp-app --name="Rails GCP Learning"

# デフォルトプロジェクトとして設定
gcloud config set project my-rails-gcp-app

# Quota projectの設定
gcloud auth application-default set-quota-project my-rails-gcp-app

# 課金アカウントの確認
gcloud billing accounts list

# 課金アカウントをプロジェクトにリンク
gcloud billing projects link my-rails-gcp-app --billing-account=XXXXXX-XXXXXX-XXXXXX
```

## 6. Railsのインストール

```bash
gem install rails

# 確認
rails --version  # Rails 8.1.2
```

## 環境確認チェックリスト

```bash
# 全てのバージョンを確認
ruby --version
rails --version
terraform --version
docker --version
gcloud --version
```

## トラブルシューティング

### asdfでrubyがインストールできない

OpenSSLなどの依存関係が必要な場合があります：

```bash
brew install openssl readline libyaml
```

### gcloudの認証エラー

```bash
# 認証をリセット
gcloud auth revoke --all
gcloud auth login
gcloud auth application-default login
```

### Dockerが起動しない

Docker Desktopアプリケーションが起動していることを確認してください。
