# GitHub Pages セットアップガイド

RentalFinderアプリのプライバシーポリシーをGitHub Pagesで公開する手順です。

---

## 📋 前提条件

- GitHubアカウント（無料）
- Gitがインストール済み

---

## 🚀 セットアップ手順

### ステップ 1: GitHubリポジトリの作成

1. [GitHub](https://github.com/)にログイン
2. 右上の **+** → **New repository** をクリック
3. リポジトリ情報を入力：
   - **Repository name**: `rentalfinder-privacy` （または任意の名前）
   - **Description**: `Privacy policy for RentalFinder app`
   - **Public**: 公開（必須）
   - **Initialize this repository with**: チェックなし
4. **Create repository** をクリック

### ステップ 2: ローカルリポジトリをGitHubにプッシュ

ターミナルで以下のコマンドを実行：

```bash
cd "/Users/user/Desktop/プログラミング"

# Gitの初期設定（初回のみ）
git config --global user.name "Your Name"
git config --global user.email "your-email@example.com"

# ファイルをステージング
git add docs/
git add .gitignore
git add PRIVACY_POLICY.md
git add PRIVACY_POLICY_EN.md
git add GITHUB_PAGES_SETUP.md

# 最初のコミット
git commit -m "Initial commit: Add privacy policy website"

# メインブランチに変更
git branch -M main

# リモートリポジトリを追加（GitHubのリポジトリURLに置き換える）
git remote add origin https://github.com/YOUR_USERNAME/rentalfinder-privacy.git

# プッシュ
git push -u origin main
```

**注意**: `YOUR_USERNAME` を実際のGitHubユーザー名に置き換えてください。

### ステップ 3: GitHub Pagesを有効化

1. GitHubリポジトリページ（`https://github.com/YOUR_USERNAME/rentalfinder-privacy`）を開く
2. **Settings**タブをクリック
3. 左メニューから **Pages** を選択
4. **Build and deployment** セクションで：
   - **Source**: "Deploy from a branch" を選択
   - **Branch**: "main" を選択
   - **Folder**: "/docs" を選択
5. **Save** をクリック

### ステップ 4: 公開URLを確認

1. 数分待つ（初回は3-5分かかることがあります）
2. GitHub Pagesのページに戻る
3. 上部に以下のようなメッセージが表示されます：
   ```
   Your site is live at https://YOUR_USERNAME.github.io/rentalfinder-privacy/
   ```

### ステップ 5: プライバシーポリシーURLを更新

公開URLを以下の場所に設定：

#### 5.1 App Store Connect

1. App Store Connectにログイン
2. **マイApp** → RentalFinderを選択
3. **App情報** → **プライバシーポリシー**
4. URLを入力：
   ```
   https://YOUR_USERNAME.github.io/rentalfinder-privacy/
   ```

#### 5.2 Xcodeプロジェクト（オプション）

アプリ内にプライバシーポリシーへのリンクを追加する場合、設定画面などに以下を追加：

```swift
Link("プライバシーポリシー",
     destination: URL(string: "https://YOUR_USERNAME.github.io/rentalfinder-privacy/")!)
```

---

## 🌐 カスタムドメインの設定（オプション）

独自ドメイン（例: `privacy.rentalfinder.com`）を使用する場合：

### ステップ 1: DNS設定

ドメインレジストラ（お名前.com、ムームードメインなど）で以下のDNSレコードを追加：

```
Type: CNAME
Name: privacy （またはサブドメイン名）
Value: YOUR_USERNAME.github.io
TTL: 3600
```

### ステップ 2: GitHub Pagesで設定

1. GitHubリポジトリの **Settings** → **Pages**
2. **Custom domain** に `privacy.rentalfinder.com` を入力
3. **Save** をクリック
4. DNS設定が反映されるまで待つ（最大48時間、通常は数分〜数時間）
5. **Enforce HTTPS** にチェックを入れる

---

## 🔄 プライバシーポリシーの更新方法

プライバシーポリシーを更新する場合：

### 方法1: ローカルで編集してプッシュ

```bash
cd "/Users/user/Desktop/プログラミング"

# ファイルを編集
# docs/index.html または docs/privacy-policy-en.html

# 変更を確認
git status
git diff

# 変更をコミット
git add docs/
git commit -m "Update privacy policy: [変更内容を記載]"

# プッシュ
git push origin main
```

数分後に自動的にWebサイトが更新されます。

### 方法2: GitHub上で直接編集

1. GitHubリポジトリページを開く
2. `docs/index.html` をクリック
3. 鉛筆アイコン（Edit this file）をクリック
4. 編集
5. **Commit changes** をクリック

---

## 🧪 ローカルでプレビュー

変更をプッシュする前にローカルでプレビューする場合：

```bash
cd "/Users/user/Desktop/プログラミング/docs"

# Pythonの簡易サーバーを起動
python3 -m http.server 8080
```

ブラウザで `http://localhost:8080` を開いてプレビュー

終了するには `Ctrl+C`

---

## 📱 QRコードの生成（オプション）

プライバシーポリシーURLのQRコードを生成して、アプリ内やマーケティング資料に使用できます：

1. [QR Code Generator](https://www.qr-code-generator.com/)を開く
2. URLを入力
3. QRコードをダウンロード

---

## ❓ トラブルシューティング

### GitHub Pagesが表示されない

1. **Settings** → **Pages** でGitHub Pagesが有効になっているか確認
2. ブランチが "main" で、フォルダが "/docs" になっているか確認
3. リポジトリが **Public**（公開）になっているか確認
4. 数分待ってから再度アクセス

### 404エラーが表示される

1. URLが正しいか確認（`/index.html`は不要）
2. `docs/`ディレクトリに `index.html` が存在するか確認
3. ファイル名が小文字になっているか確認

### プッシュエラーが発生する

```bash
# リモートリポジトリが正しく設定されているか確認
git remote -v

# 出力例:
# origin  https://github.com/YOUR_USERNAME/rentalfinder-privacy.git (fetch)
# origin  https://github.com/YOUR_USERNAME/rentalfinder-privacy.git (push)

# リモートURLが間違っている場合は修正
git remote set-url origin https://github.com/YOUR_USERNAME/rentalfinder-privacy.git
```

### 認証エラー（Authentication failed）

GitHubの認証方法：

#### 方法1: Personal Access Token（推奨）

1. GitHub → **Settings** → **Developer settings** → **Personal access tokens** → **Tokens (classic)**
2. **Generate new token** をクリック
3. **repo** にチェック
4. トークンを生成してコピー
5. Gitコマンド実行時、パスワードの代わりにトークンを使用

#### 方法2: SSH

```bash
# SSH鍵を生成
ssh-keygen -t ed25519 -C "your-email@example.com"

# 公開鍵をGitHubに追加
# ~/.ssh/id_ed25519.pub の内容をコピーして、
# GitHub → Settings → SSH and GPG keys → New SSH key

# リモートURLをSSHに変更
git remote set-url origin git@github.com:YOUR_USERNAME/rentalfinder-privacy.git
```

---

## 📊 アクセス統計の確認

GitHub Pagesのアクセス統計を確認する方法：

### Google Analytics（無料）

1. [Google Analytics](https://analytics.google.com/)でアカウントを作成
2. トラッキングコードを取得
3. `docs/index.html`と`docs/privacy-policy-en.html`の`<head>`内に追加：

```html
<!-- Google Analytics -->
<script async src="https://www.googletagmanager.com/gtag/js?id=G-XXXXXXXXXX"></script>
<script>
  window.dataLayer = window.dataLayer || [];
  function gtag(){dataLayer.push(arguments);}
  gtag('js', new Date());
  gtag('config', 'G-XXXXXXXXXX');
</script>
```

---

## ✅ チェックリスト

GitHub Pagesの公開前に確認：

- [ ] GitHubリポジトリを作成（Public）
- [ ] ローカルリポジトリをプッシュ
- [ ] GitHub Pagesを有効化（main branch, /docs folder）
- [ ] 公開URLにアクセスできることを確認
- [ ] 日本語版と英語版の両方が表示されることを確認
- [ ] リンクが正しく動作することを確認
- [ ] モバイル表示が正しいことを確認
- [ ] App Store ConnectにURLを設定
- [ ] アプリ内にプライバシーポリシーへのリンクを追加
- [ ] [会社名/開発者名]と[メールアドレス]を実際の情報に更新

---

## 📚 参考リンク

- [GitHub Pagesドキュメント](https://docs.github.com/ja/pages)
- [Gitの基本](https://git-scm.com/book/ja/v2)
- [Markdown記法](https://docs.github.com/ja/get-started/writing-on-github/getting-started-with-writing-and-formatting-on-github/basic-writing-and-formatting-syntax)

---

**作成日**: 2025年11月7日
**プロジェクト**: RentalFinder
