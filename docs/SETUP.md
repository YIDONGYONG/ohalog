# 公開前の設定

コードはそろっていますが、鍵やストアの登録はこの手順で自分で行います。
鍵はリポジトリやチャットに書かず、Render と GitHub の画面にだけ入力します。
どれも未設定のままで、アプリは動きます（その機能だけが止まります）。

## 0. 反映する
`main` にマージしてデプロイします。データベースの変更は `bin/render-build.sh` の `db:migrate` が自動で行います。

## 1. 通知
1. 手元で鍵を作る: `docker compose exec web bin/rails push:keys`
2. Render の Environment に `VAPID_PUBLIC_KEY` `VAPID_PRIVATE_KEY` `REMINDER_TOKEN` と、`CONTACT_EMAIL`（連絡先のメール）を入力する
3. GitHub の Settings → Secrets and variables → Actions に、同じ `REMINDER_TOKEN` を Secret として登録する
   （URL が https://ohalog.onrender.com でなければ、Variables に `APP_URL` も登録する）
4. 確認: GitHub の Actions → Reminders → Run workflow。スマホでは、プロフィールで通知をオンにして起きる時間を設定する

定期実行は `main` にあるときだけ動き、数分遅れることがあります。

## 2. AI（段階づくり・週のふりかえり・今日のひとこと）
1. https://console.anthropic.com で API キーを作る（利用上限の金額も設定しておく）
2. Render の Environment に `ANTHROPIC_API_KEY` を入力する

回数の上限: 段階づくりは無料の人が通算3回、プレミアムは月30回、1人1日10回まで、全体で1日200回まで。

## 3. 定期購入（Google Play）
1. Play Console でアプリを作る。2023年11月13日以降に作った個人アカウントは、公開前にクローズドテスト（テスター12人・14日間）が必要
2. 定期購入の商品を2つ作る。ID はこのとおりにする
   - `premium_monthly`（月 600円）
   - `premium_yearly`（年 4,800円）
3. Google Cloud で「Google Play Android Developer API」を有効にし、サービスアカウントを作って JSON の鍵を取得する
4. Play Console の「ユーザーと権限」でそのサービスアカウントを招待し、注文と定期購入を管理する権限を付ける
5. Render の Environment に入力する
   - `GOOGLE_PLAY_PACKAGE_NAME`（アプリのパッケージ名）
   - `GOOGLE_PLAY_SERVICE_ACCOUNT_JSON`（JSON の中身をそのまま）
6. Android アプリ（TWA）は、Play Billing を有効にして作る（Bubblewrap の `playBilling`）。作り方は [ANDROID.md](ANDROID.md)
7. テスト用アカウントで、購入・復元・解約を実機で確かめる

購入ボタンは Google Play 版のアプリの中だけで押せます。

手元で画面だけ確かめるには: `docker compose exec web bin/rails "premium:grant[登録したメール,30]"`

## 公開前に確かめること
- 通知が実機に届く
- AI の段階づくりが、日本語と英語の両方で動く
- テスト購入でプレミアムになる
- プライバシーポリシーの内容と、ストアの「データ セーフティ」の回答が合っている
