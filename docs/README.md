# RentalFinder Privacy Policy Website

このディレクトリには、RentalFinderアプリのプライバシーポリシーWebサイトが含まれています。

## ファイル

- `index.html` - 日本語版プライバシーポリシー
- `privacy-policy-en.html` - 英語版プライバシーポリシー

## GitHub Pagesで公開する方法

### 1. GitHubリポジトリの作成

1. [GitHub](https://github.com/)にログイン
2. 新しいリポジトリを作成（例: `rentalfinder-privacy`）
3. Public（公開）を選択

### 2. ローカルリポジトリをGitHubにプッシュ

```bash
cd /Users/user/Desktop/プログラミング
git add docs/
git commit -m "Add privacy policy website"
git branch -M main
git remote add origin https://github.com/your-username/rentalfinder-privacy.git
git push -u origin main
```

### 3. GitHub Pagesを有効化

1. GitHubリポジトリページを開く
2. **Settings** → **Pages** に移動
3. **Source** で "Deploy from a branch" を選択
4. **Branch** で "main" と "/docs" を選択
5. **Save** をクリック

### 4. 公開URLを確認

数分後、以下のURLでアクセス可能になります：

```
https://your-username.github.io/rentalfinder-privacy/
```

このURLをApp Store ConnectとInfo.plistに設定してください。

## カスタムドメインの設定（オプション）

カスタムドメイン（例: `privacy.rentalfinder.com`）を使用する場合：

1. GitHub Pages設定で **Custom domain** を入力
2. DNSレコードを設定：
   ```
   Type: CNAME
   Name: privacy
   Value: your-username.github.io
   ```
3. **Enforce HTTPS** を有効化

## 更新方法

プライバシーポリシーを更新する場合：

1. `docs/index.html` または `docs/privacy-policy-en.html` を編集
2. 変更をコミット：
   ```bash
   git add docs/
   git commit -m "Update privacy policy"
   git push origin main
   ```
3. 数分後に自動的に反映されます

## ローカルでプレビュー

ローカルでHTMLファイルをプレビューする場合：

```bash
cd /Users/user/Desktop/プログラミング/docs
python3 -m http.server 8080
```

ブラウザで `http://localhost:8080` を開く

---

**作成日**: 2025年11月7日
