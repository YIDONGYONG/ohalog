# Google Play 配信メモ（PWA + TWA）

Rails の画面をそのまま使い、Android アプリ（Trusted Web Activity）として包んで配信する方針。

## このリポジトリで済んでいること
- `/manifest`（Web App Manifest）、192/512px アイコン、`theme-color`
- Service Worker（`public/service-worker.js`）
- スマホ向けの下部タブ（今日 / 目標 / ルーティン / プロフィール）

## 配信までに残っていること（コードの外・または別作業）
1. Google Play デベロッパー登録（有料の初回登録）。個人アカウントは、公開前にクローズドテスト（テスター20人・14日間）が必要な場合がある
2. 本番 URL（https://ohalog.onrender.com）を向く TWA を、Bubblewrap などで生成して AAB を作る（Node/Java が必要。導入前に承認を取ること）
3. Play の署名鍵の SHA-256 を `public/.well-known/assetlinks.json` に書いて配信（これが無いとアドレスバーが出る）
4. プライバシーポリシーのページ、アプリ内でのアカウント削除（Play の必須要件）
5. ストア掲載用のスクリーンショット・説明文
6. Render 無料プランはスリープする。公開前に常時起動できる構成を検討する

## 補足
- 手を付けるのは「配信を決めたとき」。App Store（iOS）は Web を包んだだけだと審査で落ちやすく、その時は別途ネイティブ対応を検討する。
